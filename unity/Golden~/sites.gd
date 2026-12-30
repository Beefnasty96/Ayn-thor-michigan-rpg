extends SceneTree
## The ground after it was levelled and paved for stores, hospitals, schools, malls, stadiums and the Capitol, for SiteTests.cs. See golden.ps1.
## The places are all over the state, so the ground here is made up: hills and stripes, with a lane every 60 m and a building at every store.
## For each tile: [i, j, height], the heights, the land cover.

const N := 100
const M := 125


## (Some schools are only playing fields.)
func _floor(h: Dictionary) -> float:
	return float(h.bld[0].w[0].z) if not h.bld.is_empty() else 250.0


func _init() -> void:
	var tools = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var keys := {}                     # tile -> height of the ground there
	for set_: String in Hospital.SETS:
		var paths := []
		var s: Dictionary = Hospital.SETS[set_]
		if s.has("file"):
			paths = [s.file]
		else:
			# (There are other files, too: only those of regions, "16_14.json".)
			var names := Array(DirAccess.get_files_at(s.dir)).filter(func(n): return n.get_basename().replace("_", "").is_valid_int())
			for q in [0, names.size() / 2, names.size() - 1]:
				paths.append(s.dir + "/" + names[q])
		for path: String in paths:
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			var list: Array = data.get("sites", data.get("hospitals", []))
			if list.is_empty():
				continue
			for q in ([0, list.size() / 2, list.size() - 1] if s.has("file") else [list.size() / 2]):
				var h: Dictionary = list[q]
				keys[Vector2i(floori(h.x / 1000.0), floori(h.y0 / 1000.0))] = _floor(h)
		for path: String in (["res://data/hospitals.json"] if set_ == "hospital" else []):
			for h: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)).hospitals:
				if h.get("pads", []).any(func(p): return int(p[2]) != 1):
					keys[Vector2i(floori((h.x + h.pads[0][0]) / 1000.0), floori((h.y0 + h.pads[0][1]) / 1000.0))] = _floor(h)
					break
	for name: String in ["allmart", "weijer", "speedball"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % name))
		for q in [0, data.stores.size() / 2]:
			keys[Vector2i(floori(data.stores[q][0] / 1000.0), floori(data.stores[q][1] / 1000.0))] = 230.0
		for sign_: float in [1.0, -1.0]:
			for p: Array in data.pads:
				if p[1] * sign_ > 0.0:
					keys[Vector2i(floori(p[2] / 1000.0), floori(p[3] / 1000.0))] = float(p[0])
					break
	var malls: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/malls.json")).malls
	for q in [0, malls.size() / 2, malls.size() - 1]:
		keys[Vector2i(floori(malls[q].o[0] / 1000.0), floori(malls[q].o[1] / 1000.0))] = float(malls[q].z)
	var kinds := {}
	for v: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/stadiums.json")).places:
		var kind := "hall" if v.has("hall") else ("track" if v.has("track") else "field")
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		if kinds[kind] <= 2:
			keys[Vector2i(floori(v.at[0] / 1000.0), floori(v.at[1] / 1000.0))] = float(v.hall.street) if kind == "hall" else Stadium.low(v)
	keys[Capitol.TILE] = Capitol.Z

	var out := PackedByteArray()
	for k: Vector2i in keys:
		var t := {"i": k.x, "j": k.y, "n": N, "s": 1000.0 / N, "m": M, "vec": {"roads": [], "buildings": []}}
		var h := PackedFloat32Array()
		for r in N + 1:
			for c in N + 1:
				h.append(keys[k] + float((r * 7 + c * 3) % 41 - 20) * 0.35 + float(c - 50) * 0.05)
		t["h"] = h.duplicate()
		var lc := PackedByteArray()
		for r in M:
			for c in M:
				lc.append([GroundPaint.LAWN, GroundPaint.TREE, GroundPaint.WATER, GroundPaint.PAVING, GroundPaint.MEADOW][(r / 9 + c / 13) % 5])
		t["lc"] = lc.duplicate()
		for q in 17:
			var p := []
			for e in 21:
				p.append_array([e * 50.0, q * 60.0 + 10.0, 0.0])
			t.vec.roads.append({"c": "service", "w": 6.0, "p": p})
		for s: Array in AllMart.stores_near(k):
			var c := McFatface._local(t, s[0], s[1])
			t.vec.buildings.append({"c": "retail", "o": [snappedf(c.x, 0.25) - 30.0, snappedf(c.y, 0.25) - 20.0, snappedf(c.x, 0.25) + 30.0, snappedf(c.y, 0.25) - 20.0, snappedf(c.x, 0.25) + 30.0, snappedf(c.y, 0.25) + 20.0, snappedf(c.x, 0.25) - 30.0, snappedf(c.y, 0.25) + 20.0]})
		var b := PackedFloat32Array()
		for e: Dictionary in t.vec.buildings:
			b.append_array(PackedFloat32Array(e.o))
		AllMart.level(t)
		Hospital.level(t)
		AllMart.pave(t)
		Mall.level(t)
		Mall.pave(t)
		Schools.pave(t)
		Capitol.level(t)
		Stadium.level(t)
		var changed := 0
		for q in h.size():
			changed += 1 if h[q] != t.h[q] else 0
		var paved := 0
		for q in lc.size():
			paved += 1 if lc[q] != t.lc[q] else 0
		tools.put(out, PackedFloat32Array([k.x, k.y, keys[k]]))
		tools.put(out, h)
		tools.put(out, PackedFloat32Array(Array(lc)))
		tools.put(out, b)
		tools.put(out, t.h)
		tools.put(out, PackedFloat32Array(Array(t.lc)))
		print("%d_%d: %d heights and %d cells changed" % [k.x, k.y, changed, paved])
	tools.save(out, "sites.bytes")
	print("GOLDEN sites ok")
	quit()
