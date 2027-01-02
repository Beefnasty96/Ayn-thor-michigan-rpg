extends SceneTree
## How every piece of furniture of the chains is drawn (All-Mart to the car dealerships), as sums over its corners, for ChainTests.cs: in
## the looks of its own shops, in those of the sister chains that use it too, and from afar. See golden.ps1.

## The looks a design is made in: [theme or shop, brand or -1, n, far].
static func looks(id: String) -> Array:
	match id.get_slice("_", 0):
		"m": return [[0, 0, 1, 0], [1, 0, 2, 0], [2, 0, 3, 0], [3, 0, 4, 0], [1, 3, 5, 0], [2, 4, 6, 0], [3, 5, 7, 0]]
		"a": return [[0, 0, 1, 0], [1, 0, 2, 1], [2, 1, 3, 0], [3, 2, 4, 0], [1, 1, 5, 1]]
		"w", "s": return [[0, -1, 1, 0], [1, -1, 2, 0], [2, -1, 3, 1]]
		"c", "ts", "bq": return [[0, -1, 1, 0], [1, -1, 2, 0], [2, -1, 3, 0], [3, -1, 4, 0]]
		"v": return [[0, -1, 1, 0], [1, -1, 2, 0], [0, -1, 3, 0]]
		"wd": return [[10, -1, 1, 0], [11, -1, 2, 0], [12, -1, 3, 0], [13, -1, 4, 0]]
		"gp": return range(8).map(func(q): return [20 + q, -1, q, 0])
		"dl": return range(18).map(func(q): return [40 + q, -1, q * 7, 0])
	return []


func _init() -> void:
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var out := PackedByteArray()
	var many := 0
	var r := RandomNumberGenerator.new()
	for d: Dictionary in FurnitureCatalog.all():
		var list := looks(d.id)
		for q in list.size():
			var e: Array = list[q]
			r.seed = hash([d.id, q])
			var style: String = FurnitureStyles.pick(r, FurnitureStyles.OFFICES)
			var size := FurnitureCatalog.size(r, d)
			var l := FurnitureCatalog.look(r, d, style)
			l["theme"] = e[0]
			l["shop"] = e[0] % 2
			if e[1] >= 0:
				l["brand"] = e[1]
			if q > 0:                                        # (the first one as it is without)
				l["n"] = e[2]
				l["page"] = e[2]
			var m := StorageMaker.new()
			m.far = e[3] == 1
			m.make(d, size, l, Transform3D(Basis(Vector3.UP, 0.7 * q), Vector3(10 + q, 2, 5)), 1000 + q)
			many += 1
			tools.put(out, PackedFloat32Array([hash(d.id) % 65536, q, size.x, size.y, size.z] + _buf(m.main) + _buf(m.fine) + _buf(m.shadow) + [m.solid.size(), _sum(m.solid), m.containers.size(), m.things.size(), m.rng.state % 1000000]))
	tools.save(out, "chains.bytes")
	print("GOLDEN chains ok, ", many)
	quit()


func _sum(b: PackedVector3Array) -> float:
	var s := 0.0
	for i in b.size():
		s += (b[i].x * 1.1 + b[i].y * 1.7 + b[i].z * 2.3) * (i % 13 + 1)
	return s


func _buf(b: FurnitureKit.Buf) -> Array:
	var c := 0.0
	var u := 0.0
	var t := 0.0
	for i in b.c.size():
		c += (b.c[i].r + 2.0 * b.c[i].g + 3.0 * b.c[i].b + 5.0 * b.c[i].a) * (i % 13 + 1)
		u += (b.uv[i].x + 3.0 * b.uv[i].y) * (i % 13 + 1)
	for i in b.idx.size():
		t += b.idx[i] * (i % 13 + 1)
	return [b.v.size(), b.idx.size(), _sum(b.v), _sum(b.n), c, u, t]
