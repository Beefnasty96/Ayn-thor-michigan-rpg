class_name MotorTest
extends Node
## Automated check of boats with a motor and of trailers, started by BoatTest.
##   godot --headless --fixed-fps 60 -- --radius=1 --far=0 --boats=motor [--kinds=jon,bass]     drives every kind: speed, turns, how it lies
##   ... --boats=motorcare       starting, gas, wear, heat, leaks, the bottom, and the mechanics window
##   ... --boats=motortow        trailers: hitching, towing, backing up, launching, winching on
##   ... --boats=motorkept       written down and read again
##   ... --boats=motordock --at=-83.4886,42.5284    from a dock of the map into the boat, out and back
##   ... --boats=motorscan [--around=1]     docks and trailers of the map
##   godot -- --boats=motorviews --shot=out.jpg [--what=ride,tow,dock,window]      pictures

var t: BoatTest
var main: Node3D
var player: Player
var streamer: WorldStreamer
var boats: Boats
var menu: CarMenu


func run(test: BoatTest, args: Dictionary) -> void:
	t = test
	main = t.main
	player = t.player
	streamer = t.streamer
	boats = t.boats
	menu = main.car_menu
	match String(args.boats):
		"motorcare": await _care()
		"motortow": await _tow(args.get("which", ""))
		"motordock": await _from_dock()
		"motorkept": await _kept()
		"motorviews": await _views(args.get("what", "pontoon,runabout").split(","))
		"motorscan": await _scan(int(args.get("around", "1")))
		_: await _drive(args.get("kinds", ",".join(BoatCatalog.motors())).split(","))


func _step(n := 1) -> void:
	for _i in n:
		await get_tree().physics_frame


func _bring(kind: String, spot: Vector2, yaw: float) -> MotorBoat:
	var b := boats.bring(kind, 0, spot, yaw) as MotorBoat
	b.state.key_in = true
	return b


func _start(b: MotorBoat) -> bool:
	for _k in 12:
		if b.running:
			return true
		b.start()
		await t._wait(1.1)
	return b.running


func _gone(b: MotorBoat) -> void:
	if player.vehicle != null:
		player.get_off()
	boats.live.erase(b.name_id)
	boats._called.clear()
	b.queue_free()
	await _step(4)


# ------------------------------------------------------------------ driving

func _drive(kinds: PackedStringArray) -> void:
	await t._wait(0.5)
	var spot := t._open_water(45.0)
	if spot == Vector2.INF:
		t._check("open water", false)
		return
	# Away from the nearest shore: there is the most room.
	var yaw := 0.0
	var most := 0.0
	for a in 16:
		var f := Vector2(-sin(a * TAU / 16.0), cos(a * TAU / 16.0))
		var far := 0.0
		while far < 900.0:
			var w := streamer.water_at(spot + f * far)
			if w.is_empty() or w[0] - streamer.height_at(spot + f * far) < 1.0:
				break
			far += 15.0
		if far > most:
			most = far
			yaw = a * TAU / 16.0
	print("  %.0f m of open water" % most)
	for kind in kinds:
		player.velocity = Vector3.ZERO
		player.global_position = streamer.to_scene(spot, streamer.water_at(spot)[0] + 3.0)
		await _step(3)
		var b := _bring(kind, spot, yaw)
		await t._wait(1.5)
		var level := streamer.to_scene(spot, streamer.water_at(spot)[0]).y
		var empty := level - b.global_position.y
		var lies := t._tilt(b)
		player.get_on(b)
		await t._wait(1.5)
		var on := await _start(b)
		var deep := level - b.global_position.y
		var gas: float = b.state.fuel
		var worst := 0.0
		var bow := 0.0
		var top := 0.0
		var quick := 0.0
		player.auto_move = Vector2(0, -1)
		var frames := int(minf(18.0, (most - 60.0) / float(b.s.speed) + 3.0) * 60.0)
		for i in frames:
			await get_tree().physics_frame
			worst = maxf(worst, t._tilt(b))
			bow = maxf(bow, rad_to_deg(asin(clampf(-b.global_basis.z.y, -1.0, 1.0))))
			top = maxf(top, b.speed)
			if quick == 0.0 and b.speed > float(b.s.speed) * 0.8:
				quick = i / 60.0
		var up := level - b.global_position.y
		var burned: float = gas - float(b.state.fuel)
		player.auto_move = Vector2(1, -1)
		var turned := 0.0
		var h := b.heading()
		var roll := 0.0
		for i in 180:
			await get_tree().physics_frame
			turned += rad_to_deg(angle_difference(b.heading(), h))
			h = b.heading()
			roll = maxf(roll, rad_to_deg(asin(clampf(-b.global_basis.x.y, -1.0, 1.0))))
			worst = maxf(worst, t._tilt(b))
		player.auto_move = Vector2(0, 0.01)
		player.hands_off = true
		var stop := 0.0
		while absf(b.speed) > 1.0 and stop < 20.0:
			await get_tree().physics_frame
			stop += 1.0 / 60.0
		player.hands_off = false
		player.auto_move = Vector2(0, 1)
		await t._wait(3.0)
		var back := b.speed
		player.auto_move = Vector2.ZERO
		await t._wait(2.0)
		player.get_off()
		await t._wait(0.5)
		var inside := b.aboard(player.global_position)
		await t._wait(1.0)
		inside = inside and b.aboard(player.global_position) and player.is_on_floor()
		var want: float = b.s.speed
		var good := on and top > want * 0.88 and top < want * 1.10 and worst < 22.0 and turned > 35.0 and back < -0.5 and back > -4.5 and absf(deep - float(b.s.draft)) < 0.07 and up < deep and inside and lies < 4.0
		t._check(kind, good, "%.0f mph (%.0f), 80%% in %.1f s, turns %.0f deg in 3 s, leans %.0f, bow up %.0f, worst tilt %.0f, stops in %.1f s, back %.1f m/s, sits %.2f deep (%.2f), empty %.2f, fast %.2f, %.2f gal, stands in it %s" % [
			top * 2.23694, b.s.mph, quick, turned, roll, bow, worst, stop, back, deep, b.s.draft, empty, up, burned, inside])
		await _gone(b)


# ------------------------------------------------------------------ looking after it

func _care() -> void:
	await t._wait(0.5)
	var carry: Carry = main.carry
	var spot := t._open_water(70.0)
	player.global_position = streamer.to_scene(spot, streamer.water_at(spot)[0] + 2.0)
	var b := _bring("runabout", spot, 0.0)
	var s := b.state
	await t._wait(1.0)
	player.get_on(b)
	# Key, battery, gas, plugs.
	s.key_in = false
	b.start()
	await t._wait(1.2)
	t._check("no key, no start", not b.running)
	s.key_in = true
	s.charge = 0.0
	b.start()
	await t._wait(1.2)
	t._check("dead battery, no start", not b.running)
	s.charge = 1.0
	s.fuel = 0.0
	b.start()
	await t._wait(1.2)
	t._check("no gas, no start", not b.running)
	s.fuel = 10.0
	s.parts.plugs = 0.0
	b.start()
	await t._wait(1.2)
	t._check("dead plugs, no start", not b.running, menu._message.text)
	s.parts.plugs = 100.0
	t._check("starts", await _start(b))
	# An hour of full throttle, in one go.
	var was := s.parts.duplicate()
	var fuel := s.fuel
	player.auto_move = Vector2(1, -1)
	await t._wait(20.0)
	var hour := []
	for p: String in s.parts:
		hour.append("%s %.0f" % [p, (float(was[p]) - float(s.parts[p])) * 180.0])
	t._check("wears", float(was.oil) - float(s.parts.oil) > 0.2 and s.parts.engine > 50.0, "in an hour: %s; %.1f gallons" % [", ".join(hour), (fuel - s.fuel) * 180.0])
	t._check("cool with a good pump", s.heat < 0.75, "%.2f" % s.heat)
	s.parts.impeller = 0.0
	var e: float = s.parts.engine
	var secs := 0.0
	while b.running and secs < 120.0:
		await get_tree().physics_frame
		secs += 1.0 / 60.0
	t._check("overheats with a dead one", not b.running and secs < 110.0, "after %.0f s, engine %.0f to %.0f: %s" % [secs, e, s.parts.engine, menu._message.text])
	player.auto_move = Vector2.ZERO
	b.start()
	await t._wait(1.2)
	t._check("won't start hot", not b.running)
	s.heat = 0.0
	s.parts.impeller = 100.0
	s.parts.oil = 5.0
	e = s.parts.engine
	await _start(b)
	player.auto_move = Vector2(1, -1)
	await t._wait(20.0)
	t._check("old oil eats the engine", (e - s.parts.engine) * 180.0 > 25.0, "%.0f%% an hour" % ((e - s.parts.engine) * 180.0))
	# Without a propeller nothing pushes.
	s.parts.prop = -1.0
	await t._wait(12.0)
	t._check("no propeller, no way", absf(b.speed) < 2.0, "%.1f m/s" % b.speed)
	s.parts.prop = 90.0
	player.auto_move = Vector2.ZERO
	b.stop_engine()
	await t._wait(3.0)
	# A leak: water comes in, the pump holds against a small one, somebody bails.
	s.parts.hull = 5.0
	s.parts.bilge_pump = -1.0
	await t._wait(60.0)
	var water := s.bilge
	var low := b.global_position.y
	t._check("a bad hull leaks", water > 0.2, "%.0f%% in a minute" % (water * 100.0))
	s.parts.bilge_pump = 100.0
	s.parts.hull = 35.0
	await t._wait(20.0)
	t._check("the pump pumps", s.bilge < water, "%.0f%%" % (s.bilge * 100.0))
	s.bilge = 1.0
	b._weigh()
	await t._wait(4.0)
	t._check("full of water it still floats, low", b.afloat > 0.5 and b.global_position.y < low + 0.1, "%.2f lower" % (low - b.global_position.y))
	menu.open(b)
	t._check("menu says so", menu.choices.any(func(c): return c[0] == "bail"), str(menu.choices.map(func(c): return c[1])))
	menu.pick("bail")
	await t._wait(20.0)
	t._check("bailed", s.bilge < 0.05)
	# Hand paddling.
	s.fuel = 0.0
	player.auto_move = Vector2(0, -1)
	await t._wait(10.0)
	t._check("paddled by hand", b.speed > 0.3 and b.speed < 1.5, "%.1f m/s" % b.speed)
	player.auto_move = Vector2.ZERO
	# The mechanics: oil, plugs, the pump under the lower unit, the hull.
	player.skills.points["mechanics"] = 1500.0
	player.skills.still = false
	for it: String in ["wrench", "screwdriver", "motor_oil", "duct_tape", "hull_patch"]:
		carry.list.append(Items.make(it))
	carry.list.append(Items.make("spark_plugs", {"cond": 97, "q": 2}))
	carry.list.append(Items.make("impeller", {"class": 1, "cond": 95, "q": 1}))
	carry.list.append(Items.make("impeller", {"class": 0, "cond": 99, "q": 2}))
	s.parts.merge({"oil": 4.0, "plugs": 8.0, "impeller": 6.0, "hull": 30.0}, true)
	menu.open(b)
	menu.pick("work")
	var w: CarWindow = menu.window
	t._check("window opens", w.visible and w.order.size() == s.parts.size(), "%s | %s" % [w._title.text, w._sub.text])
	await _fix("oil", 0)
	t._check("oil changed", s.parts.oil == 100.0 and w._oil().is_empty())
	await _fix("plugs", 1)
	t._check("plugs swapped", s.good("plugs") > 90.0 and s.made("plugs") == 2, "%.0f" % s.good("plugs"))
	w.picked = w.order.find("impeller")
	t._check("pump is under the lower unit", String(w.acts()[0].why) != "", w.acts()[0].why)
	for step: Array in [["prop", 0], ["lower", 0], ["impeller", 1], ["lower", 0], ["prop", 0]]:
		await _fix(step[0], step[1])
	t._check("pump swapped, all back on", s.good("impeller") > 80.0 and s.has("lower") and s.has("prop"), "pump %.0f, lower %.0f, prop %.0f" % [s.good("impeller"), s.good("lower"), s.good("prop")])
	w.picked = w.order.find("hull")
	t._check("no patching in the water", String(w.acts()[0].why).contains("water"), w.acts()[0].why)
	await _fix("hull", 1)
	t._check("taped", s.good("hull") > 38.0, "%.0f" % s.good("hull"))
	var skill: float = player.skills.level("mechanics")
	t._check("mechanics counts", skill >= 4 and player.skills.points.mechanics > 1500.0, "level %d" % skill)
	menu.close()
	await _step(6)
	# Onto the beach at speed: the propeller pays for it.
	s.fuel = 10.0
	await _start(b)
	var best := Vector2.INF
	var here := streamer.to_world(b.global_position)
	for a in 48:
		for r in range(20, 500, 10):
			var p := here + Vector2.from_angle(a * TAU / 48.0) * r
			if streamer.water_at(p).is_empty():
				if best == Vector2.INF or p.distance_to(here) < best.distance_to(here):
					best = p
				break
	var to := best - here
	b.place(here, atan2(-to.x, to.y))
	b.state.parts.prop = 90.0
	var health: float = player.health.total() if player.health.has_method("total") else 0.0
	player.auto_move = Vector2(0, -1)
	var fast := 0.0
	for _i in 60 * 40:
		await get_tree().physics_frame
		fast = maxf(fast, b.speed)
		if s.good("prop") < 60.0 and absf(b.speed) < 0.5:
			break
	t._check("ran aground", s.good("prop") < 85.0, "at up to %.1f m/s, propeller %.0f, hull %.0f, tilt %.0f, afloat %.2f, health %s" % [fast, s.good("prop"), s.good("hull"), t._tilt(b), b.afloat, health])
	player.auto_move = Vector2(0, 1)
	await t._wait(8.0)
	print("  backing off: %.1f m/s, afloat %.2f" % [b.speed, b.afloat])
	player.auto_move = Vector2.ZERO
	# Half as far up, it can be pushed off again.
	var edge := here
	while streamer.water_at(edge).size() > 0 and streamer.water_at(edge)[0] - streamer.height_at(edge) > 0.1:
		edge += to.normalized() * 0.25
	edge -= to.normalized() * (b.half - 1.2)
	for _k in 12:
		b.place(edge, atan2(-to.x, to.y))
		await t._wait(0.6)
		if not b.can_board():
			break
		edge += to.normalized() * 0.4
	menu.open(b)
	t._check("pushed off", BoatChores._off(b) != Vector2.INF and menu.choices.any(func(x): return x[0] == "shove"), "off %s, may board %s, afloat %.2f, %s" % [BoatChores._off(b), b.can_board(), b.afloat, menu.choices.map(func(x): return x[1])])
	menu.close()
	await _step(10)
	menu.open(b)
	print("  %s %s" % [b.can_board(), menu.choices.map(func(x): return x[1])])
	menu.pick("shove")
	await t._wait(12.0)
	t._check("floats again", b.can_board() and b.afloat > 0.8, "%.2f, %s" % [b.afloat, menu._message.text])


## Works on a part until it has worked out: n is the first or the second thing that can be done.
func _fix(part: String, n: int) -> void:
	var w: CarWindow = menu.window
	var had: float = menu.car.state.parts[part]
	for _k in 12:
		w.picked = w.order.find(part)
		w.which = 0
		w.paint()
		var a: Dictionary = w.acts()[n]
		if a.why != "":
			print("  can't %s %s: %s" % [a.id, part, a.why])
			return
		w.act(n)
		await t._wait(25.0)
		var now: float = menu.car.state.parts[part]
		if (now < 0.0) != (had < 0.0) or now > had + 5.0:
			return


# ------------------------------------------------------------------ trailers

## A car on a straight road, far from others.
func _road(least: float) -> Array:
	var road := CarTest.new()
	road.main = main
	road.streamer = streamer
	road.player = player
	road.cars = main.cars
	var e: Array = road._road(least)
	if not e.is_empty():
		player.global_position = streamer.to_scene(e[0], streamer.height_at(e[0]) + 1.0)
		await t._wait(0.5)
		road._sweep(e[0], e[1], e[2])
	road.free()
	return e


func _car(kind: String, w: Vector2, d: Vector2) -> Car:
	_beside(w + Vector2(d.y, -d.x) * 2.5)      # (those farther away are only drawn)
	var c: Car = main.cars.put(kind, 0, w, atan2(-d.x, d.y))
	Cars.make_good(c.state)
	c.refresh()
	return c


func _beside(w: Vector2) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = streamer.to_scene(w, streamer.height_at(w) + 0.4)


func _scrap(id: String) -> void:
	if main.cars.live.has(id):
		main.cars.live[id].queue_free()
		main.cars.live.erase(id)
	main.cars._remove(id)


func _boat_item(kind: String) -> Dictionary:
	var item := {"kind": kind, "look": 0, "number": 77, "wear": 0.2, "from": "new"}
	while not boats.has_model(item):
		await _step()
	return item


func _tow(only: String) -> void:
	await t._wait(0.5)
	if only == "ramp":
		await _ramp()
		return
	var trailers: Trailers = main.trailers
	var e := await _road(150.0)
	if e.is_empty():
		t._check("a straight road", false)
		return
	var from: Vector2 = e[0]
	var d: Vector2 = e[1]
	print("  road of %.0f m" % e[2])
	for combo: Array in [["f_minus", "medium", "runabout"], ["f_minus", "pontoon", "party"], ["f_minus", "small", "tin"]]:
		var tr := trailers.put(combo[1], from + d * 6.0, atan2(-d.x, d.y), await _boat_item(combo[2]))
		t._check("trailer with a %s" % combo[2], tr != null and tr.boat != null and tr.freeze, "%.0f kg" % tr.mass)
		var c := _car(combo[0], from + d * (6.0 - tr.coupler().z + 0.9 + 3.0), d)
		await t._wait(1.5)
		t._check("ball near", not tr.ball_near().is_empty(), "%.1f m, pulls %.0f kg" % [c.to_global(c.ball()).distance_to(tr.to_global(tr.coupler())), Trailer.pulls(c)])
		menu.open(tr)
		print("  menu: ", menu._title.text, " | ", menu.choices.map(func(x): return x[1]))
		menu.pick("hitch")
		await t._wait(3.5)
		t._check("hitched", tr.tug == c and c.tow == tr, menu._message.text)
		player.get_on(c)
		c.state.key_in = true
		for _k in 6:
			if not c.running:
				c.start()
				await t._wait(1.3)
		var top := 0.0
		var sway := 0.0
		var lean := 0.0
		var apart := 0.0
		player.auto_move = Vector2(0, -1)
		for i in 60 * 7:
			# Keep to the road.
			var w := streamer.to_world(c.global_position)
			var off := (w - from).cross(d)
			var want := atan2(-d.x, d.y) + clampf(-off * 0.06, -0.25, 0.25)
			player.auto_move = Vector2(clampf(-angle_difference(c.heading(), want) * 2.0, -1.0, 1.0), -1 if c.speed < 15.0 else -0.02)
			await get_tree().physics_frame
			top = maxf(top, c.speed)
			if tr.tug == null:
				break
			sway = maxf(sway, absf(rad_to_deg(tr.bent())))
			lean = maxf(lean, t._tilt(tr))
			apart = maxf(apart, c.to_global(c.ball()).distance_to(tr.to_global(tr.coupler())))
		t._check("towed", tr.tug == c and top > 9.0 and sway < 14.0 and lean < 12.0 and apart < 0.2, "%.0f mph, sways %.0f deg, leans %.0f, hitch gives %.2f m" % [top * 2.237, sway, lean, apart])
		# Stop hard, then back up, tail to the left, then to the right.
		player.auto_move = Vector2(0, 1)
		var stop := 0.0
		while c.speed > 0.5 and stop < 8.0:
			await get_tree().physics_frame
			stop += 1.0 / 60.0
		var angles := []
		for side: float in [-1.0, 1.0, 0.0]:
			player.auto_move = Vector2(side, 0.6)
			await t._wait(4.0)
			angles.append(roundi(rad_to_deg(tr.bent())) if tr.tug != null else 999)
		t._check("backs up where the stick points", tr.tug == c and absf(angles[0]) > 10.0 and signf(angles[0]) != signf(angles[1]) and absf(angles[0]) < 65.0 and absf(angles[1]) < 65.0 and absf(angles[2]) < 12.0,
			"stopped in %.1f s, left %d, right %d, straight %d degrees, %.1f m/s" % [stop, angles[0], angles[1], angles[2], c.speed])
		var side_of := tr.to_global(Vector3(0, 0, tr.k.tail))
		player.auto_move = Vector2(-1, 0.6)
		await t._wait(3.0)
		t._check("left is left", c.to_local(tr.to_global(Vector3(0, 0, tr.k.tail))).x < -0.3, "%.1f m, went %.1f m" % [c.to_local(tr.to_global(Vector3(0, 0, tr.k.tail))).x, side_of.distance_to(tr.to_global(Vector3(0, 0, tr.k.tail)))])
		player.auto_move = Vector2(0, -0.01)
		player.hands_off = true
		await t._wait(3.0)
		player.hands_off = false
		player.auto_move = Vector2.ZERO
		player.get_off()
		c.stop_engine()
		await t._wait(3.0)
		t._check("rests with the car", tr.freeze == c.freeze and tr.tug == c, "frozen %s %s" % [tr.freeze, c.freeze])
		# Away and back: the car is only drawn meanwhile.
		var id := c.state.id
		var at := tr.global_position
		var w := streamer.to_world(at)
		player.global_position += Vector3(0, 0, 45)
		player.set_flying(true)
		await t._wait(2.0)
		t._check("the car sleeps, the trailer waits", not main.cars.live.has(id) and tr.freeze and tr.tug_id == id)
		player.set_flying(false)
		_beside(w)
		player.global_position = tr.to_global(tr.coupler() + Vector3(2.6, 0.3, -1.0))
		await t._wait(2.0)
		c = main.cars.live.get(id)
		t._check("hitched again", c != null and tr.tug == c, "moved %.2f" % tr.global_position.distance_to(streamer.to_scene(w, at.y)))
		menu.open(tr)
		menu.pick("unhitch")
		await t._wait(3.0)
		t._check("unhitched", tr.tug == null and tr.freeze and tr.tug_id == "" and t._tilt(tr) < 8.0)
		trailers.live.erase(tr.id)
		tr.queue_free()
		_scrap(id)
		await _step(5)
	# The ATV takes a jon boat.
	var small := trailers.put("small", from + d * 6.0, atan2(-d.x, d.y), await _boat_item("jon"))
	var atv: ATV = main.atv
	_beside(from + d * 13.0 + Vector2(d.y, -d.x) * 3.0)
	atv.place(from + d * (6.0 - small.coupler().z + 1.4), atan2(-d.x, d.y))
	await t._wait(1.5)
	t._check("the ATV may", not small.ball_near().is_empty() and small.ball_near()[0] == atv and small.too_heavy(atv) == "", str(small.ball_near()))
	small.hitch(atv)
	player.get_on(atv)
	player.auto_move = Vector2(0, -1)
	await t._wait(5.0)
	t._check("the ATV pulls it", small.tug == atv and atv.speed > 4.0 and t._tilt(small) < 12.0 and t._tilt(atv) < 25.0, "%.1f m/s, tilt %.0f and %.0f" % [atv.speed, t._tilt(small), t._tilt(atv)])
	player.auto_move = Vector2(0, 1)
	await t._wait(3.0)
	player.auto_move = Vector2.ZERO
	player.get_off()
	small.unhitch()
	trailers.live.erase(small.id)
	small.queue_free()
	await _step(5)
	# What is too heavy.
	var tr := trailers.put("pontoon", from + d * 6.0, atan2(-d.x, d.y), await _boat_item("party"))
	var c := _car("malibooze", from + d * 15.0, d)
	t._check("too heavy for a sedan", tr.too_heavy(c) != "", tr.too_heavy(c))
	trailers.live.erase(tr.id)
	tr.queue_free()
	_scrap(c.state.id)


## Into the water and out again, on the nearest shore that is flat enough.
func _ramp() -> void:
	var trailers: Trailers = main.trailers
	var here := streamer.to_world(player.global_position)
	var best := []
	for r in range(10, 1200, 6):
		for a in 40:
			var p := here + Vector2.from_angle(a * TAU / 40.0) * r
			if not streamer.has_surface(p) or not streamer.water_at(p).is_empty() and streamer.water_at(p)[0] > streamer.height_at(p):
				continue
			for q in 8:
				var f := Vector2.from_angle(q * TAU / 8.0)
				var wt := streamer.water_at(p + f * 14.0)
				if wt.is_empty() or wt[0] - streamer.height_at(p + f * 14.0) < 1.1 or wt[0] - streamer.height_at(p + f * 22.0) < 1.0 or wt[0] - streamer.height_at(p + f * 7.0) > 1.3:
					continue
				var ok := true
				for s in range(0, 34, 2):
					var rise := absf(streamer.height_at(p - f * s) - streamer.height_at(p - f * (s + 2)))
					ok = ok and rise < 0.45 and streamer.has_surface(p - f * s)
				for s in range(0, 14, 2):
					ok = ok and absf(streamer.height_at(p + f * s) - streamer.height_at(p + f * (s + 2))) < 0.6
				if ok and streamer.height_at(p) - float(wt[0]) < 1.0:
					best = [p, f]
					break
			if not best.is_empty():
				break
		if not best.is_empty():
			break
	if best.is_empty():
		t._check("a place to launch", false)
		return
	var p: Vector2 = best[0]
	var f: Vector2 = best[1]
	var ll := streamer.catalog.world_to_lonlat(p)
	print("  launching at %.5f,%.5f" % [ll.x, ll.y])
	player.global_position = streamer.to_scene(p - f * 20.0, streamer.height_at(p - f * 20.0) + 1.0)
	await t._wait(1.0)
	var yaw := atan2(f.x, -f.y)
	var tr := trailers.put("medium", p - f * 6.0, yaw, await _boat_item("skiff"))
	var c := _car("f_minus", p - f * (6.0 - tr.coupler().z + 3.6), -f)
	await t._wait(1.0)
	t._check("not on land", tr.why_not_launch() != "", tr.why_not_launch())
	tr.hitch(c)
	player.get_on(c)
	c.state.key_in = true
	c._run(true)
	player.auto_move = Vector2(0, 0.35)
	var secs := 0.0
	while secs < 25.0 and tr.why_not_launch() != "" or absf(c.speed) > 0.3 and secs < 25.0:
		player.auto_move = Vector2(0, 0.35 if tr._afloat_at() == null else -0.6 if c.speed < -0.3 else 0.0)
		await get_tree().physics_frame
		secs += 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	t._check("backed in", tr._afloat_at() != null, "%.1f s, axle under %.2f m, car in %.2f m, runs %s" % [secs, tr.water_depth, c.water_depth, c.running])
	player.hands_off = true
	await t._wait(1.0)
	var b := tr.boat
	menu.open(c)
	print("  menu: ", menu.choices.map(func(x): return x[1]))
	menu.pick("launch")
	await t._wait(5.0)
	t._check("launched", b != null and tr.boat == null and b.trailer == null and b.afloat > 0.8 and t._tilt(b) < 6.0 and boats.live.has(b.name_id), "afloat %.2f, %.1f m behind" % [b.afloat, b.global_position.distance_to(tr.global_position)])
	player.hands_off = false
	player.get_off()
	await t._wait(0.5)
	player.global_position = b.to_global(Vector3(b.s.stand[0], float(b.s.floor) + 0.1, b.s.stand[1]))
	await t._wait(1.0)
	t._check("climbed in", b.aboard(player.global_position) and player.is_on_floor())
	player.get_on(b)
	b.state.key_in = true
	await _start(b)
	player.auto_move = Vector2(0, 1)
	await t._wait(5.0)
	player.auto_move = Vector2(1, 0.8)
	await t._wait(3.0)
	print("  out: %.1f m from the trailer, %.1f m/s, afloat %.2f" % [b.global_position.distance_to(tr.global_position), b.speed, b.afloat])
	player.auto_move = Vector2.ZERO
	t._check("too far for the winch, or not", (tr.boat_near() != null) == (b.gap(tr.to_global(Vector3(0, 1.0, tr.k.tail))) < Trailer.WINCH))
	var back := streamer.to_world(tr.to_global(Vector3(1.0, 0, float(tr.k.tail) + b.half + 2.0)))
	b.place(back, tr.heading() + 0.4)
	await t._wait(1.0)
	menu.open(b)
	print("  menu: ", menu.choices.map(func(x): return x[1]))
	t._check("offered", menu.choices.any(func(x): return x[0] == "winch"))
	menu.pick("winch")
	await t._wait(8.0)
	t._check("back on", tr.boat == b and b.trailer == tr and player.vehicle == null and not boats.live.has(b.name_id) and b.position.distance_to(tr.bunk(b).origin) < 0.01, menu._message.text)
	player.global_position = tr.to_global(tr.coupler() + Vector3(2.6, 0.3, -1.0))
	await t._wait(1.5)
	c = tr.tug
	t._check("the car is hitched still", c != null)
	player.get_on(c)
	c._run(true)
	c.state.fuel = 10.0
	player.auto_move = Vector2(0, -1)
	await t._wait(6.0)
	t._check("pulled out", tr.tug == c and tr.water_depth < 0.2, "%.1f m/s, axle under %.2f m" % [c.speed, tr.water_depth])
	player.auto_move = Vector2.ZERO


func _from_dock() -> void:
	var item := {}
	var k := Vector2i.ZERO
	for _i in 60 * 40:
		await _step()
		for kk: Vector2i in streamer._loaded:
			for one: Dictionary in streamer._loaded[kk].get("boats", []):
				if one.has("dock") and Boats._w(kk, one.at).distance_to(streamer.to_world(player.global_position)) < 200.0:
					item = one
					k = kk
		if not item.is_empty() and boats.live.has(item.id):
			break
	if item.is_empty() or not boats.live.has(item.id):
		t._check("a dock here", false)
		return
	var b: MotorBoat = boats.live[item.id]
	var from := Boats._w(k, item.dock.from)
	var to := Boats._w(k, item.dock.to)
	print("  %s, %.0f m dock, key: %s" % [b.title, from.distance_to(to), b.state.key_at])
	player.set_flying(false)
	player.velocity = Vector3.ZERO
	player.global_position = streamer.to_scene(from.lerp(to, 0.25), streamer.water_at(to)[0] + 1.3)
	player.rotation.y = atan2(-(to - from).x, (to - from).y)
	await t._wait(1.0)
	t._check("stands on the dock", player.is_on_floor() and streamer.to_world(player.global_position).distance_to(from.lerp(to, 0.25)) < 0.4)
	player.auto_move = Vector2(0, -1)
	var there := false
	for _i in 60 * 12:
		await _step()
		there = there or player.vehicle_in_reach() == b
		if streamer.to_world(player.global_position).distance_to(to) < 1.2:
			break
	player.auto_move = Vector2.ZERO
	await t._wait(0.5)
	t._check("walks along it", player.is_on_floor() and streamer.to_world(player.global_position).distance_to(to) < 1.5)
	t._check("the boat is in reach", there or player.vehicle_in_reach() == b, main.prompt.text)
	menu.open(b)
	print("  menu: ", menu.choices.map(func(x): return x[1]))
	menu.pick("in")
	await t._wait(0.6)
	t._check("at the wheel", player.vehicle == b)
	var was := streamer.to_world(b.global_position)
	Cars.make_good(b.state)
	b.state.key_in = true
	t._check("starts", await _start(b))
	player.auto_move = Vector2(0, 1 if (Vector2(-sin(b.heading()), cos(b.heading()))).dot(to - from) < 0.0 else -1)
	await t._wait(8.0)
	player.auto_move = Vector2.ZERO
	t._check("casts off", streamer.to_world(b.global_position).distance_to(was) > 5.0, "%.1f m away" % streamer.to_world(b.global_position).distance_to(was))
	await t._wait(5.0)
	player.get_off()
	await t._wait(1.5)
	t._check("stands in the boat out there", b.aboard(player.global_position) and player.is_on_floor(), str(b.to_local(player.global_position)))
	player.auto_move = Vector2(0, -0.6)
	await t._wait(1.0)
	player.auto_move = Vector2.ZERO
	t._check("and can walk in it", b.aboard(player.global_position))
	player.get_on(b)
	b.place(was, b.heading())
	await t._wait(1.0)
	player.get_off()
	await t._wait(1.0)
	t._check("gets out at the dock", not b.aboard(player.global_position) and player.is_on_floor() and streamer.to_world(player.global_position).distance_to(Geometry2D.get_closest_point_to_segment(streamer.to_world(player.global_position), from, to)) < 0.9)


## Written to the disk, everything thrown away, and read again.
func _kept() -> void:
	await t._wait(0.5)
	var trailers: Trailers = main.trailers
	var spot := t._open_water(12.0)
	_beside(spot)
	var b := _bring("pontoon", spot, 0.7)
	var name_ := b.name_id
	b.state.touched = true
	b.touched = true
	b.state.fuel = 7.25
	b.state.parts.plugs = 33.0
	b.state.quality["plugs"] = CarState.PREMIUM
	b.state.bilge = 0.21
	b.state.trunk = [Items.make("motor_oil")]
	await t._wait(1.0)
	var e := await _road(60.0)
	await t._wait(1.5)
	t._check("far boats are put away", spot.distance_to(e[0]) < Boats.GONE or not boats.live.has(name_) and boats.used.has(name_))
	var d: Vector2 = e[1]
	var tr := trailers.put("medium", e[0] + d * 6.0, atan2(-d.x, d.y), await _boat_item("bass"))
	var id := tr.id
	tr.boat.state.parts.prop = -1.0
	var c := _car("f_minus", e[0] + d * (6.0 - tr.coupler().z + 3.6), d)
	var car := c.state.id
	await t._wait(0.5)
	tr.hitch(c)
	await t._wait(1.0)
	var was := streamer.to_world(tr.global_position)
	var keep: ThingsKept = main.kept
	keep.file = "user://motor_test.dat"
	keep.on = true
	keep.save()
	trailers.live.erase(id)
	tr.queue_free()
	_scrap(car)
	boats.used.clear()
	await _step(5)
	keep.restore()
	await t._wait(3.0)
	tr = trailers.live.get(id)
	t._check("trailer is back", tr != null and tr.boat != null and tr.boat.id == "bass" and not tr.boat.state.has("prop") and streamer.to_world(tr.global_position).distance_to(was) < 0.3)
	t._check("and hitched", tr != null and tr.tug != null and (tr.tug as Car).state.id == car)
	_beside(spot + Vector2(3, 0))
	await t._wait(3.0)
	b = boats.live.get(name_)
	t._check("boat is back", b != null and b.id == "pontoon" and is_equal_approx(b.state.fuel, 7.25) and absf(b.state.parts.plugs - 33.0) < 0.5 and b.state.made("plugs") == CarState.PREMIUM and b.state.bilge > 0.1 and b.state.trunk.size() == 1,
		"" if b == null else "%.2f gal, plugs %.0f, water %.2f, afloat %.2f" % [b.state.fuel, b.state.parts.plugs, b.state.bilge, b.afloat])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(keep.file))
	keep.on = false
	# The key of somebody's boat lies in their house.
	b.state.home = "0_0_0"
	b.state.key_at = "house"
	t._check("the house knows its boat", get_tree().get_nodes_in_group("motor_boats").any(func(x): return x.state.home == "0_0_0" and x.state.key_at == "house"))


## Counts what stands about in the tiles around here, without the game.
func _scan(around: int) -> void:
	var here: Vector2i = streamer.tile_of(streamer.to_world(player.global_position))
	var count := {}
	var docks := []
	var stands := []
	var houses := 0
	for dj in range(-around, around + 1):
		for di in range(-around, around + 1):
			var k := here + Vector2i(di, dj)
			var since := Time.get_ticks_msec()
			while streamer.catalog.status(k) != MapCatalog.TILE and Time.get_ticks_msec() - since < 25000:
				await _step()
			since = Time.get_ticks_msec()
			var src := WorldStreamer._source(streamer.catalog, k) if streamer.catalog.status(k) == MapCatalog.TILE else {}
			if src.is_empty():
				continue
			var res := MapTileBuilder.build(src, MapTileBuilder.LOD_NEAR, streamer.assets.shared)
			print("  %s: %d boats, %d trailers, %d ms" % [k, res.get("boats", []).size(), res.get("trailers", []).size(), Time.get_ticks_msec() - since])
			for b: Dictionary in res.get("boats", []):
				if not BoatCatalog.has_motor(b.kind):
					continue
				count["%s, %s" % [b.from, b.kind]] = count.get("%s, %s" % [b.from, b.kind], 0) + 1
				var ll := streamer.catalog.world_to_lonlat(Boats._w(k, b.at))
				if b.has("dock"):
					docks.append("%s %.5f,%.5f %.0fm" % [b.kind, ll.x, ll.y, (b.dock.from as Vector2).distance_to(b.dock.to)])
			for one: Dictionary in res.get("trailers", []):
				var what: String = "trailer with " + String(one.boat.kind) if one.has("boat") else "empty trailer"
				count[what] = count.get(what, 0) + 1
				var ll := streamer.catalog.world_to_lonlat(Boats._w(k, one.at))
				stands.append("%s %.5f,%.5f" % [what, ll.x, ll.y])
			houses += res.get("doors", []).size()
	var names := count.keys()
	names.sort()
	for n: String in names:
		print("  %4d %s" % [count[n], n])
	print("  doors %d\n  docks: %s\n  trailers: %s" % [houses, " | ".join(docks.slice(0, 14)), " | ".join(stands.slice(0, 14))])


# ------------------------------------------------------------------ pictures

func _views(what: PackedStringArray) -> void:
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 3000.0
	main.add_child(cam)
	main.hud.visible = false
	for one in what:
		RenderingServer.render_loop_enabled = false       # (nothing to see until _snap; needs --fixed-fps)
		if one == "dock" or one == "house":
			# The best one that the map has around here.
			await t._wait(3.0)
			for k: Vector2i in streamer._loaded:
				for item: Dictionary in streamer._loaded[k].get("boats" if one == "dock" else "trailers", []):
					if one == "dock" and not item.has("dock") or one == "house" and not item.has("boat"):
						continue
					var w := Boats._w(k, item.at)
					if w.distance_to(streamer.to_world(player.global_position)) > 260.0:
						continue
					player.set_flying(true)
					player.global_position = streamer.to_scene(w, streamer.height_at(w) + 6.0)
					await t._wait(2.5)
					var level := maxf(streamer.height_at(w), streamer.water_at(w)[0] if not streamer.water_at(w).is_empty() else -INF)
					for q in 3:
						var off := Vector2.from_angle(float(item.yaw) + 0.6 + q * 2.1) * 11.0
						var at := streamer.to_scene(w + off, maxf(level, streamer.height_at(w + off)) + 3.0)
						await _snap(cam, at, streamer.to_scene(w, level + 0.6), "%s_%s_%d" % [one, item.id, q])
			continue
		if one == "tow":
			await _tow_view(cam)
			continue
		if one == "window" or one == "menu":
			await _window_view(cam, one)
			continue
		var spot := t._open_water(40.0)
		_beside(spot)
		var b := _bring(one, spot, 0.5)
		await t._wait(0.5)
		player.get_on(b)
		await _start(b)
		player.auto_move = Vector2(0.25, -1)
		await t._wait(9.0)
		print("  eye %s boat %s player %s" % [get_viewport().get_camera_3d().global_position - b.global_position, b.global_position, player.global_position - b.global_position])
		await _snap(get_viewport().get_camera_3d(), Vector3.INF, Vector3.ZERO, one + "_eye")
		for q in 3:
			var off: Vector3 = [Vector3(-7.0, 2.4, -7.5), Vector3(6.5, 1.6, 5.5), Vector3(-3.0, 3.6, 9.0)][q]
			var at := b.global_position + Basis(Vector3.UP, b.rotation.y) * off
			await _snap(cam, at, b.global_position + Vector3.UP * 0.8, "%s_%d" % [one, q])
			await t._wait(0.4)
		player.auto_move = Vector2.ZERO
		await _gone(b)


func _tow_view(cam: Camera3D) -> void:
	var e := await _road(150.0)
	var d: Vector2 = e[1]
	for combo: Array in [["f_minus", "pontoon", "party"], ["f_minus", "small", "jon"]]:
		var tr: Trailer = main.trailers.put(combo[1], e[0] + d * 6.0, atan2(-d.x, d.y), await _boat_item(combo[2]))
		var c := _car(combo[0] if CarCatalog.ALL.has(combo[0]) else "f_minus", e[0] + d * (6.0 - tr.coupler().z + 3.5), d)
		await t._wait(0.5)
		tr.hitch(c)
		player.get_on(c)
		c._run(true)
		player.auto_move = Vector2(0, -1)
		await t._wait(4.0)
		for q in 2:
			var off: Vector3 = [Vector3(-7.5, 2.6, -3.0), Vector3(6.0, 3.0, 11.0)][q]
			await _snap(cam, c.global_position + Basis(Vector3.UP, c.rotation.y) * off, c.global_position + Basis(Vector3.UP, c.rotation.y) * Vector3(0, 0.6, 3.5), "tow_%s_%d" % [combo[2], q])
		player.auto_move = Vector2(0, 1)
		await t._wait(3.0)
		player.auto_move = Vector2.ZERO
		player.get_off()
		main.trailers.live.erase(tr.id)
		tr.queue_free()
		_scrap(c.state.id)
		await _step(5)


func _window_view(cam: Camera3D, one: String) -> void:
	var spot := t._open_water(12.0)
	_beside(spot)
	var b := _bring("runabout", spot, 0.5)
	b.state.parts.merge({"plugs": 12.0, "impeller": 24.0, "prop": 48.0, "oil": 31.0}, true)
	await t._wait(0.5)
	player.get_on(b)
	await t._wait(0.5)
	for it: String in ["wrench", "screwdriver", "motor_oil"]:
		main.carry.list.append(Items.make(it))
	main.carry.list.append(Items.make("spark_plugs", {"cond": 97, "q": 2}))
	menu.open(b)
	if one == "window":
		menu.pick("work")
	await t._wait(0.5)
	print("  eye %s player %s" % [get_viewport().get_camera_3d().global_position - b.global_position, player.global_position - b.global_position])
	await _snap(player.get_viewport().get_camera_3d(), Vector3.INF, Vector3.ZERO, one)
	menu.close()
	await _gone(b)


func _snap(cam: Camera3D, at: Vector3, to: Vector3, name_: String) -> void:
	if at != Vector3.INF:
		cam.look_at_from_position(at, to)
	var was := get_viewport().get_camera_3d()
	cam.make_current()
	RenderingServer.render_loop_enabled = true
	for _k in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/v/shot_%s.jpg" % name_.replace("/", "_"), 0.9)
	RenderingServer.render_loop_enabled = false
	print("  shot ", name_)
	if was != null:
		was.make_current()
