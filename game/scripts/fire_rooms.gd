class_name FireRooms
extends RefCounted
## What is where in a fire station besides the hall with the engines (see Firehouse): the rooms of each unit, as HospitalRooms divides them.

## "u" in the data: rooms it has once, then the ones that are repeated to fill its share of the floor.
const UNITS := {
	"front": [["fs_watch", "fs_rest", "fs_office"], ["office", "fs_store"]],
	"living": [["fs_kitchen", "fs_day", "fs_rest"], ["fs_day", "fs_laundry", "fs_store"]],
	"gear": [["fs_gear", "fs_air", "fs_laundry"], ["fs_shop", "fs_gear", "fs_store"]],
	"bunks": [["fs_bunk", "fs_shower", "fs_bunk"], ["fs_bunk", "fs_gym", "fs_bunk", "fs_shower"]],
	"training": [["fs_class", "fs_gym"], ["fs_class", "fs_store", "office"]],
	"meeting": [["fs_meeting", "fs_rest"], ["fs_meeting", "fs_store", "office"]],
	"offices": [["fs_office", "fs_rest", "fs_meeting"], ["office", "fs_store", "fs_office"]],
	"small": [["fs_kitchen", "fs_gear", "fs_watch", "fs_rest"], ["fs_day", "fs_store", "fs_air"]],
	"quarters": [["fs_bunk", "fs_shower", "fs_day", "fs_kitchen", "fs_gym", "fs_rest"], ["fs_bunk", "office", "fs_bunk", "fs_store"]],
	"store": [["fs_shop", "fs_store"], ["fs_store", "fs_hose"]],
	"tower": [["fs_hose"], ["fs_hose", "fs_store"]],
	"bay": [["fs_gear"], ["fs_store", "fs_gear"]],
}
## What a role needs to fit: [area, shorter side].
const LEAST := {"fs_kitchen": [13.0, 2.9], "fs_day": [11.0, 2.8], "fs_bunk": [8.0, 2.4], "fs_gear": [8.5, 2.3], "fs_gym": [12.0, 2.9], "fs_class": [16.0, 3.3], "fs_meeting": [13.0, 3.0], "fs_office": [9.0, 2.6],
	"fs_watch": [7.0, 2.3], "fs_shower": [8.0, 2.3], "fs_shop": [10.0, 2.6], "fs_air": [6.5, 2.1], "fs_laundry": [6.0, 2.0], "fs_rest": [4.5, 1.7]}
const SMALL := ["fs_store", "fs_rest", "fs_store"]
## What the others with a way through them are: nothing there stands in the way.
const PASSED := ["fs_hall", "fs_gear", "fs_hall", "fs_hall"]
## Rooms bigger than the others where they are on the lowest floor: [how many rooms of a row].
const WIDE := {"meeting": ["fs_meeting", 3], "training": ["fs_class", 3], "living": ["fs_kitchen", 2]}
const BOOK := {"units": UNITS, "least": LEAST, "small": SMALL, "passed": PASSED, "wide": WIDE, "in": {"main": "fs_lobby"}, "start": "fs_hall", "hall": "fs_hall", "else": ["offices", "office"], "reach": 3.4}
