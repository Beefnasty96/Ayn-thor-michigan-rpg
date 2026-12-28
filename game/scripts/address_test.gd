class_name AddressTest
extends Node
## Automated check of the addresses.
##   godot --headless -- --radius=0 --far=0 --address=find                 finds addresses however they are written
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --address=go [--to="415 E Front St, Traverse City;..."]
##       opens the screen with the buttons of the Thor, types them in, goes there and looks where it ended up
##   godot --headless -- --radius=0 --far=0 --address=plates --at=LON,LAT   how many buildings there have their number, and is it in view
##   godot -- --address=views --at=LON,LAT --shot=out.png [--kind=house] [--count=4] [--skip=0]      pictures of doors
##   godot -- --address=screen --type="415 e front" --shot=out.png          a picture of the screen

const PLACES := [
	# What is typed, what has to come out first.
	["300 monroe ave nw, grand rapids", "300 Monroe Ave NW", "Grand Rapids"],
	["300 Monroe Avenue Northwest Grand Rapids MI", "300 Monroe Ave NW", "Grand Rapids"],
	["2 woodward ave detroit", "2 Woodward Ave", "Detroit"],
	["415 East Front Street, Traverse City, Michigan", "415 E Front St", "Traverse City"],
	["100 n capitol lansing", "100 N Capitol Ave", "Lansing"],
	["2656 nebraska street detroit", "2656 Nebraska St", "Detroit"],
	["300 main st st joseph", "300 Main St", "Saint Joseph"],
	["300 monroe ave nw 49503", "300 Monroe Ave NW", "49503"],
	["45175 w 10 mile rd novi", "45175 W 10 Mile Rd", "Novi"],
	["12 mile rd warren", "12 Mile Rd", "Warren"],
	["8 mile rd, detroit", "", ""],
	["us 41, ishpeming", "US-41 W", "Ishpeming"],
	["traverse city state park", "Traverse City Modern Campground", "sites"],
	["no such street 5", "", ""],
]

var main: Node3D
var player: Player
var world: WorldStreamer
var screen: TravelScreen
var _failed := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	screen = main.travel
	await _wait(0.5)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	match String(args.address):
		"find":
			_find(args.get("q", ""))
		"plates":
			await _settle()
			_plates()
		"views":
			await _views(args)
		"screen":
			await _screen(args)
		_:
			await _go(args)
	print("AUTOTEST address: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _settle() -> void:
	# Drawing frames nobody looks at takes most of the time without a graphics card (needs --fixed-fps).
	RenderingServer.render_loop_enabled = false
	for _f in 3:
		await get_tree().process_frame
	var k := world.tile_of(world.to_world(player.global_position))
	var t := Time.get_ticks_msec()
	while world.pending_count() > 0 or not world._loaded.has(k) and Time.get_ticks_msec() - t < 90000:      # (its map pack may have to be downloaded)
		await get_tree().process_frame
		OS.delay_msec(3)
	RenderingServer.render_loop_enabled = true
	if not world._loaded.has(k):
		_say("tile %s is loaded" % k, false)


func _save(path: String) -> void:
	for _f in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)


func _say(what: String, ok: bool) -> void:
	if not ok:
		_failed += 1
	print("AUTOTEST address %s: %s" % ["ok" if ok else "FAILED", what])


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _find(only: String) -> void:
	var here := world.to_world(player.global_position)
	var t := Time.get_ticks_msec()
	AddressBook.load_list()
	print("  list of %d streets opened in %d ms" % [AddressBook._lines.size(), Time.get_ticks_msec() - t])
	for p: Array in (PLACES if only == "" else Array(only.split(";")).map(func(q): return [q, "", ""])):
		t = Time.get_ticks_msec()
		var r := AddressBook.find(p[0], here)
		var got := "nothing" if r.is_empty() else "%s, %s %s" % [r[0].title, r[0].place, r[0].note]
		var ok: bool = p[1] == "" or not r.is_empty() and r[0].title == p[1] and String(r[0].place).contains(p[2])
		_say("\"%s\" -> %s (%d found, %d ms)" % [p[0], got, r.size(), Time.get_ticks_msec() - t], ok)
		if only != "":
			for e: Dictionary in r.slice(1, 8):
				print("      ", e.title, ", ", e.place, "  ", e.note, "  ", e.flags)


## Every building that people live or work in should have a number, on a wall, in view.
func _plates() -> void:
	var k := world.tile_of(world.to_world(player.global_position))
	var tile: Dictionary = world._loaded[k]
	var space := player.get_world_3d().direct_space_state
	var own := AddressPlates.by_building(tile.data, tile.occ)
	var grid := InteriorBuilder.road_grid(tile.data.vec.get("roads", []))
	var count := {}
	var hidden := []
	for bi in tile.doors.size():
		var plan: Dictionary = tile.doors[bi]
		var kind: String = plan.get("kind", "(no door)")
		if not count.has(kind):
			count[kind] = [0, 0, 0, 0]
		count[kind][0] += 1
		if not own.has(bi):
			continue
		count[kind][1] += 1
		if own[bi].any(func(a): return a.flags & AddressBook.ESTIMATED):
			count[kind][2] += 1
		var look: Dictionary = _look(tile, bi)
		if look.is_empty():
			continue
		for p: Dictionary in AddressPlates.place(own[bi], bi, plan, look, tile.occ, grid):
			var at: Vector3 = tile.node.position + Vector3(p.at.x, p.z, p.at.y)
			var out := Vector3(-p.in.x, 0, -p.in.y)
			var q := PhysicsRayQueryParameters3D.create(at + out * 2.5 + Vector3.DOWN * 0.3, at + out * 0.05, 1, [player.get_rid()])
			var hit := space.intersect_ray(q)
			q.from = at + out * 0.3
			q.to = at - out * 0.3
			var wall := space.intersect_ray(q)
			if not hit.is_empty() or wall.is_empty() or absf((wall.position as Vector3).distance_to(at)) > 0.06:
				count[kind][3] += 1
				if hidden.size() < 12:
					var w := world.to_world(at)
					var ll := main._world_to_lonlat(w) as Vector2
					hidden.append("%s %s \"%s\" at %.6f,%.6f %s" % [kind, p.text, plan.get("name", ""), ll.x, ll.y,
						"nothing behind it" if wall.is_empty() else "something in front of it" if not hit.is_empty() else "not on the wall"])
	print("  tile %s   kind: buildings, with a number, of those estimated, plates not in view" % k)
	for kind: String in count:
		print("    %-12s %5d %5d %5d %5d" % [kind, count[kind][0], count[kind][1], count[kind][2], count[kind][3]])
	for h: String in hidden:
		print("    not in view: ", h)


## The windows and heights of a building; one without a door doesn't keep them.
func _look(tile: Dictionary, bi: int) -> Dictionary:
	var plan: Dictionary = tile.doors[bi]
	return plan.facade if plan.has("facade") else Facade.plan(tile.data.vec.buildings[bi], tile.data, {}, bi, tile.occ)


func _go(args: Dictionary) -> void:
	await _press(JOY_BUTTON_BACK)
	_say("Select opens the screen, %d towns in the list" % screen.results.size(), screen.is_open() and screen.results.size() == main.DESTINATIONS.size() and not player.can_process())
	await _press(JOY_BUTTON_B)
	await _wait(0.2)
	_say("B closes it", not screen.is_open() and player.can_process())
	for to: String in String(args.get("to", "300 Monroe Ave NW, Grand Rapids")).split(";"):
		await _press(JOY_BUTTON_BACK)
		screen._press("Clear")
		for c in to.to_lower():
			await _type(c)
		_say("typed with the D-pad: %s" % screen.text, screen.text == to.to_lower())
		var t := Time.get_ticks_msec()
		while screen.busy and Time.get_ticks_msec() - t < 20000:
			await get_tree().process_frame
		if screen.results.is_empty():
			_say("nothing found for %s" % to, false)
			await _press(JOY_BUTTON_B)
			continue
		var r: Dictionary = screen.results[0]
		print("  found %s, %s %s in %d ms" % [r.title, r.place, r.note, Time.get_ticks_msec() - t])
		await _press(JOY_BUTTON_START)
		t = Time.get_ticks_msec()
		while not main._going.is_empty() and Time.get_ticks_msec() - t < 240000:
			await get_tree().process_frame
			OS.delay_msec(2)
		_say("arrived after %.1f s" % ((Time.get_ticks_msec() - t) / 1000.0), main._going.is_empty())
		await _wait(1.5)
		_there(r)
		if args.has("path"):
			await _settle()
			await _save(String(args.path).replace(".png", "_%s.png" % String(r.title).to_lower().replace(" ", "_")))


func _type(c: String) -> void:
	var want := "Space" if c == " " else c
	var to := {}
	for k: Dictionary in screen._keys:
		if k.say == want:
			to = k
	for _step in 14:
		var k: Dictionary = screen._keys[screen._key]
		if k.say == want:
			break
		if k.y != to.y:
			await _press(JOY_BUTTON_DPAD_DOWN if to.y > k.y else JOY_BUTTON_DPAD_UP)
		else:
			await _press(JOY_BUTTON_DPAD_RIGHT if to.x > k.x else JOY_BUTTON_DPAD_LEFT)
	await _press(JOY_BUTTON_A)


## Does the player stand on the ground, looking at the plate with the number?
func _there(r: Dictionary) -> void:
	var tile: Dictionary = world._loaded[r.k]
	var away := world.to_world(player.global_position).distance_to(r.w)
	var bi := AddressPlates.building_at(tile.occ, r.at)
	_say("standing on the ground, %.0f m from the middle of the building" % away, player.is_on_floor() and not player.flying)
	if bi < 0 or int(r.flags) & AddressBook.NO_BUILDING:
		return
	var own: Array = AddressPlates.by_building(tile.data, tile.occ).get(bi, [])
	var grid := InteriorBuilder.road_grid(tile.data.vec.get("roads", []))
	var plates := AddressPlates.place(own, bi, tile.doors[bi], _look(tile, bi), tile.occ, grid)
	var seen := false
	for p: Dictionary in plates:
		var at: Vector3 = tile.node.position + Vector3(p.at.x, p.z, p.at.y)
		var way := at - player.eyes()
		var angle := rad_to_deg((-player.camera.global_basis.z).angle_to(way))
		print("    plate \"%s\", %.1f m away, %.0f degrees off" % [p.text, way.length(), angle])
		seen = seen or angle < 40.0 and way.length() < 12.0
	_say("its number is in view", seen)


func _views(args: Dictionary) -> void:
	await _settle()
	main.hud.visible = false
	player.set_flying(true)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var k := world.tile_of(world.to_world(player.global_position))
	var here := world.to_tile(k, player.global_position)
	var tile: Dictionary = world._loaded[k]
	var own := AddressPlates.by_building(tile.data, tile.occ)
	var grid := InteriorBuilder.road_grid(tile.data.vec.get("roads", []))
	var list := own.keys().filter(func(bi): return not tile.doors[bi].is_empty() and (not args.has("kind") or tile.doors[bi].kind == args.kind))
	list.sort_custom(func(a, b): return (tile.doors[a].c as Vector2).distance_to(Vector2(here.x, here.z)) < (tile.doors[b].c as Vector2).distance_to(Vector2(here.x, here.z)))
	var skip := int(args.get("skip", 0))
	for q in int(args.get("count", 4)):
		if skip + q >= list.size():
			break
		var bi: int = list[skip + q]
		var p: Dictionary = AddressPlates.place(own[bi], bi, tile.doors[bi], tile.doors[bi].facade, tile.occ, grid)[0]
		var out := Vector3(-p.in.x, 0, -p.in.y)
		var far := float(args.get("dist", 5.0))
		var at: Vector3 = tile.node.position + Vector3(p.at.x, p.z, p.at.y) + out * far + out.cross(Vector3.UP) * far * 0.25
		player.global_position = at - player.camera.position
		var way := -out - out.cross(Vector3.UP) * 0.25
		player.set_look(atan2(-way.x, -way.z), 0.0)
		print("  %s %s %s" % [tile.doors[bi].kind, p.text, tile.doors[bi].get("name", "")])
		await _settle()
		await _save(String(args.path).replace(".png", "_%d.png" % q))


func _screen(args: Dictionary) -> void:
	screen.open()
	for c in String(args.get("type", "")):
		screen._press("Space" if c == " " else c)
	while screen.busy:
		await get_tree().process_frame
	await _save(args.path)
	if args.has("line"):
		await _press(JOY_BUTTON_RIGHT_SHOULDER)
		await _save(String(args.path).replace(".png", "_list.png"))
