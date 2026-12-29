class_name Medicine
extends RefCounted
## Medical supplies and the kits they come in: what they are, what they are good for, and what a treatment uses up. BodyHealth knows what a
## wound needs; this knows what the player has for it, in their hands and in the bags and kits they carry. How they look is in GearMaker (_g_...),
## where they lie in MedLoot.
##
## Who has no bandage can tie on a strip of cloth: that stops the blood, but it is not clean. Who has nothing to disinfect a wound with can
## rinse it with water, which helps less. All else needs the right thing.

## n, lb, look, stack: see Items.
const ALL := {
	"bandage": {"n": "Sterile bandage", "lb": 0.05, "stack": true, "look": ["gear", "bandage"]},
	"trauma_dressing": {"n": "Trauma dressing", "lb": 0.2, "stack": true, "look": ["gear", "trauma_dressing"]},
	"antiseptic_wipe": {"n": "Antiseptic wipe", "lb": 0.01, "stack": true, "look": ["gear", "antiseptic_wipe"]},
	"splint": {"n": "Splint", "lb": 0.25, "stack": true, "look": ["gear", "splint"]},
	"tweezers": {"n": "Tweezers", "lb": 0.05, "tool": true, "look": ["gear", "tweezers"]},
	"sleeping_pills": {"n": "Bottle of sleeping pills", "lb": 0.1, "shelf": "g_meds", "look": ["gear", "sleeping_pills"]},
	# What they come in. (The soft red kit, the army's pouch and the medic's bag are in Gear, the fire department's bag in ItemKinds.)
	"med_kit": {"n": "Med kit", "lb": 3.0, "look": ["gear", "med_kit"]},
	"wall_med_kit": {"n": "Steel med kit", "lb": 3.5, "wall": true, "look": ["gear", "wall_med_kit"]},
	"car_med_kit": {"n": "Car first aid kit", "lb": 0.5, "look": ["gear", "car_med_kit"]},
}
## [pounds, longest thing in m], as ItemKinds.HOLDS.
const HOLDS := {"med_kit": [12.0, 0.36], "wall_med_kit": [8.0, 0.30], "car_med_kit": [2.5, 0.20], "trauma_bag": [26.0, 0.55]}
## All that is a med kit: never empty when it is found.
const KITS := ["first_aid_kit", "army_first_aid", "medic_bag", "trauma_bag", "med_kit", "wall_med_kit", "car_med_kit"]

## How often something can be used that isn't gone after once.
const USES := {"bandage_box": 5, "gauze": 3, "medical_supplies": 6, "painkillers": 12, "pill_bottle": 8, "antibiotics": 10, "sleeping_pills": 10}
## What goes around a wound -> how long it stays clean against a sterile bandage. The first of them one has is taken.
const WRAPS := {"bandage_box": 0.8, "medical_supplies": 1.0, "gauze": 1.0, "bandage": 1.0, "trauma_dressing": 1.6, "rag": 0.5}
const RAG := 0.3                     ## a strip torn from what they wear: brings dirt (BodyHealth._wrap)
const WIPES_OZ := 0.5                ## fluid ounces of disinfectant for a wound ...
const RINSE_OZ := 8.0                ## ... and of water
const NEEDS := {"splint": ["splint"], "pills": ["painkillers", "pill_bottle"], "antibiotics": ["antibiotics"], "sleep": ["sleeping_pills"]}
const LACKS := {"splint": "needs a splint", "stitch": "needs needle and thread", "clean": "needs wipes or disinfectant", "redo": "needs a bandage and disinfectant",
	"pills": "you have none", "antibiotics": "you have none", "sleep": "you have none"}
## What somebody swallows: item -> what BodyHealth calls it.
const SWALLOW := {"painkillers": "pills", "pill_bottle": "pills", "antibiotics": "antibiotics", "sleeping_pills": "sleep"}
const BY_HAND := "with your fingers"
const FINGERS := 1.7                 ## times as long without tweezers

const ABOUT := {
	"bandage": "Stops the bleeding and keeps a wound clean", "bandage_box": "Bandages for small wounds", "gauze": "Goes around a wound like a bandage",
	"trauma_dressing": "For wounds that bleed badly. Stays clean longer than a bandage", "antiseptic_wipe": "Cleans one wound, so that it doesn't get infected",
	"antiseptic": "Cleans wounds, so that they don't get infected", "splint": "Lets a broken bone heal. Can be used again", "tweezers": "Glass and bullets come out faster",
	"medical_supplies": "Bandages for all kinds of wounds", "painkillers": "Take away pain for a while",
	"pill_bottle": "Prescription painkillers. Take away pain for a while", "antibiotics": "Fight an infection", "sleeping_pills": "Let you sleep even if you aren't tired. You wake up later when something comes, so lock the door first",
}


static func swallows(id: String) -> bool:
	return SWALLOW.has(id)


static func is_supply(id: String) -> bool:
	return ABOUT.has(id)


## How often this can still be used.
static func uses(it: Dictionary) -> int:
	return int(it.get("uses", full(it))) * int(it.get("n", 1))


const MUCH := [0.7, 1.0, 1.3]        ## how much there is in a box or bottle of each quality ...
const WORKS := [0.8, 1.0, 1.25]      ## ... and how well it works: how long a bandage stays clean, pills and disinfectant help, how fast a splint heals


## How often a full one can be used.
static func full(it: Dictionary) -> int:
	return maxi(roundi(float(USES[it.id]) * Stars.by(it, MUCH)), 1) if USES.has(it.id) else 1


## "9 doses", "3 uses", or "" for what is gone after once.
static func note(it: Dictionary) -> String:
	if not USES.has(it.id):
		return ""
	var n := uses(it)
	var what := "dose" if swallows(it.id) else "use"
	return "%d %s%s" % [n, what, "" if n == 1 else "s"]


static func about(it: Dictionary) -> String:
	return "%s: %s." % [Items.title(it), ABOUT[it.id]] if ABOUT.has(it.id) else ""


# ------------------------------------------------------------------ what a treatment takes

static func _one_of(have: Array, ids: Array) -> Dictionary:
	for id: String in ids:
		# What was begun first.
		var best := {}
		for it: Dictionary in have:
			if it.id == id and uses(it) > 0 and (best.is_empty() or uses(it) < uses(best)):
				best = it
		if not best.is_empty():
			return best
	return {}


## The bottle with this in it, the emptiest that still has enough.
static func _bottle(have: Array, kind: String, oz: float) -> Dictionary:
	var best := {}
	for it: Dictionary in have:
		var l := Items.liquid(it)
		if l.k == kind and float(l.oz) >= oz - 0.001 and (best.is_empty() or float(l.oz) < float(Items.liquid(best).oz)):
			best = it
	return best


static func _wrap(have: Array, badly: bool) -> Dictionary:
	var ids := WRAPS.keys()
	if badly:
		ids.push_front("trauma_dressing")
	return _one_of(have, ids)


static func _cleaner(have: Array) -> Dictionary:
	var wipe := _one_of(have, ["antiseptic_wipe"])
	return wipe if not wipe.is_empty() else _bottle(have, "disinfectant", WIPES_OZ)


## What `have` (all the player has) offers for a treatment: {"with": [items it uses up], "says": their names, "cloth", "slow"}, or {} if
## something is missing. `badly`: the wound bleeds so much that it gets the best there is.
static func supplies(what: String, have: Array, badly := false) -> Dictionary:
	var out := {"with": [], "says": "", "cloth": 1.0, "slow": 1.0}
	match what:
		"unwrap", "unsplint", "rag":
			out.cloth = RAG
			return out
		"pull":
			var tool := Stars.best(have, ["tweezers"])
			out.slow = FINGERS if tool.is_empty() else 1.0 / Stars.good(tool)
			out.says = BY_HAND if tool.is_empty() else "tweezers"
			return out
		"rinse":
			out.with = [_bottle(have, "water", RINSE_OZ)]
		"clean":
			out.with = [_cleaner(have)]
		"bandage":
			out.with = [_wrap(have, badly)]
		"redo":
			out.with = [_cleaner(have), _wrap(have, badly)]
		_:
			out.with = [_one_of(have, NEEDS.get(what, []))]
	if out.with.any(func(it): return it.is_empty()):
		return {}
	out.says = " and ".join(out.with.map(func(it): return "water" if what == "rinse" else Items.title(it).to_lower().trim_prefix("bottle of ").trim_prefix("box of ")))
	out.cloth = Stars.by(out.with[-1], WORKS)
	if what in ["bandage", "redo"]:
		# (Poor bandages don't stay clean as long, but only a rag brings dirt.)
		var base: float = WRAPS[out.with[-1].id]
		out.cloth = maxf(base * float(out.cloth), 0.5)
	elif what == "rinse":
		out.cloth = 1.0
	return out


## BodyHealth's treatments of a part with what the player has: [[id, text, what is used or why it can't be done, can it be done], ...].
## Where the right thing is missing, what can be done instead comes first.
static func options(health: BodyHealth, part: String, have: Array) -> Array:
	var out := []
	var badly := health.bleeding_of(part) > 2.5
	var list := health.treatments(part)
	for t: Array in list:
		if t[0] == "stitch":
			out.append([t[0], t[1], "" if health.needle else LACKS.stitch, health.needle])
			continue
		var s := supplies(t[0], have, badly)
		if not s.is_empty():
			out.append([t[0], "Tie a rag around it" if t[0] == "bandage" and s.with[-1].id == "rag" else t[1], s.says, true])
			continue
		match t[0]:
			"bandage":
				out.append(["rag", "Tie on a strip of your shirt", "not clean", true])
			"redo":
				# One of the two may be there: then they go one at a time.
				out.append([t[0], t[1], LACKS.redo, false])
				if not list.any(func(o): return o[0] == "unwrap"):
					out.append(["unwrap", "Take off the bandage", "", true])
			"clean":
				if supplies("rinse", have).is_empty():
					out.append([t[0], t[1], LACKS.clean, false])
				elif health.parts[part].wounds.any(func(w): return w.dirt > BodyHealth.RINSED + 0.01):
					out.append(["rinse", "Rinse it with water", "helps a little", true])
				else:
					out.append([t[0], t[1], LACKS.clean, false])
			_:
				out.append([t[0], t[1], LACKS.get(t[0], "you lack something"), false])
	return out


## A treatment is over: what it took is gone. carry: the player's things. A splint that comes off can be used again.
static func use_up(what: String, with: Array, carry: Carry) -> void:
	for it: Dictionary in with:
		if what == "rinse":
			Items.pour_out(it, RINSE_OZ)
		elif it.id == "antiseptic" or Items.liquid(it).k == "disinfectant":
			Items.pour_out(it, WIPES_OZ)
		else:
			spend(it, carry.take_out)
	if what == "unsplint":
		Items.add(carry.list, Items.make("splint", {"q": carry.player.health.came_off}))
	carry.tell()


## One use less. gone: what to call when nothing is left of it.
static func spend(it: Dictionary, gone: Callable) -> void:
	if USES.has(it.id):
		it["uses"] = int(it.get("uses", full(it))) - 1
		if int(it.uses) <= 0:
			gone.call(it)
	elif int(it.get("n", 1)) > 1:
		it["n"] = int(it.n) - 1
	else:
		gone.call(it)


## Why somebody shouldn't take this now, or "".
static func why_not(id: String, health: BodyHealth) -> String:
	match SWALLOW.get(id, ""):
		"pills":
			return "The painkillers you took still work." if health.pills > 0.5 else ""
		"antibiotics":
			return "The antibiotics you took still work." if health.antibiotics > 0.5 else ""
		"sleep":
			return "You already took one. Lie down somewhere safe." if health.drowsy > 0.0 else ""
	return ""
