class_name MoveTest
extends Node
## Automated checks of moving furniture, of trucks as a base, and of sleeping:
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --move=1       with the Thor's buttons: takes up furniture in a house, puts it
##       elsewhere, takes a mattress and a chest of drawers to a pickup, drives off, sleeps there, closes the game and starts again
##   ... --move=pieces                   every piece of furniture in the houses near by: how many can be moved, and what the others are
##   ... --move=truck [--kinds=a,b] [--shot=out.png]    a mattress, a dresser and a box in the back of trucks one walks into: ride, sleep, keep
##   ... --move=views --shot=out.png     pictures

var main: Node
var world: WorldStreamer
var player: Player
var stash: Stash
var searcher: Searcher
var placer: Placer
var cars: Cars
var good := 0
var bad := 0
var _spots := []


func _check(what: String, ok: bool, more := "") -> void:
	print("MOVE %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	world = main.streamer
	player = main.player
	stash = main.searcher.stash
	searcher = main.searcher
	placer = main.placer
	cars = main.cars
	cars.no_gift = true
	RenderingServer.render_loop_enabled = false          # nothing is drawn but the pictures (this needs --fixed-fps)
	await _until(func(): return world.pending_count() == 0, 60.0)
	match args.move:
		"pieces":
			await _pieces()
		"truck":
			await _trucks(String(args.get("kinds", "u_howl")).split(","), args.get("path", ""))
		"views":
			await _all(args.get("path", "move.png"))
		_:
			await _all("")
	print("MOVE %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _until(so: Callable, seconds: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not so.call() and Time.get_ticks_msec() - t0 < seconds * 1000.0:
		await get_tree().process_frame
	return so.call()


func _steps(n: int) -> void:
	for _k in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _button(b: JoyButton, seconds := 0.08) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _steps(maxi(roundi(seconds * 60.0), 2) if down else (20 if seconds > 0.3 else 3))


func _trigger(a: JoyAxis) -> void:
	for v: float in [1.0, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = a
		e.axis_value = v
		Input.parse_input_event(e)
		await _steps(3)


# ------------------------------------------------------------------ getting there

func _go_in() -> Dictionary:
	var here := world.to_world(player.global_position)
	var f := world.find_kind(here, "house")
	if f.is_empty():
		return {}
	var d := world.door_of(f.k, f.bi)
	var w := Vector2(f.k.x * WorldStreamer.TILE + d.c.x, (f.k.y + 1) * WorldStreamer.TILE - d.c.y)
	player.set_flying(true)
	player.global_position = world.to_scene(w, float(d.floor) + 1.2)
	player.velocity = Vector3.ZERO
	var key := "%d_%d_%d" % [f.k.x, f.k.y, f.bi]
	await _until(func(): return world._interiors.get(key, {}).has("props") and world.interiors_pending() == 0, 90.0)
	var it: Dictionary = world._interiors.get(key, {})
	if not it.has("props"):
		return {}
	it["key"] = key
	await _steps(3)
	_spots = HomeTest._walk(it, player, 0.25, world.door_of(it.k, it.bi), InteriorBuilder._ring(world._loaded[it.k].data.vec.buildings[it.bi]))
	return it


func _stand(at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = at + Vector3.UP * 0.02
	player.velocity = Vector3.ZERO
	await _steps(3)


func _look(at: Vector3) -> void:
	var d := at - player.eyes()
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _steps(8)


## Where somebody stands to look at a piece of a building: [feet, look at] or [].
func _view_of(it: Dictionary, props: Props, n: int) -> Array:
	var m: Dictionary = props.made[n]
	var at: Transform3D = it.node.global_transform * (m.at as Transform3D)
	var s: Vector3 = m.s
	var mid := at * (s * 0.5)
	var near := _spots.filter(func(p): return (p + Player.EYE).distance_to(mid) < 2.6)
	near.sort_custom(func(a, b): return absf(a.distance_to(mid) - 1.4) < absf(b.distance_to(mid) - 1.4))
	for p: Vector3 in near.slice(0, 40):
		for o: Vector3 in [Vector3(0.5, 0.8, 0.9), Vector3(0.5, 0.5, 1.0), Vector3(0.5, 0.45, 0.5), Vector3(0.2, 0.9, 0.6), Vector3(0.8, 0.3, 0.98)]:
			var to := at * (s * o)
			var eye := p + Player.EYE
			var hit := searcher._find_piece(eye, (to - eye).normalized())
			if not hit.is_empty() and hit.get("props") == props and int(hit.piece) == n:
				return [p, to]
	return []


## The pieces of a building that `so` says yes to, and that can be seen: [[props, number, view], ...]
func _some(it: Dictionary, so: Callable) -> Array:
	var out := []
	for props: Props in it.props:
		for n in props.made.size():
			var m: Dictionary = props.made[n]
			if m.has("gone") or not so.call(FurnitureCatalog.design(m.d), m):
				continue
			var v := _view_of(it, props, n)
			if not v.is_empty():
				out.append([props, n, v])
	return out


# ------------------------------------------------------------------ how much of it moves

func _pieces() -> void:
	var it := await _go_in()
	if it.is_empty():
		_check("a house", false)
		return
	var fine := 0
	var no := {}
	var slowest := 0
	for props: Props in it.props:
		for n in props.made.size():
			var m: Dictionary = props.made[n]
			var d := FurnitureCatalog.design(m.d)
			if d.has("item"):
				continue
			var t0 := Time.get_ticks_usec()
			var why := placer.why_not({"props": props, "piece": n, "house": it.key, "home": it})
			slowest = maxi(slowest, Time.get_ticks_usec() - t0)
			print("%-32s %4d lb   %s" % [d.n, roundi(FurnitureCatalog.heft(d, m.s)), why])
			if why == "":
				fine += 1
			else:
				no[d.n] = why
	_check("most of it can be moved", fine > no.size(), "%d can, %d kinds can't, %.1f ms" % [fine, no.size(), slowest / 1000.0])


# ------------------------------------------------------------------ all of it

func _contents(it: Dictionary) -> Array:
	var out := []
	for key: String in stash.contents:
		if key.begins_with(String(it.f) + "/"):
			out.append_array(stash.contents[key].map(func(o): return o.id))
	return out


## Turns around until there is a place for what is in the arms. Returns whether there is.
func _find_room() -> bool:
	for tilt: float in [-0.6, -0.8, -0.45, -1.0]:
		for k in 24:
			player.set_look(TAU * k / 24.0, tilt)
			await _steps(3)
			if not placer.where.is_empty():
				return true
	return false


func _all(path: String) -> void:
	var it := await _go_in()
	if it.is_empty():
		_check("a house", false)
		return
	_check("somewhere to stand", _spots.size() > 20, "%d places" % _spots.size())
	# --- a chest of drawers
	var chests := _some(it, func(d, m): return d.k == "case" and d.has("lb") and not d.has("hang") and FurnitureCatalog.fixed(d, m.s) == "" and FurnitureCatalog.heft(d, m.s) < 130 and m.s.x < 1.3)
	_check("something with drawers", not chests.is_empty(), str(chests.size()))
	if chests.is_empty():
		return
	var e: Array = chests[0]
	var m: Dictionary = (e[0] as Props).made[e[1]]
	await _stand(e[2][0])
	await _look(e[2][1])
	var t0 := Time.get_ticks_usec()
	for _k in 50:
		searcher._find_piece(player.eyes(), -player.camera.global_transform.basis.z)
	print("looking for furniture: %.2f ms" % ((Time.get_ticks_usec() - t0) / 50000.0))
	_check("prompt", main.prompt.text.contains("Hold") and main.prompt.text.contains("Move"), main.prompt.text)
	var box: Dictionary = searcher.target
	if box.is_empty() or int(box.get("piece", -1)) != int(e[1]):
		box = stash._containers_of({"props": e[0], "piece": e[1], "home": it})[0]
	stash.of(box).append(Items.make("wrench"))
	stash.changed(box)
	if path != "":
		await _picture(path, "1_before")
	await _button(JOY_BUTTON_X)
	_check("a tap searches it", searcher.is_open(), searcher._title.text)
	await _button(JOY_BUTTON_B)
	await _steps(6)
	var had := 0
	for c: Dictionary in stash._containers_of({"props": e[0], "piece": e[1], "home": it}):
		had += stash.of(c).size()
	var pieces := world.containers_near(player.global_position, 4.0).size()
	await _button(JOY_BUTTON_X, 0.6)
	var held := placer.held()
	_check("holding it takes it up", not held.is_empty() and held.id == m.d, str(held.get("id", "")))
	if held.is_empty():
		return
	_check("with what was in it", _contents(held).size() == had and "wrench" in _contents(held), "%d things, %d lb" % [had, roundi(Items.weight(held))])
	_check("it is gone from there", m.has("gone") and world.containers_near(player.global_position, 4.0).size() < pieces)
	_check("it weighs on them", player.stamina.loads.get("furniture", 0.0) > 5.0)
	await _button(JOY_BUTTON_B)
	await _steps(6)
	_check("B puts it back", placer.held().is_empty() and stash.laid.count() == 1, "%d lie there" % stash.laid.count())
	var lies: Dictionary = _the(held)
	_check("where it was", not lies.is_empty() and stash.laid.place_of(lies).origin.distance_to(it.node.global_transform * (m.at as Transform3D) * Vector3(m.s.x * 0.5, 0, m.s.z * 0.5)) < 0.03)
	await _look(e[2][1])
	await _button(JOY_BUTTON_X, 0.6)
	_check("up again", is_same(placer.held(), held))
	var room := false
	for p: Vector3 in _spots:
		if p.distance_to(e[2][0]) > 1.5 and absf(p.y - e[2][0].y) < 0.3:
			await _stand(p)
			if await _find_room():
				room = true
				break
	_check("another place for it", room, placer.why)
	if room:
		var was := placer.where.at as Transform3D
		await _button(JOY_BUTTON_LEFT_SHOULDER)
		await _steps(4)
		_check("L1 turns it a quarter", placer.where.is_empty() or absf(absf(wrapf((placer.where.at as Transform3D).basis.get_euler().y - was.basis.get_euler().y, -PI, PI)) - PI * 0.5) < 0.05 or placer._wall_near(was.origin, placer._look.box) != Vector3.ZERO)
		await _button(JOY_BUTTON_RIGHT_SHOULDER)
		if path != "":
			await _picture(path, "2_placing")
		await _button(JOY_BUTTON_A)
		await _steps(6)
		lies = _the(held)
		_check("it stands there", placer.held().is_empty() and not lies.is_empty() and lies.has("props"))
		_check("and is no longer a load", not player.stamina.loads.has("furniture"))
		var at := stash.laid.place_of(lies)
		player.global_position = at * Vector3(0, 0.02, held.made.s.z * 0.5 + 0.75)
		player.velocity = Vector3.ZERO
		await _steps(3)
		await _look(at * Vector3(0, held.made.s.y * 0.7, held.made.s.z * 0.5))
		_check("it can be searched", searcher.target.get("owner", {}).get("f", "") == held.f, str(searcher.target.get("name", "")))
		if not searcher.target.is_empty():
			_check("with the same things in it", _contents(held).size() == had)
		if path != "":
			await _picture(path, "3_placed")
		placer._whole = true
		var blocked := placer._in_the_way(at, ItemLooks.of(held).box, 0.03)
		placer._whole = false
		_check("nothing else fits into it", blocked != "", blocked)
	# --- a bed: only the mattress
	var beds := _some(it, func(d, _m): return d.k == "bed")
	_check("a bed", not beds.is_empty())
	var soft := {}
	if not beds.is_empty():
		e = beds[0]
		await _stand(e[2][0])
		await _look(e[2][1])
		_check("sleep is offered", main.prompt.text.contains("Sleep"), main.prompt.text)
		await _button(JOY_BUTTON_X, 0.6)
		if placer.held().is_empty():
			# A queen bed is heavy: tell the player so.
			_check("too heavy", placer.why_not(searcher.piece) != "" if not searcher.piece.is_empty() else false, main.shot_note.text)
		else:
			await _trigger(JOY_AXIS_TRIGGER_LEFT)
			soft = placer.held()
			_check("only the mattress", soft.get("id", "") == "mattress", "%s, %d lb" % [soft.get("id", ""), roundi(Items.weight(soft))])
			if path != "":
				await _picture(path, "4_mattress")
			_check("the bed stays", stash.laid.list.values().any(func(l): return l.any(func(r): return r.it.has("made") and r.it.made.l.has("bare"))))
	# --- the truck
	var w := world.to_world(player.global_position)
	var truck := await _truck(w)
	_check("a pickup", truck != null)
	if truck == null:
		return
	var id := truck.state.id
	truck.state.trunk = []
	var heavy0 := truck.mass
	if soft.is_empty():
		soft = {"id": "mattress", "f": stash._name(), "made": {"d": "mattress", "s": Vector3(0.98, 0.22, 1.9), "l": FurnitureTest._look(RandomNumberGenerator.new(), FurnitureCatalog.design("mattress"), "farmhouse"), "r": 3}}
		placer._hold_up(soft)
	if soft.made.s.x > 1.4:
		# (Off a queen bed it lies on the boxes of the wheels.)
		print("a wide mattress: %s" % soft.made.s)
	_check("the mattress goes into the bed of the truck", await _load_up(truck, 0.0), placer.why)
	if path != "":
		await _picture(path, "5_in_the_truck")
	# The chest of drawers, too, and a jar on the floor of it.
	placer._hold_up(stash.take_moved(_the(held))) if not _the(held).is_empty() else null
	var fits := await _load_up(truck, 0.4)
	if not fits:
		print("the chest: %s" % placer.why)
		placer._empty_arms()
	var box_item := Items.make("cardboard_box" if ItemKinds.ALL.has("cardboard_box") else "wrench")
	stash.carry.take(box_item)
	placer.begin(box_item)
	_check("a small thing goes in, too", await _load_up(truck, 0.4), placer.why)
	await _steps(20)
	var load: Array = truck.state.load
	_check("the load", load.size() == (3 if fits else 2) and load.all(func(r): return r.has("node")), "%d things, %d lb" % [load.size(), roundi(truck.state.load_weight())])
	_check("the truck feels it", truck.mass > heavy0 + 10.0, "%d kg more" % roundi(truck.mass - heavy0))
	# --- driving
	var from := truck.global_position
	var places := load.map(func(r): return r.at)
	stash.carry.take(CarLoot.key(truck.state))
	player.get_on(truck)
	truck.toggle_engine_with(stash.carry)
	await _steps(120)
	_check("the engine runs", truck.running)
	player.auto_move = Vector2(0, -1)
	await _steps(360)
	var far := truck.global_position.distance_to(from)
	_check("it drives with the load", far > 15.0, "%.0f m, %d mph" % [far, roundi(absf(truck.speed) * 2.237)])
	var rides := true
	for k in load.size():
		var node: Node3D = load[k].node
		var here := truck.global_transform.affine_inverse() * node.global_transform
		var foot: Transform3D = (places[k] as Transform3D) * (ItemLooks.foot_of(load[k].it.made) if load[k].it.has("made") else ItemLooks.of(load[k].it).turn as Transform3D)
		rides = rides and here.origin.distance_to(foot.origin) < 0.6
	_check("the load rides along", rides)
	player.auto_move = Vector2(0, 1)
	for _k in 600:
		await get_tree().physics_frame
		if truck.speed < 0.5:
			break
	player.auto_move = Vector2.ZERO
	await _steps(120)
	truck.toggle_engine_with(stash.carry)
	player.get_off()
	await _steps(60)
	# --- walking away and back
	var stands := truck.global_transform
	player.global_position = truck.global_position + Vector3(30, 2, 0)
	await _until(func(): return not cars.live.has(id), 10.0)
	await _steps(30)
	_check("from afar it is only drawn, and its load, too", not cars.live.has(id) and load.all(func(r): return r.has("node") and is_instance_valid(r.node)) and stash.laid.riding[id].global_position.distance_to(stands.origin) < 0.3)
	# --- keeping it
	await _keep(id)
	load = cars.records[id].state.load
	var beside := func(): return (stash.laid.frame_of(id) as Transform3D)
	# --- sleeping on it
	var mine: Dictionary = {}
	for r: Dictionary in load:
		if r.it.id == "mattress":
			mine = r
	player.global_position = (beside.call() as Transform3D) * Vector3(-1.75, 0.3, CarCatalog.hold("f_minus").get_center().z)
	await _until(func(): return cars.live.has(id), 10.0)
	await _steps(40)
	await _see_bed(id, mine)
	_check("sleep is offered in the truck", main.prompt.text.contains("Sleep"), main.prompt.text)
	player.health.safe = false
	player.health.hurt("thigh_l", 12.0, "bruise", "a test")
	player.stamina.left = 20.0
	var sore: float = player.health.health()
	if path != "":
		await _picture(path, "6_base")
	var sleeper: Sleeper = main.survivor.sleeper
	await _button(JOY_BUTTON_B)
	_check("asleep", sleeper.on)
	for _k in 600:
		await get_tree().process_frame
		if not sleeper.on:
			break
	var night := sleeper.slept
	_check("hours go by", night > 3600.0, Survivor.say_time(night))
	await _button(JOY_BUTTON_A)
	_check("a button wakes them", not sleeper.on and player.process_mode == Node.PROCESS_MODE_INHERIT)
	_check("rested and healed", player.stamina.left > 60.0 and player.health.health() > sore, "breath %d, health %d, was %d" % [roundi(player.stamina.left), roundi(player.health.health()), roundi(sore)])
	sleeper.awake = 60.0
	_check("not tired any more", sleeper.why_not().contains("tired"), sleeper.why_not())
	# --- and out again
	await _see_bed(id, mine)
	await _button(JOY_BUTTON_X, 0.6)
	_check("out of the truck again", placer.held().get("id", "") == "mattress" and not load.any(func(r): return is_same(r, mine)), main.shot_note.text)
	main.survivor._on_died("a test")
	_check("the dead let go of it", placer.held().is_empty())


## Goes around the truck until the eyes meet the mattress and not what stands beside it.
func _see_bed(id: String, mine: Dictionary) -> void:
	var room := CarCatalog.hold("f_minus")
	for side: float in [1.0, -1.0]:
		for z: float in [0.5, 0.8, 0.2]:
			player.global_position = (stash.laid.frame_of(id) as Transform3D) * Vector3(side * 1.55, 0.3, lerpf(room.position.z, room.end.z, z))
			player.velocity = Vector3.ZERO
			await _steps(20)
			for q: float in [0.0, 0.6, -0.6]:
				await _look(stash.laid.place_of(mine) * Vector3(0, 0.2, q))
				if main.prompt.text.contains("Sleep"):
					return


## The record of a piece of furniture that stands somewhere.
func _the(it: Dictionary) -> Dictionary:
	for r: Dictionary in stash.laid._all():
		if is_same(r.it, it) or (r.it.has("f") and r.it.f == it.get("f", "-")):
			return r
	return {}


## A pickup on a straight road near by, and nobody else on it.
func _truck(w: Vector2, kind := "f_minus") -> Car:
	player.set_flying(true)
	var road := CarTest.new()
	road.main = main
	road.streamer = world
	road.player = player
	road.cars = cars
	var e: Array = road._road(120.0) if road.has_method("_road") else []
	road.free()
	if e.is_empty():
		return null
	for id: String in cars.records.keys():
		if id.begins_with("put") and not cars.live.has(id):
			cars._remove(id)
	player.global_position = world.to_scene(e[0], 0.0) + Vector3.UP * (float(world.height_at(e[0])) + 1.0)
	await _until(func(): return world.pending_count() == 0 and world.interiors_pending() == 0, 30.0)
	for r: Dictionary in cars.around(e[0], 150.0):
		if not cars.live.has(r.id):
			cars._remove(r.id)
	var c := cars.put(kind, 0, e[0] + e[1] * 8.0, atan2(-e[1].x, e[1].y))
	if c != null:
		Cars.make_good(c.state)
		c.refresh()
		player.global_position = c.to_global(Vector3(-1.9, 0.4, 0.0))
	await _steps(30)
	return c


## Goes about in the back until what is in the arms fits somewhere, and puts it there. up: on the shelf over the cab.
func _stow(truck: Car, up := false) -> bool:
	var room := truck.hold
	var goal := truck.loft if up else room
	player.set_flying(false)
	for from: float in ([0.9, 1.3, 1.7] if up else [2.0, 2.8, 1.4, 3.6]):
		if from > room.size.z - 0.4:
			continue
		for x: float in [0.0, 0.4, -0.4]:
			player.global_position = truck.to_global(Vector3(x, room.position.y + 0.04, room.position.z + from))
			player.velocity = Vector3.ZERO
			await _steps(6)
			for to: Vector3 in [Vector3(0.5, 0, 0.5), Vector3(0.15, 0, 0.1), Vector3(0.85, 0, 0.1), Vector3(0.15, 0, 0.35), Vector3(0.85, 0, 0.35), Vector3(0.1, 0, 0.8), Vector3(0.9, 0, 0.8)]:
				var at := goal.position + goal.size * to
				await _look(truck.to_global(at + Vector3.UP * 0.02))
				if placer.where.get("car", "") == truck.state.id:
					var many := truck.state.load.size()
					await _button(JOY_BUTTON_A)
					return truck.state.load.size() == many + 1
	return false


func _trucks(kinds: PackedStringArray, path: String) -> void:
	for kind in kinds:
		await _in_truck(kind, path)


func _in_truck(kind: String, path: String) -> void:
	var truck := await _truck(world.to_world(player.global_position), kind)
	_check(kind, truck != null)
	if truck == null:
		return
	var id := truck.state.id
	truck.state.trunk = []
	truck.open_back(true)
	await _steps(80)
	var rng := RandomNumberGenerator.new()
	var made := func(d: String, s: Vector3) -> Dictionary:
		return {"id": d, "f": stash._name(), "inside": 0.0, "made": {"d": d, "s": s, "l": FurnitureTest._look(rng, FurnitureCatalog.design(d), "farmhouse"), "r": 3}}
	var chest: String = "file_wood"
	var pieces := [made.call("mattress", Vector3(0.98, 0.22, 1.9)), made.call(chest, Vector3(0.45, 0.75, 0.55))]
	for it: Dictionary in pieces:
		placer._hold_up(it)
		await _steps(20)
		if path != "" and it.id == chest:
			await _picture(path, kind + "_empty")
		_check("%s: %s goes in" % [kind, it.id], await _stow(truck), placer.why)
	if truck.loft.has_volume():
		var up: Dictionary = made.call("mattress", Vector3(0.98, 0.22, 1.9))
		placer._hold_up(up)
		await _steps(20)
		var there := await _stow(truck, true)
		var r := _the(up)
		_check(kind + ": a mattress over the cab", there and absf((r.at as Transform3D).origin.y - truck.loft.position.y) < 0.12, placer.why)
	placer._empty_arms()
	var box := Items.make("wrench")
	stash.carry.take(box)
	placer.begin(box)
	await _steps(20)
	_check(kind + ": a small thing, too", await _stow(truck), placer.why)
	var stove := Items.make("coalman_stove")
	stash.carry.take(stove)
	placer.begin(stove)
	await _steps(20)
	var stands := await _stow(truck)
	_check(kind + ": a camp stove", stands, placer.why)
	if stands:
		var no := BoatLoadTest.fold(stash, truck.state.load[-1], truck.state.load, stash.laid.rooms_in(id))
		_check(kind + ": its pots and tank stay in there", no == "", no)
	var load: Array = truck.state.load
	# From inside, with the back shut.
	player.global_position = truck.standing_room()
	player.velocity = Vector3.ZERO
	await _steps(10)
	truck.open_back(false)
	await _steps(80)
	_check(kind + ": shut in", Car.shut_in(player) == truck)
	var stowed := _the(pieces[1])
	var seen := await _see_in(truck, stowed, "Search")
	_check(kind + ": the drawers can be searched", seen and searcher.target.get("owner", {}).get("f", "") == pieces[1].f, main.prompt.text)
	_check(kind + ": sleep is offered", await _see_in(truck, _the(pieces[0]), "Sleep"), main.prompt.text)
	if path != "":
		await _picture(path, kind + "_base")
	var sleeper: Sleeper = main.survivor.sleeper
	sleeper.awake = 7200.0
	await _button(JOY_BUTTON_B)
	await _steps(200)
	_check(kind + ": asleep in there", sleeper.on and sleeper.slept > 600.0, Survivor.say_time(sleeper.slept))
	await _button(JOY_BUTTON_A)
	_check(kind + ": still in there", Car.shut_in(player) == truck)
	# Driving.
	var places := load.map(func(r): return r.at)
	player.global_position = truck.to_global(Vector3(-truck.half - 0.6, 0.4, -1.0))
	await _steps(5)
	stash.carry.take(CarLoot.key(truck.state))
	var from := truck.global_position
	player.get_on(truck)
	truck.toggle_engine_with(stash.carry)
	await _steps(120)
	player.auto_move = Vector2(0, -1)
	await _steps(360)
	var far := truck.global_position.distance_to(from)
	_check(kind + ": it drives with the load", far > 12.0 and truck.global_basis.y.y > 0.95, "%.0f m, %d mph" % [far, roundi(absf(truck.speed) * 2.237)])
	_check(kind + ": and all of it is in its place", range(load.size()).all(func(k): return load[k].at == places[k] and is_instance_valid(load[k].node) and truck.global_position.distance_to(load[k].node.global_position) < truck.long))
	player.auto_move = Vector2(0, 1)
	for _k in 900:
		await get_tree().physics_frame
		if truck.speed < 0.5:
			break
	player.auto_move = Vector2.ZERO
	await _steps(120)
	truck.toggle_engine_with(stash.carry)
	player.get_off()
	await _steps(60)
	await _keep(id)
	player.global_position = truck.global_position + Vector3(70, 3, 0) if is_instance_valid(truck) else player.global_position + Vector3(70, 3, 0)
	await _until(func(): return not cars.live.has(id), 10.0)


## Looks at a piece in the back from wherever that works, until the prompt says `word`.
func _see_in(truck: Car, r: Dictionary, word: String) -> bool:
	if r.is_empty():
		return false
	for from: float in [1.4, 2.2, 3.0, 0.8, 3.8]:
		if from > truck.hold.size.z - 0.3:
			continue
		for x: float in [0.0, 0.5, -0.5]:
			player.global_position = truck.to_global(Vector3(x, truck.hold.position.y + 0.3, truck.hold.position.z + from))
			player.velocity = Vector3.ZERO
			await _steps(15)
			for q: Vector3 in [Vector3(0, 0.6, 0.5), Vector3(0, 0.95, 0), Vector3(0, 0.95, 0.35), Vector3(0, 0.95, -0.35)]:
				await _look(stash.laid.place_of(r) * ((r.it.made.s as Vector3) * q))
				if main.prompt.text.contains(word):
					return true
	return false


## Looks into the bed from beside it until what is in the hands fits, and puts it down.
func _load_up(truck: Car, _along: float) -> bool:
	var room := CarCatalog.hold(truck.state.kind)
	player.set_flying(false)
	for side: float in [-1.0, 1.0]:
		for z: float in [0.5, 0.75, 0.3]:
			player.global_position = truck.to_global(Vector3(side * (truck.half + 0.45), 0.35, lerpf(room.position.z, room.end.z, z)))
			player.velocity = Vector3.ZERO
			await _steps(12)
			for x: float in [0.0, 0.3, -0.3]:
				for q: float in [0.5, 0.8, 0.2]:
					await _look(truck.to_global(Vector3(x, room.position.y + 0.02, lerpf(room.position.z, room.end.z, q))))
					if placer.where.get("car", "") == truck.state.id:
						var many := truck.state.load.size()
						await _button(JOY_BUTTON_A)
						return truck.state.load.size() == many + 1
	return false


## On the disk and back, as if the game had been closed.
func _keep(id: String) -> void:
	var kept: ThingsKept = main.kept
	kept.file = "user://move_test.dat"
	var before := []
	for r: Dictionary in stash.laid._all():
		before.append([r.it.id, r.at, r.it.get("inside", 0.0)])
	var things := {}
	for key: String in stash.contents:
		if key.begins_with("f"):
			things[key] = stash.contents[key].size()
	kept.save()
	for r: Dictionary in stash.laid._all():
		stash.laid._hide(r)
	stash.laid.list.clear()
	stash.contents.clear()
	stash.touched.clear()
	stash.gone.clear()
	stash.less.clear()
	cars._remove(id)
	await _steps(30)
	kept.restore()
	await _steps(60)
	var after := []
	for r: Dictionary in stash.laid._all():
		after.append([r.it.id, r.at, r.it.get("inside", 0.0)])
	var same := before.size() == after.size() and before.all(func(b): return after.any(func(a): return a[0] == b[0] and (a[1] as Transform3D).is_equal_approx(b[1]) and is_equal_approx(a[2], b[2])))
	_check("all of it is still there in the next game", same and before.size() > 1, "%d and %d" % [before.size(), after.size()])
	_check("with what is in it", things.keys().all(func(k): return stash.contents.get(k, []).size() == things[k]))
	_check("and it is to be seen", stash.laid.riding.has(id) and cars.records[id].state.load.all(func(r): return r.has("node") and is_instance_valid(r.node)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept.file))


func _picture(path: String, name_: String) -> void:
	await _steps(4)
	RenderingServer.render_loop_enabled = true
	for _k in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.get_basename() + "_" + name_ + ".png")
	RenderingServer.render_loop_enabled = false
