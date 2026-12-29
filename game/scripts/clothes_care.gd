class_name ClothesCare
extends RefCounted
## What the player's clothes have been through: dirt, blood, water, holes, and what was sewn on them. Every piece in Wardrobe keeps its
## state here by its id, so what is taken off dirty is dirty when it is put on again.
## ClothesGuard asks here how much a piece still keeps out and how warm it still is, Survivor lets time and blows work on it, Mender
## washes and mends it, and Character shows it (look()).

signal tore(id: String, part: String)
signal changed                       ## a hole, a patch: not for every bit of dirt

const NEW := {"dirt": 0.0, "blood": 0.0, "wet": 0.0, "holes": {}, "seam": {}, "patch": {}, "lining": {}}
const MOST_HOLES := 3                ## in one part of the body
const GAPS := [0.0, 0.35, 0.70, 1.0]          ## with so many holes so much of the part is bare
const SOME := 0.15                   ## a piece is over a part if it covers at least so much of it
const WET_COLD := 0.6                ## how much less warm soaked cloth is
const WET_LB := 0.6                  ## and how much heavier, as a share of its weight

## Hours of walking until a clean piece is as dirty as it gets, and how much faster for some.
const SOILED_IN := 5.0
const SOILS := {"feet": 2.0, "hands": 1.7, "bottom": 1.15, "under": 1.2, "hat": 0.5, "face": 0.5, "neck": 0.6, "outer": 0.9}
const DRIES_IN := 12.0               ## minutes, on the body
const RINSED := 60.0                 ## seconds in the water until it took out what it can ...
const RINSED_DIRT := 0.35            ## ... which leaves so much
const RINSED_BLOOD := 0.55
const NO_SOAP_DIRT := 0.15           ## and so much stays when it is washed by hand without soap
const NO_SOAP_BLOOD := 0.35

## Chance that something that gets through to the skin leaves a hole, in cloth that stops nothing.
const RIPS := {"scratch": 0.35, "cut": 0.80, "bite": 0.70, "glass": 0.65, "deep": 0.90, "bullet": 1.0, "burn": 0.75}
const HELD := 0.5                    ## as likely if the clothes held

const MOST_MARKS := 20               ## holes and patches that are drawn

var pieces := {}                     ## id -> see NEW


## Clean and whole, as a new survivor has them.
func begin() -> void:
	pieces.clear()
	changed.emit()


## The state of a piece, to change.
func of(id: String) -> Dictionary:
	if not pieces.has(id):
		pieces[id] = NEW.duplicate(true)
	return pieces[id]


## ... and only to look at.
func peek(id: String) -> Dictionary:
	return pieces.get(id, NEW)


static func worn(outfit: Dictionary) -> Array:
	return Wardrobe.SLOTS.filter(func(s): return outfit.has(s) and Wardrobe.items.has(outfit[s])).map(func(s): return outfit[s])


## The pieces from the outside in.
static func layers(outfit: Dictionary) -> Array:
	var out := worn(outfit)
	out.sort_custom(func(a, b): return Wardrobe.items[a].over > Wardrobe.items[b].over)
	return out


## The parts of the body a piece is over, in the order of BodyHealth.PARTS.
static func parts_of(id: String) -> Array:
	return BodyHealth.PARTS.keys().filter(func(p): return ClothesGuard.over(Wardrobe.items[id].shape, p) >= SOME)


# ------------------------------------------------------------------ what that means

const STOPS := [0.85, 1.0, 1.12]     ## how much of the bites and scratches a piece of each quality stops, of what is written about it ...
const WARMS := [0.90, 1.0, 1.10]     ## ... how warm it is ...
const TEARS := [1.45, 1.0, 0.6]      ## ... and how easily it tears


## How good a piece is: 0 to 2, see Stars.
static func q(id: String) -> int:
	if not _made.has(id):
		_made[id] = Stars.of_clothes(id)
	return _made[id]


static var _made := {}


## Percent of bites, or of scratches, that a whole piece stops where it covers everything.
static func stops(id: String, bite: bool) -> float:
	var i: Dictionary = Wardrobe.items[id]
	return minf(float(i.bite if bite else i.scratch) * float(STOPS[q(id)]), 98.0)


static func r(id: String) -> float:
	return float(Wardrobe.items[id].r) * float(WARMS[q(id)])


## How much of a piece is missing over a part, 0 to 1.
func gap(id: String, part: String) -> float:
	var s := peek(id)
	return maxf(GAPS[clampi(int(s.holes.get(part, 0)), 0, MOST_HOLES)], float(s.seam.get(part, 0.0)))


## What is sewn on there: [[cloth, quality], ...]
func sewn(id: String, part: String) -> Array:
	var s := peek(id)
	return [s.patch, s.lining].filter(func(on): return on.has(part)).map(func(on): return on[part])


## Chance, 0 to 1, that a bite (or claws and glass) gets through a piece at a part.
func through(id: String, part: String, bite: bool) -> float:
	var i: Dictionary = Wardrobe.items[id]
	var over := ClothesGuard.over(i.shape, part)
	var out := 1.0 - stops(id, bite) / 100.0 * over * (1.0 - gap(id, part))
	for c: Array in sewn(id, part):
		out *= 1.0 - float(Sewing.CLOTH[c[0]].bite if bite else Sewing.CLOTH[c[0]].scratch) / 100.0 * float(c[1]) * over
	return out


## The R-value of a piece at a part.
func warmth(id: String, part: String) -> float:
	var sum := r(id) * (1.0 - gap(id, part))
	for c: Array in sewn(id, part):
		sum += float(Sewing.CLOTH[c[0]].r) * float(c[1])
	return sum * (1.0 - WET_COLD * float(peek(id).wet))


## Pounds that water and what was sewn on add to an outfit.
func pounds(outfit: Dictionary) -> float:
	var sum := 0.0
	for id: String in worn(outfit):
		var s := peek(id)
		sum += float(Wardrobe.items[id].lb) * WET_LB * float(s.wet)
		for on: Dictionary in [s.patch, s.lining]:
			for part: String in on:
				sum += float(Sewing.CLOTH[on[part][0]].lb)
	return sum


## How filthy what lies on the skin of a part is, 0 to 1: that gets into a wound.
func filth(outfit: Dictionary, part: String) -> float:
	var all := layers(outfit)
	all.reverse()
	for id: String in all:
		if ClothesGuard.over(Wardrobe.items[id].shape, part) >= SOME:
			var s := peek(id)
			return clampf(float(s.dirt) * 0.8 + float(s.blood) * 0.5, 0.0, 1.0)
	return 0.0


func holes(id: String) -> int:
	return (peek(id).holes as Dictionary).values().reduce(func(sum, n): return sum + int(n), 0)


# ------------------------------------------------------------------ wearing them

## Time goes by in these clothes. work: how much they move, 1 is walking. swims: they are in the water.
func pass_time(outfit: Dictionary, seconds: float, work: float, swims := false) -> void:
	for slot: String in Wardrobe.SLOTS:
		if not outfit.has(slot) or not Wardrobe.items.has(outfit[slot]):
			continue
		var s := of(outfit[slot])
		if swims:
			s.wet = 1.0
			var some := seconds / RINSED
			s.dirt = maxf(float(s.dirt) - some, minf(s.dirt, RINSED_DIRT))
			s.blood = maxf(float(s.blood) - some, minf(s.blood, RINSED_BLOOD))
			continue
		s.wet = maxf(float(s.wet) - seconds / (DRIES_IN * 60.0), 0.0)
		s.dirt = minf(float(s.dirt) + seconds / (SOILED_IN * 3600.0) * work * float(SOILS.get(slot, 1.0)), 1.0)


## Earth on everything outside: digging, falling down.
func soil(outfit: Dictionary, much: float) -> void:
	for id: String in worn(outfit):
		var s := of(id)
		s.dirt = minf(float(s.dirt) + much * _outside(outfit, id), 1.0)


## Somebody else's blood on what is outside, most on the hands.
func splash(outfit: Dictionary, much: float, low := false) -> void:
	for slot: String in Wardrobe.SLOTS:
		if outfit.has(slot) and Wardrobe.items.has(outfit[slot]):
			var share := float({"feet": 1.0, "bottom": 0.5}.get(slot, 0.05) if low else {"hands": 1.5, "feet": 0.35, "bottom": 0.5, "hat": 0.3, "back": 0.2}.get(slot, 1.0))
			var s := of(outfit[slot])
			s.blood = minf(float(s.blood) + much * share * _outside(outfit, outfit[slot]), 1.0)


## Their own blood, from a part of their body, soaks what is over it from the inside.
func bleed(outfit: Dictionary, part: String, much: float) -> void:
	var all := layers(outfit)
	all.reverse()
	for id: String in all:
		var over := ClothesGuard.over(Wardrobe.items[id].shape, part)
		if over < SOME:
			continue
		var s := of(id)
		s.blood = minf(float(s.blood) + much * over, 1.0)
		much *= 0.5


static func _outside(outfit: Dictionary, id: String) -> float:
	var slot: String = Wardrobe.items[id].slot
	return 0.25 if slot == "top" and outfit.has("outer") else 0.08 if slot == "under" and (outfit.has("top") or outfit.has("bottom")) else 1.0


## Something struck a part. held: the clothes kept it out, then only the outermost can tear. Returns the pieces that got a hole.
func rip(outfit: Dictionary, part: String, kind: String, held: bool, rng: RandomNumberGenerator) -> Array:
	var out := []
	for id: String in layers(outfit):
		var i: Dictionary = Wardrobe.items[id]
		var over := ClothesGuard.over(i.shape, part)
		if over < SOME or not RIPS.has(kind):
			continue
		var odds := 0.0 if i.made in Sewing.HARD else float(RIPS[kind]) * minf(over * 1.2, 1.0) * (1.0 - float(i.scratch) / 130.0) * (HELD if held else 1.0) * float(TEARS[q(id)])
		if rng.randf() < odds:
			hole(id, part)
			out.append(id)
		if held:
			break
	return out


## One more hole. A patch takes the first blow itself and comes off.
func hole(id: String, part: String) -> void:
	var s := of(id)
	if s.patch.has(part):
		s.patch.erase(part)
	else:
		s.holes[part] = mini(int(s.holes.get(part, 0)) + 1, MOST_HOLES)
	tore.emit(id, part)
	changed.emit()


# ------------------------------------------------------------------ looking after them

func wash(id: String, soap: bool, wet := 1.0) -> void:
	var s := of(id)
	s.dirt = 0.0 if soap else minf(s.dirt, NO_SOAP_DIRT)
	s.blood = 0.0 if soap else minf(s.blood, NO_SOAP_BLOOD)
	s.wet = maxf(s.wet, wet) if wet >= 1.0 else wet


## Would washing do anything?
func needs_wash(id: String, soap := true) -> bool:
	var s := peek(id)
	return float(s.dirt) > (0.02 if soap else NO_SOAP_DIRT + 0.02) or float(s.blood) > (0.02 if soap else NO_SOAP_BLOOD + 0.02)


func dry(id: String) -> void:
	of(id).wet = 0.0


## Sews the holes in a part shut, without any cloth.
func shut(id: String, part: String, level: int, good := 1.0) -> void:
	var s := of(id)
	s.holes.erase(part)
	s.seam[part] = clampf(Sewing.seam(level) / good, 0.0, 1.0)
	if float(s.seam[part]) <= 0.0:
		s.seam.erase(part)
	changed.emit()


## A piece of cloth on the outside, over the holes if there are any, or on the inside. good: how good thread, needle and cloth are together,
## stars: the cloth's, which it has again when it comes off.
func sew_on(id: String, part: String, cloth: String, level: int, inside := false, good := 1.0, stars := Stars.MID) -> void:
	var s := of(id)
	(s.lining if inside else s.patch)[part] = [cloth, Sewing.quality(level) * good] if stars == Stars.MID else [cloth, Sewing.quality(level) * good, stars]
	if not inside:
		s.holes.erase(part)
	changed.emit()


## Duct tape over it.
func tape(id: String, part: String, stars := Stars.MID) -> void:
	var s := of(id)
	s.holes.erase(part)
	s.seam[part] = [0.5, 0.4, 0.3][stars]
	changed.emit()


## Takes a patch or a lining off again: what was under a patch is as good as sewn shut. Returns the cloth.
func take_off(id: String, part: String, inside: bool) -> String:
	var from: Dictionary = of(id).lining if inside else of(id).patch
	var cloth: String = from[part][0]
	from.erase(part)
	changed.emit()
	return cloth


# ------------------------------------------------------------------ words

static func _step(x: float, words: Array) -> String:
	return "" if x < 0.12 else words[0] if x < 0.35 else words[1] if x < 0.70 else words[2]


## "dirty, bloody, 2 holes", or "" for one that is clean and whole.
func say(id: String) -> String:
	var s := peek(id)
	var out := [_step(s.dirt, ["a bit dirty", "dirty", "filthy"]), _step(s.blood, ["blood spots", "bloody", "soaked in blood"]), "" if float(s.wet) < 0.1 else "damp" if float(s.wet) < 0.5 else "wet"]
	var n := holes(id)
	if n > 0:
		out.append("a hole" if n == 1 else "%d holes" % n)
	return ", ".join(out.filter(func(t): return t != ""))


## About one part of a piece: "2 holes", "denim outside 60 %, wool inside 60 %".
func say_part(id: String, part: String) -> String:
	var s := peek(id)
	var out := []
	var n := int(s.holes.get(part, 0))
	if n > 0:
		out.append("a hole" if n == 1 else "%d holes" % n if n < MOST_HOLES else "in tatters")
	elif s.seam.has(part) and not s.patch.has(part):
		out.append("mended")
	if s.patch.has(part):
		out.append("%s outside" % Sewing.CLOTH[s.patch[part][0]].n)
	if s.lining.has(part):
		out.append("%s inside" % Sewing.CLOTH[s.lining[part][0]].n)
	return ", ".join(out)


# ------------------------------------------------------------------ how it looks

## For character.gdshader: [dirt, blood and wet of the piece in each slot, where holes and patches are, what they are].
## The places are those of BodyFigure.spot(); what: x the slot, y 0 for a hole or 1 + the number of the cloth, z how big, w the picture of what is
## worn below, or -1 for skin.
func look(kind: String, outfit: Dictionary) -> Array:
	var state := PackedVector4Array()
	var at := PackedVector4Array()
	var what := PackedVector4Array()
	state.resize(Wardrobe.SLOTS.size())
	var all := layers(outfit)
	for n in all.size():
		var id: String = all[n]
		var i: Dictionary = Wardrobe.items[id]
		var s := peek(id)
		var slot := Wardrobe.SLOTS.find(i.slot)
		state[slot] = Vector4(s.dirt, s.blood, s.wet, 0.0)
		for part: String in BodyHealth.PARTS:
			var many := int(s.holes.get(part, 0))
			if (many == 0 and not s.patch.has(part)) or at.size() >= MOST_MARKS or ClothesGuard.over(i.shape, part) < SOME:
				continue
			var below := -1.0
			for m in range(n + 1, all.size()):
				if ClothesGuard.over(Wardrobe.items[all[m]].shape, part) > 0.5:
					below = float(Wardrobe.items[all[m]].layer)
					break
			var spot := BodyFigure.spot(kind, part)
			at.append(Vector4(spot.x, spot.y, spot.z, 0.0))
			what.append(Vector4(slot, 0.0 if many > 0 else 1.0 + Sewing.CLOTH.keys().find(s.patch[part][0]), 0.022 + 0.011 * many if many > 0 else 0.042, below))
	return [state, at, what]


# ------------------------------------------------------------------ keeping it

func save() -> Dictionary:
	var out := {}
	for id: String in pieces:
		var s: Dictionary = pieces[id]
		if s.dirt > 0.001 or s.blood > 0.001 or s.wet > 0.001 or not (s.holes.is_empty() and s.seam.is_empty() and s.patch.is_empty() and s.lining.is_empty()):
			out[id] = s.duplicate(true)
	return out


func restore(from: Dictionary) -> void:
	pieces.clear()
	Wardrobe.catalog()
	for id: String in from:
		if not Wardrobe.items.has(id) or not from[id] is Dictionary:
			continue
		var was: Dictionary = from[id]
		var s := of(id)
		for k: String in ["dirt", "blood", "wet"]:
			s[k] = clampf(float(was.get(k, 0.0)), 0.0, 1.0)
		for part: String in BodyHealth.PARTS:
			if (was.get("holes", {}) as Dictionary).has(part):
				s.holes[part] = clampi(int(was.holes[part]), 1, MOST_HOLES)
			if (was.get("seam", {}) as Dictionary).has(part):
				s.seam[part] = clampf(float(was.seam[part]), 0.0, 1.0)
			for on: String in ["patch", "lining"]:
				var c: Variant = (was.get(on, {}) as Dictionary).get(part)
				if c is Array and c.size() in [2, 3] and Sewing.CLOTH.has(c[0]):
					s[on][part] = [c[0], clampf(float(c[1]), 0.0, 1.2)] + ([clampi(int(c[2]), 0, 2)] if c.size() > 2 else [])
	changed.emit()
