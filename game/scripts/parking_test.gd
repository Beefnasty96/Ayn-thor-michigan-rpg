class_name ParkingTest
extends Node
## Automated check of the parking spots along streets.
##   godot --headless -- --radius=1 --far=1 --parking=scan --at=LON,LAT
## Every spot has to lie in its bay, off the lanes of the street, clear of buildings, poles and other spots, with
## a sidewalk left behind it, and on even ground.

const ROOM := 2.4                    ## of sidewalk between a spot's bay and a building


func run(game: Node3D, _args: Dictionary) -> void:
	var streamer: WorldStreamer = game.streamer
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
