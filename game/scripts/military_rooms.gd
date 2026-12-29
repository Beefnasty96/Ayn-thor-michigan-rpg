class_name MilitaryRooms
extends RefCounted
## What is where in a building of the armed forces besides its one big hall (see Military): the rooms of each unit, as HospitalRooms divides them.

## "u" in the data: rooms it has once, then the ones that are repeated to fill its share of the floor.
const UNITS := {
	"front": [["mb_office", "mb_rest", "mb_brief"], ["office", "mb_store", "office"]],
	"offices": [["mb_office", "mb_rest", "mb_brief"], ["office", "office", "mb_store", "mb_office"]],
	"supply": [["mb_supply", "mb_store"], ["mb_supply", "mb_gear", "mb_supply", "office"]],
	"arms": [["mb_arms", "mb_supply"], ["mb_gear", "mb_supply"]],
	"classes": [["mb_class", "mb_rest"], ["mb_class", "mb_class", "office", "mb_brief"]],
	"lockers": [["mb_locker", "mb_shower", "mb_rest"], ["mb_locker", "mb_gear", "mb_weights"]],
	"kitchen": [["mb_kitchen", "mb_pantry"], ["mb_pantry", "mb_kitchen", "mb_store"]],
	"galley": [["mb_galley", "mb_day", "mb_rest"], ["mb_day", "mb_store", "mb_laundry"]],
	"ops": [["mb_ops", "mb_radio", "mb_brief"], ["office", "mb_brief", "mb_radio", "mb_ops"]],
	"radio": [["mb_radio", "mb_rest"], ["mb_radio", "office", "mb_store"]],
	"tower": [["mb_radio", "mb_rest"], ["mb_radio", "mb_store"]],
	"watch": [["mb_ops", "mb_radio", "mb_rest"], ["mb_office", "mb_gear", "office"]],
	"gear": [["mb_gear", "mb_shower"], ["mb_gear", "mb_shop", "mb_store"]],
	"crew": [["mb_bunk", "mb_shower", "mb_day"], ["mb_bunk", "mb_bunk", "mb_laundry", "mb_bunk"]],
	"barfront": [["mb_day", "mb_rest", "mb_shower", "mb_laundry"], ["mb_bunk", "mb_bunk", "mb_store"]],
	"rooms": [["mb_shower", "mb_bunk"], ["mb_bunk", "mb_bunk", "mb_bunk", "mb_day", "mb_bunk", "mb_bunk", "mb_shower"]],
	"messfront": [["mb_rest", "mb_office"], ["mb_store", "office"]],
	"shopfront": [["mb_office", "mb_rest", "mb_shop"], ["mb_shop", "mb_store", "office"]],
	"weights": [["mb_weights"], ["mb_weights", "mb_store"]],
	"chaplain": [["mb_chaplain", "mb_rest"], ["mb_class", "office", "mb_store"]],
	"medfront": [["mb_medwait", "mb_pharm", "mb_rest"], ["mb_medic", "office", "mb_medic"]],
	"medic": [["mb_medic", "mb_rest"], ["mb_medic", "mb_medic", "office", "mb_medic", "mb_store"]],
	"stock": [["mb_supply", "mb_office"], ["mb_supply", "mb_store"]],
	"guard": [["mb_guard", "mb_rest"], ["mb_office", "mb_store"]],
	"lab": [["mb_lab", "mb_brief", "mb_rest"], ["mb_lab", "office", "mb_shop", "mb_lab", "office"]],
	"storage": [["mb_supply"], ["mb_supply", "mb_store"]],
}
## What a role needs to fit: [area, shorter side].
const LEAST := {"mb_office": [9.0, 2.6], "mb_rest": [4.5, 1.7], "mb_brief": [13.0, 3.0], "mb_supply": [8.0, 2.3], "mb_arms": [8.0, 2.4], "mb_class": [16.0, 3.3], "mb_locker": [9.0, 2.5], "mb_shower": [8.0, 2.3],
	"mb_kitchen": [13.0, 3.0], "mb_pantry": [6.0, 2.0], "mb_galley": [12.0, 2.9], "mb_day": [11.0, 2.8], "mb_ops": [14.0, 3.2], "mb_radio": [8.0, 2.4], "mb_gear": [8.0, 2.3], "mb_shop": [10.0, 2.6], "mb_bunk": [8.5, 2.5],
	"mb_laundry": [6.0, 2.0], "mb_weights": [12.0, 2.9], "mb_chaplain": [9.0, 2.6], "mb_medwait": [9.0, 2.6], "mb_medic": [8.5, 2.5], "mb_pharm": [7.0, 2.3], "mb_guard": [7.0, 2.3], "mb_lab": [12.0, 3.0]}
const SMALL := ["mb_store", "mb_rest", "mb_store"]
const PASSED := ["mb_hall", "mb_gear", "mb_hall", "mb_hall"]
const WIDE := {"ops": ["mb_ops", 3], "classes": ["mb_class", 2], "watch": ["mb_ops", 2], "lab": ["mb_lab", 3], "kitchen": ["mb_kitchen", 2], "weights": ["mb_weights", 3], "barfront": ["mb_day", 2]}
const BOOK := {"units": UNITS, "least": LEAST, "small": SMALL, "passed": PASSED, "wide": WIDE, "in": {"main": "mb_lobby"}, "start": "mb_hall", "hall": "mb_hall", "else": ["offices", "office"], "reach": 4.0}
