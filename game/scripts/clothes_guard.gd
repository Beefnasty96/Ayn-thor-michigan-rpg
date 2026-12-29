class_name ClothesGuard
extends RefCounted
## What clothes do for the body: how well they keep teeth, claws and glass out of each part of it, and how warm they are.
## Every piece has its numbers from what it is made of (tools/characters/stuff.py): an R-value and how many percent of the
## bites and of the scratches it stops where it is. Which parts it is over was measured on the model, so a t-shirt
## does nothing for a forearm, and a skirt something for the thighs.

const AIR := 0.61                    ## the R-value of the still air around a bare body, ft2 F h / BTU
const METRIC := 0.176                ## from those to m2 K / W
const SKIN_WARM := 33.0              ## at this skin temperature, C, people feel well
const WALKING := 85.0                ## heat to get rid of through the clothes on a walk, W / m2

static var _parts := PackedStringArray()       ## the part of every triangle of the body


## Chance, 0 to 1, that what these clothes have over the part keeps out a bite, or else claws or glass.
## care: what the clothes have been through (holes, patches); without it they are as new.
static func stops(outfit: Dictionary, part: String, bite: bool, care: ClothesCare = null) -> float:
	Wardrobe.catalog()
	var through := 1.0
	for slot: String in Wardrobe.SLOTS:
		if outfit.has(slot) and Wardrobe.items.has(outfit[slot]):
			var i: Dictionary = Wardrobe.items[outfit[slot]]
			through *= care.through(i.id, part, bite) if care != null else 1.0 - float(i.bite if bite else i.scratch) / 100.0 * over(i.shape, part)
	return minf(1.0 - through, 0.99)


## How much of the part a shape is over, 0 to 1.
static func over(shape: String, part: String) -> float:
	return float((Wardrobe.catalog().shapes[shape].over as Dictionary).get(part, 0.0))


## The R-value over a part, or over the whole body with "". The skin loses its heat where it is bare: a heavy coat alone
## doesn't make up for bare legs.
static func insulation(outfit: Dictionary, part := "", care: ClothesCare = null) -> float:
	var skin: Dictionary = Wardrobe.catalog().shapes.body.over
	var lost := 0.0
	var all := 0.0
	for p: String in skin:
		if part != "" and p != part:
			continue
		var on := []                     # [how much of it, R], what is over the most of it first
		for slot: String in Wardrobe.SLOTS:
			if outfit.has(slot) and Wardrobe.items.has(outfit[slot]):
				var i: Dictionary = Wardrobe.items[outfit[slot]]
				if over(i.shape, p) > 0.0:
					on.append([over(i.shape, p), care.warmth(i.id, p) if care != null else float(i.r)])
		on.sort_custom(func(a, b): return a[0] > b[0])
		var share := float(skin[p])
		var r := AIR
		var from := 1.0
		for o: Array in on:
			lost += share * (from - o[0]) / r
			from = o[0]
			r += o[1]
		lost += share * from / r
		all += share
	return maxf(all / lost - AIR, 0.0)


## Down to what temperature, F, someone who walks around in these stays warm.
static func warm_to(outfit: Dictionary, care: ClothesCare = null) -> float:
	var c := SKIN_WARM - WALKING * (insulation(outfit, "", care) + AIR) * METRIC
	return c * 1.8 + 32.0


## Triangle of the bare body -> id of the part it is on.
static func parts_of_body() -> PackedStringArray:
	if _parts.is_empty():
		var names: Array = Wardrobe.catalog().bones
		var body := Wardrobe._shape("body")
		var out := PackedStringArray()
		var part_of := PackedStringArray(names.map(func(n): return BodyHealth.part_of_bone(n)))
		for t in body.index.size() / 3:
			# The one its three corners move with the most.
			var share := {}
			var part := ""
			for c in 3:
				var v := body.index[t * 3 + c]
				for k in 4:
					var p := part_of[body.bones[v * 4 + k]]
					share[p] = float(share.get(p, 0.0)) + body.weights[v * 4 + k]
					if part == "" or share[p] > share[part]:
						part = p
			out.append(part)
		_parts = out
	return _parts
