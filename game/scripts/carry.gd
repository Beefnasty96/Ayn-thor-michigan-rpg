class_name Carry
extends Node
## What the player has on them, by weight. Bags and boxes among it have things of their own in them (Items.inside()): those weigh as
## much as anything else, and tools, keys and gas in them can be used from there.
## As in Project Zomboid some of it can be worn: a pack on the back, which takes a share of the weight off what is in it (ItemKinds.PACKS),
## one long weapon across the back (ON_BACK), two small ones on the belt (ON_BELT), a bag round the waist and a vest or rig on the chest
## (Gear.WAIST and CHEST: each takes its share of the weight off what is in it). The item says where it is in "on". What is worn
## or hangs there weighs less than in the hands.

signal changed

const TOOLS := ["pistol", "fire_axe", "shovel", "pry_bar", "pickaxe", "flashlight"]      ## what the hands can use: these must not be in a bag
const SLOTS := ["pack", "chest", "waist", "back", "belt1", "belt2"]
const WORN := 0.3                    ## of its weight, for what is worn or hangs on somebody

var player: Player
var reader: BookReader                   ## reads what is in the lists
var maps: MapReader                  ## unfolds the maps in the lists
var eater: Eater                     ## eats and opens what is in the lists
var mender: Mender                   ## cuts clothes up, washes and sews them
var list: Array = []


## What everybody starts with.
func begin() -> void:
	list = []
	for id: String in TOOLS:
		list.append(Items.make(id))
	list[0].merge({"mag": Guns.full_mag("mag_1911", "ammo_45"), "chamber": "ammo_45"}, true)
	first_rounds()
	first_tackle()
	_hand_gun(list[0])
	hang_first()


## Two more magazines and a box: with these everybody starts, and whoever played when reloading took nothing gets them now.
func first_rounds() -> void:
	for _k in 2:
		list.append(Guns.full_mag("mag_1911", "ammo_45"))
	list.append(Items.make("ammo_45"))


## A pole and what it takes to catch the first fish: with these everybody starts, and whoever played before there was fishing gets them now.
func first_tackle() -> void:
	list.append(Items.make("cane_pole"))
	list.append(Items.make("tackle_tray", {"holds": [Items.make("fish_hooks", {"n": 6}), Items.make("nightcrawlers", {"n": 12}), Items.make("bobber")]}))


## The pistol into a holster on the belt, the axe on the back: how everybody starts, and whoever played before there were such places.
func hang_first() -> void:
	for id: String in ["pistol", "fire_axe"]:
		for it: Dictionary in list:
			if it.id == id:
				put_on(it)
				break
	tell()


## What they had on them in an earlier game.
func wear(list_: Array) -> void:
	list = list_
	var taken := {}
	for it: Dictionary in list:
		var on := String(it.get("on", ""))
		if on != "" and (taken.has(on) or not on in SLOTS or Items.slot(it.id) != on.rstrip("12")):
			it.erase("on")
		taken[on] = true
	_hand_gun(guns()[0] if not guns().is_empty() else {})
	tell()


func limit() -> float:
	return player.stamina.carry_limit()


## Pounds that weigh on the player.
func weight() -> float:
	var sum := 0.0
	for it: Dictionary in list:
		sum += load_of(it)
	return sum


## What one of the things in the list weighs on the player, with all that is in it.
func load_of(it: Dictionary) -> float:
	if not it.has("on"):
		return Items.weight(it)
	var inside := Items.weight_of(it.get("holds", []))
	return (Items.weight(it) - inside) * WORN + inside * eases(it)


## How much of the weight of a thing counts once it is in this bag: less in the pack on the back, the vest and the belt, and in whatever
## is in those.
func eases(bag: Dictionary) -> float:
	for slot: String in ["pack", "chest", "waist"] if not bag.is_empty() else []:
		var on := worn(slot)
		if not on.is_empty() and (is_same(on, bag) or Items.within(on, bag)):
			return 1.0 - Items.less_of(on)
	return 1.0


## How much of what goes for a part of the body the vest on it stops, 0 to 1.
func armor(part: String) -> float:
	var on := worn("chest")
	return minf(float(Gear.STOPS.get(on.id, 0.0)) / 100.0 * Stars.by(on, [0.85, 1.0, 1.08]) * Stars.fit(on), 0.97) if part in Gear.COVERED and not on.is_empty() else 0.0


## Something struck the vest there: that wears it out.
func struck(part: String) -> void:
	if part in Gear.COVERED and Gear.STOPS.has(worn("chest").get("id", "")):
		Stars.use(worn("chest"))


## They walked for so many seconds with this on them: what is worn and has something in it wears out by and by.
func walked(seconds: float) -> void:
	for slot: String in ["pack", "waist"]:
		var on := worn(slot)
		if not on.is_empty() and not (on.get("holds", []) as Array).is_empty():
			Stars.use(on, seconds / 3600.0)


## The best of these things they have, by which it is and then by how good it is.
func best(ids: Array) -> Dictionary:
	return Stars.best(every(), ids)


## A tool was used so many times. What breaks (Stars.BREAKS) is gone then: says so.
func wear_tool(it: Dictionary, times := 1.0) -> void:
	if Stars.use(it, times):
		take_out(it)
		player.said.emit("Your %s broke." % Items.low(Items.title(it)))


## Uses up some of a thing and returns the stars (0 to 2) of the first of it, or -1 if there is not enough.
func use_best(id: String, n := 1) -> int:
	var q := -1
	for it: Dictionary in every():
		if it.id == id:
			q = maxi(q, Stars.of(it))
	return q if use(id, n) else -1


## into: the bag among what they carry that it would go into.
func room_for(it: Dictionary, into := {}) -> bool:
	return weight() + Items.weight(it) * eases(into) <= limit() + 0.01


# ------------------------------------------------------------------ worn and hung

## What is in one of SLOTS, or {}.
func worn(slot: String) -> Dictionary:
	for it: Dictionary in list:
		if it.get("on", "") == slot:
			return it
	return {}


## Puts on one of the things in the list, or hangs it on the back or the belt. Says why not, or "". What was in its place before
## comes off; the belt has two places.
func put_on(it: Dictionary) -> String:
	var why := no_place(it.id)
	if why != "":
		return why
	if not list.any(func(o): return is_same(o, it)):
		return "Take it out first."
	if it.has("on"):
		return ""
	var to := Items.slot(it.id)
	if to == "belt":
		to = "belt1" if worn("belt1").is_empty() else "belt2"
	worn(to).erase("on")
	it["on"] = to
	tell()
	return ""


## Why a thing like this can't be put on now, or "".
func no_place(id: String) -> String:
	var to := Items.slot(id)
	if to == "":
		return "That can't be worn or hung on you."
	if to == "belt" and not worn("belt1").is_empty() and not worn("belt2").is_empty():
		return "Both places on your belt are taken. Take one of them off first."
	return ""


func take_off(it: Dictionary) -> void:
	it.erase("on")
	tell()


## The list with what is worn first, for showing it.
func in_order() -> Array:
	var out := SLOTS.map(worn).filter(func(it): return not it.is_empty())
	out.append_array(list.filter(func(it): return not it.has("on")))
	return out


## "backpack, chest, waist, back, belt x 2": the places nothing is on.
func free_places() -> String:
	var names := []
	if worn("pack").is_empty():
		names.append("backpack")
	for slot: String in ["chest", "waist"]:
		if worn(slot).is_empty():
			names.append(slot)
	if worn("back").is_empty():
		names.append("back")
	var belt := int(worn("belt1").is_empty()) + int(worn("belt2").is_empty())
	if belt > 0:
		names.append("belt" if belt == 1 else "belt x 2")
	return ", ".join(names)


func take(it: Dictionary) -> bool:
	if not room_for(it):
		return false
	Items.add(list, it)
	tell()
	return true


func drop(it: Dictionary) -> void:
	sync()
	_out_of(list, it)
	tell()


## Everything, also what is in the bags.
func every() -> Array:
	return Items.all_in(list)


## What the hands use must not be in a bag; anything else may be.
func has(id: String) -> bool:
	return Items.has(list if id in TOOLS else every(), id)


func count(id: String) -> int:
	return Items.count(every(), id)


func use(id: String, n := 1) -> bool:
	if Items.count(every(), id) < n:
		return false
	# The best first, wherever it is: out of the hands before out of a bag.
	var lists := [list]
	for it: Dictionary in every():
		if it.has("holds"):
			lists.append(it.holds)
	for q: int in [Stars.QUALITY, Stars.MID, Stars.CHEAP]:
		for from: Array in lists:
			for it: Dictionary in from.duplicate():
				if n <= 0 or it.id != id or Stars.of(it) != q:
					continue
				var goes := mini(n, int(it.get("n", 1)))
				n -= goes
				it["n"] = int(it.get("n", 1)) - goes
				if it.n <= 0:
					_out_of(from, it)
	tell()
	return true


func key_for(car: String) -> bool:
	return every().any(func(it): return it.id == "car_key" and it.get("car", "") == car)


## The key of a building ("i_j_n" as in Openings).
func door_key(house: String) -> bool:
	return every().any(func(it): return it.id == "house_key" and it.get("door", "") == house)


## Takes something out of wherever it is on the player.
func take_out(it: Dictionary) -> void:
	sync()
	_out_of(list, it)
	tell()


func _out_of(from: Array, it: Dictionary) -> bool:
	for k in from.size():
		if is_same(from[k], it):
			from.remove_at(k)
			it.erase("on")
			Lighters.let_go(it)
			return true
		if from[k].has("holds") and _out_of(from[k].holds, it):
			return true
	return false


## Something to carry gas in: the one with the most in it, or the one with the most room for it. A gas can before a bottle.
func can(full: bool) -> Dictionary:
	var best := {}
	var most := 0.0
	for it: Dictionary in every():
		var g := Items.gas(it) if full else Items.room(it, "gas") / Items.OZ
		if g < 0.01:
			continue
		if it.id == "gas_can":
			g += 100.0
		if g > most:
			most = g
			best = it
	return best


## Before somebody looks at the items: what they are is written in them (once the pistol kept count of its own rounds).
func sync() -> void:
	pass


## The guns that can be taken into the hands: all but those in bags. What hangs on the player comes first.
func guns() -> Array:
	return in_order().filter(func(it): return Guns.is_gun(it.id))


func _hand_gun(it: Dictionary) -> void:
	if player.gun != null and not is_same(player.gun.item, it):
		player.gun.wield(it)


## After something came or went: strength and stamina want to know, and what is no longer there can't be in the hands.
func tell() -> void:
	player.stamina.loads["tools"] = weight()
	player.keep_only(self)
	changed.emit()
