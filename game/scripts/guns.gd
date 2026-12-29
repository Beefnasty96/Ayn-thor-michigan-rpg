class_name Guns
extends RefCounted
## Every gun one can put together, its parts, its magazines and what it fires. The item is the gun: nothing about it is kept elsewhere.
##   gun       {"id": "m4a1", "parts": {slot: id of a part}, "mag": a magazine or {}, "chamber": id of a round or "", "mode": 0, "paint": 0}
##   magazine  {"id": "mag_ar_30", "in": [[id of the rounds, how many], ...]}        the last ones go out first
##   rounds    {"id": "ammo_9mm", "rounds": 50}                                       a box, or what is left of it
## A part is an item by the name it has here, so it can lie on a shelf, in a pack or on a gun. A tube magazine belongs to its gun: its
## "mag" is {"id": "tube", "in": ...}. How it all looks: gun_model.gd. How it handles: PlayerGun.

const SEMI := "semi"
const AUTO := "auto"
const BURST := "burst"
const PUMP := "pump"
const BOLT := "bolt"

## What there is to shoot. n: what a box of it is called, say: for the display, box: so many in one, lb: a full box. grains and fps of each
## bullet, from a barrel of so many inches, and what an inch more or less does to that. bc: G1. gel: inches it goes into
## flesh from that barrel. skull: ft/s below which it no longer gets through one. gas: grains of powder, for the kick. pellets: rays, and how
## many real pellets one of them stands for.
const LOADS := {
	"ammo_9mm": {"n": "Box of 9 mm rounds", "say": "9 mm FMJ", "cal": "9mm", "box": 50, "lb": 1.4, "grains": 115.0, "fps": 1185.0, "inches": 4.5, "per": 14.0, "bc": 0.155, "mm": 9.0, "gel": 24.0, "skull": 330.0, "gas": 6.0,
		"about": "115 grain full metal jacket, for practice", "color": Color(0.62, 0.14, 0.11)},
	"ammo_9mm_hp": {"n": "Box of 9 mm hollow points", "say": "9 mm JHP", "cal": "9mm", "box": 20, "lb": 0.6, "grains": 124.0, "fps": 1165.0, "inches": 4.5, "per": 14.0, "bc": 0.137, "mm": 9.0, "gel": 14.5, "skull": 330.0, "gas": 6.0,
		"about": "124 grain, opens up and does more harm", "color": Color(0.10, 0.10, 0.11)},
	"ammo_45": {"n": "Box of .45 rounds", "say": ".45 ACP FMJ", "cal": "45", "box": 50, "lb": 2.3, "grains": 230.0, "fps": 830.0, "inches": 5.0, "per": 8.0, "bc": 0.205, "mm": 11.48, "gel": 31.0, "skull": 280.0, "gas": 5.0,
		"about": "230 grain full metal jacket", "color": Color(0.82, 0.62, 0.12)},
	"ammo_45_hp": {"n": "Box of .45 hollow points", "say": ".45 ACP JHP", "cal": "45", "box": 20, "lb": 1.0, "grains": 230.0, "fps": 830.0, "inches": 5.0, "per": 8.0, "bc": 0.141, "mm": 11.48, "gel": 14.0, "skull": 280.0, "gas": 5.0,
		"about": "230 grain, opens up and does more harm", "color": Color(0.13, 0.13, 0.14)},
	"ammo_22": {"n": "Box of .22 rounds", "say": ".22 LR", "cal": "22", "box": 100, "lb": 0.75, "grains": 40.0, "fps": 1235.0, "inches": 18.5, "per": 6.0, "bc": 0.130, "mm": 5.7, "gel": 13.0, "skull": 380.0, "gas": 1.2,
		"about": "40 grain, light, cheap and quiet", "color": Color(0.14, 0.26, 0.55)},
	"ammo_rifle": {"n": "Box of 5.56 rounds", "say": "5.56 M193", "cal": "556", "box": 20, "lb": 0.55, "grains": 55.0, "fps": 3265.0, "inches": 20.0, "per": 38.0, "bc": 0.272, "mm": 5.7, "gel": 13.5, "skull": 420.0, "gas": 26.0,
		"about": "55 grain full metal jacket, breaks up in a body", "color": Color(0.20, 0.34, 0.16)},
	"ammo_556_ap": {"n": "Box of 5.56 green tip", "say": "5.56 M855", "cal": "556", "box": 20, "lb": 0.6, "grains": 62.0, "fps": 3080.0, "inches": 20.0, "per": 34.0, "bc": 0.304, "mm": 5.7, "gel": 18.0, "skull": 400.0, "gas": 26.0,
		"about": "62 grain with a steel tip, goes through more", "color": Color(0.16, 0.46, 0.20)},
	"ammo_308": {"n": "Box of .308 rounds", "say": ".308 soft point", "cal": "308", "box": 20, "lb": 1.1, "grains": 150.0, "fps": 2820.0, "inches": 24.0, "per": 22.0, "bc": 0.314, "mm": 7.82, "gel": 19.0, "skull": 380.0, "gas": 46.0,
		"about": "150 grain soft point, for deer", "color": Color(0.24, 0.32, 0.14)},
	"ammo_308_match": {"n": "Box of .308 match rounds", "say": ".308 match", "cal": "308", "box": 20, "lb": 1.15, "grains": 168.0, "fps": 2650.0, "inches": 24.0, "per": 21.0, "bc": 0.462, "mm": 7.82, "gel": 24.0, "skull": 360.0, "gas": 43.0, "tight": 0.6,
		"about": "168 grain boat tail, for far away", "color": Color(0.70, 0.70, 0.68)},
	"ammo_shells": {"n": "Box of buckshot shells", "say": "12 ga 00 buck", "cal": "12", "box": 25, "lb": 2.7, "grains": 53.8, "fps": 1325.0, "inches": 28.0, "per": 8.0, "bc": 0.040, "mm": 8.4, "gel": 19.0, "skull": 420.0, "gas": 34.0, "pellets": [9, 1],
		"about": "nine balls of 8.4 mm", "color": Color(0.66, 0.12, 0.10)},
	"ammo_12_slug": {"n": "Box of shotgun slugs", "say": "12 ga slug", "cal": "12", "box": 5, "lb": 0.65, "grains": 437.5, "fps": 1600.0, "inches": 28.0, "per": 9.0, "bc": 0.109, "mm": 18.5, "gel": 24.0, "skull": 250.0, "gas": 38.0,
		"about": "one ounce of lead in one piece", "color": Color(0.82, 0.42, 0.10)},
	"ammo_12_bird": {"n": "Box of birdshot shells", "say": "12 ga birdshot", "cal": "12", "box": 25, "lb": 2.7, "grains": 1.95, "fps": 1330.0, "inches": 28.0, "per": 8.0, "bc": 0.0165, "mm": 2.8, "gel": 4.6, "skull": 760.0, "gas": 30.0, "pellets": [24, 11],
		"about": "a cloud of small shot: birds, or very near", "color": Color(0.14, 0.38, 0.60)},
}

## What a caliber is called, its empty case, and how loud it is: 1.0 is heard as far as a pistol always was.
const CALIBERS := {
	"9mm": {"n": "9 mm", "case": "case_9", "loud": 1.0, "sound": "shot_9"}, "45": {"n": ".45 ACP", "case": "case_45", "loud": 1.0, "sound": "shot"},
	"22": {"n": ".22 LR", "case": "case_22", "loud": 0.55, "sound": "shot_22"}, "556": {"n": "5.56", "case": "case_556", "loud": 1.35, "sound": "shot_556"},
	"308": {"n": ".308", "case": "case_308", "loud": 1.5, "sound": "shot_308"}, "12": {"n": "12 gauge", "case": "case_12", "loud": 1.35, "sound": "shot_12"},
}

## family: parts and magazines are for families. lb without its parts. moa: minutes of angle it scatters. zero: yards. hands: "pistol", "grip" (long, with a
## pistol grip) or "wrist" (long, with a classic stock; a part can change that). rate: seconds from shot to shot at best.
const ALL := {
	"glock_17": {"n": "Glock 17", "family": "g17", "cal": "9mm", "lb": 0.31, "moa": 4.0, "zero": 25.0, "hands": "pistol", "modes": [SEMI], "rate": 0.075, "inches": 4.5,
		"slots": ["slide", "barrel", "muzzle", "sights", "rail", "trigger", "well", "sleeve"], "comes": {"slide": "g17_slide", "barrel": "g17_barrel_factory", "sights": "g17_sights", "trigger": "g17_trigger"}, "mag": "mag_g17", "about": "The pistol most police carry. 9 mm."},
	"glock_21": {"n": "Glock 21", "family": "g21", "cal": "45", "lb": 0.45, "moa": 4.0, "zero": 25.0, "hands": "pistol", "modes": [SEMI], "rate": 0.08, "inches": 4.6,
		"slots": ["slide", "barrel", "muzzle", "sights", "rail", "trigger", "well", "sleeve"], "comes": {"slide": "g17_slide", "barrel": "g21_barrel_factory", "sights": "g17_sights", "trigger": "g17_trigger"}, "mag": "mag_g21", "about": "The Glock in .45: slower, heavier bullets."},
	"pistol": {"n": "Model 1911", "family": "1911", "cal": "45", "lb": 2.2, "moa": 3.1, "zero": 25.0, "hands": "pistol", "modes": [SEMI], "rate": 0.075, "inches": 5.0,
		"slots": [], "comes": {}, "mag": "mag_1911", "about": "The old Army pistol in .45. It takes no other parts."},
	"ruger_1022": {"n": "Ruger 10/22", "family": "r22", "cal": "22", "lb": 1.7, "moa": 2.0, "zero": 50.0, "hands": "wrist", "modes": [SEMI], "rate": 0.075, "inches": 18.5,
		"slots": ["stock", "barrel", "muzzle", "sights", "trigger"], "comes": {"stock": "r22_stock_birch", "barrel": "r22_barrel_sporter", "sights": "r22_sights", "trigger": "r22_trigger"}, "mag": "mag_22", "about": "Light, no kick, and hardly heard."},
	"m4a1": {"n": "M4A1", "family": "ar", "cal": "556", "lb": 2.92, "moa": 2.2, "zero": 100.0, "hands": "grip", "modes": [SEMI, AUTO], "rate": 0.075, "inches": 14.5,
		"slots": ["stock", "grip", "guard", "barrel", "muzzle", "sights", "under", "side", "charge", "trigger"],
		"comes": {"stock": "ar_stock_m4", "grip": "ar_grip_a2", "guard": "ar_guard_plain", "barrel": "ar_barrel_14", "muzzle": "hider_556", "sights": "ar_handle", "charge": "ar_charge", "trigger": "ar_trigger"}, "mag": "mag_ar_30", "about": "The Army's carbine: single shots or full auto, and a rail for everything."},
	"m16a2": {"n": "M16A2", "family": "ar", "cal": "556", "lb": 3.72, "moa": 2.0, "zero": 100.0, "hands": "grip", "modes": [SEMI, BURST], "rate": 0.075, "inches": 20.0,
		"slots": ["stock", "grip", "guard", "barrel", "muzzle", "sights", "under", "side", "charge", "trigger"],
		"comes": {"stock": "ar_stock_a2", "grip": "ar_grip_a2", "guard": "ar_guard_plain", "barrel": "ar_barrel_20", "muzzle": "hider_556", "charge": "ar_charge", "trigger": "ar_trigger"}, "mag": "mag_ar_20", "about": "The long rifle of the 1980s: single shots or bursts of three. Its carry handle stays on."},
	"rem_700": {"n": "Remington 700", "family": "r700", "cal": "308", "lb": 2.5, "moa": 1.0, "zero": 100.0, "hands": "wrist", "modes": [BOLT], "rate": 1.0, "inches": 22.0,
		"slots": ["stock", "barrel", "muzzle", "sights", "under", "feed", "bolt", "trigger"],
		"comes": {"stock": "r700_stock_walnut", "barrel": "r700_barrel_sporter", "sights": "r700_sights", "feed": "r700_floor", "bolt": "r700_bolt", "trigger": "r700_trigger"}, "mag": "tube", "about": "A bolt action deer rifle in .308. One hit is enough."},
	"rem_870": {"n": "Remington 870", "family": "r870", "cal": "12", "lb": 2.6, "moa": 4.0, "zero": 25.0, "hands": "wrist", "modes": [PUMP], "rate": 0.5, "inches": 28.0,
		"slots": ["stock", "forend", "barrel", "shield", "choke", "tube", "sights", "saddle", "under", "side", "trigger"],
		"comes": {"stock": "r870_stock_walnut", "forend": "r870_pump_walnut", "barrel": "r870_barrel_28", "choke": "choke_modified", "tube": "r870_tube_4", "sights": "r870_bead", "trigger": "r870_trigger"}, "mag": "tube", "about": "A 12 gauge pump. The shells tell what it does."},
}

const SLOTS := {"barrel": "Barrel", "muzzle": "Muzzle", "sights": "Sights", "rail": "Under the barrel", "trigger": "Trigger", "stock": "Stock", "grip": "Grip", "guard": "Handguard", "under": "Under the fore-end", "side": "Beside the fore-end",
	"feed": "Magazine", "bolt": "Bolt", "forend": "Fore-end", "choke": "Choke", "tube": "Magazine tube", "saddle": "Shells on the side", "slide": "Slide", "well": "Magazine well", "sleeve": "On the grip", "charge": "Charging handle", "shield": "Over the barrel"}

## slot, for: families, lb. mesh: its mesh in guns.glb if it is not called like the part. hold: how the right hand holds then ("grip" or "wrist").
## Factors, 1.0 is as it comes: kick, spread, aim (how fast it comes up), sway, loud, pull (how long until the next shot), reload.
## barrel: inches, thread (something can be screwed on). optic: times it magnifies ([from, to] can be changed), "mark": its reticle, "up": millimeters from the rail to its middle, "eye": from there to the eye.
const PARTS := {
	# Glocks. The same for both, the .45 a little bigger.
	"g17_barrel_factory": {"n": "Glock 17 barrel", "slot": "barrel", "for": ["g17"], "lb": 0.24, "inches": 4.5}, "g21_barrel_factory": {"n": "Glock 21 barrel", "slot": "barrel", "for": ["g21"], "lb": 0.28, "inches": 4.6},
	"g17_barrel_threaded": {"n": "Glock 17 threaded barrel", "slot": "barrel", "for": ["g17"], "lb": 0.26, "inches": 5.0, "thread": true}, "g21_barrel_threaded": {"n": "Glock 21 threaded barrel", "slot": "barrel", "for": ["g21"], "lb": 0.30, "inches": 5.2, "thread": true},
	"g17_barrel_long": {"n": "Glock 17 long ported barrel", "slot": "barrel", "for": ["g17"], "lb": 0.34, "inches": 6.0, "spread": 0.75, "kick": 0.82, "aim": 0.95}, "g21_barrel_long": {"n": "Glock 21 long ported barrel", "slot": "barrel", "for": ["g21"], "lb": 0.38, "inches": 6.2, "spread": 0.75, "kick": 0.82, "aim": 0.95},
	"g17_slide": {"n": "Glock slide", "slot": "slide", "for": ["g17", "g21"], "lb": 0.75}, "g17_slide_cut": {"n": "Glock lightened slide", "slot": "slide", "for": ["g17", "g21"], "lb": 0.62, "pull": 0.92, "aim": 1.04, "kick": 1.05},
	"g17_well": {"n": "Glock magazine funnel", "slot": "well", "for": ["g17", "g21"], "lb": 0.1, "reload": 0.85}, "g17_sleeve": {"n": "Rubber grip sleeve", "slot": "sleeve", "for": ["g17", "g21"], "lb": 0.06, "kick": 0.94, "sway": 0.94},
	"g17_sights_tall": {"n": "Glock tall night sights", "slot": "sights", "for": ["g17", "g21"], "lb": 0.07, "aim": 1.05}, "g17_sights_fiber": {"n": "Glock fiber sights", "slot": "sights", "for": ["g17", "g21"], "lb": 0.05, "aim": 1.1},
	"g17_sights": {"n": "Glock sights", "slot": "sights", "for": ["g17", "g21"], "lb": 0.05, "like": "g_sights"},
	"g17_sights_night": {"n": "Glock night sights", "slot": "sights", "for": ["g17", "g21"], "lb": 0.06, "aim": 1.08, "like": "g_sights_night"},
	"g17_reflex": {"n": "Pistol red dot", "slot": "sights", "for": ["g17", "g21"], "lb": 0.1, "aim": 1.12, "optic": 1.0, "mark": "dot", "like": "g_reflex"},
	"g17_trigger": {"n": "Glock trigger", "slot": "trigger", "for": ["g17", "g21"], "lb": 0.05, "like": "g_trigger"},
	"g17_trigger_race": {"n": "Glock race trigger", "slot": "trigger", "for": ["g17", "g21"], "lb": 0.05, "spread": 0.85, "sway": 0.85, "pull": 0.8, "like": "g_trigger_race"},
	"pistol_light": {"n": "Pistol light", "slot": "rail", "for": ["g17", "g21"], "lb": 0.26, "light": 1.0}, "pistol_laser": {"n": "Pistol laser", "slot": "rail", "for": ["g17", "g21"], "lb": 0.2, "laser": true},
	"comp_9": {"n": "9 mm compensator", "slot": "muzzle", "for": ["g17"], "lb": 0.17, "kick": 0.68, "loud": 1.1}, "comp_45": {"n": ".45 compensator", "slot": "muzzle", "for": ["g21"], "lb": 0.2, "kick": 0.68, "loud": 1.1},
	"suppressor_9": {"n": "9 mm suppressor", "slot": "muzzle", "for": ["g17"], "lb": 0.55, "kick": 0.85, "loud": 0.30, "aim": 0.88}, "suppressor_45": {"n": ".45 suppressor", "slot": "muzzle", "for": ["g21"], "lb": 0.7, "kick": 0.85, "loud": 0.26, "aim": 0.86},

	# The AR family.
	"ar_barrel_10": {"n": "AR barrel, 10.3 inch", "slot": "barrel", "for": ["ar"], "lb": 1.3, "inches": 10.3, "thread": true, "aim": 1.12, "kick": 1.08, "loud": 1.15, "spread": 1.15},
	"ar_barrel_14": {"n": "AR barrel, 14.5 inch", "slot": "barrel", "for": ["ar"], "lb": 1.6, "inches": 14.5, "thread": true},
	"ar_barrel_16": {"n": "AR barrel, 16 inch", "slot": "barrel", "for": ["ar"], "lb": 1.7, "inches": 16.0, "thread": true, "aim": 0.98},
	"ar_barrel_18": {"n": "AR match barrel, 18 inch", "slot": "barrel", "for": ["ar"], "lb": 2.3, "inches": 18.0, "thread": true, "aim": 0.92, "spread": 0.5, "kick": 0.92},
	"ar_barrel_20": {"n": "AR barrel, 20 inch", "slot": "barrel", "for": ["ar"], "lb": 2.0, "inches": 20.0, "thread": true, "aim": 0.92, "spread": 0.9, "kick": 0.95},
	"hider_556": {"n": "5.56 flash hider", "slot": "muzzle", "for": ["ar"], "lb": 0.13}, "brake_556": {"n": "5.56 muzzle brake", "slot": "muzzle", "for": ["ar"], "lb": 0.2, "kick": 0.6, "loud": 1.2},
	"suppressor_556": {"n": "5.56 suppressor", "slot": "muzzle", "for": ["ar"], "lb": 1.0, "kick": 0.8, "loud": 0.34, "aim": 0.92}, "suppressor_556_short": {"n": "5.56 short suppressor", "slot": "muzzle", "for": ["ar"], "lb": 0.6, "kick": 0.88, "loud": 0.5, "aim": 0.97},
	"hider_prong": {"n": "5.56 three prong flash hider", "slot": "muzzle", "for": ["ar"], "lb": 0.12, "loud": 0.97},
	"ar_guard_plain": {"n": "AR plastic handguard", "slot": "guard", "for": ["ar"], "lb": 0.6}, "ar_guard_quad": {"n": "AR quad rail", "slot": "guard", "for": ["ar"], "lb": 0.95, "rails": true, "aim": 0.97},
	"ar_guard_free": {"n": "AR free floating handguard", "slot": "guard", "for": ["ar"], "lb": 0.7, "rails": true, "spread": 0.8}, "ar_guard_moe": {"n": "AR slotted handguard", "slot": "guard", "for": ["ar"], "lb": 0.65, "rails": true, "aim": 1.02},
	"ar_stock_m4": {"n": "M4 sliding stock", "slot": "stock", "for": ["ar"], "lb": 0.8}, "ar_stock_a2": {"n": "A2 fixed stock", "slot": "stock", "for": ["ar"], "lb": 1.3, "kick": 0.88, "sway": 0.9, "aim": 0.95},
	"ar_stock_wide": {"n": "AR stock with cheek rest", "slot": "stock", "for": ["ar"], "lb": 0.95, "kick": 0.86, "sway": 0.8}, "ar_stock_slim": {"n": "AR light stock", "slot": "stock", "for": ["ar"], "lb": 0.5, "aim": 1.06, "kick": 1.05},
	"ar_stock_pdw": {"n": "AR short wire stock", "slot": "stock", "for": ["ar"], "lb": 0.7, "aim": 1.1, "kick": 1.12, "sway": 1.1}, "ar_stock_precise": {"n": "AR precision stock", "slot": "stock", "for": ["ar"], "lb": 1.6, "kick": 0.84, "sway": 0.7, "aim": 0.9},
	"ar_grip_moe": {"n": "AR grip with a core", "slot": "grip", "for": ["ar"], "lb": 0.18, "sway": 0.95, "aim": 1.02},
	"ar_charge": {"n": "AR charging handle", "slot": "charge", "for": ["ar"], "lb": 0.08}, "ar_charge_wide": {"n": "AR wide charging handle", "slot": "charge", "for": ["ar"], "lb": 0.1, "reload": 0.93},
	"ar_grip_a2": {"n": "A2 pistol grip", "slot": "grip", "for": ["ar"], "lb": 0.15}, "ar_grip_round": {"n": "Rubber pistol grip", "slot": "grip", "for": ["ar"], "lb": 0.2, "kick": 0.94, "sway": 0.92},
	"ar_handle": {"n": "Carry handle with sight", "slot": "sights", "for": ["ar"], "not": ["m16a2"], "lb": 0.6}, "ar_flip": {"n": "Folding iron sights", "slot": "sights", "for": ["ar"], "not": ["m16a2"], "lb": 0.25, "aim": 1.04, "mesh": "flip_rear"},
	"ar_trigger": {"n": "AR trigger", "slot": "trigger", "for": ["ar"], "lb": 0.1}, "ar_trigger_race": {"n": "AR match trigger", "slot": "trigger", "for": ["ar"], "lb": 0.1, "spread": 0.85, "sway": 0.85, "pull": 0.85},
	"fore_vertical": {"n": "Vertical grip", "slot": "under", "for": ["ar", "r870"], "lb": 0.25, "kick": 0.85, "aim": 0.98}, "fore_angled": {"n": "Angled grip", "slot": "under", "for": ["ar", "r870"], "lb": 0.18, "kick": 0.91, "aim": 1.06},
	"fore_stubby": {"n": "Short grip", "slot": "under", "for": ["ar", "r870"], "lb": 0.15, "kick": 0.9, "aim": 1.02}, "bipod": {"n": "Bipod", "slot": "under", "for": ["ar", "r700"], "lb": 0.75, "sway": 0.6, "kick": 0.9, "aim": 0.9},
	"rail_light": {"n": "Rifle light", "slot": "side", "for": ["ar", "r870"], "lb": 0.4, "light": 1.5}, "rail_laser": {"n": "Rifle laser", "slot": "side", "for": ["ar", "r870"], "lb": 0.45, "laser": true},

	# Sights for every long gun.
	"optic_dot": {"n": "Red dot sight", "slot": "sights", "for": ["ar", "r22", "r870", "r700"], "lb": 0.4, "aim": 1.12, "optic": 1.0, "mark": "dot", "up": 35.5, "eye": 150.0},
	"optic_micro": {"n": "Micro red dot", "slot": "sights", "for": ["ar", "r22", "r870", "r700"], "lb": 0.25, "aim": 1.15, "optic": 1.0, "mark": "dot", "up": 35.5, "eye": 150.0},
	"optic_holo": {"n": "Holographic sight", "slot": "sights", "for": ["ar", "r22", "r870", "r700"], "not": ["m16a2"], "lb": 0.7, "aim": 1.12, "optic": 1.0, "mark": "ring", "up": 34.0, "eye": 160.0},
	"optic_acog": {"n": "Combat scope, 4 power", "slot": "sights", "for": ["ar", "r870", "r700"], "lb": 0.75, "aim": 0.96, "optic": 4.0, "mark": "chevron", "up": 33.0, "eye": 110.0},
	"optic_combat": {"n": "Scope, 1 to 6 power", "slot": "sights", "for": ["ar", "r700", "r22"], "not": ["m16a2"], "lb": 1.3, "aim": 0.92, "optic": [1.5, 6.0], "mark": "circle", "up": 37.0, "eye": 190.0},
	"optic_hunting": {"n": "Hunting scope, 3 to 9 power", "slot": "sights", "for": ["r700", "r22", "ar"], "lb": 1.1, "aim": 0.90, "optic": [3.0, 9.0], "mark": "duplex", "up": 30.0, "eye": 200.0},
	"optic_long": {"n": "Long range scope, 4 to 16 power", "slot": "sights", "for": ["r700", "ar"], "not": ["m16a2"], "lb": 1.7, "aim": 0.82, "optic": [4.0, 16.0], "mark": "mil", "up": 34.0, "eye": 220.0},

	# Ruger 10/22.
	"r22_stock_birch": {"n": "10/22 birch stock", "slot": "stock", "for": ["r22"], "lb": 1.8}, "r22_stock_synthetic": {"n": "10/22 synthetic stock", "slot": "stock", "for": ["r22"], "lb": 1.4, "aim": 1.05},
	"r22_stock_folding": {"n": "10/22 folding stock", "slot": "stock", "for": ["r22"], "lb": 1.9, "aim": 1.08, "hold": "grip"}, "r22_stock_target": {"n": "10/22 target stock", "slot": "stock", "for": ["r22"], "lb": 2.4, "hold": "grip", "sway": 0.75, "kick": 0.9, "aim": 0.93},
	"r22_sights_fiber": {"n": "10/22 fiber sights", "slot": "sights", "for": ["r22"], "lb": 0.05, "aim": 1.08}, "r22_sights_peep": {"n": "10/22 aperture sights", "slot": "sights", "for": ["r22"], "lb": 0.1, "aim": 1.03, "spread": 0.92},
	"r22_barrel_sporter": {"n": "10/22 barrel", "slot": "barrel", "for": ["r22"], "lb": 1.5, "inches": 18.5}, "r22_barrel_threaded": {"n": "10/22 threaded barrel", "slot": "barrel", "for": ["r22"], "lb": 1.3, "inches": 16.1, "thread": true, "aim": 1.06},
	"r22_barrel_bull": {"n": "10/22 heavy barrel", "slot": "barrel", "for": ["r22"], "lb": 3.2, "inches": 20.0, "spread": 0.5, "sway": 0.8, "aim": 0.86},
	"r22_sights": {"n": "10/22 iron sights", "slot": "sights", "for": ["r22"], "lb": 0.05}, "r22_trigger": {"n": "10/22 trigger", "slot": "trigger", "for": ["r22"], "lb": 0.1}, "r22_trigger_race": {"n": "10/22 match trigger", "slot": "trigger", "for": ["r22"], "lb": 0.1, "spread": 0.85, "sway": 0.85, "pull": 0.8},
	"hider_22": {"n": ".22 flash hider", "slot": "muzzle", "for": ["r22"], "lb": 0.1}, "suppressor_22": {"n": ".22 suppressor", "slot": "muzzle", "for": ["r22"], "lb": 0.35, "loud": 0.16},

	# Remington 700.
	"r700_stock_walnut": {"n": "700 walnut stock", "slot": "stock", "for": ["r700"], "lb": 2.2, "rails": true}, "r700_stock_synthetic": {"n": "700 synthetic stock", "slot": "stock", "for": ["r700"], "lb": 1.8, "aim": 1.04, "kick": 1.04, "rails": true},
	"r700_stock_tactical": {"n": "700 tactical stock", "slot": "stock", "for": ["r700"], "lb": 2.9, "sway": 0.78, "kick": 0.85, "aim": 0.94, "rails": true}, "r700_barrel_fluted": {"n": "700 fluted barrel, 26 inch", "slot": "barrel", "for": ["r700"], "lb": 3.6, "inches": 26.0, "spread": 0.5, "kick": 0.9, "aim": 0.86},
	"r700_stock_chassis": {"n": "700 target chassis", "slot": "stock", "for": ["r700"], "lb": 3.9, "hold": "grip", "kick": 0.78, "sway": 0.65, "spread": 0.7, "aim": 0.88, "rails": true},
	"r700_barrel_sporter": {"n": "700 barrel, 22 inch", "slot": "barrel", "for": ["r700"], "lb": 2.3, "inches": 22.0}, "r700_barrel_heavy": {"n": "700 heavy barrel, 24 inch", "slot": "barrel", "for": ["r700"], "lb": 3.8, "inches": 24.0, "spread": 0.55, "kick": 0.88, "aim": 0.88},
	"r700_barrel_threaded": {"n": "700 threaded barrel, 20 inch", "slot": "barrel", "for": ["r700"], "lb": 3.0, "inches": 20.0, "thread": true, "spread": 0.7, "aim": 0.97},
	"r700_sights": {"n": "700 iron sights", "slot": "sights", "for": ["r700"], "lb": 0.1},
	"r700_floor": {"n": "700 floor plate", "slot": "feed", "for": ["r700"], "lb": 0.2, "holds": 4}, "r700_box": {"n": "700 box magazine kit", "slot": "feed", "for": ["r700"], "lb": 0.3, "box": true, "mesh": "r700_well"},
	"r700_bolt": {"n": "700 bolt", "slot": "bolt", "for": ["r700"], "lb": 0.8}, "r700_bolt_knob": {"n": "700 bolt with big knob", "slot": "bolt", "for": ["r700"], "lb": 0.85, "pull": 0.78},
	"r700_trigger": {"n": "700 trigger", "slot": "trigger", "for": ["r700"], "lb": 0.1}, "r700_trigger_race": {"n": "700 match trigger", "slot": "trigger", "for": ["r700"], "lb": 0.1, "spread": 0.8, "sway": 0.8},
	"brake_308": {"n": ".308 muzzle brake", "slot": "muzzle", "for": ["r700"], "lb": 0.3, "kick": 0.55, "loud": 1.2}, "suppressor_308": {"n": ".308 suppressor", "slot": "muzzle", "for": ["r700"], "lb": 1.2, "kick": 0.75, "loud": 0.34, "aim": 0.92},

	# Remington 870.
	"r870_stock_walnut": {"n": "870 walnut stock", "slot": "stock", "for": ["r870"], "lb": 1.4}, "r870_stock_synthetic": {"n": "870 synthetic stock", "slot": "stock", "for": ["r870"], "lb": 1.2, "aim": 1.03},
	"r870_stock_tactical": {"n": "870 stock with pistol grip", "slot": "stock", "for": ["r870"], "lb": 1.6, "hold": "grip", "kick": 0.85, "sway": 0.9}, "r870_stock_grip": {"n": "870 bare pistol grip", "slot": "stock", "for": ["r870"], "lb": 0.5, "hold": "grip", "kick": 1.5, "aim": 1.2, "spread": 1.1, "sway": 1.4},
	"r870_stock_folding": {"n": "870 folding stock", "slot": "stock", "for": ["r870"], "lb": 1.5, "hold": "grip", "kick": 0.95, "aim": 1.08}, "r870_pump_light": {"n": "870 fore-end with a light", "slot": "forend", "for": ["r870"], "lb": 0.9, "light": 1.5},
	"r870_barrel_20": {"n": "870 slug barrel, 20 inch", "slot": "barrel", "for": ["r870"], "lb": 1.9, "inches": 20.0, "aim": 1.06, "pattern": 0.85, "spread": 0.7}, "r870_shield": {"n": "870 heat shield", "slot": "shield", "for": ["r870"], "lb": 0.3, "bare": true},
	"r870_pump_walnut": {"n": "870 walnut fore-end", "slot": "forend", "for": ["r870"], "lb": 0.5}, "r870_pump_synthetic": {"n": "870 synthetic fore-end", "slot": "forend", "for": ["r870"], "lb": 0.45, "pull": 0.95}, "r870_pump_rail": {"n": "870 fore-end with rails", "slot": "forend", "for": ["r870"], "lb": 0.7, "rails": true},
	"r870_barrel_14": {"n": "870 barrel, 14 inch", "slot": "barrel", "for": ["r870"], "lb": 1.5, "inches": 14.0, "aim": 1.16, "kick": 1.08, "loud": 1.1, "pattern": 1.15}, "r870_barrel_18": {"n": "870 barrel, 18.5 inch", "slot": "barrel", "for": ["r870"], "lb": 1.8, "inches": 18.5, "aim": 1.10, "pattern": 1.05},
	"r870_barrel_26": {"n": "870 ribbed barrel, 26 inch", "slot": "barrel", "for": ["r870"], "lb": 2.1, "inches": 26.0, "aim": 1.02, "rib": true}, "r870_barrel_28": {"n": "870 ribbed barrel, 28 inch", "slot": "barrel", "for": ["r870"], "lb": 2.2, "inches": 28.0, "rib": true},
	"choke_open": {"n": "Cylinder choke", "slot": "choke", "for": ["r870"], "lb": 0.05, "pattern": 1.35}, "choke_improved": {"n": "Improved choke", "slot": "choke", "for": ["r870"], "lb": 0.05, "pattern": 1.15},
	"choke_modified": {"n": "Modified choke", "slot": "choke", "for": ["r870"], "lb": 0.05, "pattern": 1.0}, "choke_full": {"n": "Full choke", "slot": "choke", "for": ["r870"], "lb": 0.05, "pattern": 0.72},
	"r870_tube_4": {"n": "870 tube cap, 4 shells", "slot": "tube", "for": ["r870"], "lb": 0.2, "holds": 4}, "r870_tube_6": {"n": "870 longer tube, 6 shells", "slot": "tube", "for": ["r870"], "lb": 0.5, "holds": 6, "aim": 0.97}, "r870_tube_8": {"n": "870 longest tube, 8 shells", "slot": "tube", "for": ["r870"], "lb": 0.8, "holds": 8, "aim": 0.93},
	"r870_bead": {"n": "Brass bead", "slot": "sights", "for": ["r870"], "lb": 0.05}, "r870_ghost": {"n": "870 ghost ring sights", "slot": "sights", "for": ["r870"], "lb": 0.2, "aim": 1.05},
	"r870_saddle": {"n": "Shell holder", "slot": "saddle", "for": ["r870"], "lb": 0.3, "reload": 0.72}, "r870_trigger": {"n": "870 trigger", "slot": "trigger", "for": ["r870"], "lb": 0.1}, "r870_trigger_race": {"n": "870 match trigger", "slot": "trigger", "for": ["r870"], "lb": 0.1, "spread": 0.9, "sway": 0.85},
}

const MAGS := {
	"mag_1911": {"n": "1911 magazine", "for": ["1911"], "holds": 7, "lb": 0.15, "cal": "45"},
	"mag_g17": {"n": "Glock 17 magazine", "for": ["g17"], "holds": 17, "lb": 0.17, "cal": "9mm", "mesh": "g17_mag_std"}, "mag_g17_33": {"n": "Glock 17 magazine, 33 rounds", "for": ["g17"], "holds": 33, "lb": 0.26, "cal": "9mm", "mesh": "g17_mag_long", "aim": 0.95},
	"mag_g17_50": {"n": "Glock 17 drum, 50 rounds", "for": ["g17"], "holds": 50, "lb": 0.9, "cal": "9mm", "mesh": "g17_mag_drum", "aim": 0.82, "reload": 1.25},
	"mag_g17_19": {"n": "Glock 17 magazine, 19 rounds", "for": ["g17"], "holds": 19, "lb": 0.19, "cal": "9mm", "mesh": "g17_mag_plus"}, "mag_g17_24": {"n": "Glock 17 magazine, 24 rounds", "for": ["g17"], "holds": 24, "lb": 0.22, "cal": "9mm", "mesh": "g17_mag_mid", "aim": 0.98},
	"mag_g21_15": {"n": "Glock 21 magazine, 15 rounds", "for": ["g21"], "holds": 15, "lb": 0.21, "cal": "45", "mesh": "g21_mag_plus"},
	"mag_g21": {"n": "Glock 21 magazine", "for": ["g21"], "holds": 13, "lb": 0.19, "cal": "45", "mesh": "g21_mag_std"}, "mag_g21_26": {"n": "Glock 21 magazine, 26 rounds", "for": ["g21"], "holds": 26, "lb": 0.3, "cal": "45", "mesh": "g21_mag_long", "aim": 0.95},
	"mag_22": {"n": "10/22 magazine", "for": ["r22"], "holds": 10, "lb": 0.17, "cal": "22", "mesh": "r22_mag_10"}, "mag_22_25": {"n": "10/22 magazine, 25 rounds", "for": ["r22"], "holds": 25, "lb": 0.24, "cal": "22", "mesh": "r22_mag_25"},
	"mag_22_15": {"n": "10/22 magazine, 15 rounds", "for": ["r22"], "holds": 15, "lb": 0.2, "cal": "22", "mesh": "r22_mag_15"}, "mag_22_50": {"n": "10/22 drum, 50 rounds", "for": ["r22"], "holds": 50, "lb": 0.6, "cal": "22", "mesh": "r22_mag_50", "aim": 0.9, "reload": 1.2},
	"mag_ar_20": {"n": "5.56 magazine, 20 rounds", "for": ["ar"], "holds": 20, "lb": 0.2, "cal": "556", "mesh": "ar_mag_20", "aim": 1.04}, "mag_ar_30": {"n": "5.56 magazine, 30 rounds", "for": ["ar"], "holds": 30, "lb": 0.25, "cal": "556", "mesh": "ar_mag_30"},
	"mag_ar_40": {"n": "5.56 magazine, 40 rounds", "for": ["ar"], "holds": 40, "lb": 0.32, "cal": "556", "mesh": "ar_mag_40", "aim": 0.95}, "mag_ar_60": {"n": "5.56 drum, 60 rounds", "for": ["ar"], "holds": 60, "lb": 1.0, "cal": "556", "mesh": "ar_mag_60", "aim": 0.86, "reload": 1.2},
	"mag_ar_30p": {"n": "5.56 plastic magazine, 30 rounds", "for": ["ar"], "holds": 30, "lb": 0.28, "cal": "556", "mesh": "ar_mag_30p"}, "mag_ar_100": {"n": "5.56 double drum, 100 rounds", "for": ["ar"], "holds": 100, "lb": 2.2, "cal": "556", "mesh": "ar_mag_100", "aim": 0.72, "reload": 1.4},
	"mag_r700_5": {"n": ".308 magazine, 5 rounds", "for": ["r700"], "holds": 5, "lb": 0.35, "cal": "308", "mesh": "r700_mag_5"}, "mag_r700_10": {"n": ".308 magazine, 10 rounds", "for": ["r700"], "holds": 10, "lb": 0.5, "cal": "308", "mesh": "r700_mag_10", "aim": 0.96},
}

## What the plastic is painted. (The first is how it comes.)
const PAINTS := [["Black", Color(0.200, 0.198, 0.196)], ["Sand", Color(0.560, 0.470, 0.340)], ["Olive", Color(0.285, 0.310, 0.200)], ["Gray", Color(0.420, 0.430, 0.440)], ["Brown", Color(0.330, 0.245, 0.170)],
	["Snow", Color(0.820, 0.830, 0.830)], ["Forest", Color(0.130, 0.240, 0.150)], ["Blue", Color(0.120, 0.220, 0.420)], ["Red", Color(0.520, 0.110, 0.090)], ["Orange", Color(0.860, 0.380, 0.060)], ["Pink", Color(0.860, 0.420, 0.560)]]

## What lies on shelves and hangs on walls is only drawn as some gun: which one it is shows when it is picked up. [id, how often]
const FOUND := {
	"handgun": [["glock_17", 5.0], ["glock_21", 3.0], ["pistol", 2.0]], "black_rifle": [["m4a1", 3.0], ["m16a2", 2.0]], "tactical_rifle": [["m4a1", 3.0], ["m16a2", 2.0]],
	"hunting_rifle": [["rem_700", 3.0], ["ruger_1022", 2.0]], "shotgun": [["rem_870", 1.0]], "rifle_scope": [["optic_hunting", 3.0], ["optic_combat", 1.5], ["optic_long", 1.0], ["optic_acog", 1.0]], "red_dot": [["optic_dot", 3.0], ["optic_holo", 1.5], ["g17_reflex", 1.5]],
}


# ------------------------------------------------------------------ what is what

static func is_gun(id: String) -> bool:
	return ALL.has(id)


static func is_mag(id: String) -> bool:
	return MAGS.has(id)


static func is_ammo(id: String) -> bool:
	return LOADS.has(id)


static func is_part(id: String) -> bool:
	return PARTS.has(id)


static func known(id: String) -> bool:
	return ALL.has(id) or MAGS.has(id) or PARTS.has(id) or LOADS.has(id)


## For Items.info().
static func info(id: String) -> Dictionary:
	if ALL.has(id):
		return {"n": ALL[id].n, "lb": ALL[id].lb, "tool": true, "lay": true}
	if LOADS.has(id):
		return {"n": LOADS[id].n, "lb": LOADS[id].lb, "shelf": "gp_ammo"}
	var p: Dictionary = MAGS[id] if MAGS.has(id) else PARTS[id]
	return {"n": p.n, "lb": p.lb, "lay": true, "shelf": "gp_optics" if (ItemKinds.GOODS.gp_optics as Array).any(func(r): return r is Array and r[0] == id) else "gp_hunt"}


static func family(gun: Dictionary) -> String:
	return ALL[gun.id].family


## Is this part or magazine made for that gun?
static func fits(id: String, gun: Dictionary) -> bool:
	var p: Dictionary = MAGS[id] if MAGS.has(id) else PARTS.get(id, {})
	return p.has("for") and family(gun) in p.for and not gun.id in p.get("not", [])


static func part(gun: Dictionary, slot: String) -> String:
	return String((gun.get("parts", {}) as Dictionary).get(slot, ""))


static func has_part(gun: Dictionary, field: String) -> bool:
	return (gun.get("parts", {}) as Dictionary).values().any(func(id): return PARTS[id].has(field))


## Everything but the parts multiplied: the gun, its parts and its magazine.
static func factor(gun: Dictionary, field: String) -> float:
	var f := 1.0
	for id: String in (gun.get("parts", {}) as Dictionary).values():
		f *= float(PARTS[id].get(field, 1.0))
	var m: String = (gun.get("mag", {}) as Dictionary).get("id", "")
	return f * float(MAGS[m].get(field, 1.0)) if MAGS.has(m) else f


static func inches(gun: Dictionary) -> float:
	var b := part(gun, "barrel")
	return float(PARTS[b].inches) if b != "" else float(ALL[gun.id].inches)


## "pistol", "grip" or "wrist".
static func hands(gun: Dictionary) -> String:
	var s := part(gun, "stock")
	return String(PARTS[s].get("hold", ALL[gun.id].hands)) if s != "" else String(ALL[gun.id].hands)


static func long(gun: Dictionary) -> bool:
	return ALL[gun.id].hands != "pistol"


static func mode(gun: Dictionary) -> String:
	var m: Array = ALL[gun.id].modes
	return m[int(gun.get("mode", 0)) % m.size()]


static func by_hand(gun: Dictionary) -> bool:
	return mode(gun) in [PUMP, BOLT]


# ------------------------------------------------------------------ rounds

static func left(mag: Dictionary) -> int:
	var n := 0
	for r: Array in mag.get("in", []):
		n += int(r[1])
	return n


static func holds(gun: Dictionary, mag: Dictionary) -> int:
	if mag.is_empty():
		return 0
	if MAGS.has(mag.id):
		return MAGS[mag.id].holds
	for id: String in (gun.get("parts", {}) as Dictionary).values():
		if PARTS[id].has("holds"):
			return PARTS[id].holds
	return 0


## Does it have a magazine that stays in it, filled round by round?
static func tube(gun: Dictionary) -> bool:
	return ALL[gun.id].mag == "tube" and not has_part(gun, "box")


static var popped := Stars.MID      ## how good the round was that came out of a magazine last


## The next round goes from the magazine into the chamber. ("cq": how good it is, if it isn't mid grade.)
static func feed(gun: Dictionary) -> void:
	popped = Stars.MID
	gun["chamber"] = pop(gun.mag)
	gun.erase("cq")
	if popped != Stars.MID:
		gun["cq"] = popped


## The next round out of a magazine, or "".
static func pop(mag: Dictionary) -> String:
	var rows: Array = mag.get("in", [])
	while not rows.is_empty() and int(rows[-1][1]) <= 0:
		rows.pop_back()
	if rows.is_empty():
		return ""
	rows[-1][1] = int(rows[-1][1]) - 1
	var id: String = rows[-1][0]
	popped = int(rows[-1][2]) if rows[-1].size() > 2 else Stars.MID
	if rows[-1][1] <= 0:
		rows.pop_back()
	return id


## q: how good these rounds are (Stars). A row of a magazine is [load, how many], and [load, how many, q] if they aren't mid grade.
static func push(mag: Dictionary, load_: String, n := 1, q := Stars.MID) -> void:
	if n <= 0:
		return
	if not mag.has("in"):
		mag["in"] = []
	var rows: Array = mag.in
	if not rows.is_empty() and rows[-1][0] == load_ and (int(rows[-1][2]) if rows[-1].size() > 2 else Stars.MID) == q:
		rows[-1][1] = int(rows[-1][1]) + n
	else:
		rows.append([load_, n] if q == Stars.MID else [load_, n, q])


static func full_mag(id: String, load_: String, n := -1) -> Dictionary:
	var m := {"id": id, "in": []}
	push(m, load_, MAGS[id].holds if n < 0 else n)
	return m


## What the next shot is: the one in the chamber, or on top of the magazine.
static func next_load(gun: Dictionary) -> String:
	if String(gun.get("chamber", "")) != "":
		return gun.chamber
	var rows: Array = (gun.get("mag", {}) as Dictionary).get("in", [])
	return String(rows[-1][0]) if not rows.is_empty() else ""


static func loaded(gun: Dictionary) -> int:
	return left(gun.get("mag", {})) + (1 if String(gun.get("chamber", "")) != "" else 0)


## Muzzle velocity in meters per second.
static func speed(load_: String, barrel: float) -> float:
	var l: Dictionary = LOADS[load_]
	return maxf(float(l.fps) + (barrel - float(l.inches)) * float(l.per), float(l.fps) * 0.6) * Ballistics.FPS


## Newton seconds that kick: what leaves the barrel, and the gas behind it, which is half as fast again.
static func impulse(load_: String, barrel: float) -> float:
	var l: Dictionary = LOADS[load_]
	var much: Array = l.get("pellets", [1, 1])
	var lead := float(l.grains) * float(much[0]) * float(much[1]) * Ballistics.GRAIN
	return (lead + float(l.gas) * Ballistics.GRAIN * 1.5) * speed(load_, barrel)


# ------------------------------------------------------------------ making them

## A gun as it comes from the factory, with an empty magazine.
static func fresh(id: String) -> Dictionary:
	var g := {"id": id, "parts": (ALL[id].comes as Dictionary).duplicate(), "chamber": "", "mode": 0}
	g["mag"] = {"id": ALL[id].mag, "in": []}
	return g


## Rounds a gun is found with.
static func plain_load(cal: String) -> String:
	for id: String in LOADS:
		if LOADS[id].cal == cal:
			return id
	return ""


## One as people had it: now and then with other parts, a few rounds in it or none. The same number gives the same gun.
static func found(id: String, number: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var g := fresh(id)
	var list := PARTS.keys().filter(func(p): return fits(p, g))
	for slot: String in ALL[id].slots:
		if rng.randf() > 0.16:
			continue
		var some := list.filter(func(p): return PARTS[p].slot == slot and p != part(g, slot))
		if not some.is_empty():
			put_part(g, some[rng.randi() % some.size()])
	if rng.randf() < 0.35:
		g.paint = 1 + rng.randi() % (PAINTS.size() - 1) if rng.randf() < 0.4 else 0
	if not tube(g) and g.mag.id == "tube":
		g.mag = {"id": "mag_r700_5", "in": []}
	if not tube(g) and rng.randf() < 0.2:
		var mags := MAGS.keys().filter(func(m): return fits(m, g))
		g.mag = {"id": mags[rng.randi() % mags.size()], "in": []}
	if rng.randf() < 0.45:
		push(g.mag, plain_load(ALL[id].cal), rng.randi_range(1, maxi(holds(g, g.mag), 1)))
	return g


## Turns what was drawn on a shelf, and what was written down by an earlier version, into the real thing.
static func mend(it: Dictionary) -> void:
	if FOUND.has(it.id):
		var number := hash([it.id, it.get("of", {}), it.get("v", 0)])
		var rows: Array = FOUND[it.id]
		var sum := 0.0
		for r: Array in rows:
			sum += float(r[1])
		var x := fposmod(number * 0.000713, 1.0) * sum
		var id: String = rows[-1][0]
		for r: Array in rows:
			x -= float(r[1])
			if x <= 0.0:
				id = r[0]
				break
		it.erase("of")
		it.erase("v")
		it["id"] = id
		if ALL.has(id):
			it.merge(found(id, number), true)
	if not ALL.has(it.id):
		return
	if it.has("rounds"):                 # the 1911 before there were magazines
		it["mag"] = full_mag("mag_1911", "ammo_45", int(it.rounds))
		it["chamber"] = "ammo_45" if int(it.get("chamber", 0)) > 0 else ""
		it.erase("rounds")
	it.merge(fresh(it.id))
	# Parts a later version no longer knows.
	for slot: String in (it.parts as Dictionary).keys():
		if not PARTS.has(it.parts[slot]):
			it.parts.erase(slot)
	for slot: String in ALL[it.id].comes:
		if not it.parts.has(slot):
			it.parts[slot] = ALL[it.id].comes[slot]
	if it.mag.has("id") and it.mag.id != "tube" and not MAGS.has(it.mag.id):
		it.mag = {}


# ------------------------------------------------------------------ putting parts on

## Why a part can't go on, or "".
static func why_not(gun: Dictionary, id: String) -> String:
	var p: Dictionary = PARTS[id]
	if not fits(id, gun) or not p.slot in ALL[gun.id].slots:
		return "That doesn't fit the %s." % ALL[gun.id].n
	if p.slot == "muzzle" and not PARTS[part(gun, "barrel")].has("thread"):
		return "It needs a threaded barrel."
	if p.has("bare") and PARTS[part(gun, "barrel")].has("rib"):
		return "It needs a barrel without a rib."
	if p.has("rib") and part(gun, "shield") != "":
		return "The heat shield is in the way."
	if p.slot in ["under", "side"] and not has_part(gun, "rails"):
		return "It needs a %s with rails." % ("fore-end" if gun.id == "rem_870" else "handguard")
	return ""


## Puts it on without asking. Returns the ids of what came off for it, how good those are is in came_off. q: how good the new one is.
static func put_part(gun: Dictionary, id: String, q := Stars.MID) -> Array:
	var slot: String = PARTS[id].slot
	if why_not(gun, id) != "":
		return [id]
	var off := []
	came_off = {}
	if part(gun, slot) != "":
		off.append(part(gun, slot))
		came_off[part(gun, slot)] = part_q(gun, slot)
	gun.parts[slot] = id
	if not gun.has("pq"):
		gun["pq"] = {}
	gun.pq[slot] = q
	off.append_array(_loose(gun))
	return off


static func can_take_off(gun: Dictionary, slot: String) -> bool:
	return part(gun, slot) != "" and not (ALL[gun.id].comes as Dictionary).has(slot) or slot == "muzzle" and part(gun, slot) != ""


static func take_part(gun: Dictionary, slot: String) -> Array:
	var id := part(gun, slot)
	came_off = {id: part_q(gun, slot)}
	gun.parts.erase(slot)
	(gun.get("pq", {}) as Dictionary).erase(slot)
	return [id] if id != "" else []


## What no longer holds on after something else went.
static func _loose(gun: Dictionary) -> Array:
	var off := []
	for slot: String in ["muzzle", "under", "side"]:
		var id := part(gun, slot)
		if id != "" and why_not(gun, id) != "":
			came_off[id] = part_q(gun, slot)
			gun.parts.erase(slot)
			(gun.get("pq", {}) as Dictionary).erase(slot)
			off.append(id)
	return off


# ------------------------------------------------------------------ how well it is made (Stars)

static var came_off := {}           ## id of a part -> how good it is, of what put_part() or take_part() took off last
const TIGHT := [1.30, 1.0, 0.78]     ## how far a barrel and sights of each quality scatter
const SOFT := [1.07, 1.0, 0.93]      ## how hard it kicks with such a stock, grip and muzzle
const QUICK := [0.94, 1.0, 1.06]     ## how fast it comes up
const LOAD_TIGHT := [1.20, 1.0, 0.88]
const JAMS := [0.030, 0.007, 0.0015]          ## chance with each shot that the next round doesn't get into the chamber ...
const JAMS_WORN := 7.0               ## ... so many times as often once the gun is worn out
const DUDS := [0.020, 0.004, 0.0008]          ## rounds that don't go off
const FEEDS := [1.6, 1.0, 0.7]       ## magazines


## How good a part of a gun is: as good as the gun, if nobody changed it.
static func part_q(gun: Dictionary, slot: String) -> int:
	return clampi(int((gun.get("pq", {}) as Dictionary).get(slot, Stars.of(gun))), 0, 2)


## One of three numbers for how well those parts of a gun are made, the mean of them. Without such parts it is that of the gun.
static func made(gun: Dictionary, slots: Array, three: Array) -> float:
	var sum := 0.0
	var n := 0
	for slot: String in slots:
		if part(gun, slot) != "":
			sum += float(three[part_q(gun, slot)])
			n += 1
	return sum / n if n > 0 else Stars.by(gun, three)


## Chance that the next round doesn't feed. Pumps and bolts are worked by hand: they never do that.
static func jam_chance(gun: Dictionary) -> float:
	if by_hand(gun):
		return 0.0
	var worn := 1.0 - Stars.cond(gun) / 100.0
	return Stars.by(gun, JAMS) * float(DUDS[clampi(int(gun.get("cq", 1)), 0, 2)] * 20.0 + 0.92) * Stars.by(gun.get("mag", {}), FEEDS) * (1.0 + JAMS_WORN * worn * worn)


static func dud_chance(gun: Dictionary) -> float:
	return DUDS[clampi(int(gun.get("cq", 1)), 0, 2)]


# ------------------------------------------------------------------ for menus

static func weight(it: Dictionary) -> float:
	if LOADS.has(it.id):
		return float(LOADS[it.id].lb) * float(it.get("rounds", LOADS[it.id].box)) / float(LOADS[it.id].box) * int(it.get("n", 1))
	var sum := 0.0
	if ALL.has(it.id):
		sum = ALL[it.id].lb
		for id: String in (it.get("parts", {}) as Dictionary).values():
			sum += float(PARTS[id].lb)
		var m: Dictionary = it.get("mag", {})
		if not m.is_empty():
			sum += weight(m)
	elif MAGS.has(it.id):
		sum = MAGS[it.id].lb
	elif PARTS.has(it.id):
		return float(PARTS[it.id].lb) * int(it.get("n", 1))
	for r: Array in it.get("in", []):
		sum += float(LOADS[r[0]].lb) / float(LOADS[r[0]].box) * int(r[1])
	return sum


static func note(it: Dictionary) -> String:
	if LOADS.has(it.id):
		return "%d rounds" % int(it.get("rounds", LOADS[it.id].box))
	if ALL.has(it.id):
		var m: Dictionary = it.get("mag", {})
		var other := 0
		for slot: String in it.get("parts", {}):
			if it.parts[slot] != (ALL[it.id].comes as Dictionary).get(slot, ""):
				other += 1
		return ("no magazine" if m.is_empty() else "%d + %d rounds" % [left(m), 1 if String(it.get("chamber", "")) != "" else 0]) + ("   %d parts changed" % other if other > 1 else "   1 part changed" if other == 1 else "")
	if MAGS.has(it.id):
		return "%d / %d" % [left(it), int(MAGS[it.id].holds)]
	return ""


## The parts and the gun in numbers from about 0 to 10, for the Guns page.
static func numbers(gun: Dictionary) -> Dictionary:
	var l := next_load(gun)
	if l == "":
		l = plain_load(ALL[gun.id].cal)
	var lb := weight(gun)
	var load_: Dictionary = LOADS[l]
	var much: Array = load_.get("pellets", [1, 1])
	var v := speed(l, inches(gun))
	var joules := 0.5 * float(load_.grains) * float(much[0]) * float(much[1]) * Ballistics.GRAIN * v * v
	return {"lb": lb, "kick": kick(gun, l), "moa": moa(gun, l), "handling": handling(gun), "loud": loud(gun), "fps": v / Ballistics.FPS, "joules": joules, "load": l,
		"holds": holds(gun, gun.get("mag", {})), "pattern": factor(gun, "pattern")}


## How hard it kicks: radians a second the muzzle goes up. A pistol in two hands turns more easily than a stock at the shoulder.
static func kick(gun: Dictionary, load_: String) -> float:
	var kg := weight(gun) * 0.4536 + 0.6
	return impulse(load_, inches(gun)) / kg * (2.95 if not long(gun) else 1.35) * factor(gun, "kick") * made(gun, ["stock", "grip", "muzzle"], SOFT)


static func moa(gun: Dictionary, load_: String) -> float:
	return float(ALL[gun.id].moa) * factor(gun, "spread") * float(LOADS[load_].get("tight", 1.0)) * made(gun, ["barrel", "sights"], TIGHT) * float(LOAD_TIGHT[clampi(int(gun.get("cq", 1)), 0, 2)]) / Stars.fit(gun)


## How fast it comes up: 1.0 is the 1911.
static func handling(gun: Dictionary) -> float:
	var heavy := weight(gun)
	return factor(gun, "aim") * (1.0 / (1.0 + maxf(heavy - 2.8, 0.0) * 0.055)) * (0.92 if long(gun) else 1.0) * made(gun, (gun.get("parts", {}) as Dictionary).keys(), QUICK)


static func loud(gun: Dictionary) -> float:
	return float(CALIBERS[ALL[gun.id].cal].loud) * factor(gun, "loud")


static func quiet(gun: Dictionary) -> bool:
	return part(gun, "muzzle").begins_with("suppressor")


## The name of what is in a slot, for lists.
static func part_name(id: String) -> String:
	return PARTS[id].n if PARTS.has(id) else "Nothing"


## What a part changes compared with another one, in words: [[text, better?], ...]
static func difference(gun: Dictionary, id: String) -> Array:
	var then := gun.duplicate(true)
	if id == "":
		return []
	put_part(then, id)
	var a := numbers(gun)
	var b := numbers(then)
	var out := []
	for row: Array in [["kick", "kick", -1.0], ["moa", "scatter", -1.0], ["handling", "aiming speed", 1.0], ["loud", "noise", -1.0], ["fps", "speed", 1.0], ["pattern", "pattern", -1.0]]:
		var by := float(b[row[0]]) / maxf(float(a[row[0]]), 0.0001) - 1.0
		if absf(by) >= 0.015:
			out.append(["%+d%% %s" % [roundi(by * 100.0), row[1]], by * float(row[2]) > 0.0])
	if int(b.holds) != int(a.holds) and int(b.holds) > 0:
		out.append(["%+d rounds" % (int(b.holds) - int(a.holds)), int(b.holds) > int(a.holds)])
	return out
