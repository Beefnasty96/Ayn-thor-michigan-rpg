class_name MedLoot
extends RefCounted
## Where medical supplies are: in every med kit, in the first aid cabinets on walls, in medicine cabinets over the sink, with doctors, and now and
## then in a car. Which rooms have a kit standing about for all to see is in here, too (KITS_IN): HomeFurnish puts it there.
## The same in every game. Nobody was so thorough that nothing is left, but most have been opened before.

## What a kit has in it: [thing, how likely, at most how many].
const PACKED := {
	"first_aid_kit": [["bandage", 1.0, 5], ["antiseptic_wipe", 1.0, 6], ["gauze", 0.5, 1], ["painkillers", 0.55, 1], ["tweezers", 0.4, 1], ["splint", 0.2, 1], ["sleeping_pills", 0.08, 1]],
	"car_med_kit": [["bandage", 1.0, 3], ["antiseptic_wipe", 0.9, 4], ["splint", 0.25, 1], ["painkillers", 0.3, 1]],
	"wall_med_kit": [["bandage", 1.0, 8], ["antiseptic_wipe", 1.0, 8], ["gauze", 0.7, 2], ["antiseptic", 0.5, 1], ["painkillers", 0.6, 1], ["splint", 0.45, 1], ["tweezers", 0.45, 1], ["trauma_dressing", 0.2, 1]],
	"med_kit": [["bandage", 1.0, 8], ["antiseptic_wipe", 1.0, 10], ["gauze", 0.8, 2], ["trauma_dressing", 0.6, 2], ["splint", 0.75, 2], ["painkillers", 0.8, 1], ["antiseptic", 0.5, 1], ["tweezers", 0.6, 1],
		["suture_kit", 0.45, 1], ["sleeping_pills", 0.35, 1], ["antibiotics", 0.2, 1]],
	"trauma_bag": [["trauma_dressing", 1.0, 4], ["bandage", 1.0, 6], ["splint", 1.0, 3], ["antiseptic_wipe", 1.0, 10], ["gauze", 0.9, 3], ["antiseptic", 0.6, 1], ["suture_kit", 0.6, 2], ["tweezers", 0.6, 1], ["painkillers", 0.5, 1],
		["antibiotics", 0.2, 1]],
	"army_first_aid": [["trauma_dressing", 1.0, 1], ["bandage", 1.0, 2], ["antiseptic_wipe", 0.8, 3], ["splint", 0.35, 1], ["painkillers", 0.35, 1]],
	"medic_bag": [["trauma_dressing", 1.0, 5], ["bandage", 1.0, 8], ["antiseptic_wipe", 1.0, 12], ["splint", 0.9, 3], ["gauze", 0.8, 3], ["antiseptic", 0.7, 2], ["suture_kit", 0.7, 2], ["tweezers", 0.6, 1], ["painkillers", 0.7, 2],
		["antibiotics", 0.4, 1], ["sleeping_pills", 0.2, 1], ["army_first_aid", 0.4, 1]],
}
## The same for furniture.
const CABINET := [["bandage", 0.8, 5], ["antiseptic_wipe", 0.7, 6], ["gauze", 0.35, 1], ["antiseptic", 0.3, 1], ["painkillers", 0.35, 1], ["splint", 0.3, 1], ["tweezers", 0.25, 1]]
const EMERGENCY := [["trauma_dressing", 0.7, 2], ["bandage", 0.8, 6], ["antiseptic_wipe", 0.7, 8], ["splint", 0.5, 2], ["gauze", 0.5, 2], ["suture_kit", 0.15, 1], ["wall_med_kit", 0.2, 1]]
const BATHROOM := [["bandage_box", 0.22, 1], ["painkillers", 0.28, 1], ["antiseptic", 0.14, 1], ["sleeping_pills", 0.10, 1], ["tweezers", 0.16, 1], ["cough_syrup", 0.14, 1], ["vitamins", 0.14, 1], ["gauze", 0.06, 1], ["pill_bottle", 0.10, 1],
	["antibiotics", 0.03, 1], ["antiseptic_wipe", 0.08, 3]]
const DOCTOR := [["bandage", 0.35, 6], ["gauze", 0.3, 2], ["antiseptic_wipe", 0.35, 8], ["splint", 0.14, 2], ["suture_kit", 0.12, 1], ["tweezers", 0.12, 1], ["trauma_dressing", 0.1, 2], ["antibiotics", 0.06, 1], ["sleeping_pills", 0.06, 1],
	["med_kit", 0.03, 1]]
const LINEN := [["first_aid_kit", 0.05, 1]]
const GARAGE := [["first_aid_kit", 0.02, 1], ["car_med_kit", 0.02, 1], ["med_kit", 0.006, 1]]
const BUNKER := [["med_kit", 0.18, 1], ["bandage", 0.3, 5], ["splint", 0.12, 1], ["sleeping_pills", 0.06, 1]]
const DESK := [["painkillers", 0.03, 1]]
const NIGHTSTAND := [["sleeping_pills", 0.07, 1], ["painkillers", 0.05, 1]]
const TRUNK := [["car_med_kit", 0.09, 1], ["med_kit", 0.01, 1]]
const GLOVE := [["car_med_kit", 0.03, 1], ["painkillers", 0.03, 1], ["antiseptic_wipe", 0.03, 3]]

## Which rooms have a kit in plain sight: role of the room -> [how likely, groups of designs to choose from (furniture_gear.gd)].
const KITS_IN := {
	"bathroom": [0.16, ["medkit_top", "medkit_floor", "medkit_wall"]], "kitchen": [0.05, ["medkit_top", "medkit_wall"]], "garage": [0.16, ["medkit_wall", "medkit_floor", "medkit_top"]], "shed": [0.06, ["medkit_wall", "medkit_floor"]],
	"closet": [0.06, ["medkit_floor"]], "bedroom": [0.015, ["medkit_floor"]], "living": [0.012, ["medkit_floor"]], "apartment": [0.07, ["medkit_floor", "medkit_wall"]],
}

## Rooms of offices, shops and the rest that have one of their own, by the beginning of what the room is used for.
const KITS_AT := {
	"vv_": 0.10, "fs_": 0.12, "mb_medic": 0.6, "mb_motor": 0.25, "mb_": 0.05, "cl_workshop": 0.18, "cl_storage": 0.05, "cl_utility": 0.06, "bk_": 0.25, "breakroom": 0.10, "break": 0.10, "supply": 0.12, "storage": 0.06, "janitor": 0.12, "sc_nurse": 0.8,
}

static var more := 1.0               ## for tests: how much more often a room has one


## [how likely, groups of designs] of a kit in plain sight in a room, or [].
static func kit_in(role: String, use: String) -> Array:
	if KITS_IN.has(role) and use == "":
		return KITS_IN[role]
	for of: String in KITS_AT:
		if use.begins_with(of) or role.begins_with(of):
			return [KITS_AT[of], ["medkit_wall", "medkit_floor"]]
	return []


static func _any(text: String, words: Array) -> bool:
	return words.any(func(w): return text.contains(w))


## What could be in a container, or [].
static func table(c: Dictionary) -> Array:
	var n := String(c.name).to_lower()
	var room: String = c.get("room", "")
	if n.contains("first aid"):
		return CABINET
	if n.contains("emergency supplies"):
		return EMERGENCY
	if room == "tent" or n.contains("fridge") or n.contains("refrig") or n.contains("freezer") or n.contains("trash"):
		return []
	if n.contains("medicine cabinet"):
		return BATHROOM
	if room.begins_with("hp_") and _any(n, ["cart", "cabinet", "drawer", "shel", "counter", "dispens"]) or n.contains("exam table"):
		return DOCTOR
	if String(c.get("design", "")).begins_with("bk_") and not _any(n, ["gun", "ammunition", "drum", "ration"]):
		return BUNKER
	if n.contains("nightstand") or n.contains("bedside"):
		return NIGHTSTAND
	if n.contains("linen") or (room == "bathroom" and _any(n, ["shel", "cabinet", "vanity", "drawers"])):
		return LINEN
	if room in ["garage", "shed", "barn"] and _any(n, ["shel", "cabinet", "workbench", "tote", "locker"]):
		return GARAGE
	if n.contains("desk"):
		return DESK
	return []


static func put_in(c: Dictionary, list: Array) -> void:
	if c.has("owner"):
		return                               # somebody moved it: it has what they left in it
	var from := table(c)
	if from.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/meds")
	_fill(from, list, float(c.lb) * 0.95, lerpf(0.45, 1.0, FoodLoot.left_in(c)), rng)


## Trunk and glove box of a parked car.
static func in_car(c: CarState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.id) + "/meds")
	_fill(TRUNK, c.trunk, float(c.info().trunk) - 60.0, 1.0, rng)
	_fill(GLOVE, c.glove, INF, 1.0, rng)


static func _fill(from: Array, list: Array, most: float, much: float, rng: RandomNumberGenerator) -> void:
	for e: Array in from:
		var there := rng.randf() < float(e[1]) * much
		var n := rng.randi_range(1, int(e[2]))
		for _k in n if there else 0:
			var it := found(e[0], rng)
			if Items.weight_of(list) + Items.weight(it) <= most:
				Items.add(list, it)


## One of them as it is found: a kit with things in it, a bottle somebody may have begun.
static func found(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var it := Items.make(id, {"v": rng.randi() % 8} if not Items.info(id).get("stack", false) else {})
	if PACKED.has(id):
		fill_kit(it, rng)
	elif Medicine.USES.has(id) and rng.randf() < 0.6:
		it["uses"] = rng.randi_range(maxi(1, int(Medicine.USES[id]) / 4), int(Medicine.USES[id]))
	return it


## Packs a kit. Some were used before; the first thing on its list is always there.
static func fill_kit(it: Dictionary, rng: RandomNumberGenerator) -> void:
	var fresh := rng.randf() < 0.3
	for e: Array in PACKED.get(it.id, []):
		if rng.randf() >= float(e[1]) * (1.0 if fresh or float(e[1]) >= 1.0 else 0.8):
			continue
		var most := int(e[2])
		for _k in rng.randi_range((most + 1) / 2 if fresh else 1, most):
			var one := found(e[0], rng)
			if Items.no_room(it, one) == "":
				Items.add(Items.inside(it), one)


## The things in a kit that still stands or hangs where it was made. key: its name in the world.
static func in_kit(id: String, key: String) -> Array:
	var it := {"id": id, "holds": []}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key + "/kit")
	fill_kit(it, rng)
	return it.holds
