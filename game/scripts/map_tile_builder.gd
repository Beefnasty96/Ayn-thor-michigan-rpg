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

# Road look per class: [color, draws a centre line, height above the ground]. The heights
# also give the drawing order where roads cross (see road.gdshader).
const ROAD_STYLE := {
	"motorway": [Color(0.20, 0.20, 0.21), 1.0, 0.029],
	"trunk": [Color(0.21, 0.21, 0.22), 1.0, 0.027],
	"primary": [Color(0.22, 0.22, 0.23), 1.0, 0.025],
	"secondary": [Color(0.23, 0.23, 0.24), 1.0, 0.023],
	"tertiary": [Color(0.24, 0.24, 0.25), 1.0, 0.021],
	"residential": [Color(0.27, 0.27, 0.28), 0.0, 0.019],
	"unclassified": [Color(0.27, 0.27, 0.28), 0.0, 0.019],
	"living_street": [Color(0.28, 0.28, 0.29), 0.0, 0.019],
	"service": [Color(0.30, 0.30, 0.31), 0.0, 0.017],
	"pedestrian": [Color(0.55, 0.53, 0.50), 0.0, 0.015],
	"track": [Color(0.42, 0.35, 0.26), 0.0, 0.011],
	"footway": [Color(0.62, 0.60, 0.57), 0.0, 0.013],
	"sidewalk": [Color(0.62, 0.60, 0.57), 0.0, 0.013],
	"crosswalk": [Color(0.70, 0.70, 0.70), 0.0, 0.033],
	"cycleway": [Color(0.45, 0.30, 0.28), 0.0, 0.013],
	"path": [Color(0.45, 0.38, 0.28), 0.0, 0.010],
	"steps": [Color(0.55, 0.55, 0.55), 0.0, 0.013],
	"bridleway": [Color(0.45, 0.38, 0.28), 0.0, 0.010],
	"rail": [Color(0.30, 0.26, 0.22), 2.0, 0.031],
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
	# The normals are kept for the roads. (Never read a mesh back here: that waits for the
	# render thread, and this runs on worker threads.)
	var normals := PackedVector3Array()
	out["terrain"] = _terrain_mesh(t, 1 if lod == LOD_NEAR or open_water else 4, normals)
	var vec: Dictionary = t.vec
	out["water"] = _water_mesh(t, vec.get("water", []), vec.get("roads", []), lod)
	var buildings: Array = vec.get("buildings", [])
	var grid := InteriorBuilder.road_grid(vec.get("roads", []))
	var listings := _listings_by_building(buildings, vec.get("places", []))
	var occ := InteriorBuilder.building_grid(buildings)
	var plans := []
	for bi in buildings.size():
		plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
	var looks := []
	for bi in buildings.size():
		looks.append(Facade.plan(buildings[bi], t, plans[bi], bi, occ))
	var bld := _building_mesh(t, buildings, plans, looks, lod == LOD_NEAR, occ)
	out["buildings"] = bld[0]
	out["doors"] = plans
	out["door_mm"] = InteriorBuilder.door_multimesh(plans, assets.get("door"))
	if lod == LOD_NEAR:
		out["signs"] = _signs(plans)
	var br := BridgeBuilder.build(t, lod == LOD_NEAR)
	out["bridges"] = br.get("mesh")
	if lod == LOD_NEAR:
		out["bridge_shape"] = br.get("shape")
		_plan_sidewalks(vec.get("roads", []))
		var paved := _road_mesh(t, vec.get("roads", []), normals)
		out["roads"] = paved[0]
		out["verges"] = paved[1]
		if not open_water:
			out["trees"] = _trees(t, assets)
		out["building_shape"] = bld[1]
		out["ground_shape"] = _heightmap_shape(t)
		out["ride"] = RideSurface.build(t)
	return out


# ------------------------------------------------------------------ terrain

static func _terrain_mesh(t: Dictionary, step: int, normals: PackedVector3Array) -> ArrayMesh:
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
	normals.append_array(norms)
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
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func add(p: Vector3, nrm: Vector3, col: Color, tex: Vector2, tex2: Vector2) -> void:
		v.append(p)
		n.append(nrm)
		c.append(col)
		uv.append(tex)
		uv2.append(tex2)

	func mesh() -> ArrayMesh:
		if idx.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


const SIDEWALK_W := 1.8
const CURB_H := 0.13
const SHOULDER_W := 1.2
const VERGE_W := 1.3         ## grass rising to the back of a sidewalk
const CURB_RAMP := 1.5       ## sidewalks come down to the street at their ends
## Surfaces in road.gdshader (UV2.y = 100 * surface + half width).
const ASPHALT := 0.0
const CONCRETE := 100.0
const DIRT := 200.0
const CONCRETE_CLASSES := ["footway", "sidewalk", "pedestrian", "steps"]
const DIRT_CLASSES := ["track", "path", "bridleway"]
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


## Mapped footpaths as 2 m cells: cell -> direction of the path there.
static func _walk_cells(roads: Array) -> Dictionary:
	var cells := {}
	for rd in roads:
		if not (rd.c in ["footway", "sidewalk", "cycleway", "pedestrian"]):
			continue
		var p: Array = rd.p
		for q in range(0, p.size() - 3, 3):
			var a := Vector2(p[q], p[q + 1])
			var b := Vector2(p[q + 3], p[q + 4])
			var cnt := maxi(1, ceili(a.distance_to(b) / 1.5))
			for k in cnt:
				cells[Vector2i((a.lerp(b, float(k) / cnt) / 2.0).floor())] = (b - a).normalized()
	return cells


## True when a mapped footpath runs alongside one side of a street for much of its length.
static func _has_walk(cells: Dictionary, ln: Dictionary, half: float, sgn: float) -> bool:
	var pts: PackedVector2Array = ln.pts
	var hits := 0
	var tries := 0
	for q in pts.size() - 1:
		var d := pts[q + 1] - pts[q]
		var dir := d.normalized()
		var out := Vector2(-dir.y, dir.x) * sgn
		var cnt := maxi(1, int(d.length() / 6.0))
		for k in cnt:
			tries += 1
			var c := pts[q].lerp(pts[q + 1], (k + 0.5) / cnt)
			for m in 6:
				var way: Vector2 = cells.get(Vector2i(((c + out * (half + 0.5 + m * 1.5)) / 2.0).floor()), Vector2.ZERO)
				if absf(way.dot(dir)) > 0.85:
					hits += 1
					break
	return hits > tries * 0.4


## Where streets get raised sidewalks: sets "walk" on them, used here and by RideSurface.
## {"line": GroundDrape line, "from", "to": meters along, "left", "right": on that side}.
static func _plan_sidewalks(roads: Array) -> void:
	var cells := _walk_cells(roads)
	var bridge_ends := {}   # sidewalks run on up to a bridge instead of stopping short
	for rd in roads:
		if rd.has("br"):
			var q: Array = rd.p
			for e in [0, q.size() - 3]:
				bridge_ends[Vector2i(roundi(q[e]), roundi(q[e + 1]))] = true
	for rd in roads:
		if not rd.has("sw") or rd.has("br") or (rd.p as Array).size() < 6:
			continue
		var pts := _centre_line(rd.p)
		var fr := _frame(pts)
		var along: PackedFloat32Array = fr[1]
		var total: float = along[along.size() - 1]
		var from := 0.0 if bridge_ends.has(Vector2i(pts[0].round())) else 7.0
		var to := total - (0.0 if bridge_ends.has(Vector2i(pts[pts.size() - 1].round())) else 7.0)
		if to - from < 2.0 * CURB_RAMP + 0.5:
			continue
		var ln := GroundDrape.line(pts, fr[0], along, from, to, CURB_RAMP, from > 0.0, to < total)
		var half: float = rd.w * 0.5
		rd["walk"] = {"line": ln, "from": from, "to": to,
			"left": not _has_walk(cells, ln, half, 1.0), "right": not _has_walk(cells, ln, half, -1.0)}


static func _centre_line(p: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q in range(0, p.size(), 3):
		pts.append(Vector2(p[q], p[q + 1]))
	return GroundDrape.simplify(pts, 0.06)


## Roads, sidewalks and shoulders lie on the actual terrain triangles (GroundDrape), so they
## can't float or get buried. Returns [road mesh, verge mesh]: verges are strips of ground
## (drawn like the terrain) that rise to the back of raised sidewalks. Bridges are drawn by
## BridgeBuilder.
static func _road_mesh(t: Dictionary, roads: Array, normals: PackedVector3Array) -> Array:
	var acc := Acc.new()
	var verge := Acc.new()
	var ground := GroundDrape.new(t, normals)
	for rd in roads:
		var cls: String = rd.c
		if cls.begins_with("water_") or rd.has("br"):
			continue
		var p: Array = rd.p
		if p.size() < 6:
			continue
		var style: Array = ROAD_STYLE.get(cls, [Color(0.28, 0.28, 0.29), 0.0, 0.017])
		var half: float = rd.w * 0.5
		var lift: float = style[2]
		var col: Color = style[0]
		col.a = style[1] / 2.0
		var pts := _centre_line(p)
		var fr := _frame(pts)
		var sides: PackedVector2Array = fr[0]
		var along: PackedFloat32Array = fr[1]
		var total: float = along[along.size() - 1]
		if total < 0.05:
			continue
		var layer := roundf((lift - 0.008) / 0.002)
		var surface := CONCRETE if cls in CONCRETE_CLASSES else (DIRT if cls in DIRT_CLASSES else ASPHALT)
		var tex := Vector2(layer, surface + half)
		var ln := GroundDrape.line(pts, sides, along)
		ground.ribbon(acc, ln, -half, half, lift, lift, lift, col, tex)
		if rd.has("walk"):
			var walk: Dictionary = rd.walk.line
			var top := lift + CURB_H
			var outer := half + SIDEWALK_W
			var conc := Vector2(layer, CONCRETE + SIDEWALK_W)
			for sgn: float in [-1.0, 1.0]:
				if not rd.walk["left" if sgn > 0.0 else "right"]:
					# Its real sidewalk is on the map already: only a curb stone here.
					ground.ribbon(acc, walk, sgn * half, sgn * (half + 0.22), lift + 0.03, lift + 0.03, lift,
						Color(CURB_COLOR.darkened(0.25), 0.0), Vector2(layer, CONCRETE + 0.22), sgn * half)
					continue
				ground.ribbon(acc, walk, sgn * half, sgn * outer, top, top, lift, Color(SIDEWALK_COLOR, 0.0), conc, sgn * half)
				ground.face(acc, walk, sgn * half, lift - 0.03, top, lift, -sgn, Color(CURB_COLOR, 0.0), conc)
				ground.ribbon(verge, walk, sgn * outer, sgn * (outer + VERGE_W), top - 0.01, -0.03, 0.0, Color.WHITE, Vector2.ZERO)
		elif rd.has("sh"):
			for sgn: float in [-1.0, 1.0]:
				ground.ribbon(acc, ln, sgn * half, sgn * (half + SHOULDER_W), lift - 0.002, -0.01, lift, Color(SHOULDER_COLOR, 0.0),
					Vector2(layer - 0.5, DIRT + SHOULDER_W), sgn * half)
	# Verges take their colours from the terrain shader, by position in the tile.
	for q in verge.v.size():
		verge.uv[q] = Vector2(verge.v[q].x, verge.v[q].z) / TILE
	return [acc.mesh(), verge.mesh()]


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
		if wall.a > 0.5:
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


## Returns [ArrayMesh, ConcavePolygonShape3D or null]. `plans` holds, per building, its
## plan from InteriorBuilder.plan_building ({} for none): its doors get doorways. `looks`
## holds the windows (Facade.plan).
static func _building_mesh(t: Dictionary, buildings: Array, plans: Array, looks: Array, with_collision: bool, occ := {}) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var custom := PackedFloat32Array()
	var idx := PackedInt32Array()
	for bi in buildings.size():
		var b: Dictionary = buildings[bi]
		var look: Dictionary = looks[bi]
		if look.is_empty():
			continue
		var doors := InteriorBuilder.all_doors(plans[bi])
		var base: float = b.b
		var top: float = b.t
		var gable: bool = b.has("g")
		var wall_top: float = b.e if gable else top
		var floor0: float = look.floor
		var fc := facade(b, look.kind)
		var wall: Color = fc[0]
		var roof: Color = fc[1]
		var rings: Array = [InteriorBuilder._ring(b)]
		for hole: Array in b.i:
			rings.append(InteriorBuilder._ring({"o": hole}))
		for ri in rings.size():
			var ring: PackedVector2Array = rings[ri]
			var cnt := ring.size()
			if cnt < 3:
				continue
			var area := InteriorBuilder._signed_area(ring)
			var walls: Array = look.walls if ri == 0 else \
				Facade.layout(ring, area, look.kind, look.mat, look.floors, look.storey, floor0, [], look.rnd, {}, bi)
			for q in cnt:
				var p0 := ring[q]
				var p1 := ring[(q + 1) % cnt]
				var e := (p1 - p0).normalized()
				# Left of travel is inside the ring when its signed area is positive.
				var outward := Vector3(e.y, 0, -e.x) if (area > 0) == (ri == 0) else Vector3(-e.y, 0, e.x)
				var gaps := []
				var low := base
				if ri == 0:
					for d in doors:
						if int(d.q) == q:
							gaps.append(float(d.s))
					if gaps.is_empty() and not occ.is_empty():
						# A party wall: no need to draw it where the neighbour covers it (and drawn,
						# it would show through into the neighbour's rooms).
						low = maxf(base, InteriorBuilder.party_wall_top(occ, p0, p1, Vector2(outward.x, outward.z), bi))
				if low >= wall_top - 0.05:
					continue
				var w: Dictionary = walls[q]
				var heights := Facade.packed_heights(wall_top - floor0, Facade.skirt(t, p0, p1, floor0))
				for pc: Array in Facade.pieces(w, gaps, low, floor0, look.storey, wall_top):
					var a := p0 + e * float(pc[0])
					var c := p0 + e * float(pc[1])
					var z0: float = pc[2]
					var z1: float = pc[3]
					var i0 := verts.size()
					verts.append_array([Vector3(a.x, z0, a.y), Vector3(c.x, z0, c.y), Vector3(c.x, z1, c.y), Vector3(a.x, z1, a.y)])
					norms.append_array([outward, outward, outward, outward])
					cols.append_array([wall, wall, wall, wall])
					uvs.append_array([Vector2(pc[0], z0 - floor0), Vector2(pc[1], z0 - floor0), Vector2(pc[1], z1 - floor0), Vector2(pc[0], z1 - floor0)])
					Facade.attributes(look, w, pc[0], pc[1], pc[4], heights, uv2s, custom)
					_add_tri(idx, verts, i0, i0 + 1, i0 + 2, outward)
					_add_tri(idx, verts, i0, i0 + 2, i0 + 3, outward)
		if gable:
			var from := verts.size()
			_gable_roof(b, floor0, wall, roof, verts, norms, cols, uvs, uv2s, idx)
			for n in verts.size() - from:
				custom.append_array([look.storey, 0.0, look.id, Facade.packed_heights(800.0, 0.0)])
			continue
		var r: Array = b.r
		for q in range(0, r.size(), 6):
			var i0 := verts.size()
			verts.append_array([Vector3(r[q], top, r[q + 1]), Vector3(r[q + 2], top, r[q + 3]), Vector3(r[q + 4], top, r[q + 5])])
			norms.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
			cols.append_array([roof, roof, roof])
			uvs.append_array([Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1)])
			_add_tri(idx, verts, i0, i0 + 1, i0 + 2, Vector3.UP)
		uv2s.resize(verts.size())
		custom.resize(verts.size() * 4)
	if idx.is_empty():
		return [null, null]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_CUSTOM0] = custom
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Facade.VERTEX_FLAGS)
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
		norms: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, uv2s: PackedVector2Array,
		idx: PackedInt32Array) -> void:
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
		uv2s.resize(i0)
		uv2s.append_array([Vector2(0, -w), Vector2(0, -w), Vector2(0, -w)])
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
	uv2s.resize(verts.size())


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
