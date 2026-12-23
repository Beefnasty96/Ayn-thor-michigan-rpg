class_name HomeTest
extends Node3D
## Checks and pictures of furnished homes, from the map tiles that come with the game:
##   godot --headless -- --homes=scan [--from=0 --to=8]      furnish every home of those tiles and look for
##                                                           furniture in the way, in walls or out of reach
##   godot -- --homes=house --shot=out.png [--skip=3] [--count=1] [--min=80] [--taste=5] [--only=kitchen1,living1]
##                                                           plans and rooms of a house (apartment, garage, shed)
##   godot -- --enter=house --search=1 [--shot=out.png]      in the game itself: stand before everything in the
##                                                           house that can be searched and open its menu

const SEATS := ["chair", "stool", "office_chair"]

var _args: Dictionary
var _assets: WorldAssets


func run(args: Dictionary) -> void:
	_args = args
	_assets = WorldAssets.new(0.1)
	if args.homes == "scan":
		_scan()
	else:
		await _pictures()
	get_tree().quit()


## Interiors of the homes on a tile: [{"b", "door", "r": from InteriorBuilder.build()}, ...]
func _tile_homes(catalog: MapCatalog, k: Vector2i, kinds: Array, most: int) -> Array:
	var src := WorldStreamer._source(catalog, k)
	if src.is_empty():
		return []
	var tile := MapTileBuilder.build(src, MapTileBuilder.LOD_NEAR, _assets.shared)
	var out := []
	for bi in tile.doors.size():
		var door: Dictionary = tile.doors[bi]
		if door.is_empty() or not String(door.get("kind", "")) in kinds:
			continue
		var r := InteriorBuilder.build(src.vec.buildings[bi], src, door)
		if not r.get("homes", []).is_empty():
			out.append({"kind": door.kind, "bi": bi, "k": k, "door": door, "r": r})
		if out.size() >= most:
			break
	return out


# ------------------------------------------------------------------ checks

func _scan() -> void:
	var catalog := MapCatalog.new()
	add_child(catalog)
	var tiles: Array = catalog.builtin_world.tiles
	var roles := {}
	var trouble := {"overlap": 0, "outside": 0, "doorway": 0, "cut off": 0, "out of reach": 0}
	var shown := 0
	var ms := []
	var verts := []
	var searchable := []
	var pounds := []
	var designs := {}
	var gone := 0
	for q in range(int(_args.get("from", "0")), mini(int(_args.get("to", "4")), tiles.size())):
		for home: Dictionary in _tile_homes(catalog, Vector2i(int(tiles[q][0]), int(tiles[q][1])), HomeFurnish.KINDS, int(_args.get("most", "150"))):
			# As much of it as the game would do at a time, for somebody in the middle room.
			var here: Dictionary = home.r.homes[home.r.homes.size() / 2]
			var part := FurnitureStreamer._part(home.r.homes, Vector3(here.c.x, float(here.z) + 1.0, here.c.y))
			var t0 := Time.get_ticks_usec()
			var built := HomeFurnish.build(FurnitureStreamer._rooms(home.r.homes, part))
			ms.append((Time.get_ticks_usec() - t0) / 1000.0)
			verts.append(int(built.get("vertices", 0)))
			searchable.append(built.get("containers", []).size())
			var lb := 0
			for c: Dictionary in built.get("containers", []):
				lb += int(c.lb)
			pounds.append(lb)
			for e: Dictionary in home.r.homes:
				var h := HomeFurnish.new()
				var list := h.furnish(e)
				gone += h.removed
				var role := h.s.role
				if not roles.has(role):
					roles[role] = {"rooms": 0, "pieces": 0, "search": 0, "empty": 0, "area": 0.0}
				var stat: Dictionary = roles[role]
				stat.rooms += 1
				stat.area += h.s.area
				stat.pieces += list.size()
				stat.empty += 1 if list.is_empty() else 0
				for p: Dictionary in list:
					designs[p.d.id] = int(designs.get(p.d.id, 0)) + 1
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
	print("HOMES designs used: %d of %d; taken away to clear the way: %d; never: %s" % [designs.size(), FurnitureCatalog.DESIGNS.size(), gone,
		", ".join(FurnitureCatalog.DESIGNS.filter(func(d): return not designs.has(d.id)).map(func(d): return d.id))])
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
		if p.solid:
			solid.append(r)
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
			if o.on >= 0 or float(o.s.y) < 0.05 or float(p.y) > float(o.y) + float(o.s.y) - 0.02 or float(o.y) > float(p.y) + float(p.s.y) - 0.02:
				continue
			# A chair goes under a table.
			if String(p.d.k) in SEATS or String(o.d.k) in SEATS or "worktop" in [p.d.k, o.d.k]:
				continue
			if _shrink(p.at, 0.02).intersects(_shrink(o.at, 0.02)):
				out.append(["overlap", p.d.id + " and " + o.d.id])
	solid.append_array(s.solid)
	var cut: Array = s.reach.cut_off(solid)
	if float(cut[0]) > 0.0:
		out.append(["cut off", "%.1f m2" % cut[0]])
	for p: Dictionary in list:
		if p.d.has("lb") and p.on < 0 and not s.reach.can_get_to(p.at, 1.0 if float(p.y) < 0.3 else 1.6):
			out.append(["out of reach", p.d.id])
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

## Stand somewhere sensible before every container of an interior, look at it and see if the
## searcher finds it.
static func search(game: Node, it: Dictionary, path: String) -> void:
	var streamer: WorldStreamer = game.streamer
	var player: Player = game.player
	var searcher: Searcher = game.searcher
	var tree := game.get_tree()
	while streamer.interiors_pending() > 0 or not it.has("containers"):
		await tree.create_timer(0.2).timeout
	await tree.physics_frame
	await tree.physics_frame
	var space := player.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.7
	body.shape = cap
	body.collision_mask = 1
	body.exclude = [player.get_rid()]
	var good := 0
	var failed := []
	var shots := 0
	var node: Transform3D = it.node.global_transform
	for c: Dictionary in it.containers:
		var there: Transform3D = node * c.at
		var box: AABB = c.box
		var mid := there * box.get_center()
		var found := false
		# In front of it first, then round the sides, closer and farther.
		for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.57, -1.57]:
			for far: float in [0.55, 0.8, 1.1, 1.5]:
				var dir := there.basis * Vector3(sin(turn), 0, cos(turn))
				var out := box.size.z * 0.5 * absf(cos(turn)) + box.size.x * 0.5 * absf(sin(turn)) + far
				var spot := mid + dir * out
				var from := PhysicsRayQueryParameters3D.create(Vector3(spot.x, mid.y + 0.1 if mid.y < there.origin.y + 1.2 else mid.y, spot.z), Vector3(spot.x, mid.y - 3.0, spot.z), 1, body.exclude)
				var ground := space.intersect_ray(from)
				if ground.is_empty():
					continue
				spot.y = ground.position.y
				body.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.95)
				if not space.intersect_shape(body, 1).is_empty():
					continue
				var eye := spot + Player.EYE
				var hit := searcher.find(eye, (mid - eye).normalized())
				if not hit.is_empty() and hit.key == c.key:
					found = true
					if path != "" and shots < 3 and good % 7 == 3:
						shots += 1
						await _show_menu(game, spot, mid, path.replace(".png", "_search%d.png" % shots))
					break
			if found:
				break
		if found:
			good += 1
		else:
			failed.append("%s (%s)" % [c.design, c.room])
	print("AUTOTEST search: %d of %d can be searched; not: %s" % [good, it.containers.size(), ", ".join(failed)])
	var t0 := Time.get_ticks_usec()
	for q in 50:
		searcher.find(player.global_transform * Player.EYE, Vector3(sin(q * 0.4), -0.4, cos(q * 0.4)).normalized())
	print("AUTOTEST search: looking takes %.2f ms" % ((Time.get_ticks_usec() - t0) / 50000.0))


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
	for q in range(int(_args.get("from", "9")), tiles.size()):
		for home: Dictionary in _tile_homes(catalog, Vector2i(int(tiles[q][0]), int(tiles[q][1])), [_args.homes], (skip + count) * (6 if min_area > 0.0 else 1)):
			var area := 0.0
			for e: Dictionary in home.r.homes:
				area += e.room.area
			if area < min_area:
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
	var built := HomeFurnish.build(r.homes)
	node.add_child(FurnitureStreamer._node(built))
	var levels := {}
	for e: Dictionary in r.homes:
		var fr: InteriorBuilder.Frame = e.room.frame
		if not levels.has(e.k):
			levels[e.k] = [float(e.z), Rect2(e.room.box), fr]
		levels[e.k][1] = (levels[e.k][1] as Rect2).merge(e.room.box)
	var size := get_viewport().get_visible_rect().size
	for k: int in levels:
		if _args.get("plan", "1") == "0" or k > 1:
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
	var had := {}
	for e: Dictionary in r.homes:
		var h := HomeFurnish.new()
		h.furnish(e)
		var s: RoomSurvey = h.s
		if s.area < 2.0 or (_args.has("role") and s.role != _args.role) or int(e.k) > 1:
			continue
		had[s.role] = int(had.get(s.role, 0)) + 1
		if _args.has("only") and not s.role + str(had[s.role]) in String(_args.only).split(","):
			continue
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
			await _save("%s_%d_%s%d%s.png" % [path, e.k, s.role, had[s.role], "b" if view == 1 else ""])
		if _args.has("list"):
			print("  %s %s: %s" % [s.role, s.box.size, ", ".join(h.pieces.map(func(p): return p.d.id))])
	print("HOME %s tile %s building %d: %d rooms, %d pieces, %d vertices" % [home.kind, home.k, home.bi, r.homes.size(), built.get("pieces", 0), built.get("vertices", 0)])
	node.queue_free()


func _save(path: String) -> void:
	for _f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)
