class_name Sewing
extends RefCounted
## Needle and thread: what can be sewn on what, what that is worth, and what clothes are cut up into. Only the rules; what a piece of
## clothing has on it is in ClothesCare, Mender does the work.
## A hole is sewn shut with thread alone, or a patch goes over it. Where there is no hole a piece of cloth can be sewn on the outside, and
## one more on the inside as a lining: leather and denim keep out teeth and claws, wool keeps warm. How much of that a cloth is worth
## goes by how well it was sewn on, so by the skill at that time.

## n: name, bite and scratch: how many of a hundred it stops, r: its R-value, lb: a piece of it on the clothes, rgb: how it looks there.
const CLOTH := {
	"leather_strip": {"n": "leather", "bite": 14.0, "scratch": 26.0, "r": 0.18, "lb": 0.12, "rgb": Color(0.10, 0.045, 0.02)},
	"denim_strip": {"n": "denim", "bite": 6.0, "scratch": 14.0, "r": 0.15, "lb": 0.07, "rgb": Color(0.035, 0.065, 0.14)},
	"wool_cloth": {"n": "wool", "bite": 3.0, "scratch": 7.0, "r": 0.45, "lb": 0.07, "rgb": Color(0.24, 0.045, 0.04)},
	"rag": {"n": "cotton", "bite": 2.0, "scratch": 6.0, "r": 0.12, "lb": 0.04, "rgb": Color(0.42, 0.39, 0.32)},
}
const TAPE := "duct_tape"
const NEEDLE := "needle"
const THREAD := "thread"
const SUTURES := "suture_kit"        ## a needle with thread for wounds, all sterile, for one of them
const SCISSORS := "scissors"
const BLADES := ["scissors", "kitchen_knife", "hunting_knife", "pocket_knife"]      ## and Gear.KNIVES
## No needle goes through these: a hole in them is taped over. And what never gets one.
const TOUGH := ["paper", "latex", "rubber", "plastic", "fiberglass", "steel", "tin", "cardboard", "chain_mail", "straw", "foam", "vinyl"]
const HARD := ["fiberglass", "steel", "plastic", "chain_mail"]

## What a thing is cut up into, one of these by its look: [cloth, how many pieces].
const CUTS := {
	"shirt": [["rag", 2]], "hung_shirt": [["rag", 2]], "uniform_shirt": [["rag", 2]], "jersey": [["rag", 2]], "hung_dress": [["rag", 3]],
	"folded_clothes": [["rag", 2], ["denim_strip", 2], ["wool_cloth", 2], ["rag", 2]], "sweater": [["wool_cloth", 2]], "coat": [["wool_cloth", 3], ["leather_strip", 3], ["denim_strip", 3]],
	"hung_jacket": [["denim_strip", 3], ["leather_strip", 3], ["wool_cloth", 3]], "hung_pants": [["denim_strip", 3], ["denim_strip", 3], ["rag", 3]], "uniform_pants": [["rag", 3]],
	"towel": [["rag", 2]], "towels": [["rag", 4]], "comforter": [["rag", 6]], "dress_shoes": [["leather_strip", 1]], "duty_belt": [["leather_strip", 1]],
	"work_gloves": [["leather_strip", 1]],
}

## Seconds, for somebody who never did it.
const SHUTS_IN := 5.0                ## a hole
const PATCHES_IN := 9.0
const OFF_IN := 3.0
const TAPES_IN := 3.0
const CUTS_IN := 2.0                 ## a piece of cloth
## Percent of a spool of thread.
const SHUT_THREAD := 5.0
const PATCH_THREAD := 9.0
const WOUND_THREAD := 6.0
## Experience.
const TEACHES := {"shut": 5.0, "patch": 12.0, "line": 12.0, "off": 1.0, "cut": 1.0, "stitch": 6.0}


## How much of what a cloth could be worth it is, sewn on by somebody of this skill.
static func quality(level: int) -> float:
	return 0.55 + 0.045 * clampi(level, 0, 10)


## How much weaker than whole cloth a hole that was sewn shut stays.
static func seam(level: int) -> float:
	return 0.30 * (1.0 - clampi(level, 0, 10) / 10.0)


static func pace(level: int) -> float:
	return 1.0 + 0.10 * level


## Percent of a spool it takes: who knows how wastes less.
static func thread(much: float, level: int) -> float:
	return much * (1.0 - 0.04 * level)


static func can_sew(made: String) -> bool:
	return not made in TOUGH


## "stops 6 % of bites and 14 % of scratches, R +0.15", at that quality.
static func worth(cloth: String, q: float) -> String:
	var c: Dictionary = CLOTH[cloth]
	return "bites %s %%, scratches %s %%, R +%.2f" % [_plus(c.bite * q), _plus(c.scratch * q), c.r * q]


static func _plus(x: float) -> String:
	return "+%d" % maxi(roundi(x), 1)


# ------------------------------------------------------------------ cutting things up

static func cuts(it: Dictionary) -> bool:
	return CUTS.has(it.id)


## [cloth, how many] of a thing.
static func pieces(it: Dictionary) -> Array:
	var all: Array = CUTS[it.id]
	return all[posmod(int(it.get("v", 0)) if it.has("v") else hash(it.get("of", {})), all.size())]


## What a wound can be stitched with, of these things: [a suture pack], [needle, spool of thread] or [].
static func for_wound(list: Array, level: int) -> Array:
	var pack := Stars.best(list, [SUTURES])
	if not pack.is_empty():
		return [pack]
	var of := spool(list, thread(WOUND_THREAD, level))
	var with := Stars.best(list, [NEEDLE])
	return [with, of] if not with.is_empty() and not of.is_empty() else []


## What of these cuts cloth, the best first, or {}.
static func blade(list: Array) -> Dictionary:
	return Stars.best(list, BLADES + Gear.KNIVES)


## How well something is sewn with this thread, needle and cloth: 1 with all of them mid grade.
static func seams(with: Array) -> float:
	return with.reduce(func(sum, it): return sum + Stars.by(it, SEAMS), 0.0) / maxf(with.size(), 1.0)


const SEAMS := [0.85, 1.0, 1.15]
const TAKES_THREAD := [1.4, 1.0, 0.75]        ## poor thread tears, and is used up sooner


## The spool with the least on it that is enough, or {}.
static func spool(list: Array, much: float) -> Dictionary:
	var best := {}
	for it: Dictionary in list:
		if it.id == THREAD and left(it) >= minf(much * Stars.by(it, TAKES_THREAD), 100.0) - 0.01 and (best.is_empty() or left(it) < left(best)):
			best = it
	return best


## How much is left of a spool or a bar of soap, percent.
static func left(it: Dictionary) -> float:
	return float(it.get("cond", 100.0))


## One line about it for the lists, or "".
static func about(it: Dictionary) -> String:
	match String(it.id):
		"needle": return "With thread it mends clothes (START, Clothes) and stitches wounds (START, Health)."
		"thread": return "%d %% left. With a needle it mends clothes and stitches wounds." % roundi(left(it))
		"suture_kit": return "Stitches one deep wound or laceration, and brings no dirt into it."
		"scissors": return "Cuts clothes, and towels up into cloth."
		"sewing_kit", "cookie_tin": return "Somebody kept their sewing things in it. Look inside."
		"soap_bar": return "%d %% left. Gets dirt and blood out of clothes that water alone leaves in." % roundi(left(it))
	if CLOTH.has(it.id):
		return "To patch or line clothes with. Sewn on well: %s." % worth(it.id, 1.0)
	if cuts(it):
		var p := pieces(it)
		return "Can be cut up into %d %s of %s." % [p[1], "piece" if p[1] == 1 else "pieces", CLOTH[p[0]].n]
	return ""


## The word for what the button does with it in the lists, or "".
static func does(it: Dictionary) -> String:
	return "Cut it up" if cuts(it) else ""
