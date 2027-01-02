extends SceneTree
## Windows and doors of every third ordinary building of some tiles, for OpeningTests.cs: where the windows are, which are latched and which doors
## locked, the holes an open and a broken one leave, and how the leaves swing. See golden.ps1.

const TILES := [Vector2i(529, 467), Vector2i(528, 468)]


class Walls extends Openings:
	var all := []
	func _init() -> void:
		pass
	func _walls(_key: String) -> Array:
		return all


func _init() -> void:
	var fake := Walls.new()
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var cat: MapCatalog = tools.catalog()
	for k: Vector2i in TILES:
		var out := PackedByteArray()
		var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
		t["around"] = cat.around(k)
		tools.bridges(t)
		var buildings: Array = t.vec.get("buildings", [])
		for b: Dictionary in buildings:
			if b.c == "storage":
				b.c = "warehouse"
		var grid := InteriorBuilder.road_grid(t.vec.get("roads", []))
		var listings := MapTileBuilder._listings_by_building(buildings, t.vec.get("places", []))
		var occ := InteriorBuilder.building_grid(buildings)
		var plans := []
		for bi in buildings.size():
			plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
		for bi in buildings.size():
			Facade.plan(buildings[bi], t, plans[bi], bi, occ)
		var many := 0
		for bi in range(0, buildings.size(), 3):
			var p: Dictionary = plans[bi]
			if p.is_empty() or p.kind in ["mechanic", "allmart", "mcfatface"] or p.units.any(func(u): return u.kind in ["mechanic", "allmart", "mcfatface"]):
				continue
			var key := Openings.key_of(k, bi)
			var l := PackedFloat32Array([bi])
			var leaves := InteriorBuilder.leaves(p)
			for n in leaves.size():
				l.append_array([Openings._chance([key, n, "lock"]), 1.0 if leaves[n].has("rolls") else 0.0])
				for open: float in [0.0, 0.4, 1.0]:
					var x := InteriorBuilder.door_xform(leaves[n], open)
					var s := x.basis.get_scale()
					var e := x.basis.x.normalized()
					l.append_array([x.origin.x, x.origin.y, x.origin.z, e.x, e.z, s.x, s.y, s.z])
			tools.put(out, l)
			var ring := InteriorBuilder._ring(buildings[bi])
			var area := InteriorBuilder._signed_area(ring)
			l = PackedFloat32Array()
			fake.all = []
			var some := []
			for q in ring.size():
				var w: Dictionary = p.facade.walls[q]
				var p0 := ring[q]
				var e := (ring[(q + 1) % ring.size()] - p0).normalized()
				var wall := {"key": key, "k": k, "q": q, "w": w, "look": p.facade, "plan": p, "p0": p0, "e": e, "in": Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)}
				fake.all.append(wall)
				for level in mini(p.facade.floors, 4):
					for bay in int(w.n):
						var style: int = w.g if level == 0 else w.u
						if not Facade.is_glass(style):
							continue
						var size := Facade.window_size(style, w.bw, p.facade.storey)
						var it := Openings.window_at(wall, Facade.MARGIN + (bay + 0.5) * float(w.bw) + 0.03, level * float(p.facade.storey) + (size.y + size.z) * 0.5)
						if it.is_empty():
							l.append(-1.0)
							continue
						if int(it.id) % 3 == 0:
							some.append({"q": q, "x": Facade.MARGIN + (bay + 0.5) * float(w.bw) + 0.03, "y": level * float(p.facade.storey) + (size.y + size.z) * 0.5, "unit": some.size() % maxi(p.units.size(), 1)})
						l.append_array([it.id, it.axis, it.z, it["in"].x, it["in"].y, Openings._chance([key, it.id, "latch"])])
						for state: int in [Openings.OPEN, Openings.BROKEN]:
							var holes := Openings.holes(it, state, 0.2)
							l.append(holes.size())
							for h: Rect2 in holes:
								l.append_array([h.position.x, h.position.y, h.size.x, h.size.y])
							for at: Vector2 in [Vector2(0.1, 0.3), Vector2(-0.2, 0.7), Vector2(0.0, 0.5)]:
								l.append(["frame", "glass", "hole"].find(Openings.part_at(it, state, at.x * size.x, lerpf(size.y, size.z, at.y))))
			tools.put(out, l)
			# What others did to them before (BreakIns), if they spared it, picked it over or robbed it.
			l = PackedFloat32Array()
			for fate: int in [Ransack.SPARED, Ransack.PICKED, Ransack.LOOTED]:
				var was := {"doors": {}, "windows": {}}
				BreakIns.leave(fake, key, {"fate": fate, "windows": some}, p, was)
				for n in leaves.size():
					l.append(0.0 if not was.doors.has(n) else 2.0 if was.doors[n].get("burst", false) else 1.0)
				var ids: Array = was.windows.keys()
				ids.sort()
				for id: int in ids:
					l.append_array([id, 1.0 if was.windows[id] == Openings.CLEARED else 0.0])
			tools.put(out, l)
			many += 1
		print("%d_%d: %d buildings" % [k.x, k.y, many])
		tools.save(out, "openings_%d_%d.bytes" % [k.x, k.y])
	cat.free()
	print("GOLDEN openings ok")
	quit()
