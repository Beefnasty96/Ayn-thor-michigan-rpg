class_name ParkingTest
extends Node
## Automated check of the parking spots along streets.
##   godot --headless -- --radius=1 --far=1 --parking=scan --at=LON,LAT
## Every spot has to lie in its bay, off the lanes of the street, clear of buildings, poles and other spots, with
## a sidewalk left behind it, and on even ground.
##   godot --headless -- --radius=0 --far=0 --parking=lots --at=LON,LAT [--around=1]
## The painted spaces of parking lots (ParkingLots) in the tiles around: none in a building, on a street or its
## sidewalk, or over another; and the cars: those of lots in a space, none parked on the pavement of a street,
## no two in each other (crashed ones touch).

const ROOM := 2.4                    ## of sidewalk between a spot's bay and a building


func run(game: Node3D, _args: Dictionary) -> void:
	var streamer: WorldStreamer = game.streamer
	if String(_args.get("parking", "")) == "lots":
		_lots(game, int(_args.get("around", "1")))
		return
	await get_tree().create_timer(0.5).timeout
	while streamer.pending_count() > 0:
		await get_tree().process_frame
		OS.delay_msec(3)
	var bad := {}
	var spots := 0
	var bays := 0
	var slanted := 0
	for k: Vector2i in streamer._loaded:
		var res: Dictionary = streamer._loaded[k]
		if not res.has("ride") or not res.has("parking"):
			continue
		var edges: Dictionary = res.ride.edges
		bays += edges.bays.size()
		spots += res.parking.size()
		var poles := PackedVector2Array()
		var signs := StreetSigns.read(k.x, k.y)
		for post: Dictionary in signs.posts:
			poles.append(post.at)
		for set_: Dictionary in signs.lights:
			poles.append_array(set_.poles)
		var tell := func(what: String, at: Vector2) -> void:
			var ll := streamer.catalog.world_to_lonlat(Vector2(k.x * 1000.0 + at.x, (k.y + 1) * 1000.0 - at.y))
			if not bad.has(what):
				bad[what] = []
			bad[what].append("%.5f,%.5f" % [ll.x, ll.y])
		var shapes: Array[PackedVector2Array] = []
		for spot: Dictionary in res.parking:
			slanted += 1 if spot.long < StreetParking.ALONG else 0
			var shape := StreetParking.corners(spot)
			for p in shape:
				if StreetParking.lift_at(edges, p) < 0.0:
					tell.call("out of its bay", spot.at)
					break
			for l: Dictionary in edges.lines:
				if l.lane and l.has("box") and (l.box as Rect2).has_point(spot.at):
					for q in l.pts.size() - 1:
						var hits := Geometry2D.get_closest_points_between_segments(shape[0], shape[1], l.pts[q], l.pts[q + 1])
						var more := Geometry2D.get_closest_points_between_segments(shape[2], shape[3], l.pts[q], l.pts[q + 1])
						if minf(hits[0].distance_to(hits[1]), more[0].distance_to(more[1])) < l.half - 0.1:
							tell.call("on a street", spot.at)
							break
			for p in poles:
				if Geometry2D.is_point_in_polygon(p, shape):
					tell.call("pole", spot.at)
			for other in shapes:
				if other[0].distance_to(shape[0]) < 12.0 and not Geometry2D.intersect_polygons(other, shape).is_empty():
					tell.call("over another", spot.at)
			shapes.append(shape)
			var low := INF
			var high := -INF
			for p in shape:
				var z: float = RideSurface.sample(res.data, res.ride, p.x, p.y, MapTileBuilder.height_at(res.data, p.x, p.y) + 1.0)[0]
				low = minf(low, z - MapTileBuilder.height_at(res.data, p.x, p.y))
				high = maxf(high, z - MapTileBuilder.height_at(res.data, p.x, p.y))
			if high - low > 0.05:
				tell.call("not even", spot.at)
		for b: Dictionary in edges.bays:
			for wide in Geometry2D.offset_polygon(b.ring, ROOM, Geometry2D.JOIN_ROUND):
				for house: PackedVector2Array in StreetEdges._houses(res.occ, b.box.grow(ROOM)):
					if not Geometry2D.intersect_polygons(wide, house).is_empty():
						tell.call("no room to walk", house[0])
	for what: String in bad:
		print("AUTOTEST parking: %d %s, such as %s" % [bad[what].size(), what, " ".join(bad[what].slice(0, 4))])
	print("AUTOTEST parking: %d spots (%d slanted) in %d bays: %s" % [spots, slanted, bays, "OK" if bad.is_empty() else "bad"])
	get_tree().quit(0 if bad.is_empty() else 1)


static func _car_box(car: Dictionary, more: float) -> PackedVector2Array:
	var shape := CarCatalog.shape(car.kind)
	var way := Vector2(-sin(car.yaw), -cos(car.yaw)) * (float(shape.long) * 0.5 + more)
	var side := way.normalized().orthogonal() * (float(shape.wide) * 0.5 + more)
	return PackedVector2Array([car.at + way + side, car.at - way + side, car.at - way - side, car.at + way - side])


func _lots(game: Node3D, around: int) -> void:
	var streamer: WorldStreamer = game.streamer
	var c := streamer.tile_of(streamer.to_world(game.player.global_position))
	while streamer.catalog.status(c) == MapCatalog.NEED_PACK:
		await get_tree().process_frame
	var bad := {}
	var count := {"spaces": 0, "with lines": 0, "rows": 0, "for the disabled": 0, "arrows": 0, "bars": 0, "tips": 0, "triangles": 0,
		"cars": 0, "in a space": 0, "touching": 0}
	var hows := {}
	var touching := []
	for j in range(-around, around + 1):
		for i in range(-around, around + 1):
			var k := c + Vector2i(i, j)
			if streamer.catalog.status(k) != MapCatalog.TILE:
				continue
			var src := WorldStreamer._source(streamer.catalog, k)
			if src.is_empty():
				continue
			var res := MapTileBuilder.build(src, MapTileBuilder.LOD_NEAR, streamer.assets.shared)
			var lots: Dictionary = res.get("lot_plan", {})
			var edges: Dictionary = res.ride.edges
			var tell := func(what: String, at: Vector2) -> void:
				var ll := streamer.catalog.world_to_lonlat(Vector2(k.x * 1000.0 + at.x, (k.y + 1) * 1000.0 - at.y))
				if not bad.has(what):
					bad[what] = []
				bad[what].append("%.5f,%.5f" % [ll.x, ll.y])
			var cells := {}
			for s: Dictionary in lots.get("stalls", []):
				count["spaces"] += 1
				count["with lines"] += int(s.paint)
				count["for the disabled"] += int(s.kind == ParkingLots.DISABLED)
				var shape := ParkingLots.corners(s.at, s.e, s.o, ParkingLots.STALL - 0.2, ParkingLots.STALL_LONG - 0.2)
				for p in shape:
					if InteriorBuilder._inside_other(res.occ, p, -1):
						tell.call("space in a building", s.at)
						break
				for p in shape:
					if StreetEdges.lift_at(edges, p) >= 0.0 or StreetParking.lift_at(edges, p) >= 0.0:
						tell.call("space on the sidewalk or in a bay of a street", s.at)
						break
				var cell := Vector2i((s.at as Vector2) / 8.0)
				for y in range(-1, 2):
					for x in range(-1, 2):
						for other: PackedVector2Array in cells.get(cell + Vector2i(x, y), []):
							if not Geometry2D.intersect_polygons(shape, other).is_empty():
								tell.call("space over another", s.at)
				cells[cell] = cells.get(cell, []) + [shape]
			count["rows"] += (lots.get("rows", []) as Array).size()
			for m: Dictionary in lots.get("marks", []):
				count[{"arrow": "arrows", "bar": "bars", "tip": "tips"}[m.what]] += 1
			for m: ArrayMesh in res.get("lots", []):
				count["triangles"] += m.get_faces().size() / 3
			var boxes := {}
			for car: Dictionary in res.get("cars", []):
				count["cars"] += 1
				hows[car.how] = int(hows.get(car.how, 0)) + 1
				var shape := _car_box(car, -0.02)
				if car.how in ["lot", "shop", "new", "house"]:
					for p: Vector2 in [car.at, shape[0], shape[1], shape[2], shape[3]]:
						if StreetEdges.paved_at(edges, p) and StreetParking.lift_at(edges, p) < 0.0:
							tell.call("%s car parked on the pavement of a street" % car.how, car.at)
							break
				if not ParkingLots.stall_at(lots, car.at).is_empty():
					count["in a space"] += 1
					if ParkingLots.stall_at(lots, car.at).kind == ParkingLots.AISLE and car.how in ["lot", "shop", "new", "house"]:
						tell.call("%s car parked on the hatched strip of a space for the disabled" % car.how, car.at)
				var cell := Vector2i((car.at as Vector2) / 8.0)
				var near := _car_box(car, 0.15)
				for y in range(-1, 2):
					for x in range(-1, 2):
						for other: Array in boxes.get(cell + Vector2i(x, y), []):
							if not Geometry2D.intersect_polygons(shape, other[0]).is_empty():
								tell.call("cars in each other", car.at)
							elif not Geometry2D.intersect_polygons(near, other[1]).is_empty():
								count["touching"] += 1
								var ll := streamer.catalog.world_to_lonlat(Vector2(k.x * 1000.0 + car.at.x, (k.y + 1) * 1000.0 - car.at.y))
								touching.append("%.5f,%.5f" % [ll.x, ll.y])
				boxes[cell] = boxes.get(cell, []) + [[shape, near]]
	for what: String in bad:
		print("AUTOTEST lots: %d %s, such as %s" % [bad[what].size(), what, " ".join(bad[what].slice(0, 5))])
	print("  crashed at %s" % " ".join(touching.slice(0, 12)))
	print("AUTOTEST lots: %s; cars %s: %s" % [count, hows, "OK" if bad.is_empty() and count["spaces"] > 0 else "bad"])
	get_tree().quit(0 if bad.is_empty() and count["spaces"] > 0 else 1)
