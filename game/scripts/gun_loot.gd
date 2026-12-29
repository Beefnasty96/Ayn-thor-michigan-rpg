class_name GunLoot
extends RefCounted
## Guns, parts, magazines and rounds that lie out of sight: in nightstands and safes, gunsmiths' drawers, police lockers, bunkers and trunks.
## (What hangs on walls and stands on shelves is part of the furniture, see ItemKinds.GOODS and Guns.FOUND.)
## Somebody was nearly everywhere before the player, so most of it is gone.

const PISTOLS := [["glock_17", 5.0], ["glock_21", 2.0], ["pistol", 2.0]]
const LONG := [["rem_870", 3.0], ["rem_700", 3.0], ["ruger_1022", 3.0], ["m4a1", 0.8], ["m16a2", 0.4]]
const RIFLES := [["m4a1", 3.0], ["m16a2", 1.0], ["rem_870", 2.0]]
const POLICE := [["glock_17", 4.0], ["glock_21", 1.0]]

## The design of a piece of furniture: [a gun, which, so many boxes of rounds at most and how likely each, a magazine, a part], for each
## container of it. The longest name that fits counts.
const WHERE := {
	"nightstand": [0.035, PISTOLS, 1, 0.05, 0.03, 0.0], "dresser": [0.004, PISTOLS, 1, 0.012, 0.008, 0.0],
	"safe_small": [0.22, PISTOLS, 1, 0.25, 0.20, 0.0], "safe_gun": [0.45, LONG, 3, 0.45, 0.35, 0.30], "gun_cabinet": [0.12, LONG, 2, 0.35, 0.15, 0.15],
	"o_safe": [0.05, PISTOLS, 1, 0.08, 0.05, 0.0], "footlocker": [0.03, LONG, 2, 0.12, 0.08, 0.05], "ammo_can": [0.0, [], 3, 0.42, 0.10, 0.0],
	"locker_1": [0.02, LONG, 1, 0.06, 0.03, 0.03], "toolbox": [0.0, [], 1, 0.02, 0.01, 0.04], "workbench": [0.0, [], 1, 0.06, 0.03, 0.08],
	"tackle_box": [0.0, [], 1, 0.08, 0.02, 0.0], "cl_army_trunk": [0.06, LONG, 2, 0.20, 0.10, 0.06],
	"gp_gunsafe": [0.40, LONG, 3, 0.35, 0.40, 0.45], "gp_gunbench": [0.06, PISTOLS, 1, 0.20, 0.30, 0.65], "gp_toolchest": [0.0, [], 1, 0.10, 0.20, 0.55],
	"gp_crates": [0.05, LONG, 4, 0.35, 0.30, 0.35], "gp_vaultrack": [0.15, LONG, 2, 0.25, 0.25, 0.30], "gp_ammorack": [0.0, [], 2, 0.15, 0.25, 0.0],
	"gp_canrack": [0.0, [], 4, 0.30, 0.15, 0.0], "gp_case_pistols": [0.02, PISTOLS, 1, 0.10, 0.35, 0.40], "gp_backguns": [0.0, [], 2, 0.20, 0.25, 0.35],
	"gp_counter": [0.03, PISTOLS, 1, 0.12, 0.10, 0.10],
	"pd_gunbox": [0.12, POLICE, 1, 0.15, 0.20, 0.05], "pd_rifles": [0.0, [], 1, 0.20, 0.45, 0.25], "pd_ammo": [0.0, [], 3, 0.40, 0.55, 0.0],
	"pd_evlockers": [0.10, PISTOLS, 1, 0.10, 0.10, 0.06], "pd_lockers": [0.02, POLICE, 1, 0.04, 0.05, 0.0],
	"mb_rifles": [0.0, [], 1, 0.20, 0.45, 0.20], "mb_ammobox": [0.0, [], 3, 0.40, 0.40, 0.0],
	"mb_footlocker": [0.02, PISTOLS, 1, 0.08, 0.08, 0.02], "mb_wallocker": [0.02, RIFLES, 1, 0.08, 0.10, 0.04],
	# Nobody found the bunkers.
	"bk_ammo": [0.0, [], 5, 0.75, 0.50, 0.0], "bk_footlocker": [0.10, RIFLES, 2, 0.35, 0.35, 0.25], "bk_wall_locker": [0.15, RIFLES, 2, 0.30, 0.35, 0.35],
	"bk_guns": [0.0, [], 2, 0.40, 0.55, 0.40],
}
## How common each kind of round is, and what the police, and the bunkers and the army have of it.
const ROUNDS := {"ammo_9mm": 5.0, "ammo_9mm_hp": 1.6, "ammo_45": 2.6, "ammo_45_hp": 0.9, "ammo_22": 4.0, "ammo_rifle": 3.4, "ammo_556_ap": 1.0, "ammo_308": 2.4, "ammo_308_match": 0.6,
	"ammo_shells": 2.6, "ammo_12_slug": 1.0, "ammo_12_bird": 2.2}
const FOR_POLICE := {"ammo_9mm": 3.0, "ammo_9mm_hp": 4.0, "ammo_45_hp": 1.0, "ammo_rifle": 2.5, "ammo_556_ap": 1.0, "ammo_shells": 2.5, "ammo_12_slug": 1.0}
const FOR_BUNKERS := {"ammo_rifle": 5.0, "ammo_556_ap": 2.5, "ammo_9mm": 3.0, "ammo_45": 1.5, "ammo_shells": 2.0, "ammo_308": 1.5, "ammo_22": 1.5}
const MAGAZINES := {"mag_g17": 5.0, "mag_g17_33": 0.8, "mag_g17_50": 0.2, "mag_g21": 2.2, "mag_g21_26": 0.4, "mag_1911": 1.6, "mag_22": 2.4, "mag_22_25": 1.0, "mag_ar_20": 1.4, "mag_ar_30": 4.0, "mag_ar_40": 0.6,
	"mag_ar_60": 0.2, "mag_r700_5": 0.5, "mag_r700_10": 0.3, "mag_g17_19": 1.0, "mag_g17_24": 0.5, "mag_g21_15": 0.6, "mag_22_15": 0.6, "mag_22_50": 0.15, "mag_ar_30p": 2.0, "mag_ar_100": 0.08}


static func _one(rows: Array, rng: RandomNumberGenerator) -> Variant:
	var sum := 0.0
	for r: Array in rows:
		sum += float(r[1])
	var x := rng.randf() * sum
	for r: Array in rows:
		x -= float(r[1])
		if x <= 0.0:
			return r[0]
	return rows[-1][0]


static func _of(odds: Dictionary, rng: RandomNumberGenerator) -> String:
	return _one(odds.keys().map(func(k): return [k, odds[k]]), rng)


## A box, mostly opened.
static func rounds(odds: Dictionary, rng: RandomNumberGenerator, full := 0.35) -> Dictionary:
	var id := _of(odds, rng)
	var it := Items.make(id)
	if rng.randf() > full:
		it["rounds"] = maxi(1, roundi(Guns.LOADS[id].box * rng.randf_range(0.1, 0.95)))
	return it


static func magazine(rng: RandomNumberGenerator) -> Dictionary:
	var id := _of(MAGAZINES, rng)
	return Guns.full_mag(id, Guns.plain_load(Guns.MAGS[id].cal), rng.randi_range(0, Guns.MAGS[id].holds) if rng.randf() < 0.7 else 0)


## A part that is not on every such gun anyway.
static func part(rng: RandomNumberGenerator) -> Dictionary:
	var all := Guns.PARTS.keys().filter(func(id): return not Guns.ALL.values().any(func(g): return id in (g.comes as Dictionary).values()))
	return Items.make(all[rng.randi() % all.size()])


static func gun(rows: Array, rng: RandomNumberGenerator) -> Dictionary:
	return Guns.found(_one(rows, rng), rng.randi())


## What is in a piece of furniture besides everything else, the same every time.
static func add(c: Dictionary, list: Array) -> void:
	var design: String = c.get("design", "")
	var best := ""
	for d: String in WHERE:
		if design.begins_with(d) and d.length() > best.length():
			best = d
	if best == "":
		return
	var how: Array = WHERE[best]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/guns")
	var odds := FOR_POLICE if best.begins_with("pd_") else FOR_BUNKERS if best.begins_with("bk_") or best.begins_with("mb_") else ROUNDS
	var some := []
	if rng.randf() < how[0]:
		var g := gun(how[1], rng)
		some.append(g)
		# Whoever hid a gun there had something for it.
		if rng.randf() < 0.6:
			var l := Guns.plain_load(Guns.ALL[g.id].cal)
			some.append(Items.make(l, {"rounds": rng.randi_range(3, Guns.LOADS[l].box)}))
		if not Guns.tube(g) and Guns.MAGS.has(g.mag.id) and rng.randf() < 0.5:
			some.append(Guns.full_mag(g.mag.id, Guns.plain_load(Guns.ALL[g.id].cal), rng.randi_range(0, Guns.MAGS[g.mag.id].holds)))
	for _k in int(how[2]):
		if rng.randf() < how[3]:
			some.append(rounds(odds, rng))
	if rng.randf() < how[4]:
		some.append(magazine(rng))
	for _k in 2:
		if rng.randf() < how[5] * 0.6:
			some.append(part(rng))
	var box: Vector3 = (c.box as AABB).size if c.has("box") else Vector3.ONE * 2.0
	var longest := maxf(box.x, maxf(box.y, box.z))
	for it: Dictionary in some:
		if Guns.is_gun(it.id) and Guns.long(it) and longest < 0.7:
			continue
		if Items.weight_of(list) + Items.weight(it) <= float(c.lb):
			Items.add(list, it)


## In the trunk of a car. The police carry a long gun, and so do some hunters.
static func in_car(c: CarState, how: String) -> void:
	if how in ["new", "wreck"]:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/guns" % c.id)
	if c.kind in ["police", "trooper", "sheriff"]:
		if rng.randf() < 0.22:
			c.trunk.append(gun([["rem_870", 3.0], ["m4a1", 2.0]], rng))
		if rng.randf() < 0.35:
			Items.add(c.trunk, rounds(FOR_POLICE, rng))
		if rng.randf() < 0.25:
			c.trunk.append(magazine(rng))
		return
	if rng.randf() < 0.012:
		c.glove.append(gun(PISTOLS, rng))
	if rng.randf() < 0.02:
		c.glove.append(rounds({"ammo_9mm": 3.0, "ammo_45": 1.0, "ammo_22": 1.0}, rng, 0.1))
	if rng.randf() < 0.012:
		c.trunk.append(gun(LONG, rng))
	if rng.randf() < 0.02:
		c.trunk.append(rounds(ROUNDS, rng))
