class_name Gear
extends RefCounted
## Camping gear and what soldiers carry: packs, belts and vests with pockets, sleeping bags, pads and cots, tents, stoves, lamps, knives and
## all the small things. What they are and what the rules know of them; how they look is in GearMaker, where they lie in GearLoot.
## An item of this kind may have, besides what Items says:
##    "shines": the seconds of play (Foods.clock) at which somebody switched it on: it gives light in the hand and where it is put (LIGHTS)
## "v" is its color, and which of several looks it has.

## n, lb, look, lay, stack: see Items. All looks are ["gear", what to call in GearMaker, ...].
const ALL := {
	# ---- packs
	"day_pack": {"n": "Day pack", "lb": 1.4, "look": ["gear", "day_pack"]},
	"hiking_pack": {"n": "Hiking pack", "lb": 3.4, "look": ["gear", "hiking_pack"]},
	"trekking_pack": {"n": "Expedition pack", "lb": 5.2, "look": ["gear", "trekking_pack"]},
	"frame_pack": {"n": "External frame pack", "lb": 4.6, "look": ["gear", "frame_pack"]},
	"hydration_pack": {"n": "Hydration pack", "lb": 1.1, "look": ["gear", "hydration_pack"]},
	"sling_bag": {"n": "Sling bag", "lb": 0.9, "look": ["gear", "sling_bag"]},
	"dry_bag": {"n": "Dry bag", "lb": 1.2, "look": ["gear", "dry_bag"]},
	"hunting_pack": {"n": "Hunting pack", "lb": 3.8, "look": ["gear", "hunting_pack"]},
	"canoe_pack": {"n": "Canvas canoe pack", "lb": 5.0, "look": ["gear", "canoe_pack"]},
	"assault_pack": {"n": "Army assault pack", "lb": 3.2, "look": ["gear", "assault_pack"]},
	"molle_ruck": {"n": "Army MOLLE ruck", "lb": 8.0, "look": ["gear", "molle_ruck"]},
	"alice_pack": {"n": "Army ALICE pack", "lb": 6.6, "look": ["gear", "alice_pack"]},
	"army_duffel": {"n": "Army duffel bag", "lb": 3.0, "look": ["gear", "army_duffel"]},
	"medic_bag": {"n": "Combat medic bag", "lb": 4.2, "look": ["gear", "medic_bag"]},
	"haversack": {"n": "Canvas haversack", "lb": 1.6, "look": ["gear", "haversack"]},
	# ---- round the waist and on the chest
	"fanny_pack": {"n": "Fanny pack", "lb": 0.5, "look": ["gear", "fanny_pack"]},
	"butt_pack": {"n": "Army butt pack", "lb": 1.2, "look": ["gear", "butt_pack"]},
	"pistol_belt": {"n": "Army belt with pouches", "lb": 2.0, "look": ["gear", "pistol_belt"]},
	"chest_rig": {"n": "Chest rig", "lb": 2.4, "look": ["gear", "chest_rig"]},
	"web_gear": {"n": "Army web gear", "lb": 3.2, "look": ["gear", "web_gear"]},
	"plate_carrier": {"n": "Plate carrier", "lb": 17.0, "look": ["gear", "plate_carrier"]},
	"tactical_vest": {"n": "Tactical vest", "lb": 4.0, "look": ["gear", "tactical_vest"]},
	"fishing_vest": {"n": "Fishing vest", "lb": 0.9, "look": ["gear", "fishing_vest"]},
	"hunting_vest": {"n": "Hunting vest", "lb": 1.3, "look": ["gear", "hunting_vest"]},
	# ---- to sleep in and on
	"sleeping_bag": {"n": "Sleeping bag", "lb": 4.2, "look": ["gear", "sleeping_bag"]},
	"mummy_bag": {"n": "Mummy sleeping bag", "lb": 2.8, "look": ["gear", "mummy_bag"]},
	"kids_bag": {"n": "Kids' sleeping bag", "lb": 2.2, "look": ["gear", "kids_bag"]},
	"winter_bag": {"n": "Winter sleeping bag", "lb": 5.6, "look": ["gear", "winter_bag"]},
	"sleep_system": {"n": "Army sleep system", "lb": 8.2, "look": ["gear", "sleep_system"]},
	"bivy": {"n": "Army bivy sack", "lb": 2.2, "look": ["gear", "bivy"]},
	"foam_pad": {"n": "Foam sleeping pad", "lb": 1.0, "look": ["gear", "foam_pad"]},
	"army_mat": {"n": "Army sleeping mat", "lb": 1.4, "look": ["gear", "army_mat"]},
	"air_mattress": {"n": "Air mattress", "lb": 5.0, "look": ["gear", "air_mattress"]},
	"camp_cot": {"n": "Camp cot", "lb": 14.0, "lay": true, "look": ["gear", "camp_cot"]},
	"army_cot": {"n": "Army cot", "lb": 17.0, "lay": true, "look": ["gear", "army_cot"]},
	"wool_blanket": {"n": "Army wool blanket", "lb": 4.0, "look": ["gear", "wool_blanket"]},
	"poncho_liner": {"n": "Army poncho liner", "lb": 1.6, "look": ["gear", "poncho_liner"]},
	"camp_pillow": {"n": "Camping pillow", "lb": 0.6, "look": ["gear", "camp_pillow"]},
	# ---- shelter
	"solo_tent": {"n": "Backpacking tent", "lb": 3.2, "look": ["gear", "solo_tent"]},
	"dome_tent": {"n": "Two-person tent", "lb": 6.0, "look": ["gear", "dome_tent"]},
	"cabin_tent": {"n": "Family tent", "lb": 23.0, "look": ["gear", "cabin_tent"]},
	"big_dome": {"n": "Six-person dome tent", "lb": 15.0, "look": ["gear", "big_dome"]},
	"tunnel_tent": {"n": "Tunnel tent", "lb": 9.0, "look": ["gear", "tunnel_tent"]},
	"frame_tent": {"n": "Old A-frame tent", "lb": 9.5, "look": ["gear", "frame_tent"]},
	"tipi_tent": {"n": "Tipi tent", "lb": 13.0, "look": ["gear", "tipi_tent"]},
	"bell_tent": {"n": "Canvas bell tent", "lb": 34.0, "look": ["gear", "bell_tent"]},
	"wall_tent": {"n": "Canvas wall tent", "lb": 38.0, "look": ["gear", "wall_tent"]},
	"hunting_blind": {"n": "Hunting blind", "lb": 16.0, "look": ["gear", "hunting_blind"]},
	"canopy": {"n": "Pop-up canopy", "lb": 30.0, "look": ["gear", "canopy"]},
	"arctic_tent": {"n": "Army arctic tent", "lb": 40.0, "look": ["gear", "arctic_tent"]},
	"pup_tent": {"n": "Army pup tent", "lb": 8.5, "look": ["gear", "pup_tent"]},
	"crew_tent": {"n": "Army crew tent", "lb": 37.0, "look": ["gear", "crew_tent"]},
	"tarp": {"n": "Tarp", "lb": 3.0, "look": ["gear", "tarp"]},
	"camo_net": {"n": "Camouflage net", "lb": 14.0, "look": ["gear", "camo_net"]},
	# ---- to sit and to eat at
	"camp_chair": {"n": "Folding camp chair", "lb": 7.0, "lay": true, "look": ["gear", "camp_chair"]},
	"camp_stool": {"n": "Folding stool", "lb": 3.0, "lay": true, "look": ["gear", "camp_stool"]},
	"camp_table": {"n": "Folding camp table", "lb": 11.0, "look": ["gear", "camp_table"]},
	# ---- cooking and water
	"ice_chest": {"n": "Cooler", "lb": 9.0, "look": ["gear", "ice_chest"]},
	"canteen": {"n": "Camping canteen", "lb": 0.8, "look": ["gear", "canteen"]},
	"army_canteen": {"n": "Army canteen", "lb": 0.9, "look": ["gear", "army_canteen"]},
	"big_canteen": {"n": "Two-quart army canteen", "lb": 1.0, "look": ["gear", "big_canteen"]},
	"thermos": {"n": "Thermos", "lb": 2.4, "look": ["gear", "thermos"]},
	"trail_bottle": {"n": "Trail bottle", "lb": 0.4, "look": ["gear", "trail_bottle"]},
	"water_can": {"n": "Army water can", "lb": 9.0, "look": ["gear", "water_can"]},
	"water_filter": {"n": "Water filter", "lb": 0.4, "look": ["gear", "water_filter"]},
	"water_tablets": {"n": "Water purification tablets", "lb": 0.2, "look": ["gear", "water_tablets"]},
	# ---- light and fire
	"propane_lantern": {"n": "Propane lantern", "lb": 4.4, "look": ["gear", "propane_lantern"]},
	"led_lantern": {"n": "Battery lantern", "lb": 1.8, "look": ["gear", "led_lantern"]},
	"storm_lantern": {"n": "Kerosene lantern", "lb": 3.2, "look": ["gear", "storm_lantern"]},
	"candle_lantern": {"n": "Candle lantern", "lb": 0.7, "look": ["gear", "candle_lantern"]},
	"headlamp": {"n": "Headlamp", "lb": 0.2, "look": ["gear", "headlamp"]},
	"angle_light": {"n": "Army flashlight", "lb": 0.8, "look": ["gear", "angle_light"]},
	"glow_stick": {"n": "Glow stick", "lb": 0.1, "lay": true, "look": ["gear", "glow_stick"]},
	"fire_steel": {"n": "Fire steel", "lb": 0.2, "lay": true, "look": ["gear", "fire_steel"]},
	# ---- blades and tools
	"folding_shovel": {"n": "Army folding shovel", "lb": 2.6, "lay": true, "look": ["gear", "folding_shovel"]},
	"machete": {"n": "Machete", "lb": 1.6, "lay": true, "look": ["gear", "machete"]},
	"combat_knife": {"n": "Combat knife", "lb": 0.9, "lay": true, "look": ["gear", "combat_knife"]},
	"bayonet": {"n": "Bayonet", "lb": 1.0, "lay": true, "look": ["gear", "bayonet"]},
	"folding_knife": {"n": "Folding knife", "lb": 0.3, "look": ["gear", "folding_knife"]},
	"bushcraft_knife": {"n": "Bushcraft knife", "lb": 0.5, "lay": true, "look": ["gear", "bushcraft_knife"]},
	"skinning_knife": {"n": "Skinning knife", "lb": 0.4, "lay": true, "look": ["gear", "skinning_knife"]},
	"fillet_knife": {"n": "Fillet knife", "lb": 0.3, "lay": true, "look": ["gear", "fillet_knife"]},
	"boot_knife": {"n": "Boot knife", "lb": 0.3, "lay": true, "look": ["gear", "boot_knife"]},
	"tanto_knife": {"n": "Tactical tanto", "lb": 0.6, "lay": true, "look": ["gear", "tanto_knife"]},
	"trench_knife": {"n": "Trench knife", "lb": 1.1, "lay": true, "look": ["gear", "trench_knife"]},
	"karambit": {"n": "Karambit", "lb": 0.4, "lay": true, "look": ["gear", "karambit"]},
	"survival_knife": {"n": "Survival knife", "lb": 0.8, "lay": true, "look": ["gear", "survival_knife"]},
	"multitool": {"n": "Multitool", "lb": 0.6, "look": ["gear", "multitool"]},
	"tomahawk": {"n": "Tomahawk", "lb": 1.5, "lay": true, "look": ["gear", "tomahawk"]},
	"folding_saw": {"n": "Folding saw", "lb": 0.6, "lay": true, "look": ["gear", "folding_saw"]},
	"compass": {"n": "Compass", "lb": 0.1, "look": ["gear", "compass"]},
	"army_compass": {"n": "Army lensatic compass", "lb": 0.4, "look": ["gear", "army_compass"]},
	"trail_map": {"n": "Map of Michigan's trails", "lb": 0.2, "look": ["gear", "trail_map"]},
	"field_manual": {"n": "Army survival manual", "lb": 0.7, "look": ["gear", "field_manual"]},
	"paracord": {"n": "Paracord", "lb": 0.5, "look": ["gear", "paracord"]},
	"carabiner": {"n": "Carabiner", "lb": 0.1, "look": ["gear", "carabiner"]},
	"whistle": {"n": "Whistle", "lb": 0.1, "look": ["gear", "whistle"]},
	"signal_mirror": {"n": "Signal mirror", "lb": 0.1, "look": ["gear", "signal_mirror"]},
	"bear_spray": {"n": "Bear spray", "lb": 0.8, "look": ["gear", "bear_spray"]},
	"walkie_talkie": {"n": "Walkie-talkie", "lb": 0.6, "look": ["gear", "walkie_talkie"]},
	"field_radio": {"n": "Army field radio", "lb": 13.0, "look": ["gear", "field_radio"]},
	"first_aid_kit": {"n": "First aid kit", "lb": 0.7, "look": ["gear", "first_aid_kit"]},
	"army_first_aid": {"n": "Army first aid pouch", "lb": 0.6, "look": ["gear", "army_first_aid"]},
	"gas_mask_bag": {"n": "Gas mask bag", "lb": 1.0, "look": ["gear", "gas_mask_bag"]},
	"fishing_rod": {"n": "Fishing rod", "lb": 1.0, "lay": true, "look": ["gear", "fishing_rod"]},
	"tackle_box": {"n": "Tackle box", "lb": 3.0, "look": ["gear", "tackle_box"]},
}

## What can be worn round the waist and on the chest: the share of the weight of what is in it that it takes off, as ItemKinds.PACKS.
const WAIST := {"fanny_pack": 0.50, "butt_pack": 0.60, "pistol_belt": 0.60}
const CHEST := {"chest_rig": 0.65, "web_gear": 0.62, "plate_carrier": 0.60, "tactical_vest": 0.62, "fishing_vest": 0.50, "hunting_vest": 0.55, "bulletproof_vest": 0.0}
## How many of a hundred bites and scratches to the chest and the belly don't get through.
const STOPS := {"plate_carrier": 92.0, "bulletproof_vest": 85.0, "tactical_vest": 55.0, "chest_rig": 30.0, "web_gear": 18.0, "hunting_vest": 22.0, "fishing_vest": 10.0}
const COVERED := ["chest", "belly"]

## What can be set up, and as which piece of furniture (FurnitureGear). "say": what that is called.
const SETS := {
	"sleeping_bag": "Roll it out", "mummy_bag": "Roll it out", "kids_bag": "Roll it out", "winter_bag": "Roll it out", "sleep_system": "Roll it out", "bivy": "Roll it out",
	"foam_pad": "Roll it out", "army_mat": "Roll it out", "air_mattress": "Blow it up", "camp_cot": "Unfold it", "army_cot": "Unfold it", "wool_blanket": "Spread it out", "poncho_liner": "Spread it out",
	"solo_tent": "Set it up", "dome_tent": "Set it up", "cabin_tent": "Set it up", "big_dome": "Set it up", "tunnel_tent": "Set it up", "frame_tent": "Set it up",
	"tipi_tent": "Set it up", "bell_tent": "Set it up", "wall_tent": "Set it up", "hunting_blind": "Set it up", "canopy": "Set it up", "arctic_tent": "Set it up", "pup_tent": "Set it up", "crew_tent": "Set it up", "tarp": "Set it up", "camo_net": "Set it up",
	"camp_chair": "Unfold it", "camp_stool": "Unfold it", "camp_table": "Unfold it", "firewood": "Build a campfire",
}
const FIRE := "firewood"            ## becomes a campfire (Hearths.build)
## What one sees of a pack from in front. Nobody finds or carries it by itself (WornLooks).
const STRAPS := {"n": "Straps", "lb": 0.0, "look": ["gear", "pack_straps"]}

## How well somebody sleeps: [how much of a good night, to what cold it keeps them warm in degrees Fahrenheit (or null)]. A bag and a pad
## together do more than one of them (see comfort()).
const SLEEP := {
	"sleeping_bag": [0.42, 40], "mummy_bag": [0.48, 20], "kids_bag": [0.34, 50], "winter_bag": [0.55, -20], "sleep_system": [0.70, -30], "bivy": [0.28, null],
	"foam_pad": [0.30, null], "army_mat": [0.30, null], "air_mattress": [0.50, null], "camp_cot": [0.62, null], "army_cot": [0.62, null], "wool_blanket": [0.26, 55], "poncho_liner": [0.24, 55],
	"camp_pillow": [0.10, null], "blanket": [0.20, 60],
}
const COVERS := ["sleeping_bag", "mummy_bag", "kids_bag", "winter_bag", "sleep_system", "bivy", "wool_blanket", "poncho_liner", "blanket"]      ## one lies in or under these, on the others
const BARE_GROUND := 0.22            ## somebody who sleeps in a tent on nothing at all
const TENTS := ["solo_tent", "dome_tent", "cabin_tent", "big_dome", "tunnel_tent", "frame_tent", "tipi_tent", "bell_tent", "wall_tent", "hunting_blind", "arctic_tent", "pup_tent", "crew_tent", "bivy"]
const WALK_IN := ["cabin_tent", "tipi_tent", "bell_tent", "wall_tent", "hunting_blind", "arctic_tent", "crew_tent"]
const HIDDEN := 7.0                  ## meters: zombies this close wake somebody in a tent, others at Sleeper.DANGER

## What gives light: [how far, how strong, color, how high over its foot the light is, how long it burns in seconds (0: for good)].
const LIGHTS := {
	"propane_lantern": [13.0, 2.6, Color(1.0, 0.88, 0.66), 0.20, 0.0], "led_lantern": [11.0, 2.1, Color(0.92, 0.96, 1.0), 0.13, 0.0], "storm_lantern": [8.0, 1.5, Color(1.0, 0.70, 0.36), 0.15, 0.0],
	"candle_lantern": [5.0, 0.9, Color(1.0, 0.66, 0.32), 0.08, 0.0], "lantern": [11.0, 2.1, Color(1.0, 0.84, 0.58), 0.18, 0.0], "headlamp": [5.0, 1.0, Color(0.92, 0.96, 1.0), 0.05, 0.0],
	"lighter": [3.4, 0.55, Color(1.0, 0.68, 0.34), 0.08, 0.0], "zappo_lighter": [3.8, 0.65, Color(1.0, 0.66, 0.32), 0.06, 0.0], "torch_lighter": [3.0, 0.5, Color(0.45, 0.62, 1.0), 0.08, 0.0],
	"angle_light": [5.0, 1.0, Color(1.0, 0.93, 0.80), 0.18, 0.0], "glow_stick": [4.5, 0.8, Color(0.35, 1.0, 0.30), 0.04, 28800.0],
}
const GLOWS := [Color(0.35, 1.0, 0.30), Color(1.0, 0.55, 0.12), Color(0.25, 0.65, 1.0), Color(1.0, 0.22, 0.18)]      ## a glow stick's, by its "v"
const TORCHES := ["flashlight", "angle_light", "headlamp"]     ## with one of these the button for the flashlight works
const DIGS := ["shovel", "folding_shovel"]                     ## ... and with one of these the shovel does

const KNIVES := ["combat_knife", "bayonet", "survival_knife", "multitool", "machete", "folding_knife", "bushcraft_knife", "skinning_knife", "fillet_knife", "boot_knife", "tanto_knife", "trench_knife", "karambit"]


static func has(id: String) -> bool:
	return ALL.has(id)


# ------------------------------------------------------------------ setting it up

static func sets_up(id: String) -> bool:
	return SETS.has(id)


## The piece of furniture it becomes, as a design's name.
static func design_of(id: String) -> String:
	return "mb_cot" if id == "army_cot" else "cg_" + id


## The thing a piece of furniture is packed up into, or "".
static func packs_into(design: Dictionary) -> String:
	return design.get("pack", "")


## A packed thing as it stands there: an item like those Stash.take_piece() makes. name_: under which Stash knows it.
static func set_up(it: Dictionary, name_: String) -> Dictionary:
	var d := FurnitureCatalog.design(design_of(it.id))
	return {"id": d.id, "f": name_, "inside": 0.0, "made": {"d": d.id, "s": Vector3(d.w[0], d.h[0], d.d[0]), "l": {"title": "", "own": true, "v": int(it.get("v", 0))}, "r": int(it.get("v", 0))}}.merged(_made(it))


## ... and packed again.
static func packed(piece: Dictionary) -> Dictionary:
	var id := packs_into(FurnitureCatalog.design(piece.made.d))
	return {} if id == "" else Items.make(id, {"v": int(piece.made.l.get("v", piece.made.r)) % 8}.merged(_made(piece)))


## How good and how worn it is, which stays with it.
static func _made(it: Dictionary) -> Dictionary:
	var out := {}
	for k: String in ["q", "cond"]:
		if it.has(k):
			out[k] = it[k]
	return out


## A piece of furniture that is packed gear, as the thing it is packed into: for asking Stars.
static func as_packed(piece: Dictionary) -> Dictionary:
	return {"id": packs_into(FurnitureCatalog.design(piece.made.d))}.merged(_made(piece))


# ------------------------------------------------------------------ sleep

const BEDS := [0.88, 1.0, 1.10]      ## a real bed of each quality
const SOFTER := [0.88, 1.0, 1.12]    ## ... and what one sleeps in and on outdoors
const HIDES := [1.25, 1.0, 0.8]      ## how close zombies come to a tent before they notice


## How good a bed it is: 0 to 1, where 1 is a real one. design: what one lies on. near: ids of the things at hand, set up or carried.
## made: how good what they lie on is (Stars), and by the id of a thing near the best one of its kind, if it isn't mid grade and like new.
static func comfort(design: Dictionary, near: Array, made := {}) -> float:
	if not String(design.k).begins_with("cg_") and String(design.id) != "mb_cot":
		return Stars.by(made.get("bed", {}), BEDS)
	var below := 0.0
	var over := 0.0
	var pillow := 0.0
	for id: String in near + [packs_into(design)]:
		if not SLEEP.has(id):
			continue
		var one: Dictionary = made.get(id, {})
		var much := float(SLEEP[id][0]) * (Stars.by(one, SOFTER) * Stars.fit(one) if not one.is_empty() else 1.0)
		if id == "camp_pillow":
			pillow = much
		elif id in COVERS:
			over = maxf(over, much)
		else:
			below = maxf(below, much)
	return clampf(maxf(below + over + pillow, BARE_GROUND), 0.0, 1.0)


static func tent(design: Dictionary) -> bool:
	return packs_into(design) in TENTS


# ------------------------------------------------------------------ light

static func lights(id: String) -> bool:
	return LIGHTS.has(id)


## Which light a thing gives now: [how far, how strong, color, how high] or [].
static func light(it: Dictionary) -> Array:
	if not it.has("shines"):
		return []
	var id := String(it.id)
	if not LIGHTS.has(id) or burnt(it):
		return []
	var l: Array = (LIGHTS[id] as Array).slice(0, 4)
	var good := Stars.by(it, Stars.GOOD) * (Stars.fit({"id": id, "cond": _left(it)}) if Stars.wears(id) else 1.0)
	l[0] = float(l[0]) * lerpf(1.0, good, 0.6)
	l[1] = float(l[1]) * good
	if id == "glow_stick":
		l[2] = GLOWS[int(it.get("v", 0)) % GLOWS.size()]
	return l


## Is it used up? A glow stick lasts eight hours.
static func burnt(it: Dictionary) -> bool:
	if Lighters.has(it.id):
		return it.has("shines") and Lighters.empty(it)
	return it.has("shines") and LIGHTS.has(it.id) and float(LIGHTS[it.id][4]) > 0.0 and Foods.clock - float(it.shines) > float(LIGHTS[it.id][4]) * Stars.by(it, GLOWS_ON)


const GLOWS_ON := [0.7, 1.0, 1.3]


## How good a lamp still is that has been on since "shines", 100 to 0: it only wears while it is on, and that is written down when it is
## switched off.
static func _left(it: Dictionary) -> float:
	if Stars.still or not it.has("shines") or not Stars.wears(it.id):
		return Stars.cond(it)
	return maxf(Stars.cond(it) - 100.0 / Stars.lasts(it.id) * float(Stars.WEARS[Stars.of(it)]) * maxf(Foods.clock - float(it.shines), 0.0) / 3600.0, 0.0)


## On or off. Says why not, or "".
static func switch(it: Dictionary) -> String:
	if Lighters.has(it.id):
		return Lighters.switch(it)
	if burnt(it):
		return "It is used up."
	if ALL.has(it.id):
		it.erase("of")                       # (its glass lights up: that is another model than the one on the rack)
	if not it.has("shines"):
		it["shines"] = Foods.clock
		return ""
	if float(LIGHTS[it.id][4]) > 0.0:
		return "It glows until it is used up."
	if Stars.wears(it.id) and _left(it) < Stars.cond(it):
		it["cond"] = _left(it)
	it.erase("shines")
	return ""


# ------------------------------------------------------------------ words

## One line about it for the lists, or "".
static func about(it: Dictionary) -> String:
	var id: String = it.id
	if Lighters.has(id) or id == Lighters.FLUID:
		return Lighters.about(it)
	var out := []
	if SLEEP.has(id):
		if SLEEP[id][1] != null:
			out.append("Keeps you warm down to %d °F" % int(SLEEP[id][1]))
		out.append({"camp_pillow": "Makes any bed on the ground better"}.get(id, "A bag or blanket on top makes it a better bed" if not id in COVERS else "Better on a pad or a cot"))
	if TENTS.has(id) and id != "bivy":
		out.append("Zombies don't notice you in it unless they come close")
	if WALK_IN.has(id):
		out.append("High enough to stand in")
	if id in ["tarp", "camo_net", "canopy"]:
		out.append("A roof between poles")
	if STOPS.has(id):
		out.append("Stops %d %% of bites and scratches to chest and belly" % mini(roundi(STOPS[id] * Stars.by(it, [0.85, 1.0, 1.08]) * Stars.fit(it)), 97))
	if PADDED.has(id):
		out.append(PADDED[id])
	if ItemKinds.PACKS.has(id) or WAIST.has(id) or (CHEST.has(id) and Items.cap(id) > 0.0):
		var less := Items.less_of(it)
		out.append("Worn, what is in it weighs %d %% less" % roundi(less * 100.0))
	if LIGHTS.has(id) and float(LIGHTS[id][4]) > 0.0:
		out.append("Glows for %d hours" % roundi(8.0 * Stars.by(it, GLOWS_ON)))
	return "" if out.is_empty() else ".  ".join(out) + "."


const PADDED := {"folding_shovel": "Digs like the big one, from the belt or a pocket", "machete": "Opens cans, too", "combat_knife": "Opens cans, too", "bayonet": "Opens cans, too", "survival_knife": "Opens cans, too", "folding_knife": "Opens cans, too", "bushcraft_knife": "Opens cans, too", "skinning_knife": "Opens cans, too", "fillet_knife": "Opens cans, too",
	"boot_knife": "Opens cans, too", "tanto_knife": "Opens cans, too", "trench_knife": "Opens cans, too", "karambit": "Opens cans, too",
	"multitool": "Opens cans, too", "headlamp": "Works like the flashlight", "angle_light": "Works like the flashlight", "fire_steel": "Lights a campfire"}


## The word for what the button does with it in the lists, or "". id: also of a piece of furniture.
static func does(it: Dictionary) -> String:
	if Lighters.has(it.id):
		return Lighters.does(it, [])
	if lights(it.id):
		return "Switch it off" if it.has("shines") else "Crack it" if it.id == "glow_stick" else "Light it" if it.id in ["storm_lantern", "candle_lantern", "propane_lantern"] else "Switch it on"
	return String(SETS.get(it.id, ""))
