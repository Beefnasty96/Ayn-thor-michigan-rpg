class_name MapTileBuilder
extends RefCounted
## Turns one 1 km tile on disk (see tools/build_tiles.py) into meshes and collision.
## Safe to run on a worker thread: it only creates resources, never touches the scene tree.

const TILE := 1000.0
const LOD_NEAR := 0   # full detail: 7.8 m terrain, roads, trees, collision
const LOD_FAR := 1    # distant: coarse terrain, buildings, water

const LC_TREE := 1
const LC_SHRUB := 2
const LC_WETLAND := 9
const NO_VEG := 128

# Road look per class: [color, draws a centre line, height offset to avoid z-fighting]
const ROAD_STYLE := {
	"motorway": [Color(0.20, 0.20, 0.21), 1.0, 0.24],
	"trunk": [Color(0.21, 0.21, 0.22), 1.0, 0.23],
	"primary": [Color(0.22, 0.22, 0.23), 1.0, 0.22],
	"secondary": [Color(0.23, 0.23, 0.24), 1.0, 0.21],
	"tertiary": [Color(0.24, 0.24, 0.25), 1.0, 0.20],
	"residential": [Color(0.27, 0.27, 0.28), 0.0, 0.19],
	"unclassified": [Color(0.27, 0.27, 0.28), 0.0, 0.19],
	"living_street": [Color(0.28, 0.28, 0.29), 0.0, 0.19],
	"service": [Color(0.30, 0.30, 0.31), 0.0, 0.18],
	"pedestrian": [Color(0.55, 0.53, 0.50), 0.0, 0.17],
	"track": [Color(0.42, 0.35, 0.26), 0.0, 0.16],
	"footway": [Color(0.62, 0.60, 0.57), 0.0, 0.15],
	"sidewalk": [Color(0.62, 0.60, 0.57), 0.0, 0.15],
	"crosswalk": [Color(0.70, 0.70, 0.70), 0.0, 0.205],
	"cycleway": [Color(0.45, 0.30, 0.28), 0.0, 0.15],
	"path": [Color(0.45, 0.38, 0.28), 0.0, 0.14],
	"steps": [Color(0.55, 0.55, 0.55), 0.0, 0.15],
	"bridleway": [Color(0.45, 0.38, 0.28), 0.0, 0.14],
	"rail": [Color(0.30, 0.26, 0.22), 2.0, 0.25],
}

const WALL_COLORS := [
	Color(0.86, 0.84, 0.78), Color(0.78, 0.74, 0.66), Color(0.68, 0.72, 0.76), Color(0.80, 0.78, 0.70),
	Color(0.62, 0.64, 0.62), Color(0.88, 0.86, 0.80), Color(0.74, 0.66, 0.56), Color(0.82, 0.80, 0.68),
]
const BRICK_COLORS := [Color(0.55, 0.30, 0.24), Color(0.62, 0.38, 0.28), Color(0.70, 0.62, 0.50), Color(0.58, 0.56, 0.54)]
const ROOF_COLORS := [Color(0.36, 0.35, 0.35), Color(0.42, 0.34, 0.30), Color(0.48, 0.40, 0.33), Color(0.34, 0.36, 0.38)]
const COMMERCIAL := ["commercial", "retail", "office", "industrial", "warehouse", "supermarket", "school",
	"hospital", "civic", "government", "public", "university", "college", "hotel", "church", "train_station"]
const NO_WINDOWS := ["garage", "garages", "shed", "carport", "hut", "roof", "silo", "storage_tank", "greenhouse"]


## Decode a tile from its raw bytes (see MapCatalog.read_tile). Returns {} if invalid.
static func decode_tile(raw: Dictionary, i: int, j: int) -> Dictionary:
	if raw.is_empty():
		return {}
	var buf: PackedByteArray = raw.bin
	if buf.size() < 16 or buf.slice(0, 4).get_string_from_ascii() != "MIT1":
		push_error("Bad tile %d_%d" % [i, j])
		return {}
	var n := buf.decode_u16(4)
	var count := (n + 1) * (n + 1)
	var heights := PackedFloat32Array()
	heights.resize(count)
	for k in count:
		heights[k] = buf.decode_u16(16 + k * 2) * 0.01
	var lc := buf.slice(16 + count * 2, 16 + count * 2 + n * n)
	var vec := {}
	var parsed = JSON.parse_string(raw.json)
	if parsed is Dictionary:
		vec = parsed
	return {"i": i, "j": j, "n": n, "s": TILE / n, "h": heights, "lc": lc, "vec": vec}


## An open-water tile (Great Lakes): flat lake bed just under the water level.
static func water_tile(i: int, j: int, level: float) -> Dictionary:
	var n := 8
	var heights := PackedFloat32Array()
	heights.resize((n + 1) * (n + 1))
	heights.fill(level - 3.0)
	var lc := PackedByteArray()
	lc.resize(n * n)
	lc.fill(8 | NO_VEG)
	var tri := [0.0, 0.0, TILE, 0.0, 0.0, TILE, TILE, 0.0, TILE, TILE, 0.0, TILE]
	return {"i": i, "j": j, "n": n, "s": TILE / n, "h": heights, "lc": lc,
		"vec": {"water": [{"z": level, "t": tri}]}, "open_water": true}


## Bilinear terrain height at tile-local (u, v) meters.
static func height_at(t: Dictionary, u: float, v: float) -> float:
	# Interpolates on the same two triangles per cell that the terrain mesh draws
	# (split along the NE-SW diagonal), so objects sit exactly on the visible ground.
	var n: int = t.n
	var s: float = t.s
	var h: PackedFloat32Array = t.h
	var c := clampf(u / s, 0.0, n - 0.0001)
	var r := clampf(v / s, 0.0, n - 0.0001)
	var c0 := int(c)
	var r0 := int(r)
	var fc := c - c0
	var fr := r - r0
	var w := n + 1
	var ha := h[r0 * w + c0]
	var hb := h[r0 * w + c0 + 1]
	var hd := h[(r0 + 1) * w + c0]
	if fc + fr <= 1.0:
		return ha + (hb - ha) * fc + (hd - ha) * fr
	var he := h[(r0 + 1) * w + c0 + 1]
	return he + (hd - he) * (1.0 - fc) + (hb - he) * (1.0 - fr)

## Build everything for a decoded tile. `assets` holds shared meshes made on the main thread.
static func build(t: Dictionary, lod: int, assets: Dictionary) -> Dictionary:
	var out := {"i": t.i, "j": t.j, "lod": lod, "data": t}
	var lc_img := Image.create_from_data(t.n, t.n, false, Image.FORMAT_R8, t.lc)
	out["landcover"] = ImageTexture.create_from_image(lc_img)
	var open_water: bool = t.get("open_water", false)
	out["terrain"] = _terrain_mesh(t, 1 if lod == LOD_NEAR or open_water else 4)
	var vec: Dictionary = t.vec
	out["water"] = _water_mesh(t, vec.get("water", []), vec.get("roads", []), lod)
	var buildings: Array = vec.get("buildings", [])
	var grid := InteriorBuilder.road_grid(vec.get("roads", []))
	var listings := _listings_by_building(buildings, vec.get("places", []))
	var occ := InteriorBuilder.building_grid(buildings)
	var plans := []
	for bi in buildings.size():
		plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
	var bld := _building_mesh(buildings, plans, lod == LOD_NEAR, occ)
	out["buildings"] = bld[0]
	out["doors"] = plans
	out["door_mm"] = InteriorBuilder.door_multimesh(plans, assets.get("door"))
	if lod == LOD_NEAR:
		out["signs"] = _signs(plans)
	if lod == LOD_NEAR:
		out["roads"] = _road_mesh(t, vec.get("roads", []))
		if not open_water:
			out["trees"] = _trees(t, assets)
		out["building_shape"] = bld[1]
		out["ground_shape"] = _heightmap_shape(t)
		out["ride"] = RideSurface.build(t)
	return out


# ------------------------------------------------------------------ terrain

static func _terrain_mesh(t: Dictionary, step: int) -> ArrayMesh:
	var n: int = t.n
	var s: float = t.s
	var h: PackedFloat32Array = t.h
	var w := n + 1
	var cols := n / step + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	verts.resize(cols * cols)
	norms.resize(cols * cols)
	uvs.resize(cols * cols)
	var k := 0
	for r in range(0, n + 1, step):
		for c in range(0, n + 1, step):
			var hc := h[r * w + c]
			var cl := maxi(c - step, 0)
			var cr := mini(c + step, n)
			var ru := maxi(r - step, 0)
			var rd := mini(r + step, n)
			var dx := (h[r * w + cr] - h[r * w + cl]) / ((cr - cl) * s)
			var dz := (h[rd * w + c] - h[ru * w + c]) / ((rd - ru) * s)
			verts[k] = Vector3(c * s, hc, r * s)
			norms[k] = Vector3(-dx, 1.0, -dz).normalized()
			uvs[k] = Vector2(float(c) / n, float(r) / n)
			k += 1
	for r in cols - 1:
		for c in cols - 1:
			var a := r * cols + c
			var b := a + 1
			var d := a + cols
			var e := d + 1
			idx.append_array([a, b, d, b, e, d])
	# Skirts hide cracks between tiles of different detail.
	var skirt := 6.0 * step
	var edges := [
		[0, 1, Vector3(0, 0, -1)],                      # north row, left->right
		[(cols - 1) * cols, 1, Vector3(0, 0, 1)],       # south row
		[0, cols, Vector3(-1, 0, 0)],                   # west column, top->bottom
		[cols - 1, cols, Vector3(1, 0, 0)],             # east column
	]
	for e in edges:
		var start: int = e[0]
		var stride: int = e[1]
		var outward: Vector3 = e[2]
		var base := verts.size()
		for q in cols:
			var src := start + q * stride
			verts.append(verts[src] - Vector3(0, skirt, 0))
			norms.append(norms[src])
			uvs.append(uvs[src])
		for q in cols - 1:
			var a := start + q * stride
			var b := start + (q + 1) * stride
			_add_tri(idx, verts, a, b, base + q, outward)
			_add_tri(idx, verts, b, base + q + 1, base + q, outward)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Append triangle (a, b, c) wound so its front face points along `want`.
## Godot treats clockwise triangles as front faces, whose normal is (c-a)x(b-a).
static func _add_tri(idx: PackedInt32Array, verts: PackedVector3Array, a: int, b: int, c: int, want: Vector3) -> void:
	var nrm := (verts[c] - verts[a]).cross(verts[b] - verts[a])
	if nrm.dot(want) >= 0.0:
		idx.append_array([a, b, c])
	else:
		idx.append_array([a, c, b])


static func _heightmap_shape(t: Dictionary) -> HeightMapShape3D:
	# HeightMapShape3D has 1 m spacing; the tile node scales it uniformly by s.
	var n: int = t.n
	var s: float = t.s
	var h: PackedFloat32Array = t.h
	var data := PackedFloat32Array()
	data.resize(h.size())
	for k in h.size():
		data[k] = h[k] / s
	var shape := HeightMapShape3D.new()
	shape.map_width = n + 1
	shape.map_depth = n + 1
	shape.map_data = data
	return shape


# ------------------------------------------------------------------ roads

## Collects geometry for one mesh. A class so every helper appends to the same arrays.
class Acc:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	## rows: Array of PackedVector3Array, all the same length (vertices across the strip).
	## uvs: matching Array of PackedVector2Array. wants: per-row face direction (or empty = up).
	func strip(rows: Array, uvs: Array, col: Color, wants: Array) -> void:
		if rows.size() < 2:
			return
		var m: int = rows[0].size()
		var base := v.size()
		for q in rows.size():
			var row: PackedVector3Array = rows[q]
			var ur: PackedVector2Array = uvs[q]
			var nrm: Vector3 = Vector3.UP if wants.is_empty() else wants[q]
			for k in m:
				v.append(row[k])
				n.append(nrm)
				c.append(col)
				uv.append(ur[k])
		for q in rows.size() - 1:
			var want: Vector3 = Vector3.UP if wants.is_empty() else wants[q]
			for k in m - 1:
				var a := base + q * m + k
				MapTileBuilder._add_tri(idx, v, a, a + 1, a + m, want)
				MapTileBuilder._add_tri(idx, v, a + 1, a + m + 1, a + m, want)

	func mesh() -> ArrayMesh:
		if idx.is_empty():
			return null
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


const SIDEWALK_W := 1.8
const CURB_H := 0.13
const SHOULDER_W := 1.2
const SIDEWALK_COLOR := Color(0.64, 0.63, 0.60)
const CURB_COLOR := Color(0.72, 0.71, 0.68)
const SHOULDER_COLOR := Color(0.44, 0.40, 0.33)


## Densify a polyline [u,v,z, ...] to points at most `step` meters apart.
static func _densify(p: Array, step: float) -> Array:
	var pts := PackedVector2Array()
	var zs := PackedFloat32Array()
	var cnt := p.size() / 3
	for q in cnt - 1:
		var a := Vector2(p[q * 3], p[q * 3 + 1])
		var b := Vector2(p[q * 3 + 3], p[q * 3 + 4])
		var za: float = p[q * 3 + 2]
		var zb: float = p[q * 3 + 5]
		var k_n := maxi(1, int(ceil(a.distance_to(b) / step)))
		for k in k_n:
			var f := float(k) / k_n
			pts.append(a.lerp(b, f))
			zs.append(lerpf(za, zb, f))
	pts.append(Vector2(p[(cnt - 1) * 3], p[(cnt - 1) * 3 + 1]))
	zs.append(p[(cnt - 1) * 3 + 2])
	return [pts, zs]


## Unit vectors pointing left of travel, and distance along the line, per point.
static func _frame(pts: PackedVector2Array) -> Array:
	var cnt := pts.size()
	var sides := PackedVector2Array()
	var along := PackedFloat32Array()
	sides.resize(cnt)
	along.resize(cnt)
	for q in cnt:
		if q > 0:
			along[q] = along[q - 1] + pts[q].distance_to(pts[q - 1])
		var d := pts[mini(q + 1, cnt - 1)] - pts[maxi(q - 1, 0)]
		d = d.normalized() if d.length_squared() > 1e-8 else Vector2(1, 0)
		sides[q] = Vector2(-d.y, d.x)
	return [sides, along]


## Roads are draped on the actual terrain triangles (sampled every 2 m, at both edges
## and the centre), so they can't float or get buried. Bridges stay straight.
static func _road_mesh(t: Dictionary, roads: Array) -> ArrayMesh:
	var acc := Acc.new()
	for rd in roads:
		var cls: String = rd.c
		if cls.begins_with("water_"):
			continue
		var p: Array = rd.p
		if p.size() < 6:
			continue
		var style: Array = ROAD_STYLE.get(cls, [Color(0.28, 0.28, 0.29), 0.0, 0.16])
		var half: float = rd.w * 0.5
		var lift: float = style[2]
		var col: Color = style[0]
		col.a = style[1] / 2.0
		var bridge: bool = rd.has("br")
		var dz := _densify(p, 2.0)
		var pts: PackedVector2Array = dz[0]
		var zs: PackedFloat32Array = dz[1]
		var fr := _frame(pts)
		var sides: PackedVector2Array = fr[0]
		var along: PackedFloat32Array = fr[1]
		var cnt := pts.size()
		var total: float = along[cnt - 1]
		var rows := []
		var ruv := []
		var edge_l := PackedFloat32Array()
		var edge_r := PackedFloat32Array()
		for q in cnt:
			var row := PackedVector3Array()
			var ur := PackedVector2Array()
			var bz := maxf(zs[q], height_at(t, pts[q].x, pts[q].y)) + lift
			for off in [-half, 0.0, half]:
				var pos: Vector2 = pts[q] + sides[q] * off
				var z := bz if bridge else height_at(t, pos.x, pos.y) + lift
				row.append(Vector3(pos.x, z, pos.y))
				ur.append(Vector2(off, along[q]))
			edge_l.append(row[0].y)
			edge_r.append(row[2].y)
			rows.append(row)
			ruv.append(ur)
		acc.strip(rows, ruv, col, [])
		if bridge:
			continue
		if rd.has("sw") and total > 14.0:
			_sidewalks(t, acc, pts, sides, along, edge_l, edge_r, half, lift)
		elif rd.has("sh"):
			for sgn in [-1.0, 1.0]:
				var srows := []
				var suv := []
				for q in cnt:
					var inner: Vector2 = pts[q] + sides[q] * (sgn * half)
					var outer: Vector2 = pts[q] + sides[q] * (sgn * (half + SHOULDER_W))
					var zi: float = (edge_l[q] if sgn < 0 else edge_r[q]) - 0.012
					var zo := height_at(t, outer.x, outer.y) + 0.06
					var row := PackedVector3Array([Vector3(inner.x, zi, inner.y), Vector3(outer.x, zo, outer.y)])
					srows.append(row)
					suv.append(PackedVector2Array([Vector2(0, along[q]), Vector2(SHOULDER_W, along[q])]))
				acc.strip(srows, suv, Color(SHOULDER_COLOR, 0.0), [])
	return acc.mesh()


## Raised concrete sidewalks with a curb face, kept back from intersections.
static func _sidewalks(t: Dictionary, acc: Acc, pts: PackedVector2Array, sides: PackedVector2Array,
		along: PackedFloat32Array, edge_l: PackedFloat32Array, edge_r: PackedFloat32Array,
		half: float, _lift: float) -> void:
	var total: float = along[along.size() - 1]
	for sgn in [-1.0, 1.0]:
		var top := []
		var top_uv := []
		var curb := []
		var curb_uv := []
		var curb_want := []
		var drop := []
		var drop_uv := []
		var drop_want := []
		for q in pts.size():
			if along[q] < 7.0 or along[q] > total - 7.0:
				continue
			var side: Vector2 = sides[q] * sgn
			var inner: Vector2 = pts[q] + side * half
			var outer: Vector2 = pts[q] + side * (half + SIDEWALK_W)
			var road_z: float = edge_l[q] if sgn < 0 else edge_r[q]
			var zi := road_z + CURB_H
			var zo := maxf(height_at(t, outer.x, outer.y) + 0.08, zi - 0.25)
			var ground_o := height_at(t, outer.x, outer.y) - 0.2
			top.append(PackedVector3Array([Vector3(inner.x, zi, inner.y), Vector3(outer.x, zo, outer.y)]))
			top_uv.append(PackedVector2Array([Vector2(0, along[q]), Vector2(SIDEWALK_W, along[q])]))
			curb.append(PackedVector3Array([Vector3(inner.x, road_z - 0.05, inner.y), Vector3(inner.x, zi, inner.y)]))
			curb_uv.append(PackedVector2Array([Vector2(0, along[q]), Vector2(0.2, along[q])]))
			curb_want.append(Vector3(-side.x, 0, -side.y))
			drop.append(PackedVector3Array([Vector3(outer.x, zo, outer.y), Vector3(outer.x, ground_o, outer.y)]))
			drop_uv.append(PackedVector2Array([Vector2(0, along[q]), Vector2(0.2, along[q])]))
			drop_want.append(Vector3(side.x, 0, side.y))
		acc.strip(top, top_uv, Color(SIDEWALK_COLOR, 0.0), [])
		acc.strip(curb, curb_uv, Color(CURB_COLOR, 0.0), curb_want)
		acc.strip(drop, drop_uv, Color(CURB_COLOR, 0.0), drop_want)


# ------------------------------------------------------------------ water

static func _water_mesh(t: Dictionary, water: Array, roads: Array, lod: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for wb in water:
		if wb.has("t3"):
			# Rivers mapped as areas: the surface follows the valley downstream.
			var t3: Array = wb.t3
			for q in range(0, t3.size(), 9):
				var base := verts.size()
				verts.append(Vector3(t3[q], t3[q + 2], t3[q + 1]))
				verts.append(Vector3(t3[q + 3], t3[q + 5], t3[q + 4]))
				verts.append(Vector3(t3[q + 6], t3[q + 8], t3[q + 7]))
				_add_tri(idx, verts, base, base + 1, base + 2, Vector3.UP)
			continue
		var z: float = wb.z
		var tri: Array = wb.t
		for q in range(0, tri.size(), 6):
			var base := verts.size()
			verts.append(Vector3(tri[q], z, tri[q + 1]))
			verts.append(Vector3(tri[q + 2], z, tri[q + 3]))
			verts.append(Vector3(tri[q + 4], z, tri[q + 5]))
			_add_tri(idx, verts, base, base + 1, base + 2, Vector3.UP)
	if lod == LOD_NEAR:
		# Streams and narrow rivers mapped as lines become water ribbons draped on the terrain.
		for rd in roads:
			var cls: String = rd.c
			if not cls.begins_with("water_"):
				continue
			var p: Array = rd.p
			if p.size() < 6:
				continue
			var half: float = rd.w * 0.5
			var dz := _densify(p, 3.0)
			var pts: PackedVector2Array = dz[0]
			var sides: PackedVector2Array = _frame(pts)[0]
			var base := verts.size()
			for q in pts.size():
				var c := pts[q]
				var zc := height_at(t, c.x, c.y)
				for off in [half, -half]:
					var pos: Vector2 = c + sides[q] * off
					var z := minf(zc, height_at(t, pos.x, pos.y)) + 0.1
					verts.append(Vector3(pos.x, z, pos.y))
			for q in pts.size() - 1:
				var a2 := base + q * 2
				_add_tri(idx, verts, a2, a2 + 1, a2 + 2, Vector3.UP)
				_add_tri(idx, verts, a2 + 1, a2 + 3, a2 + 2, Vector3.UP)
	if idx.is_empty():
		return null
	var norms := PackedVector3Array()
	norms.resize(verts.size())
	norms.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


# ------------------------------------------------------------------ buildings

static func _ring_area(ring: Array) -> float:
	var a := 0.0
	var cnt := ring.size() / 2
	for q in cnt:
		var nq := (q + 1) % cnt
		a += ring[q * 2] * ring[nq * 2 + 1] - ring[nq * 2] * ring[q * 2 + 1]
	return a * 0.5


## Facade style, stored in the wall colour's alpha for the building shader.
const FACADE_PLAIN := 0.0
const FACADE_SIDING := 0.33
const FACADE_BRICK := 0.66
const FACADE_GRID := 1.0
const FACADE_STOREFRONT := 0.56   ## brick with shop windows at street level (door walls of businesses)
const SIDING_COLORS := [
	Color(0.90, 0.89, 0.85), Color(0.80, 0.77, 0.68), Color(0.66, 0.72, 0.78), Color(0.84, 0.82, 0.70),
	Color(0.62, 0.66, 0.62), Color(0.93, 0.92, 0.88), Color(0.72, 0.62, 0.50), Color(0.55, 0.60, 0.66),
]
const HOUSES := ["", "house", "detached", "residential", "semidetached_house", "bungalow", "cabin", "farm", "terrace"]


## Which building each listed place (shop, school, clinic ...) is in: the building whose
## footprint contains it, else the nearest within 8 m (listings often sit on the street side).
static func _listings_by_building(buildings: Array, places: Array) -> Dictionary:
	var out := {}
	if places.is_empty():
		return out
	var cells := {}
	var rings := []
	for bi in buildings.size():
		var o: Array = buildings[bi].o
		var ring := PackedVector2Array()
		var lo := Vector2(INF, INF)
		var up := Vector2(-INF, -INF)
		for q in o.size() / 2:
			var p := Vector2(o[q * 2], o[q * 2 + 1])
			ring.append(p)
			lo = lo.min(p)
			up = up.max(p)
		rings.append(ring)
		for cy in range(floori((lo.y - 8.0) / 32.0), floori((up.y + 8.0) / 32.0) + 1):
			for cx in range(floori((lo.x - 8.0) / 32.0), floori((up.x + 8.0) / 32.0) + 1):
				var key := Vector2i(cx, cy)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(bi)
	for pl in places:
		var pp: Array = pl.p
		var u := Vector2(pp[0], pp[1])
		var cand: Array = cells.get(Vector2i(floori(u.x / 32.0), floori(u.y / 32.0)), [])
		var best := -1
		var best_d := 8.0
		for bi: int in cand:
			var ring: PackedVector2Array = rings[bi]
			if ring.size() < 3:
				continue
			if Geometry2D.is_point_in_polygon(u, ring):
				best = bi
				break
			for q in ring.size():
				var c := Geometry2D.get_closest_point_to_segment(u, ring[q], ring[(q + 1) % ring.size()])
				var d := c.distance_to(u)
				if d < best_d:
					best_d = d
					best = bi
		if best >= 0:
			if not out.has(best):
				out[best] = []
			out[best].append({"n": pl.get("n", ""), "k": pl.get("k", ""), "u": u})
	return out


## Name signs over the doors of businesses and public buildings: [{text, pos, out}].
static func _signs(plans: Array) -> Array:
	var out := []
	for plan in plans:
		if plan.is_empty():
			continue
		var units: Array = plan.get("units", [])
		var doors := InteriorBuilder.all_doors(plan)
		if units.is_empty():
			if String(plan.get("name", "")) != "":
				out.append({"text": plan.name, "door": plan})
		else:
			for u in units:
				out.append({"text": u.name, "door": doors[int(u.door)]})
	return out


## Wall and roof colour for a building; the wall colour's alpha is the facade style.
## `kind` (BuildingKinds) gives hospitals, schools, churches, warehouses ... their look.
static func facade(b: Dictionary, kind := "") -> Array:
	var cls: String = b.c
	var base: float = b.b
	var wall_top: float = b.e if b.has("g") else b.t
	var rnd := absi(hash(str(b.o[0]) + str(b.o[1]) + cls))
	var wall: Color
	var roof: Color = ROOF_COLORS[(rnd / 7) % ROOF_COLORS.size()]
	if cls in COMMERCIAL:
		wall = BRICK_COLORS[rnd % BRICK_COLORS.size()]
		wall.a = FACADE_BRICK if rnd % 3 != 0 else FACADE_GRID
		roof = Color(0.56, 0.56, 0.55)
	elif cls in NO_WINDOWS or wall_top - base < 3.2:
		wall = SIDING_COLORS[rnd % SIDING_COLORS.size()]
		wall.a = FACADE_PLAIN
	elif cls in HOUSES:
		wall = SIDING_COLORS[rnd % SIDING_COLORS.size()]
		wall.a = FACADE_SIDING if rnd % 4 != 0 else FACADE_BRICK
		if wall.a == FACADE_BRICK:
			wall = Color(BRICK_COLORS[rnd % 2], FACADE_BRICK)
	else:
		wall = WALL_COLORS[rnd % WALL_COLORS.size()]
		wall.a = FACADE_GRID
	roof.a = 0.0
	if kind != "":
		var k := BuildingKinds.facade(kind, rnd)
		if not k.is_empty():
			wall = k[0]
	return [wall, roof]


## One vertical wall quad from p0 to p1 (tile-local u, v) between heights z0 and z1.
## UV = (meters along the facade, meters above the building base) for the facade shader.
static func _wall_quad(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray,
		uvs: PackedVector2Array, idx: PackedInt32Array, p0: Vector2, p1: Vector2, z0: float, z1: float,
		base: float, along0: float, along1: float, nrm: Vector3, col: Color) -> void:
	if z1 - z0 < 0.005 or absf(along1 - along0) < 0.005:
		return
	var i0 := verts.size()
	verts.append_array([Vector3(p0.x, z0, p0.y), Vector3(p1.x, z0, p1.y), Vector3(p0.x, z1, p0.y), Vector3(p1.x, z1, p1.y)])
	norms.append_array([nrm, nrm, nrm, nrm])
	cols.append_array([col, col, col, col])
	uvs.append_array([Vector2(along0, z0 - base), Vector2(along1, z0 - base), Vector2(along0, z1 - base), Vector2(along1, z1 - base)])
	_add_tri(idx, verts, i0, i0 + 1, i0 + 2, nrm)
	_add_tri(idx, verts, i0 + 1, i0 + 3, i0 + 2, nrm)


## Returns [ArrayMesh, ConcavePolygonShape3D or null]. `plans` holds, per building, its
## plan from InteriorBuilder.plan_building ({} for none): its doors get doorways.
static func _building_mesh(buildings: Array, plans: Array, with_collision: bool, occ := {}) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for bi in buildings.size():
		var b: Dictionary = buildings[bi]
		var plan: Dictionary = plans[bi] if bi < plans.size() else {}
		var kind: String = plan.get("kind", "")
		var doors := InteriorBuilder.all_doors(plan)
		var base: float = b.b
		var top: float = b.t
		var gable: bool = b.has("g")
		var wall_top: float = b.e if gable else top
		var fc := facade(b, kind)
		var wall: Color = fc[0]
		var roof: Color = fc[1]
		var rings: Array = [b.o]
		rings.append_array(b.i)
		for ri in rings.size():
			var ring: Array = rings[ri]
			var cnt := ring.size() / 2
			if cnt < 3:
				continue
			var area := _ring_area(ring)
			var is_hole := ri > 0
			var along := 0.0
			for q in cnt:
				var nq := (q + 1) % cnt
				var p0 := Vector2(ring[q * 2], ring[q * 2 + 1])
				var p1 := Vector2(ring[nq * 2], ring[nq * 2 + 1])
				var seg := p0.distance_to(p1)
				if seg < 0.01:
					continue
				var du := p1.x - p0.x
				var dv := p1.y - p0.y
				# Left of travel is inside the ring when its signed area is positive.
				var inward := Vector3(-dv, 0, du) / seg
				if area < 0:
					inward = -inward
				var outward := inward if is_hole else -inward
				var gaps := []
				var col := wall
				if ri == 0:
					for d in doors:
						if int(d.q) == q:
							gaps.append(float(d.s))
							if d.get("nowin", false):
								col = Color(wall, InteriorBuilder.no_windows(wall.a))
							elif kind in BuildingKinds.STOREFRONT:
								col = Color(wall, FACADE_STOREFRONT)
				var hidden := -INF
				if ri == 0 and gaps.is_empty() and not occ.is_empty():
					# A party wall: no need to draw it where the neighbour covers it (and drawn,
					# it would show through into the neighbour's rooms).
					hidden = InteriorBuilder.party_wall_top(occ, buildings, p0, p1, Vector2(outward.x, outward.z), bi)
				if hidden >= wall_top - 0.05:
					pass
				elif gaps.is_empty():
					_wall_quad(verts, norms, cols, uvs, idx, p0, p1, maxf(base, hidden), wall_top, base, along, along + seg, outward, wall)
				else:
					# Doorways: wall between them, foundation below, lintel above.
					gaps.sort()
					var fl: float = plan.floor
					var x := 0.0
					for gs: float in gaps:
						var d0 := p0.lerp(p1, gs / seg)
						var d1 := p0.lerp(p1, (gs + InteriorBuilder.DOOR_W) / seg)
						_wall_quad(verts, norms, cols, uvs, idx, p0.lerp(p1, x / seg), d0, base, wall_top, base, along + x, along + gs, outward, col)
						_wall_quad(verts, norms, cols, uvs, idx, d0, d1, base, fl, base, along + gs, along + gs + InteriorBuilder.DOOR_W, outward, col)
						_wall_quad(verts, norms, cols, uvs, idx, d0, d1, fl + InteriorBuilder.DOOR_H, wall_top, base, along + gs, along + gs + InteriorBuilder.DOOR_W, outward, col)
						x = gs + InteriorBuilder.DOOR_W
					_wall_quad(verts, norms, cols, uvs, idx, p0.lerp(p1, x / seg), p1, base, wall_top, base, along + x, along + seg, outward, col)
				along += seg
		if gable:
			_gable_roof(b, base, wall, roof, verts, norms, cols, uvs, idx)
			continue
		var r: Array = b.r
		for q in range(0, r.size(), 6):
			var i0 := verts.size()
			verts.append_array([Vector3(r[q], top, r[q + 1]), Vector3(r[q + 2], top, r[q + 3]), Vector3(r[q + 4], top, r[q + 5])])
			norms.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
			cols.append_array([roof, roof, roof])
			uvs.append_array([Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1)])
			_add_tri(idx, verts, i0, i0 + 1, i0 + 2, Vector3.UP)
	if idx.is_empty():
		return [null, null]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var shape: ConcavePolygonShape3D = null
	if with_collision:
		var faces := PackedVector3Array()
		faces.resize(idx.size())
		for q in idx.size():
			faces[q] = verts[idx[q]]
		shape = ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
	return [mesh, shape]


## Pitched roof over the footprint's bounding rectangle: two slopes along the long
## side, triangular gable walls at the short ends, and a small overhang.
static func _gable_roof(b: Dictionary, base: float, wall: Color, roof: Color, verts: PackedVector3Array,
		norms: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, idx: PackedInt32Array) -> void:
	var g: Array = b.g
	var c: Array = []
	for k in 4:
		c.append(Vector2(g[k * 2], g[k * 2 + 1]))
	if c[0].distance_to(c[1]) < c[1].distance_to(c[2]):
		c = [c[1], c[2], c[3], c[0]]
	# Now edge 0-1 (and 2-3) is a long side; 1-2 and 3-0 are the gable ends.
	var center: Vector2 = (c[0] + c[1] + c[2] + c[3]) / 4.0
	var eave: float = b.e
	var ridge: float = b.t
	var m12: Vector2 = (c[1] + c[2]) / 2.0
	var m30: Vector2 = (c[3] + c[0]) / 2.0
	var over := []
	for k in 4:
		var d: Vector2 = c[k] - center
		over.append(center + d + d.normalized() * 0.45)
	var om12: Vector2 = (over[1] + over[2]) / 2.0
	var om30: Vector2 = (over[3] + over[0]) / 2.0
	var low := eave - 0.18
	# Gable end walls (unscaled so they meet the walls below).
	for tri in [[c[1], c[2], m12], [c[3], c[0], m30]]:
		var mid: Vector2 = (tri[0] + tri[1]) / 2.0
		var out_dir := Vector3(mid.x - center.x, 0, mid.y - center.y).normalized()
		var i0 := verts.size()
		verts.append_array([Vector3(tri[0].x, eave, tri[0].y), Vector3(tri[1].x, eave, tri[1].y), Vector3(tri[2].x, ridge, tri[2].y)])
		norms.append_array([out_dir, out_dir, out_dir])
		cols.append_array([wall, wall, wall])
		var w: float = tri[0].distance_to(tri[1])
		uvs.append_array([Vector2(0, eave - base), Vector2(w, eave - base), Vector2(w / 2, ridge - base)])
		_add_tri(idx, verts, i0, i0 + 1, i0 + 2, out_dir)
	# Roof slopes.
	for quad in [[over[0], over[1], om12, om30], [over[2], over[3], om30, om12]]:
		var p0 := Vector3(quad[0].x, low, quad[0].y)
		var p1 := Vector3(quad[1].x, low, quad[1].y)
		var p2 := Vector3(quad[2].x, ridge, quad[2].y)
		var p3 := Vector3(quad[3].x, ridge, quad[3].y)
		var nrm := (p1 - p0).cross(p3 - p0).normalized()
		if nrm.y < 0:
			nrm = -nrm
		var i0 := verts.size()
		verts.append_array([p0, p1, p2, p3])
		norms.append_array([nrm, nrm, nrm, nrm])
		cols.append_array([roof, roof, roof, roof])
		uvs.append_array([Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1)])
		_add_tri(idx, verts, i0, i0 + 1, i0 + 2, nrm)
		_add_tri(idx, verts, i0, i0 + 2, i0 + 3, nrm)
		# Underside, so the overhang isn't see-through from below.
		var j0 := verts.size()
		verts.append_array([p0, p1, p2, p3])
		norms.append_array([-nrm, -nrm, -nrm, -nrm])
		var dark := Color(roof.r * 0.6, roof.g * 0.6, roof.b * 0.6, 0.0)
		cols.append_array([dark, dark, dark, dark])
		uvs.append_array([Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1)])
		_add_tri(idx, verts, j0, j0 + 1, j0 + 2, -nrm)
		_add_tri(idx, verts, j0, j0 + 2, j0 + 3, -nrm)


# ------------------------------------------------------------------ vegetation

## Scatter trees and bushes on forest / shrub / wetland land cover cells.
## Trees are grouped into 3x3 chunks per tile so the GPU can cull them by chunk and
## drop them past TREE_VIEW meters (the forest colour of the terrain takes over).
const TREE_CHUNKS := 3

static func _trees(t: Dictionary, assets: Dictionary) -> Array:
	var density: float = assets.get("tree_density", 0.45)
	var n: int = t.n
	var s: float = t.s
	var lc: PackedByteArray = t.lc
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(t.i, t.j))
	var groups := {}
	var chunk := TILE / TREE_CHUNKS
	for r in n:
		for c in n:
			var code := lc[r * n + c]
			if code & NO_VEG:
				continue
			var k := code & 127
			var chance := 0.0
			var kind := ""
			if k == LC_TREE:
				chance = density
			elif k == LC_SHRUB:
				chance = 0.25
				kind = "bush"
			elif k == LC_WETLAND:
				chance = 0.12
			else:
				continue
			if rng.randf() > chance:
				continue
			if kind == "":
				kind = "conifer" if rng.randf() < 0.4 else "broadleaf"
			var u := (c + rng.randf()) * s
			var v := (r + rng.randf()) * s
			var y := height_at(t, u, v) - 0.3
			var sc := rng.randf_range(0.75, 1.3)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.15), sc))
			var key := "%s_%d_%d" % [kind, int(u / chunk), int(v / chunk)]
			if not groups.has(key):
				groups[key] = [kind, []]
			groups[key][1].append(Transform3D(basis, Vector3(u, y, v)))
	var out := []
	for key in groups:
		var kind: String = groups[key][0]
		var xf: Array = groups[key][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = assets[kind]
		mm.instance_count = xf.size()
		for q in xf.size():
			mm.set_instance_transform(q, xf[q])
		out.append(mm)
	return out
