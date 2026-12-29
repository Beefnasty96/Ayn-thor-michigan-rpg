class_name Lighters
extends RefCounted
## Lighters and matches, and how long they last. A disposable one is thrown away when it is empty. The others are filled again: a Zappo with
## lighter fluid (or gasoline, if there is nothing better), a torch lighter with butane out of the canister of a JetBroil stove.
## They light fires (Hearths), and lit in the hand or put down they give a little light (Gear.LIGHTS).
## In an item "flame" is how much is left in it, 0 to 1: without it, it is full. While it burns "shines" is when it was lit.

## "burns": seconds a full one burns. "strike": how many of those it takes to light a fire. "fills": what it is filled with ("" for never), and
## "takes": how much of that, fluid ounces or the share of a canister. "stays": it goes on burning when nobody holds it.
const ALL := {
	"lighter": {"burns": 720.0, "strike": 12.0, "fills": ""},
	"torch_lighter": {"burns": 360.0, "strike": 6.0, "fills": "butane", "takes": 0.025},
	"zappo_lighter": {"burns": 480.0, "strike": 8.0, "fills": "fluid", "takes": 0.25, "stays": true},
	"matches": {"burns": 0.0, "count": 32, "fills": ""},
}
const CAN := "butane_can"
const FLUID := "lighter_fluid"       ## the can, and what is in it
const LOW := 0.004                   ## less than this is nothing


static func has(id: String) -> bool:
	return ALL.has(id)


static func is_lighter(id: String) -> bool:
	return ALL.has(id) and float(ALL[id].burns) > 0.0


## How much is left in it now, 0 to 1.
static func level(it: Dictionary) -> float:
	var x := float(it.get("flame", 1.0))
	if it.has("shines") and is_lighter(it.id):
		x -= maxf(Foods.clock - float(it.shines), 0.0) / float(ALL[it.id].burns)
	return x if x > LOW else 0.0


static func empty(it: Dictionary) -> bool:
	return level(it) <= 0.0


static func burning(it: Dictionary) -> bool:
	return is_lighter(it.id) and it.has("shines") and not empty(it)


## Puts it out, and writes down what is left in it.
static func put_out(it: Dictionary) -> void:
	if is_lighter(it.id) and it.has("shines"):
		it["flame"] = level(it)
		it.erase("shines")


## Somebody lets go of it: most lighters only burn while a thumb is on them.
static func let_go(it: Dictionary) -> void:
	if is_lighter(it.id) and not ALL[it.id].get("stays", false):
		put_out(it)


## Lights it, or puts it out. Says why not, or "".
static func switch(it: Dictionary) -> String:
	it.erase("of")                       # (lit it is another model than the one it was in the shop)
	if burning(it):
		put_out(it)
		return ""
	put_out(it)
	if empty(it):
		return "It is empty." if ALL[it.id].fills == "" else "It is empty. It takes %s." % _food(it.id)
	it["shines"] = Foods.clock
	return ""


static func _food(id: String) -> String:
	return "lighter fluid" if ALL[id].fills == "fluid" else "a butane canister"


## Some that was used before.
static func used(it: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if has(it.id):
		it["flame"] = 0.0 if it.id != "matches" and rng.randf() < 0.07 else snappedf(rng.randf_range(0.08, 0.95), 0.01)
	return it


# ------------------------------------------------------------------ lighting a fire

## What somebody would light a fire with, of all they carry, or {}: what burns already, then what there is most of in the world.
static func best(carry: Carry) -> Dictionary:
	var all := carry.every()
	for it: Dictionary in all:
		if burning(it):
			return it
	for id: String in Cooking.LIGHTS:
		for it: Dictionary in all:
			if it.id == id and not (has(id) and empty(it)):
				return it
	return {}


## Lights something with it. True if there was anything to light it with. An empty matchbox is thrown away.
static func strike(carry: Carry) -> bool:
	var it := best(carry)
	if it.is_empty():
		return false
	if not has(it.id):
		return true                      # sparks never run out
	if it.id == "matches":
		it["flame"] = maxf(level(it) - 1.0 / float(ALL.matches.count), 0.0)
		if matches(it) <= 0:
			carry.take_out(it)
		return true
	var was := burning(it)
	put_out(it)
	it["flame"] = maxf(level(it) - float(ALL[it.id].strike) / float(ALL[it.id].burns), 0.0)
	if was and not empty(it):
		it["shines"] = Foods.clock
	return true


static func matches(it: Dictionary) -> int:
	return roundi(level(it) * float(ALL.matches.count))


# ------------------------------------------------------------------ filling them

## Can this be filled from that?
static func _feeds(from: Dictionary, id: String) -> bool:
	match String(ALL[id].fills):
		"butane":
			return from.id == CAN and Cooking.full(from) >= float(ALL[id].takes) * 0.5
		"fluid":
			return Items.liquid(from).k in [FLUID, "gas"] and float(Items.liquid(from).oz) >= 0.02
	return false


## What somebody carries to fill this one with, lighter fluid before gasoline, or {}.
static func source(id: String, all: Array) -> Dictionary:
	var gas := {}
	for from: Dictionary in all:
		if _feeds(from, id):
			if Items.liquid(from).k != "gas":
				return from
			gas = from
	return gas


## Fills it up. Says what happened.
static func fill(it: Dictionary, from: Dictionary) -> String:
	put_out(it)
	it.erase("of")
	var name_ := Items.title(it)
	var needs := (1.0 - level(it)) * float(ALL[it.id].takes)
	if ALL[it.id].fills == "butane":
		var had := Cooking.full(from)
		from["full"] = maxf(had - needs, 0.0)
		it["flame"] = clampf(level(it) + minf(needs, had) / float(ALL[it.id].takes), 0.0, 1.0)
		return "The %s is full of butane again." % name_.to_lower() if level(it) > 0.99 else "That was all the butane there was."
	var gas: bool = Items.liquid(from).k == "gas"
	var got := Items.pour_out(from, needs)
	it["flame"] = clampf(level(it) + got / float(ALL[it.id].takes), 0.0, 1.0)
	if level(it) < 0.99:
		return "That was all of it."
	return "The %s is full. It stinks of gasoline, but it burns." % name_ if gas else "The %s is full again." % name_


## Is this something lighters are filled from?
static func is_source(it: Dictionary) -> bool:
	return it.id == CAN or it.id == FLUID


## The lighter among all these that needs what is in this can the most, or {}.
static func thirsty(from: Dictionary, all: Array) -> Dictionary:
	var out := {}
	for it: Dictionary in all:
		if is_lighter(it.id) and level(it) < 0.97 and _feeds(from, it.id) and (out.is_empty() or level(it) < level(out)):
			out = it
	return out


# ------------------------------------------------------------------ in the lists

## The word for what the button does with it, "" if it isn't about lighters.
static func does(it: Dictionary, all: Array) -> String:
	if is_source(it):
		return "Fill a lighter" if not thirsty(it, all).is_empty() else ""
	if not is_lighter(it.id):
		return ""
	if burning(it):
		return "Put it out"
	return "Fill it" if empty(it) and ALL[it.id].fills != "" and not source(it.id, all).is_empty() else "Light it"


## Does it. Says what happened, or "" when one sees it.
static func use(it: Dictionary, all: Array) -> String:
	if is_source(it):
		var dry := thirsty(it, all)
		return "You have no lighter that needs it." if dry.is_empty() else fill(dry, it)
	if empty(it) and ALL[it.id].fills != "":
		put_out(it)
		var from := source(it.id, all)
		if not from.is_empty():
			return fill(it, from)
	return switch(it)


static func note(it: Dictionary) -> String:
	if it.id == "matches":
		return "%d left" % matches(it)
	if empty(it):
		return "empty"
	return ("lit   " if it.has("shines") else "") + ("full" if level(it) > 0.995 else "%d %%" % maxi(roundi(level(it) * 100.0), 1))


static func about(it: Dictionary) -> String:
	match String(it.id):
		"matches":
			return "Each one lights one fire."
		"lighter":
			return "Lights about %d fires, or burns %d minutes. It can't be filled again." % [int(ALL.lighter.burns / ALL.lighter.strike), int(ALL.lighter.burns / 60.0)]
		"zappo_lighter":
			return "Filled with lighter fluid, or with gasoline if you must. Goes on burning where you put it down."
		"torch_lighter":
			return "A hot blue flame. Filled from a butane canister, the kind a JetBroil stove burns."
		FLUID:
			return "Fills a Zappo lighter about %d times." % roundi(float(Items.liquid(it).oz) / float(ALL.zappo_lighter.takes))
	return ""
