class_name Items
extends RefCounted
## Things to carry. An item is a dictionary:
##   {"id": ..., "class": which cars it fits (CarCatalog.STANDARD ...), "q": how well it is made, 0 to 2 for one to three stars (Stars), "cond": how worn it is, 100 to 0, "n": how many, "car": what a key opens,
##    "title": a name of its own, "book": what somebody can read in it (Books), "map" and "marks": which map it is and what is written on it (PaperMaps), "of": the furniture it was made with, "v": which of several looks (ItemLooks),
##    "holds": the things in it, if it is a box or a bag (ItemKinds.HOLDS), "liq" and "oz": what liquid is in it and how many fluid
##    ounces, if it is a bottle, a jug or a cup (ItemKinds.VESSELS; without them it is as it was found),
##    "done", "cooked", "dish", "burnt" and "hot": how far it is cooked (Cooking), "full": how full a bottle of cooking gas is, "heat": what is on a
##    camp stove, "heats": this pot stands on a burner (Hearths),
##    "left", "open" and "born": what is left of food, when it was opened or picked (Foods),
##    "uses": how often a bottle of pills or a roll of gauze can still be used (Medicine),
##    "made": a whole piece of furniture somebody moved, {"d": design, "s": size, "l": look, "r": seed}; "f" is then its own name, under
##    which Stash knows what is in it, and "inside" how many pounds that is,
##    "flame": how much is left in a lighter or a box of matches (Lighters), "door" and "at": the building a house key is for and where that is (Pockets),
##    "stuck": it still sticks in a dead zombie,
##    guns, magazines and ammo have more, see Guns,
##    "sp", "in" and "lb": which fish it is, how long and how heavy (Fish), "line" and "braid": what is on the reel of a fishing rod (Tackle),
##    "on": where on the player it is worn or hangs (Carry.SLOTS)}
## What they are: here for cars, the first tools and weapons, CarTools for more tools, ItemKinds for all the small things that lie about in the world, Gear for camping and army gear, Medicine for medical supplies and med kits, Foods for most cans, vegetables and fruit, and furniture light enough
## to carry (FurnitureCatalog, designs with "item": its pounds) is an item by the name of its design.

const FUEL_LB := 6.1                 ## a gallon of gasoline
const GALLONS := 5.0                 ## in a gas can
const OZ := 128.0                    ## fluid ounces in a gallon
const WATER_LB := 8.34               ## a gallon of water

## lb: [for a standard, a heavy-duty, a sports car] or one number. tool: it is kept, not used up. stack: several lie as one.
const GRADED := ["bulb", "spark_plugs", "fuel_filter", "bilge_pump"]      ## parts of any class that come in three qualities
const OUTBOARD := ["propeller", "impeller", "lower_unit"]                  ## these fit boats
const ALL := {
	"car_key": {"n": "Car key", "lb": 0.1, "tool": true, "look": ["key"]},
	# Tools.
	"screwdriver": {"n": "Screwdriver", "lb": 0.4, "tool": true, "look": ["tool", 0.24, 0, 0.013, "red"]},
	"wrench": {"n": "Wrench", "lb": 1.5, "tool": true, "look": ["wrench", 0.24]},
	"lug_wrench": {"n": "Lug wrench", "lb": 3.0, "tool": true, "look": ["cross", 0.42]},
	"jack": {"n": "Car jack", "lb": 7.0, "tool": true, "look": ["jack"]},
	"gas_can": {"n": "Gas can", "lb": 2.0, "tool": true, "look": ["gascan"]},
	"duct_tape": {"n": "Duct tape", "lb": 0.5, "stack": true, "look": ["ring", 0.06, 0.05, 0, "steel"]},
	"engine_parts": {"n": "Spare engine parts", "lb": 0.8, "stack": true, "look": ["parts"]},
	"spark_plugs": {"n": "spark plugs", "lb": 0.4, "look": ["box", 0.11, 0.05, 0.08, "bright"]},
	"fuel_filter": {"n": "fuel filter", "lb": 0.3, "look": ["bottle", 0.035, 0.11, 0, "white"]},
	"bilge_pump": {"n": "bilge pump", "lb": 1.6, "look": ["bottle", 0.055, 0.14, 0, "blue"]},
	"hull_patch": {"n": "Hull patch kit", "lb": 2.0, "stack": true, "look": ["box", 0.17, 0.06, 0.22, "bright"]},
	"bulb": {"n": "Car light bulb", "lb": 0.2, "look": ["bulb"]},
	# What the player starts with, see Carry.TOOLS.
	"fire_axe": {"n": "Fire axe", "lb": 5.9, "tool": true}, "shovel": {"n": "Shovel", "lb": 4.4, "tool": true},
	"pry_bar": {"n": "Pry bar", "lb": 4.1, "tool": true}, "pickaxe": {"n": "Pickaxe", "lb": 7.5, "tool": true}, "flashlight": {"n": "Flashlight", "lb": 0.8, "tool": true, "look": ["flashlight"]},
	# Parts, which fit one class of cars.
	# Of outboard motors: small ones, big ones.
	"propeller": {"n": "propeller", "lb": [2.2, 8.0], "look": ["cross", 0.30]},
	"impeller": {"n": "water pump", "lb": [0.8, 1.8], "look": ["bottle", 0.05, 0.08, 0, "dark"]},
	"lower_unit": {"n": "lower unit", "lb": [18.0, 38.0], "look": ["box", 0.16, 0.42, 0.20, "steel"]},
	"battery": {"n": "car battery", "lb": [33.0, 44.0, 37.0], "look": ["battery"]},
	"tire": {"n": "tire", "lb": [21.0, 34.0, 24.0], "look": ["tire"]},
	"brake": {"n": "brakes", "lb": [7.0, 11.0, 8.0], "look": ["brake"]},
	"suspension": {"n": "suspension", "lb": [13.0, 20.0, 14.0], "look": ["spring"]},
	"muffler": {"n": "muffler", "lb": [13.0, 19.0, 14.0], "look": ["muffler"]},
	"gas_tank": {"n": "gas tank", "lb": [19.0, 28.0, 21.0], "look": ["box", 0.75, 0.20, 0.45, "steel"]},
	"hood": {"n": "hood", "lb": [34.0, 46.0, 32.0], "look": ["panel", 1.30, 0.05, 1.0, "bright"]},
	"trunk_lid": {"n": "trunk lid", "lb": [30.0, 44.0, 26.0], "look": ["panel", 1.25, 0.05, 0.75, "bright"]},
	"door": {"n": "car door", "lb": [44.0, 58.0, 42.0], "look": ["panel", 1.05, 0.10, 0.95, "bright"]},
	"window": {"n": "car window", "lb": [7.0, 9.0, 7.0], "look": ["panel", 0.80, 0.006, 0.42, "glass"]},
	"windshield": {"n": "windshield", "lb": [25.0, 34.0, 23.0], "look": ["panel", 1.30, 0.008, 0.70, "glass"]},
	"rear_window": {"n": "rear window", "lb": [18.0, 24.0, 17.0], "look": ["panel", 1.20, 0.008, 0.50, "glass"]},
}


## {"n": name, "lb": pounds, ...} of what is called `id`.
static func info(id: String) -> Dictionary:
	if ALL.has(id):
		return ALL[id]
	if Guns.known(id):
		return Guns.info(id)
	if ItemKinds.ALL.has(id):
		return ItemKinds.ALL[id]
	if Gear.ALL.has(id):
		return Gear.ALL[id]
	if Medicine.ALL.has(id):
		return Medicine.ALL[id]
	if CarTools.ALL.has(id):
		return CarTools.ALL[id]
	if Tackle.ALL.has(id):
		return Tackle.ALL[id]
	if id == "pack_straps":
		return Gear.STRAPS
	if Foods.kinds.has(id):
		return Foods.kinds[id]
	if FurnitureCatalog.has(id):
		var d := FurnitureCatalog.design(id)
		if d.has("item"):
			return {"n": String(d.n)[0].to_upper() + String(d.n).substr(1), "lb": float(d.item), "piece": true, "wall": d.has("hang")}
		return {"n": String(d.n)[0].to_upper() + String(d.n).substr(1), "lb": 60.0, "wall": d.has("hang")}
	return {"n": id.capitalize(), "lb": 1.0}


static func known(id: String) -> bool:
	return ALL.has(id) or Guns.known(id) or ItemKinds.ALL.has(id) or Gear.ALL.has(id) or Medicine.ALL.has(id) or CarTools.ALL.has(id) or Tackle.ALL.has(id) or Foods.kinds.has(id) or FurnitureCatalog.has(id)


static func make(id: String, more := {}) -> Dictionary:
	var it := {"id": id}
	it.merge(more)
	mend(it)
	if Hearths.ITEMS.has(id) and not it.has("heat"):
		it["heat"] = Hearths.fresh(id, int(it.get("v", 0)))
	if id == Sewing.THREAD and not it.has("cond"):
		it["cond"] = 100.0
	if info(id).get("stack", false) and not it.has("n"):
		it["n"] = 1
	return it


static func fits_a_class(id: String) -> bool:
	return info(id).lb is Array


## With everything that is in it.
static func weight(it: Dictionary) -> float:
	if it.has("made"):
		return FurnitureCatalog.heft(FurnitureCatalog.design(it.made.d), it.made.s) + float(it.get("inside", 0.0))
	if Guns.known(it.id):
		return Guns.weight(it)
	var w: Variant = info(it.id).lb
	var one: float = w[it.get("class", 0)] if w is Array else w
	if Fish.is_a(it):
		one = it.lb
	var sum := one * int(it.get("n", 1))
	if ItemKinds.VESSELS.has(it.id):
		var l := liquid(it)
		sum = dry(it.id) + float(l.oz) * per_oz(l.k)
	if it.has("cooked"):
		sum = Cooking.grams(it) * Cooking.gain(it) / Foods.GRAMS
	elif it.has("left"):
		sum = maxf(sum - Foods.eaten(it), 0.02)
	if it.has("full"):
		sum -= Cooking.used(it)
	if it.has("holds"):
		sum += weight_of(it.holds)
	if it.has("heat"):
		# A camp stove with its bottle of gas and what stands on it.
		sum += weight_of([it.heat.get("tank", {})].filter(func(o): return not o.is_empty()) + (it.heat.pots as Array).filter(func(o): return not o.is_empty()))
	return sum


static func weight_of(list: Array) -> float:
	var sum := 0.0
	for it: Dictionary in list:
		sum += weight(it)
	return sum


static func title(it: Dictionary) -> String:
	var what := info(it.id)
	var n: String = what.n
	if Books.is_a(it):
		return Books.title(it)
	if Fish.is_a(it) and not it.has("dish"):
		return Fish.title(it)
	if PaperMaps.is_a(it):
		return PaperMaps.title(it)
	if PaperMaps.INKS.has(it.id):
		return PaperMaps.pen_title(it)
	if it.has("made"):
		return FurnitureCatalog.title(FurnitureCatalog.design(it.id), it.made.l) + (", no mattress" if it.made.l.has("bare") else "")
	if what.get("piece", false) and it.has("of"):
		return FurnitureCatalog.title(FurnitureCatalog.design(it.id), it.of.l)
	if fits_a_class(it.id):
		n = "%s %s" % [(["small outboard", "big outboard"] if it.id in OUTBOARD else CarCatalog.CLASSES)[it.get("class", 0)], n]
		n = n[0].to_upper() + n.substr(1)
	elif it.id in GRADED:
		n = n[0].to_upper() + n.substr(1)
	elif it.id == "car_key" and it.has("title"):
		n = "Key: %s" % it.title
	elif it.has("title"):
		n = it.title
	elif it.has("dish"):
		n = it.dish
	elif Foods.PACKS.has(it.id) and Foods.menu(it)[0] != "":
		n = "%s, %s" % [n, Foods.menu(it)[0]]
	elif it.has("oz") and ItemKinds.VESSELS.has(it.id):
		# A bottle of soda with something else in it, or nothing, is only a bottle.
		var v: Array = ItemKinds.VESSELS[it.id]
		if v[1] != "" and liquid(it).k != v[1]:
			n = v[2]
	return n


## A title in the middle of a sentence: "cooking pot", but "Coalman camp stove".
static func low(title_: String) -> String:
	return title_ if title_.begins_with("Coalman") or title_.begins_with("JetBroil") else title_.to_lower()


## Where on somebody it goes: "pack" (a bag on the back), "back" (a long weapon), "belt" (a small one), "waist" and "chest"
## (Gear: bags on a belt, vests with pockets), or "".
static func slot(id: String) -> String:
	if Guns.is_gun(id):
		return "back" if Guns.long({"id": id}) else "belt"
	return "pack" if ItemKinds.PACKS.has(id) else "back" if id in ItemKinds.ON_BACK else "belt" if id in ItemKinds.ON_BELT else "waist" if Gear.WAIST.has(id) else "chest" if Gear.CHEST.has(id) else ""


## What there is to know about it: where it is worn, how good it is, how full, how many.
static func note(it: Dictionary) -> String:
	var n := _note(it)
	if not it.has("on"):
		return n
	var where := "on your back" if it.on == "back" else "on your belt" if String(it.on).begins_with("belt") else "worn"
	if where == "worn" and less_of(it) > 0.0:
		where = "worn   weight -%d %%" % roundi(less_of(it) * 100.0)
	return where if n == "" or n.begins_with("holds") else "%s   %s" % [where, n]


## The share of the weight of what is in it that a pack, a belt or a vest takes off who wears it.
static func less(id: String) -> float:
	return float(ItemKinds.PACKS.get(id, Gear.WAIST.get(id, Gear.CHEST.get(id, 0.0))))


## The same for one of them: a better one carries better, a worn one worse.
static func less_of(it: Dictionary) -> float:
	return minf(less(it.id) * Stars.by(it, [0.88, 1.0, 1.10]) * lerpf(0.4, 1.0, Stars.fit(it)), 0.9)


static func _note(it: Dictionary) -> String:
	if Books.is_a(it):
		return Books.note(it)
	if PaperMaps.is_a(it):
		return PaperMaps.note(it)
	if it.get("stuck", false):
		return "sticks out of the body"
	if Lighters.has(it.id):
		return Lighters.note(it)
	if it.has("shines"):
		return "used up" if Gear.burnt(it) else "on"
	if Cooking.is_pot(it.id):
		return Cooking.says(it)
	if Cooking.is_fuel(it.id):
		return "%d %%" % roundi(Cooking.full(it) * 100.0) if Cooking.full(it) < 0.995 else "full"
	if it.has("heat") and not (it.heat.get("tank", {}) as Dictionary).is_empty():
		return "gas %d %%" % roundi(Cooking.full(it.heat.tank) * 100.0)
	if Guns.known(it.id):
		var g := Guns.note(it)
		return g if int(it.get("n", 1)) <= 1 else "x %d" % int(it.n)
	if ItemKinds.VESSELS.has(it.id):
		var v: Array = ItemKinds.VESSELS[it.id]
		var l := liquid(it)
		if float(l.oz) < 0.05:
			return "empty"
		var much := amount(l.oz, v[0])
		if Foods.drink(it):
			much += "   " + Foods.note(it)
		return much if l.k == v[1] else "%s   %s" % [ItemKinds.LIQUIDS[l.k].n, much]
	if Fish.whole(it) and not it.has("dish"):
		return Fish.size_of(it) + "   " + Foods.note(it)
	if Foods.has(it.id):
		return Foods.note(it)
	if Tackle.is_rod(it.id):
		return Tackle.note(it)
	if Medicine.USES.has(it.id):
		return Medicine.note(it)
	if it.has("holds") and not (it.holds as Array).is_empty():
		return "%s / %d lb" % [_short(weight_of(it.holds)), int(cap_of(it))]
	if cap(it.id) > 0.0:
		return "holds %d lb" % int(cap_of(it))
	if it.has("cond"):
		return "worn out" if Stars.worn_out(it) else "%d%%" % ceili(it.cond)
	if int(it.get("n", 1)) > 1:
		return "x %d" % int(it.n)
	return ""


# ------------------------------------------------------------------ boxes and bags

## How many pounds of things go into it, 0 if it is no box or bag.
static func cap(id: String) -> float:
	return float(_holds(id)[0])


## The same for one of them: more goes into a better bag. (Pots are measured by what boils in them.)
static func cap_of(it: Dictionary) -> float:
	return cap(it.id) * (1.0 if Cooking.is_pot(it.id) else Stars.by(it, Stars.HOLDS))


## [pounds, longest thing in it]
static func _holds(id: String) -> Array:
	return ItemKinds.HOLDS.get(id, Medicine.HOLDS.get(id, [0.0, 0.0]))


## Is it a box or a bag that somebody looks into? A pot only is while it stands on a stove or has food in it.
static func opens(it: Dictionary) -> bool:
	return cap(it.id) > 0.0 and (not Cooking.is_pot(it.id) or it.has("heats") or not (it.get("holds", []) as Array).is_empty())


## The things in a box or a bag: its own list, to change.
static func inside(it: Dictionary) -> Array:
	if not it.has("holds"):
		it["holds"] = []
	return it.holds


## Why something can't go into a box or bag, "" if it can.
static func no_room(bag: Dictionary, it: Dictionary) -> String:
	var name_ := title(bag).to_lower()
	if is_same(bag, it) or within(it, bag):
		return "It can't go into itself."
	if Cooking.is_pot(bag.id):
		return Cooking.why_not(it, bag)
	if cap(it.id) >= cap(bag.id):
		return "The %s is too small for that." % name_
	if weight_of(inside(bag)) + weight(it) > cap_of(bag) + 0.01:
		return "There is no room for it in the %s." % name_
	if (ItemLooks.of(it).box as AABB).get_longest_axis_size() > float(_holds(bag.id)[1]) + 0.005:
		return "It is too big for the %s." % name_
	return ""


## Is `it` somewhere inside `bag`?
static func within(bag: Dictionary, it: Dictionary) -> bool:
	for o: Dictionary in bag.get("holds", []):
		if is_same(o, it) or within(o, it):
			return true
	return false


## A list and all that is in the boxes and bags in it.
static func all_in(list: Array) -> Array:
	var out := []
	for it: Dictionary in list:
		out.append(it)
		if it.has("holds"):
			out.append_array(all_in(it.holds))
	return out


# ------------------------------------------------------------------ bottles, jugs and cups

## What is in a bottle: {"k": which of ItemKinds.LIQUIDS or "", "oz": fluid ounces}.
static func liquid(it: Dictionary) -> Dictionary:
	if not ItemKinds.VESSELS.has(it.id):
		return {"k": "", "oz": 0.0}
	var v: Array = ItemKinds.VESSELS[it.id]
	if it.has("oz"):
		return {"k": String(it.get("liq", "")) if float(it.oz) > 0.005 else "", "oz": float(it.oz)}
	return {"k": v[1], "oz": float(v[0]) if v[1] != "" else 0.0}


## How many fluid ounces of this still go in: none if something else is in it.
static func room(it: Dictionary, kind: String) -> float:
	if not ItemKinds.VESSELS.has(it.id):
		return 0.0
	var l := liquid(it)
	return 0.0 if l.k != "" and l.k != kind else float(ItemKinds.VESSELS[it.id][0]) - float(l.oz)


## Pours in as much of `oz` as goes; returns how much that was.
static func pour_in(it: Dictionary, kind: String, oz: float) -> float:
	var goes := clampf(oz, 0.0, room(it, kind))
	if goes > 0.0:
		it["oz"] = float(liquid(it).oz) + goes
		it["liq"] = kind
	return goes


## Pours out up to `oz`; returns how much came.
static func pour_out(it: Dictionary, oz: float) -> float:
	var l := liquid(it)
	var comes := clampf(oz, 0.0, float(l.oz))
	if comes > 0.0 or not it.has("oz"):
		it["liq"] = l.k
		it["oz"] = float(l.oz) - comes
	return comes


## Gallons of gasoline in it.
static func gas(it: Dictionary) -> float:
	var l := liquid(it)
	return float(l.oz) / OZ if l.k == "gas" else 0.0


## Something with this much of a liquid in it, in gallons.
static func filled(id: String, kind: String, gallons: float) -> Dictionary:
	var it := make(id, {"oz": 0.0})
	pour_in(it, kind, gallons * OZ)
	return it


## What it weighs with nothing in it.
static func dry(id: String) -> float:
	var v: Array = ItemKinds.VESSELS[id]
	var lb: float = info(id).lb
	return lb if v[1] == "" else maxf(lb - float(v[0]) * per_oz(v[1]), maxf(lb * 0.06, 0.02))


## Pounds of a fluid ounce.
static func per_oz(kind: String) -> float:
	return float(ItemKinds.LIQUIDS.get(kind, {}).get("lb", WATER_LB)) / OZ


## "12 / 20 oz", "2.5 / 5 gal", or only how much if it is full.
static func amount(oz: float, most: float) -> String:
	var gal := most >= OZ - 0.5
	var have := _short(oz / OZ if gal else oz)
	var full := _short(most / OZ if gal else most)
	return "%s%s %s" % [have, "" if oz >= most - 0.05 else " / " + full, "gal" if gal else "oz"]


static func _short(x: float) -> String:
	return ("%.1f" % x).trim_suffix(".0")


## Things written down by an earlier version of the game: gas was "fuel", in gallons.
static func mend(it: Dictionary) -> void:
	if it.has("fuel"):
		it["liq"] = "gas"
		it["oz"] = float(it.fuel) * OZ
		it.erase("fuel")
	Guns.mend(it)
	for o: Dictionary in it.get("holds", []):
		mend(o)


## Adds one to a list. Things that stack lie together, if they are equally good.
static func add(list: Array, it: Dictionary) -> void:
	if Guns.is_ammo(it.id):              # what is left of two boxes goes into one
		var box: int = Guns.LOADS[it.id].box
		for have: Dictionary in list:
			if have.id == it.id and Stars.of(have) == Stars.of(it) and int(have.get("rounds", box)) < box and int(have.get("n", 1)) == 1 and int(it.get("n", 1)) == 1:
				var goes := mini(box - int(have.rounds), int(it.get("rounds", box)))
				have.rounds = int(have.rounds) + goes
				it["rounds"] = int(it.get("rounds", box)) - goes
				if it.rounds <= 0:
					return
	if info(it.id).get("stack", false):
		for have: Dictionary in list:
			if have.id == it.id and Stars.of(have) == Stars.of(it):
				have.n = int(have.n) + int(it.n)
				return
	list.append(it)


static func has(list: Array, id: String) -> bool:
	return list.any(func(it): return it.id == id)


static func count(list: Array, id: String) -> int:
	var sum := 0
	for it: Dictionary in list:
		if it.id == id:
			sum += int(it.get("n", 1))
	return sum


## Takes `n` of a thing that stacks out of a list, the best of it first. Says no if there are fewer.
static func use(list: Array, id: String, n := 1) -> bool:
	if count(list, id) < n:
		return false
	var some := list.filter(func(it): return it.id == id)
	some.sort_custom(func(a, b): return Stars.of(a) > Stars.of(b))
	for it: Dictionary in some:
		var goes := mini(n, int(it.get("n", 1)))
		n -= goes
		it["n"] = int(it.get("n", 1)) - goes
		if it.n <= 0:
			for q in list.size():
				if is_same(list[q], it):
					list.remove_at(q)
					break
	return true
