class_name HospitalTest
extends Node
## Builds the real hospitals (see Hospital) whose map data is on this machine, without showing them, and reports what is
## missing or can't be reached. Run with `--headless -- --radius=0 --far=0 --hospital=scan [--only=dearborn] [--part=0/4] [--from=100]`;
## --draw=DIR saves the lowest floors of each as a picture, --furnish=1 puts the furniture in as well.
## `--hospital=views --only=hurley --shot=out.png [--rooms=hp_or,hp_icu] [--each=1]` (with a display) takes pictures in rooms of each use.
## `--hospital=outside --only=hurley,dearborn --shot=out.png [--look=er,main,sign,pad,whole,name]` takes them from outside.
## `--fixed-fps 60 -- --hospital=walk --only=hurley [--count=12]` walks through openings between wings, on any floor; --why=1 says what is in the way.
## `--headless -- --radius=0 --far=0 --hospital=names [--every=10] [--all=1]` looks for names on the walls that are over windows.
## A hospital is fine with all its wings there, its entrances, every room within reach, and furniture that can be searched.

## Tests of other sets of real buildings go on from here: _which(), _word(), _must(), _ways().

const COLORS := {"hp_hall": Color(0.75, 0.75, 0.72), "hp_ward": Color(0.45, 0.65, 0.9), "office": Color(0.6, 0.6, 0.5), "hp_lobby": Color(0.95, 0.8, 0.3), "hp_erwait": Color(0.95, 0.35, 0.3)}


## Which set of Hospital's this looks at.
func _which() -> String:
	return Hospital.KIND


## Its argument on the command line.
func _word() -> String:
	return "hospital"


## The entrances each has.
func _ways() -> Array:
	return ["main", "er"]


func run(main: Node, args: Dictionary) -> void:
	var what := _what(args)
	if what in ["views", "outside"]:
		if what == "views":
			await _views(main, args)
		else:
			await _outside(main, args)
		get_tree().quit()
		return
	if what == "overlaps":
		_overlaps(main.streamer.catalog, args)
		get_tree().quit()
		return
	if what == "names":
		_names(main.streamer.catalog, args)
		get_tree().quit()
		return
	if what == "walk":
		await _walk(main, args)
		get_tree().quit()
		return
	var shared: Dictionary = WorldAssets.new().shared
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	var bad := 0
	var done := 0
	var list := _sites()
	for hi in list.size():
		var h: Dictionary = list[hi]
		if hi < int(args.get("from", "0")) or hi >= int(args.get("to", "99999")) or hi % int(part[1]) != int(part[0]) or hi % int(args.get("every", "1")) != 0 or args.has("only") and not _fits(h, args):
			continue
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		done += 1
		bad += int(not _check(main.streamer.catalog, h, tiles.keys(), shared, args).is_empty())
	for use: String in have:
		print("  %-12s %4d rooms, %3d%% with %s, %.1f pieces" % [use, have[use][0], 100 * have[use][1] / have[use][0], _must().get(use, "-"), float(have[use][2]) / have[use][0]])
	print("%sS done=%d bad=%d" % [_word().to_upper(), done, bad])
	get_tree().quit()


## Buildings of the map that stand in a wing: their walls would be in its rooms.
func _overlaps(catalog: MapCatalog, args: Dictionary) -> void:
	var count := 0
	var list := _sites()
	for h: Dictionary in list:
		if args.has("only") and not _fits(h, args):
			continue
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		for k: Vector2i in tiles:
			var t: Dictionary = WorldStreamer._source(catalog, k)
			Skywalks.prepare(t)
			McFatface.prepare(t)
			AllMart.prepare(t)
			Mall.prepare(t)
			WeedShop.prepare(t)
			Hospital.prepare(t)
			var wings := []
			for b: Dictionary in t.vec.buildings:
				if Hospital.is_wing(b) and b.hosp.h.key == h.key:
					var ring := InteriorBuilder._ring(b)
					for w: Array in wings:
						if (w[1] as Rect2).intersects(Hospital._box(ring)):
							for piece: PackedVector2Array in Geometry2D.intersect_polygons(ring, w[0]):
								var a := absf(InteriorBuilder._signed_area(piece))
								if a > 1.0:
									count += 1
									print("  %s: wings %s and %s (%d_%d_%d) are %.1f m2 in each other" % [h.n, w[2], b.hosp.id, k.x, k.y, b.hosp.bi, a])
					wings.append([ring, Hospital._box(ring), b.hosp.id])
			for bi in t.vec.buildings.size():
				var b: Dictionary = t.vec.buildings[bi]
				if Hospital.is_wing(b):
					continue
				var ring := InteriorBuilder._ring(b)
				var box := Hospital._box(ring)
				var both := 0.0
				var ids := []
				for w: Array in wings:
					if (w[1] as Rect2).intersects(box):
						for piece: PackedVector2Array in Geometry2D.intersect_polygons(ring, w[0]):
							both += absf(InteriorBuilder._signed_area(piece))
						ids.append(w[2])
				var own := absf(InteriorBuilder._signed_area(ring))
				if both > 1.0:
					count += 1
					print("  %s: building %d_%d_%d (%s, %.0f m2, %.0f high%s) is %.0f m2 = %d%% in %s" % [h.n, k.x, k.y, bi, b.get("c", "?"), own, float(b.t) - float(b.b), ", on supports" if b.has("g") else "", both, 100.0 * both / own, ids])
	print("OVERLAPS %d" % count)


## The names on the walls: is one in front of windows, or of what is over a door?
func _names(catalog: MapCatalog, args: Dictionary) -> void:
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	var count := {"sites": 0, "names": 0, "none": 0, "over windows": 0, "on walls of glass": 0}
	var small := 0
	var list := _sites()
	for hi in list.size():
		var h: Dictionary = list[hi]
		if hi % int(part[1]) != int(part[0]) or hi % int(args.get("every", "1")) != 0 or args.has("only") and not _fits(h, args):
			continue
		count.sites += 1
		var names := 0
		for k: Vector2i in _tiles(h):
			var t := WorldStreamer._source(catalog, k)
			if t.is_empty():
				continue
			# As MapTileBuilder.build() does it.
			Stadium.prepare(t)
			Skywalks.prepare(t)
			Hospital.level(t)
			Hospital.uncover(t)
			Hospital.prepare(t)
			Justice.prepare(t)
			var buildings: Array = t.vec.buildings
			var grid := InteriorBuilder.road_grid(t.vec.get("roads", []))
			var occ := InteriorBuilder.building_grid(buildings)
			var plans := []
			plans.resize(buildings.size())
			var wings := []
			for bi in buildings.size():
				var b: Dictionary = buildings[bi]
				if Hospital.is_wing(b) and b.hosp.h.key == h.key:
					plans[bi] = InteriorBuilder.plan_building(b, t, grid, [], occ, bi)
					Facade.plan(b, t, plans[bi], bi, occ)
					wings.append(bi)
			var o := _exterior()
			o._land = t
			o._occ = occ
			if "_school" in o:
				o._school = h
			for f: Array in o._name_places(h, wings, plans):
				names += 1
				var half: float = f[4] * HospitalExterior.LETTER * f[6] * 0.5 + f[4] * 0.6
				var look: Dictionary = plans[f[8]].get("facade", {})
				var board := Rect2(f[10] - half, f[3] - f[7] * 0.5 - float(look.get("floor", 0.0)), half * 2.0, f[7])
				var over := 0
				if not look.is_empty():
					for r: Rect2 in Facade.openings(look, look.walls[f[9]]):
						over += int(r.intersects(board))
				var glass: bool = not look.is_empty() and int(look.walls[f[9]].u) == Facade.CURTAIN
				count["on walls of glass" if glass else "over windows"] += int(over > 0)
				if over > 0 and not glass or args.has("all"):
					print("  %d %s: %s in letters of %.2f m, %.1f to %.1f m up a wall of %.1f m, over %d windows" % [hi, h.n, f[5], f[4], board.position.y, board.end.y, float(look.get("top", 0.0)), over])
				small += int(f[4] < 0.34)
		count.none += int(names == 0)
		count.names += names
	print("NAMES ", count, ", %d in small letters" % small)


## What builds the outside.
func _exterior() -> HospitalExterior:
	return HospitalExterior.new()


func _what(args: Dictionary) -> String:
	return args[_word()]


## Is it one of those --only asks for: with this in its name, or with exactly this name after a ":".
static func _fits(h: Dictionary, args: Dictionary) -> bool:
	var only := String(args.only).to_lower()
	if only.begins_with("@"):                    # an airport, and what kind of building there
		return String(h.get("c", "")).to_lower() == only.substr(1).get_slice(":", 0) and (not ":" in only or String(h.k) == only.get_slice(":", 1))
	var name_ := String(h.n).to_lower()
	return name_ == only.substr(1) if only.begins_with(":") else name_.contains(only)


func _sites() -> Array:
	return Hospital.all(_which())


## What a kind of room is there for.
func _must() -> Dictionary:
	return HospitalFurnish.MUST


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
			if not Hospital.is_wing(b) or b.hosp.h.key != h.key:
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
			if int(r.get("closed", 0)) > 0:
				print("     %d closed rooms in %s, %s, %d floors" % [r.closed, b.hosp.id, b.hosp.w.u, b.hosp.w.f])
			for d: Dictionary in InteriorBuilder.all_doors(plan):
				if absf(float(d.floor) - float(d.ground)) > 0.9 and d.get("use", "") in _ways() + ["side"]:
					print("     %s door of %s is %.2f m over the ground" % [d.use, b.hosp.id, float(d.floor) - float(d.ground)])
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
		if not made.has("%s_%d_0" % [h.key, bi]):
			trouble.append("building %d is not on the map" % bi)
	if no_way > 0:
		trouble.append("%d without a way in" % no_way)
	if closed > 0:
		trouble.append("%d closed rooms" % closed)
	for use: String in _ways():
		if h[use] is Array and args.has("front"):
			for k: Vector2i in tiles:
				var t: Dictionary = WorldStreamer._source(catalog, k)
				var c := McFatface._local(t, float(h.x) + h[use][0], float(h.y0) + h[use][1])
				var d := Hospital._way(h[use][2])
				Hospital.prepare(t)
				for b: Dictionary in t.vec.get("buildings", []):
					if not Hospital.is_wing(b):
						var ring := InteriorBuilder._ring(b)
						for far: float in [2.0, 5.0, 8.0, 12.0]:
							if Geometry2D.is_point_in_polygon(c + d * far, ring):
								print("   FRONT %s %s at %d m: class %s, %.0f m2, %.1f high, gable %s" % [h.n, use, far, b.c, absf(InteriorBuilder._signed_area(ring)), float(b.t) - float(b.b), b.has("g")])
								break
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
	var fine: bool = not _must().has(e.use) or list.any(func(p): return _must()[e.use] in p.d.g or p.d.k == _must()[e.use] or (e.use in ["fs_kitchen", "mb_galley"] and p.d.k == "fs_table") or (e.use in ["fs_rest", "mb_rest"] and "toilet" in p.d.g) or (e.use == "mb_gear" and p.d.k in ["mb_helmets", "mb_jackets"]) or (e.use == "mb_bunk" and p.d.k == "mb_rack"))
	have[e.use][1] += int(fine)
	if not fine:
		print("     no %s in a %s of %.0f m2, %.1f x %.1f m, %d pieces" % [_must()[e.use], e.use, e.room.area, e.room.box.size.x, e.room.box.size.y, list.size()])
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


func _views(main: Node, args: Dictionary) -> void:
	var assets := WorldAssets.new()
	var want: PackedStringArray = args.get("rooms", "").split(",", false)
	var each := int(args.get("each", "1"))
	(main.get_node("Sun") as Node3D).visible = false
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 76
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	var had := {}
	for h: Dictionary in _sites():
		if not _fits(h, args):
			continue
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		for k: Vector2i in tiles:
			var t: Dictionary = WorldStreamer._source(main.streamer.catalog, k)
			var out := MapTileBuilder.build(t, MapTileBuilder.LOD_FAR, assets.shared)
			for bi in t.vec.buildings.size():
				var b: Dictionary = t.vec.buildings[bi]
				if not Hospital.is_wing(b) or b.hosp.h.key != h.key or (out.doors[bi] as Dictionary).is_empty():
					continue
				if not want.is_empty() and Array(want).all(func(u): return int(had.get(u, 0)) >= each):
					return
				var r := InteriorBuilder.build(b, t, out.doors[bi])
				var chosen := []
				for e: Dictionary in r.get("homes", []):
					if int(e.k) <= 1 and (want.is_empty() or e.use in want) and int(had.get(e.use, 0)) < each and float(e.room.area) > 5.0:
						had[e.use] = int(had.get(e.use, 0)) + 1
						chosen.append(e)
				if not chosen.is_empty():
					await _look_into(r, chosen, assets, cam, String(args.path).replace(".png", ""))


func _look_into(r: Dictionary, rooms: Array, assets: WorldAssets, cam: Camera3D, path: String) -> void:
	var c: Vector2 = rooms[0].c
	var node := Node3D.new()
	const UP := 900.0              # (above the landscape)
	node.position = Vector3(-c.x, UP, -c.y)
	add_child(node)
	var mi := MeshInstance3D.new()
	mi.mesh = r.mesh
	mi.material_override = assets.interior_material
	node.add_child(mi)
	node.add_child(FurnitureStreamer._node(HomeFurnish.build(rooms)))
	for e: Dictionary in rooms:
		var h := HomeFurnish.furnisher(e)
		h.furnish(e)
		var s: RoomSurvey = h.s
		s.reach.cut_off(h._solids)
		var spots := s.reach.spots()
		# The heart of the room: the biggest thing in it.
		var mid := s.box.get_center()
		var big := 0.0
		for p: Dictionary in h.pieces:
			if _must().get(e.use, "") in p.d.g and float(p.s.x * p.s.z) > big:
				big = p.s.x * p.s.z
				mid = (p.at as Rect2).get_center().lerp(mid, 0.4)
		if spots.is_empty():
			spots = [mid + Vector2(2, 0)]
		spots.sort_custom(func(a, b): return absf(a.distance_to(mid) - 4.2) < absf(b.distance_to(mid) - 4.2))
		var a := s.frame.to_uv(spots[0])
		var b := s.frame.to_uv(mid)
		cam.position = Vector3(a.x - c.x, UP + float(e.z) + 1.75, a.y - c.y)
		cam.look_at(Vector3(b.x - c.x, UP + float(e.z) + 0.95, b.y - c.y))
		RenderingServer.render_loop_enabled = true
		for _f in 3:
			await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var file := "%s_%s_%d.jpg" % [path, String(e.use).substr(3), hash(e.seed) % 1000]
		get_viewport().get_texture().get_image().save_jpg(file, 0.9)
		print("Saved ", file, "  ", h.pieces.map(func(p): return p.d.id))
	node.queue_free()


## Where to look at one from: [[what, point, way it faces, height to look at, how far, how high the eye], ...]
func _spots(h: Dictionary) -> Array:
	var spots := []
	for what: String in ["er", "main", "sign"]:
		if h[what] is Array:
			var d := Vector2.from_angle(deg_to_rad(h[what][2] + 24.0))
			spots.append([what, Vector2(h[what][0], h[what][1]), d, 2.6 if what != "sign" else 1.8, {"er": 24.0, "main": 26.0, "sign": 9.0}[what], {"er": 2.2, "main": 3.0, "sign": 1.7}[what]])
	if not h.get("pads", []).is_empty():
		spots.append(["pad", Vector2(h.pads[0][0], h.pads[0][1]), Vector2.from_angle(0.7), 0.0, 20.0, 9.0])
	var c := (h.box as Rect2).get_center() - Vector2(h.x, h.y0)
	var way := Vector2.from_angle(deg_to_rad(h.main[2] + 20.0)) if h.main is Array else Vector2.RIGHT
	spots.append(["whole", c, way, 10.0, 60.0 + (h.box as Rect2).size.length() * 0.62, 60.0])
	return spots


## The tiles a site is on.
func _tiles(h: Dictionary) -> Dictionary:
	var out := {}
	for b: Dictionary in h.bld:
		out[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
	return out


func _outside(main: Node, args: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 62
	cam.far = 4000.0
	add_child(cam)
	cam.current = true
	main.hud.visible = false
	var world: WorldStreamer = main.streamer
	var looks: PackedStringArray = args.get("look", "er,main,sign,pad,whole").split(",")
	for name: String in String(args.only).split(","):
		for h: Dictionary in _sites():
			if not _fits(h, {"only": name}):
				continue
			var tiles := _tiles(h)
			main.player.global_position = world.to_scene(Vector2(h.x, h.y0), 300.0)
			for k: Vector2i in tiles:
				world.load_now(Vector2(k) * Hospital.TILE + Vector2.ONE * 500.0, 0)
			for _f in 5:
				await get_tree().process_frame          # (the world's origin moves along)
			var spots := _spots(h)
			for s: Array in spots:
				if not s[0] in looks:
					continue
				var at: Vector2 = Vector2(h.x, h.y0) + s[1]
				var from: Vector2 = at + s[2] * s[4]
				var g := world.height_at(at)
				var y := world.height_at(from)
				if s[0] == "pad" and int(h.pads[0][2]) == 1:
					for b: Dictionary in h.bld:
						for w: Dictionary in b.w:
							g = maxf(g, float(w.z) + float(w.h)) if Geometry2D.is_point_in_polygon(s[1], _points(w.o)) else g
					y = g
				if is_nan(y) or s[0] == "whole":
					y = g
				cam.global_position = world.to_scene(from, y + s[5])
				cam.look_at(world.to_scene(at, g + s[3]))
				RenderingServer.render_loop_enabled = true
				for _f in 3:
					await RenderingServer.frame_post_draw
				RenderingServer.render_loop_enabled = false
				var file := "%s_%d_%s.jpg" % [String(args.path).replace(".png", ""), h.i, s[0]]
				get_viewport().get_texture().get_image().save_jpg(file, 0.92)
				print("Saved ", file, " ", h.n)
			break


static func _points(o: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in range(0, o.size(), 2):
		out.append(Vector2(o[q], o[q + 1]))
	return out


func _walk(main: Node, args: Dictionary) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	for _f in 10:
		await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	for h: Dictionary in _sites():
		if not _fits(h, args):
			continue
		player.set_flying(true)
		player.global_position = world.to_scene(Vector2(h.x, h.y0), 400.0)
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		for k: Vector2i in tiles:
			world.load_now(Vector2(k) * Hospital.TILE + Vector2.ONE * 500.0, 0)
		var links := []
		for k: Vector2i in tiles:
			for bi in world._loaded[k].doors.size():
				for l: Dictionary in world._loaded[k].doors[bi].get("links", []):
					if not l.has("gate"):          # (see TerminalTest)
						links.append([k, bi, l])
		rng.seed = 7
		for n in range(links.size() - 1, 0, -1):
			var o := rng.randi() % (n + 1)
			var x: Array = links[n]
			links[n] = links[o]
			links[o] = x
		var ok := 0
		var doors := 0
		var tried := 0
		for e: Array in links.slice(0, int(args.get("count", "12"))):
			var k: Vector2i = e[0]
			var l: Dictionary = e[2]
			var floor_: int = int(l.k) + rng.randi() % int(l.n)
			var z := float(world.door_of(k, e[1]).floor) + floor_ * Hospital.step(world.door_of(k, e[1]))
			var c := Vector2(k.x * Hospital.TILE + l.c.x, (k.y + 1) * Hospital.TILE - l.c.y)
			var into := Vector2(l.in.x, -l.in.y)
			player.set_flying(true)
			player.velocity = Vector3.ZERO
			player.global_position = world.to_scene(c + into * 1.1, z + 0.15)
			var mine := "%d_%d_%d" % [k.x, k.y, e[1]]
			var other := "%d_%d_%d" % [l.tile.x, l.tile.y, world.wing_of(l.tile, l.to)]
			var seen := false
			var since := Time.get_ticks_msec()
			while Time.get_ticks_msec() - since < 15000:
				await get_tree().process_frame
				var a: Dictionary = world._interiors.get(mine, {})
				seen = seen or not a.get("shut", {}).is_empty()
				if a.get("node") != null and world._interiors.get(other, {}).get("node") != null:
					break
			await get_tree().process_frame
			doors += int(seen)
			player.global_position = world.to_scene(c + into * 1.1, z + 0.15)
			player.set_look(atan2(l.in.x, l.in.y), 0.0)
			player.set_flying(false)
			player.velocity = Vector3.ZERO
			for _f in 15:
				await get_tree().physics_frame
			player.auto_move = Vector2(0, -1)
			for _f in 70:
				await get_tree().physics_frame
			player.auto_move = Vector2.ZERO
			var w := world.to_world(player.global_position)
			var far := (w - c).dot(-into)
			var y: float = player.global_position.y - world.to_scene(c, z).y
			tried += 1
			if far > 0.6 and absf(y) < 0.4:
				ok += 1
			else:
				var b: Dictionary = world._interiors.get(other, {})
				if args.has("why"):
					var uv := Vector2(w.x - k.x * Hospital.TILE, (k.y + 1) * Hospital.TILE - w.y)
					var src: Dictionary = WorldStreamer._source(world.catalog, k)
					MapTileBuilder.build(src, MapTileBuilder.LOD_FAR, WorldAssets.new().shared)
					var bl: Array = src.vec.buildings
					for bi in bl.size():
						var ring := InteriorBuilder._ring(bl[bi])
						if Hospital._box(ring).grow(1.5).has_point(uv):
							print("    by %d, %s, inside it: %s, %.1f to %.1f" % [bi, bl[bi].get("hosp", {}).get("id", bl[bi].get("c", "") + str(bl[bi].keys())), Geometry2D.is_point_in_polygon(uv, ring), bl[bi].b, bl[bi].t])
					var there := Vector3(-into.x, 0.0, into.y)
					for y0: float in [0.15, 0.5, 1.0, 1.6]:
						for aside: float in [-0.28, 0.0, 0.28]:
							var from := player.global_position + Vector3.UP * y0 + there.rotated(Vector3.UP, PI / 2) * aside
							var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + there * 1.2, player.collision_mask, [player.get_rid()]))
							if not hit.is_empty():
								print("    at %.2f up, %+.2f aside: %s, %.2f m ahead, normal %s" % [y0, aside, hit.collider.get_path(), from.distance_to(hit.position), hit.normal])
				print("  stuck: %s -> %s floor %d, %.2f m through, %.2f up; other has an inside: %s, floors %s, shut %s" % [mine, other, floor_, far, y, not b.get("homes", []).is_empty(), b.get("floors"), world._interiors.get(mine, {}).get("shut", {}).keys()])
		print("WALK %s: %d of %d openings walked through, fire doors seen at %d" % [h.n, ok, tried, doors])
		break
