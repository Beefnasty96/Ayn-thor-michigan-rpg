class_name BoatLoadTest
extends Node
## Automated check of putting furniture, bags and other things on boats (BoatLoad), started by BoatTest.
##   godot --headless --fixed-fps 60 -- --radius=1 --far=0 --boats=load --at=-85.5935,44.7755     a pontoon as a home: furniture, a bag, driving,
##       getting up, sleeping, dropping things, far away and back, the disk, and the trailer
##   ... --boats=loadkinds [--kinds=lake,jon]      what goes on each kind of boat, and that it still floats and moves with all it bears
##   godot --fixed-fps 60 -- --boats=loadviews --shot=out.jpg [--what=pontoon,tin,lake,rec]      pictures

const NIGHTSTAND := {"d": "nightstand_2", "s": Vector3(0.45, 0.55, 0.38)}
const DRESSER := {"d": "bachelor_chest", "s": Vector3(0.70, 0.75, 0.42)}
const MATTRESS := {"d": "mattress", "s": Vector3(0.96, 0.22, 1.88)}

var t: BoatTest
var main: Node3D
var player: Player
var streamer: WorldStreamer
var boats: Boats
var stash: Stash
var placer: Placer
var _cam: Camera3D


func run(test: BoatTest, args: Dictionary) -> void:
	t = test
	main = t.main
	player = t.player
	streamer = t.streamer
	boats = t.boats
	stash = main.searcher.stash
	placer = main.placer
	RenderingServer.render_loop_enabled = false          # (needs --fixed-fps)
	await t._wait(0.5)
	match String(args.boats):
		"loadkinds": await _kinds(args.get("kinds", ",".join(BoatCatalog.ALL.keys())).split(","))
		"loadviews": await _views(args.get("what", "pontoon,tin,lake,top").split(","))
		_: await _home()


func _steps(n: int) -> void:
	for _k in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _piece(of: Dictionary) -> Dictionary:
	var d := FurnitureCatalog.design(of.d)
	return {"id": of.d, "f": stash._name(), "inside": 0.0, "made": {"d": of.d, "s": of.s, "l": FurnitureTest._look(RandomNumberGenerator.new(), d, "farmhouse"), "r": 3}}


func _look(at: Vector3) -> void:
	var d := at - player.eyes()
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _steps(4)


func _stand(at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = at
	player.velocity = Vector3.ZERO
	await _steps(12)


## Water shallow enough to stand in beside a boat, as deep all along it: [world place, yaw].
func _shallow(long: float) -> Array:
	var here := streamer.to_world(player.global_position)
	for r in range(5, 900, 3):
		for a in 32:
			var at := here + Vector2.from_angle(a * TAU / 32.0) * r
			for q in 6:
				var f := Vector2.from_angle(q * PI / 6.0)
				var good := true
				for along: float in [-0.5, 0.0, 0.5]:
					for side: float in [-1.2, 0.0, 1.2]:
						var p := at + f * along * long + f.orthogonal() * side
						var w := streamer.water_at(p)
						if w.is_empty() or w[0] - streamer.height_at(p) < 0.42 or w[0] - streamer.height_at(p) > 0.85:
							good = false
							break
					if not good:
						break
				if good:
					return [at, atan2(-f.x, f.y)]
	return []


## Where somebody stands to load it, in its space.
func _feet(b: Boat) -> Array:
	if not BoatCatalog.has_motor(b.id):
		var out := []
		for room: AABB in BoatLoad.rooms(b.id):
			for side: float in [-1.0, 1.0]:
				out.append(Vector3(side * (float(b.s.wide) * 0.5 + 0.55), -0.3, room.get_center().z))
		return out
	var first := b.to_local(b.standing(player))
	var out := [first]
	for z: float in [0.6, -0.6, 1.2, -1.2, -1.8]:
		if absf(first.z + z) < b.half - 0.5 and BoatLoad.top_over(b, first.x, first.z + z) == 0.0:
			out.append(Vector3(first.x, first.y, first.z + z))
	return out


## Goes about until what is in the hands fits somewhere, and puts it there with the button.
func _put(b: Boat) -> bool:
	var id := BoatLoad.sign_of(b)
	var whys := {}
	for feet: Vector3 in _feet(b):
		await _stand(b.to_global(feet))
		for room: AABB in BoatLoad.rooms(b.id):
			for q: Vector2 in [Vector2(0.5, 0.5), Vector2(0.15, 0.3), Vector2(0.85, 0.3), Vector2(0.15, 0.6), Vector2(0.85, 0.6), Vector2(0.3, 0.8), Vector2(0.7, 0.8), Vector2(0.5, 0.2), Vector2(0.3, 0.45), Vector2(0.7, 0.45)]:
				var at := Vector3(lerpf(room.position.x, room.end.x, q.x), room.position.y + 0.05, lerpf(room.position.z, room.end.z, q.y))
				if absf(at.z - feet.z) > 2.0:
					continue
				await _look(b.to_global(at))
				if placer.where.get("car", "") == id:
					var many := b.cargo().size()
					await t._press(JOY_BUTTON_A)
					await _steps(3)
					return b.cargo().size() == many + 1
				var why := placer.why if placer.why != "" else "elsewhere"
				whys[why] = whys.get(why, 0) + 1
	print("  no place: ", whys, " eyes ", b.to_local(player.eyes()), " rooms ", BoatLoad.rooms(b.id), " looks at ", b.to_local(placer.where.at.origin) if not placer.where.is_empty() else null, " ", placer.where)
	return false


func _put_piece(b: Boat, of: Dictionary) -> bool:
	placer._hold_up(_piece(of))
	await _steps(18)
	var ok := await _put(b)
	if not ok:
		placer._empty_arms()
	return ok


func _put_thing(b: Boat, it: Dictionary) -> bool:
	player.set_flying(false)
	stash.carry.list.append(it)
	placer.begin(it)
	await _steps(18)
	var ok := await _put(b)
	placer.stop()
	if not ok:
		stash.carry.list.erase(it)
	return ok


## A camp stove with two pots and a big tank stands in this car or on this boat (r). It is folded: what stood on it stays there.
## Returns what went wrong, or "".
static func fold(stash: Stash, r: Dictionary, load: Array, rooms: Array) -> String:
	var s: Dictionary = r.it.heat
	var pots := [Items.make("camp_pot"), Items.make("cast_skillet")]
	for q in 2:
		pots[q]["heats"] = true
		s.pots[q] = pots[q]
	var tank := Items.make("propane_tank")
	s.tank = tank
	var many := load.size()
	var elsewhere := stash.laid.count()
	if not is_same(stash.laid.take(r), r.it):
		return "not taken"
	if load.size() != many + 2 or stash.laid.count() != elsewhere:
		return "%d of 3 stayed, %d elsewhere" % [load.size() - many + 1, stash.laid.count() - elsewhere]
	for it: Dictionary in pots + [tank]:
		var there := load.filter(func(o): return is_same(o.it, it))
		if there.size() != 1 or not there[0].has("node"):
			return "%s is not there" % it.id
		var p: Vector3 = (there[0].at as Transform3D).origin
		if it.has("heats") or not rooms.any(func(b): return (b as AABB).grow(0.06).has_point(p)):
			return "%s is at %s" % [it.id, p]
	if not s.pots.all(func(o): return o.is_empty()) or not s.tank.is_empty():
		return "still on the stove"
	for it: Dictionary in pots + [tank]:
		stash.laid.take(load.filter(func(o): return is_same(o.it, it))[0])
	return ""


func _gone(b: Boat) -> void:
	if player.vehicle != null:
		player.get_off()
	boats.live.erase(b.name_id)
	boats._called.clear()
	b.queue_free()
	await _steps(30)


## Nothing on it sticks out over its sides or in the water, and it is all to be seen where it should be.
func _sits(b: Boat) -> String:
	for r: Dictionary in b.cargo():
		if not r.has("node") or not is_instance_valid(r.node):
			return "%s is not to be seen" % r.it.id
		var box: AABB = (r.at as Transform3D) * (ItemLooks.of(r.it).box as AABB)
		if absf(box.get_center().x) + box.size.x * 0.5 > float(b.s.wide) * 0.5 + 0.06 or absf(box.get_center().z) > b.half:
			return "%s hangs over the side: %s" % [r.it.id, box]
		var foot := ItemLooks.foot_of(r.it.made) if r.it.has("made") else ItemLooks.of(r.it).turn as Transform3D
		var there: Transform3D = b.global_transform * (r.at as Transform3D) * foot
		if (r.node as Node3D).global_position.distance_to(there.origin) > 0.35:
			return "%s is %.2f m away from its place" % [r.it.id, (r.node as Node3D).global_position.distance_to(there.origin)]
	return ""


# ------------------------------------------------------------------ every kind

## The way with the most deep water ahead.
func _way_out(from: Vector2) -> float:
	var best := 0.0
	var most := 0.0
	for a in 16:
		var f := Vector2(-sin(a * TAU / 16.0), cos(a * TAU / 16.0))
		var far := 0.0
		while far < 400.0:
			var w := streamer.water_at(from + f * far)
			if w.is_empty() or w[0] - streamer.height_at(from + f * far) < 1.0:
				break
			far += 10.0
		if far > most:
			most = far
			best = a * TAU / 16.0
	return best


func _kinds(kinds: PackedStringArray) -> void:
	var shore := _shallow(5.4)
	t._check("shallow water", not shore.is_empty())
	var open := t._open_water(25.0)
	if shore.is_empty() or open == Vector2.INF:
		return
	for kind in kinds:
		var motor := BoatCatalog.has_motor(kind)
		var spot: Vector2 = open if motor else shore[0]
		player.global_position = streamer.to_scene(spot, streamer.water_at(spot)[0] + 2.0) + Vector3(2, 0, 0)
		player.velocity = Vector3.ZERO
		var b := boats.bring(kind, 0, spot, shore[1])
		await t._wait(1.5)
		var rooms := BoatLoad.rooms(kind)
		var sizes := rooms.map(func(r): return "%.2f x %.2f" % [r.size.x, r.size.z])
		if kind == "kid":
			t._check("nothing on a kid's kayak", BoatLoad.why_not(b) != "", BoatLoad.why_not(b))
			await _gone(b)
			continue
		var bag := await _put_thing(b, Items.make("backpack"))
		var stand := await _put_piece(b, NIGHTSTAND) if motor or b.s.type == BoatCatalog.CANOE else false
		var big := await _put_piece(b, DRESSER) if motor else false
		var sits := _sits(b)
		var names := b.cargo().map(func(r): return r.it.id)
		# And then as much as it bears.
		for r: Dictionary in b.cargo():
			if r.it.id == "backpack":
				r.it["holds"] = []
				while BoatLoad.room_in(b)[0] < BoatLoad.room_in(b)[1] - 3.0:
					r.it.holds.append(Items.make("wrench"))
		b.reload()
		b.place(open, _way_out(open))
		if not motor:
			player.global_position = b.to_global(Vector3(1.2, 0.3, 0))
		player.get_on(b)
		if motor:
			(b as MotorBoat).state.key_in = true
			Cars.make_good((b as MotorBoat).state)
			(b as MotorBoat)._run(true)
		await t._wait(1.5)
		var level := streamer.to_scene(open, streamer.water_at(open)[0]).y
		var deep := level - b.global_position.y
		var top := 0.0
		var worst := 0.0
		player.auto_move = Vector2(0, -1)
		for i in 420:
			await get_tree().physics_frame
			top = maxf(top, b.speed)
			worst = maxf(worst, t._tilt(b))
		player.auto_move = Vector2.ZERO
		var rides := _sits(b)
		var free: float = float(b.s.deep) - deep
		t._check(kind, bag and (not motor or stand) and sits == "" and rides == "" and free > 0.05 and top > float(b.s.speed) * 0.45 and worst < 16.0 and b.can_board(),
			"%s | bag %s, nightstand %s, dresser %s: %s%s%s | %d of %d lb, %.2f deep (%.2f), %.2f left over the water, %.1f m/s (%.1f), tilt %.0f" % [", ".join(sizes), bag, stand, big, names, sits, rides,
			roundi(BoatLoad.room_in(b)[0]), int(BoatLoad.BEARS[kind]), deep, b.s.draft, free, top, b.s.speed, worst])
		b.linear_velocity = Vector3.ZERO
		await _gone(b)


# ------------------------------------------------------------------ a home on the water

func _home() -> void:
	var spot := t._open_water(40.0)
	if spot == Vector2.INF:
		t._check("open water", false)
		return
	player.global_position = streamer.to_scene(spot, streamer.water_at(spot)[0] + 2.0)
	var b := boats.bring("party", 0, spot, 0.4) as MotorBoat
	b.number = 96                                            # (no roof)
	var id := BoatLoad.sign_of(b)
	b.state.trunk = []
	Cars.make_good(b.state)
	b.state.trunk = []
	b.reload()
	await t._wait(1.5)
	var light := b.mass
	# --- furniture and a bag, with the buttons
	t._check("a mattress on the deck", await _put_piece(b, MATTRESS), placer.why)
	t._check("a chest of drawers", await _put_piece(b, DRESSER), placer.why)
	var pack := Items.make("backpack")
	pack["holds"] = [Items.make("rope"), Items.make("wrench")]
	t._check("a bag", await _put_thing(b, pack), placer.why)
	t._check("not in the hands any more", not stash.carry.list.any(func(o): return is_same(o, pack)))
	await _steps(30)
	var load := b.cargo()
	t._check("all of it is there", load.size() == 3 and _sits(b) == "", _sits(b))
	t._check("the boat feels it", b.mass > light + 20.0, "%.0f kg more" % (b.mass - light))
	if load.size() < 3:
		return
	var bed: Dictionary = load.filter(func(r): return r.it.id == "mattress")[0]
	var chest: Dictionary = load.filter(func(r): return r.it.id == DRESSER.d)[0]
	var bag: Dictionary = load.filter(func(r): return is_same(r.it, pack))[0]
	# --- too much
	var heavy := _piece(NIGHTSTAND)
	heavy["inside"] = 2200.0
	placer._hold_up(heavy)
	await _stand(b.standing(player))
	await _look(b.to_global(Vector3(0, float(b.s.floor), 0.5 - 1.0)))
	t._check("not more than it bears", placer.where.is_empty() and placer.why.contains("weight"), placer.why)
	placer._empty_arms()
	# --- the bag can be looked into, the chest searched
	t._check("the bag is in reach", await _see(b, bag, "Look inside"), main.prompt.text)
	t._check("the drawers can be searched", await _see(b, chest, "Search"), main.prompt.text)
	# --- driving
	var places := load.map(func(r): return r.at)
	player.get_on(b)
	b._run(true)
	player.auto_move = Vector2(0, -1)
	var far := streamer.to_world(b.global_position)
	var off := ""
	for _k in 8:
		await t._wait(1.0)
		off = _sits(b) if off == "" else off
	player.auto_move = Vector2(1, -1)
	await t._wait(2.0)
	off = _sits(b) if off == "" else off
	t._check("it drives with the load", streamer.to_world(b.global_position).distance_to(far) > 30.0 and off == "", "%.0f m, %.1f m/s, tilt %.0f %s" % [streamer.to_world(b.global_position).distance_to(far), b.speed, t._tilt(b), off])
	t._check("nothing moved on it", range(3).all(func(k): return (load[k].at as Transform3D).is_equal_approx(places[k])))
	player.auto_move = Vector2.ZERO
	b.stop_engine()
	b.linear_velocity = Vector3.ZERO
	await t._wait(1.0)
	# --- getting up: not into the furniture, wherever it stands
	var was: Transform3D = chest.at
	chest.at = Transform3D(Basis.IDENTITY, Vector3(b.s.stand[0], b.s.floor, b.s.stand[1]))
	player.get_off()
	var feet := b.to_local(player.global_position)
	t._check("gets up beside the furniture", b.aboard(player.global_position) and BoatLoad.top_over(b, feet.x, feet.z, 0.2) == 0.0, str(feet))
	chest.at = was
	await t._wait(1.0)
	t._check("and stands there", b.aboard(player.global_position) and player.is_on_floor(), str(b.to_local(player.global_position)))
	# --- it is something to bump into while the boat lies still
	t._check("solid", stash.laid._all().filter(func(r): return is_same(r, chest))[0].node.find_children("*", "StaticBody3D", false, false).all(func(o): return o.collision_layer == 1))
	# --- sleeping
	t._check("sleep is offered", await _see(b, bed, "Sleep"), main.prompt.text)
	var sleeper: Sleeper = main.survivor.sleeper
	player.stamina.left = 20.0
	await t._press(JOY_BUTTON_B)
	t._check("asleep", sleeper.on, main.shot_note.text)
	for _k in 900:
		await get_tree().process_frame
		if not sleeper.on:
			break
	t._check("hours go by", sleeper.slept > 3600.0, Survivor.say_time(sleeper.slept))
	sleeper.wake()
	# --- what is dropped stays on board
	await _stand(b.standing(player))
	var many := b.cargo().size()
	stash.put_down(Items.make("wrench"), player.global_position)
	t._check("dropped on the deck, not in the lake", b.cargo().size() == many + 1 and _on_it(b.cargo()[-1], b), "" if b.cargo().size() == many else str((b.cargo()[-1].at as Transform3D).origin))
	# --- taken up again
	t._check("the chest again", await _see(b, chest, "Search"))
	if main.prompt.text.contains("Search"):
		await _hold_x()
		t._check("in the arms", placer.held().get("id", "") == DRESSER.d and not b.cargo().has(chest), main.shot_note.text)
		t._check("put back with B", await _back(b), placer.why)
	# --- a camp stove is folded: its pots and its tank stay on board
	var stove := Items.make("coalman_stove")
	t._check("a camp stove on the deck", await _put_thing(b, stove), placer.why)
	if is_same(b.cargo()[-1].it, stove):
		var no := fold(stash, b.cargo()[-1], b.cargo(), BoatLoad.rooms(b.id))
		t._check("its pots and tank stay on board", no == "", no)
	# --- far away and back
	many = b.cargo().size()
	var w := streamer.to_world(b.global_position)
	var name_ := b.name_id
	player.set_flying(true)
	player.global_position += Vector3(420.0 if streamer.has_surface(w + Vector2(420, 0)) else -420.0, 40, 0)
	await t._wait(3.0)
	t._check("put away from afar", not boats.live.has(name_) and boats.used.has(name_) and not stash.laid.riding.has(id))
	player.global_position = streamer.to_scene(w, streamer.water_at(w)[0] + 4.0)
	await t._wait(4.0)
	b = boats.live.get(name_)
	t._check("back with all of it", b != null and b.cargo().size() == many and _sits(b) == "", "" if b == null else _sits(b))
	if b == null:
		return
	# --- the disk, with a canoe beside it that has a bag in it, too
	var shore := _shallow(5.2)
	var canoe := boats.bring("lake", 0, shore[0], shore[1])
	player.global_position = canoe.to_global(Vector3(1.4, 1.0, 0))
	await t._wait(1.0)
	t._check("a bag in the canoe", await _put_thing(canoe, Items.make("dry_bag")), placer.why)
	t._check("a camp stove in the canoe", await _put_thing(canoe, Items.make("coalman_stove")), placer.why)
	if canoe.cargo()[-1].it.has("heat"):
		var no := fold(stash, canoe.cargo()[-1], canoe.cargo(), BoatLoad.rooms(canoe.id))
		t._check("its pots and tank stay in the canoe", no == "", no)
	var other := canoe.name_id
	canoe = null
	b = null
	await _keep(name_, w, many, other, shore[0])


## On the disk and back, as if the game had been closed.
func _keep(name_: String, w: Vector2, many: int, other: String, at: Vector2) -> void:
	var kept: ThingsKept = main.kept
	kept.file = "user://boat_load_test.dat"
	kept.save()
	for id: String in [name_, other]:
		if boats.live.has(id):
			boats.live[id].queue_free()
			boats.live.erase(id)
	boats.used.clear()
	boats._called.clear()
	stash.contents.clear()
	stash.touched.clear()
	await _steps(30)
	t._check("nothing is left", stash.laid.riding.is_empty())
	kept.restore()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept.file))
	player.global_position = streamer.to_scene(at, streamer.water_at(at)[0] + 4.0)
	await t._wait(4.0)
	var canoe: Boat = boats.live.get(other)
	t._check("the canoe still has its bag", canoe != null and canoe.cargo().size() == 1 and canoe.cargo()[0].it.id == "dry_bag" and _sits(canoe) == "", "" if canoe == null else _sits(canoe))
	player.global_position = streamer.to_scene(w, streamer.water_at(w)[0] + 4.0)
	await t._wait(4.0)
	var b: MotorBoat = boats.live.get(name_)
	t._check("the pontoon has all of it", b != null and b.cargo().size() == many and _sits(b) == "", "" if b == null else "%d things %s" % [b.cargo().size(), _sits(b)])
	if b == null:
		return
	var packs := b.cargo().filter(func(r): return r.it.id == "backpack")
	t._check("and the bag what was in it", packs.size() == 1 and packs[0].it.holds.size() == 2)
	await _trailer(b)


## On a trailer it comes along on the road.
func _trailer(b: MotorBoat) -> void:
	var trailers: Trailers = main.trailers
	var here := streamer.to_world(b.global_position)
	var tr := trailers.put("pontoon", here + Vector2(6, 0), 0.0)
	await _steps(4)
	var many := b.cargo().size()
	tr.stand(here + Vector2(6, 0), 0.0)
	var empty := tr.mass
	boats.give(b)
	tr.carry(b)
	await _steps(30)
	t._check("the load is on the trailer, too", tr.boat == b and b.cargo().size() == many and _sits(b) == "" and tr.mass > empty + float(b.s.mass) + 20.0, "%.0f kg %s" % [tr.mass, _sits(b)])
	tr.global_transform = tr.global_transform.translated(Vector3(0, 6, 9)).rotated_local(Vector3.UP, 0.7)
	await _steps(4)
	t._check("and goes where it goes", _sits(b) == "", _sits(b))
	var kept := trailers.kept().filter(func(r): return r.id == tr.id)
	t._check("it is written down there", kept.size() == 1 and kept[0].boat.state.load.size() == many and not kept[0].boat.state.load[0].has("node"))


func _on_it(r: Dictionary, b: Boat) -> bool:
	var p := (r.at as Transform3D).origin
	return absf(p.x) < float(b.s.wide) * 0.5 and absf(p.z) < b.half and p.y > float(b.s.floor) - 0.05 and p.y < float(b.s.floor) + 1.0


func _hold_x() -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_X
		e.pressed = down
		Input.parse_input_event(e)
		await _steps(45 if down else 10)


func _back(b: Boat) -> bool:
	var many := b.cargo().size()
	await _steps(20)
	await t._press(JOY_BUTTON_B)
	await _steps(5)
	return placer.held().is_empty() and b.cargo().size() == many + 1


## Goes about on the boat until the prompt says this about something on it.
func _see(b: Boat, r: Dictionary, word: String) -> bool:
	for feet: Vector3 in _feet(b):
		var there := stash.laid.place_of(r)
		if there.origin.distance_to(b.to_global(feet)) > 2.4:
			continue
		await _stand(b.to_global(feet))
		for q: Vector3 in [Vector3(0, 0.5, 0), Vector3(0, 0.9, 0.0), Vector3(0, 0.8, 0.4), Vector3(0.3, 0.9, 0.2), Vector3(-0.3, 0.9, -0.2)]:
			var box: AABB = ItemLooks.of(r.it).box
			await _look(there * (box.get_center() + (q - Vector3(0, 0.5, 0)) * box.size))
			await _steps(6)
			if main.prompt.text.contains(word):
				return true
	return false


# ------------------------------------------------------------------ pictures

func _snap(b: Boat, name_: String, from: Vector3, to: Vector3) -> void:
	_cam.look_at_from_position(b.to_global(from), b.to_global(to))
	_cam.make_current()
	await _steps(4)
	RenderingServer.render_loop_enabled = true
	for _k in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(t._shot.replace(".jpg", "_%s.jpg" % name_), 0.92)
	RenderingServer.render_loop_enabled = false
	print("Saved ", name_)


func _views(what: PackedStringArray) -> void:
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.far = 3000.0
	main.add_child(_cam)
	main.hud.visible = false
	var shore := _shallow(5.4)
	var open := t._open_water(15.0)
	for kind in what:
		var motor := BoatCatalog.has_motor(kind)
		var spot: Vector2 = open if motor else shore[0]
		player.global_position = streamer.to_scene(spot, streamer.water_at(spot)[0] + 2.0) + Vector3(2, 0, 0)
		var b := boats.bring(kind, 0, spot, shore[1])
		b.number = 96
		await t._wait(1.5)
		for of: Dictionary in ([MATTRESS, DRESSER, NIGHTSTAND] if kind in ["pontoon", "party"] else [DRESSER, NIGHTSTAND] if motor else [NIGHTSTAND] if b.s.type == BoatCatalog.CANOE else []):
			print("  %s %s: %s" % [kind, of.d, await _put_piece(b, of)])
		for it: String in ["frame_pack", "army_duffel", "dry_bag"] if b.s.type != BoatCatalog.KAYAK else ["dry_bag"]:
			print("  %s %s: %s" % [kind, it, await _put_thing(b, Items.make(it))])
		await _steps(20)
		var back := b.half + 1.6
		player.global_position = b.to_global(Vector3(0, 0, 14))
		await _snap(b, kind, Vector3(2.6 + b.half * 0.3, 2.6, back), Vector3(0, float(b.s.deep) * 0.6, 0))
		await _snap(b, kind + "_2", Vector3(-1.6 - b.half * 0.3, 2.3, -back), Vector3(0, float(b.s.deep) * 0.6, 0.2))
		await _gone(b)
