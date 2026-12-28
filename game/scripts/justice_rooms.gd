class_name JusticeRooms
extends RefCounted
## What is where in a police station, a jail or a prison (see Justice): the rooms of each unit, as HospitalRooms divides them.

## "u" in the data: rooms it has once, then the ones that are repeated to fill its share of the floor.
const UNITS := {
	"lobby": [["pd_desk", "pd_restroom", "pd_report"], ["office", "pd_records"]],
	"patrol": [["pd_squad", "pd_briefing", "pd_armory", "pd_locker", "pd_break", "pd_restroom"], ["office", "pd_report", "pd_squad", "pd_interview", "office"]],
	"detective": [["pd_detective", "pd_interview", "pd_watch", "pd_case"], ["pd_interview", "office", "pd_detective", "office"]],
	"holding": [["pd_booking", "pd_holding", "pd_holding", "pd_property"], ["pd_holding", "pd_interview", "pd_holding", "office"]],
	"evidence": [["pd_evidence", "pd_lab", "pd_property"], ["pd_evidence", "pd_records", "pd_storage"]],
	"chief": [["pd_chief", "pd_meeting", "office"], ["office", "pd_records"]],
	"support": [["pd_dispatch", "pd_server", "pd_records", "pd_break"], ["office", "pd_storage", "pd_restroom"]],
	"dispatch": [["pd_dispatch", "pd_server", "pd_break"], ["office", "pd_dispatch"]],
	"training": [["pd_class", "pd_simulator", "pd_mats"], ["pd_class", "office", "pd_storage"]],
	"offices": [["pd_meeting", "pd_break", "pd_restroom", "pd_records"], ["office"]],
	"lab": [["pd_lab", "pd_ballistics", "pd_evidence", "pd_lab"], ["pd_lab", "office", "pd_lab", "pd_evidence"]],
	"gym": [["pd_weights", "pd_locker", "pd_mats"], ["pd_weights", "office"]],
	"bunks": [["pd_break", "pd_shower"], ["pd_bunk", "pd_bunk", "pd_bunk", "office"]],
	"chow": [["pd_chow", "pd_kitchen", "pd_pantry"], ["pd_chow", "pd_pantry", "office"]],
	"booking": [["pd_booking", "pd_holding", "pd_property", "pd_shower", "pd_holding"], ["pd_holding", "office", "pd_holding", "pd_interview"]],
	"visiting": [["pd_visit", "pd_search"], ["pd_visit", "pd_interview", "office", "pd_visitroom"]],
	"kitchen": [["pd_kitchen", "pd_pantry"], ["pd_pantry", "pd_storage", "office"]],
	"clinic": [["pd_clinic", "pd_meds", "pd_dentist", "pd_infirmary"], ["pd_clinic", "office", "pd_infirmary"]],
	"laundry": [["pd_laundry", "pd_storage"], ["pd_storage", "pd_laundry"]],
	"programs": [["pd_class", "pd_library", "pd_meeting"], ["pd_class", "office", "pd_group", "office"]],
	"school": [["pd_class", "pd_computers", "pd_shop"], ["pd_class", "pd_class", "office", "pd_computers"]],
	"library": [["pd_library", "pd_lawbooks"], ["pd_library", "office"]],
	"pods": [["pd_control", "pd_day", "pd_shower"], ["pd_cell", "pd_cell", "pd_cell", "pd_cell", "pd_day", "pd_cell"]],
	"unit": [["pd_control", "pd_day", "office"], ["pd_cell", "pd_cell", "pd_cell", "pd_cell"]],
	"hall": [["pd_counter", "pd_meeting", "pd_records", "pd_restroom"], ["office", "office", "pd_records"]],
	"council": [["pd_council", "pd_meeting"], ["office", "pd_storage"]],
	"fire": [["pd_gear", "pd_bunk", "pd_break"], ["pd_gear", "office", "pd_bunk"]],
	"garage": [["pd_storage", "pd_armory"], ["pd_storage", "office"]],
	"control": [["pd_control", "pd_armory", "pd_search", "pd_keys"], ["office", "pd_watch", "pd_locker"]],
}
## What a role needs to fit: [area, shorter side].
const LEAST := {"pd_squad": [15.0, 3.2], "pd_briefing": [12.0, 2.9], "pd_detective": [12.0, 2.9], "pd_booking": [11.0, 2.8], "pd_evidence": [9.0, 2.5], "pd_lab": [10.0, 2.6], "pd_ballistics": [12.0, 2.8],
	"pd_chief": [10.0, 2.8], "pd_dispatch": [11.0, 2.8], "pd_class": [14.0, 3.1], "pd_simulator": [12.0, 3.0], "pd_mats": [12.0, 3.0], "pd_weights": [13.0, 3.0], "pd_bunk": [7.5, 2.4], "pd_chow": [15.0, 3.2],
	"pd_kitchen": [12.0, 2.8], "pd_visit": [11.0, 3.0], "pd_visitroom": [18.0, 3.6], "pd_clinic": [9.0, 2.5], "pd_dentist": [9.0, 2.6], "pd_infirmary": [12.0, 2.9], "pd_library": [12.0, 2.8],
	"pd_lawbooks": [9.0, 2.5], "pd_computers": [12.0, 2.9], "pd_shop": [13.0, 3.0], "pd_control": [8.0, 2.4], "pd_day": [13.0, 3.0], "pd_cell": [5.5, 2.0], "pd_holding": [5.0, 1.9], "pd_counter": [10.0, 2.8],
	"pd_council": [18.0, 3.8], "pd_gear": [10.0, 2.5], "pd_armory": [5.5, 2.0], "pd_desk": [7.0, 2.3], "pd_locker": [8.0, 2.4], "pd_interview": [6.0, 2.1], "pd_meeting": [11.0, 2.8], "pd_laundry": [9.0, 2.5],
	"pd_group": [10.0, 2.7], "pd_case": [8.0, 2.4], "pd_search": [7.0, 2.3], "pd_break": [8.0, 2.4], "pd_server": [6.0, 2.1], "pd_records": [6.0, 2.1]}
const SMALL := ["pd_storage", "pd_restroom", "pd_storage", "pd_keys"]
## What rooms with a way through them are, and those where nothing may stand in the way.
const THROUGH := ["pd_lobby", "pd_break", "pd_squad", "pd_day", "pd_chow", "pd_sally"]
const PASSED := ["pd_hall", "pd_break", "pd_hall", "pd_records", "pd_hall"]
## Rooms bigger than the others where they are on the lowest floor: [how many rooms of a row].
const WIDE := {"patrol": ["pd_squad", 2], "council": ["pd_council", 3], "chow": ["pd_chow", 3], "visiting": ["pd_visitroom", 2], "school": ["pd_class", 2], "library": ["pd_library", 2], "gym": ["pd_weights", 2],
	"training": ["pd_simulator", 2], "pods": ["pd_day", 2], "kitchen": ["pd_kitchen", 2], "dispatch": ["pd_dispatch", 2], "lab": ["pd_lab", 2]}
const BOOK := {"units": UNITS, "least": LEAST, "small": SMALL, "passed": PASSED, "wide": WIDE, "in": {"main": "pd_lobby", "er": "pd_sally"}, "start": "pd_hall", "hall": "pd_hall", "else": ["offices", "office"]}
