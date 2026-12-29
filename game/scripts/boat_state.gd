class_name BoatState
extends CarState
## All there is to know about one boat with a motor apart from where it is: the parts of the motor and how good each of them is, gas,
## battery, key, water in the bilge, and what lies in it. The rules are those of cars (CarState), so the same skill and the same
## window do for both.

## As CarState.PARTS. at: always the stern.
const MOTOR := {
	"engine": {"n": "Engine", "item": "", "at": "stern", "tools": ["wrench"], "level": 1, "secs": 12.0},
	"oil": {"n": "Engine oil", "item": "", "at": "stern", "tools": ["wrench"], "level": 0, "secs": 8.0},
	"plugs": {"n": "Spark plugs", "item": "spark_plugs", "at": "stern", "tools": ["wrench"], "level": 0, "secs": 5.0},
	"filter": {"n": "Fuel filter", "item": "fuel_filter", "at": "stern", "tools": ["screwdriver"], "level": 0, "secs": 4.0},
	"prop": {"n": "Propeller", "item": "propeller", "at": "stern", "tools": ["wrench"], "level": 1, "secs": 5.0},
	"lower": {"n": "Lower unit", "item": "lower_unit", "at": "stern", "tools": ["wrench"], "level": 2, "secs": 12.0, "first": "prop"},
	"impeller": {"n": "Water pump", "item": "impeller", "at": "stern", "tools": ["wrench", "screwdriver"], "level": 2, "secs": 8.0, "first": "lower"},
	"battery": {"n": "Battery", "item": "battery", "at": "stern", "tools": ["screwdriver"], "level": 0, "secs": 5.0},
	"bilge_pump": {"n": "Bilge pump", "item": "bilge_pump", "at": "stern", "tools": ["screwdriver"], "level": 1, "secs": 6.0},
	"light": {"n": "Light", "item": "bulb", "at": "stern", "tools": ["screwdriver"], "level": 0, "secs": 4.0},
	"hull": {"n": "Hull", "item": "", "at": "stern", "tools": [], "level": 1, "secs": 10.0},
}
const GROUPS := [["Motor", ["engine", "oil", "plugs", "filter"]], ["Under the motor", ["prop", "lower", "impeller"]], ["Boat", ["battery", "bilge_pump", "light", "hull"]]]
## What wears by itself, percent a second with the motor on, of a part from the factory.
const WEAR := {"engine": 0.0012, "oil": 0.020, "plugs": 0.010, "filter": 0.008, "impeller": 0.007, "lower": 0.0010, "battery": 0.0010}
const SAND := 12.0                   ## times that much for the water pump, where the motor stirs up the bottom
const LEAKS := 45.0                  ## a hull worse than this lets water in
const PATCH := 30.0                  ## what a hull patch kit mends
const QUART := 32.0                  ## ounces of oil an oil change takes
const KEPT := ["heat", "bilge", "home"]      ## what is saved besides what a car has, see ThingsKept

var heat := 0.0                      ## of the motor: 1 is too hot
var home := ""                       ## the building where its key may be
var bilge := 0.0                     ## water in the boat, 0 to 1


## how: "dock" (somebody's, tied up), "trailer", "shore" (left lying), "lot" (a marina's), "new".
static func afloat(id_: String, kind_: String, look_: int, how: String) -> BoatState:
	var c := BoatState.new()
	c.id = id_
	c.kind = kind_
	c.look = look_
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id_ + "/boat")
	var base := {"new": rng.randf_range(84.0, 98.0), "shore": clampf(rng.randfn(44.0, 18.0), 8.0, 85.0)}.get(how, clampf(rng.randfn(62.0, 17.0), 14.0, 95.0)) as float
	for p: String in MOTOR:
		if c.could_have(p):
			c.parts[p] = clampf(rng.randfn(base, 14.0), 4.0, 100.0)
	# Nobody looked after the small things for a while.
	if how != "new":
		for p: String in ["oil", "plugs", "filter", "impeller"]:
			if rng.randf() < 0.30:
				c.parts[p] = rng.randf_range(3.0, 30.0)
		for p: String in c.parts:
			if p != "hull" and rng.randf() < 0.05:
				c.parts[p] = -1.0 if p not in ["engine", "oil"] and rng.randf() < 0.5 else rng.randf_range(0.0, 12.0)
		c.parts.hull = maxf(c.parts.hull, 50.0) if how == "dock" else c.parts.hull       # (or it would lie on the bottom)
	var brand := rng.randf()
	for p: String in c.parts:
		var r := rng.randf()
		c.quality[p] = PREMIUM if r < (0.34 if brand > 0.82 else 0.08) else CHEAP if r > (0.55 if brand < 0.2 else 0.76) else FACTORY
	c.fuel = float(c.info().tank) * (rng.randf_range(0.55, 0.95) if how == "new" else pow(rng.randf(), 1.6) * 0.85)
	c.charge = rng.randf_range(0.7, 1.0) if how == "new" else rng.randf_range(0.1, 0.9) if rng.randf() > 0.25 else 0.0
	c.locked = false
	var r := rng.randf()
	c.key_at = "" if c.info().get("pull", false) else "ignition" if how == "new" or r < 0.24 else "glove" if r < 0.42 else "house" if r < 0.80 and how in ["dock", "trailer"] else ""
	c.key_in = c.key_at == "ignition" or c.info().get("pull", false)
	c.dust = rng.randf_range(0.0, 0.4)
	_stow(c, how, rng)
	c.stars()
	return c


## What people leave in their boats.
static func _stow(c: BoatState, how: String, rng: RandomNumberGenerator) -> void:
	if c.key_at == "glove":
		c.trunk.append(CarLoot.key(c))
	if how == "new":
		c.trunk.append(Items.make("motor_oil"))
		return
	for e: Array in [["rope", 0.45], ["fishing_line", 0.30], ["beer_pack", 0.14], ["duct_tape", 0.10], ["screwdriver", 0.12], ["wrench", 0.12], ["motor_oil", 0.20], ["fuel_filter", 0.05], ["hull_patch", 0.07], ["gas_can", 0.10],
			["fishing_rod", 0.22], ["casting_rod", 0.14], ["lake_rod", 0.12], ["tackle_box", 0.25], ["big_tackle_box", 0.05], ["landing_net", 0.25], ["nightcrawlers", 0.12]]:
		if rng.randf() < e[1]:
			var it := GearLoot.filled(e[0], rng.randi() % 8, rng)
			if e[0] == "nightcrawlers":
				it["n"] = 8
			if e[0] == "gas_can":
				Items.pour_in(it, "gas", snappedf(rng.randf() * 2.5, 0.1) * Items.OZ)
			c.trunk.append(it)
	if rng.randf() < 0.13:
		c.trunk.append(Items.make("spark_plugs", {"cond": rng.randi_range(60, 100), "q": FACTORY}))
	if rng.randf() < 0.08:
		c.trunk.append(Items.make("propeller", {"class": c.info()["class"], "cond": rng.randi_range(35, 95), "q": FACTORY}))


# ------------------------------------------------------------------ what is different from a car

func rule(part: String) -> Dictionary:
	return MOTOR[part]


func groups() -> Array:
	return GROUPS


func class_called() -> String:
	return "small outboard" if info()["class"] == 0 else "big outboard"


func headline(level: int) -> String:
	return "%s hp %s   ·   %.1f of %d gallons   ·   %s   ·   your mechanics level: %d" % [str(info().hp).trim_suffix(".0"), "outboard, starts with a cord" if info().get("pull", false) else "outboard",
		fuel, roundi(tank()), "battery %d%%" % roundi(charge * 100.0) if parts.has("battery") else "no battery needed", level]


func could_have(part: String) -> bool:
	match part:
		"battery", "light": return not info().get("pull", false)
		"bilge_pump": return not info().get("pull", false) and info().build != "pontoon"
	return MOTOR.has(part)


func called(part: String) -> String:
	return MOTOR[part].n


func info() -> Dictionary:
	return BoatCatalog.ALL[kind]


func title() -> String:
	return info().name


func tank() -> float:
	return info().tank


func room() -> float:
	return info().hold


func fits(it: Dictionary, part: String) -> bool:
	if it.id != MOTOR[part].item:
		return false
	return part == "battery" or not Items.fits_a_class(it.id) or int(it.get("class", 0)) == int(info()["class"])


func as_item(part: String) -> Dictionary:
	var it := super(part)
	if part == "battery":
		it["class"] = CarCatalog.STANDARD
	return it


func take_out(part: String) -> Dictionary:
	var it := as_item(part)
	parts[part] = -1.0
	touched = true
	if part == "battery":
		charge = 0.0
	return it


func in_the_way(part: String, out: bool, have: Array) -> String:
	var why := CarTools.why_not(MOTOR[part].tools, have)
	if why != "":
		return why
	if part == "impeller" and has("lower"):
		return "Take off the lower unit first. The pump sits on top of it."
	if part == "lower" and out and has("prop"):
		return "Take off the propeller first."
	if part == "prop" and not out and not has("lower"):
		return "There is no lower unit to put it on."
	return ""


func salvage_level() -> int:
	return 2 + int(info()["class"])


func crash(_side: int, dv: float) -> Array:
	touched = true
	var d := maxf(dv - 2.0, 0.0) * 4.0
	if d <= 0.0:
		return []
	var out := bang("hull", d * randf_range(0.7, 1.3))
	out.append_array(bang("engine", d * 0.12))
	if has("light") and randf() < d * 0.01:
		out.append_array(hurt("light", 200.0))
	return out


func hurt(part: String, amount: float) -> Array:
	var was := good(part)
	var out := super(part, amount)
	if part == "light" and was > 0.0 and good(part) <= 0.0:
		parts[part] = -1.0
		return ["lamp"]
	return out


func weight_in() -> float:
	return Items.weight_of(trunk) + load_weight() + fuel * Items.FUEL_LB


# ------------------------------------------------------------------ how it runs

func start_chance() -> float:
	if not has("plugs") or good("plugs") <= 0.0 or not has("filter") or good("oil") <= 0.0:
		return 0.0
	return super() * lerpf(0.25, 1.0, clampf(good("plugs") / 35.0, 0.0, 1.0)) * lerpf(0.5, 1.0, clampf(good("filter") / 20.0, 0.0, 1.0))


## Why it doesn't start or won't push, for whoever tries. "" if there is no reason.
func ails() -> String:
	if heat > 0.9:
		return "It is too hot. Let it cool down, and look after the water pump."
	if not has("plugs") or good("plugs") <= 0.0:
		return "No spark. It needs spark plugs."
	if not has("filter"):
		return "There is no fuel filter in it, so it gets no gas."
	if good("oil") <= 0.0:
		return "It has no oil left. It needs an oil change."
	if good("engine") <= 0.0:
		return "The engine is wrecked. It takes spare parts and somebody who knows how."
	return ""


## Of the force it had when it was new.
func power() -> float:
	return super() * lerpf(0.72, 1.0, clampf(good("plugs") / 50.0, 0.0, 1.0)) * lerpf(0.65, 1.0, clampf(good("filter") / 40.0, 0.0, 1.0))


## What gets into the water.
func bite() -> float:
	if good("prop") <= 0.0 or good("lower") <= 0.0:
		return 0.0
	return lerpf(0.45, 1.0, clampf(good("prop") / 60.0, 0.0, 1.0)) * float([0.93, 1.0, 1.08][made("prop")]) * lerpf(0.7, 1.0, clampf(good("lower") / 40.0, 0.0, 1.0))


## Where its heat goes to with this much throttle.
func warms_to(throttle: float) -> float:
	return 0.36 + 0.24 * throttle + (1.0 - clampf(good("impeller") / 35.0, 0.0, 1.0)) * (0.35 + 0.85 * throttle)


## Everything that wears with the motor on. Returns what gave out.
func run(delta: float, throttle: float, stirs: bool) -> String:
	var gone := ""
	var hard := 0.35 + 0.65 * throttle
	for p: String in WEAR:
		var much: float = WEAR[p] * delta * hard
		if p == "engine":
			much *= (1.0 + 14.0 * (1.0 - clampf(good("oil") / 25.0, 0.0, 1.0))) * (120.0 if heat > 1.0 else 1.0)
		elif p == "impeller" and stirs:
			much *= SAND
		if wear(p, much):
			gone = p
	return gone


func heard() -> float:
	return 0.75 + float(info().hp) / 200.0


func shine() -> float:
	return 0.0 if not has("light") else float(SHINES[made("light")]) * lerpf(0.55, 1.0, clampf(good("light") / 60.0, 0.0, 1.0))


## In a few words, what this part does in the state it is in.
func tells(part: String) -> String:
	var g := good(part)
	match part:
		"engine": return says("engine", made("engine")) if g >= 40.0 else "Worn: it is weak and starts badly. Spare engine parts mend it."
		"oil": return "Clean." if g > 60.0 else "Dark. Change it soon." if g > 25.0 else "Sludge. The engine wears out fast like this." if g > 0.0 else "There is none left. The engine won't run."
		"plugs": return "They spark well." if g > 50.0 else "Fouled: it starts badly and has less power." if g > 0.0 else "Dead. No spark."
		"filter": return "Lets the gas through." if g > 40.0 else "Clogged: the engine starves at full throttle."
		"prop": return "Straight." if g > 60.0 else "Nicked and bent: slow." if g > 0.0 else "Sheared off. It turns, but nothing pushes."
		"lower": return "The gears are fine." if g > 40.0 else "The gears grind." if g > 0.0 else "The gears are gone. Nothing turns the propeller."
		"impeller": return "Cools the engine well." if g > 35.0 else "Worn: the engine gets too hot at full throttle."
		"battery": return says("battery", made("battery"))
		"bilge_pump": return "Pumps out what leaks in." if g > 0.0 else "Dead."
		"light": return says("head", made("light"))
		"hull": return "Tight." if g >= LEAKS else "It leaks. Duct tape helps for a while, a patch kit for good." if g > 0.0 else "There is a hole in it."
	return ""
