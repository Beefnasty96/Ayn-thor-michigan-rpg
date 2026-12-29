class_name CarTest
extends Node
## Checks of the cars, after `--` on the command line:
##   godot --headless -- --radius=0 --far=0 --cars=scan [--at=LON,LAT] [--around=3]     where they stand, tile by tile
##   godot --headless --fixed-fps 60 -- --cars=1 [--at=...]     with the Thor's buttons: in, starting, driving, crashing, zombies
##   godot --headless --fixed-fps 60 -- --cars=kinds            every kind: top speed, brakes, turning
##   godot --headless --fixed-fps 60 -- --cars=work             mechanics, hotwiring, siphoning, trunk
##   godot --headless --fixed-fps 60 -- --cars=parts            how well parts are made: how common, what it does, from one car into another, saving
##   godot --headless --fixed-fps 60 -- --cars=grip [--what=rules|drives|tires|turn|hill]     which wheels pull, on every kind of ground, with good and bad tires
##   godot --headless --fixed-fps 60 -- --cars=back [--kinds=u_howl,upset]     up the ramp into the back of every delivery truck, and shut in there
##   godot --headless --fixed-fps 60 -- --cars=base            the same as a home: seats to back, load, zombies at the door, asleep and awake, saving
##   godot --headless --fixed-fps 60 -- --cars=siege                 zombies around a truck one hides in, and up its ramp
##   godot --headless --fixed-fps 60 -- --cars=house            the key of a car in the house it stands at
##   godot --headless --fixed-fps 60 -- --cars=pump --at=...    gas from a pump, into a can and into a car
##   godot --headless --fixed-fps 60 -- --cars=wild             off the road, into water, bullets, tipped over
##   godot -- --cars=views --shot=out.jpg --what=lot,drive,curb,road,pump,seat,window,menu,trucks,ramp,hold,loft,door,hatch,cab,cargo     pictures

var main: Node3D
var player: Player
var streamer: WorldStreamer
var cars: Cars
var _shot := ""
var _bad := 0


var _only := ""                      ## the kind to take pictures of


func run(game: Node3D, args: Dictionary) -> void:
	_only = args.get("kinds", "")
	main = game
	player = main.player
	streamer = main.streamer
	cars = main.cars
	_shot = args.get("path", "")
	player.set_flying(false)
	match String(args.cars):
		"scan": _scan(int(args.get("around", "3")))
		"1": await _way()
		"kinds": await _kinds(args.get("kinds", ""))
		"work": await _work()
		"parts": await _parts()
		"grip": await _grips(args.get("kinds", ""), args.get("what", ""))
		"back": await _back(args.get("kinds", ""))
		"base": await _base()
		"siege": await _siege(String(args.get("kinds", "")))
		"house": await _house()
		"pump": await _pump()
		"wild": await _wild()
		"views": await _views(args.get("what", "lot,drive,street,road,pump,air,third,seat,menu,window,trunk").split(","))
		_: _bad += 1
	print("AUTOTEST cars: %s" % ("OK" if _bad == 0 else "%d FAILED" % _bad))
	get_tree().quit(1 if _bad > 0 else 0)


func _check(what: String, good: bool, more := "") -> void:
	print("AUTOTEST cars %s: %s %s" % [what, "ok" if good else "FAILED", more])
	if not good:
		_bad += 1


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _hold(stick: Vector2, s: float) -> void:
	player.auto_move = stick
	await _wait(s)


## Holds the stick until something is true: seconds that took, or `most`.
func _until(what: Callable, stick: Vector2, most: float) -> float:
	player.auto_move = stick
	var s := 0.0
	while s < most and not what.call():
		await get_tree().physics_frame
		s += 1.0 / Engine.physics_ticks_per_second
	return s


func _press(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _wait(0.1)


func _tilt(v: Vehicle) -> float:
	return rad_to_deg(acos(clampf(v.global_basis.y.y, -1.0, 1.0)))


## The longest straight road near by: [place, direction, meters], in the world.
func _road(least := 60.0) -> Array:
	var here := streamer.to_world(player.global_position)
	var best := []
	var score := -INF
	for k: Vector2i in streamer._loaded:
		if streamer._loaded[k].ride.is_empty():
			continue
		for rd: Dictionary in streamer._loaded[k].data.vec.get("roads", []):
			if not String(rd.c) in ["residential", "tertiary", "secondary", "primary", "trunk"] or rd.has("br"):
				continue
			for l: Array in CarSpots._straights(rd.p):
				var a := Cars.world_of(k, l[0])
				var b := Cars.world_of(k, l[1])
				var s := minf(a.distance_to(b), 420.0) - a.distance_to(here) * 0.05
				if a.distance_to(b) > least and s > score:
					score = s
					best = [a, (b - a).normalized(), a.distance_to(b)]
	return best


## Takes the parked cars off a stretch of road.
func _sweep(from: Vector2, d: Vector2, long: float) -> void:
	for id: String in cars.records.keys():
		var w: Vector2 = cars.records[id].w
		if Geometry2D.get_closest_point_to_segment(w, from, from + d * long).distance_to(w) < 8.0 and not id.begins_with("put"):
			if cars.live.has(id):
				cars.live[id].queue_free()
				cars.live.erase(id)
			cars._remove(id)


static func _yaw(d: Vector2) -> float:
	return atan2(-d.x, d.y)


func _put(kind: String, w: Vector2, d: Vector2, good := true) -> Car:
	var c := cars.put(kind, 0, w, _yaw(d))
	if c != null and good:
		Cars.make_good(c.state)
		c.refresh()
	return c


## Beside the driver's door.
func _beside(c: Car) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = c.to_global(Vector3(-c.half - 0.7, 0.3, c.seat.z))
	player.set_look(c.heading() - PI * 0.5, -0.2)


# ------------------------------------------------------------------ driving

func _way() -> void:
	cars.no_gift = true
	await _wait(1.0)
	var road := _road()
	_check("a road", not road.is_empty(), str(road))
	var d: Vector2 = road[1]
	_sweep(road[0], d, road[2])
	var c := _put("grand_scam", road[0] + d * 14.0, d)
	_check("put", c != null)
	_beside(c)
	await _wait(0.6)
	_check("in reach", player.vehicle_in_reach() == c, "%s  prompt: %s" % [player.vehicle_in_reach(), main.prompt.text])
	await _press(JOY_BUTTON_X)
	_check("menu", main.car_menu.is_open(), str(main.car_menu.choices))
	await _press(JOY_BUTTON_A)
	await _wait(0.5)
	_check("in", player.vehicle == c, main.prompt.text)
	await _hold(Vector2(0, -1), 1.0)
	_check("doesn't go with the engine off", absf(c.speed) < 0.3, "%.1f" % c.speed)
	player.auto_move = Vector2.ZERO
	await _press(JOY_BUTTON_Y)
	await _until(func(): return c.running, Vector2.ZERO, 6.0)
	_check("engine", c.running, main.prompt.text)
	var gas := c.state.fuel
	var at := c.global_position
	var world_at := streamer.to_world(at)
	var t30 := await _until(func(): return c.speed > 30.0 * CarCatalog.MPH, Vector2(0, -1), 12.0)
	var t60 := t30 + await _until(func(): return c.speed > 55.0 * CarCatalog.MPH, Vector2(0, -1), 14.0)
	var gone := world_at.distance_to(streamer.to_world(c.global_position))
	_check("gas", t30 < 6.0 and c.speed > 15.0, "0-30 %.1f s, 0-55 %.1f s, %.0f m, %.0f mph, tilt %.0f, used %.3f gal, gear %d, rpm %.0f" % [t30, t60, gone, c.speed / CarCatalog.MPH, _tilt(c), gas - c.state.fuel, c.gear, c.rpm])
	var from := c.speed
	world_at = streamer.to_world(c.global_position)
	var stop := await _until(func(): return c.speed < 0.5, Vector2(0, 1), 10.0)
	_check("brake", stop < 6.0, "from %.0f mph %.1f s %.0f m, tilt %.0f" % [from / CarCatalog.MPH, stop, world_at.distance_to(streamer.to_world(c.global_position)), _tilt(c)])
	await _hold(Vector2(0, 1), 1.5)
	_check("reverse", c.speed < -2.0, "%.1f m/s" % c.speed)
	await _hold(Vector2(1, -1), 2.0)
	await _hold(Vector2.ZERO, 2.0)
	_check("upright", _tilt(c) < 12.0, "%.0f" % _tilt(c))
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check("lights", c.lights and c.shining())
	await _until(func(): return absf(c.speed) < 0.4, Vector2.ZERO, 5.0)
	await _press(JOY_BUTTON_B)
	_check("menu inside", main.car_menu.is_open(), str(main.car_menu.choices))
	await _press(JOY_BUTTON_B)
	_check("menu shut", not main.car_menu.is_open())
	await _press(JOY_BUTTON_Y)
	_check("engine off", not c.running)
	await _press(JOY_BUTTON_X)
	await _wait(0.5)
	_check("out", player.vehicle == null, "%.1f m from it" % player.global_position.distance_to(c.global_position))
	# Into another car, and into zombies.
	c.place(road[0] + d * 14.0, _yaw(d))
	var its := _put("lesobber", road[0] + d * 52.0, d).state          # (it goes back to a parked one until we come near)
	for n in 3:
		var z := ZombieShow.new()
		main.add_child(z)
		z.setup(streamer, Character.ZOMBIES[n % Character.ZOMBIES.size()])
		var w: Vector2 = road[0] + d * (26.0 + n * 7.0) + Vector2(d.y, -d.x) * (n - 1) * 0.5
		z.stand(streamer.to_scene(w, streamer.surface_at(w, INF)[0]), 0.0)
		main.zombies.append(z)
	player.get_on(c)
	for _try in 8:
		if not c.running:
			c.toggle_engine_with(main.carry)
			await _until(func(): return c.running or c.cranking <= 0.0, Vector2.ZERO, 3.0)
	print("AUTOTEST cars started again: %s, chance %.2f, fuel %.1f, charge %.2f" % [c.running, c.state.start_chance(), c.state.fuel, c.state.charge])
	var hits := [0.0]
	c.banged.connect(func(v): hits[0] = maxf(hits[0], v))
	var was: Vector2 = cars.records[its.id].w
	await _until(func(): return hits[0] > 0.0, Vector2(0, -1), 8.0)
	await _hold(Vector2(0, 1), 2.0)
	var dead: int = main.zombies.filter(func(z): return z.dead or z.down).size()
	_check("zombies", dead == 3, "%d of 3, blood %.2f" % [dead, c.state.blood])
	var moved := was.distance_to(streamer.to_world((cars.live[its.id] as Car).global_position)) if cars.live.has(its.id) else -1.0
	_check("crash", hits[0] > 3.0 and moved > 0.5, "%.1f m/s, the other moved %.1f m, dents %s and %s, hood %.0f, running %s" % [hits[0], moved, c.state.dents, its.dents, c.state.good("hood"), c.running])
	player.auto_move = Vector2.ZERO
	player.get_off()
	# Far away it is only a drawing again, and still knows everything.
	var id := c.state.id
	c._run(false)
	var dents := str(c.state.dents)
	player.global_position = streamer.to_scene(road[0] - d * 30.0, streamer.surface_at(road[0] - d * 30.0, INF)[0] + 0.5)
	await _wait(3.0)
	_check("asleep", not cars.live.has(id) and str(cars.records[id].state.dents) == dents, "%d live, %d drawn kinds, %d solid" % [cars.live.size(), cars._drawn.size(), cars._bodies.size()])


## Every kind on the longest road.
func _kinds(only: String) -> void:
	cars.no_gift = true
	await _wait(1.0)
	var road := _road(200.0)
	_check("a road", not road.is_empty(), str(road))
	var d: Vector2 = road[1]
	_sweep(road[0], d, road[2])
	for kind: String in CarCatalog.ALL:
		if only != "" and not kind in only.split(","):
			continue
		var c := _put(kind, road[0] + d * 12.0, d)
		if c == null:
			_check(kind, false, "no room")
			continue
		player.global_position = c.global_position + Vector3.UP
		player.get_on(c)
		c.running = true
		await _wait(0.4)
		var sag := []
		for wh in c.wheels:
			sag.append("%.2f" % wh.drop)
		var t30 := await _until(func(): return c.speed > 30.0 * CarCatalog.MPH, Vector2(0, -1), 12.0)
		var worst := 0.0
		var from := streamer.to_world(c.global_position)
		var t := 0.0
		while t < 9.0 and from.distance_to(streamer.to_world(c.global_position)) < float(road[2]) - 120.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		var top := c.speed
		var brake_from := streamer.to_world(c.global_position)
		var stop := await _until(func(): return c.speed < 12.0, Vector2(0, 1), 8.0)
		# Hard to the side.
		var yaw := c.heading()
		for _i in 70:
			player.auto_move = Vector2(1, -0.6)
			await get_tree().physics_frame
			worst = maxf(worst, _tilt(c))
		var turned := absf(rad_to_deg(angle_difference(yaw, c.heading())))
		_check(kind, t30 < 9.0 and worst < 25.0 and turned > (24.0 if c.long < 7.0 else 15.0), "0-30 %.1f s, %.0f mph after %.1f s, to 27 mph in %.1f s %.0f m, turned %.0f deg, worst tilt %.0f, wheels at %s, fuel %.1f" % [t30, top / CarCatalog.MPH, t30 + t, stop,
			brake_from.distance_to(streamer.to_world(c.global_position)), turned, worst, sag, c.state.fuel])
		player.auto_move = Vector2.ZERO
		player.get_off()
		cars.live.erase(c.state.id)
		cars._remove(c.state.id)
		c.queue_free()
		await _wait(0.2)


# ------------------------------------------------------------------ mechanics

## Picks the line of the open menu that starts with id.
func _choose(id: String) -> bool:
	var menu: CarMenu = main.car_menu
	for i in menu.choices.size():
		if menu.choices[i][0] == id:
			while menu.picked != i:
				await _press(JOY_BUTTON_DPAD_DOWN)
			await _press(JOY_BUTTON_A)
			return true
	return false


## Does the first or second thing to a part until it works out.
func _do(part: String, button: JoyButton, done: Callable) -> int:
	var win: CarWindow = main.car_menu.window
	win.picked = win.order.find(part)
	win.paint()
	for n in 30:
		await _press(button)
		await _until(func(): return main.car_menu.busy.is_empty(), Vector2.ZERO, 20.0)
		if done.call():
			return n + 1
	return -1


func _work() -> void:
	cars.no_gift = true
	player.skills.still = false
	await _wait(1.0)
	var menu: CarMenu = main.car_menu
	var carry: Carry = main.carry
	var road := _road()
	var d: Vector2 = road[1]
	_sweep(road[0], d, road[2])
	var c := _put("crapalier", road[0] + d * 14.0, d, false)
	Cars.make_good(c.state)
	var s := c.state
	s.key_in = false
	s.key_at = ""
	s.locked = true
	s.trunk = [Items.make("screwdriver"), Items.make("wrench"), Items.make("lug_wrench"), Items.make("jack"), Items.make("gas_can", {"fuel": 0.0}), Items.make("engine_parts", {"n": 6})]
	c.refresh()
	_beside(c)
	await _wait(0.5)
	await _press(JOY_BUTTON_X)
	_check("locked", menu.is_open() and menu.choices[0][0] == "smash", "%s %s" % [menu._note.text, menu.choices])
	await _choose("smash")
	await _wait(0.8)
	_check("window smashed", not s.has("win_fl") and not s.locked)
	await _press(JOY_BUTTON_X)
	await _choose("trunk")
	await _wait(0.4)
	_check("trunk", main.searcher.is_open() and main.searcher.lists.there.size() == 6, main.searcher._title.text)
	for n in 6:
		await _press(JOY_BUTTON_A)
	_check("taken", s.trunk.is_empty() and carry.list.size() == 6 + Carry.TOOLS.size() + 3, "%.1f lb, %d left in the trunk" % [carry.weight(), s.trunk.size()])
	# (Without the tools, magazines and rounds everybody starts with: this is about a tire, which is as much as one can carry.)
	for own: Dictionary in carry.list.filter(func(o): return o.id in Carry.TOOLS or Guns.known(o.id)):
		carry.drop(own)
	await _press(JOY_BUTTON_B)
	await _wait(0.3)
	_check("trunk shut", not main.searcher.is_open() and player.process_mode != Node.PROCESS_MODE_DISABLED)
	await _press(JOY_BUTTON_X)
	await _choose("work")
	_check("window", menu.window.visible, "%s | %s" % [menu.window._sub.text, menu.window._act.text.replace("\n", " / ")])
	var off := await _do("tire_fl", JOY_BUTTON_A, func(): return not s.has("tire_fl"))
	_check("tire off", off > 0 and carry.has("tire"), "%d tries, %.0f lb, radius %.2f" % [off, carry.weight(), c.wheels[0].radius])
	off = await _do("brake_fl", JOY_BUTTON_A, func(): return not s.has("brake_fl"))
	_check("brakes off", off > 0, "%d tries" % off)
	off = await _do("brake_fl", JOY_BUTTON_A, func(): return s.has("brake_fl"))
	off = await _do("tire_fl", JOY_BUTTON_A, func(): return s.has("tire_fl"))
	_check("tire on", off > 0 and not carry.has("tire"), "%d tries, %.0f %%" % [off, s.good("tire_fl")])
	off = await _do("battery", JOY_BUTTON_A, func(): return not s.has("battery"))
	_check("battery out", off > 0, "%d tries, charge %.2f" % [off, s.charge])
	off = await _do("battery", JOY_BUTTON_A, func(): return s.has("battery"))
	_check("battery in", off > 0 and s.charge > 0.5, "%d tries, charge %.2f" % [off, s.charge])
	s.parts.engine = 50.0
	off = await _do("engine", JOY_BUTTON_A, func(): return s.good("engine") > 51.0)
	_check("engine mended", off > 0, "%d tries, now %.0f %%, level %d, points %.0f" % [off, s.good("engine"), menu.level(), player.skills.points.mechanics])
	await _press(JOY_BUTTON_B)
	await _wait(0.3)
	_check("window shut", not menu.is_open() and player.process_mode != Node.PROCESS_MODE_DISABLED)
	# Siphon it out and pour it back.
	var had := s.fuel
	await _press(JOY_BUTTON_X)
	await _choose("siphon")
	await _until(func(): return menu.busy.is_empty(), Vector2.ZERO, 30.0)
	var can := carry.can(true)
	_check("siphoned", not can.is_empty() and absf(had - s.fuel - Items.gas(can)) < 0.01 and Items.gas(can) > 4.9, "%.2f left, can %s" % [s.fuel, can])
	await _wait(0.3)
	await _press(JOY_BUTTON_X)
	await _choose("pour")
	await _until(func(): return menu.busy.is_empty(), Vector2.ZERO, 30.0)
	_check("poured", absf(had - s.fuel) < 0.02, "%.2f" % s.fuel)
	await _wait(0.3)
	# No key: hotwire it.
	await _press(JOY_BUTTON_X)
	await _choose("in")
	await _wait(0.4)
	_check("no key", player.vehicle == c and c.why_not() == "no key", main.prompt.text)
	var tries := 0
	while not s.wired and tries < 25:
		tries += 1
		await _press(JOY_BUTTON_B)
		await _choose("hotwire")
		await _until(func(): return menu.busy.is_empty(), Vector2.ZERO, 10.0)
		await _wait(0.2)
	await _until(func(): return c.running, Vector2.ZERO, 4.0)
	_check("hotwired", s.wired and c.running, "%d tries" % tries)
	await _hold(Vector2(0, -1), 1.5)
	_check("drives", c.speed > 3.0, "%.1f m/s" % c.speed)
	# Whoever dies at the wheel is out of the car, and what they had lies there.
	var things: int = carry.list.size()
	player.health.died.emit("a test")
	await _wait(0.5)
	_check("dies in it", player.vehicle == null and carry.list.is_empty() and not menu.is_open() and main.searcher.stash.laid.count() > 0, "%d things on the ground" % things)
	main.survivor.end.on = false             # (as if A had been pressed)
	main.survivor.end.visible = false
	main.survivor.end.again.emit()
	await _wait(1.0)
	_check("somebody new", player.process_mode != Node.PROCESS_MODE_DISABLED and player.is_on_floor(), "mode %d, %.2f m above the ground, flying %s, physics %s" % [player.process_mode,
		player.global_position.y - float(streamer.surface_at(streamer.to_world(player.global_position), INF)[0]), player.flying, player.is_physics_processing()])


## Seconds from 0 to 30 mph, meters it takes to stop from there, and how far it turns, with all parts of one quality.
func _drive_with(q: int, road: Array, kind: String) -> Array:
	var d: Vector2 = road[1]
	var c := _put(kind, road[0] + d * 12.0, d)
	for p: String in c.state.parts:
		c.state.parts[p] = 100.0
		c.state.quality[p] = q
	c.state.fuel = 5.0
	c.refresh()
	player.global_position = c.global_position + Vector3.UP
	player.get_on(c)
	c.running = true
	await _wait(0.4)
	var t := await _until(func(): return c.speed > 45.0 * CarCatalog.MPH, Vector2(0, -1), 20.0)
	var from := streamer.to_world(c.global_position)
	await _until(func(): return c.speed < 1.0, Vector2(0, 1), 10.0)
	var stop := from.distance_to(streamer.to_world(c.global_position))
	c.place(road[0] + d * 12.0, _yaw(d))
	await _until(func(): return c.speed > 35.0 * CarCatalog.MPH, Vector2(0, -1), 20.0)
	var yaw := c.heading()
	var tilt := 0.0
	for _i in 60:
		player.auto_move = Vector2(1, -0.5)
		await get_tree().physics_frame
		tilt = maxf(tilt, _tilt(c))
	var turned := absf(rad_to_deg(angle_difference(yaw, c.heading())))
	player.auto_move = Vector2.ZERO
	var out := [t, stop, turned, tilt, c.state.tank(), c.state.heard(), c.state.shine()]
	player.get_off()
	cars.live.erase(c.state.id)
	cars._remove(c.state.id)
	c.queue_free()
	await _wait(0.2)
	return out


# ------------------------------------------------------------------ which wheels pull, and how tires hold

## Drives off with the foot down for `secs`: [mph, meters, how far it turned by itself, how fast its wheels spun, meters to stop again]
func _pull_away(c: Car, road: Array, ground: String, secs := 5.0, stick := Vector2(0, -1)) -> Array:
	var d: Vector2 = road[1]
	Vehicle.pretend = ground
	_set_down(c, road[0] + d * 14.0, d)
	player.auto_move = Vector2.ZERO
	await _wait(0.5)
	var from := streamer.to_world(c.global_position)
	var yaw := c.heading()
	var spun := 0.0
	player.auto_move = stick
	for _i in int(secs * 60.0):
		await get_tree().physics_frame
		spun = maxf(spun, c.spinning)
	var out := [c.speed / CarCatalog.MPH, from.distance_to(streamer.to_world(c.global_position)), rad_to_deg(angle_difference(yaw, c.heading())), spun]
	from = streamer.to_world(c.global_position)
	await _until(func(): return absf(c.speed) < 0.5, Vector2(0, 1), 12.0)
	out.append(from.distance_to(streamer.to_world(c.global_position)))
	return out


func _driver_in(kind: String, drive: String, road: Array, tread := 100.0, q := 1) -> Car:
	var d: Vector2 = road[1]
	var c := cars.put(kind, 0, road[0] + d * 14.0, _yaw(d), "used")
	Cars.make_good(c.state)
	c.state.trunk = []
	c.state.parts.engine = 100.0
	c.state.quality.engine = 1
	for w: String in CarState.WHEELS:
		c.state.parts["tire_" + w] = tread
		c.state.quality["tire_" + w] = q
	if drive != "":
		c.state.driven = drive
		for k in 4:
			c.wheels[k].driven = drive in ["a", "4"] or (drive == "f") == (k < 2)
		c.drive = drive
	c.refresh()
	player.global_position = c.global_position + Vector3.UP
	player.get_on(c)
	c.running = true
	return c


func _away(c: Car) -> void:
	player.auto_move = Vector2.ZERO
	Vehicle.pretend = ""
	player.get_off()
	cars.live.erase(c.state.id)
	cars._remove(c.state.id)
	c.queue_free()
	await _wait(0.1)


func _grips(only: String, what: String) -> void:
	cars.no_gift = true
	await _wait(0.6)
	var road := _road(200.0)
	_sweep(road[0], road[1], road[2])
	var all := what == ""
	var went := {}
	if all or what == "rules":
		_grip_rules()
	if all or what == "drives":
		for e: Array in [["impaler", "f"], ["less_10", "r"], ["less_10", "4"], ["corrodette", "r"], ["outburst", "a"], ["discharger", "r"], ["discharger", "a"], ["cr_vomit", "f"], ["silveradont", "4"], ["oshgosh", "4"], ["u_howl", "r"], ["upset", "r"]]:
			if went.size() >= 25 if only == "" else not e[0] in only.split(","):            # (the others only when asked for)
				continue
			var c := _driver_in(e[0], e[1], road)
			var line := []
			for ground: String in ["asphalt", "gravel", "grass", "sand", "mud"]:
				var r := await _pull_away(c, road, ground)
				went["%s %s %s" % [e[0], e[1], ground]] = r[1]
				line.append("%s %.0f mph %.0f m turned %.0f spun %.0f stops %.0f m" % ([ground] + r))
			print("AUTOTEST cars %s %s, front %.0f %%: %s" % [e[0], e[1], (c.wheels[0].load + c.wheels[1].load) / maxf(c.wheels.reduce(func(sum, wh): return sum + wh.load, 0.0), 1.0) * 100.0, "; ".join(line)])
			await _away(c)


		if only == "":
			_check("four-wheel drive gets away best where it is slippery", went["less_10 4 mud"] > went["less_10 r mud"] * 1.8 and went["less_10 4 grass"] > went["less_10 r grass"] * 1.4 and absf(went["less_10 4 asphalt"] - went["less_10 r asphalt"]) < 3.0)
			_check("front-wheel drive does better there than a sports car", went["impaler f mud"] > went["corrodette r mud"] and went["impaler f grass"] > went["corrodette r grass"])
			_check("every kind of ground is harder than the one before", ["asphalt", "gravel", "grass", "sand", "mud"].reduce(func(was, g): return went["impaler f " + g] if was > went["impaler f " + g] else -INF, INF) > 0.0)
	if all or what == "tires":
		for e: Array in [["impaler", "f"], ["silveradont", "4"]]:
			if only != "" and not e[0] in only.split(","):
				continue
			var stops := []
			for t: Array in [["bald cheap", 3.0, 0], ["worn", 25.0, 1], ["new", 100.0, 1], ["new premium", 100.0, 2]]:
				var c := _driver_in(e[0], e[1], road, t[1], t[2])
				var line := []
				for ground: String in ["asphalt", "gravel", "mud"]:
					var r := await _pull_away(c, road, ground, 3.0)
					stops.append(await _stop_from(c, road, ground, 20.0))
					line.append("%s %.0f mph after 3 s, spun %.0f, stops from 45 mph in %.0f m" % [ground, r[0], r[3], stops[-1]])
				print("AUTOTEST cars %s, tires %s: %s" % [e[0], t[0], "; ".join(line)])
				await _away(c)
			_check("bad tires stop later", range(3).all(func(g): return stops[g] > stops[6 + g] + 3.0 and stops[3 + g] > stops[6 + g] and stops[9 + g] < stops[6 + g] + 0.6), e[0])
	if all or what == "turn":
		for e: Array in [["impaler", "f"], ["less_10", "r"], ["less_10", "4"], ["discharger", "r"], ["outburst", "a"]]:
			if only != "" and not e[0] in only.split(","):
				continue
			var c := _driver_in(e[0], e[1], road)
			var line := []
			for ground: String in ["asphalt", "gravel", "grass", "mud"]:
				for gas: float in [0.3, 1.0]:
					line.append("%s gas %.1f: %s" % [ground, gas, await _turn_at(c, road, ground, gas)])
			print("AUTOTEST cars %s %s turning at 34 mph: %s" % [e[0], e[1], "; ".join(line)])
			await _away(c)
	if all or what == "hill":
		for e: Array in [["impaler", "f", 100.0], ["impaler", "f", 3.0], ["less_10", "r", 100.0], ["less_10", "4", 100.0], ["less_10", "4", 3.0], ["corrodette", "r", 100.0], ["scarokee", "4", 100.0], ["bumvee", "4", 100.0]]:
			if only != "" and not e[0] in only.split(","):
				continue
			var c := _driver_in(e[0], e[1], road, e[2])
			var line := []
			for ground: String in ["asphalt", "grass", "mud"]:
				var most := 0
				for grade in [10, 20, 30, 45, 60]:
					c.constant_force = Vector3.ZERO
					var d: Vector2 = road[1]
					Vehicle.pretend = ground
					_set_down(c, road[0] + d * 14.0, d)
					c.constant_force = -Vector3(d.x, 0, -d.y) * c.mass * 9.8 * c.gravity_scale * grade / 100.0
					await _hold(Vector2(0, -1), 2.0)
					if c.speed < 0.8:
						break
					most = grade
				line.append("%s %d %%" % [ground, most])
			c.constant_force = Vector3.ZERO
			print("AUTOTEST cars %s %s, tires %.0f %%, gets up: %s" % [e[0], e[1], e[2], ", ".join(line)])
			await _away(c)


func _roll_at(c: Car, road: Array, ground: String, v: float) -> void:
	var d: Vector2 = road[1]
	Vehicle.pretend = ground
	_set_down(c, road[0] + d * 30.0, d)
	player.auto_move = Vector2.ZERO
	await _wait(0.3)
	c.linear_velocity = Vector3(d.x, 0, -d.y) * v
	c._speeds.clear()
	c._was = c.linear_velocity
	await _wait(0.1)


func _stop_from(c: Car, road: Array, ground: String, v: float) -> float:
	await _roll_at(c, road, ground, v)
	var from := streamer.to_world(c.global_position)
	await _until(func(): return c.speed < 0.5, Vector2(0, 1), 12.0)
	return from.distance_to(streamer.to_world(c.global_position))


## Full lock for 1.5 s: how far it turned, how far it slid sideways, how fast it is then.
func _turn_at(c: Car, road: Array, ground: String, gas: float) -> String:
	await _roll_at(c, road, ground, 15.0)
	var yaw := c.heading()
	var slide := 0.0
	for _i in 90:
		player.auto_move = Vector2(1, -gas)
		await get_tree().physics_frame
		var v := c.global_basis.inverse() * c.linear_velocity
		if v.length() > 2.0:
			slide = maxf(slide, rad_to_deg(absf(atan2(v.x, -v.z))))
	return "%.0f deg, slides %.0f, %.0f mph" % [absf(rad_to_deg(angle_difference(yaw, c.heading()))), slide, c.speed / CarCatalog.MPH]


## Standing still there, without feeling it as a crash.
func _set_down(c: Car, w: Vector2, d: Vector2) -> void:
	c.place(w, _yaw(d))
	c._was = Vector3.ZERO
	for wh in c.wheels:
		wh.over = 0.0


func _grip_rules() -> void:
	var gone := Footing.LOUD.keys().filter(func(g): return not Traction.GROUND.has(g))
	_check("every kind of ground has a grip", gone.is_empty(), str(gone))
	var bad := []
	var n := {}
	for kind: String in CarCatalog.ALL:
		var has := {}
		for k in 200:
			var s := CarState.new()
			s.id = "%s/%d" % [kind, k]
			s.kind = kind
			has[s.drive()] = has.get(s.drive(), 0) + 1
		for d: String in has:
			n[d] = n.get(d, 0) + 1
		if has.size() != CarCatalog.drives(kind).size() or not has.keys().all(func(d): return Traction.DRIVES.has(d)):
			bad.append([kind, has])
	_check("every kind has its wheels driven", bad.is_empty(), "%s %s" % [n, bad])
	var ok := true
	for ground: String in Traction.GROUND:
		for tires in 3:
			var worse := 0.0
			for t: Array in [[0, -1.0], [0, 0.0], [0, 1.0], [0, 40.0], [0, 100.0], [1, 100.0], [2, 100.0]]:
				var g := Traction.grip(ground, tires, t[0], t[1])
				ok = ok and g > worse
				worse = g
	_check("better tires hold better on everything", ok)
	ok = true
	for pull: float in [500.0, 3000.0, 9000.0]:
		for hold: Array in [[2000.0, 2000.0, 2000.0, 2000.0], [2000.0, 100.0, 2000.0, 2000.0], [100.0, 100.0, 2000.0, 2000.0]]:
			for drive: String in ["f", "r", "a", "4"]:
				var ax := Traction.along(pull, drive, Traction.takes(hold[0], hold[1], Traction.OPEN), Traction.takes(hold[2], hold[3], Traction.OPEN))
				var l := Traction.across(ax.x, hold[0], hold[1], Traction.OPEN)
				var r := Traction.across(ax.y, hold[2], hold[3], Traction.OPEN)
				ok = ok and absf(l.x + l.y + r.x + r.y - pull) < 0.1 and minf(minf(l.x, l.y), minf(r.x, r.y)) >= 0.0
	_check("what the engine gives is all given to wheels", ok)
	# The real ground around here, and what looking at it costs.
	var here := streamer.to_world(player.global_position)
	var seen := {}
	var t := Time.get_ticks_usec()
	for k in 4000:
		var w := here + Vector2((k % 64) - 32, (k / 64) - 31) * 6.0
		if streamer.has_surface(w):
			var g := Footing.at(streamer, w, streamer.surface_at(w, INF)[0] + 0.5)
			seen[g] = seen.get(g, 0) + 1
	_check("looks at the ground", seen.size() > 2 and seen.keys().all(func(g): return Traction.GROUND.has(g)), "%s, %.1f microseconds each" % [seen, (Time.get_ticks_usec() - t) / 4000.0])


func _parts() -> void:
	cars.no_gift = true
	player.skills.still = false
	await _wait(1.0)
	# How common they are.
	for how: String in ["house", "wreck", "new"]:
		var n := [0, 0, 0]
		var whole := [0.0, 0.0, 0.0]
		var none := 0
		for k in 1500:
			var s := CarState.found("%s%d" % [how, k], CarCatalog.pick(k % 4, fposmod(k * 0.618, 1.0)), k, how)
			none += int(s.finds() == "")
			for p: String in s.parts:
				n[s.made(p)] += 1
				whole[s.made(p)] += maxf(s.parts[p], 0.0)
		var all: float = n[0] + n[1] + n[2]
		_check("%s: cheap, factory, premium" % how, n[2] > 0.05 * all and n[2] < 0.40 * all and n[1] > 0.45 * all, "%.0f %% %.0f %% %.0f %%, left of them %.0f %.0f %.0f, %.0f %% of the cars have nothing premium to take" % [n[0] * 100.0 / all, n[1] * 100.0 / all,
			n[2] * 100.0 / all, whole[0] / maxf(n[0], 1), whole[1] / maxf(n[1], 1), whole[2] / maxf(n[2], 1), none / 15.0])
	# What they do.
	var road := _road(200.0)
	var d: Vector2 = road[1]
	_sweep(road[0], d, road[2])
	for kind: String in ["impaler", "silveradont", "discharger"]:
		var by := []
		for q in 3:
			by.append(await _drive_with(q, road, kind))
			print("AUTOTEST cars %s with %s parts: 0-45 mph %.1f s, stops in %.0f m, turns %.0f deg, tilt %.0f, tank %.1f gal, heard %.2f, lights %.2f" % ([kind, CarState.QUALITY[q]] + by[q]))
		_check(kind + ": better parts drive better", by[0][0] > by[1][0] and by[1][0] > by[2][0] and by[0][1] > by[1][1] and by[1][1] > by[2][1] and by[0][2] < by[1][2] and by[1][2] < by[2][2] and by[2][3] < 25.0
			and by[2][5] < by[1][5] and by[1][5] < by[0][5])
	var a := CarState.found("wear", "impaler", 0, "house")
	var worn := []
	for q in 3:
		a.parts.tire_fl = 100.0
		a.quality.tire_fl = q
		a.wear("tire_fl", 10.0)
		worn.append(100.0 - a.parts.tire_fl)
	_check("wear", worn[0] > worn[1] and worn[1] > worn[2], str(worn))
	# From one car into another beside it: a premium battery, and a tire that is still good.
	var menu: CarMenu = main.car_menu
	var carry: Carry = main.carry
	var o := d.orthogonal()
	var from := _put("impaler", road[0] + d * 30.0, d)
	var to := _put("less_10", road[0] + d * 30.0 + o * 3.6, d)
	_check("two cars", from != null and to != null)
	for t: String in ["screwdriver", "wrench", "lug_wrench", "jack"]:
		carry.take(Items.make(t))
	player.skills.points.mechanics = 30000.0
	for p: String in ["battery", "tire_fl", "head_l"]:
		from.state.quality[p] = CarState.PREMIUM
		from.state.parts[p] = 88.0
		to.state.quality[p] = CarState.CHEAP
		to.state.parts[p] = 31.0
	from.state.charge = 0.8
	to.state.charge = 0.1
	_beside(from)
	await _wait(0.4)
	menu.open(from)
	_check("says what is worth taking", menu._finds.visible and menu._finds.text.contains("battery 88%"), menu._finds.text)
	menu.pick("work")
	for p: String in ["battery", "tire_fl", "head_l"]:
		await _do(p, JOY_BUTTON_A, func(): return not from.state.has(p))
	print("AUTOTEST cars window: %s | %s | %s" % [menu.window._what.text, menu.window._made.text, menu.window._act.text.replace("\n", " / ")])
	await _press(JOY_BUTTON_B)
	await _wait(0.3)
	var had := carry.list.filter(func(it): return it.has("cond")).map(func(it): return "%s %s" % [Items.title(it), Items.note(it)])
	print("AUTOTEST cars taken along: %s, on the ground %d" % [had, main.searcher.stash.laid.count()])
	_beside(to)
	await _wait(0.4)
	menu.open(to)
	menu.pick("work")
	menu.window.picked = menu.window.order.find("battery")
	menu.window.paint()
	print("AUTOTEST cars window: %s | %s | %s | %s" % [menu.window._what.text, menu.window._made.text, menu.window._says.text, menu.window._act.text.replace("\n", " / ")])
	for p: String in ["battery", "tire_fl", "head_l"]:
		var tries := await _do(p, JOY_BUTTON_Y, func(): return to.state.made(p) == CarState.PREMIUM)
		_check("swapped: " + p, tries > 0 and to.state.parts[p] > 60.0, "%d tries, now %s %.0f%%" % [tries, CarState.QUALITY[to.state.made(p)], to.state.parts[p]])
	_check("charge comes along", to.state.charge > 0.7, "%.2f" % to.state.charge)
	var old: Array = main.searcher.stash.laid.near(to.global_position, 6.0).map(func(e): return e[0].it) + carry.list
	_check("the old ones are left", old.filter(func(it): return it.has("cond") and CarState.made_of(it) == CarState.CHEAP).size() == 3, str(old.filter(func(it): return it.has("cond")).map(func(it): return Items.title(it))))
	# Which of several goes in.
	carry.take(Items.make("bulb", {"q": 0, "cond": 100}))
	carry.take(Items.make("bulb", {"q": 1, "cond": 50}))
	menu.window.picked = menu.window.order.find("head_r")
	to.state.parts.head_r = -1.0
	menu.window.which = 0
	menu.window.paint()
	var first := menu.window.chosen("head_r")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	var second := menu.window.chosen("head_r")
	_check("another one with R1", not is_same(first, second) and CarState.worth(first.cond, CarState.made_of(first)) >= CarState.worth(second.cond, CarState.made_of(second)), "%s %s, then %s %s" % [Items.title(first), Items.note(first), Items.title(second), Items.note(second)])
	await _press(JOY_BUTTON_B)
	await _wait(0.3)
	# Saved and brought back, also from a game that knew nothing of this.
	var keep: ThingsKept = main.kept
	var file := keep.file
	keep.file = "user://test_parts.dat"
	keep.save()
	var f := FileAccess.open(keep.file, FileAccess.READ)
	var data: Dictionary = f.get_var()
	f.close()
	var saved: Array = data.cars.filter(func(r): return r.id == to.state.id)
	_check("saved", saved.size() == 1 and int(saved[0].state.quality.battery) == CarState.PREMIUM)
	var before := CarState.found("x", "less_10", 0, "house")
	var older: Dictionary = saved[0].duplicate(true)
	(older.state as Dictionary).erase("quality")
	for name_: String in ThingsKept.CAR:
		if older.state.has(name_):
			before.set(name_, older.state[name_])
	_check("an older game", before.parts.battery == to.state.parts.battery and before.made("battery") in [0, 1, 2] and Items.title({"id": "tire", "class": 1, "cond": 50}) == "Heavy-duty tire", Items.title({"id": "tire", "class": 1, "cond": 50}))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(keep.file))
	keep.file = file


## Behind a truck, looking at its door.
func _behind(c: Car, far := 4.2) -> void:
	player.velocity = Vector3.ZERO
	var door := Car.back_way(c.state.kind)
	var p := c.to_global(door * Vector3(0.0, -door.origin.y, far))
	var g := streamer.surface_at(streamer.to_world(p), INF)
	player.global_position = Vector3(p.x, float(g[0]) + 0.1 if not g.is_empty() else p.y, p.z)
	player.set_look(c.heading() + door.basis.get_euler().y, -0.1)


func _take_away(c: Car) -> void:
	cars.live.erase(c.state.id)
	cars._remove(c.state.id)
	c.queue_free()
	await _wait(0.1)


func _back(only: String) -> void:
	cars.no_gift = true
	for kind: String in CarLoot.CARGO:
		var many := 0
		var most := 0
		var lb := 0.0
		var bad := []
		for k in 60:
			var c := CarState.found("cargo%d" % k, kind, 0, "fleet")
			many += int(c.trunk.size() > 4)
			most = maxi(most, c.trunk.size())
			lb = maxf(lb, Items.weight_of(c.trunk))
			bad.append_array(c.trunk.filter(func(it): return Items.info(it.id).is_empty() or Items.title(it) == "").map(func(it): return it.id))
		_check(kind + " cargo", many > 15 and lb < CarCatalog.ALL[kind].trunk * 0.5 and bad.is_empty(), "%d of 60 have some, up to %d things and %.0f lb %s" % [many, most, lb, bad])
	await _wait(1.0)
	var road := _road(60.0)
	var d: Vector2 = road[1]
	_sweep(road[0], d, road[2])
	for kind: String in CarCatalog.ALL:
		if not CarCatalog.walk_in(kind) or only != "" and not kind in only.split(","):
			continue
		var c := _put(kind, road[0] + d * 30.0, d)
		if c == null:
			_check(kind, false, "no room")
			continue
		_behind(c)
		await _wait(0.3)
		var floor_y := c.hold.position.y
		# Shut: it is a wall.
		await _hold(Vector2(0, -1), 1.6)
		var outside := not c.aboard(player.global_position + Vector3.UP * 0.3)
		player.auto_move = Vector2.ZERO
		_behind(c)
		await _wait(0.2)
		c.open_back(true)
		await _wait(1.2)
		var slope := rad_to_deg(asin(absf(c._ramp.basis.z.y))) if c._ramp != null else -1.0
		_behind(c)
		var deep := -0.7 if CarCatalog.shape(kind).cargo.door == "side" else -1.4
		var t := await _until(func(): return c.from_door(player.global_position).z < deep, Vector2(0, -1), 5.0)
		var up := c.to_local(player.global_position)
		var inside := c.aboard(player.global_position + Vector3.UP * 0.3) and absf(up.y - floor_y) < 0.06
		# To the front, and against the walls.
		player.set_look(c.heading(), 0.0)
		await _hold(Vector2(0, -1), 2.2)
		var front := c.to_local(player.global_position)
		await _hold(Vector2(1, 0), 0.8)
		await _hold(Vector2(-1, 0), 1.0)
		var held := c.aboard(player.global_position + Vector3.UP * 0.3)
		player.auto_move = Vector2.ZERO
		player.global_position = c.to_global(Vector3(0, floor_y + 0.05, c.hold.position.z + c.hold.size.z * 0.5))
		_check(kind + ": shuts", c.why_open() == "", c.why_open())
		c.open_back(false)
		await _wait(1.2)
		player.set_look(c.heading() + PI, 0.0)
		await _hold(Vector2(0, -1), 2.0)
		var kept := c.aboard(player.global_position + Vector3.UP * 0.3) and Car.shut_in(player) == c and c._ramp == null
		player.auto_move = Vector2.ZERO
		_check(kind, outside and inside and held and kept and front.z < c.hold.position.z + 0.6, "door holds %s, up the ramp of %.0f degrees in %.1f s at %s, front %.2f of %.2f, stays in %s, shut in %s" % [outside, slope, t, up, front.z, c.hold.position.z, held, kept])
		# How far down the street is on all sides: the floor may not be in the ground.
		await _take_away(c)


func _base() -> void:
	cars.no_gift = true
	await _wait(1.0)
	var road := _road(100.0)
	var d: Vector2 = road[1]
	_sweep(road[0], d, road[2])
	var menu: CarMenu = main.car_menu
	# A van with a door from the seats to the back.
	var c := _put("upset", road[0] + d * 15.0, d)
	_beside(c)
	await _wait(0.2)
	await _press(JOY_BUTTON_X)
	_check("menu beside it", menu.is_open() and menu.choices.any(func(e): return e[0] == "raise") and not menu.choices.any(func(e): return e[0] == "trunk"), str(menu.choices))
	await _choose("in")
	await _wait(0.3)
	_check("at the wheel", player.vehicle == c)
	await _press(JOY_BUTTON_Y)
	await _wait(1.5)
	await _until(func(): return c.speed > 9.0, Vector2(0, -1), 12.0)
	await _until(func(): return absf(c.speed) < 0.4, Vector2(0, 1), 6.0)
	player.auto_move = Vector2.ZERO
	await _wait(0.5)
	await _press(JOY_BUTTON_B)
	await _choose("back")
	await _wait(0.5)
	_check("from the seat to the back", player.vehicle == null and c.aboard(player.global_position + Vector3.UP * 0.3) and Car.shut_in(player) == c, str(c.to_local(player.global_position)))
	await _press(JOY_BUTTON_X)
	_check("menu in there", menu.is_open() and menu.choices.any(func(e): return e[0] == "in") and menu.choices.any(func(e): return e[0] == "trunk"), str(menu.choices))
	await _choose("raise")
	c.stop_engine()
	await _wait(1.4)
	_check("opened from inside", c.state.open and c._gate.disabled and c._ramp != null and c.state.shows()[1].r == 2.0, str(c.state.shows()[1]))
	# Down the ramp and up again.
	player.set_look(c.heading() + PI, -0.1)
	await _until(func(): return c.to_local(player.global_position).z > c.long * 0.5 + 2.6, Vector2(0, -1), 5.0)
	player.auto_move = Vector2.ZERO
	await _wait(0.2)
	_check("down the ramp", absf(c.to_local(player.global_position).y) < 0.35, str(c.to_local(player.global_position)))
	# Far away it sleeps, open, and is there again when one comes back.
	var id := c.state.id
	var home := player.global_position
	var there := streamer.to_world(home)
	player.global_position = home + Vector3(d.x, 0.0, -d.y) * 30.0 + Vector3.UP
	await _wait(1.0)
	_check("stays real as long as one can look into it", cars.live.has(id))
	player.global_position = home + Vector3(d.x, 0.0, -d.y) * 75.0 + Vector3.UP
	await _wait(1.0)
	_check("sleeps far away", not cars.live.has(id) and cars._open.has(id))
	player.global_position = streamer.to_scene(there, home.y + 0.1)
	await _wait(1.5)
	c = cars.live.get(id)
	_check("open when one comes back", c != null and c.state.open and c._ramp != null and c._gate.disabled)
	if c == null:
		return
	# Kept on the disk.
	var out: Array = main.kept._cars().filter(func(e): return e.id == id)
	_check("saved open", out.size() == 1 and out[0].state.get("open", false))
	# A load is felt, and driving off shuts it.
	var light := c.mass
	for _n in 60:
		c.state.trunk.append(Items.make("battery", {"class": CarCatalog.HEAVY, "cond": 90}))
	c.refresh()
	_check("a load weighs", c.mass > light + 500.0, "%.0f kg, then %.0f" % [light, c.mass])
	player.get_on(c)
	await _wait(1.5)
	_check("shut before it drives", not c.state.open and not c._gate.disabled and c._ramp == null)
	player.get_off()
	await _wait(0.8)
	# Broken in.
	c.settle()
	player.global_position = c.standing_room()
	await _wait(0.2)
	_check("shut in", Car.shut_in(player) == c and c.barrier(c.to_global(Vector3(0, 0, c.long * 0.5 + 0.5))) == "trunk" and c.barrier(c.to_global(Vector3(c.half + 0.5, 0, 0))) == "wall")
	c.give_in()
	await _wait(1.4)
	_check("beaten open", c.gapes() and Car.shut_in(player) == null and c.why_open() != "", c.why_open())
	player.auto_move = Vector2.ZERO


func _zombie(at: Vector3, turn: float) -> ZombieShow:
	var z := ZombieShow.new()
	main.add_child(z)
	z.setup(streamer, "zombie_man")
	z.stand(at, turn)
	return z


func _siege(only := "") -> void:
	cars.no_gift = true
	var crowd: ZombieCrowd = main.crowd
	crowd.live = true
	player.health.safe = true
	await _wait(1.0)
	var road := _road(60.0)
	var d: Vector2 = road[1]
	_sweep(road[0], d, road[2])
	var c := _put(only if only != "" else "u_howl", road[0] + d * 30.0, d)
	var door := Car.back_way(c.state.kind)
	door.origin.y = 0.1
	player.global_position = c.standing_room()
	player.set_look(c.heading() + PI, 0.0)
	c.open_back(true)
	await _wait(1.5)
	# Open: they come up the ramp.
	var all: Array[ZombieShow] = []
	for k in 3:
		var p := c.to_global(door * Vector3((k - 1) * 1.2, 0.0, 6.0 + k))
		all.append(_zombie(p, c.heading()))
	for z in all:
		z.mind.notice()
	var t := await _until(func(): return all.any(func(z): return c.aboard(z.global_position + Vector3.UP * 0.3)), Vector2.ZERO, 25.0)
	_check("they come up the ramp", t < 25.0, "%.1f s, at %s" % [t, all.map(func(z): return c.to_local(z.global_position))])
	for z in all:
		z.queue_free()
	await _wait(0.2)
	# Shut: they bang on it, first in vain.
	c.open_back(false)
	await _wait(1.2)
	all.clear()
	for k in 6:
		var p := c.to_global(door * Vector3((k % 3 - 1) * 0.9, 0.0, 1.2 + k * 0.4) if k < 4 else Vector3((c.half + 1.0) * (1.0 if k == 4 else -1.0), 0.1, 0.0))
		all.append(_zombie(p, c.heading()))
	for z in all:
		z.mind.goal = player.global_position
		z.mind.notice()
	var was: float = c.state.parts.trunk
	await _wait(6.0)
	var bangs := all.filter(func(z): return z.mind.state == ZombieMind.THUMP).size()
	_check("they bang on the truck", bangs >= 2 and not c.state.open and c.state.parts.trunk < was, "%d of them, the door from %.0f to %.0f" % [bangs, was, c.state.parts.trunk])
	_check("nobody gets in", not all.any(func(z): return c.aboard(z.global_position + Vector3.UP * 0.3)), str(all.map(func(z): return c.to_local(z.global_position))))
	var glass := 0
	for w: String in CarState.GLASS:
		glass += int(c.state.has(w))
	c.state.parts.trunk = 3.0
	for z in all:
		z.mind.seen = crowd.time
		z.mind._until = crowd.time + 40.0
	t = await _until(func(): return c.state.open, Vector2.ZERO, 30.0)
	_check("in the end it gives in", c.state.open and c.state.good("trunk") <= 0.0, "%.1f s" % t)
	_check("and the windows are whole", glass == 3, str(glass))
	t = await _until(func(): return all.any(func(z): return c.aboard(z.global_position + Vector3.UP * 0.3)), Vector2.ZERO, 25.0)
	_check("then they come in", t < 25.0, "%.1f s" % t)
	for z in all:
		z.queue_free()


func _house() -> void:
	cars.no_gift = true
	await _wait(1.0)
	var here := streamer.to_world(player.global_position)
	await _until(func(): return cars._to_pose.is_empty(), Vector2.ZERO, 8.0)
	var list := cars.around(here, 700.0).filter(func(r): return r.home != "" and r.basis != null and cars.state_of(r).key_at == "house")
	list.sort_custom(func(a, b): return here.distance_to(a.w) < here.distance_to(b.w))
	_check("cars with the key in a house", not list.is_empty(), str(list.size()))
	var good := 0
	var things := {}
	for r: Dictionary in list.slice(0, 6):
		var bi := int(String(r.home).get_slice("_", 2))
		var k := streamer.tile_of(r.w)
		var plan: Dictionary = streamer._loaded[k].doors[bi]
		var c: Vector2 = plan.c + plan.in * 1.5
		player.velocity = Vector3.ZERO
		player.global_position = streamer.to_scene(Cars.world_of(k, c), plan.floor + 0.2)
		await _until(func(): return not streamer._interiors.get(r.home, {}).get("containers", []).is_empty(), Vector2.ZERO, 90.0)
		var all: Array = streamer._interiors.get(r.home, {}).get("containers", [])
		var found := ""
		for box: Dictionary in all:
			for it: Dictionary in main.searcher.stash.of(box):
				things[it.id] = things.get(it.id, 0) + int(it.get("n", 1))
				if it.id == "car_key" and it.car == r.id:
					found = "%s in the %s" % [box.name, box.get("room", "")]
		print("AUTOTEST cars key of %s: %s (%d containers, %s %s)" % [CarCatalog.title(r.kind, r.look), found if found != "" else "NOT FOUND", all.size(), r.home, plan.kind])
		good += int(found != "")
	_check("keys", good >= mini(list.size(), 6) - 1, "%d" % good)
	print("AUTOTEST cars in these houses: %s" % things)


func _pump() -> void:
	cars.no_gift = true
	await _wait(1.0)
	var here := streamer.to_world(player.global_position)
	var best := {}
	for k: Vector2i in streamer._loaded:
		for p: Dictionary in streamer._loaded[k].get("pumps", []):
			var w := Cars.world_of(k, p.at)
			if best.is_empty() or here.distance_to(w) < here.distance_to(best.w):
				best = {"w": w, "yaw": p.yaw, "station": p.station}
	_check("a pump", not best.is_empty(), str(best))
	if best.is_empty():
		return
	var menu: CarMenu = main.car_menu
	menu.pumps._tanks[best.station] = 40.0
	var e := Vector2(-sin(best.yaw), cos(best.yaw))
	var o := e.orthogonal()
	_sweep(best.w - e * 8.0, e, 16.0)
	var can := Items.make("gas_can", {"fuel": 0.0})
	main.carry.take(can)
	var spot: Vector2 = best.w + o * 1.3
	player.velocity = Vector3.ZERO
	player.global_position = streamer.to_scene(spot, streamer.surface_at(spot, INF)[0] + 0.3)
	await _wait(0.8)
	_check("prompt", main.prompt.text.contains("Fill the gas can"), main.prompt.text)
	await _press(JOY_BUTTON_X)
	await _until(func(): return menu.busy.is_empty(), Vector2.ZERO, 12.0)
	_check("can full", Items.gas(main.carry.can(true)) > 4.9 and absf(menu.pumps._tanks[best.station] - 35.0) < 0.1, "%s, %.1f left" % [main.carry.can(true), menu.pumps._tanks[best.station]])
	var c := _put("fiasco", best.w + o * 2.1, e)
	_check("car at the pump", c != null)
	c.state.fuel = 1.0
	c.state.key_in = false
	player.global_position = c.to_global(Vector3(-c.half - 0.7, 0.4, 1.0))
	await _wait(0.5)
	await _press(JOY_BUTTON_X)
	_check("offered", await _choose("pump"), str(menu.choices))
	await _until(func(): return menu.busy.is_empty(), Vector2.ZERO, 30.0)
	_check("tank full", c.state.fuel > c.state.tank() - 0.2, "%.1f of %.1f, %.1f left" % [c.state.fuel, c.state.tank(), menu.pumps._tanks[best.station]])


func _wild() -> void:
	cars.no_gift = true
	await _wait(1.0)
	var road := _road()
	var d: Vector2 = road[1]
	_sweep(road[0], d, road[2])
	var c := _put("scarokee", road[0] + d * 14.0, d)
	_beside(c)
	# Bullets.
	for shot: Array in [["windshield", Vector3(0.0, lerpf(1.10, 1.64, 0.5), -8.0), Vector3(0, -0.03, 1)], ["win_fl", Vector3(-6.0, 1.36, -0.25), Vector3(1, 0, 0)], ["tire_rr", Vector3(6.0, 0.37, 1.2), Vector3(-1, 0, 0)], ["head_l", Vector3(-0.6, 0.82, -8.0), Vector3(0, 0, 1)]]:
		for _n in 2:
			main.bullets.fire(c.to_global(shot[1]), c.global_basis * (shot[2] as Vector3).normalized() * 250.0, player)
			await _wait(0.2)
		_check("shot at the " + shot[0], c.state.parts[shot[0]] <= 0.0, "%.0f" % c.state.parts[shot[0]])
	# Tipped over, it comes back.
	player.global_position = c.global_position + Vector3.UP
	player.get_on(c)
	c.running = true
	c.global_transform = Transform3D(c.global_basis * Basis(Vector3.BACK, PI), c.global_position + Vector3.UP * 2.0)
	await _wait(6.0)
	_check("back on its wheels", _tilt(c) < 20.0, "%.0f deg" % _tilt(c))
	c.queue_free()
	player.get_off()


# ------------------------------------------------------------------ pictures

func _save(name_: String) -> void:
	RenderingServer.render_loop_enabled = true         # (off while waiting: without a graphics card every frame takes a second)
	for _i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var file := _shot.get_basename() + "_" + name_ + "." + _shot.get_extension()
	var img := get_viewport().get_texture().get_image()
	if file.ends_with(".png"):
		img.save_png(file)
	else:
		img.save_jpg(file, 0.9)
	RenderingServer.render_loop_enabled = false
	print("Saved ", file, "  ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " triangles, ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " draw calls")


## Looks at a place in the world from `off` (east, up, north), and waits until everything is there.
func _look_from(cam: Camera3D, w: Vector2, off: Vector3, up := 0.7) -> void:
	var y: float = streamer.surface_at(w, INF)[0]
	var eye := w + Vector2(off.x, off.z)
	player.velocity = Vector3.ZERO
	player.global_position = streamer.to_scene(eye, y + 1.0)
	for _i in 2:
		await get_tree().process_frame
	while streamer.pending_count() > 0 or not cars._to_pose.is_empty() or not cars._tasks.is_empty():
		await get_tree().process_frame
	main.cover.grow_now()
	streamer.trees.grow_now()
	await _wait(0.4)
	while not cars._tasks.is_empty():
		await get_tree().process_frame
	await _wait(0.4)
	cam.look_at_from_position(streamer.to_scene(eye, y + off.y), streamer.to_scene(w, y + up))
	cam.make_current()


## The car with the most others around it.
func _crowd(how: String, far: float) -> Dictionary:
	var best := {}
	var most := 0
	for id: String in cars.records:
		var r: Dictionary = cars.records[id]
		if r.how != how or r.basis == null:
			continue
		var n := cars.around(r.w, far).filter(func(o): return o.how == how).size()
		if n > most and streamer.has_surface(r.w):
			most = n
			best = r
	return best


func _views(what: PackedStringArray) -> void:
	cars.no_gift = true
	await _until(func(): return cars._to_pose.is_empty() and not cars.records.is_empty(), Vector2.ZERO, 5.0)
	RenderingServer.render_loop_enabled = false
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	for v in what:
		main.crosshair.visible = false
		match v:
			"lot", "drive", "street", "road", "wreck", "new", "shop", "fleet":
				var how: String = {"drive": "house"}.get(v, v)
				var r := _crowd(how, 25.0 if v in ["lot", "drive", "new", "shop", "fleet"] else 60.0)
				if r.is_empty():
					print("none ", v)
					continue
				var f := Vector2(-sin(r.yaw), cos(r.yaw))
				var o := f.orthogonal()
				print(v, " ", streamer.catalog.world_to_lonlat(r.w), " ", r.kind)
				var e := -f * 9.0 + o * 5.0 if v == "drive" else f * 7.0 + o * 5.5
				player.set_flying(true)
				await _look_from(cam, r.w, Vector3(e.x, 2.6, e.y))
				if v == "fleet":
					# It stands at a wall: from where is nothing in between?
					var c := streamer.to_scene(r.w, streamer.surface_at(r.w, INF)[0])
					var free := 0.0
					for k in 16:
						var way := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 16.0)
						var q := PhysicsRayQueryParameters3D.create(c + way * 4.5 + Vector3.UP * 4.2, c + way * 26.0 + Vector3.UP * 4.2, 1)
						q.hit_back_faces = true
						var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
						var far: float = 26.0 if hit.is_empty() else c.distance_to(hit.position)
						far += absf(way.dot(Vector3(-sin(r.yaw), 0, -cos(r.yaw)).rotated(Vector3.UP, 0.8))) * 3.0
						if far > free:
							free = far
							e = Vector2(way.x, -way.z) * 13.0
					await _look_from(cam, r.w, Vector3(e.x, 4.0, e.y))
				await _save(v)
			"cost":
				# How much longer a frame takes with all the cars around.
				var r := _crowd("lot", 60.0)
				var f := Vector2(-sin(r.yaw), cos(r.yaw))
				player.set_flying(true)
				await _look_from(cam, r.w, Vector3(f.x * 7.0, 2.6, f.y * 7.0))
				var now := streamer.to_world(player.global_position)
				var from_ := Time.get_ticks_usec()
				for _i in 10:
					cars._draw_all(now)
				print("cost: %.1f ms to put them in lists, every 10 m" % ((Time.get_ticks_usec() - from_) / 10000.0))
				if DisplayServer.get_name() == "headless":
					continue
				RenderingServer.render_loop_enabled = true
				var took := [0, 0]
				var calls := [0, 0]
				var tris := [0, 0]
				for k in 48:
					var on := k / 4 % 2
					cars.visible = on == 1
					var from := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					if k % 4 > 1:
						took[on] += Time.get_ticks_usec() - from
						calls[on] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
						tris[on] = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
				cars.visible = true
				print("cost: %d cars within %d m; a frame takes %d ms without and %d ms with them, %d and %d draw calls, %d and %d triangles" % [cars.around(r.w, Cars.VIEW).size(), Cars.VIEW,
					took[0] / 12000, took[1] / 12000, calls[0], calls[1], tris[0], tris[1]])
				RenderingServer.render_loop_enabled = false
			"air":
				var r := _crowd("house", 60.0)
				await _look_from(cam, r.w, Vector3(38.0, 34.0, -48.0))
				await _save(v)
			"pump":
				var here := streamer.to_world(player.global_position)
				var w := Vector2.INF
				for k: Vector2i in streamer._loaded:
					for p: Dictionary in streamer._loaded[k].get("pumps", []):
						if Cars.world_of(k, p.at).distance_to(here) < w.distance_to(here) and not String(p.station).begins_with("s"):
							w = Cars.world_of(k, p.at)
				if w == Vector2.INF:
					print("no pump")
					continue
				print("pump ", streamer.catalog.world_to_lonlat(w))
				player.set_flying(true)
				await _look_from(cam, w, Vector3(9.0, 2.4, -13.0), 1.6)
				await _save(v)
			"trucks", "engines", "army":
				# All with a back one can walk into, or all fire engines, or the army's, one behind the other along a road, in two pictures.
				var road := _road(100.0)
				var d: Vector2 = road[1]
				_sweep(road[0], d, road[2])
				await _look_from(cam, road[0] + d * 30.0, Vector3(6, 3, 6))
				var kinds := CarCatalog.ALL.keys().filter(func(k): return CarCatalog.walk_in(k) if v == "trucks" else k in CarCatalog.ARMY or k == "bummer" if v == "army" else String(k).begins_with("fire_"))
				for half: Array in [kinds.slice(0, 5), kinds.slice(5)] if v == "trucks" else [kinds.slice(0, 3 if v == "army" else 2), kinds.slice(3 if v == "army" else 2)]:
					var made := []
					var at := 12.0
					for kind: String in half:
						var long: float = CarCatalog.shape(kind).long
						made.append(_put(kind, road[0] + d * (at + long * 0.5), (-d).rotated(0.16)).state.id)
						at += long + 1.1
					await _look_from(cam, road[0] + d * at * 0.42, Vector3(-d.x * 13.0 + d.y * 10.5, 4.4, -d.y * 13.0 - d.x * 10.5) * (1.0 if v == "trucks" else 0.62), 1.4)
					await _save("%s%d" % [v, int(half.has(kinds[-1]))])
					for id: String in made:             # (far ones may sleep already)
						if is_instance_valid(cars.live.get(id)):
							await _take_away(cars.live[id])
						else:
							cars._remove(id)
			"ramp", "hold", "loft", "door", "hatch", "cab", "cargo", "load":
				var kind: String = _only if _only != "" else {"hold": "u_howl_big", "loft": "u_howl", "ramp": "u_howl", "door": "scamazon", "hatch": "upset", "cab": "u_howl_big", "cargo": "u_howl", "load": "blunder"}[v]
				var road := _road()
				_sweep(road[0], road[1], road[2])
				await _look_from(cam, road[0] + road[1] * 30.0, Vector3(6, 2, 6))
				var c := _put(kind, road[0] + road[1] * 30.0, road[1])
				player.set_flying(false)
				player.set_third_person(false)
				player.camera.make_current()
				if v == "cab":
					player.get_on(c)
					await _wait(0.6)
				else:
					c.open_back(true)
					await _wait(1.4)
					var room := c.hold
					var stand := Vector3(0.5, room.position.y + 0.05, room.position.z + 0.8)
					var turn := PI - 0.12
					if v in ["loft", "hatch"]:
						stand = Vector3(-0.3, room.position.y + 0.05, room.position.z + minf(3.0, room.size.z - 0.5))
						turn = 0.0
					elif v in ["ramp", "door"]:
						stand = Vector3(1.9, 0.1, c.long * 0.5 + 4.6) if CarCatalog.shape(kind).cargo.door != "side" else Vector3(5.2, 0.1, -2.4)
						turn = 0.36 if CarCatalog.shape(kind).cargo.door != "side" else PI * 0.5 + 0.55
					elif v == "cargo":
						stand = Vector3(1.25, 0.1, c.long * 0.5 + 0.9)
						turn = 0.25
					player.global_position = c.to_global(stand)
					player.set_look(c.heading() + turn, 0.10 if v == "loft" else -0.05)
					if v == "cargo":
						await _wait(0.2)
						main.car_menu.open(c)
					await _wait(0.5)
				await _save(v)
				if v == "cargo":
					main.car_menu.stop()
				if player.vehicle != null:
					player.get_off()
				player.camera.clear_current()
				await _take_away(c)
			"spin", "spin_seat":                # the foot down beside the road
				player.set_flying(false)
				var road := _road()
				var side: Vector2 = road[0] + road[1] * 40.0 + (road[1] as Vector2).orthogonal() * 11.0
				await _look_from(cam, side, Vector3(6, 2, 6))
				var c := _put("discharger", side, road[1])
				c.state.driven = "r"
				player.get_on(c)
				c._run(true)
				player.set_third_person(v == "spin")
				player.camera.make_current()
				await _hold(Vector2(0, -1), 1.2)
				await _save(v)
				player.auto_move = Vector2.ZERO
				player.get_off()
			"third", "seat", "menu", "window", "trunk", "work":
				player.set_flying(false)
				var c: Car = null
				for r: Dictionary in cars.records.values():
					if String(r.id).begins_with("put") and cars.live.has(r.id):
						c = cars.live[r.id]
				if c == null:
					var road := _road()
					_sweep(road[0], road[1], road[2])
					await _look_from(cam, road[0] + road[1] * 30.0, Vector3(6, 2, 6))
					c = _put("silveradont", road[0] + road[1] * 14.0, road[1])
				if v in ["third", "seat"]:
					player.get_on(c)
					c.running = true
					c._run(true)
					player.set_third_person(v == "third")
					player.camera.make_current()
					await _hold(Vector2(0, -1), 2.2)
					await _hold(Vector2(-0.25, -0.3), 0.3)
					await _save(v)
					await _hold(Vector2(0, 1), 3.0)
					player.auto_move = Vector2.ZERO
					player.get_off()
				else:
					player.set_third_person(false)
					c.state.parts.tire_fl = 21.0
					c.state.parts.head_r = -1.0
					c.state.quality.merge({"tire_fl": 0, "tire_fr": 0, "battery": 2, "brake_fl": 2, "brake_fr": 2, "muffler": 2, "hood": 1, "susp_fl": 0}, true)
					c.refresh()
					_beside(c)
					if v == "trunk":
						player.global_position = c.to_global(Vector3(-0.9, 0.3, c.long * 0.5 + 1.0))
						player.set_look(c.heading() - 0.5, -0.35)
					player.camera.make_current()
					await _wait(0.4)
					main.car_menu.open(c)
					if v == "trunk":
						main.carry.list = [Items.make("screwdriver"), Items.make("gas_can", {"fuel": 3.4}), CarLoot.key(c.state)]
						main.car_menu.pick("trunk")
					elif v != "menu":
						main.carry.list = [Items.make("lug_wrench"), Items.make("jack"), Items.make("tire", {"class": 1, "q": 2, "cond": 82}), Items.make("tire", {"class": 1, "q": 1, "cond": 96})]
						main.car_menu.pick("work")
						if v == "window":
							main.car_menu.window.picked = main.car_menu.window.order.find("tire_fl")
							main.car_menu.window.paint()
					await _wait(1.2)
					await _save(v)
					main.car_menu.close()
					main.searcher.close()
					await _wait(0.3)


# ------------------------------------------------------------------ where they stand

func _scan(around: int) -> void:
	var c := streamer.tile_of(streamer.to_world(player.global_position))
	var all := 0
	var hows := {}
	var kinds := {}
	var inside := 0                          # of a silo, a tractor, a tent, a stadium
	for j in range(-around, around + 1):
		for i in range(-around, around + 1):
			var k := c + Vector2i(i, j)
			if streamer.catalog.status(k) != MapCatalog.TILE:
				continue
			var src := WorldStreamer._source(streamer.catalog, k)
			if src.is_empty():
				continue
			var from := Time.get_ticks_msec()
			var res := MapTileBuilder.build(src, MapTileBuilder.LOD_NEAR, streamer.assets.shared)
			var whole := Time.get_ticks_msec() - from
			var list: Array = res.get("cars", [])
			var here := {}
			for car: Dictionary in list:
				here[car.how] = here.get(car.how, 0) + 1
				hows[car.how] = hows.get(car.how, 0) + 1
				kinds[car.kind] = kinds.get(car.kind, 0) + 1
				if car.how == "fleet" or car.kind == "bumvee_camper":
					print("   %s at %s" % [car.kind, streamer.catalog.world_to_lonlat(Cars.world_of(k, car.at))])
				for o: Array in _stands_about(res.data):
					if Geometry2D.get_closest_point_to_segment(o[0], car.at - Vector2(sin(car.yaw), cos(car.yaw)) * 1.8, car.at + Vector2(sin(car.yaw), cos(car.yaw)) * 1.8).distance_to(o[0]) < float(o[1]) + 0.7:
						inside += 1
						print("   %s in something at %s" % [car.kind, streamer.catalog.world_to_lonlat(Cars.world_of(k, car.at))])
			for g: Array in CarSpots.grounds_of(res.data):
				for car: Dictionary in list:
					if Geometry2D.is_point_in_polygon(car.at, g[1]):
						inside += 1
						print("   %s on a field or in a stadium at %s" % [car.kind, streamer.catalog.world_to_lonlat(Cars.world_of(k, car.at))])
			all += list.size()
			var drives := (res.data.vec.get("roads", []) as Array).filter(func(r): return r.has("drive")).size()
			var houses := (res.doors as Array).filter(func(p): return not p.is_empty() and p.kind == "house").size()
			print("tile %d_%d: %d cars %s, %d houses, %d new driveways, %d pumps, %d ms" % [k.x, k.y, list.size(), here, houses, drives, res.gas.pumps.size(), whole])
			for p: Dictionary in res.gas.pumps:
				print("   pump of %s at %s" % [p.station, streamer.catalog.world_to_lonlat(Cars.world_of(k, p.at))])
	print("all: %d %s\n%s" % [all, hows, kinds])
	_check("cars there", all > 0)
	_check("none in a silo, a tractor, a tent or a stadium", inside == 0)


## The middle of everything on farms and campgrounds, and how far it reaches at least.
func _stands_about(t: Dictionary) -> Array:
	var out := []
	for f: Dictionary in t.get("farms", []):
		for o: Dictionary in f.get("silos", []) + f.get("props", []):
			out.append([o.p, float(o.r) * 0.6])
	var keep: Dictionary = t.get("camps", {}).get("keep", {})
	for cell: Vector2i in keep:
		for it: Array in keep[cell]:
			out.append([it[0], minf(it[2].x, it[2].y)])
	return out
