class_name ClothesGuard
extends RefCounted
## How well clothes protect each part of the body. It follows from the pieces themselves: what a piece covers is known
## from the skin that is left out below it, and how much it stops from its weight for its size. So a leather jacket
## saves an arm where a t-shirt doesn't, and new pieces need no numbers for this.

## How soon weight makes a piece hard to get through: small pieces need little.
const DENSE := {"top": 0.22, "outer": 0.22, "bottom": 0.22, "feet": 0.25, "hands": 1.2, "hat": 0.6, "neck": 0.6, "face": 0.5}
const TEETH := 0.6                   ## of that against a bite

static var _of := {}                 ## shape -> {part: how much of it is covered, 0 to 1}
static var _parts := PackedStringArray()       ## the part of every triangle of the body
static var _count := {}


## Chance, 0 to 1, that what these clothes have over the part keeps claws out.
static func stops(outfit: Dictionary, part: String) -> float:
	Wardrobe.catalog()
	var through := 1.0
	for slot: String in DENSE:
		if outfit.has(slot) and Wardrobe.items.has(outfit[slot]):
			var i: Dictionary = Wardrobe.items[outfit[slot]]
			through *= 1.0 - (1.0 - exp(-float(i.lb) * float(DENSE[slot]))) * float(covered(i.shape).get(part, 0.0))
	return 1.0 - through


static func covered(shape: String) -> Dictionary:
	if not _of.has(shape):
		var n := {}
		var parts := parts_of_body()
		for t in Wardrobe._shape(shape).covers:
			n[parts[t]] = int(n.get(parts[t], 0)) + 1
		for part: String in n:           # (its edge doesn't count as covered)
			n[part] = clampf(1.25 * float(n[part]) / float(_count[part]), 0.0, 1.0)
		_of[shape] = n
	return _of[shape]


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
			_count[part] = int(_count.get(part, 0)) + 1
		_parts = out
	return _parts
