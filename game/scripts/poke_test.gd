class_name PokeTest
extends Node
## Does anything of the inside of a building stick out through its outside walls?
##   godot --headless -- --radius=0 --far=0 --poke=scan --at=LON,LAT [--tiles=1] [--count=150] [--skip=0] [--what=1]
## Goes through the buildings of the tiles around there and compares every corner of what is drawn
## inside (stairs, railings, walls between rooms, furniture) with the outline.

const MOST := 0.004          ## how far something may be out before anybody sees it (meters)

var main: Node3D


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	var world: WorldStreamer = main.streamer
	var c := world.tile_of(world.to_world(main.player.global_position))
	while world.catalog.status(c) == MapCatalog.NEED_PACK:
		await get_tree().process_frame
	var most := int(args.get("count", 150))
	var skip := int(args.get("skip", 0))
	var count := int(args.get("tiles", 1))
	var side := ceili(sqrt(count))
	var seen := 0
	var bad := {"inside": 0, "furniture": 0}
	var list := []
	for n in count:
		var k := c + Vector2i(n % side - side / 2, n / side - side / 2)
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			continue
		var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, world.assets.shared)
		for bi in tile.doors.size():
			if (tile.doors[bi] as Dictionary).is_empty():
				continue
			seen += 1
			if seen <= skip or seen > skip + most:
				continue
			var b: Dictionary = t.vec.buildings[bi]
			var plan: Dictionary = tile.doors[bi]
			var r := InteriorBuilder.build(b, t, plan)
			if r.is_empty():
				continue
			var ring := InteriorBuilder._ring(b)
			var out := {"inside": _worst(r.mesh, ring, plan)}
			var homes: Array = r.homes.filter(func(e): return int(e.k) in [0, 1])
			out["furniture"] = [0.0, Vector3.ZERO]
			if out.inside[0] > MOST and args.has("what"):
				var arr: Array = r.mesh.surface_get_arrays(0)
				for q in range(0, arr[Mesh.ARRAY_VERTEX].size()):
					if (arr[Mesh.ARRAY_VERTEX][q] as Vector3).is_equal_approx(out.inside[1]):
						var tint: Color = arr[Mesh.ARRAY_COLOR][q]
						print("    building %d: %s facing %s, material %d, corners %s, storeys %d x %.2f" % [bi, out.inside[1], arr[Mesh.ARRAY_NORMAL][q], roundi(tint.a * 255.0),
							arr[Mesh.ARRAY_VERTEX].slice(q - 3, q + 4), plan.facade.floors, plan.facade.storey])
			if not homes.is_empty():
				var f := HomeFurnish.build(homes)
				for part: String in ["main", "fine"]:
					var w := _worst(f.get(part), ring, plan)
					if w[0] > out.furniture[0]:
						out.furniture = w
				if out.furniture[0] > MOST and args.has("what"):
					_blame(homes, ring, plan)
			for what: String in out:
				if float(out[what][0]) > MOST:
					bad[what] += 1
					var at: Vector3 = out[what][1]
					var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + at.x, (k.y + 1) * 1000.0 - at.z))
					list.append([out[what][0], "%s of a %s, tile %s building %d, %.1f cm out at %.6f,%.6f, %.1f m up" % [what, plan.kind, k, bi, float(out[what][0]) * 100.0,
						ll.x, ll.y, at.y - float(plan.floor)]])
	list.sort_custom(func(a, b): return a[0] > b[0])
	for l: Array in list.slice(0, int(args.get("list", 25))):
		print("  ", l[1])
	print("AUTOTEST poke: %d buildings, through the wall: inside of %d, furniture of %d" % [clampi(seen - skip, 0, most), bad.inside, bad.furniture])
	get_tree().quit(1 if not list.is_empty() else 0)


## Which pieces it is (--what=1).
func _blame(homes: Array, ring: PackedVector2Array, plan: Dictionary) -> void:
	for e: Dictionary in homes:
		var h := HomeFurnish.furnisher(e)
		for p: Dictionary in h.furnish(e):
			var maker := HospitalMaker.new()
			maker.make(p.d, p.s, p.l, HomeFurnish.place(h.s.frame, p, float(e.z)), int(p.seed))
			HomeFurnish._push_in(maker, h.s, [0, 0, 0, 0], 0)
			for m: ArrayMesh in [maker.main.mesh(), maker.fine.mesh()]:
				var w := _worst(m, ring, plan)
				if w[0] > MOST:
					print("    %s in %s of a %s: %.1f cm; %s side %d turn %.2f, room %s whole %s area %.1f, walls %s; middle inside %s, worst at %s" % [p.d.id, h.s.role, plan.kind, w[0] * 100.0, p.at, p.side, p.turn, h.s.box, h.s.whole, h.s.area,
						h.s.walls.filter(func(x): return x.side == p.side).map(func(x): return [snappedf(x.at, 0.001), snappedf(x.t0, 0.01), snappedf(x.t1, 0.01), x.outside]),
						Geometry2D.is_point_in_polygon(h.s.frame.to_uv((p.at as Rect2).get_center()), ring), w[1]])


## The corner of a mesh farthest outside the outline, above the floor: [meters, where]. Not the steps at
## the front doors, which are lower.
static func _worst(mesh: Variant, ring: PackedVector2Array, plan: Dictionary) -> Array:
	var worst := [0.0, Vector3.ZERO]
	if mesh == null:
		return worst
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	var done := {}
	for s in (mesh as ArrayMesh).get_surface_count():
		for v: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var p := Vector2(v.x, v.z)
			if v.y < float(plan.floor) + 0.02 or done.has(p):
				continue
			done[p] = true
			# (Asked twice: the answer is wrong for the odd point in line with a corner.)
			if box.has_point(p) and (Geometry2D.is_point_in_polygon(p, ring) or Geometry2D.is_point_in_polygon(p + Vector2(0.0013, 0.0007), ring)):
				continue
			var away := INF
			for q in ring.size():
				away = minf(away, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])))
			if away > worst[0]:
				worst = [away, v]
	return worst
