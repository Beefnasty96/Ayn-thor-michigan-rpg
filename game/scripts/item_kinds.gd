class_name ItemKinds
extends RefCounted
## All the small things that lie about in the world and can be picked up: on desks, counters, tables, shelves and walls. What makes them
## calls FurnitureKit.thing() with these names. See Items for what the entries mean; lay: it is long and lies down where it is put,
## shelf: it belongs into this row of goods (see GOODS), wall: it hangs on walls, too.

const ALL := {
	# Desks and offices.
	"mug": {"n": "Coffee mug", "lb": 0.8}, "paper_cup": {"n": "Paper cup", "lb": 0.1}, "tin_cup": {"n": "Enamel cup", "lb": 0.4},
	"pen_cup": {"n": "Cup of pens", "lb": 0.5}, "papers": {"n": "Stack of papers", "lb": 0.8}, "paper_pile": {"n": "Pile of paper", "lb": 2.0},
	"paper_ream": {"n": "Pack of printer paper", "lb": 5.0}, "notepad": {"n": "Notepad", "lb": 0.4}, "sticky_notes": {"n": "Sticky notes", "lb": 0.1},
	"paper_clips": {"n": "Bowl of paper clips", "lb": 0.3}, "file_folders": {"n": "File folders", "lb": 1.0}, "stapler": {"n": "Stapler", "lb": 0.7},
	"calculator": {"n": "Desk calculator", "lb": 0.8}, "desk_phone": {"n": "Desk phone", "lb": 2.0}, "conference_phone": {"n": "Conference phone", "lb": 2.2},
	"monitor": {"n": "Computer screen", "lb": 9.0}, "old_computer": {"n": "Old computer", "lb": 34.0}, "keyboard": {"n": "Keyboard", "lb": 1.8}, "mouse": {"n": "Computer mouse", "lb": 0.2},
	"laptop": {"n": "Laptop", "lb": 4.5}, "typewriter": {"n": "Typewriter", "lb": 16.0}, "banker_lamp": {"n": "Banker's lamp", "lb": 5.0}, "desk_lamp": {"n": "Desk lamp", "lb": 3.5},
	"desk_blotter": {"n": "Desk blotter", "lb": 1.0}, "name_plate": {"n": "Brass name plate", "lb": 0.6}, "framed_photo": {"n": "Framed photo", "lb": 0.7, "wall": true},
	"small_plant": {"n": "Little potted plant", "lb": 1.2}, "few_books": {"n": "A few books", "lb": 6.0}, "few_binders": {"n": "A few binders", "lb": 6.0},
	"archive_box": {"n": "Box of files", "lb": 24.0}, "video_recorder": {"n": "Video recorder", "lb": 9.0}, "cart_tv": {"n": "Tube television", "lb": 48.0},
	"overhead_projector": {"n": "Overhead projector", "lb": 15.0}, "water_bottle": {"n": "Water cooler bottle", "lb": 42.0}, "microphone": {"n": "Table microphone", "lb": 2.0},
	"shortwave_radio": {"n": "Short-wave radio", "lb": 22.0},
	# Homes.
	"vase": {"n": "Vase", "lb": 2.5}, "storage_box": {"n": "Storage basket", "lb": 2.0}, "canister": {"n": "Kitchen canister", "lb": 1.6}, "fruit": {"n": "Piece of fruit", "lb": 0.4},
	"bowl": {"n": "Bowl", "lb": 1.8}, "towels": {"n": "Towels", "lb": 2.0}, "mop": {"n": "Mop", "lb": 3.0, "lay": true}, "broom": {"n": "Broom", "lb": 1.8, "lay": true},
	"coat": {"n": "Coat", "lb": 3.5, "lay": true}, "shirt": {"n": "Shirt", "lb": 0.7, "lay": true},
	"hammer": {"n": "Hammer", "lb": 1.5, "lay": true}, "handsaw": {"n": "Handsaw", "lb": 1.2, "lay": true}, "extension_cord": {"n": "Extension cord", "lb": 2.5},
	"canned_jar": {"n": "Jar of preserves", "lb": 1.6}, "wine": {"n": "Bottle of wine", "lb": 2.9}, "pool_ball": {"n": "Pool ball", "lb": 0.4}, "pool_cue": {"n": "Pool cue", "lb": 1.2, "lay": true},
	"ping_pong_paddle": {"n": "Ping-pong paddle", "lb": 0.4}, "dart": {"n": "Dart", "lb": 0.1}, "dumbbell": {"n": "Dumbbell", "lb": 15.0},
	# Bunkers.
	"big_can": {"n": "Big can of food", "lb": 6.5}, "ration_carton": {"n": "Carton of rations", "lb": 18.0}, "ammo_can": {"n": "Ammo can", "lb": 5.0}, "lantern": {"n": "Lantern", "lb": 3.0},
	"hunting_rifle": {"n": "Hunting rifle", "lb": 7.5, "lay": true}, "tactical_rifle": {"n": "Black rifle", "lb": 7.0, "lay": true},
	# In rows on shelves.
	"book": {"n": "Book", "lb": 1.3, "shelf": "books", "look": ["book", 0.15, 0.035, 0.22, "book"]}, "paperback": {"n": "Paperback", "lb": 0.5, "shelf": "paperbacks", "look": ["book", 0.11, 0.025, 0.17, "bright"]}, "movie": {"n": "Movie", "lb": 0.3, "shelf": "cases", "look": ["box", 0.135, 0.016, 0.19, "bright"]},
	"binder": {"n": "Binder", "lb": 2.0, "shelf": "binders", "look": ["book", 0.26, 0.06, 0.29, "dark"]}, "folder": {"n": "File folder", "lb": 0.4, "shelf": "folders", "look": ["book", 0.24, 0.012, 0.30, "card"]}, "magazine": {"n": "Magazine", "lb": 0.3, "shelf": "magazines", "look": ["book", 0.21, 0.006, 0.28, "bright"]},
	"towel": {"n": "Towel", "lb": 0.8, "shelf": "folded", "look": ["folded", 0.28, 0.045, 0.22, "cloth"]}, "blanket": {"n": "Blanket", "lb": 3.0, "shelf": "folded", "look": ["folded", 0.42, 0.12, 0.32, "cloth"]}, "sweater": {"n": "Sweater", "lb": 1.2, "shelf": "folded", "look": ["folded", 0.30, 0.06, 0.26, "cloth"]},
	"canned_soup": {"n": "Canned soup", "lb": 1.0, "shelf": "pantry", "look": ["can", 0.034, 0.10, 0, "red"]}, "canned_beans": {"n": "Canned beans", "lb": 1.1, "shelf": "pantry", "look": ["can", 0.037, 0.11, 0, "brown"]}, "canned_corn": {"n": "Canned corn", "lb": 1.0, "shelf": "pantry", "look": ["can", 0.037, 0.11, 0, "yellow"]},
	"cereal": {"n": "Box of cereal", "lb": 1.2, "shelf": "pantry", "look": ["box", 0.19, 0.28, 0.06, "bright"]}, "pasta": {"n": "Box of pasta", "lb": 1.0, "shelf": "pantry", "look": ["box", 0.09, 0.27, 0.035, "blue"]}, "jar_sauce": {"n": "Jar of sauce", "lb": 1.8, "shelf": "pantry", "look": ["jar", 0.042, 0.17, 0, "veg"]},
	"rice": {"n": "Bag of rice", "lb": 2.0, "shelf": "pantry", "look": ["bag", 0.15, 0.21, 0.07, "white"]}, "flour": {"n": "Bag of flour", "lb": 5.0, "shelf": "pantry", "look": ["bag", 0.14, 0.24, 0.10, "white"]}, "crackers": {"n": "Box of crackers", "lb": 0.9, "shelf": "pantry", "look": ["box", 0.12, 0.20, 0.07, "orange"]},
	"chips": {"n": "Bag of chips", "lb": 0.3, "shelf": "snacks", "look": ["bag", 0.20, 0.27, 0.08, "bright"]}, "candy_bar": {"n": "Candy bar", "lb": 0.1, "shelf": "snacks", "look": ["candy", 0.14, 0.016, 0.045, "bright"]}, "cookies": {"n": "Pack of cookies", "lb": 0.6, "shelf": "snacks", "look": ["box", 0.20, 0.06, 0.09, "bright"]},
	"soda_can": {"n": "Can of soda", "lb": 0.8, "shelf": "soda", "look": ["can", 0.033, 0.12, 0, "bright"]}, "soda_bottle": {"n": "Bottle of soda", "lb": 1.4, "shelf": "soda", "look": ["bottle", 0.036, 0.23, 0, "bright"]},
}

## What a row of goods is made of: [how wide one of them is in meters, [name, how often], ...].
const GOODS := {
	"books": [0.036, ["book", 1.0]], "paperbacks": [0.026, ["paperback", 1.0]], "cases": [0.017, ["movie", 1.0]],
	"pantry": [0.085, ["canned_soup", 2.0], ["canned_beans", 1.5], ["canned_corn", 1.5], ["cereal", 1.2], ["pasta", 1.2], ["jar_sauce", 1.0], ["rice", 0.6], ["flour", 0.5], ["crackers", 0.8]],
	"folded": [0.10, ["towel", 2.0], ["blanket", 0.7], ["sweater", 1.5]], "binders": [0.065, ["binder", 1.0]], "folders": [0.03, ["folder", 1.0]],
	"magazines": [0.07, ["magazine", 1.0]], "snacks": [0.07, ["chips", 2.0], ["candy_bar", 2.0], ["cookies", 1.0]], "soda": [0.07, ["soda_can", 2.0], ["soda_bottle", 1.0]],
}


static func wide(kind: String) -> float:
	return GOODS[kind][0]


## One of what a row is made of.
static func one_of(kind: String, rng: RandomNumberGenerator) -> String:
	var row: Array = GOODS[kind]
	var sum := 0.0
	for q in range(1, row.size()):
		sum += row[q][1]
	var x := rng.randf() * sum
	for q in range(1, row.size()):
		x -= row[q][1]
		if x <= 0.0:
			return row[q][0]
	return row[1][0]
