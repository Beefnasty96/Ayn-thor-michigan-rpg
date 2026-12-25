class_name HospitalTest
extends Node
## Builds the real hospitals (see Hospital) whose map data is on this machine, without showing them, and reports what is
## missing or can't be reached. Run with `--headless -- --radius=0 --far=0 --hospital=scan [--only=dearborn] [--part=0/4] [--from=100]`;
## --draw=DIR saves the lowest floors of each as a picture, --furnish=1 puts the furniture in as well.
## A hospital is fine with all its wings there, its entrances, every room within reach, and furniture that can be searched.

const COLORS := {"hp_hall": Color(0.75, 0.75, 0.72), "hp_ward": Color(0.45, 0.65, 0.9), "office": Color(0.6, 0.6, 0.5), "hp_lobby": Color(0.95, 0.8, 0.3), "hp_erwait": Color(0.95, 0.35, 0.3)}


func run(main: Node, args: Dictionary) -> void:
	var shared: Dictionary = WorldAssets.new(0.1).shared
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	var bad := 0
	var done := 0
	var list := Hospital.all()
	for hi in list.size():
		var h: Dictionary = list[hi]
		if hi < int(args.get("from", "0")) or hi % int(part[1]) != int(part[0]) or args.has("only") and not String(h.n).to_lower().contains(String(args.only).to_lower()):
			continue
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		done += 1
		bad += int(not _check(main.streamer.catalog, h, tiles.keys(), shared, args).is_empty())
	for use: String in have:
		print("  %-12s %4d rooms, %3d%% with %s, %.1f pieces" % [use, have[use][0], 100 * have[use][1] / have[use][0], HospitalFurnish.MUST.get(use, "-"), float(have[use][2]) / have[use][0]])
	print("HOSPITALS done=%d bad=%d" % [done, bad])
	get_tree().quit()


func _check(catalog: MapCatalog, h: Dictionary, tiles: Array, shared: Dictionary, args: Dictionary) -> Array:
	var trouble := []
	var wings := 0
	var no_way := 0
	var closed := 0
	var rooms := 0
	var no_stairs := 0
	var tile_ms := 0
	var inside_ms := 0
	var slowest := 0
	var uses := {}
	var shapes := []
	var containers := 0
	var empty := {}
	var made := {}
	for k: Vector2i in tiles:
		var t: Dictionary = WorldStreamer._source(catalog, k)
		if t.is_empty():
			trouble.append("no map of %s" % k)
			continue
		var before := Time.get_ticks_msec()
		var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, shared)
		tile_ms += Time.get_ticks_msec() - before
		for bi in t.vec.buildings.size():
			var b: Dictionary = t.vec.buildings[bi]
			if not Hospital.is_wing(b) or b.hosp.h.i != h.i:
				continue
			wings += 1
			made[b.hosp.id] = true
			var plan: Dictionary = tile.doors[bi]
			if plan.is_empty():
				no_way += 1
				print("     no way into %s (%d floors, z %.1f), links %s" % [b.hosp.id, b.hosp.w.f, b.hosp.z, b.hosp.links.size()])
				continue
			before = Time.get_ticks_msec()
			InteriorBuilder.debug = args.has("debug")
			var r := InteriorBuilder.build(b, t, plan)
			var ms := Time.get_ticks_msec() - before
			inside_ms += ms
			slowest = maxi(slowest, ms)
			no_stairs += int(int(r.get("floors", 0)) < mini(int(b.hosp.w.f), InteriorBuilder.MAX_FLOORS))
			closed += int(r.get("closed", 0))
			for d: Dictionary in InteriorBuilder.all_doors(plan):
				uses[d.get("use", "?")] = int(uses.get(d.get("use", "?"), 0)) + 1
			for e: Dictionary in r.get("homes", []):
				rooms += 1
				if args.has("furnish"):
					var m := HomeFurnish.build([e])
					containers += m.get("containers", []).size()
					if args.has("pieces"):
						_count(e)
					if m.is_empty():
						empty[e.use] = int(empty.get(e.use, 0)) + 1
			shapes.append([b, k, r])
	for bi in h.bld.size():
		if not made.has("%d_%d_0" % [h.i, bi]):
			trouble.append("building %d is not on the map" % bi)
	if no_way > 0:
		trouble.append("%d without a way in" % no_way)
	if closed > 0:
		trouble.append("%d closed rooms" % closed)
	for use: String in ["main", "er"]:
		if h[use] is Array and not uses.has(use):
			trouble.append("no %s door" % use)
	if args.has("draw"):
		_draw(h, shapes, args.draw)
	print("  %d %s: %d wings, %d rooms, doors %s, %d with closed floors, tiles %d ms, inside %d ms (%d)%s%s" % [h.i, h.n, wings, rooms, uses, no_stairs, tile_ms, inside_ms, slowest,
		", %d containers, empty %s" % [containers, empty] if args.has("furnish") else "", "" if trouble.is_empty() else "   TROUBLE " + ", ".join(trouble)])
	return trouble


static var have := {}               ## use -> [rooms, with what they are for, pieces]


func _count(e: Dictionary) -> void:
	var list: Array = HomeFurnish.furnisher(e).furnish(e)
	if not have.has(e.use):
		have[e.use] = [0, 0, 0]
	have[e.use][0] += 1
	have[e.use][1] += int(not HospitalFurnish.MUST.has(e.use) or list.any(func(p): return HospitalFurnish.MUST[e.use] in p.d.g))
	have[e.use][2] += list.size()


## The lowest floors, 5 pixels a meter: rooms by use, doors white, openings between wings green.
func _draw(h: Dictionary, shapes: Array, dir: String) -> void:
	var box: Rect2 = (h.box as Rect2).grow(6.0)
	const PX := 5.0
	for level in 2:
		var img := Image.create_empty(int(box.size.x * PX), int(box.size.y * PX), false, Image.FORMAT_RGB8)
		img.fill(Color(0.09, 0.09, 0.1))
		for s: Array in shapes:
			var b: Dictionary = s[0]
			var k: Vector2i = s[1]
			var at := func(p: Vector2) -> Vector2: return (Vector2(k.x * 1000.0 + p.x - box.position.x, box.end.y - ((k.y + 1) * 1000.0 - p.y))) * PX
			for e: Dictionary in s[2].get("homes", []):
				if e.k != level:
					continue
				var r: Rect2 = e.room.box
				var c: Color = COLORS.get(e.use, Color.from_hsv(absi(hash(e.use)) % 97 / 97.0, 0.6, 0.75))
				var y := r.position.y + 0.1
				while y < r.end.y - 0.1:
					var x := r.position.x + 0.1
					while x < r.end.x - 0.1:
						if e.room.has_point(Vector2(x, y)):
							_dot(img, at.call(e.room.frame.to_uv(Vector2(x, y))), c, 0)
						x += 0.14
					y += 0.14
			var ring := InteriorBuilder._ring(b)
			for q in ring.size():
				var n := ceili(ring[q].distance_to(ring[(q + 1) % ring.size()]) * PX)
				for i in n:
					_dot(img, at.call(ring[q].lerp(ring[(q + 1) % ring.size()], float(i) / n)), Color(0.95, 0.95, 0.95), 0)
			for l: Dictionary in b.hosp.links:
				if level >= l.k and level < l.k + l.n:
					_dot(img, at.call(l.c), Color(0.2, 0.95, 0.3), 3)
		img.save_png("%s/%03d_%d.png" % [dir, h.i, level])


static func _dot(img: Image, p: Vector2, c: Color, r: int) -> void:
	for y in range(int(p.y) - r, int(p.y) + r + 1):
		for x in range(int(p.x) - r, int(p.x) + r + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, c)
