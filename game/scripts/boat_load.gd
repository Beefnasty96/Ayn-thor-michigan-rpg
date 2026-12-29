class_name BoatLoad
extends RefCounted
## Things and furniture that somebody puts on a boat: where on it they can stand, and how much it bears. Laid keeps and shows them, as it
## does with what stands in the bed of a pickup; Placer puts them there. In both a boat goes by "boat/" and its name (Boat.name_id), where
## a car goes by its own.
## One walks about in a boat with a motor and puts things on its floor, benches and decks. Canoes and kayaks are too small for that: their
## hulls are solid all through, so there it is ROOMS worked out from the shape, between the benches of a canoe and on the deck behind the
## seat of a kayak.

const SIGN := "boat/"
## Pounds each kind bears besides whoever is in it.
const BEARS := {"lake": 220.0, "rental": 220.0, "aluminum": 240.0, "strip": 190.0, "canvas": 200.0, "bark": 170.0, "square": 260.0, "pack": 90.0, "rapids": 110.0,
	"rec": 45.0, "top": 60.0, "sea": 60.0, "white": 25.0, "fish": 80.0, "tandem": 80.0, "wood": 40.0, "skin": 30.0, "blow": 60.0, "kid": 0.0,
	"jon": 380.0, "tin": 520.0, "walleye": 750.0, "bass": 620.0, "runabout": 800.0, "skiff": 750.0, "pontoon": 1500.0, "party": 2100.0}
const TALL := 2.4                    ## as high as a load may begin over the floor
const LEAST := Vector2(0.22, 0.24)   ## less room than this is none
const WANTED := 0.44                 ## and this is wide enough for most bags

static var _rooms := {}


## Boats go by this where cars go by their id.
static func sign_of(b: Boat) -> String:
	return SIGN + b.name_id


static func is_boat(id: String) -> bool:
	return id.begins_with(SIGN)


## The boat somebody bumps into here, also if it lies on a trailer, or null.
static func boat_of(collider: Object) -> Boat:
	if collider is Trailer:
		return (collider as Trailer).boat
	return collider as Boat


## Where things can stand on this kind of boat, in its own space: their feet are at the bottom of these boxes or, with a motor, on whatever
## there is in them.
static func rooms(kind: String) -> Array:
	if not _rooms.has(kind):
		_rooms[kind] = _work_out(kind)
	return _rooms[kind]


static func _work_out(kind: String) -> Array:
	var s: Dictionary = BoatCatalog.ALL[kind]
	var half := float(s.long) * 0.5
	if s.type == BoatCatalog.MOTOR:
		var w := float(s.wide) * 0.5
		return [AABB(Vector3(-w, float(s.floor) - 0.05, -half * 0.96), Vector3(w * 2.0, TALL, half * 1.94))]
	var m := BoatMaker.new()
	m.s = s
	m.half = half
	var out := []
	if s.type == BoatCatalog.CANOE:
		# Between what goes across, and not where the paddler has their legs.
		var y := float(s.draft) + BoatMaker.DRY + 0.004
		var seat: float = s.seat[0]
		var shut := [[seat - 0.95, seat + 0.20]]
		for z: float in s.benches:
			shut.append([z - 0.17, z + 0.17])
		for z: float in s.thwarts:
			shut.append([z - 0.05, z + 0.05])
		var end := half * (0.42 if s.has("bags") else 0.84)
		shut.append_array([[-half, -end], [half * 0.92 if s.has("transom") else end, half]])
		shut.sort_custom(func(a, b): return a[0] < b[0])
		var from := -half
		for e: Array in shut:
			if e[0] > from:
				_add(out, m, from, e[0], y, func(u): return m.inside(u, y + 0.05) - 0.01)
			from = maxf(from, e[1])
		return out
	if s.has("tubes"):
		var y := float(s.draft) + BoatMaker.DRY + 0.014
		_add(out, m, float(s.seat[0]) + 0.38, half * 0.78, y, func(u):
			return float(s.wide) * 0.5 * pow(maxf(1.0 - pow(absf(u), float(s.full)), 0.0), float(s.blunt)) - float(s.tubes) * 1.6)
		return out
	# On the deck behind whoever paddles.
	var from: float = float(s.holes[0][0]) + float(s.holes[0][1]) + 0.05 if s.has("holes") else float(s.seat[0]) + (0.92 if s.has("angler") else 0.40)
	var to := half * 0.84
	var high := 0.0
	for k in 7:
		high = maxf(high, m.deck(lerpf(from, to, k / 6.0) / half, 0.0))
	_add(out, m, from, to, high, func(u): return m.beam(u) * 0.86)
	if (s.get("holes", []) as Array).size() > 1:
		# And where the other one would sit.
		var h: Array = s.holes[1]
		_add(out, m, float(h[0]) - float(h[1]) * 0.72, float(h[0]) + 0.02, float(s.draft) + BoatMaker.DRY + 0.004, func(_u): return float(h[2]) * 0.74)
	return out


## Boats get narrow toward their ends: the room stops where most of it is still wide enough for a bag.
static func _add(out: Array, m: BoatMaker, from: float, to: float, y: float, half_wide: Callable) -> void:
	var best := AABB()
	var most := 0.0
	for k in 24:
		var short := (to - from) * k / 24.0
		var a := from + short if from + to < 0.0 else from
		var b := to if from + to < 0.0 else to - short
		var w := minf(half_wide.call(a / m.half), half_wide.call(b / m.half))
		var much := minf(w * 2.0, WANTED) * WANTED + minf(w * 2.0, WANTED) * (b - a)
		if b - a >= LEAST.y and w * 2.0 >= LEAST.x and much > most:
			most = much
			best = AABB(Vector3(-w, y, a), Vector3(w * 2.0, TALL, b - a))
	if most > 0.0:
		out.append(best)


## Where a line meets the floor of a canoe or the deck of a kayak: {"position", "normal"} in the scene, or {}.
static func meets(b: Boat, from: Vector3, to: Vector3) -> Dictionary:
	if BoatCatalog.has_motor(b.id) or b.lying != Boat.UPRIGHT:
		return {}
	var back := b.global_transform.affine_inverse()
	var a := back * from
	var e := back * to
	if e.y >= a.y - 0.0001:
		return {}
	var edge := float(b.s.deep)
	for room: AABB in rooms(b.id):
		var y := room.position.y
		if a.y < y or e.y > y:
			continue
		var p := a.lerp(e, (a.y - y) / (a.y - e.y))
		if not room.grow(0.04).has_point(p):
			continue
		if a.y > edge and y < edge:
			# Over the side, not through it.
			var over := a.lerp(e, (a.y - edge) / (a.y - e.y))
			if absf(over.x) > float(b.s.wide) * 0.5 or absf(over.z) > b.half:
				continue
		return {"position": b.global_transform * p, "normal": b.global_basis.y.normalized()}
	return {}


## Why nothing can be put on it now, or "".
static func why_not(b: Boat) -> String:
	if b.lying != Boat.UPRIGHT or not b._flip.is_empty():
		return "Turn it over first"
	if rooms(b.id).is_empty() or float(BEARS[b.id]) <= 0.0:
		return "There is no room on it"
	if b.rider != null or b.hauler != null or b.linear_velocity.length() > 1.5:
		return "Not while it moves"
	if b is MotorBoat and (b as MotorBoat).trailer != null and ((b as MotorBoat).trailer as Trailer).busy():
		return "Not while it moves"
	return ""


## [pounds that stand on it, how many it bears]
static func room_in(b: Boat) -> Array:
	return [weight(b.cargo()), float(BEARS[b.id])]


static func weight(load: Array) -> float:
	return load.reduce(func(sum, r): return sum + Items.weight(r.it), 0.0)


## Why something with this footprint (in the boat's space, its lowest point at the bottom) can't stand here, or "".
static func in_the_way(b: Boat, foot: AABB) -> String:
	if not BoatCatalog.has_motor(b.id):
		return ""
	for fixed: AABB in MotorBoatMaker.fixed_of(b.id):
		if fixed.grow(-0.02).intersects(foot):
			return "There is no room for it there"
	if helm(b).intersects(foot):
		return "Whoever steers needs that place"
	if MotorBoatMaker.has_shade(b.s, b.number) and foot.end.y > float(b.s.floor) + 1.76 and foot.end.z > -b.half * 0.14 and foot.position.z < b.half * 0.80:
		return "It is too tall for the roof"
	return ""


## Where the legs of whoever steers go.
static func helm(b: Boat) -> AABB:
	var s := b.s
	return AABB(Vector3(float(s.seat[2]) - 0.27, float(s.floor) + 0.02, float(s.seat[0]) - 0.60), Vector3(0.54, 1.3, 0.72))


## Half as wide as the boat is at this place, between the edges.
static func wide_at(b: Boat, z: float) -> float:
	if b.s.get("build", "") in ["", "pontoon"]:
		return float(b.s.wide) * 0.5
	return MotorBoatMaker.of(b.id).beam(clampf(z / b.half, -1.0, 1.0)) - 0.02


## How high furniture stands over a place in the boat (its x and z), for somebody this wide: 0 is nothing.
static func top_over(b: Boat, x: float, z: float, wide := 0.30) -> float:
	var top := 0.0
	for r: Dictionary in b.cargo():
		if not r.it.has("made"):
			continue
		var box: AABB = (r.at as Transform3D) * (ItemLooks.of(r.it).box as AABB)
		if x > box.position.x - wide and x < box.end.x + wide and z > box.position.z - wide and z < box.end.z + wide:
			top = maxf(top, box.end.y)
	return top


## For the disk: without the nodes.
static func packed(load: Array) -> Array:
	return load.map(func(r): return {"it": r.it, "at": r.at, "light": r.light, "lit": r.lit, "car": r.car})


static func unpacked(load: Array) -> Array:
	return load.filter(func(r): return Items.known(r.it.id))
