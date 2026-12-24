class_name AllMartTest
extends Node
## Builds the All-Marts (or Weijers) whose map data is on this machine, without showing them, and reports what is
## missing or can't be reached. Run with `--headless -- --allmart=scan [--from=0 --to=94]`; --draw=DIR
## saves a floor plan of each. `--allmart=pads --out=../tools/allmart_pads.json` see _pads().
## With --chain=weijer the Weijers.
## A store is fine with its entrances (a back door only where the ground isn't too low for one), a way into the stock room and every small room, and enough in
## each department.

const ROOMS := ["am_cooler", "am_crew", "am_office", "am_restroom"]


var _draw_to := ""


func run(main: Node, args: Dictionary) -> void:
	_draw_to = args.get("draw", "")
	var data := AllMart.stores_of(maxi(0, ["allmart", "weijer", "speedball"].find(args.get("chain", ""))))
	var stores: Array = data.stores
	var shared: Dictionary = WorldAssets.new(0.1).shared
	if args.allmart == "pads":
		_pads(main.streamer.catalog, stores, args.get("out", ""))
		get_tree().quit()
		return
	var bad := 0
	var done := 0
	for n in stores.size():
		if n < int(args.get("from", "0")) or n >= int(args.get("to", "999")) or (args.has("only") and not str(n) in args.only.split(",")):
			continue
		var s: Array = stores[n]
		# Its building may be stored on the tile next to the point.
		for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := Vector2i(floori(float(s[0]) / 1000.0), floori(float(s[1]) / 1000.0)) + o
			var t: Dictionary = WorldStreamer._source(main.streamer.catalog, k)
			if t.is_empty():
				break
			var before := Time.get_ticks_msec()
			var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, shared)
			var ms := Time.get_ticks_msec() - before
			var at := McFatface._local(t, s[0], s[1])
			var amts: Array = t.get("amt", []).filter(func(a): return a.at.distance_to(at) < 1.0)
			if amts.is_empty():
				continue
			done += 1
			var trouble := _check(t, tile, amts[0], n, k, ms)
			bad += int(not trouble.is_empty())
			break
	print("ALLMART stores=%d bad=%d" % [done, bad])
	get_tree().quit()


## Find the stores that the ground comes through, on the tile that holds them and the ones around it, and
## write where it has to go down and how far. Needs the map data of all stores, and "pads" still empty.
## Then run tools/allmart.py again with the file.
func _pads(catalog: MapCatalog, stores: Array, file: String) -> void:
	AllMart.stores_near(Vector2i.ZERO)      # reads the files
	AllMart._pads = []
	var pads := []
	for n in stores.size():
		var s: Array = stores[n]
		for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := Vector2i(floori(float(s[0]) / 1000.0), floori(float(s[1]) / 1000.0)) + o
			var t: Dictionary = WorldStreamer._source(catalog, k)
			if t.is_empty() or t.get("open_water", false):
				continue
			var bi := McFatface._building_at(t.vec.get("buildings", []), McFatface._local(t, s[0], s[1]))
			if bi < 0:
				continue
			var ring := InteriorBuilder._ring(t.vec.buildings[bi])
			var tiles := {Vector2i.ZERO: t}
			var ground := func(p: Vector2) -> float:
				var d := Vector2i(floori(p.x / 1000.0), floori(p.y / 1000.0))
				if not tiles.has(d):
					tiles[d] = WorldStreamer._source(catalog, k + Vector2i(d.x, -d.y))
				return MapTileBuilder.height_at(tiles[d], p.x - d.x * 1000.0, p.y - d.y * 1000.0) if tiles[d].has("h") else -INF
			var box := Rect2(ring[0], Vector2.ZERO)
			var around := []
			for wide: PackedVector2Array in Geometry2D.offset_polygon(ring, 30.0):
				for q in wide.size():
					for m in ceili(wide[q].distance_to(wide[(q + 1) % wide.size()]) / 5.0):
						around.append(ground.call(wide[q].move_toward(wide[(q + 1) % wide.size()], m * 5.0)))
			for p in ring:
				box = box.expand(p)
			around.sort()
			var high := -INF
			for y in range(int(box.position.y), int(box.end.y), 4):
				for x in range(int(box.position.x), int(box.end.x), 4):
					if Geometry2D.is_point_in_polygon(Vector2(x, y), ring):
						high = maxf(high, ground.call(Vector2(x, y)))
			var usual: float = around[around.size() / 2]
			var floor_ := InteriorBuilder.floor_level(ring, t)
			var pad := []
			if maxf(high, floor_) - usual > 2.0 and absf(InteriorBuilder._signed_area(ring)) > 1000.0:
				pad = [snappedf(usual, 0.01), 25.0]           # an old hill under a big store
			elif high > floor_ - 0.07:
				pad = [snappedf(floor_ - 0.12, 0.01), 8.0]
			# Nor should there be a flight of steps to the entrances.
			AllMart.prepare(t)
			var b: Dictionary = t.vec.buildings[bi]
			if b.has("amt"):
				var cut := InteriorBuilder._ring(b)
				var outside := 0.0
				var low := INF
				var ins: Array = b.amt.doors.filter(func(d): return d[2] == "in")
				for d: Array in ins:
					var at_door := float(InteriorBuilder._door_at(cut, InteriorBuilder._signed_area(cut), d[0], d[1], floor_, t).ground)
					outside += at_door / ins.size()
					low = minf(low, at_door)
				if usual > floor_ - 2.0 and floor_ - outside > 0.8:
					pad = [snappedf(outside + 0.2, 0.01), 8.0]
				if minf(floor_, pad[0] + 0.12 if not pad.is_empty() else INF) - low > 1.1:
					pad = [snappedf(outside + 0.1, 0.01), -10.0]          # on a slope
			if not pad.is_empty():
				print("  %d %s: floor %.2f, ground up to %.2f, %.2f around it: %s" % [n, k, floor_, high, usual, pad])
				for p in ring:
					pad.append_array([snappedf(k.x * 1000.0 + p.x, 0.1), snappedf((k.y + 1) * 1000.0 - p.y, 0.1)])
				pads.append(pad)
			break
	if file != "":
		FileAccess.open(file, FileAccess.WRITE).store_string(JSON.stringify(pads).replace("],[", "],\n["))


func _check(t: Dictionary, tile: Dictionary, amt: Dictionary, n: int, k: Vector2i, tile_ms: int) -> Array:
	var b: Dictionary = t.vec.buildings[amt.bi]
	var plan: Dictionary = tile.doors[amt.bi]
	var trouble := []
	if plan.is_empty():
		print("  %d %s: no way in" % [n, k])
		return ["door"]
	var doors := InteriorBuilder.all_doors(plan).map(func(d): return d.get("use", "other"))
	var before := Time.get_ticks_msec()
	var r := InteriorBuilder.build(b, t, plan)
	var ms := Time.get_ticks_msec() - before
	var places := {}
	var pieces := 0
	var rooms := []
	var containers := 0
	var maker := {}
	for e: Dictionary in r.get("homes", []):
		if e.has("pieces"):
			for p: Dictionary in e.pieces:
				places[p.place] = int(places.get(p.place, 0)) + 1
				pieces += 1
			maker = HomeFurnish.build([e])
			containers += maker.get("containers", []).size()
		else:
			rooms.append(String(e.get("use", "")))
	var station: bool = amt.brand == Speedball.BRAND
	if doors.count("in") < (1 if station else 2):
		trouble.append("no entrance")
	for room: String in (["am_back", "am_restroom"] if station else ROOMS):
		if not room in rooms:
			trouble.append("no " + room)
	var small: bool = AllMart.is_weijer(amt) and amt.wide * (amt.back - amt.front) < 11000.0        # little but food
	for place: Array in [["counter", 4], ["coolers", 2], ["hot", 3], ["snacks", 2], ["front", 1]] if station else ([["stock", 12], ["front", 20], ["dairy", 4], ["meat", 2], ["produce", 6], ["frozen", 8], ["service", 2]] if small else
			[["stock", 25], ["front", 30], ["dairy", 5], ["meat", 3], ["produce", 6], ["clothing", 10], ["electronics", 10], ["garden", 4], ["service", 2]]):
		if int(places.get(place[0], 0)) < int(place[1]):
			trouble.append("%s %d" % [place[0], places.get(place[0], 0)])
	if _draw_to != "":
		_draw(b, r, "%s/%02d.png" % [_draw_to, n])
	print("  %d %s bi=%d %.0f m2, %.0f x %.0f (bulk %.0f to %.0f), style %d, doors %s, %d pieces, %d containers, sign %s, garden %s, tile %d ms, inside %d ms%s" % [n, k, amt.bi,
		absf(InteriorBuilder._signed_area(InteriorBuilder._ring(b))), amt.wide, amt.deep, amt.front, amt.back, amt.style, "+".join(doors), pieces, containers, not amt.sign.is_empty(), "garden" in doors, tile_ms, ms,
		" steps " + " ".join(InteriorBuilder.all_doors(plan).map(func(d): return "%.1f" % (d.floor - d.ground))) + ("" if trouble.is_empty() else "   TROUBLE " + ", ".join(trouble))])
	return trouble


## Floor plan, 5 pixels per meter, the front wall at the bottom: pieces by department, lighter in front.
func _draw(b: Dictionary, r: Dictionary, file: String) -> void:
	var fr := InteriorBuilder.Frame.new(InteriorBuilder._ring(b))
	var ring := PackedVector2Array()
	for p in InteriorBuilder._ring(b):
		ring.append(fr.to_f(p))
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	box = box.grow(2.0)
	var img := Image.create_empty(int(box.size.x * 5.0), int(box.size.y * 5.0), false, Image.FORMAT_RGB8)
	img.fill(Color(0.1, 0.1, 0.12))
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if Geometry2D.is_point_in_polygon(box.position + Vector2(x, y) / 5.0, ring):
				img.fill_rect(Rect2i(x, y, 2, 2), Color(0.35, 0.35, 0.35))
	for e: Dictionary in r.get("homes", []):
		if not e.has("pieces"):
			img.fill_rect(Rect2i((e.room.box.position - box.position) * 5.0, e.room.box.size * 5.0), Color(0.6, 0.6, 0.75))
			continue
		for p: Dictionary in e.pieces:
			var c := Color.from_hsv(absi(hash(p.place)) % 97 / 97.0, 0.75, 0.9)
			var at := Rect2i((p.at.position - box.position) * 5.0, p.at.size * 5.0)
			img.fill_rect(at, c)
			var mid: Vector2 = p.at.get_center() + RoomSurvey.inward(p.side) * float(p.s.z) * 0.4
			img.fill_rect(Rect2i(Vector2i((mid - box.position) * 5.0) - Vector2i.ONE, Vector2i(3, 3)), Color.WHITE)
	img.save_png(file)
