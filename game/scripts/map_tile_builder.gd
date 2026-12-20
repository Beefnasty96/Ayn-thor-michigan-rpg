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


## Read a tile's raw data. Returns {} if the tile does not exist.
static func load_tile(root: String, i: int, j: int) -> Dictionary:
	var bin_path := "%s/tiles/%d_%d.bin" % [root, i, j]
	if not FileAccess.file_exists(bin_path):
		return {}
	var f := FileAccess.open(bin_path, FileAccess.READ)
	if f.get_buffer(4).get_string_from_ascii() != "MIT1":
		push_error("Bad tile file " + bin_path)
		return {}
	var n := f.get_16()
	f.get_16()
	f.get_32()
	f.get_32()
	var count := (n + 1) * (n + 1)
	var hb := f.get_buffer(count * 2)
	var heights := PackedFloat32Array()
	heights.resize(count)
	for k in count:
		heights[k] = hb.decode_u16(k * 2) * 0.01
	var lc := f.get_buffer(n * n)
	var vec := {}
	var json_path := "%s/tiles/%d_%d.json" % [root, i, j]
	if FileAccess.file_exists(json_path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(json_path))
		if parsed is Dictionary:
			vec = parsed
	return {"i": i, "j": j, "n": n, "s": TILE / n, "h": heights, "lc": lc, "vec": vec}


## Bilinear terrain height at tile-local (u, v) meters.
static func height_at(t: Dictionary, u: float, v: float) -> float:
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
	var a := lerpf(h[r0 * w + c0], h[r0 * w + c0 + 1], fc)
	var b := lerpf(h[(r0 + 1) * w + c0], h[(r0 + 1) * w + c0 + 1], fc)
	return lerpf(a, b, fr)


## Build everything for a tile. `assets` holds shared meshes/materials made on the main thread.
static func build(root: String, i: int, j: int, lod: int, assets: Dictionary) -> Dictionary:
	var t := load_tile(root, i, j)
	if t.is_empty():
		return {"i": i, "j": j, "lod": lod, "empty": true}
	var out := {"i": i, "j": j, "lod": lod, "data": t}
	var lc_img := Image.create_from_data(t.n, t.n, false, Image.FORMAT_R8, t.lc)
	out["landcover"] = ImageTexture.create_from_image(lc_img)
	out["terrain"] = _terrain_mesh(t, 1 if lod == LOD_NEAR else 4)
	var vec: Dictionary = t.vec
	out["water"] = _water_mesh(vec.get("water", []), vec.get("roads", []), lod)
	var bld := _building_mesh(vec.get("buildings", []), lod == LOD_NEAR)
	out["buildings"] = bld[0]
	if lod == LOD_NEAR:
		out["roads"] = _road_mesh(vec.get("roads", []))
		out["trees"] = _trees(t, assets)
		out["building_shape"] = bld[1]
		out["ground_shape"] = _heightmap_shape(t)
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

static func _road_mesh(roads: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for rd in roads:
		var cls: String = rd.c
		if cls.begins_with("water_"):
			continue
		var p: Array = rd.p
		var cnt := p.size() / 3
		if cnt < 2:
			continue
		var style: Array = ROAD_STYLE.get(cls, [Color(0.28, 0.28, 0.29), 0.0, 0.18])
		var half: float = rd.w * 0.5
		var lift: float = style[2] + (0.6 if rd.has("br") else 0.0)
		var col: Color = style[0]
		col.a = style[1] / 2.0
		var along := 0.0
		var base := verts.size()
		for q in cnt:
			var pt := Vector3(p[q * 3], p[q * 3 + 2] + lift, p[q * 3 + 1])
			var prev := Vector3(p[maxi(q - 1, 0) * 3], 0, p[maxi(q - 1, 0) * 3 + 1])
			var nxt := Vector3(p[mini(q + 1, cnt - 1) * 3], 0, p[mini(q + 1, cnt - 1) * 3 + 1])
			var dir := nxt - prev
			dir.y = 0
			if dir.length_squared() < 1e-6:
				dir = Vector3(1, 0, 0)
			dir = dir.normalized()
			var side := Vector3(-dir.z, 0, dir.x)
			if q > 0:
				along += Vector2(p[q * 3] - p[(q - 1) * 3], p[q * 3 + 1] - p[(q - 1) * 3 + 1]).length()
			verts.append(pt + side * half)
			verts.append(pt - side * half)
			norms.append(Vector3.UP)
			norms.append(Vector3.UP)
			cols.append(col)
			cols.append(col)
			uvs.append(Vector2(half, along))
			uvs.append(Vector2(-half, along))
		for q in cnt - 1:
			var a := base + q * 2
			_add_tri(idx, verts, a, a + 1, a + 2, Vector3.UP)
			_add_tri(idx, verts, a + 1, a + 3, a + 2, Vector3.UP)
	if idx.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


# ------------------------------------------------------------------ water

static func _water_mesh(water: Array, roads: Array, lod: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for wb in water:
		var z: float = wb.z
		var tri: Array = wb.t
		for q in range(0, tri.size(), 6):
			var base := verts.size()
			verts.append(Vector3(tri[q], z, tri[q + 1]))
			verts.append(Vector3(tri[q + 2], z, tri[q + 3]))
			verts.append(Vector3(tri[q + 4], z, tri[q + 5]))
			_add_tri(idx, verts, base, base + 1, base + 2, Vector3.UP)
	if lod == LOD_NEAR:
		# Streams and narrow rivers mapped as lines become flat water ribbons.
		for rd in roads:
			var cls: String = rd.c
			if not cls.begins_with("water_"):
				continue
			var p: Array = rd.p
			var cnt := p.size() / 3
			var half: float = rd.w * 0.5
			var base := verts.size()
			for q in cnt:
				var pt := Vector3(p[q * 3], p[q * 3 + 2] + 0.05, p[q * 3 + 1])
				var a := Vector3(p[maxi(q - 1, 0) * 3], 0, p[maxi(q - 1, 0) * 3 + 1])
				var b := Vector3(p[mini(q + 1, cnt - 1) * 3], 0, p[mini(q + 1, cnt - 1) * 3 + 1])
				var dir := (b - a)
				dir = dir.normalized() if dir.length_squared() > 1e-6 else Vector3(1, 0, 0)
				var side := Vector3(-dir.z, 0, dir.x)
				verts.append(pt + side * half)
				verts.append(pt - side * half)
			for q in cnt - 1:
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


## Returns [ArrayMesh, ConcavePolygonShape3D or null].
static func _building_mesh(buildings: Array, with_collision: bool) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var bi := 0
	for b in buildings:
		bi += 1
		var cls: String = b.c
		var base: float = b.b
		var top: float = b.t
		var rnd := absi(hash(str(b.o[0]) + str(b.o[1]) + cls))
		var wall: Color
		if cls in COMMERCIAL:
			wall = BRICK_COLORS[rnd % BRICK_COLORS.size()]
		else:
			wall = WALL_COLORS[rnd % WALL_COLORS.size()]
		wall.a = 0.0 if cls in NO_WINDOWS or top - base < 3.5 else 1.0
		var roof: Color = ROOF_COLORS[(rnd / 7) % ROOF_COLORS.size()]
		if cls in COMMERCIAL:
			roof = Color(0.56, 0.56, 0.55)
		roof.a = 0.0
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
				var u0: float = ring[q * 2]
				var v0: float = ring[q * 2 + 1]
				var u1: float = ring[nq * 2]
				var v1: float = ring[nq * 2 + 1]
				var du := u1 - u0
				var dv := v1 - v0
				var seg := sqrt(du * du + dv * dv)
				if seg < 0.01:
					continue
				# Left of travel is inside the ring when its signed area is positive.
				var inward := Vector3(-dv, 0, du) / seg
				if area < 0:
					inward = -inward
				var outward := inward if is_hole else -inward
				var i0 := verts.size()
				verts.append_array([Vector3(u0, base, v0), Vector3(u1, base, v1), Vector3(u0, top, v0), Vector3(u1, top, v1)])
				norms.append_array([outward, outward, outward, outward])
				cols.append_array([wall, wall, wall, wall])
				uvs.append_array([Vector2(along, 0.3), Vector2(along + seg, 0.3), Vector2(along, top - base), Vector2(along + seg, top - base)])
				_add_tri(idx, verts, i0, i0 + 1, i0 + 2, outward)
				_add_tri(idx, verts, i0 + 1, i0 + 3, i0 + 2, outward)
				along += seg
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
