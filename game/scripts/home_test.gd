class_name HomeTest
extends Node3D
## Checks and pictures of furnished homes, from the map tiles that come with the game:
##   godot --headless -- --homes=scan [--from=0 --to=8]      furnish every home of those tiles and look for
##                                                           furniture in the way, in walls or out of reach
##                                    --kind=office          the same for offices, and those in shops, clinics, ...
##                                    --kind=mcfatface       ... and for McFatface, in every building of the right size
##                                    --kind=mcfatface --real=all|shared    the real ones in the downloaded map packs
##                                    --kind=mcfatface --chain=clownbitch    the same for Clown Bitch (tacoshell: Taco Shell, burgerqueen: Burger Queen)
##                                    --places=1             ... and where their doors and rooms are
##                                    --kind=weed            ... and for 420 Blaze It and Pothead Express, likewise
##                                    --kind=gunpawn         ... and for the gun stores and pawn shops, likewise
##   godot -- --homes=house --shot=out.png [--skip=3] [--count=1] [--min=80] [--taste=5] [--only=kitchen1,living1]
##       --full=1: with --only, the other rooms have their furniture too: for halls without walls between their parts
##   godot -- --homes=gunpawn --real=all --tile=758,236 --building=63 --shot=out.png     ... of a real shop in a downloaded map pack
##                                                           plans and rooms of a house (apartment, garage, shed, office, bank ...)
##   godot -- --enter=house --search=1 [--shot=out.png]      in the game itself: stand before everything in the
##                                                           house that can be searched and open its menu
##   godot --headless -- --enter=house --search=12           ... and in 11 more homes around it (--draw=1: plans of what fails)

const SEATS := ["chair", "stool", "office_chair", "swivel", "guest_chair", "beam_seat", "mf_chair", "cb_chair", "ts_chair", "bq_chair"]

## Chains of shops: where they are and what they have.
const CHAINS := {"mcfatface": ["res://data/mcfatface.json", FurnitureMcFatface.DESIGNS], WeedShop.KIND: ["res://data/weed_shops.json", FurnitureWeed.DESIGNS],
	GunPawn.KIND: ["res://data/gun_pawn.json", FurnitureGunPawn.DESIGNS],
	Dealer.KIND: ["res://data/dealers.json", FurnitureDealer.DESIGNS]}

var _args: Dictionary
var _assets: WorldAssets


func run(args: Dictionary) -> void:
	_args = args
	_assets = WorldAssets.new()
	if args.homes == "scan":
		_scan()
	else:
		await _pictures()
	get_tree().quit()


## Kinds of buildings that have offices.
static func office_kinds() -> Array:
	return BuildingKinds.LAYOUT.keys().filter(func(k): return not k in HomeFurnish.KINDS)


## Interiors of the homes on a tile: [{"b", "door", "r": from InteriorBuilder.build()}, ...]
func _tile_homes(catalog: MapCatalog, k: Vector2i, kinds: Array, most: int) -> Array:
	var src := WorldStreamer._source(catalog, k)
	if src.is_empty():
		return []
	var chain: String = kinds[0] if kinds.size() == 1 and CHAINS.has(kinds[0]) else ""
	if chain != "" and not _args.has("real"):
		_pretend(src, chain)
	var tile := MapTileBuilder.build(src, MapTileBuilder.LOD_NEAR, _assets.shared)
	var out := []
	for bi in tile.doors.size():
		var door: Dictionary = tile.doors[bi]
		if _args.has("real") and door.is_empty() and src.vec.buildings[bi].has("mcf"):
			var b: Dictionary = src.vec.buildings[bi]
			var ring := InteriorBuilder._ring(b)
			print("STORE %s building %d: nobody gets in (%s, %d yards, %.0f m2, wall up to %.1f, floor %.1f)" % [k, bi, b.c, b.i.size(),
				absf(InteriorBuilder._signed_area(ring)), float(b.e if b.has("g") else b.t), InteriorBuilder.floor_level(ring, src)])
		if door.is_empty() or not (String(door.get("kind", "")) in kinds or (chain != "" and src.vec.buildings[bi].get("mcf", {}).get("kind", "mcfatface" if src.vec.buildings[bi].has("mcf") else "") == chain)):
			continue
		var r := InteriorBuilder.build(src.vec.buildings[bi], src, door)
		if _args.has("real") and src.vec.buildings[bi].has("mcf"):
			var m: Dictionary = src.vec.buildings[bi].mcf
			var way := door
			for u: Dictionary in door.get("units", []):
				if u.kind == m.get("kind", "mcfatface"):
					way = InteriorBuilder.all_doors(door)[int(u.get("door", 0))]
			print("STORE %s building %d: %s %s, door %s in %s, share %s, style %d, lane %s, sign %s, %d rooms, area %.0f, parts %s" % [k, bi, McFatface.title(m), m.at, way.c, way["in"], m.share, m.style, m.lane, m.sign,
				r.get("homes", []).size(), absf(InteriorBuilder._signed_area(InteriorBuilder._ring(src.vec.buildings[bi]))),
				door.get("units", []).map(func(u): return "%s %.0f m" % [u.kind, float(u.x1) - float(u.x0)])])
		if _args.has("places"):
			# (To take pictures from.)
			print("PLACES %s building %d: door %s in %s" % [k, bi, door.c, door["in"]])
			for e: Dictionary in r.get("homes", []):
				print("PLACES   %s %s %s" % [e.room.role, e.room.frame.to_uv(e.room.box.position), e.room.frame.to_uv(e.room.box.end)])
		if not r.get("homes", []).is_empty():
			out.append({"kind": door.kind, "bi": bi, "k": k, "door": door, "r": r})
		if out.size() >= most:
			break
	return out


## Where the shops of --kind are and what they have.
func _chain() -> Array:
	if _args.kind == "mcfatface" and _brand() == McFatface.CLOWN:
		return [McFatface.FILES[McFatface.CLOWN], FurnitureClown.DESIGNS]
	if _args.kind == "mcfatface" and _brand() == McFatface.TACO:
		return [McFatface.FILES[McFatface.TACO], FurnitureTaco.DESIGNS]
	if _args.kind == "mcfatface" and _brand() == McFatface.QUEEN:
		return [McFatface.FILES[McFatface.QUEEN], FurnitureQueen.DESIGNS]
	return CHAINS[_args.kind]


## Which restaurants --kind=mcfatface means.
func _brand() -> int:
	return {"clownbitch": McFatface.CLOWN, "tacoshell": McFatface.TACO, "burgerqueen": McFatface.QUEEN}.get(_args.get("chain", ""), 0)


## Tiles with a McFatface (or whatever --kind says) on them, of the map packs downloaded so far. --real=shared: only those in
## a building with something else in it.
func _real_tiles(catalog: MapCatalog) -> Array:
	var out := []
	for e: Array in JSON.parse_string(FileAccess.get_file_as_string(_chain()[0])).stores:
		var k := Vector2i(floori(float(e[0]) / 1000.0), floori(float(e[1]) / 1000.0))
		if (_args.real != "shared" or int(e[2]) == 1) and not [k.x, k.y] in out and catalog._regions.has(MapCatalog.region_of(k)):
			out.append([k.x, k.y])
	print("HOMES %d tiles with a %s" % [out.size(), _args.kind])
	return out


## There are few real McFatface restaurants on the tiles that come with the game: every building of
## the right size becomes one, one in six only partly. Weed shops, gun stores and pawn shops come in more sizes.
func _pretend(src: Dictionary, chain: String) -> void:
	# What takes buildings away has to be done before they are given numbers.
	AllMart.uncover(src)
	Hospital.uncover(src)
	Mall.uncover(src)
	AllMart.prepare(src)
	src["mcf"] = []
	src["gps"] = []
	src["dls"] = []
	if chain == WeedShop.KIND:
		src["wsp"] = []
	var buildings: Array = src.vec.get("buildings", [])
	for bi in buildings.size():
		var b: Dictionary = buildings[bi]
		var ring := InteriorBuilder._ring(b)
		if ring.size() < 3 or b.has("amt"):
			continue
		var area := absf(InteriorBuilder._signed_area(ring))
		if chain == WeedShop.KIND:
			if area > 90.0 and area < 3000.0 and Rect2(0, 0, 1000, 1000).has_point(ring[0]) and not String(buildings[bi].c) in HomeFurnish.KINDS:
				WeedShop.make_shop(src, buildings, bi, ring[0], area > 350.0 and bi % 6 == 0, {}, bi % 2)
		elif chain == GunPawn.KIND:
			if area > 90.0 and area < 9000.0 and Rect2(0, 0, 1000, 1000).has_point(ring[0]) and not String(buildings[bi].c) in HomeFurnish.KINDS:
				GunPawn.make_shop(src, buildings, bi, ring[0], area > 350.0 and bi % 6 == 0, {}, bi % 8)
		elif chain == Dealer.KIND:
			if area > 90.0 and area < 9000.0 and Rect2(0, 0, 1000, 1000).has_point(ring[0]) and not String(buildings[bi].c) in HomeFurnish.KINDS:
				Dealer.make_shop(src, buildings, bi, ring[0], {}, bi % Dealer.NAMES.size())
		elif area > 170.0 and area < 900.0 and Rect2(0, 0, 1000, 1000).has_point(ring[0]):
			McFatface._make_store(src, buildings, bi, ring[0], area > 350.0 and bi % 6 == 0, {}, _brand())


# ------------------------------------------------------------------ checks

func _scan() -> void:
	var catalog := MapCatalog.new()
	add_child(catalog)
	var tiles: Array = catalog.builtin_world.tiles
	var chain: bool = CHAINS.has(_args.get("kind", ""))
	var offices: bool = _args.get("kind", "") == "office" or chain
	if _args.has("real"):
		tiles = _real_tiles(catalog)
	var catalog_: Array = _chain()[1] if chain else (FurnitureOffice.DESIGNS if offices else FurnitureCatalog.DESIGNS)
	var roles := {}
	var trouble := {"overlap": 0, "outside": 0, "doorway": 0, "cut off": 0, "out of reach": 0, "over the stairs": 0}
	var shown := 0
	var ms := []
	var verts := []
	var searchable := []
	var pounds := []
	var designs := {}
	var gone := 0
	var kits := {}                       # which homes have a med kit in plain sight, and where
	for q in range(int(_args.get("from", "0")), mini(int(_args.get("to", "4")), tiles.size())):
		for home: Dictionary in _tile_homes(catalog, Vector2i(int(tiles[q][0]), int(tiles[q][1])), [_args.kind] if chain else (office_kinds() if offices else HomeFurnish.KINDS), int(_args.get("most", "150"))):
			# As much of it as the game would do at a time, for somebody in the middle room.
			var here: Dictionary = home.r.homes[home.r.homes.size() / 2]
			var part := FurnitureStreamer._part(home.r.homes, Vector3(here.c.x, float(here.z) + 1.0, here.c.y))
			var t0 := Time.get_ticks_usec()
			var built := HomeFurnish.build(FurnitureStreamer._rooms(home.r.homes, part), {}, {}, _args.has("robbed"))
			ms.append((Time.get_ticks_usec() - t0) / 1000.0)
			verts.append(int(built.get("vertices", 0)))
			searchable.append(built.get("containers", []).size())
			var lb := 0
			for c: Dictionary in built.get("containers", []):
				lb += int(c.lb)
			pounds.append(lb)
			for e: Dictionary in home.r.homes:
				if offices != e.has("use") or (chain and not e.has("mcf")) or (_args.has("role") and _args.role != e.get("use", e.room.role)):
					continue
				var h := HomeFurnish.furnisher(e)
				var list := h.furnish(e)
				gone += h.removed
				var role: String = e.get("use", h.s.role)
				if not roles.has(role):
					roles[role] = {"rooms": 0, "pieces": 0, "search": 0, "empty": 0, "area": 0.0}
				var stat: Dictionary = roles[role]
				stat.rooms += 1
				stat.area += h.s.area
				stat.pieces += list.size()
				stat.empty += 1 if list.is_empty() else 0
				for p: Dictionary in list:
					designs[p.d.id] = int(designs.get(p.d.id, 0)) + 1
					if p.d.has("kits"):
						kits.get_or_add("%s %d" % [home.k, home.bi], []).append("%s in %s" % [p.d.id, role])
					stat.search += 1 if p.d.has("lb") else 0
				var wrong := _trouble(h, list)
				if _args.has("draw") and not wrong.is_empty() and shown < int(_args.get("show", "40")):
					print(_drawing(h, list))
				for t: Array in wrong:
					trouble[t[0]] += 1
					if shown < int(_args.get("show", "40")):
						shown += 1
						print("  %s: %s in %s %s, tile %s building %d floor %d" % [t[0], t[1], role, (h.s.box.size * 10).round() / 10, home.k, home.bi, e.k])
	for role: String in roles:
		var stat: Dictionary = roles[role]
		print("HOMES %-10s %4d rooms of %4.0f m2, %4.1f pieces, %4.1f to search, %d empty" % [role, stat.rooms, stat.area / stat.rooms,
			float(stat.pieces) / stat.rooms, float(stat.search) / stat.rooms, stat.empty])
	for list: Array in [ms, verts, searchable, pounds]:
		list.sort()
	if not ms.is_empty():
		var half := ms.size() / 2
		print("HOMES %d buildings, or parts of big ones; half of them take up to %.0f ms, %d vertices, have %d containers for %d lb; the most is %.0f ms, %d vertices, %d containers, %d lb" % [ms.size(),
			ms[half], verts[half], searchable[half], pounds[half], ms.back(), verts.back(), searchable.back(), pounds.back()])
	print("HOMES designs used: %d of %d; taken away to clear the way: %d; never: %s" % [designs.size(), catalog_.size(), gone,
		", ".join(catalog_.filter(func(d): return not designs.has(d.id)).map(func(d): return d.id))])
	print("HOMES with a med kit in plain sight: %d of %d buildings: %s" % [kits.size(), ms.size(), kits.values()])
	print("HOMES trouble: ", trouble)


## What is wrong with a furnished room: [[kind, which piece], ...]
static func _trouble(h: HomeFurnish, list: Array) -> Array:
	var out := []
	var s := h.s
	var solid := []
	for p: Dictionary in list:
		var r: Rect2 = p.at
		if p.on < 0 and not s.holds(_shrink(r, 0.03)):
			out.append(["outside", p.d.id])
		if p.on < 0 and _shrink(s.flight if minf(p.s.z, p.s.y) < 0.1 else s.landings, 0.02).intersects(r):
			out.append(["over the stairs", p.d.id])
		if p.has("solids"):              # a hoist: one drives and walks between its posts
			solid.append_array(p.solids)
		elif p.solid:
			solid.append(HomeFurnish._turned(r, p.turn))
			for b: Rect2 in s.blocked:
				if _shrink(b, 0.04).intersects(r):
					out.append(["doorway", p.d.id])
					break
	for a in list.size():
		var p: Dictionary = list[a]
		if p.on >= 0 or float(p.s.y) < 0.05:
			continue
		for b in a:
			var o: Dictionary = list[b]
			if o.on >= 0 or p.has("solids") or o.has("solids") or float(o.s.y) < 0.05 or float(p.y) > float(o.y) + HomeFurnish._height(o) - 0.02 or float(o.y) > float(p.y) + HomeFurnish._height(p) - 0.02:
				continue
			# A chair goes under a table.
			if String(p.d.k) in SEATS or String(o.d.k) in SEATS or "worktop" in [p.d.k, o.d.k]:
				continue
			if _shrink(p.at, 0.02).intersects(_shrink(o.at, 0.02)):
				out.append(["overlap", p.d.id + " and " + o.d.id])
	solid.append_array(s.solid)
	# Some rooms have a neck of their own that is too narrow; that is not the furniture's fault.
	var before: float = s.reach.cut_off(s.solid)[0]
	var cut: float = s.reach.cut_off(solid)[0]
	if cut > before + 0.01:
		out.append(["cut off", "%.1f m2" % (cut - before)])
	var spots := s.reach.spots()
	for n in list.size():
		if list[n].d.has("lb") and not h.can_search(n, spots):
			out.append(["out of reach", list[n].d.id])
	return out


static func _shrink(r: Rect2, by: float) -> Rect2:
	return r.grow_individual(-minf(by, r.size.x * 0.4), -minf(by, r.size.y * 0.4), -minf(by, r.size.x * 0.4), -minf(by, r.size.y * 0.4))


## A room as text, 25 cm a letter: . where people get to, a letter for each piece, # not in the room.
static func _drawing(h: HomeFurnish, list: Array) -> String:
	var s := h.s
	var out := ""
	var spots := s.reach.spots()
	var y := s.box.position.y + 0.125
	while y < s.box.end.y:
		out += "      "
		var x := s.box.position.x + 0.125
		while x < s.box.end.x:
			var p := Vector2(x, y)
			var c := " " if s.has_point(p) else "#"
			for q: Vector2 in spots:
				if absf(q.x - x) < 0.13 and absf(q.y - y) < 0.13:
					c = "."
			for b: Rect2 in s.blocked:
				if b.has_point(p):
					c = "+" if c != "." else ":"
			for n in list.size():
				if list[n].solid and (list[n].at as Rect2).has_point(p):
					c = String.chr(65 + n % 26)
			out += c
			x += 0.25
		out += "\n"
		y += 0.25
	for n in list.size():
		if list[n].solid:
			out += "      %s %s\n" % [String.chr(65 + n % 26), list[n].d.id]
	return out


# ------------------------------------------------------------------ in the game

## The same for the nearest homes, garages and sheds round the player, `count` of them.
static func search_around(game: Node, count: int) -> void:
	var streamer: WorldStreamer = game.streamer
	var player: Player = game.player
	var tree := game.get_tree()
	var kinds: Array = office_kinds() if String(game._shot.get("enter", "")) in office_kinds() else HomeFurnish.KINDS
	var w := streamer.to_world(player.global_position)
	var near := []
	for k: Vector2i in streamer._loaded:
		var doors: Array = streamer._loaded[k].get("doors", [])
		for bi in doors.size():
			if not doors[bi].is_empty() and String(doors[bi].get("kind", "")) in kinds:
				near.append([streamer._local(k, w).distance_to(doors[bi].c), k, bi])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var had := {}
	var sum := [0, 0]
	for e: Array in near.slice(1):
		var k: Vector2i = e[1]
		if not streamer.is_loaded(k):
			continue
		var d: Dictionary = streamer.door_of(k, e[2])
		# Few of the many houses, more of the rest.
		if had.size() > 0 and int(had.get(d.kind, 0)) > count / 3:
			continue
		var at := Vector2(k.x * WorldStreamer.TILE + d.c.x, (k.y + 1) * WorldStreamer.TILE - d.c.y)
		player.set_flying(true)
		player.global_position = streamer.to_scene(at, float(d.floor) + 1.0)
		player.velocity = Vector3.ZERO
		var key := "%d_%d_%d" % [k.x, k.y, e[2]]
		var it := {}
		for _q in 40:
			await tree.create_timer(0.1).timeout
			it = streamer._interiors.get(key, {})
			if it.has("containers"):
				break
		if not it.has("containers") or it.containers.is_empty():
			continue
		had[d.kind] = int(had.get(d.kind, 0)) + 1
		print("%s %s:" % [d.kind, key])
		var r: Array = await search(game, it, "")
		sum[0] += r[0]
		sum[1] += r[1]
		count -= 1
		if count <= 0:
			break
	print("AUTOTEST search around: %d of %d in %s" % [sum[0], sum[1], had])


## Walk everywhere in an interior and try to search every container in it, from where somebody can
## really get to and by looking at any part of it.
static func search(game: Node, it: Dictionary, path: String) -> Array:
	var streamer: WorldStreamer = game.streamer
	var player: Player = game.player
	var searcher: Searcher = game.searcher
	var tree := game.get_tree()
	if it.has("mart"):
		# All of the store at once.
		FurnitureStreamer.blocks_at = [1000.0, 1100.0]
		while it.mart.values().filter(func(e): return e is Dictionary).size() < it.homes.size():
			await tree.create_timer(0.2).timeout
	while streamer.interiors_pending() > 0 or not it.has("containers"):
		await tree.create_timer(0.2).timeout
	await tree.physics_frame
	await tree.physics_frame
	var ring := InteriorBuilder._ring(streamer._loaded[it.k].data.vec.buildings[it.bi])
	var spots := _walk(it, player, 0.25 if it.has("mart") else 0.2, streamer.door_of(it.k, it.bi), ring)
	var by_place := _by_place(spots)
	var left: Array = it.containers.filter(func(c): return _place_to_search(game, it, c, _around(it, c, by_place)).is_empty())
	if not left.is_empty():
		# Some ways are only just wide enough: look closer.
		spots = _walk(it, player, 0.14 if it.has("mart") else 0.08, streamer.door_of(it.k, it.bi), ring)
		by_place = _by_place(spots)
		left = left.filter(func(c): return _place_to_search(game, it, c, _around(it, c, by_place)).is_empty())
	for c: Dictionary in left:
		if game._shot.has("draw"):
			_map(it, spots, c)
	var good: int = it.containers.size() - left.size()
	if path != "":
		for n in mini(3, it.containers.size() / 7):
			var c: Dictionary = it.containers[n * 7 + 3]
			var e := _place_to_search(game, it, c, spots)
			if not e.is_empty():
				await _show_menu(game, e[0], e[1], path.replace(".png", "_search%d.png" % (n + 1)))
	print("AUTOTEST search: %d of %d can be searched, from %d places; not: %s" % [good, it.containers.size(), spots.size(),
		", ".join(left.map(func(c): return "%s (%s, %s)" % [c.design, c.room, c.key]))])
	var t0 := Time.get_ticks_usec()
	for q in 50:
		searcher.find(player.eyes(), Vector3(sin(q * 0.4), -0.4, cos(q * 0.4)).normalized())
	print("AUTOTEST search: looking takes %.2f ms" % ((Time.get_ticks_usec() - t0) / 50000.0))
	return [good, it.containers.size()]


## Places sorted into squares of 4 m, and those that may be close enough to a container.
static func _by_place(spots: Array) -> Dictionary:
	var out := {}
	for at: Vector3 in spots:
		var c := Vector2i(floori(at.x / 4.0), floori(at.z / 4.0))
		if not out.has(c):
			out[c] = []
		out[c].append(at)
	return out


static func _around(it: Dictionary, c: Dictionary, by_place: Dictionary) -> Array:
	var at: Vector3 = it.node.global_transform * (c.at as Transform3D) * (c.box as AABB).get_center()
	var out := []
	for y in range(-1, 2):
		for x in range(-1, 2):
			out.append_array(by_place.get(Vector2i(floori(at.x / 4.0) + x, floori(at.z / 4.0) + y), []))
	return out


## The room of a container that can't be searched, as text: first the plan, then * where the walk got to.
static func _map(it: Dictionary, spots: Array, c: Dictionary) -> void:
	for e: Dictionary in it.homes:
		if not String(c.key).contains("/%d_%d_" % [e.k, e.room.id]):
			continue
		var h := HomeFurnish.furnisher(e)
		var list := h.furnish(e)
		h.s.reach.cut_off(h._solids)
		var at: Vector3 = c.at * (c.box as AABB).get_center()
		print("  %s at %s in %s %s, doors %s" % [c.design, e.room.frame.to_f(Vector2(at.x, at.z)) - e.room.box.position, e.room.role, e.room.box, e.room.reach.points])
		print(_drawing(h, list))
		var back: Transform3D = it.node.global_transform.affine_inverse()
		var out := ""
		var box: Rect2 = e.room.box
		for y in range(-2, int(box.size.y / 0.25) + 2):
			for x in range(-2, int(box.size.x / 0.25) + 2):
				var p := box.position + Vector2(x + 0.5, y + 0.5) * 0.25
				var uv: Vector2 = e.room.frame.to_uv(p)
				var mark := " " if box.has_point(p) else "-"
				for spot: Vector3 in spots:
					var l := back * spot
					if absf(l.y - float(e.z)) < 0.5 and Vector2(l.x, l.z).distance_to(uv) < 0.15:
						mark = "*"
						break
				out += mark
			out += "\n"
		print(out)


## One of these places from where the searcher finds a container, and where to look: [place, point], or [].
static func _place_to_search(game: Node, it: Dictionary, c: Dictionary, spots: Array) -> Array:
	var there: Transform3D = it.node.global_transform * c.at
	var back := there.affine_inverse()
	var box: AABB = c.box
	var near := []
	for spot: Vector3 in spots:
		var local := back * (spot + Player.EYE)
		var far := local.distance_to(local.clamp(box.position, box.end))
		if far < Searcher.FAR:
			# Rather from the front, and not with the nose on it.
			near.append([absf(far - 1.0) + (0.0 if local.z > box.end.z else 1.0), spot])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for e: Array in near:
		var eye: Vector3 = e[1] + Player.EYE
		for aim: Vector3 in [Vector3(0.5, 0.5, 0.5), Vector3(0.5, 0.9, 0.5), Vector3(0.5, 0.5, 1.0), Vector3(0.15, 0.9, 0.9), Vector3(0.85, 0.9, 0.9), Vector3(0.5, 0.15, 1.0),
				Vector3(0.1, 0.5, 0.9), Vector3(0.9, 0.5, 0.9)]:
			var at := there * (box.position + box.size * aim)
			var hit: Dictionary = game.searcher.find(eye, (at - eye).normalized())
			if not hit.is_empty() and hit.get("key", "") == c.key:
				return [e[1], at]
	return []


## Where the player's body fits and can get to from the doors, on a grid, on all storeys.
static func _walk(it: Dictionary, player: Player, step: float, door := {}, ring := PackedVector2Array()) -> Array:
	var space := player.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	body.shape = cap
	body.collision_mask = 1
	body.exclude = [player.get_rid()]
	var node: Transform3D = it.node.global_transform
	var out := []
	var seen := {}
	var queue := []
	# Doors are narrow for a grid: start from the places just inside each of them, if there is a
	# straight way to them.
	var thin := PhysicsShapeQueryParameters3D.new()
	thin.shape = cap.duplicate()
	thin.shape.radius = 0.28
	thin.collision_mask = 1
	thin.exclude = body.exclude
	var shut := []
	var homes: Array = it.homes
	if it.has("mart"):
		# The big rooms have no list of doors: walk in from where the player is, but not out again.
		homes = homes.filter(func(e): return e.room.get("reach") != null)
		var here := node.affine_inverse() * player.global_position
		var mid := Vector3i(roundi(here.x / step), 0, roundi(here.z / step))
		queue.append(mid)
	for e: Dictionary in homes:
		for p: Vector2 in e.room.reach.points:
			var uv: Vector2 = e.room.frame.to_uv(p)
			var from := node * Vector3(uv.x, float(e.z) + cap.height * 0.5 + 0.06, uv.y)
			thin.transform = Transform3D(Basis.IDENTITY, from)
			var some := false
			if space.intersect_shape(thin, 1).is_empty():
				var wide := int(0.8 / step)
				for x in range(-wide, wide + 1):
					for z in range(-wide, wide + 1):
						var q := Vector3i(roundi(uv.x / step) + x, e.k, roundi(uv.y / step) + z)
						var to := node * Vector3(q.x * step, float(e.z) + cap.height * 0.5 + 0.06, q.z * step)
						thin.motion = to - from
						if space.cast_motion(thin)[0] > 0.99:
							queue.append(q)
							some = true
			if not some:
				shut.append("%s %d_%d at %s" % [e.room.role, e.k, e.room.id, p - e.room.box.position])
	if not shut.is_empty():
		print("  doors nobody gets through: ", ", ".join(shut))
	var floors := {}
	var rooms := {}                  # don't walk out of the front door
	for e: Dictionary in homes:
		floors[e.k] = float(e.z)
		var box: Rect2 = e.room.box.grow(0.2)
		for x in int(box.size.x / step * 2.0) + 1:
			for y in int(box.size.y / step * 2.0) + 1:
				var uv: Vector2 = e.room.frame.to_uv(box.position + Vector2(x, y) * step * 0.5)
				rooms[Vector3i(roundi(uv.x / step), e.k, roundi(uv.y / step))] = true
	var ways_out := []
	var out_at := []                 # places outside of the walls
	if it.has("mart"):
		floors[0] = float(it.homes[0].z)
		ways_out = InteriorBuilder.all_doors(door)
	var n := 0
	while n < queue.size():
		var q: Vector3i = queue[n]
		n += 1
		if seen.has(q):
			continue
		if it.has("mart"):
			var uv := Vector2(q.x, q.z) * step
			if ways_out.any(func(d): return uv.distance_to(d.c) < 4.0 and (uv - (d.c as Vector2)).dot(d["in"]) < 0.1):
				continue
			if not Geometry2D.is_point_in_polygon(uv, ring) and not Geometry2D.is_point_in_polygon(uv + Vector2(0.003, 0.007), ring):
				out_at.append(uv.snappedf(0.1))
				continue
		elif not rooms.has(q):
			continue
		seen[q] = true
		var spot := node * Vector3(q.x * step, floors[q.y], q.z * step)
		body.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * (cap.height * 0.5 + 0.06))
		if not space.intersect_shape(body, 1).is_empty():
			continue
		out.append(spot)
		for o: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			queue.append(q + o)
	if not out_at.is_empty():
		print("AUTOTEST walk: %d ways out through a wall, such as at %s; doors %s" % [out_at.size(), out_at.slice(0, 6), ways_out.map(func(d): return [d.get("use", ""), (d.c as Vector2).snappedf(0.1)])])
	return out


static func _show_menu(game: Node, spot: Vector3, at: Vector3, path: String) -> void:
	var player: Player = game.player
	player.global_position = spot + Vector3.UP * 0.02
	player.velocity = Vector3.ZERO
	var d := at - (spot + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await game.get_tree().create_timer(0.5).timeout
	print("  prompt: ", game.prompt.text)
	await game._save_view(path.replace(".png", "_prompt.png"))
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	Input.parse_input_event(press)
	await game.get_tree().create_timer(0.3).timeout
	print("  menu open: %s, player moves: %s" % [game.searcher.is_open(), player.can_process()])
	await game._save_view(path)
	var again := press.duplicate()
	Input.parse_input_event(again)
	await game.get_tree().create_timer(0.3).timeout
	print("  menu open: %s, player moves: %s" % [game.searcher.is_open(), player.can_process()])


# ------------------------------------------------------------------ pictures

func _pictures() -> void:
	var catalog := MapCatalog.new()
	add_child(catalog)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var tiles: Array = catalog.builtin_world.tiles
	var skip := int(_args.get("skip", "0"))
	var count := int(_args.get("count", "1"))
	var min_area := float(_args.get("min", "0"))
	var n := 0
	var from := int(_args.get("from", "9"))
	if _args.has("tile"):
		var k: PackedStringArray = String(_args.tile).split(",")
		tiles = [[int(k[0]), int(k[1])]]
		from = 0
	for q in range(from, tiles.size()):
		for home: Dictionary in _tile_homes(catalog, Vector2i(int(tiles[q][0]), int(tiles[q][1])), [_args.homes], (skip + count) * (6 if min_area > 0.0 else 1)):
			var area := 0.0
			for e: Dictionary in home.r.homes:
				area += e.room.area
			if area < min_area or (_args.has("building") and int(_args.building) != home.bi):
				continue
			n += 1
			if n <= skip:
				continue
			await _picture(home, cam, String(_args.path).replace(".png", "_%d" % n))
			if n >= skip + count:
				return


func _picture(home: Dictionary, cam: Camera3D, path: String) -> void:
	var r: Dictionary = home.r
	if _args.has("taste"):
		for e: Dictionary in r.homes:
			if not e.has("of"):
				e.home = int(_args.taste)
			e.seed = hash([e.home, e.seed])
	var c: Vector2 = r.homes[0].c
	var node := Node3D.new()
	node.position = Vector3(-c.x, 0, -c.y)
	add_child(node)
	var mi := MeshInstance3D.new()
	mi.mesh = r.mesh
	mi.material_override = _assets.interior_material
	node.add_child(mi)
	# The rooms to look at, by kind of room and number.
	var had := {}
	var chosen := {}
	for e: Dictionary in r.homes:
		var role: String = e.get("use", e.room.role)
		if e.room.area < 2.0 or (_args.has("role") and not role in String(_args.role).split(",")) or int(e.k) > 1:
			continue
		had[role] = int(had.get(role, 0)) + 1
		var title := role + str(had[role])
		if not _args.has("only") or title in String(_args.only).split(","):
			chosen[title] = e
	# Furnishing all of a big building takes a while.
	var built := HomeFurnish.build(chosen.values() if _args.has("only") and not _args.has("full") else r.homes, {}, {}, _args.has("robbed"))
	node.add_child(FurnitureStreamer._node(built))
	var levels := {}
	for e: Dictionary in r.homes:
		var fr: InteriorBuilder.Frame = e.room.frame
		if not levels.has(e.k):
			levels[e.k] = [float(e.z), Rect2(e.room.box), fr]
		levels[e.k][1] = (levels[e.k][1] as Rect2).merge(e.room.box)
	var size := get_viewport().get_visible_rect().size
	for k: int in levels:
		if _args.get("plan", "0" if _args.has("only") else "1") == "0" or k > 1:
			continue
		var box: Rect2 = levels[k][1]
		var fr: InteriorBuilder.Frame = levels[k][2]
		var mid := fr.to_uv(box.get_center())
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(box.size.y, box.size.x * size.y / size.x) * 1.05
		cam.near = 0.01
		cam.position = Vector3(mid.x - c.x, float(levels[k][0]) + 2.25, mid.y - c.y)
		cam.basis = Basis(Vector3(fr.ex.x, 0, fr.ex.y), Vector3(-fr.ey.x, 0, -fr.ey.y), Vector3.UP).orthonormalized()
		await _save("%s_plan%d.png" % [path, k])
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = float(_args.get("fov", "72"))
	cam.near = 0.05
	for title: String in chosen:
		var e: Dictionary = chosen[title]
		var h := HomeFurnish.furnisher(e)
		h.furnish(e)
		var s: RoomSurvey = h.s
		var solid := h._solids
		s.reach.cut_off(solid)
		var fr := s.frame
		# From the free spot farthest from the middle of the furniture.
		var mid := s.box.get_center()
		var spots := s.reach.spots()
		if spots.is_empty():
			spots = [mid]
		spots.sort_custom(func(a, b): return a.distance_squared_to(mid) > b.distance_squared_to(mid))
		for view in mini(int(_args.get("views", "1")), 2):
			var from: Vector2 = spots[0]
			if view == 1:
				spots.sort_custom(func(a, b): return a.distance_squared_to(from) > b.distance_squared_to(from))
				from = spots[0]
			var to := from.lerp(mid, 1.0) if from.distance_to(mid) > 0.4 else mid + Vector2(0.4, 0.4)
			var a := fr.to_uv(from)
			var b := fr.to_uv(to)
			cam.position = Vector3(a.x - c.x, float(e.z) + 1.65, a.y - c.y)
			cam.look_at(Vector3(b.x - c.x, float(e.z) + 0.85, b.y - c.y))
			await _save("%s_%d_%s%s.png" % [path, e.k, title, "b" if view == 1 else ""])
		if _args.has("list"):
			print("  %s %s: %s" % [title, s.box.size, ", ".join(h.pieces.map(func(p): return p.d.id))])
	print("HOME %s tile %s building %d: %d rooms, %d pieces, %d vertices" % [home.kind, home.k, home.bi, r.homes.size(), built.get("pieces", 0), built.get("vertices", 0)])
	node.queue_free()


func _save(path: String) -> void:
	for _f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)
