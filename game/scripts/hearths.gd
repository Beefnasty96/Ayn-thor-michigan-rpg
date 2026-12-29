class_name Hearths
extends Node3D
## Everything that burns or runs: the stoves in kitchens, camp stoves and campfires somebody put down, the fire rings of campgrounds, and
## generators. What stands on their burners gets hot (Cooking), gas and wood run out, a running generator gives power to all stoves
## around it, and is heard. Each has a state, a dictionary that is kept with the game:
##   {"kind": see Cooking.KINDS, or "gen", "on": [is this burner on, ...], "pots": [the pot on each, or {}],
##    "tank": the bottle of gas on a camp stove, "wood": seconds a fire has left, "lit", "burnt",
##    "oven", "oven_t": degrees Celsius, "oven_key": the container that is its oven,
##    "id", "size", "k", "at": which piece of furniture it is, and where in which tile, "light": as Laid has it,
##    "gas": gallons, "run", "load": watts}
## A camp stove or a campfire is an item and has it in "heat". All others are in `states`: a piece of furniture by the key of its building
## and its own (Props.piece_key), or by its name once somebody moved it; a fire ring by that of its campsite.

const EVERY := 0.5                   ## seconds between two looks at the heat
const LOOK := 0.3                    ## ... and at what there is to see
const SEEN := 45.0                   ## meters
const HEARD := 14.0                  ## so close somebody is told what happens in a pot
const ITEMS := {"coalman_stove": "coalman", "jet_stove": "jet", "campfire": "fire"}
const RINGS := ["ring", "ring_fresh", "campfire"]
const NAMES := {"gen_small": "Small generator", "gen_mid": "Generator", "gen_big": "Big generator", "bk_generator": "Bunker generator"}
const TANK := 0.16                   ## half as wide as a big tank of gas
const POISON := 100.0                ## seconds beside a generator in a house until it gets dangerous

var world: WorldStreamer
var player: Player
var stash: Stash
var main: Node
var states := {}
var shown := []                      ## those around the player: see _all()
var fumes := 0.0                     ## what the player has breathed in of a generator, 1 is deadly
var _nodes := {}                     ## key -> {"node", "sig", "flames", "steam"}
var _tick := 0.0
var _look := 0.0
var _noise := 0.0
var _said := {}
var _time := 0.0


func setup(main_: Node, stash_: Stash) -> void:
	main = main_
	stash = stash_
	world = stash.world
	player = stash.carry.player
	stash.hearths = self


func _process(delta: float) -> void:
	if world == null:
		return
	_time += delta
	_look -= delta
	if _look <= 0.0:
		look()
	_tick += delta
	if _tick >= EVERY:
		pass_time(_tick)
		_tick = 0.0
	for key: String in _nodes:
		var n: Dictionary = _nodes[key]
		for q in n.flames.size():
			if is_instance_valid(n.flames[q]):
				var t: float = _time * (9.0 + q) + q * 2.1
				(n.flames[q] as Node3D).scale = Vector3(1.0 + 0.10 * sin(t * 0.7), 1.0 + 0.22 * sin(t) + 0.10 * sin(t * 2.3), 1.0 + 0.10 * cos(t * 0.8))


# ------------------------------------------------------------------ which there are

## From a place in a tile to the scene.
func _tile(k: Vector2i) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(k.x * WorldStreamer.TILE - world.origin.x, 0.0, world.origin.y - (k.y + 1) * WorldStreamer.TILE))


## All there are: [{"key", "s": the state, "at": where in the scene (camp stoves and fires: the middle of the foot, furniture: its left back corner),
## "n": what it is called, "light", "over": the node it belongs to or null, "local": where in that, "r": as Laid has it, or {}}, ...]
func _all() -> Array:
	var out := []
	var laid := stash.laid
	for k: Vector2i in laid.list:
		var over: Node3D = world._loaded[k].node if world.is_loaded(k) else null
		for r: Dictionary in laid.list[k]:
			_add_laid(out, r, _tile(k), over)
	for car: String in laid.riding:
		var frame: Variant = laid.frame_of(car)
		if frame != null:
			for r: Dictionary in laid.load_of(car):
				_add_laid(out, r, frame, laid.riding[car])
	for key: String in states:
		var s: Dictionary = states[key]
		if not s.has("moved"):
			out.append({"key": key, "s": s, "at": _tile(s.k) * (s.at as Transform3D), "n": _name(s), "light": s.light, "over": world._loaded[s.k].node if world.is_loaded(s.k) else null, "local": s.at, "r": {}})
	return out


func _add_laid(out: Array, r: Dictionary, frame: Transform3D, over: Node3D) -> void:
	var it: Dictionary = r.it
	if it.has("heat"):
		if not it.heat.has("name"):
			it.heat["name"] = stash._name()
		out.append({"key": it.heat.name, "s": it.heat, "at": frame * (r.at as Transform3D), "n": Items.title(it), "light": r.light, "over": over, "local": r.at, "r": r})
	elif it.has("made") and states.has(it.f):
		var local: Transform3D = (r.at as Transform3D) * ItemLooks.foot_of(it.made)
		out.append({"key": it.f, "s": states[it.f], "at": frame * local, "n": _name(states[it.f]), "light": r.light, "over": over, "local": local, "r": r})


## The thing itself, for Stars: a camp stove is an item, furniture has its stars in its state.
static func made(h: Dictionary) -> Dictionary:
	return h.r.it if not h.r.is_empty() and h.r.it.has("heat") else h.s


static func _name(s: Dictionary) -> String:
	return NAMES[s.id] if s.kind == "gen" else "Fire ring" if s.kind == "fire" else String(Cooking.KINDS[s.kind].n)


## One of them again, or {}.
func by_key(key: String) -> Dictionary:
	for h: Dictionary in _all():
		if h.key == key:
			return h
	return {}


## Where pots stand on it, from "at".
static func spots(s: Dictionary) -> Array:
	if s.has("spots"):
		return s.spots
	if Cooking.KINDS[s.kind].has("spots"):
		return Cooking.KINDS[s.kind].spots
	var size: Vector3 = s.size
	var y := size.y + (0.034 if s.kind == "gas" else 0.003)
	return [Vector2(0.28, 0.32), Vector2(0.72, 0.32), Vector2(0.28, 0.73), Vector2(0.72, 0.73)].map(func(p): return Vector3(size.x * p.x, y, lerpf(0.09, size.z - 0.05, p.y)))


static func _new(kind: String) -> Dictionary:
	var n: int = Cooking.KINDS[kind].names.size()
	var s := {"kind": kind, "on": [], "pots": []}
	for _k in n:
		s.on.append(false)
		s.pots.append({})
	return s


## What a camp stove is like when it is found: some have a bottle of gas on them. v: which one of its kind.
static func fresh(id: String, v: int) -> Dictionary:
	var s := _new(ITEMS[id])
	s["tank"] = {}
	if id == "campfire":
		s.erase("tank")
		s["wood"] = Cooking.WOOD_LASTS
		s["lit"] = false
		return s
	if posmod(v, 3) != 0:
		s.tank = {"id": "camp_stove_gas" if id == "coalman_stove" else "butane_can", "full": 0.35 + 0.08 * posmod(v, 8)}
	if id == "jet_stove":
		s.pots[0] = {"id": "jet_cup", "heats": true}
	return s


# ------------------------------------------------------------------ what somebody looks at

## What of these is meant: {"n": its name, "verb", and what get() needs}, or {}. target and piece: see Searcher.
func meant(target: Dictionary, piece: Dictionary, eye: Vector3, dir: Vector3) -> Dictionary:
	if target.has("laid"):
		var r: Dictionary = target.laid
		if r.has("burner"):
			return {"key": r.burner[0], "verb": "Cook"}
		if r.it.has("heat"):
			return {"r": r, "verb": "Cook"}
		if r.it.id == "firewood" and r.light == "out" and not r.has("car"):
			return {"wood": r, "verb": "Build a campfire"}
		return {}
	if target.has("thing"):
		# A pot that always stood on this stove.
		var t: Dictionary = target.thing
		var props: Props = (t.props as WeakRef).get_ref()
		if props == null or not t.has("of") or not Cooking.is_pot(t.id) or String(FurnitureCatalog.design(props.made[t.of].d).k) != "stove":
			return {}
		if piece.is_empty():
			piece = _piece_of(props, int(t.of), target.house)
	if not piece.is_empty():
		var made: Dictionary = piece.laid.it.made if piece.has("laid") else (piece.props as Props).made[piece.piece]
		if String(FurnitureCatalog.design(made.d).k) == "stove":
			return {"piece": piece, "verb": "Cook"}
		return {"piece": piece, "verb": "Use the generator"} if Cooking.GENERATORS.has(made.d) else {}
	if target.is_empty():
		var ring := _ring(eye, dir)
		if not ring.is_empty():
			return {"ring": ring, "verb": "Use the fire ring" if not states.has(ring.key) or not states[ring.key].lit else "Cook"}
	return {}


## The same as WorldStreamer.furniture_at() gives, for a piece whose thing is looked at.
func _piece_of(props: Props, n: int, house: String) -> Dictionary:
	for k: Vector2i in stash.laid.list:
		for r: Dictionary in stash.laid.list[k]:
			if r.get("props") == props:
				return {"laid": r}
	for all: Dictionary in [world._interiors, world.under.rooms, world.farms.near()]:
		if all.has(house) and all[house].has("props") and (all[house].props as Array).has(props):
			return {"props": props, "piece": n, "house": house, "home": all[house]}
	return {}


## The fire ring of a campsite somebody looks at.
func _ring(eye: Vector3, dir: Vector3) -> Dictionary:
	var k := world.tile_of(world.to_world(eye))
	if not world.is_loaded(k) or (world._loaded[k].camps as Dictionary).is_empty():
		return {}
	var cells: Dictionary = world._loaded[k].camps.cells
	var from := world.to_tile(k, eye)
	var c := Vector2i((Vector2(from.x, from.z) / Campgrounds.CELL).floor())
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for e: Dictionary in cells.get(c + Vector2i(dx, dy), []):
				var it: Campgrounds.Item = e.item
				if not it.name in RINGS or it.at.origin.distance_squared_to(from) > 9.0:
					continue
				var back := it.at.affine_inverse()
				var r := 0.55 if it.name != "campfire" else 1.0
				var box := AABB(Vector3(-r, -0.1, -r), Vector3(r * 2.0, 0.55, r * 2.0))
				if box.has_point(back * from) or box.intersects_segment(back * from, back * (from + dir * 2.9)) != null:
					return {"key": "camp/%d_%d/%s" % [k.x, k.y, it.id], "name": it.name, "k": k, "at": it.at}
	return {}


## The one that is meant, made real if nobody used it before.
func of(m: Dictionary) -> Dictionary:
	var key := ""
	if m.has("key"):
		key = m.key
	elif m.has("r"):
		if not m.r.it.heat.has("name"):
			m.r.it.heat["name"] = stash._name()
		key = m.r.it.heat.name
	elif m.has("ring"):
		key = m.ring.key
		if not states.has(key):
			var s := _new("fire")
			var big: bool = m.ring.name == "campfire"
			s.merge({"id": m.ring.name, "k": m.ring.k, "at": m.ring.at, "light": "out", "lit": false, "wood": Cooking.WOOD_LASTS if m.ring.name == "ring_fresh" else 0.0,
				"spots": [Vector3(-0.12, 0.342, -0.2), Vector3(0.12, 0.342, -0.2)] if m.ring.name == "ring" else [Vector3(-0.15, 0.345, 0.0), Vector3(0.15, 0.345, 0.0)], "grate": m.ring.name != "ring", "big": big})
			states[key] = s
	elif m.has("piece"):
		key = _of_piece(m.piece)
	look()
	return by_key(key)


func _of_piece(hit: Dictionary) -> String:
	var moved := hit.has("laid")
	var made: Dictionary = hit.laid.it.made if moved else (hit.props as Props).made[hit.piece]
	var key: String = hit.laid.it.f if moved else "%s/%s" % [hit.house, Props.piece_key(made)]
	if states.has(key):
		return key
	var d := FurnitureCatalog.design(made.d)
	var s := {}
	if Cooking.GENERATORS.has(made.d):
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(key + "/gas")
		s = {"kind": "gen", "gas": snappedf(float(Cooking.GENERATORS[made.d][1]) * maxf(dice.randf_range(-0.25, 0.65), 0.0), 0.05), "run": false, "load": 0.0}
	else:
		s = _new("gas" if d.get("gas", false) else "electric")
		s.merge({"oven": false, "oven_t": Cooking.ROOM, "oven_key": ""})
	s.merge({"id": made.d, "size": made.s, "q": Stars.of(hit.laid.it) if moved else Stash.stars_of_piece(hit.house, made)})
	if moved and (hit.laid.it as Dictionary).has("cond"):
		s["cond"] = hit.laid.it.cond
	if moved:
		s["moved"] = true
		if s.has("oven"):
			s.oven_key = "%s/0" % key
	else:
		var there: Transform3D = (hit.home.node as Node3D).global_transform * (made.at as Transform3D)
		var k: Vector2i = hit.home.k
		s.merge({"k": k, "at": _tile(k).affine_inverse() * there, "light": stash.laid.light_at(there * Vector3((made.s as Vector3).x * 0.5, 0.2, (made.s as Vector3).z + 0.3)).light})
		if s.has("oven"):
			for c: Dictionary in stash._containers_of(hit):
				s.oven_key = c.key
				stash.of(c)
	states[key] = s
	if s.kind != "gen":
		_real_pots(hit, s, made, key)
	return key


## The pots that always stood on this stove can be used now.
func _real_pots(hit: Dictionary, s: Dictionary, made: Dictionary, key: String) -> void:
	var props: Props = hit.laid.get("props") if hit.has("laid") else hit.props
	if props == null:
		return
	var n: int = 0 if hit.has("laid") else int(hit.piece)
	var back := Transform3D.IDENTITY if hit.has("laid") else (made.at as Transform3D).affine_inverse()
	var places := spots(s)
	for t in props.things.duplicate():
		if int(t.get("of", -1)) != n or not Cooking.is_pot(t.id):
			continue
		var at: Vector3 = back * ((t.at as Transform3D) * (t.box as AABB).get_center())
		at.y = (places[0] as Vector3).y
		var best := -1
		for q in places.size():
			if s.pots[q].is_empty() and (best < 0 or at.distance_squared_to(places[q]) < at.distance_squared_to(places[best])):
				best = q
		if best < 0 or at.distance_to(places[best]) > 0.3:
			continue
		var pot := stash.take_thing(t, key if hit.has("laid") else String(hit.house))
		if not pot.is_empty():
			pot["heats"] = true
			s.pots[best] = pot


# ------------------------------------------------------------------ pots on burners

## For Laid.near(): the pots on the burners around as things that lie there.
func pots_near(at: Vector3, within: float) -> Array:
	var out := []
	for h: Dictionary in shown:
		var s: Dictionary = h.s
		if not s.has("pots") or (h.at as Transform3D).origin.distance_to(at) > within + 3.0:
			continue
		var places := spots(s)
		for q in s.pots.size():
			var pot: Dictionary = s.pots[q]
			if pot.is_empty():
				continue
			var there: Transform3D = (h.at as Transform3D) * _stand(places[q], pot)
			var box: AABB = ItemLooks.of(pot).box
			var p := there.affine_inverse() * at
			if p.distance_to(p.clamp(box.position, box.end)) < within:
				out.append([{"it": pot, "at": there, "light": h.light, "lit": 1.0, "burner": [h.key, q]}, there])
	return out


static func _stand(spot: Vector3, pot: Dictionary) -> Transform3D:
	# (The handle to the right and a little to the front.)
	return Transform3D(Basis(Vector3.UP, -0.75 if ItemKinds.COOKWARE.has(pot.id) else 0.0), spot).translated_local(-(ItemLooks.of(pot).get("mid", Vector3.ZERO) as Vector3))


## Takes the pot off the burner. r: from pots_near().
func lift_pot(r: Dictionary) -> Dictionary:
	var h := by_key(r.burner[0])
	if h.is_empty() or not is_same(h.s.pots[r.burner[1]], r.it):
		return {}
	return take_pot(h, r.burner[1])


func take_pot(h: Dictionary, n: int) -> Dictionary:
	var pot: Dictionary = h.s.pots[n]
	h.s.pots[n] = {}
	pot.erase("heats")
	look()
	return pot


func put_pot(h: Dictionary, n: int, pot: Dictionary) -> void:
	pot["heats"] = true
	h.s.pots[n] = pot
	look()


## The free burner at a place in the scene, for Placer: [hearth, number], or [].
func burner_at(p: Vector3, pot: Dictionary) -> Array:
	if not Cooking.is_pot(pot.id):
		return []
	for h: Dictionary in shown:
		if not h.s.has("pots") or not Cooking.fits(h.s.kind, pot):
			continue
		var places := spots(h.s)
		for q in places.size():
			var there: Vector3 = (h.at as Transform3D) * (places[q] as Vector3)
			if h.s.pots[q].is_empty() and Vector2(there.x - p.x, there.z - p.z).length() < 0.13 and absf(there.y - p.y) < 0.20:
				return [h, q]
	return []


## Somebody takes a camp stove up: it goes out, what stands on it stays here. car: it stood in this one, or on this boat.
func fold(it: Dictionary, there: Transform3D, car := "") -> void:
	var s: Dictionary = it.heat
	for q in s.on.size():
		s.on[q] = false
		var pot: Dictionary = s.pots[q]
		if pot.is_empty() or (it.id == "jet_stove" and pot.id == "jet_cup" and Cooking.empty(pot)):
			continue
		s.pots[q] = {}
		pot.erase("heats")
		_leave(pot, there * Transform3D(Basis.IDENTITY, Vector3(spots(s)[q].x, 0.0, 0.0)), car)
	if not (s.get("tank", {}) as Dictionary).is_empty() and s.tank.id == "propane_tank":
		var tank: Dictionary = s.tank
		s.tank = {}
		_leave(tank, _beside(there, car), car)


func _leave(it: Dictionary, where: Transform3D, car: String) -> void:
	if stash.laid.put(it, where, car).is_empty():
		stash.laid.drop(it, player.global_position, player.rotation.y)


## A piece of furniture is taken up: it is off now, and called something else ("" for a piece nobody moved before: `was`).
func moved(was: String, now: String) -> void:
	if not states.has(was):
		return
	var s: Dictionary = states[was]
	off(s)
	if was == now:
		return
	states.erase(was)
	for part: String in ["k", "at", "light"]:
		s.erase(part)
	s["moved"] = true
	if s.has("oven"):
		s.oven_key = "%s/0" % now
	states[now] = s


static func off(s: Dictionary) -> void:
	for q in s.get("on", []).size():
		s.on[q] = false
	if s.has("oven"):
		s.oven = false
	if s.has("run"):
		s.run = false


# ------------------------------------------------------------------ on and off

## Turns a burner on (n) or the oven (-1). Says why not, or "".
func turn_on(h: Dictionary, n: int) -> String:
	var s: Dictionary = h.s
	var k: Dictionary = Cooking.KINDS[s.kind]
	if k.has("draws"):
		var why := _no_power(h, float(k.draws) if n >= 0 else float(k.oven))
		if why != "":
			return why
	elif k.has("fuel"):
		if (s.tank as Dictionary).is_empty():
			return "It needs %s." % ("a propane cylinder or tank" if s.kind == "coalman" else "a butane canister")
		if Cooking.full(s.tank) <= 0.0:
			return "The gas is all gone. It needs a full one."
	if n >= 0:
		s.on[n] = true
	else:
		s.oven = true
	_sound("igniter" if s.kind != "electric" else "lamp", h, -10.0)
	_share_power()
	look()
	return ""


func turn_off(h: Dictionary, n: int) -> void:
	if n >= 0:
		h.s.on[n] = false
	else:
		h.s.oven = false
	_sound("lamp", h, -14.0)
	_share_power()
	look()


## Lights a fire. Says why not, or "".
func light(h: Dictionary) -> String:
	if float(h.s.wood) <= 0.0:
		return "There is no wood in it."
	if not Lighters.strike(stash.carry):
		return "You need a lighter, matches or a fire steel to light it."
	h.s.lit = true
	h.s["burnt"] = true
	_sound("igniter", h, -8.0)
	_again(h)
	return ""


func put_out(h: Dictionary) -> void:
	h.s.lit = false
	_sound("hiss_out", h, -8.0)
	_again(h)


## q: how good the wood is (Stars).
func add_wood(h: Dictionary, q := Stars.MID) -> void:
	h.s.wood = float(h.s.wood) + Cooking.WOOD_LASTS * float(WOOD[q])
	if not h.s.lit:
		h.s["burnt"] = false
	_again(h)


## A campfire of this bundle of wood, as an item.
static func campfire(wood: Dictionary) -> Dictionary:
	var it := Items.make("campfire", {"q": Stars.of(wood)})
	it.heat.wood = Cooking.WOOD_LASTS * Stars.by(wood, WOOD)
	return it


## A bundle of firewood that lies on the ground becomes a campfire. Returns it.
func build(r: Dictionary) -> Dictionary:
	var at := stash.laid.place_of(r)
	stash.laid.take(r)
	var fire := stash.laid.put(campfire(r.it), at)
	if fire.is_empty():
		return {}
	_sound("chop", {"at": at}, -16.0)
	look()
	return of({"r": fire})


## Its model has changed.
func _again(h: Dictionary) -> void:
	if not h.r.is_empty() and not h.r.it.has("made"):
		stash.laid.again(h.r)
	look()


# ------------------------------------------------------------------ power

static func draws(s: Dictionary) -> float:
	var k: Dictionary = Cooking.KINDS.get(s.kind, {})
	if not k.has("draws"):
		return 0.0
	return float(k.draws) * s.on.count(true) + (float(k.oven) if s.oven else 0.0)


## The running generators whose cords reach a place, the nearest first.
static func _running(list: Array, at: Vector3) -> Array:
	var out := list.filter(func(g): return g.s.kind == "gen" and g.s.run and (g.at as Transform3D).origin.distance_to(at) < Cooking.REACH)
	out.sort_custom(func(a, b): return (a.at as Transform3D).origin.distance_squared_to(at) < (b.at as Transform3D).origin.distance_squared_to(at))
	return out


## Is there power for so many watts more at this stove? Says why not, or "".
func _no_power(h: Dictionary, more: float) -> String:
	var list := _running(_all(), (h.at as Transform3D).origin)
	if list.is_empty():
		return "There is no power. It needs a running generator within 80 feet."
	_share_power()
	var room := 0.0
	for g: Dictionary in list:
		room = maxf(room, float(Cooking.GENERATORS[g.s.id][0]) - float(g.s.load) + (draws(h.s) if h.s.get("from", "") == g.key else 0.0))
	if room < draws(h.s) + more:
		return "That is too much for the generator: it needs %s watts more." % comma(draws(h.s) + more - room)
	return ""


## The most watts one generator still has to spare for something at a place, or -1 if no cord gets there.
func spare(at: Vector3) -> float:
	var list := _running(_all(), at)
	if list.is_empty():
		return -1.0
	_share_power()
	return list.reduce(func(most, g): return maxf(most, float(Cooking.GENERATORS[g.s.id][0]) - float(g.s.load)), 0.0)


static func comma(x: float) -> String:
	var n := roundi(x)
	return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)


## Which stove gets its power from which generator. Those that get none are off.
func _share_power(list := _all()) -> void:
	for g: Dictionary in list:
		if g.s.kind == "gen":
			g.s.load = 0.0
	for h: Dictionary in list:
		var need := draws(h.s)
		if need <= 0.0:
			continue
		var given := false
		for g: Dictionary in _running(list, (h.at as Transform3D).origin):
			if float(g.s.load) + need <= float(Cooking.GENERATORS[g.s.id][0]) + 0.5:
				g.s.load += need
				h.s["from"] = g.key
				given = true
				break
		if not given:
			off(h.s)
			tell(h, "The power is gone: the %s is off" % String(h.n).to_lower())


## What a generator powers: [names].
func powers(g: Dictionary) -> Array:
	return _all().filter(func(h): return draws(h.s) > 0.0 and h.s.get("from", "") == g.key).map(func(h): return h.n)


func start(g: Dictionary) -> String:
	if float(g.s.gas) <= 0.0:
		return "There is no gas in it."
	g.s.run = true
	_noise = 0.0
	look()
	return ""


func stop(g: Dictionary) -> void:
	g.s.run = false
	_share_power()
	look()


## Gallons an hour now.
static func thirst(s: Dictionary) -> float:
	var g: Array = Cooking.GENERATORS[s.id]
	return lerpf(g[2], g[3], clampf(float(s.load) / float(g[0]), 0.0, 1.0)) * Stars.by(s, THIRSTY) / Stars.fit(s)


const THIRSTY := [1.25, 1.0, 0.82]   ## how much gas a generator of each quality takes ...
const LOUD := [1.3, 1.0, 0.75]       ## ... and how loud it is
const LEAN := [1.12, 1.0, 0.92]      ## how much of a bottle of gas a stove takes
const EVEN := [0.85, 1.0, 1.2]       ## how long food can stay in a pot of each quality before it burns
const WOOD := [0.8, 1.0, 1.25]       ## how long such firewood burns


# ------------------------------------------------------------------ time

func pass_time(seconds: float) -> void:
	var list := _all()
	if list.is_empty():
		fumes = maxf(fumes - seconds / 60.0, 0.0)
		return
	if list.any(func(h): return h.s.kind == "gen" and h.s.run or draws(h.s) > 0.0):
		_share_power(list)
	var poison := false
	for h: Dictionary in list:
		var s: Dictionary = h.s
		if s.kind == "gen":
			if s.run:
				s.gas = maxf(float(s.gas) - thirst(s) * seconds / 3600.0, 0.0)
				Stars.use(s, seconds / 3600.0)
				if not h.r.is_empty() and s.has("cond"):
					h.r.it["cond"] = s.cond
				poison = poison or _in_here(h)
				if s.gas <= 0.0:
					s.run = false
					_share_power(list)
					tell(h, "The generator has run out of gas", 60.0)
			continue
		_burn(h, seconds)
	_noise -= seconds
	if _noise <= 0.0:
		_noise = 3.0
		for h: Dictionary in list:
			if h.s.kind == "gen" and h.s.run:
				# Walls keep half of it in.
				get_tree().call_group("ears", "hear", (h.at as Transform3D).origin, float(Cooking.GENERATORS[h.s.id][4]) * Stars.by(h.s, LOUD) * (1.0 if h.light == "out" else 0.6))
	_breathe(poison, seconds)


func _burn(h: Dictionary, seconds: float) -> void:
	var s: Dictionary = h.s
	var k: Dictionary = Cooking.KINDS[s.kind]
	var slack: float = 1.0 + 0.08 * player.skills.level("cooking")
	if s.kind == "fire":
		if not s.lit:
			return
		var was := ceili(float(s.wood) / Cooking.WOOD_LASTS * 2.0)
		s.wood = maxf(float(s.wood) - seconds, 0.0)
		for pot: Dictionary in s.pots:
			if not pot.is_empty():
				_events(h, pot, _heat(pot, k.watts, seconds, slack))
		if s.wood <= 0.0:
			s.lit = false
			tell(h, "The fire has burnt down")
		if was != ceili(float(s.wood) / Cooking.WOOD_LASTS * 2.0):
			_again(h)
		return
	for q in s.on.size():
		if not s.on[q]:
			continue
		var share := 1.0
		if s.has("tank"):
			share = Cooking.burn(s.tank, float(k.burns) * Cooking.PACE * seconds * Stars.by(s.tank, LEAN))
			if share < 1.0:
				off(s)
				tell(h, "The %s has run out of gas" % String(h.n).trim_prefix("The ").replace(" camp stove", "").replace(" stove", ""))
		if not (s.pots[q] as Dictionary).is_empty():
			_events(h, s.pots[q], _heat(s.pots[q], float(k.watts) * share * Stars.good(made(h)), seconds, slack))
		if s.has("tank"):
			Stars.use(made(h), seconds / 3600.0)
	if s.has("oven"):
		s.oven_t = minf(float(s.oven_t) + 2.4 * Stars.good(made(h)) * seconds, Cooking.OVEN_HOT) if s.oven else maxf(float(s.oven_t) - 0.4 * seconds, Cooking.ROOM)
		if s.oven_t > 80.0 and stash.contents.has(s.oven_key):
			var list: Array = stash.contents[s.oven_key]
			if not list.is_empty():
				stash.touched[s.oven_key] = true
				_events(h, {}, Cooking.bake(list, s.oven_t, seconds, slack))


## A better pot takes the heat better, and spreads it, so that less burns.
static func _heat(pot: Dictionary, watts: float, seconds: float, slack: float) -> Array:
	Stars.use(pot, seconds / 3600.0)
	return Cooking.heat(pot, watts * lerpf(1.0, Stars.good(pot), 0.7), seconds, slack * Stars.by(pot, EVEN))


## Tells who is near what became of the food, and who cooks learns from it.
func _events(h: Dictionary, pot: Dictionary, list: Array) -> void:
	for e: Array in list:
		var n := Items.low(Items.title(e[1])) if not (e[1] as Dictionary).is_empty() else ""
		match e[0]:
			"cooked":
				tell(h, "Ready: " + n)
				if _near(h):
					player.skills.gain("cooking", 10.0)
					player.mood.cooked(n)
			"burnt":
				tell(h, "It burnt: " + n, HEARD, true)
				if _near(h):
					player.skills.gain("cooking", 2.0)
					player.mood.burnt()
			"boils":
				tell(h, "The water boils")
			"dry":
				tell(h, "The water in the %s has boiled away" % Items.low(Items.title(pot)), HEARD, true)
			"thirsty":
				tell(h, "The %s needs more water" % n, HEARD, true)


func _near(h: Dictionary, within := HEARD) -> bool:
	return (h.at as Transform3D).origin.distance_to(player.global_position) < within


func tell(h: Dictionary, what: String, within := HEARD, bad := false) -> void:
	if main.survivor == null or not _near(h, within):
		return
	if bad:
		main.survivor.hud.toast(what, SurvivorHud.BAD)
	else:
		main.survivor.hud.toast(what)


# ------------------------------------------------------------------ exhaust

## Does somebody in here breathe what this generator puffs out? (That of a bunker has a pipe through the roof.)
func _in_here(g: Dictionary) -> bool:
	if g.s.id == "bk_generator" or g.light == "out" or not _near(g, 16.0):
		return false
	return stash.laid.light_at(player.global_position).light != "out"


func _breathe(poison: bool, seconds: float) -> void:
	var was := fumes
	fumes = minf(fumes + seconds / POISON, 1.0) if poison else maxf(fumes - seconds / 60.0, 0.0)
	var health := player.health
	if not poison or health.safe or health.dead:
		return
	var hud: SurvivorHud = main.survivor.hud if main.survivor != null else null
	for e: Array in [[0.15, "The room fills with exhaust. Generators belong outdoors"], [0.5, "Your head hurts and you feel sick. Get some fresh air"], [0.8, "Everything spins. Get out!"]]:
		if was < e[0] and fumes >= e[0] and hud != null:
			hud.toast(e[1], SurvivorHud.BAD)
	if fumes >= 1.0:
		health.lost = minf(health.lost + seconds * 1.4, 100.0)
		health._last = "the exhaust of a generator"
		health._see_if_dead()


# ------------------------------------------------------------------ to see and hear

func _sound(which: String, h: Dictionary, db: float) -> void:
	if main.bullets != null:
		main.bullets.noise(which, (h.at as Transform3D).origin + Vector3.UP * 0.3, db)


## Looks at what there is around, and shows it.
func look() -> void:
	_look = LOOK
	shown = _all().filter(func(h): return h.over != null and _near(h, SEEN))
	var there := {}
	for h: Dictionary in shown:
		there[h.key] = true
		var sig := _sig(h)
		var n: Dictionary = _nodes.get(h.key, {})
		if n.is_empty() or n.sig != sig or not is_instance_valid(n.node) or n.node.get_parent() != h.over:
			_drop(h.key)
			_nodes[h.key] = _draw(h)
			_nodes[h.key]["sig"] = sig
		else:
			(n.node as Node3D).transform = h.local
		_hum(h, _nodes[h.key].node)
	for key: String in _nodes.keys():
		if not there.has(key):
			_drop(key)


func _drop(key: String) -> void:
	if _nodes.has(key) and is_instance_valid(_nodes[key].node):
		(_nodes[key].node as Node).queue_free()
	_nodes.erase(key)


func _sig(h: Dictionary) -> String:
	var s: Dictionary = h.s
	if s.kind == "gen":
		return "gen"
	var out := "%s %s %s" % [s.on, s.get("lit", false), h.light]
	for pot: Dictionary in s.pots:
		out += "|" + (ItemLooks.key_of(pot) + (" steams" if steams(pot) else "") if not pot.is_empty() else "")
	if s.has("tank"):
		out += (s.tank as Dictionary).get("id", "")
	if s.has("grate"):
		out += str(ceili(float(s.wood) / Cooking.WOOD_LASTS * 2.0))
	return out


static func steams(pot: Dictionary) -> bool:
	return Cooking.temp(pot) > 92.0 and (Cooking.water_in(pot) > 0.1 or not Cooking.food_in(pot).is_empty())


func _draw(h: Dictionary) -> Dictionary:
	var s: Dictionary = h.s
	var node := Node3D.new()
	node.transform = h.local
	(h.over as Node3D).add_child(node)
	var out := {"node": node, "flames": []}
	if s.kind == "gen":
		return out
	var places := spots(s)
	var flame: String = Cooking.KINDS[s.kind].flame
	for q in s.pots.size():
		var pot: Dictionary = s.pots[q]
		if not pot.is_empty():
			_model(node, ItemLooks.of(pot), _stand(places[q], pot), h.light)
			if steams(pot):
				node.add_child(_steam((places[q] as Vector3) + Vector3.UP * ((ItemLooks.of(pot).box as AABB).size.y + 0.02)))
		if s.on[q] and flame != "wood":
			var f := MeshInstance3D.new()
			f.mesh = _coil() if flame == "coil" else _gas_flames(0.036 if flame == "gas" else 0.028, 0.026 if flame == "gas" else 0.020)
			f.material_override = _glow()
			f.position = (places[q] as Vector3) + Vector3.DOWN * (0.0015 if flame == "coil" else 0.017 if s.kind == "gas" else 0.022 if flame == "gas" else 0.014)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(f)
			if flame != "coil":
				out.flames.append(f)
	if s.has("tank") and not (s.tank as Dictionary).is_empty() and s.tank.id == "propane_tank":
		var beside: Transform3D = (h.at as Transform3D).affine_inverse() * _beside(h.at, h.r.get("car", ""))
		_model(node, ItemLooks.of(s.tank), beside, h.light)
		var top := beside.origin + Vector3(0, 0.40, 0)
		var hose := FurnitureKit.new()
		hose.bar([Vector3(0.28, 0.052, 0.09), Vector3(0.34, 0.060, 0.10), Vector3(lerpf(0.34, top.x, 0.6), minf(0.05, top.y), 0.10), top + Vector3(0, 0.05, 0.03), top], 0.006, Color(0.08, 0.08, 0.085, Skins.PLASTIC / 255.0), 6)
		_model(node, {"mesh": hose.main.mesh(), "mat": null, "turn": Transform3D.IDENTITY}, Transform3D.IDENTITY, h.light)
	if s.kind == "fire":
		if s.has("grate"):
			var bars := ItemMaker.new()
			if s.grate:
				bars._grate(0.345)
			if s.wood > 0.0 and s.id != "ring_fresh" or s.id == "ring_fresh" and float(s.wood) > Cooking.WOOD_LASTS:
				for q in clampi(ceili(float(s.wood) / Cooking.WOOD_LASTS), 1, 4):
					var way := Vector3(cos(q * 1.3 + 0.8), 0, sin(q * 1.3 + 0.8))
					bars._split_log(way * -0.24 + Vector3.UP * (0.10 + 0.02 * q), way * 0.22 + Vector3.UP * (0.15 + 0.02 * q), 0.036, s.lit)
			if not bars.main.idx.is_empty():
				_model(node, {"mesh": bars.main.mesh(), "mat": null, "turn": Transform3D.IDENTITY}, Transform3D.IDENTITY, h.light)
		if s.lit:
			var big := 1.7 if s.get("big", false) else 1.0
			for q in 7:
				var f := MeshInstance3D.new()
				var a := q * 2.4
				f.mesh = _tongue(q % 3)
				f.material_override = _glow()
				f.position = Vector3(cos(a) * 0.055 * sqrt(q) * big, 0.07, sin(a) * 0.055 * sqrt(q) * big)
				f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(f)
				out.flames.append(f)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.56, 0.22)
			l.light_energy = 1.6
			l.omni_range = 7.0 * big
			l.position = Vector3(0, 0.7, 0)
			node.add_child(l)
			node.add_child(_steam(Vector3(0, 0.55, 0), Color(0.35, 0.34, 0.33, 0.20), 1.6))
	return out


## Where the big tank of a camp stove stands: beside it, on whatever is there. car: what the stove rides in or on; the tank does, too.
func _beside(stove: Transform3D, car := "") -> Transform3D:
	var frame: Variant = stash.laid.frame_of(car) if car != "" else null
	if frame != null:
		return _beside_in(stove, car, frame)
	var p := stove * Vector3(0.50, 0.0, 0.02)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.25, p + Vector3.DOWN * 1.6, 1, [player.get_rid()])
	q.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return Transform3D(stove.basis, hit.position if not hit.is_empty() else p)


## The same in a car or on a boat: on the first side of the stove where there is floor.
func _beside_in(stove: Transform3D, car: String, frame: Transform3D) -> Transform3D:
	var back := frame.affine_inverse()
	var ship := stash.laid.boat(car) if BoatLoad.is_boat(car) else null
	var rooms := stash.laid.rooms_in(car)
	var space := get_world_3d().direct_space_state
	var up := frame.basis.y.normalized()
	for side: Vector3 in [Vector3(0.50, 0.0, 0.02), Vector3(-0.50, 0.0, 0.02), Vector3(0.0, 0.0, -0.42), Vector3(0.0, 0.0, 0.45)]:
		var p := stove * side
		var hit := {} if ship == null else BoatLoad.meets(ship, p + up * 0.25, p - up * 1.2)
		if hit.is_empty():
			var q := PhysicsRayQueryParameters3D.create(p + up * 0.25, p - up * 1.2, 1, [player.get_rid()])
			hit = space.intersect_ray(q)
		if hit.is_empty():
			continue
		var foot := back * (hit.position as Vector3)
		if not rooms.any(func(b): return AABB(b.position + Vector3(TANK, -0.05, TANK), b.size - Vector3(TANK, -0.025, TANK) * 2.0).has_point(foot)):
			continue
		if ship != null and BoatLoad.in_the_way(ship, AABB(foot + Vector3(-TANK, 0.03, -TANK), Vector3(TANK * 2.0, 0.42, TANK * 2.0))) != "":
			continue
		return Transform3D(stove.basis, hit.position)
	# Nowhere: as far to the side as there is room.
	var at := back * (stove * Vector3(0.50, 0.0, 0.02))
	var here := back * stove.origin
	for b: AABB in rooms:
		if b.grow(0.1).has_point(here):
			at.x = clampf(at.x, minf(b.position.x + TANK, b.get_center().x), maxf(b.end.x - TANK, b.get_center().x))
			at.z = clampf(at.z, minf(b.position.z + TANK, b.get_center().z), maxf(b.end.z - TANK, b.get_center().z))
			break
	return Transform3D(stove.basis, frame * at)


static func _model(node: Node3D, look_: Dictionary, at: Transform3D, light: String) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = look_.mesh
	mi.transform = at * (look_.turn as Transform3D)
	mi.material_override = Laid.material(look_, light)
	if look_.mat == null and light != "room":
		mi.set_instance_shader_parameter("lit", 0.6 if light == "dark" else 1.0 if light == "out" else 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if light == "out" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = SEEN
	node.add_child(mi)


# ------------------------------------------------------------------ flames, steam, sound

static var _made := {}


static func _glow() -> StandardMaterial3D:
	if not _made.has("glow"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_made["glow"] = m
	return _made.glow


## A pointed flame.
static func _cone(st: SurfaceTool, foot: Vector3, r: float, h: float, low: Color, high: Color, lean := Vector3.ZERO) -> void:
	for q in 5:
		var a := TAU * q / 5.0
		var b := TAU * (q + 1) / 5.0
		var pa := foot + Vector3(cos(a) * r, h * 0.28, sin(a) * r)
		var pb := foot + Vector3(cos(b) * r, h * 0.28, sin(b) * r)
		for e: Array in [[foot, low], [pa, low], [pb, low], [pa, low], [foot + Vector3.UP * h + lean, high], [pb, low]]:
			st.set_color(e[1])
			st.add_vertex(e[0])


## The ring of small blue flames of a gas burner.
static func _gas_flames(r: float, h: float) -> ArrayMesh:
	var key := "gas %f" % r
	if not _made.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in 12:
			var a := TAU * q / 12.0
			var o := Vector3(cos(a), 0, sin(a))
			_cone(st, o * r, 0.0055, h, Color(0.10, 0.28, 0.95, 0.95), Color(0.45, 0.80, 1.0, 0.75), o * h * 0.7)
		_made[key] = st.commit()
	return _made[key]


## A tongue of a wood fire.
static func _tongue(n: int) -> ArrayMesh:
	var key := "wood %d" % n
	if not _made.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h: float = [0.40, 0.30, 0.24][n]
		_cone(st, Vector3.ZERO, 0.062, h, Color(0.95, 0.34, 0.05, 0.85), Color(1.0, 0.62, 0.12, 0.35), Vector3(0.02 * (n - 1), 0, 0.02))
		_cone(st, Vector3.ZERO, 0.034, h * 0.62, Color(1.0, 0.72, 0.18, 0.95), Color(1.0, 0.92, 0.50, 0.7), Vector3(0.01, 0, 0.01 * (n - 1)))
		_made[key] = st.commit()
	return _made[key]


## A burner that glows red.
static func _coil() -> ArrayMesh:
	if not _made.has("coil"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring in 4:
			var r0 := 0.022 + ring * 0.018
			var r1 := r0 + 0.010
			for q in 20:
				var a := TAU * q / 20.0
				var b := TAU * (q + 1) / 20.0
				for e: Array in [[r0, a], [r1, a], [r1, b], [r0, a], [r1, b], [r0, b]]:
					st.set_color(Color(0.98, 0.28, 0.06, 0.95))
					st.add_vertex(Vector3(cos(e[1]) * e[0], 0.002, sin(e[1]) * e[0]))
		_made["coil"] = st.commit()
	return _made.coil


static func _steam(at: Vector3, color := Color(0.95, 0.95, 0.95, 0.22), size := 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = 7
	p.lifetime = 1.7 * sqrt(size)
	p.preprocess = 1.0
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0.05, 0.10, 0.0)
	p.initial_velocity_min = 0.12 * size
	p.initial_velocity_max = 0.22 * size
	p.scale_amount_min = 0.7 * size
	p.scale_amount_max = 1.3 * size
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	p.color_ramp = fade
	if not _made.has("puff"):
		var quad := SphereMesh.new()
		quad.radius = 0.045
		quad.height = 0.09
		quad.radial_segments = 6
		quad.rings = 3
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		quad.material = m
		_made["puff"] = quad
	p.mesh = _made.puff
	p.visibility_range_end = 25.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## The noise it makes all the time.
func _hum(h: Dictionary, node: Node3D) -> void:
	var s: Dictionary = h.s
	var what := ""
	var db := -12.0
	var pitch := 1.0
	if s.kind == "gen":
		if s.run:
			what = "engine"
			var g: Array = Cooking.GENERATORS[s.id]
			db = lerpf(-14.0, 2.0, clampf(float(g[4]) / 0.5, 0.0, 1.0))
			pitch = (1.35 if s.id == "gen_small" else 1.05 if s.id != "bk_generator" else 0.75) + 0.12 * float(s.load) / float(g[0])
	elif s.kind == "fire":
		what = "crackle" if s.lit else ""
		db = -8.0
	else:
		for q in s.on.size():
			if not s.on[q]:
				continue
			if what == "" and s.kind != "electric":
				what = "hiss"
				db = -22.0 if s.kind == "gas" else -13.0 if s.kind == "jet" else -18.0
			var pot: Dictionary = s.pots[q]
			if not pot.is_empty() and Cooking.temp(pot) > 97.0 and not Cooking.empty(pot):
				what = "bubble" if float(Items.liquid(pot).oz) > 0.1 else "sizzle"
				db = -13.0
				break
	var p: AudioStreamPlayer3D = node.get_node_or_null("Hum")
	if what == "":
		if p != null:
			p.queue_free()
			p.name = "Gone"
		return
	if p == null:
		p = AudioStreamPlayer3D.new()
		p.name = "Hum"
		p.position = Vector3(0, 0.3, 0)
		p.max_polyphony = 1
		node.add_child(p)
	if p.get_meta("what", "") != what:
		p.set_meta("what", what)
		p.stream = CookSound.get_sound(what)
		p.play(randf() * 0.5)
	p.unit_size = 10.0 if s.kind == "gen" else 3.0
	p.max_distance = 180.0 if s.kind == "gen" else 30.0
	p.volume_db = db - (6.0 if s.kind == "gen" and (h.light == "out") != (stash.laid.light_at(player.global_position).light == "out") else 0.0)
	p.pitch_scale = pitch
