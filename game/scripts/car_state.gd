class_name CarState
extends RefCounted
## All there is to know about one car apart from where it is: its parts and how good each of them is, fuel, battery, key,
## what lies in it, and how all that shows and drives. The rules of the mechanics are here too: tools, skill, chances.

## Every part a car can have. item: what it is once it is out ("" = it can't be taken out), at: where one has to stand,
## tools: what they have to do, see CarTools.NEEDS, level of the mechanics skill it takes, secs, first: what must be out of the way before.
const PARTS := {
	"engine": {"n": "Engine", "item": "", "at": "front", "tools": ["wrench"], "level": 1, "secs": 12.0},
	"battery": {"n": "Battery", "item": "battery", "at": "front", "tools": ["screwdriver"], "level": 0, "secs": 5.0},
	"hood": {"n": "Hood", "item": "hood", "at": "front", "tools": ["wrench"], "level": 2, "secs": 8.0},
	"head_l": {"n": "Left headlight", "item": "bulb", "at": "front", "tools": ["screwdriver"], "level": 0, "secs": 4.0},
	"head_r": {"n": "Right headlight", "item": "bulb", "at": "front", "tools": ["screwdriver"], "level": 0, "secs": 4.0},
	"windshield": {"n": "Windshield", "item": "windshield", "at": "front", "tools": ["screwdriver"], "level": 3, "secs": 10.0},
	"door_fl": {"n": "Driver's door", "item": "door", "at": "left", "tools": ["wrench", "screwdriver"], "level": 3, "secs": 8.0, "first": "win_fl"},
	"win_fl": {"n": "Driver's window", "item": "window", "at": "left", "tools": ["screwdriver"], "level": 2, "secs": 6.0},
	"door_rl": {"n": "Left rear door", "item": "door", "at": "left", "tools": ["wrench", "screwdriver"], "level": 3, "secs": 8.0, "first": "win_rl"},
	"win_rl": {"n": "Left rear window", "item": "window", "at": "left", "tools": ["screwdriver"], "level": 2, "secs": 6.0},
	"door_fr": {"n": "Passenger's door", "item": "door", "at": "right", "tools": ["wrench", "screwdriver"], "level": 3, "secs": 8.0, "first": "win_fr"},
	"win_fr": {"n": "Passenger's window", "item": "window", "at": "right", "tools": ["screwdriver"], "level": 2, "secs": 6.0},
	"door_rr": {"n": "Right rear door", "item": "door", "at": "right", "tools": ["wrench", "screwdriver"], "level": 3, "secs": 8.0, "first": "win_rr"},
	"win_rr": {"n": "Right rear window", "item": "window", "at": "right", "tools": ["screwdriver"], "level": 2, "secs": 6.0},
	"tire_fl": {"n": "Left front tire", "item": "tire", "at": "left", "tools": ["lug_wrench", "jack"], "level": 1, "secs": 7.0},
	"brake_fl": {"n": "Left front brakes", "item": "brake", "at": "left", "tools": ["wrench", "jack"], "level": 2, "secs": 9.0, "first": "tire_fl"},
	"susp_fl": {"n": "Left front suspension", "item": "suspension", "at": "left", "tools": ["wrench", "jack"], "level": 3, "secs": 11.0, "first": "tire_fl"},
	"tire_fr": {"n": "Right front tire", "item": "tire", "at": "right", "tools": ["lug_wrench", "jack"], "level": 1, "secs": 7.0},
	"brake_fr": {"n": "Right front brakes", "item": "brake", "at": "right", "tools": ["wrench", "jack"], "level": 2, "secs": 9.0, "first": "tire_fr"},
	"susp_fr": {"n": "Right front suspension", "item": "suspension", "at": "right", "tools": ["wrench", "jack"], "level": 3, "secs": 11.0, "first": "tire_fr"},
	"tire_rl": {"n": "Left rear tire", "item": "tire", "at": "left", "tools": ["lug_wrench", "jack"], "level": 1, "secs": 7.0},
	"brake_rl": {"n": "Left rear brakes", "item": "brake", "at": "left", "tools": ["wrench", "jack"], "level": 2, "secs": 9.0, "first": "tire_rl"},
	"susp_rl": {"n": "Left rear suspension", "item": "suspension", "at": "left", "tools": ["wrench", "jack"], "level": 3, "secs": 11.0, "first": "tire_rl"},
	"tire_rr": {"n": "Right rear tire", "item": "tire", "at": "right", "tools": ["lug_wrench", "jack"], "level": 1, "secs": 7.0},
	"brake_rr": {"n": "Right rear brakes", "item": "brake", "at": "right", "tools": ["wrench", "jack"], "level": 2, "secs": 9.0, "first": "tire_rr"},
	"susp_rr": {"n": "Right rear suspension", "item": "suspension", "at": "right", "tools": ["wrench", "jack"], "level": 3, "secs": 11.0, "first": "tire_rr"},
	"muffler": {"n": "Muffler", "item": "muffler", "at": "rear", "tools": ["wrench", "jack"], "level": 2, "secs": 9.0},
	"gas_tank": {"n": "Gas tank", "item": "gas_tank", "at": "rear", "tools": ["wrench", "screwdriver", "jack"], "level": 3, "secs": 10.0},
	"trunk": {"n": "Trunk lid", "item": "trunk_lid", "at": "rear", "tools": ["wrench"], "level": 2, "secs": 8.0},
	"back_glass": {"n": "Rear window", "item": "rear_window", "at": "rear", "tools": ["screwdriver"], "level": 3, "secs": 9.0},
	"tail_l": {"n": "Left taillight", "item": "bulb", "at": "rear", "tools": ["screwdriver"], "level": 0, "secs": 4.0},
	"tail_r": {"n": "Right taillight", "item": "bulb", "at": "rear", "tools": ["screwdriver"], "level": 0, "secs": 4.0},
}
## Their numbers in the model (CarMaker), from 1.
const MODEL := ["hood", "trunk", "door_fl", "door_fr", "door_rl", "door_rr", "windshield", "back_glass", "win_fl", "win_fr", "win_rl", "win_rr",
	"head_l", "head_r", "tail_l", "tail_r", "tire_fl", "tire_fr", "tire_rl", "tire_rr"]
const BODY := ["hood", "trunk", "door_fl", "door_fr", "door_rl", "door_rr", "windshield", "back_glass", "win_fl", "win_fr", "win_rl", "win_rr"]
const GLASS := ["windshield", "back_glass", "win_fl", "win_fr", "win_rl", "win_rr"]
const WHEELS := ["fl", "fr", "rl", "rr"]
const HARDER := [0, 1, 1]                    ## levels more for heavy-duty and sports cars, except bulbs, batteries and tires

## How well a part was made: 0, 1 or 2. The same for all three classes of cars, and for good: wear changes how much of a part is
## left, never what it is. Numbers against a part from the factory.
enum { CHEAP, FACTORY, PREMIUM }
const QUALITY := ["cheap", "mid grade", "quality"]        ## one, two and three stars, see Stars
const TINTS := [Color(0.72, 0.58, 0.46), Color(0.70, 0.78, 0.85), Color(0.95, 0.76, 0.30)]
const WEARS := [1.7, 1.0, 0.55]              ## how fast it wears
const TOUGH := [1.4, 1.0, 0.65]              ## what a crash does to it
const WORTH := [0.78, 1.0, 1.28]             ## which of two worn ones is better
const POWER := [0.92, 1.0, 1.12]             ## engine
const STARTS := [65.0, 55.0, 42.0]           ## an engine at least this good always starts
const STOPS := [0.80, 1.0, 1.20]             ## brakes
const RIDE := [0.72, 1.0, 1.20]              ## suspension
const LOUD := [0.22, 0.0, -0.30]             ## muffler
const HOLDS := [0.85, 1.0, 1.25]             ## gas tank
const DRAINS := [1.6, 1.0, 0.6]              ## battery
const SHINES := [0.70, 1.0, 1.40]            ## lights
## What wears by itself, percent of a part from the factory.
const WEAR_ROLL := {"tire": 0.00012, "susp": 0.00005}          ## a meter
const WEAR_RUN := {"engine": 0.0010, "muffler": 0.0016, "battery": 0.0010}      ## a second with the engine on
const WEAR_SLIDE := 0.004                    ## tires, a meter they slide
const WEAR_BRAKE := 0.0022                   ## brakes, a meter with the foot on them
const TAPED := ["hood", "trunk", "door_fl", "door_fr", "door_rl", "door_rr", "muffler", "gas_tank"]
const TAPE := 12.0                           ## what a strip of duct tape mends, up to TAPE_BEST
const TAPE_BEST := 50.0
const PLUGGED_BEST := 55.0                   ## percent of a flat tire that was mended
const SIPHON := 0.15                         ## gallons a second
const START := 0.02                          ## what one try takes out of the battery

var kind := ""
var look := 0
var id := ""
var parts := {}                      ## name -> 0 to 100, or -1 if it isn't there
var quality := {}                    ## name -> CHEAP, FACTORY or PREMIUM
var fuel := 0.0                      ## gallons
var charge := 0.0                    ## of the battery, 0 to 1
var locked := true
var key_at := ""                     ## where its key was put: "ignition", "glove", "house", or ""
var key_in := false                  ## it is in the ignition
var open := false                    ## the back one can walk into is open, and its ramp out
var wired := false                   ## somebody hotwired it
var rust := 0.0                      ## 0 to 1, as all of these
var dust := 0.0
var blood := 0.0
var dents := [0.0, 0.0, 0.0, 0.0]    ## front, rear, left, right: 0 to 4
var load: Array = []                 ## what stands in the bed or in the back: {"it", "at": where, in the space of the car}, see Laid
var trunk: Array = []
var glove: Array = []
var touched := false                 ## something was done to it, so it has to be remembered
var driven := ""                     ## which wheels the engine turns, see drive()
var learned := {}                    ## parts somebody learned from already


## A car as it was left. how: "house", "lot", "road" (left behind in the middle of it), "wreck", "stored" (in a storage unit), "shop" (waiting for repair), "bent" (the same,
## after an accident), "new", "used" (both at a dealer).
static func found(id_: String, kind_: String, look_: int, how: String) -> CarState:
	var c := CarState.new()
	c.id = id_
	c.kind = kind_
	c.look = look_
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id_ + "/car")
	var base := clampf(rng.randfn(66.0, 18.0), 12.0, 96.0)
	var bent := how == "bent"        # brought to a body shop
	if bent:
		how = "shop"
	match how:
		"wreck":
			base = rng.randf_range(4.0, 30.0)
		"shop":
			base = rng.randf_range(20.0, 60.0)
		"road":
			base = clampf(rng.randfn(55.0, 20.0), 8.0, 90.0)
		"new":
			base = rng.randf_range(88.0, 99.0)
		"stored":                            # in a storage unit: somebody's treasure, or what never ran again
			base = rng.randf_range(70.0, 95.0) if rng.randf() < 0.6 else rng.randf_range(15.0, 55.0)
	for p: String in PARTS:
		if not c.could_have(p):
			continue
		c.parts[p] = clampf(rng.randfn(base, 13.0), 3.0, 100.0)
	# Something is always wrong.
	for p: String in c.parts:
		var worse := {"wreck": 0.42, "shop": 0.16, "road": 0.10, "new": 0.0}.get(how, 0.045) as float
		if rng.randf() < worse:
			c.parts[p] = -1.0 if p != "engine" and (how in ["wreck", "shop"] or p in GLASS) and not p.begins_with("susp") and not p.begins_with("brake") else rng.randf_range(0.0, 18.0)
	for w: String in WHEELS:
		if c.parts["tire_" + w] >= 0.0 and rng.randf() < (0.5 if how == "wreck" else 0.05 if how != "new" else 0.0):
			c.parts["tire_" + w] = 0.0           # flat
	var tank: float = CarCatalog.ALL[kind_].tank
	c.fuel = tank * pow(rng.randf(), 1.8) * (0.8 if how != "road" else 0.35)
	if how == "road" and rng.randf() < 0.35 or how == "wreck":
		c.fuel = 0.0                             # that is why it stands here
	if c.has("gas_tank") and c.parts.gas_tank < 12.0:
		c.fuel *= 0.1
	c.charge = clampf(rng.randf_range(0.15, 1.0), 0.0, 1.0) if rng.randf() > (0.22 if how != "new" else 0.05) else 0.0
	if how == "stored" and rng.randf() < 0.6:
		c.charge = 0.0                           # after all the time
	c._made_of(how)
	c.fuel = minf(c.fuel, c.tank())
	c.locked = rng.randf() < {"road": 0.25, "wreck": 0.2, "shop": 0.35}.get(how, 0.68)
	var r := rng.randf()
	match how:
		"house":
			c.key_at = "ignition" if r < 0.10 else "glove" if r < 0.18 else "house" if r < 0.70 else ""
		"road":
			c.key_at = "ignition" if r < 0.42 else "glove" if r < 0.48 else ""
		"shop":
			c.key_at = "ignition" if r < 0.20 else "glove" if r < 0.30 else "house" if r < 0.75 else ""
		"new", "used":                       # at a dealer, who has the keys inside
			c.key_at = "house" if r < 0.85 else ""
		"stored":
			c.key_at = "ignition" if r < 0.34 else "glove" if r < 0.55 else ""
		"fleet":                             # of a store, a post office, a place that rents them out
			c.key_at = "ignition" if r < 0.14 else "glove" if r < 0.22 else "house" if r < 0.80 else ""
		_:
			c.key_at = "ignition" if r < 0.12 else "glove" if r < 0.18 else ""
	if c.key_at == "ignition":
		c.key_in = true
		c.locked = c.locked and rng.randf() < 0.3
	c.rust = clampf((70.0 - base) / 70.0 * rng.randf_range(0.5, 1.2), 0.0, 1.0)
	c.dust = 0.0 if how == "new" else rng.randf_range(0.25, 0.75)
	if how == "stored":
		c.dust = 0.95
	if how in ["wreck", "road"] or bent:
		for k in 4:
			if rng.randf() < (0.65 if how != "road" else 0.22):
				c.dents[k] = rng.randf_range(1.0, 4.0 if how == "wreck" else 2.6)
		if rng.randf() < 0.2:
			c.blood = rng.randf_range(0.2, 0.6)
	elif how != "new" and rng.randf() < 0.12:
		c.dents[rng.randi() % 4] = 1.0
	CarLoot.fill(c, how, rng)
	GunLoot.in_car(c, how)
	c.stars()
	return c


## What lies in it gets its stars.
func stars() -> void:
	Stars.give(trunk, id + "/trunk", 0.5 if kind in CarCatalog.FLEET else 0.0)
	Stars.give(glove, id + "/glove")
	for e: Dictionary in load:
		if e.has("it"):
			Stars.grade(e.it, id + "/load %s" % e.it.id)


## How well each of its parts was made. (With luck of its own, so that all the rest stays as it always was.)
func _made_of(how: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + "/made")
	var odds: Array = {"new": [0.0, 0.74, 0.26], "wreck": [0.34, 0.57, 0.09], "shop": [0.24, 0.52, 0.24], "bent": [0.24, 0.52, 0.24]}.get(how, [0.29, 0.62, 0.09])
	var cheap: float = odds[0]
	var best: float = odds[2]
	if kind in CarCatalog.FLEET:
		cheap *= 0.3                             # somebody else paid
		best += 0.22
	elif info()["class"] == CarCatalog.SPORT:
		best += 0.13
	elif kind in CarCatalog.BASIC:
		cheap += 0.18
	# Some people only buy the best, and some never do.
	var who := rng.randf()
	if who < 0.13:
		best = minf(best * 5.0, 0.75)
		cheap *= 0.3
	elif who < 0.32 and how != "new":
		cheap = minf(cheap * 2.0, 0.7)
		best *= 0.3
	var one := func(more := 1.0) -> int:
		var r := rng.randf()
		return CHEAP if r < cheap * more else PREMIUM if r > 1.0 - best * more else FACTORY
	# Tires are bought four at a time, brakes and what is under the car two at a time. Hardly anybody ever changes a door.
	var four: int = one.call()
	var twos := {}
	for p: String in parts:
		var q: int
		if p.begins_with("tire_"):
			q = four if rng.randf() < 0.86 else one.call()
		elif p.begins_with("brake_") or p.begins_with("susp_") or p.begins_with("head_") or p.begins_with("tail_"):
			var pair := p.get_slice("_", 0) + (p[-2] if p[-2] in ["f", "r"] else "")
			if not twos.has(pair):
				twos[pair] = one.call()
			q = twos[pair]
		elif p in BODY:
			q = one.call(0.42)
		else:
			q = one.call()
		quality[p] = q
		# What was made well lasts, and what wasn't doesn't.
		if parts[p] > 20.0:
			parts[p] = minf(parts[p] + (100.0 - parts[p]) * 0.25, 100.0) if q == PREMIUM else parts[p] * 0.92 if q == CHEAP else parts[p]


## Two-door cars have no rear doors, vans no rear side windows.
func could_have(part: String) -> bool:
	if part in ["door_rl", "door_rr", "win_rl", "win_rr"]:
		return CarCatalog.doors(kind) == 4
	return part != "back_glass" or not CarCatalog.walk_in(kind) and not CarCatalog.shape(kind).has("rig")


## What a part is called on this car.
func called(part: String) -> String:
	if part == "trunk" and CarCatalog.shape(kind).has("camper"):
		return "Camper door"
	return "Back door" if part == "trunk" and CarCatalog.walk_in(kind) else PARTS[part].n


## Its line in PARTS. (Boats have parts of their own, see BoatState.)
func rule(part: String) -> Dictionary:
	return PARTS[part]


## The parts, side by side: [[name, parts], ...], for the mechanics window.
func groups() -> Array:
	return CarWindow.GROUPS


func class_called() -> String:
	return CarCatalog.CLASSES[info()["class"]]


func headline(level: int) -> String:
	return "%s, %d hp, %s   ·   %.1f of %d gallons   ·   battery %d%%   ·   your mechanics level: %d" % [class_called().capitalize().replace("Heavy Duty", "Heavy-duty"),
		info().hp, String(Traction.DRIVES[drive()].n).to_lower(), fuel, roundi(tank()), roundi(charge * 100.0), level]


## In a few words, what this part does for it.
func tells(part: String) -> String:
	if part.begins_with("tire_"):
		return Traction.says(tires(), made(part), good(part))
	return says(part, made(part))


## Pounds that go into its trunk.
func room() -> float:
	return info().trunk


func info() -> Dictionary:
	return CarCatalog.ALL[kind]


func title() -> String:
	return CarCatalog.title(kind, look)


func has(part: String) -> bool:
	return parts.get(part, -1.0) >= 0.0


## CHEAP, FACTORY or PREMIUM.
func made(part: String) -> int:
	return clampi(int(quality.get(part, FACTORY)), CHEAP, PREMIUM)


## Which wheels the engine turns: a key of Traction.DRIVES. Always the same for the same car.
func drive() -> String:
	if driven == "":
		var d: Variant = info().driven
		if d is String:
			driven = d
		else:
			var r := float(posmod(hash(id + "/drive"), 1000)) / 10.0
			for one: String in d:
				driven = one
				r -= float(d[one])
				if r < 0.0:
					break
	return driven


## What kind of tires it stands on: those of its class.
func tires() -> int:
	return info()["class"]


## Of a thing to carry.
static func made_of(it: Dictionary) -> int:
	return clampi(int(it.get("q", FACTORY)), CHEAP, PREMIUM)


## How much good a part does, for telling which of two is better: how much of it is left, and what it is.
static func worth(cond: float, q: int) -> float:
	return cond * float(WORTH[q]) if cond > 0.0 else cond


## Gallons that go into the tank.
func tank() -> float:
	return roundf(float(info().tank) * float(HOLDS[made("gas_tank")]) * 10.0) / 10.0


## Use takes something off a part. Returns true if that was all there was left of it.
func wear(part: String, amount: float) -> bool:
	if parts.get(part, -1.0) <= 0.0:
		return false
	parts[part] = maxf(float(parts[part]) - amount * float(WEARS[made(part)]), 0.0)
	return parts[part] == 0.0


## How good a part is, 0 if it is gone.
func good(part: String) -> float:
	return maxf(parts.get(part, 0.0), 0.0)


func fits(it: Dictionary, part: String) -> bool:
	return it.id == PARTS[part].item and (not Items.fits_a_class(it.id) or int(it.get("class", 0)) == int(info()["class"]))


static func color_of(cond: float) -> Color:
	if cond < 0.0:
		return Color(0.35, 0.35, 0.36)
	return Color(0.80, 0.22, 0.16).lerp(Color(0.86, 0.70, 0.22), clampf(cond / 50.0, 0.0, 1.0)) if cond < 50.0 \
		else Color(0.86, 0.70, 0.22).lerp(Color(0.36, 0.68, 0.32), clampf((cond - 50.0) / 40.0, 0.0, 1.0))


# ------------------------------------------------------------------ how it shows

## [paint, what car.gdshader wants to know]
func shows(lights := false, braking := false, apart := false) -> Array:
	var gone := [0, 0]
	for k in MODEL.size():
		var p: String = MODEL[k]
		var lost := not has(p) and could_have(p)
		if p.begins_with("win_") and not has("door_" + p.right(2)) or p == "trunk" and open:
			lost = true
		if lost:
			gone[k / 10] |= 1 << (k % 10)
	var d := 0
	for k in 4:
		d += clampi(roundi(dents[k]), 0, 4) * [1, 5, 25, 125][k]
	var paint := CarCatalog.paint(kind, look)
	paint.a = dust
	return [paint, Color(gone[0], gone[1], roundi(rust * 15.0) + 16 * roundi(blood * 15.0) + 256 * (int(lights) + 2 * int(braking) + 4 * int(apart)), d)]


# ------------------------------------------------------------------ how it drives

## How likely the engine starts at one try, if there is current and fuel.
func start_chance() -> float:
	var e := good("engine")
	var enough: float = STARTS[made("engine")]
	return 1.0 if e >= enough else clampf(0.04 + e / enough * 0.9, 0.04, 0.94) if e > 0.0 else 0.0


func power() -> float:
	return lerpf(0.42, 1.0, clampf(good("engine") / 70.0, 0.0, 1.0)) * float(POWER[made("engine")])


## 0 quiet to 1 as loud as it gets; a premium muffler is quieter than what the factory puts in.
func loud() -> float:
	return minf(maxf(1.0 - good("muffler") / 80.0, 0.0) + (float(LOUD[made("muffler")]) if has("muffler") else 0.0), 1.0)


## How far the engine is heard, against one with a good muffler from the factory.
func heard() -> float:
	return 1.0 + loud() * 0.8


## What the tire there holds on a kind of ground (Traction.GROUND), against a new one from the factory on asphalt.
func grip(wheel: String, ground := "asphalt") -> float:
	return Traction.grip(ground, tires(), made("tire_" + wheel), parts.get("tire_" + wheel, -1.0))


func brakes(wheel: String) -> float:
	return lerpf(0.12, 1.0, clampf(good("brake_" + wheel) / 65.0, 0.0, 1.0)) * float(STOPS[made("brake_" + wheel)]) if has("tire_" + wheel) else 0.1


## How well it is sprung there: 1 is good, a premium suspension is better than that.
func ride(wheel: String) -> float:
	return clampf(good("susp_" + wheel) / 60.0, 0.0, 1.0) * float(RIDE[made("susp_" + wheel)])


## How bright the headlights are.
func shine() -> float:
	var sum := 0.0
	for p: String in ["head_l", "head_r"]:
		if has(p):
			sum += float(SHINES[made(p)]) * lerpf(0.55, 1.0, clampf(good(p) / 60.0, 0.0, 1.0)) * 0.5
	return sum


## In a few words, what a part of this quality does for the car. "" for one from the factory.
static func says(part: String, q: int) -> String:
	if q == FACTORY:
		return "Made for this kind of car. Nothing wrong with it."
	var good_ := q == PREMIUM
	match part.get_slice("_", 0):
		"engine": return "12% more power, and it starts even when it is worn." if good_ else "8% less power, and it starts badly once it is worn."
		"battery": return "Starts the engine more often before it is empty." if good_ else "Empty after a few starts."
		"brake": return "Stops 20% harder." if good_ else "Stops 20% less."
		"susp": return "Steadier in turns and over bumps." if good_ else "Leans and bounces, and turns wider."
		"muffler": return "Quieter: fewer of them hear the car." if good_ else "Louder: more of them hear the car."
		"gas": return "Holds 25% more gas." if good_ else "Holds 15% less gas."
		"head", "tail": return "Brighter." if good_ else "Dim."
	return "Takes more before it breaks." if good_ else "Breaks sooner in a crash."


## What is worth taking off it, for whoever only walks by: "4 tires 91%, battery 88%". Quality parts with some life in them.
func finds() -> String:
	var by := {}
	for p: String in parts:
		if made(p) == PREMIUM and parts[p] >= 40.0 and PARTS[p].item != "":
			var what: String = PARTS[p].item
			var have: Array = by.get(what, [0, 0.0])
			by[what] = [have[0] + 1, maxf(have[1], parts[p])]
	var all := by.keys()
	all.sort_custom(func(a, b): return by[a][1] > by[b][1])
	var out := []
	for what: String in all.slice(0, 3):
		var n: int = by[what][0]
		var name_: String = String(Items.ALL[what].n).trim_prefix("car ").replace("Car light bulb", "light")
		out.append("%s %d%%" % [name_ if n == 1 else "%d %s" % [n, name_ if name_.ends_with("s") or name_ == "suspension" else name_ + "s"], roundi(by[what][1])])
	return ", ".join(out) + (" and more" if all.size() > 3 else "")


## Pounds of what stands in the back.
func load_weight() -> float:
	return load.reduce(func(sum, r): return sum + Items.weight(r.it), 0.0)


func weight_in() -> float:
	return Items.weight_of(trunk) + load_weight() + Items.weight_of(glove) + fuel * Items.FUEL_LB


# ------------------------------------------------------------------ damage

## What a blow does to a part: less if it was made well.
func bang(part: String, amount: float) -> Array:
	return hurt(part, amount * float(TOUGH[made(part)]))


## Something hit it at `dv` meters a second. side: 0 front, 1 rear, 2 left, 3 right. Returns what broke: "glass", "lamp", "part".
func crash(side: int, dv: float) -> Array:
	touched = true
	var d := maxf(dv - 2.0, 0.0) * 4.2
	if d <= 0.0:
		return []
	dents[side] = minf(dents[side] + d / 26.0, 4.0)
	var lists := [{"hood": 1.15, "head_l": 1.5, "head_r": 1.5, "windshield": 0.65, "tire_fl": 0.2, "tire_fr": 0.2, "susp_fl": 0.3, "susp_fr": 0.3, "battery": 0.15},
		{"trunk": 1.15, "tail_l": 1.5, "tail_r": 1.5, "back_glass": 0.9, "gas_tank": 0.3, "muffler": 0.6, "susp_rl": 0.2, "susp_rr": 0.2},
		{"door_fl": 0.8, "door_rl": 0.8, "win_fl": 0.9, "win_rl": 0.9, "tire_fl": 0.3, "tire_rl": 0.3, "susp_fl": 0.2, "susp_rl": 0.2},
		{"door_fr": 0.8, "door_rr": 0.8, "win_fr": 0.9, "win_rr": 0.9, "tire_fr": 0.3, "tire_rr": 0.3, "susp_fr": 0.2, "susp_rr": 0.2}]
	var out := []
	for p: String in lists[side]:
		out.append_array(bang(p, d * float(lists[side][p]) * randf_range(0.5, 1.3)))
	if side == 0:
		# The hood takes most of it, as long as there is one.
		out.append_array(bang("engine", d * (0.18 if good("hood") > 0.0 else 0.8) * randf_range(0.6, 1.2)))
	return out


func hurt(part: String, amount: float) -> Array:
	if not has(part) or amount <= 0.0:
		return []
	var was: float = parts[part]
	parts[part] = maxf(was - amount, 0.0)
	touched = true
	if parts[part] > 0.0 or was <= 0.0:
		return []
	if part in GLASS:
		parts[part] = -1.0
		return ["glass"]
	if part.begins_with("head") or part.begins_with("tail"):
		parts[part] = -1.0
		return ["lamp"]
	return ["flat" if part.begins_with("tire") else "part"]


# ------------------------------------------------------------------ mechanics

func level_for(part: String) -> int:
	var lv: int = rule(part).level
	return lv + (HARDER[info()["class"]] if lv > 0 and not part.begins_with("tire") else 0)


## How likely it is to work out.
static func chance(level: int, needed: int) -> float:
	return clampf(0.75 + 0.12 * (level - needed), 0.10, 0.98)


## Can this part be worked on? "" for yes, or what is in the way. out: to take it off (or else to put one in). have: the things at hand,
## with the tools among them (CarTools).
func in_the_way(part: String, out: bool, have: Array) -> String:
	var p := rule(part)
	var why := CarTools.why_not(p.tools, have)
	if why != "":
		return why
	if p.has("first") and has(p.first):
		return "Take off the %s first." % String(PARTS[p.first].n).to_lower().replace("driver's window", "window").replace("passenger's window", "window")
	if part.begins_with("win_") and not out and not has("door_" + part.right(2)):
		return "There is no door to put it in."
	if part.begins_with("tire_") and not out and not has("susp_" + part.right(2)):
		return "It needs a suspension first."
	if part == "gas_tank" and out and fuel > 0.3:
		return "There is still gas in it. Siphon it first."
	if part == "battery" and locked and has("hood"):
		return "The hood opens from inside, and the car is locked."
	return ""


## The part as a thing to carry.
func as_item(part: String) -> Dictionary:
	var it := Items.make(rule(part).item)
	it["q"] = made(part)
	it["cond"] = roundf(good(part))
	if Items.fits_a_class(it.id):
		it["class"] = info()["class"]
		if it.id == "battery":
			it["charge"] = charge
	return it


func take_out(part: String) -> Dictionary:
	var it := as_item(part)
	parts[part] = -1.0
	touched = true
	if part == "battery":
		charge = 0.0
	if part == "gas_tank":
		fuel = 0.0
	return it


func put_in(part: String, it: Dictionary) -> void:
	parts[part] = float(it.get("cond", 100.0))
	quality[part] = made_of(it)
	touched = true
	if part == "battery":
		charge = it.get("charge", 0.5)


## A plug in the hole and air in the tire. Good enough to drive on, never as good as another tire.
func plug(part: String, level: int) -> void:
	parts[part] = minf(randf_range(24.0, 32.0) + level * 3.0, PLUGGED_BEST)
	touched = true


## Mends the engine with spare parts. Returns how much better it got.
## good: how good the spare part is, 1 for mid grade.
func mend_engine(level: int, good_ := 1.0) -> float:
	var more := minf((randf_range(2.0, 4.0) + level * 0.6) * good_, 100.0 - good("engine"))
	parts.engine = good("engine") + more
	touched = true
	return more


## Spare parts one gets out of the engine of a wreck.
func salvage(level: int) -> int:
	var n := maxi(roundi(good("engine") / 100.0 * 14.0 * clampf(0.35 + 0.09 * level, 0.35, 1.0)), 1)
	parts.engine = 0.0
	touched = true
	return n


func salvage_level() -> int:
	return [3, 4, 5][info()["class"]]
