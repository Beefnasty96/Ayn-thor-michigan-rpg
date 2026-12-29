class_name BoatChores
extends RefCounted
## What can be done with boats with a motor and their trailers, for CarMenu: the lines of the menu and what they do.

var menu: CarMenu
var trailers: Trailers


## [lines, note] for a boat or a trailer. See CarMenu.offers().
func offers(v: Vehicle) -> Array:
	return _trailer(v) if v is Trailer else _boat(v)


func _boat(b: MotorBoat) -> Array:
	var s := b.state
	var list := []
	var note := ""
	var p := menu.player
	var steers := b.rider == p
	if b.trailer != null:
		note = "On a trailer."
	elif s.bilge > 0.1:
		note = "Water in the boat: %d%%." % roundi(s.bilge * 100.0)
	if steers:
		if b.running:
			list.append(["engine", "Turn the engine off"])
		elif s.key_in or s.wired or menu.carry.key_for(s.id):
			list.append(["engine", "Pull the starter cord" if s.info().get("pull", false) else "Start the engine"])
		else:
			note = "You have no key. %s" % ("It may be somewhere in the house." if s.key_at == "house" else "Look in the compartments.")
			list.append(["hotwire", "Hotwire it   %d%%" % roundi(CarState.chance(menu.level(), CarMenu.HOTWIRE_LEVEL) * 100.0)])
	elif b.can_board():
		list.append(["in", "Take the wheel" if s.info().has("wheel") else "Take the tiller"])
		if not b.aboard(p.global_position):
			list.append(["board", "Climb in"])
	elif b.trailer == null:
		note = "It lies on the ground. " + ("Pull it to the water by its rope." if float(b.s.mass) < Trailer.LIGHT else "It takes a trailer to move it.")
	if not b.can_board() and b.trailer == null and _off(b) != Vector2.INF:
		note = "It has run aground."
		list.append(["shove", "Push it off into the water"])
	if s.bilge > 0.03:
		list.append(["bail", "Bail out the water"])
	list.append(["hold", "Look in the compartments"])
	if b.trailer == null:
		var t := _trailer_for(b)
		if t != null:
			list.append(["winch", "Get it on the trailer"])
	list.append(["work", "Mechanics"])
	if menu.pumps != null and s.fuel < s.tank() - 0.1 and not menu.pumps.near(b.global_position, b.half + 4.5).is_empty():
		list.append(["pump", "Fill up at the pump"])
	if s.fuel < s.tank() - 0.1 and not menu.carry.can(true).is_empty():
		list.append(["pour", "Pour in gas from the can"])
	if s.fuel > 0.05 and not menu.carry.can(false).is_empty():
		list.append(["siphon", "Siphon the gas out"])
	if s.parts.has("light"):
		list.append(["lights", "Lights off" if b.lights else "Lights on"])
	if not steers and b.trailer == null and not b.aboard(p.global_position):
		list.append(["rope", "Take its rope"])
	if steers:
		list.append(["out", "Get up"])
	return [list, note]


## Where a boat that lies on the edge of the water would float again, straight ahead or back, or Vector2.INF.
static func _off(b: MotorBoat) -> Vector2:
	var here := b.streamer.to_world(b.global_position)
	var f := Vector2(-sin(b.heading()), cos(b.heading()))
	for k in range(1, 11):
		for way: float in [-1.0, 1.0]:
			var p := here + f * way * k * 0.5
			if [-0.42, 0.0, 0.42].all(func(e):
				var w := b.streamer.water_at(p + f * b.long * e)
				return not w.is_empty() and w[0] - b.streamer.height_at(p + f * b.long * e) > float(b.s.draft) + 0.04):
				return p
	return Vector2.INF


## The trailer near by that takes this boat, or null.
func _trailer_for(b: MotorBoat) -> Trailer:
	for t: Trailer in trailers.live.values():
		if t.boat_near() == b:
			return t
	return null


func _trailer(t: Trailer) -> Array:
	var list := []
	var note := ""
	if t.busy():
		return [[["shut_menu", "Wait"]], "The boat is still moving."]
	list.append_array(_hitches(t))
	if t.boat != null:
		list.append(["launch", "Let the boat into the water"])
		list.append(["boat", "Look at the boat"])
	elif t.boat_near() != null:
		list.append(["load", "Winch the %s on" % _short(t.boat_near().title)])
	if t.tug == null:
		note = "Back a car up to its front end to hitch it." if t.ball_near().is_empty() else ""
	if list.is_empty():
		list.append(["shut_menu", "Leave it"])
	return [list, note]


static func _short(title: String) -> String:
	return " ".join(title.split(" ").slice(-2))


func _hitches(t: Trailer) -> Array:
	if t.tug != null:
		return [["unhitch", "Unhitch the trailer"]]
	var ball := t.ball_near()
	return [] if ball.is_empty() else [["hitch", "Hitch it to the %s" % _short(ball[0].title.get_slice(" (", 0))]]


## What a car's own menu has besides, when there is a trailer behind it.
func behind(c: Car) -> Array:
	var t := _behind(c)
	if t == null or t.busy():
		return []
	var out := []
	if t.tug == null:
		out.append(["hitch", "Hitch the trailer"])
		return out
	if t.boat != null:
		out.append(["launch", "Let the boat into the water"])
	elif t.boat_near() != null:
		out.append(["load", "Winch the boat on the trailer"])
	out.append(["unhitch", "Unhitch the trailer"])
	return out


func _behind(v: Vehicle) -> Trailer:
	if v.tow != null:
		return v.tow as Trailer
	for t: Trailer in trailers.live.values():
		if t.tug == null:
			var ball := t.ball_near()
			if not ball.is_empty() and ball[0] == v:
				return t
	return null


## Does it, if it is one of ours. The menu is closed already.
func pick(v: Vehicle, what: String) -> bool:
	var t: Trailer = v as Trailer if v is Trailer else _behind(v) if v is Car else null
	var b := v as MotorBoat
	match what:
		"shut_menu":
			pass
		"hitch":
			var ball := t.ball_near() if t != null else []
			if ball.is_empty():
				menu.say("Get the car closer, with its back to the trailer.")
				return true
			var why := t.too_heavy(ball[0])
			if why != "":
				menu.say(why)
				return true
			menu._work(v, "Hitching the trailer", 2.5, func():
				if is_instance_valid(ball[0]) and t.tug == null:
					t.hitch(ball[0])
					menu.say("Hitched. The boat goes where you go." if t.boat != null else "Hitched."), Callable(), "ratchet")
		"unhitch":
			if t.linear_velocity.length() > 1.0:
				menu.say("Stop first.")
			else:
				menu._work(v, "Unhitching", 2.0, func(): t.unhitch(); menu.say("It stands on its own wheel now."), Callable(), "ratchet")
		"launch":
			var why := t.why_not_launch()
			if why != "":
				menu.say(why)
			else:
				t.launch()
		"load", "winch":
			if b != null:
				t = _trailer_for(b)
			var on := t.boat_near() if t != null else null
			if on == null:
				return true
			var why := t.why_not_load(on)
			if why != "":
				menu.say(why)
				return true
			if on.rider == null:
				menu.player.exert(5.0, 6.0, 4.0)
			t.winch(on)
		"boat":
			menu.open(t.boat)
		"board":
			menu.player.global_position = b.to_global(Vector3(b.s.stand[0], float(b.s.floor) + 0.08, b.s.stand[1]))
			menu.player.velocity = Vector3.ZERO
			b.settle()
			b.freeze = true
		"shove":
			var heavy := b.mass / 1000.0
			menu.player.exert(8.0 + 8.0 * heavy, 10.0, 4.0)
			menu._work(b, "Pushing the boat off", 3.0 + 5.0 * heavy, func():
				var to := _off(b)
				if to != Vector2.INF:
					if b.rider is Player:
						(b.rider as Player).get_off()
					b.place(to, b.heading())
					b.touched = true
					menu.say("It floats again."), Callable(), "")
		"rope":
			if b.afloat < 0.15 and float(b.s.mass) > Trailer.LIGHT:
				menu.say("Too heavy to drag over land. It takes a trailer.")
			else:
				menu.player.haul(b)
		"bail":
			var step := func(dt: float) -> bool:
				b.state.bilge = maxf(b.state.bilge - dt * 0.055, 0.0)
				return b.state.bilge > 0.0
			menu.player.exert(4.0, 4.0, 4.0)
			menu._work(b, "Bailing out the water", b.state.bilge / 0.055, func(): b.refresh(), step, "pour")
		"hold":
			menu.car = b
			menu._in_trunk = true
			menu._search("Compartments of the %s" % _short(b.title), b.state.room(), "trunk", b.state.trunk)
		_:
			return false
	return true
