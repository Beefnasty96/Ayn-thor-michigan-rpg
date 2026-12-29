class_name FurnitureCatalog
extends RefCounted
## Every design of furniture there is. FurnitureStyles gives a design its finish, doors,
## handles and feet, so each line here turns up in many looks and sizes.
##
##   n: name    k: builder (FurnitureMaker._<k>)    g: groups it is picked from (HomeFurnish)
##   w, h, d: smallest and largest width, height and depth in meters
##   lb: how many pounds it holds at its middle size (none: it can't hold anything)
##   lay, up, left, right, mid: where doors and drawers go, see FurnitureMaker
##   parts: names of its compartments, each a container of its own; share: of the first one
##   style: always one of these styles    fin: always one of these finishes
##   rare: 0..1, how often it is picked compared to the others in its groups (1)
##   hang: mounted on the wall this high

const DESIGNS := [
	# ---------------------------------------------------------------- nightstands
	{"id": "nightstand_drawer", "n": "nightstand", "k": "case", "g": ["nightstand"], "w": [0.42, 0.58], "h": [0.52, 0.66], "d": [0.36, 0.44], "lay": "2:d/3:o", "fill": ["books", "", "", "box"], "levels": 1, "lb": 35},
	{"id": "nightstand_2", "n": "2-drawer nightstand", "k": "case", "g": ["nightstand"], "w": [0.42, 0.62], "h": [0.52, 0.68], "d": [0.36, 0.45], "lay": "d/d", "lb": 40},
	{"id": "nightstand_3", "n": "3-drawer nightstand", "k": "case", "g": ["nightstand"], "w": [0.42, 0.62], "h": [0.58, 0.72], "d": [0.38, 0.46], "lay": "d/d/d", "lb": 50},
	{"id": "nightstand_door", "n": "bedside cupboard", "k": "case", "g": ["nightstand"], "w": [0.40, 0.52], "h": [0.55, 0.70], "d": [0.35, 0.42], "lay": "c", "lb": 35},
	{"id": "nightstand_mix", "n": "nightstand with door", "k": "case", "g": ["nightstand"], "w": [0.42, 0.55], "h": [0.58, 0.70], "d": [0.36, 0.44], "lay": "2:d/4:c", "lb": 40},
	{"id": "nightstand_open", "n": "open nightstand", "k": "case", "g": ["nightstand", "kidstand"], "w": [0.38, 0.50], "h": [0.48, 0.62], "d": [0.32, 0.40], "lay": "o", "fill": ["books", "paperbacks", "", "box"], "levels": 2, "lb": 30},
	{"id": "nightstand_basket", "n": "nightstand with basket", "k": "case", "g": ["nightstand"], "w": [0.42, 0.52], "h": [0.55, 0.66], "d": [0.35, 0.42], "lay": "2:d/4:b", "lb": 35},
	{"id": "bachelor_chest", "n": "bachelor's chest", "k": "case", "g": ["nightstand", "dresser", "entry"], "w": [0.66, 0.84], "h": [0.70, 0.80], "d": [0.40, 0.46], "lay": "d/d/d", "lb": 75, "rare": 0.5},
	{"id": "bedside_table", "n": "bedside table", "k": "table", "g": ["nightstand", "endtable"], "w": [0.42, 0.52], "h": [0.55, 0.64], "d": [0.38, 0.46], "lay": "d", "shelf": true, "fill": ["paperbacks", "", ""], "lb": 25},

	# ---------------------------------------------------------------- dressers and chests of drawers
	{"id": "dresser_3x2", "n": "6-drawer dresser", "k": "case", "g": ["dresser"], "w": [1.20, 1.65], "h": [0.76, 0.92], "d": [0.44, 0.52], "lay": "dd/dd/dd", "lb": 150},
	{"id": "dresser_3x3", "n": "9-drawer dresser", "k": "case", "g": ["dresser"], "w": [1.55, 1.95], "h": [0.80, 0.94], "d": [0.46, 0.54], "lay": "ddd/ddd/ddd", "lb": 200},
	{"id": "dresser_4x2", "n": "8-drawer dresser", "k": "case", "g": ["dresser"], "w": [1.30, 1.65], "h": [0.92, 1.08], "d": [0.45, 0.52], "lay": "dd/dd/dd/dd", "lb": 180},
	{"id": "dresser_7", "n": "7-drawer dresser", "k": "case", "g": ["dresser"], "w": [1.35, 1.70], "h": [0.82, 0.96], "d": [0.45, 0.52], "lay": "2:ddd/3:dd/3:dd", "lb": 165},
	{"id": "dresser_door", "n": "door dresser", "k": "case", "g": ["dresser"], "w": [1.50, 1.90], "h": [0.80, 0.94], "d": [0.46, 0.54], "lay": "(d/d/d)c(d/d/d)", "lb": 190},
	{"id": "dresser_mirror", "n": "dresser with mirror", "k": "case", "g": ["dresser"], "w": [1.30, 1.70], "h": [0.78, 0.90], "d": [0.45, 0.52], "lay": "dd/dd/dd", "mirror": 0.95, "lb": 150},
	{"id": "dresser_mirror_7", "n": "wide dresser with mirror", "k": "case", "g": ["dresser"], "w": [1.50, 1.85], "h": [0.80, 0.92], "d": [0.46, 0.53], "lay": "2:ddd/3:dd/3:dd", "mirror": 0.90, "lb": 175, "rare": 0.7},
	{"id": "chest_3", "n": "3-drawer chest", "k": "case", "g": ["dresser", "entry", "kiddresser"], "w": [0.72, 0.98], "h": [0.70, 0.86], "d": [0.42, 0.50], "lay": "d/d/d", "lb": 90},
	{"id": "chest_4", "n": "4-drawer chest", "k": "case", "g": ["dresser", "kiddresser"], "w": [0.70, 0.95], "h": [0.92, 1.12], "d": [0.42, 0.50], "lay": "d/d/d/d", "lb": 115},
	{"id": "chest_5", "n": "5-drawer chest", "k": "case", "g": ["dresser"], "w": [0.72, 0.95], "h": [1.12, 1.32], "d": [0.42, 0.50], "lay": "d/d/d/d/d", "lb": 140},
	{"id": "tallboy", "n": "tallboy", "k": "case", "g": ["dresser"], "w": [0.80, 1.02], "h": [1.22, 1.45], "d": [0.44, 0.52], "lay": "2:dd/3:d/3:d/3:d/3:d", "lb": 160},
	{"id": "lingerie_chest", "n": "7-drawer lingerie chest", "k": "case", "g": ["dresser", "slim"], "w": [0.42, 0.56], "h": [1.18, 1.42], "d": [0.36, 0.44], "lay": "d/d/d/d/d/d/d", "lb": 85, "rare": 0.7},
	{"id": "gentleman_chest", "n": "gentleman's chest", "k": "case", "g": ["dresser"], "w": [1.05, 1.30], "h": [1.20, 1.42], "d": [0.46, 0.54], "lay": "2(d/d/d/d/d)3C", "lb": 200},
	{"id": "highboy", "n": "highboy", "k": "case", "g": ["dresser"], "w": [0.92, 1.08], "h": [1.62, 1.88], "d": [0.48, 0.54], "foot": 0.30, "feet": "turned", "lay": "ddd", "up": {"split": 0.36, "d": 0.92, "lay": "2:dd/3:d/3:d/3:d/3:d"}, "parts": ["lower", "upper"], "share": 0.25, "lb": 210, "rare": 0.5},
	{"id": "campaign_chest", "n": "campaign chest", "k": "case", "g": ["dresser", "sideboard"], "w": [0.90, 1.15], "h": [0.85, 0.98], "d": [0.44, 0.50], "lay": "2:dd/3:d/3:d", "door": "lip", "pull": "edge", "lb": 130, "rare": 0.6},
	{"id": "basket_dresser", "n": "basket dresser", "k": "case", "g": ["dresser", "kiddresser", "laundry"], "w": [0.75, 1.10], "h": [0.80, 1.00], "d": [0.38, 0.46], "lay": "bb/bb/bb", "lb": 80, "rare": 0.6},
	{"id": "combo_dresser", "n": "combo dresser", "k": "case", "g": ["dresser", "kiddresser"], "w": [1.00, 1.35], "h": [0.90, 1.10], "d": [0.42, 0.50], "lay": "3:(d/d/d/d)2(o/c)", "fill": ["folded", "box", "books", ""], "levels": 1, "lb": 140},
	{"id": "kids_dresser", "n": "kids' dresser", "k": "case", "g": ["kiddresser"], "w": [0.80, 1.20], "h": [0.72, 0.90], "d": [0.40, 0.46], "lay": "dd/d/d", "style": ["kids"], "lb": 90},
	{"id": "apothecary", "n": "apothecary chest", "k": "case", "g": ["entry", "sideboard", "dresser"], "w": [0.90, 1.25], "h": [0.80, 1.00], "d": [0.34, 0.42], "lay": "dddd/dddd/dddd/dddd", "pull": "cup", "lb": 110, "rare": 0.35},
	{"id": "drawer_tower", "n": "drawer tower", "k": "case", "g": ["dresser", "closet", "kiddresser", "slim", "laundry"], "w": [0.32, 0.44], "h": [0.62, 1.02], "d": [0.36, 0.42], "lay": "d/d/d/d", "style": ["plastic"], "lid": 0.02, "lb": 40},
	{"id": "changing_table", "n": "changing table", "k": "case", "g": ["kiddresser"], "w": [0.92, 1.15], "h": [0.90, 1.00], "d": [0.46, 0.52], "lay": "2:dd/5:oo", "fill": ["folded", "box", ""], "levels": 2, "rail": 0.09, "style": ["kids"], "lb": 90, "rare": 0.35},

	# ---------------------------------------------------------------- wardrobes
	{"id": "wardrobe_2", "n": "wardrobe", "k": "case", "g": ["wardrobe"], "w": [0.90, 1.20], "h": [1.80, 2.08], "d": [0.54, 0.62], "lay": "C", "every": 1.1, "lb": 200},
	{"id": "wardrobe_drawer", "n": "wardrobe with drawer", "k": "case", "g": ["wardrobe"], "w": [0.90, 1.20], "h": [1.82, 2.08], "d": [0.54, 0.62], "lay": "6:C/d", "every": 1.0, "lb": 220},
	{"id": "armoire", "n": "armoire", "k": "case", "g": ["wardrobe"], "w": [0.98, 1.25], "h": [1.86, 2.12], "d": [0.55, 0.64], "lay": "7:C/2:d/2:d", "every": 0.9, "lb": 250},
	{"id": "wardrobe_3", "n": "3-door wardrobe", "k": "case", "g": ["wardrobe"], "w": [1.35, 1.65], "h": [1.86, 2.08], "d": [0.56, 0.62], "lay": "2C1c", "every": 0.9, "lb": 300},
	{"id": "wardrobe_4", "n": "4-door wardrobe", "k": "case", "g": ["wardrobe"], "w": [1.75, 2.15], "h": [1.90, 2.10], "d": [0.56, 0.62], "lay": "5:CC/2:dd", "every": 0.9, "lb": 380, "rare": 0.5},
	{"id": "wardrobe_mirror", "n": "mirrored wardrobe", "k": "case", "g": ["wardrobe"], "w": [0.95, 1.25], "h": [1.86, 2.08], "d": [0.55, 0.62], "lay": "C", "mirrored": true, "every": 1.0, "lb": 210},
	{"id": "wardrobe_slide", "n": "sliding-door wardrobe", "k": "case", "g": ["wardrobe"], "w": [1.40, 1.95], "h": [1.95, 2.12], "d": [0.58, 0.64], "lay": "s", "every": 0.9, "lb": 340},
	{"id": "wardrobe_louver", "n": "louvered wardrobe", "k": "case", "g": ["wardrobe"], "w": [0.92, 1.20], "h": [1.80, 2.05], "d": [0.54, 0.60], "lay": "C", "door": "louver", "every": 1.0, "lb": 200},
	{"id": "chifforobe", "n": "chifforobe", "k": "case", "g": ["wardrobe", "dresser"], "w": [1.02, 1.28], "h": [1.62, 1.85], "d": [0.50, 0.58], "lay": "c(d/d/d/d/d)", "every": 0.8, "lb": 230},
	{"id": "wardrobe_open", "n": "open wardrobe", "k": "case", "g": ["wardrobe", "closet"], "w": [1.10, 1.50], "h": [1.80, 2.05], "d": [0.46, 0.55], "lay": "(5:o/d/d)(o)", "fill": ["folded", "box", "folded", ""], "lb": 200},
	{"id": "garment_rack", "n": "clothes rack", "k": "garment_rack", "g": ["wardrobe", "closet"], "w": [0.95, 1.45], "h": [1.55, 1.75], "d": [0.42, 0.52], "lb": 90, "plain": true, "rare": 0.7},
	{"id": "jewelry_armoire", "n": "jewelry armoire", "k": "case", "g": ["slim", "dresser"], "w": [0.40, 0.52], "h": [0.98, 1.15], "d": [0.30, 0.36], "lay": "2:u/d/d/d/d/3:c", "lb": 40, "rare": 0.4},

	# ---------------------------------------------------------------- chests and trunks
	{"id": "blanket_chest", "n": "blanket chest", "k": "chest", "g": ["bedfoot", "bench"], "w": [0.95, 1.25], "h": [0.46, 0.56], "d": [0.44, 0.52], "face": "panels", "feet": "bracket", "lb": 150},
	{"id": "hope_chest", "n": "hope chest", "k": "chest", "g": ["bedfoot"], "w": [1.05, 1.30], "h": [0.48, 0.58], "d": [0.45, 0.52], "face": "panels", "feet": "bun", "style": ["colonial", "victorian", "mission", "cottage"], "lb": 170},
	{"id": "steamer_trunk", "n": "steamer trunk", "k": "chest", "g": ["bedfoot", "coffee", "attic"], "w": [0.85, 1.05], "h": [0.52, 0.64], "d": [0.50, 0.58], "face": "straps", "top": "dome", "lid": 0.16, "handles": true, "fin": ["dark_walnut", "old_oak", "forest", "navy", "stained_pine"], "lb": 160, "rare": 0.6},
	{"id": "footlocker", "n": "footlocker", "k": "chest", "g": ["bedfoot", "attic", "garagefloor"], "w": [0.78, 0.88], "h": [0.34, 0.42], "d": [0.38, 0.44], "face": "straps", "handles": true, "fin": ["green_steel", "black_steel", "navy", "blue_steel"], "lb": 100},
	{"id": "storage_ottoman", "n": "storage ottoman", "k": "chest", "g": ["bedfoot", "coffee", "ottoman"], "w": [0.80, 1.20], "h": [0.42, 0.48], "d": [0.42, 0.55], "top": "cushion", "lid": 0.10, "upholstered": true, "latch": false, "feet": "block", "foot": 0.05, "lb": 90},
	{"id": "cube_ottoman", "n": "cube ottoman", "k": "chest", "g": ["ottoman", "kidfloor"], "w": [0.38, 0.46], "h": [0.38, 0.45], "d": [0.38, 0.46], "top": "cushion", "lid": 0.08, "upholstered": true, "latch": false, "lb": 35},
	{"id": "toy_box", "n": "toy box", "k": "chest", "g": ["kidfloor", "kidfloor"], "w": [0.75, 1.00], "h": [0.42, 0.52], "d": [0.40, 0.48], "style": ["kids"], "latch": false, "lb": 90},
	{"id": "toy_bench", "n": "toy bench", "k": "chest", "g": ["kidfloor"], "w": [0.75, 0.95], "h": [0.40, 0.46], "d": [0.38, 0.44], "style": ["kids"], "back": 0.32, "latch": false, "lb": 75, "rare": 0.5},
	{"id": "bench_chest", "n": "storage bench", "k": "chest", "g": ["bench", "entry", "bedfoot"], "w": [0.95, 1.35], "h": [0.44, 0.50], "d": [0.38, 0.46], "top": "cushion", "lid": 0.08, "face": "panels", "latch": false, "lb": 120},
	{"id": "deacon_bench", "n": "deacon's bench", "k": "chest", "g": ["bench", "entry"], "w": [1.00, 1.30], "h": [0.44, 0.48], "d": [0.42, 0.48], "back": 0.48, "face": "panels", "latch": false, "lb": 120, "rare": 0.6},
	{"id": "wicker_trunk", "n": "wicker trunk", "k": "chest", "g": ["bedfoot", "coffee", "bathfloor"], "w": [0.70, 0.95], "h": [0.42, 0.50], "d": [0.42, 0.50], "fin": ["wicker", "white_wicker", "grey_wicker", "dark_rattan"], "handles": true, "lb": 70, "rare": 0.7},

	# ---------------------------------------------------------------- bookcases and shelves
	{"id": "bookcase_tall", "n": "tall bookcase", "k": "case", "g": ["bookcase"], "w": [0.72, 0.95], "h": [1.75, 2.10], "d": [0.27, 0.34], "lay": "o", "fill": ["books", "books", "paperbacks", "vase", ""], "lb": 220},
	{"id": "bookcase_narrow", "n": "narrow bookcase", "k": "case", "g": ["bookcase", "slim"], "w": [0.36, 0.50], "h": [1.65, 2.00], "d": [0.26, 0.32], "lay": "o", "fill": ["books", "paperbacks", "vase", ""], "lb": 120},
	{"id": "bookcase_low", "n": "low bookcase", "k": "case", "g": ["bookcase", "window", "kidshelf"], "w": [0.80, 1.25], "h": [0.76, 0.92], "d": [0.27, 0.34], "lay": "o", "fill": ["books", "paperbacks", "box", ""], "lb": 130},
	{"id": "bookcase_wide", "n": "wide bookcase", "k": "case", "g": ["bookcase"], "w": [1.35, 1.85], "h": [1.80, 2.10], "d": [0.29, 0.36], "lay": "oo", "fill": ["books", "books", "paperbacks", "vase", "box", ""], "lb": 380},
	{"id": "bookcase_doors", "n": "bookcase with doors", "k": "case", "g": ["bookcase"], "w": [0.80, 1.00], "h": [1.80, 2.10], "d": [0.32, 0.40], "lay": "5:o/2:C", "fill": ["books", "books", "vase", ""], "lb": 240},
	{"id": "bookcase_drawers", "n": "library bookcase", "k": "case", "g": ["bookcase", "office"], "w": [1.20, 1.60], "h": [1.90, 2.14], "d": [0.34, 0.42], "lay": "7:oo/dd/dd", "fill": ["books", "books", "paperbacks"], "lb": 400, "rare": 0.6},
	{"id": "bookcase_glass", "n": "glass-door bookcase", "k": "case", "g": ["bookcase", "curio"], "w": [0.85, 1.15], "h": [1.65, 2.00], "d": [0.33, 0.40], "lay": "G", "lb": 230},
	{"id": "barrister", "n": "barrister bookcase", "k": "case", "g": ["bookcase", "office"], "w": [0.84, 0.92], "h": [1.40, 1.72], "d": [0.30, 0.34], "lay": "u/u/u/u", "glass": true, "levels": 1, "style": ["mission", "colonial", "seventies", "victorian"], "lb": 200, "rare": 0.6},
	{"id": "cube_4", "n": "4-cube shelf", "k": "case", "g": ["bookcase", "window", "kidshelf"], "w": [0.76, 0.82], "h": [0.76, 0.82], "d": [0.36, 0.40], "lay": "oo/ob", "levels": 1, "fill": ["books", "box", "vase", "cases", ""], "style": ["budget", "scandinavian", "modern", "kids"], "lb": 110},
	{"id": "cube_8", "n": "8-cube shelf", "k": "case", "g": ["bookcase", "kidshelf"], "w": [0.76, 0.84], "h": [1.46, 1.54], "d": [0.36, 0.40], "lay": "oo/bo/oo/bb", "levels": 1, "fill": ["books", "box", "paperbacks", "vase", ""], "style": ["budget", "scandinavian", "modern", "kids"], "lb": 210},
	{"id": "cube_9", "n": "9-cube shelf", "k": "case", "g": ["bookcase", "kidshelf"], "w": [1.12, 1.18], "h": [1.12, 1.18], "d": [0.34, 0.40], "lay": "ooo/bob/obo", "levels": 1, "fill": ["books", "box", "paperbacks", "vase", ""], "style": ["budget", "scandinavian", "modern", "kids"], "lb": 230},
	{"id": "cube_16", "n": "16-cube shelf", "k": "case", "g": ["bookcase"], "w": [1.46, 1.54], "h": [1.46, 1.54], "d": [0.36, 0.40], "lay": "oooo/obob/oooo/bobo", "levels": 1, "fill": ["books", "box", "paperbacks", "cases", "vase", ""], "style": ["budget", "scandinavian", "modern"], "lb": 420, "rare": 0.6},
	{"id": "ladder_shelf", "n": "ladder shelf", "k": "rack", "g": ["bookcase", "slim", "bathshelf"], "w": [0.55, 0.75], "h": [1.70, 1.95], "d": [0.40, 0.48], "levels": 5, "lean": 1.0, "wood": true, "fill": ["books", "vase", "box", "paperbacks", ""], "lb": 90},
	{"id": "etagere", "n": "etagere", "k": "rack", "g": ["bookcase", "slim", "curio"], "w": [0.60, 0.95], "h": [1.65, 1.95], "d": [0.32, 0.40], "levels": 5, "wood": true, "fill": ["vase", "books", "box", ""], "lb": 120},
	{"id": "pipe_shelf", "n": "pipe shelf", "k": "rack", "g": ["bookcase"], "w": [0.90, 1.35], "h": [1.65, 1.95], "d": [0.32, 0.40], "levels": 5, "post": "round", "wood": true, "cross": true, "fill": ["books", "box", "vase", "paperbacks", ""], "style": ["industrial"], "lb": 260},
	{"id": "corner_etagere", "n": "tall display shelf", "k": "rack", "g": ["slim", "curio"], "w": [0.34, 0.42], "h": [1.40, 1.75], "d": [0.32, 0.40], "levels": 5, "wood": true, "fill": ["vase", "box", ""], "lb": 60},
	{"id": "wall_shelf", "n": "wall shelf", "k": "wall_shelf", "g": ["hang"], "w": [0.60, 1.05], "h": [0.28, 0.30], "d": [0.18, 0.25], "levels": 1, "hang": 1.45, "lb": 35},
	{"id": "wall_shelves", "n": "wall shelves", "k": "wall_shelf", "g": ["hang"], "w": [0.60, 1.00], "h": [0.62, 0.68], "d": [0.18, 0.25], "levels": 2, "hang": 1.25, "lb": 60},
	{"id": "stagger_shelves", "n": "floating shelves", "k": "wall_shelf", "g": ["hang"], "w": [0.90, 1.20], "h": [0.90, 1.00], "d": [0.18, 0.24], "levels": 3, "stagger": true, "hang": 1.05, "lb": 75},
	{"id": "toy_organizer", "n": "toy organizer", "k": "case", "g": ["kidfloor", "kidshelf"], "w": [0.82, 1.05], "h": [0.70, 0.88], "d": [0.32, 0.40], "lay": "ttt/ttt/ttt", "style": ["kids"], "lb": 60},
	{"id": "kids_bookcase", "n": "kids' bookcase", "k": "case", "g": ["kidshelf"], "w": [0.70, 1.00], "h": [0.90, 1.25], "d": [0.28, 0.34], "lay": "3:o/3:o/2:tt", "levels": 1, "fill": ["paperbacks", "books", "box", ""], "style": ["kids"], "lb": 110},

	# ---------------------------------------------------------------- living room
	{"id": "tv_stand", "n": "TV stand", "k": "case", "g": ["tv"], "w": [1.10, 1.55], "h": [0.46, 0.58], "d": [0.38, 0.45], "lay": "coc", "levels": 2, "fill": ["cases", "box", ""], "lb": 110},
	{"id": "tv_stand_open", "n": "open TV stand", "k": "case", "g": ["tv"], "w": [1.00, 1.50], "h": [0.45, 0.56], "d": [0.38, 0.45], "lay": "ooo", "levels": 2, "fill": ["cases", "cases", "box", ""], "lb": 90},
	{"id": "tv_drawers", "n": "media dresser", "k": "case", "g": ["tv"], "w": [1.25, 1.70], "h": [0.55, 0.72], "d": [0.40, 0.48], "lay": "2:ooo/3:ddd", "levels": 1, "fill": ["cases", ""], "lb": 140},
	{"id": "media_console", "n": "media console", "k": "case", "g": ["tv"], "w": [1.50, 2.05], "h": [0.48, 0.62], "d": [0.40, 0.46], "lay": "2C1(d/d/d)2C", "lb": 170},
	{"id": "tv_slide", "n": "sliding-door media console", "k": "case", "g": ["tv", "sideboard"], "w": [1.45, 1.85], "h": [0.58, 0.75], "d": [0.40, 0.46], "lay": "2s1o", "levels": 2, "fill": ["cases", "books", ""], "lb": 160},
	{"id": "tv_basket", "n": "TV stand with baskets", "k": "case", "g": ["tv"], "w": [1.20, 1.50], "h": [0.52, 0.62], "d": [0.38, 0.44], "lay": "2:o/3:bbb", "levels": 1, "fill": ["cases", ""], "lb": 90},
	{"id": "tv_glass", "n": "glass-door TV cabinet", "k": "case", "g": ["tv"], "w": [1.20, 1.60], "h": [0.50, 0.62], "d": [0.40, 0.46], "lay": "g2og", "levels": 2, "fill": ["cases", "box", ""], "lb": 120},
	{"id": "tv_low", "n": "low TV bench", "k": "case", "g": ["tv"], "w": [1.50, 2.10], "h": [0.34, 0.44], "d": [0.38, 0.44], "lay": "ddd", "lb": 120},
	{"id": "coffee_drawer", "n": "coffee table with drawers", "k": "table", "g": ["coffee"], "w": [0.95, 1.25], "h": [0.42, 0.48], "d": [0.52, 0.64], "lay": "dd", "lb": 45},
	{"id": "coffee_shelf", "n": "coffee table with shelf", "k": "table", "g": ["coffee"], "w": [0.92, 1.25], "h": [0.40, 0.47], "d": [0.50, 0.65], "shelf": true, "fill": ["paperbacks", "box", "", ""], "lb": 50},
	{"id": "coffee_chest", "n": "trunk coffee table", "k": "chest", "g": ["coffee"], "w": [0.92, 1.12], "h": [0.42, 0.48], "d": [0.56, 0.66], "face": "straps", "handles": true, "lb": 130, "rare": 0.6},
	{"id": "coffee_cabinet", "n": "coffee table cabinet", "k": "case", "g": ["coffee"], "w": [0.95, 1.15], "h": [0.40, 0.46], "d": [0.58, 0.68], "lay": "do", "levels": 1, "fill": ["paperbacks", ""], "lb": 70, "rare": 0.7},
	{"id": "coffee_round", "n": "round coffee table", "k": "table", "g": ["coffee"], "w": [0.80, 0.95], "h": [0.40, 0.46], "d": [0.80, 0.95], "round": true, "item": 30},
	{"id": "coffee_plain", "n": "coffee table", "k": "table", "g": ["coffee"], "w": [0.95, 1.25], "h": [0.40, 0.46], "d": [0.52, 0.65], "item": 35},
	{"id": "end_drawer", "n": "end table", "k": "table", "g": ["endtable"], "w": [0.45, 0.58], "h": [0.54, 0.62], "d": [0.45, 0.55], "lay": "d", "lb": 25},
	{"id": "end_cabinet", "n": "end table cabinet", "k": "case", "g": ["endtable"], "w": [0.44, 0.55], "h": [0.54, 0.62], "d": [0.44, 0.52], "lay": "2:d/5:c", "lb": 45},
	{"id": "end_shelf", "n": "end table with shelf", "k": "table", "g": ["endtable"], "w": [0.42, 0.55], "h": [0.52, 0.62], "d": [0.42, 0.52], "shelf": true, "fill": ["paperbacks", "books", ""], "lb": 25},
	{"id": "end_round", "n": "round side table", "k": "table", "g": ["endtable"], "w": [0.42, 0.55], "h": [0.52, 0.62], "d": [0.42, 0.55], "round": true, "pedestal": true, "item": 14},
	{"id": "end_magazine", "n": "side table with magazine rack", "k": "case", "g": ["endtable"], "w": [0.36, 0.44], "h": [0.54, 0.62], "d": [0.44, 0.52], "lay": "2:d/2:o/3:o", "levels": 1, "fill": ["paperbacks", ""], "lb": 35},
	{"id": "curio", "n": "curio cabinet", "k": "case", "g": ["curio"], "w": [0.62, 0.90], "h": [1.65, 1.95], "d": [0.32, 0.40], "lay": "G", "every": 0.38, "lb": 110},
	{"id": "curio_slim", "n": "slim curio cabinet", "k": "case", "g": ["curio", "slim"], "w": [0.42, 0.54], "h": [1.60, 1.90], "d": [0.30, 0.36], "lay": "8:g/d", "every": 0.38, "lb": 80},
	{"id": "record_cabinet", "n": "record cabinet", "k": "case", "g": ["media", "sideboard"], "w": [0.80, 1.20], "h": [0.62, 0.78], "d": [0.38, 0.44], "lay": "2:o/4:s", "levels": 1, "fill": ["cases", "cases", ""], "lb": 180},
	{"id": "stereo_console", "n": "stereo console", "k": "case", "g": ["media", "sideboard"], "w": [1.30, 1.70], "h": [0.66, 0.78], "d": [0.42, 0.48], "lay": "c2Cc", "door": "cane", "style": ["midcentury", "seventies", "deco"], "lb": 140, "rare": 0.6},
	{"id": "media_tower", "n": "DVD tower", "k": "case", "g": ["media", "slim"], "w": [0.28, 0.42], "h": [1.15, 1.75], "d": [0.19, 0.24], "lay": "o", "every": 0.22, "fill": ["cases", "cases", "cases", ""], "lb": 60},
	{"id": "entertainment", "n": "entertainment center", "k": "case", "g": ["tvwall"], "w": [1.60, 2.10], "h": [1.70, 1.98], "d": [0.44, 0.52], "lay": "CoC", "levels": 2, "fill": ["cases", ""], "up": {"split": 0.30, "d": 0.85, "lay": "g3(3:e/o)g"}, "parts": ["lower cabinets", "upper cabinets"], "share": 0.5, "lb": 300, "rare": 0.6},
	{"id": "log_bin", "n": "firewood rack", "k": "rack", "g": ["logs"], "w": [0.60, 1.10], "h": [0.55, 0.95], "d": [0.34, 0.40], "levels": 2, "fin": ["black_steel"], "lb": 250, "plain": true, "rare": 0.5},
	{"id": "sewing_cabinet", "n": "sewing cabinet", "k": "desk", "g": ["deskhome", "slimdesk"], "w": [0.85, 1.05], "h": [0.74, 0.78], "d": [0.42, 0.48], "left": "d/d/d/d", "right": "d/d/d/d", "ped": 0.24, "mid": "d", "style": ["victorian", "mission", "seventies", "colonial"], "lb": 70, "rare": 0.4},
	{"id": "secretary", "n": "secretary desk", "k": "case", "g": ["deskhome", "slimdesk"], "w": [0.75, 0.95], "h": [1.10, 1.30], "d": [0.42, 0.48], "lay": "4:f/2:d/2:d/2:d", "levels": 3, "lb": 140, "rare": 0.6},
	{"id": "secretary_hutch", "n": "secretary with bookcase", "k": "case", "g": ["deskhome", "bookcase"], "w": [0.80, 0.98], "h": [1.90, 2.12], "d": [0.44, 0.50], "lay": "4:f/2:d/2:d/2:d", "levels": 3, "up": {"split": 0.52, "d": 0.75, "lay": "G"}, "parts": ["desk", "bookcase"], "lb": 240, "rare": 0.4},
	{"id": "gun_cabinet", "n": "gun cabinet", "k": "case", "g": ["guns"], "w": [0.60, 0.90], "h": [1.70, 1.95], "d": [0.32, 0.40], "lay": "7:g/2:d", "every": 2.0, "style": ["rustic", "mission", "seventies", "colonial"], "lb": 150},
	{"id": "piano", "n": "upright piano", "k": "piano", "g": ["piano"], "w": [1.42, 1.50], "h": [1.12, 1.28], "d": [0.58, 0.64], "fin": ["ebony", "mahogany", "dark_walnut", "cherry", "honey_oak"]},
	{"id": "piano_bench", "n": "piano bench", "k": "chest", "g": ["pianobench"], "w": [0.72, 0.80], "h": [0.48, 0.52], "d": [0.34, 0.38], "lid": 0.03, "feet": "turned", "foot": 0.34, "latch": false, "fin": ["ebony", "mahogany", "dark_walnut", "cherry", "honey_oak"], "lb": 20},
	{"id": "tall_clock", "n": "grandfather clock", "k": "tall_clock", "g": ["clock"], "w": [0.48, 0.56], "h": [2.08, 2.12], "d": [0.30, 0.34], "fin": ["cherry", "mahogany", "dark_walnut", "honey_oak"], "lb": 15, "every": 3.0},

	# ---------------------------------------------------------------- dining room
	{"id": "sideboard", "n": "sideboard", "k": "case", "g": ["sideboard"], "w": [1.30, 1.75], "h": [0.82, 0.94], "d": [0.42, 0.50], "lay": "2:ddd/5:CC", "lb": 220},
	{"id": "buffet", "n": "buffet", "k": "case", "g": ["sideboard"], "w": [1.20, 1.60], "h": [0.86, 0.96], "d": [0.42, 0.50], "lay": "c(d/d/d)c", "lb": 200},
	{"id": "credenza", "n": "credenza", "k": "case", "g": ["sideboard", "office"], "w": [1.50, 2.00], "h": [0.70, 0.80], "d": [0.44, 0.50], "lay": "C(d/d/d)C", "lb": 230},
	{"id": "sideboard_wine", "n": "wine sideboard", "k": "case", "g": ["sideboard", "bar"], "w": [1.20, 1.50], "h": [0.86, 0.96], "d": [0.40, 0.46], "lay": "2:ddd/5:c(oo/oo/oo)c", "levels": 1, "lb": 210, "rare": 0.6},
	{"id": "server", "n": "dining server", "k": "case", "g": ["sideboard", "entry"], "w": [0.90, 1.15], "h": [0.84, 0.94], "d": [0.38, 0.45], "lay": "2:dd/3:o/3:o", "levels": 1, "fill": ["box", "vase", ""], "lb": 130},
	{"id": "china_hutch", "n": "china hutch", "k": "case", "g": ["hutch"], "w": [1.05, 1.45], "h": [1.90, 2.14], "d": [0.44, 0.50], "lay": "2:dd/5:CC", "up": {"split": 0.45, "d": 0.72, "lay": "GG"}, "parts": ["lower cabinet", "china shelves"], "share": 0.55, "lb": 320},
	{"id": "farm_hutch", "n": "open hutch", "k": "case", "g": ["hutch"], "w": [0.95, 1.30], "h": [1.82, 2.08], "d": [0.42, 0.48], "lay": "2:dd/5:C", "up": {"split": 0.48, "d": 0.62, "lay": "o"}, "parts": ["cupboard", "shelves"], "share": 0.6, "fill": ["vase", "pantry", "box", ""], "lb": 260},
	{"id": "hutch_gap", "n": "buffet with hutch", "k": "case", "g": ["hutch"], "w": [1.15, 1.45], "h": [1.95, 2.14], "d": [0.44, 0.50], "lay": "c(d/d/d)c", "up": {"split": 0.44, "gap": 0.24, "d": 0.70, "lay": "gog"}, "parts": ["buffet", "hutch"], "share": 0.6, "fill": ["vase", "books", ""], "lb": 300},
	{"id": "corner_cabinet", "n": "corner cabinet", "k": "case", "g": ["hutch", "curio", "slim"], "w": [0.62, 0.78], "h": [1.85, 2.10], "d": [0.38, 0.44], "lay": "5:g/3:c", "every": 0.36, "lb": 150},
	{"id": "jelly_cupboard", "n": "jelly cupboard", "k": "case", "g": ["hutch", "pantry", "slim"], "w": [0.60, 0.82], "h": [1.25, 1.50], "d": [0.34, 0.42], "lay": "d/6:C", "style": ["farmhouse", "cottage", "rustic", "shabby", "mission"], "lb": 150},
	{"id": "pie_safe", "n": "pie safe", "k": "case", "g": ["hutch", "pantry"], "w": [0.90, 1.10], "h": [1.35, 1.60], "d": [0.38, 0.45], "lay": "5:C/2:dd", "door": "mesh", "style": ["farmhouse", "cottage", "rustic", "mission"], "lb": 170, "rare": 0.6},
	{"id": "bar_cabinet", "n": "bar cabinet", "k": "case", "g": ["bar"], "w": [0.80, 1.10], "h": [1.00, 1.55], "d": [0.38, 0.46], "lay": "3:C/d/3:C", "lb": 160},
	{"id": "wine_cabinet", "n": "wine cabinet", "k": "case", "g": ["bar", "slim"], "w": [0.45, 0.65], "h": [0.90, 1.30], "d": [0.34, 0.42], "lay": "d/2:oo/2:oo/2:oo/2:c", "levels": 1, "lb": 120},
	{"id": "bar_cart", "n": "bar cart", "k": "rack", "g": ["bar"], "w": [0.62, 0.82], "h": [0.76, 0.86], "d": [0.38, 0.45], "levels": 2, "low": 0.18, "wheels": true, "post": "round", "handle": true, "fin": ["brass", "black_steel", "stainless"], "shelf": "gloss_grey", "fill": ["vase", "", "box"], "lb": 70},

	# ---------------------------------------------------------------- kitchen: freestanding
	{"id": "pantry_2", "n": "pantry cabinet", "k": "case", "g": ["pantry"], "w": [0.72, 1.00], "h": [1.75, 2.10], "d": [0.38, 0.50], "lay": "4:C/3:C", "lb": 350},
	{"id": "pantry_slim", "n": "slim pantry", "k": "case", "g": ["pantry", "slim", "bathshelf"], "w": [0.42, 0.58], "h": [1.70, 2.05], "d": [0.36, 0.46], "lay": "4:c/3:c", "lb": 200},
	{"id": "pantry_drawer", "n": "pantry with drawers", "k": "case", "g": ["pantry"], "w": [0.78, 1.00], "h": [1.80, 2.10], "d": [0.42, 0.50], "lay": "5:C/d/3:C", "lb": 360},
	{"id": "hoosier", "n": "Hoosier cabinet", "k": "case", "g": ["pantry", "hutch"], "w": [1.02, 1.22], "h": [1.76, 1.92], "d": [0.55, 0.62], "lay": "(d/d/d)2(d/4:C)", "up": {"split": 0.50, "gap": 0.30, "d": 0.55, "lay": "cCc"}, "parts": ["base", "upper cabinets"], "share": 0.6, "style": ["farmhouse", "cottage", "mission", "shabby"], "lb": 280, "rare": 0.4},
	{"id": "bakers_rack", "n": "baker's rack", "k": "rack", "g": ["pantry", "kitchenrack"], "w": [0.75, 1.05], "h": [1.60, 1.85], "d": [0.38, 0.45], "levels": 4, "low": 0.25, "post": "round", "fin": ["black_steel", "white_steel", "copper"], "shelf": "butcher", "rail": 0.12, "fill": ["pantry", "vase", "box", ""], "lb": 200},
	{"id": "microwave_cart", "n": "microwave cart", "k": "case", "g": ["kitchenrack"], "w": [0.60, 0.75], "h": [0.80, 0.92], "d": [0.42, 0.50], "lay": "2:o/3:C", "feet": "caster", "levels": 1, "fill": ["pantry", ""], "lb": 120},
	{"id": "kitchen_cart", "n": "kitchen cart", "k": "case", "g": ["kitchenrack", "island"], "w": [0.75, 1.05], "h": [0.86, 0.94], "d": [0.45, 0.55], "lay": "2:dd/5:oo", "feet": "caster", "levels": 2, "fill": ["pantry", "box", "vase", ""], "lb": 160},
	{"id": "island", "n": "kitchen island", "k": "case", "g": ["island"], "w": [1.10, 1.55], "h": [0.90, 0.94], "d": [0.60, 0.78], "lay": "2:ddd/5:(CC)", "feet": "plinth", "lb": 300},
	{"id": "island_open", "n": "butcher block island", "k": "case", "g": ["island"], "w": [1.00, 1.35], "h": [0.90, 0.94], "d": [0.58, 0.72], "lay": "(d/d/d)2o", "levels": 2, "fill": ["pantry", "box", ""], "lb": 240},

	# ---------------------------------------------------------------- kitchen: built in (sizes set by the run)
	{"id": "base_1", "n": "base cabinet", "k": "case", "g": ["base1"], "w": [0.30, 0.48], "h": [0.90, 0.90], "d": [0.61, 0.61], "lay": "2:d/5:c", "feet": "plinth", "foot": 0.10, "lid": 0.0, "lb": 110},
	{"id": "base_2", "n": "base cabinet", "k": "case", "g": ["base2"], "w": [0.60, 0.95], "h": [0.90, 0.90], "d": [0.61, 0.61], "lay": "2:dd/5:C", "feet": "plinth", "foot": 0.10, "lid": 0.0, "lb": 180},
	{"id": "base_full", "n": "base cabinet", "k": "case", "g": ["base2"], "w": [0.60, 0.95], "h": [0.90, 0.90], "d": [0.61, 0.61], "lay": "C", "feet": "plinth", "foot": 0.10, "lid": 0.0, "lb": 190, "rare": 0.5},
	{"id": "base_drawers", "n": "kitchen drawers", "k": "case", "g": ["base1", "base2"], "w": [0.36, 0.90], "h": [0.90, 0.90], "d": [0.61, 0.61], "lay": "2:d/3:d/3:d", "feet": "plinth", "foot": 0.10, "lid": 0.0, "lb": 140, "rare": 0.7},
	{"id": "base_drawers_4", "n": "kitchen drawers", "k": "case", "g": ["base1"], "w": [0.36, 0.55], "h": [0.90, 0.90], "d": [0.61, 0.61], "lay": "d/d/d/d", "feet": "plinth", "foot": 0.10, "lid": 0.0, "lb": 110, "rare": 0.7},
	{"id": "base_open", "n": "open base cabinet", "k": "case", "g": ["base1"], "w": [0.30, 0.50], "h": [0.90, 0.90], "d": [0.61, 0.61], "lay": "o", "feet": "plinth", "foot": 0.10, "lid": 0.0, "fill": ["pantry", "books", "box", "vase", ""], "lb": 90, "rare": 0.25},
	{"id": "base_sink", "n": "cabinet under the sink", "k": "case", "g": ["sink"], "w": [0.76, 0.92], "h": [0.90, 0.90], "d": [0.61, 0.61], "lay": "2:x/5:C", "feet": "plinth", "foot": 0.10, "lid": 0.0, "every": 2.0, "sink": "kitchen", "plain": true, "lb": 90},
	{"id": "worktop", "n": "worktop", "k": "worktop", "g": ["worktop"], "w": [0.6, 3.0], "h": [0.04, 0.04], "d": [0.655, 0.655], "shade": false, "bump": false},
	{"id": "upper_1", "n": "wall cabinet", "k": "case", "g": ["upper1"], "w": [0.28, 0.48], "h": [0.72, 0.76], "d": [0.32, 0.32], "lay": "c", "hang": 1.42, "lid": 0.0, "lb": 65},
	{"id": "upper_2", "n": "wall cabinet", "k": "case", "g": ["upper2"], "w": [0.50, 0.95], "h": [0.72, 0.76], "d": [0.32, 0.32], "lay": "C", "hang": 1.42, "lid": 0.0, "lb": 110},
	{"id": "upper_glass", "n": "glass wall cabinet", "k": "case", "g": ["upper2"], "w": [0.50, 0.95], "h": [0.72, 0.76], "d": [0.32, 0.32], "lay": "G", "hang": 1.42, "lid": 0.0, "lb": 90, "rare": 0.35},
	{"id": "upper_open", "n": "open wall cabinet", "k": "case", "g": ["upper1", "upper2"], "w": [0.28, 0.95], "h": [0.72, 0.76], "d": [0.30, 0.30], "lay": "o", "hang": 1.42, "lid": 0.0, "fill": ["pantry", "vase", "box", "pantry"], "lb": 70, "rare": 0.25},
	{"id": "upper_short", "n": "cabinet over the refrigerator", "k": "case", "g": ["uppershort"], "w": [0.60, 0.95], "h": [0.34, 0.38], "d": [0.40, 0.56], "lay": "C", "hang": 1.86, "lid": 0.0, "plain": true, "lb": 60},
	{"id": "upper_hood", "n": "cabinet over the stove", "k": "case", "g": ["hoodcab"], "w": [0.75, 0.75], "h": [0.44, 0.44], "d": [0.32, 0.32], "lay": "C", "hang": 1.72, "lid": 0.0, "plain": true, "lb": 45},

	# ---------------------------------------------------------------- kitchen: appliances
	{"id": "fridge_top", "n": "refrigerator", "k": "fridge", "type": "top", "parts": ["refrigerator", "freezer"], "g": ["fridge"], "w": [0.71, 0.84], "h": [1.62, 1.76], "d": [0.70, 0.78], "rename": true, "lb": 260},
	{"id": "fridge_bottom", "n": "refrigerator", "k": "fridge", "type": "bottom", "parts": ["refrigerator", "freezer"], "g": ["fridge"], "w": [0.75, 0.90], "h": [1.70, 1.78], "d": [0.72, 0.80], "rename": true, "lb": 280},
	{"id": "fridge_french", "n": "refrigerator", "k": "fridge", "type": "french", "parts": ["refrigerator", "freezer"], "g": ["fridge"], "w": [0.88, 0.92], "h": [1.74, 1.80], "d": [0.74, 0.82], "rename": true, "lb": 330},
	{"id": "fridge_side", "n": "refrigerator", "k": "fridge", "type": "side", "parts": ["refrigerator", "freezer"], "g": ["fridge"], "w": [0.86, 0.92], "h": [1.72, 1.80], "d": [0.72, 0.80], "rename": true, "lb": 320},
	{"id": "fridge_retro", "n": "retro refrigerator", "k": "fridge", "type": "one", "g": ["fridge"], "w": [0.66, 0.78], "h": [1.45, 1.62], "d": [0.66, 0.74], "r": 0.06, "old": true, "retro": true, "lb": 190, "rare": 0.4},
	{"id": "fridge_old", "n": "refrigerator", "k": "fridge", "type": "top", "parts": ["refrigerator", "freezer"], "g": ["fridge", "garagefridge"], "w": [0.70, 0.78], "h": [1.55, 1.68], "d": [0.68, 0.74], "r": 0.03, "old": true, "retro": true, "rename": true, "lb": 220, "rare": 0.5},
	{"id": "fridge_mini", "n": "mini fridge", "k": "fridge", "type": "one", "g": ["minifridge"], "w": [0.45, 0.50], "h": [0.62, 0.86], "d": [0.48, 0.54], "lb": 50},
	{"id": "fridge_drinks", "n": "beverage cooler", "k": "fridge", "type": "one", "g": ["minifridge"], "w": [0.45, 0.52], "h": [0.82, 0.88], "d": [0.50, 0.56], "glass": true, "app": ["app_black", "stainless"], "lb": 80, "rare": 0.5},
	{"id": "freezer_upright", "n": "upright freezer", "k": "fridge", "type": "one", "g": ["garagefridge"], "w": [0.62, 0.76], "h": [1.50, 1.75], "d": [0.66, 0.74], "magnets": false, "app": ["app_white"], "lb": 300, "rare": 0.6},
	{"id": "freezer_chest", "n": "chest freezer", "k": "chest", "g": ["garagefridge", "bigfreezer"], "w": [0.75, 1.45], "h": [0.82, 0.90], "d": [0.56, 0.70], "r": 0.02, "lid": 0.07, "top": "soft", "app": ["app_white", "almond"], "latch": true, "lb": 320},
	{"id": "stove_electric", "n": "electric stove", "k": "stove", "g": ["stove"], "w": [0.74, 0.76], "h": [0.91, 0.91], "d": [0.64, 0.68], "lb": 60},
	{"id": "stove_glass", "n": "glass-top stove", "k": "stove", "g": ["stove"], "w": [0.74, 0.76], "h": [0.91, 0.91], "d": [0.64, 0.68], "glass": true, "lb": 60},
	{"id": "stove_gas", "n": "gas stove", "k": "stove", "g": ["stove"], "w": [0.74, 0.76], "h": [0.91, 0.91], "d": [0.64, 0.68], "gas": true, "lb": 60},
	{"id": "stove_range", "n": "slide-in range", "k": "stove", "g": ["stove"], "w": [0.75, 0.90], "h": [0.91, 0.91], "d": [0.64, 0.68], "gas": true, "panel": 0.0, "lb": 75},
	{"id": "dishwasher", "n": "dishwasher", "k": "dishwasher", "g": ["dishwasher"], "w": [0.60, 0.60], "h": [0.88, 0.88], "d": [0.62, 0.62], "lb": 45},
	{"id": "hood_flat", "n": "range hood", "k": "hood", "g": ["hoodflat"], "w": [0.75, 0.75], "h": [0.13, 0.13], "d": [0.44, 0.50], "hang": 1.59, "bump": false, "flat": true},
	{"id": "hood", "n": "range hood", "k": "hood", "g": ["hood"], "w": [0.75, 0.75], "h": [0.72, 0.72], "d": [0.42, 0.48], "hang": 1.58, "bump": false},
	{"id": "microwave", "n": "microwave", "k": "oven_box", "g": ["counter", "microwave"], "w": [0.46, 0.54], "h": [0.27, 0.31], "d": [0.34, 0.40], "on": true, "lb": 10},
	{"id": "toaster_oven", "n": "toaster oven", "k": "oven_box", "toaster": true, "g": ["counter"], "w": [0.40, 0.46], "h": [0.22, 0.26], "d": [0.28, 0.33], "on": true, "lb": 8},
	{"id": "bread_box", "n": "bread box", "k": "chest", "g": ["counter"], "w": [0.36, 0.44], "h": [0.20, 0.25], "d": [0.22, 0.27], "top": "dome", "lid": 0.09, "latch": false, "on": true, "lb": 10},
	{"id": "cookie_jar", "n": "cookie jar", "k": "jars", "count": 1, "g": ["counter"], "w": [0.17, 0.21], "h": [0.22, 0.27], "d": [0.17, 0.21], "on": true, "plain": true, "lb": 4},
	{"id": "canisters", "n": "canisters", "k": "jars", "count": 3, "g": ["counter"], "w": [0.42, 0.50], "h": [0.20, 0.25], "d": [0.14, 0.17], "on": true, "plain": true, "lb": 12},
	{"id": "coffee_maker", "n": "coffee maker", "k": "gadget", "type": "coffee", "g": ["counter"], "w": [0.18, 0.22], "h": [0.32, 0.36], "d": [0.24, 0.28], "on": true, "item": 6},
	{"id": "toaster", "n": "toaster", "k": "gadget", "type": "toaster", "g": ["counter"], "w": [0.28, 0.32], "h": [0.18, 0.20], "d": [0.17, 0.20], "on": true, "item": 4},
	{"id": "knife_block", "n": "knife block", "k": "gadget", "type": "knives", "g": ["counter"], "w": [0.11, 0.13], "h": [0.22, 0.25], "d": [0.16, 0.20], "on": true, "item": 5},
	{"id": "fruit_bowl", "n": "fruit bowl", "k": "gadget", "type": "bowl", "g": ["counter", "tabletop"], "w": [0.28, 0.34], "h": [0.09, 0.12], "d": [0.28, 0.34], "on": true},

	# ---------------------------------------------------------------- trash
	{"id": "trash_step", "n": "step trash can", "k": "bin", "g": ["trash"], "w": [0.30, 0.38], "h": [0.62, 0.72], "d": [0.30, 0.36], "lid_kind": "step", "profile": [[0.96, 0.0], [1.0, 0.02], [1.0, 1.0]], "fin": ["stainless", "black_stainless", "white_steel", "app_red", "copper", "app_black"], "lb": 30},
	{"id": "trash_swing", "n": "swing-top trash can", "k": "bin", "g": ["trash"], "w": [0.36, 0.44], "h": [0.62, 0.78], "d": [0.28, 0.34], "square": 6.0, "lid_kind": "swing", "profile": [[0.80, 0.0], [1.0, 1.0]], "fin": ["white_plastic", "grey_plastic", "black_plastic", "beige_plastic", "blue_plastic"], "lb": 30},
	{"id": "trash_slim", "n": "slim trash can", "k": "bin", "g": ["trash", "bathtrash"], "w": [0.40, 0.48], "h": [0.58, 0.68], "d": [0.20, 0.26], "square": 6.0, "lid_kind": "step", "profile": [[0.92, 0.0], [1.0, 1.0]], "fin": ["stainless", "white_plastic", "grey_plastic", "black_plastic"], "lb": 25},
	{"id": "trash_open", "n": "kitchen trash can", "k": "bin", "g": ["trash", "garagetrash"], "w": [0.34, 0.42], "h": [0.58, 0.70], "d": [0.28, 0.34], "square": 5.0, "bag": true, "profile": [[0.78, 0.0], [1.0, 1.0]], "fin": ["white_plastic", "grey_plastic", "black_plastic", "beige_plastic"], "lb": 30},
	{"id": "trash_dome", "n": "dome-top trash can", "k": "bin", "g": ["trash"], "w": [0.36, 0.42], "h": [0.72, 0.86], "d": [0.36, 0.42], "lid_kind": "dome", "profile": [[0.94, 0.0], [1.0, 0.03], [1.0, 1.0]], "fin": ["stainless", "white_steel", "black_steel", "turquoise"], "lb": 35},
	{"id": "trash_dual", "n": "wood trash cabinet", "k": "case", "g": ["trash"], "w": [0.42, 0.50], "h": [0.66, 0.76], "d": [0.32, 0.38], "lay": "2:x/6:f", "every": 2.0, "style": ["farmhouse", "cottage", "rustic"], "lb": 35, "rare": 0.5},
	{"id": "recycling_bin", "n": "recycling bin", "k": "bin", "g": ["trash2", "garagetrash"], "w": [0.40, 0.50], "h": [0.36, 0.46], "d": [0.32, 0.40], "square": 6.0, "profile": [[0.80, 0.0], [1.0, 1.0]], "fin": ["blue_plastic", "green_plastic"], "lb": 35},
	{"id": "waste_basket", "n": "waste basket", "k": "bin", "g": ["smalltrash", "bathtrash", "officetrash"], "w": [0.24, 0.30], "h": [0.26, 0.34], "d": [0.24, 0.30], "profile": [[0.74, 0.0], [1.0, 1.0]], "fin": ["white_plastic", "black_plastic", "beige_plastic", "blue_plastic", "pink_plastic", "copper"], "lb": 8},
	{"id": "waste_square", "n": "square waste basket", "k": "bin", "g": ["smalltrash", "bathtrash", "officetrash"], "w": [0.26, 0.34], "h": [0.28, 0.36], "d": [0.20, 0.26], "square": 6.0, "bag": true, "profile": [[0.80, 0.0], [1.0, 1.0]], "fin": ["white_plastic", "black_plastic", "grey_plastic", "beige_plastic"], "lb": 10},
	{"id": "waste_wicker", "n": "wicker waste basket", "k": "bin", "g": ["smalltrash", "bathtrash"], "w": [0.26, 0.32], "h": [0.28, 0.34], "d": [0.26, 0.32], "profile": [[0.78, 0.0], [1.0, 1.0]], "fin": ["wicker", "white_wicker", "dark_rattan", "grey_wicker"], "lb": 8},
	{"id": "waste_wire", "n": "wire waste basket", "k": "bin", "g": ["officetrash", "smalltrash"], "w": [0.27, 0.32], "h": [0.30, 0.36], "d": [0.27, 0.32], "profile": [[0.78, 0.0], [1.0, 1.0]], "wire": true, "fin": ["black_steel"], "plain": true, "lb": 10},
	{"id": "waste_step", "n": "small step can", "k": "bin", "g": ["bathtrash"], "w": [0.20, 0.24], "h": [0.28, 0.34], "d": [0.20, 0.24], "lid_kind": "step", "profile": [[0.96, 0.0], [1.0, 0.03], [1.0, 1.0]], "fin": ["stainless", "white_steel", "app_black", "copper", "app_mint"], "lb": 8},
	{"id": "garbage_can", "n": "metal garbage can", "k": "bin", "g": ["bigtrash"], "w": [0.50, 0.58], "h": [0.72, 0.84], "d": [0.50, 0.58], "lid_kind": "can", "handles": true, "profile": [[0.84, 0.0], [0.86, 0.03], [1.0, 1.0]], "ribbed": true, "fin": ["galvanized", "rusty_steel"], "plain": true, "lb": 90},
	{"id": "garbage_plastic", "n": "plastic garbage can", "k": "bin", "g": ["bigtrash"], "w": [0.54, 0.62], "h": [0.74, 0.88], "d": [0.54, 0.62], "lid_kind": "dome", "handles": true, "profile": [[0.80, 0.0], [1.0, 1.0]], "fin": ["grey_plastic", "black_plastic", "green_plastic"], "lb": 90},
	{"id": "wheelie_trash", "n": "trash cart", "k": "wheelie", "g": ["bigtrash"], "w": [0.60, 0.68], "h": [1.02, 1.12], "d": [0.68, 0.80], "fin": ["green_plastic", "black_plastic", "grey_plastic", "blue_plastic"], "lb": 300, "solid_h": 1.0},
	{"id": "wheelie_recycle", "n": "recycling cart", "k": "wheelie", "g": ["bigtrash"], "w": [0.56, 0.62], "h": [0.98, 1.08], "d": [0.62, 0.74], "fin": ["blue_plastic", "green_plastic"], "mark": true, "lb": 220, "solid_h": 1.0},

	# ---------------------------------------------------------------- bathroom
	{"id": "vanity_1", "n": "bathroom vanity", "k": "case", "g": ["vanity"], "w": [0.52, 0.66], "h": [0.80, 0.86], "d": [0.46, 0.52], "lay": "C", "every": 2.0, "sink": "bath", "stone": true, "lb": 60},
	{"id": "vanity_drawers", "n": "vanity with drawers", "k": "case", "g": ["vanity"], "w": [0.78, 1.00], "h": [0.80, 0.86], "d": [0.48, 0.54], "lay": "2C1(d/d/d)", "every": 2.0, "sink": "bath", "stone": true, "lb": 90},
	{"id": "vanity_wide", "n": "wide vanity", "k": "case", "g": ["vanity"], "w": [1.05, 1.30], "h": [0.82, 0.88], "d": [0.50, 0.55], "lay": "(d/d/d)2C(d/d/d)", "every": 2.0, "sink": "bath", "stone": true, "lb": 120},
	{"id": "vanity_open", "n": "vanity with shelf", "k": "case", "g": ["vanity"], "w": [0.60, 0.80], "h": [0.80, 0.86], "d": [0.46, 0.52], "lay": "2:d/3:o", "levels": 1, "fill": ["folded", "box", ""], "sink": "bath", "stone": true, "lb": 60, "rare": 0.6},
	{"id": "pedestal_sink", "n": "pedestal sink", "k": "pedestal_sink", "g": ["vanity"], "w": [0.52, 0.64], "h": [0.80, 0.86], "d": [0.42, 0.50], "rare": 0.6},
	{"id": "medicine", "n": "medicine cabinet", "k": "case", "g": ["medicine"], "w": [0.40, 0.55], "h": [0.58, 0.72], "d": [0.12, 0.15], "lay": "c", "mirrored": true, "every": 0.18, "hang": 1.22, "lid": 0.0, "plain": true, "lb": 15},
	{"id": "medicine_2", "n": "wide medicine cabinet", "k": "case", "g": ["medicine"], "w": [0.62, 0.85], "h": [0.58, 0.70], "d": [0.12, 0.15], "lay": "C", "mirrored": true, "every": 0.18, "hang": 1.22, "lid": 0.0, "plain": true, "lb": 25},
	{"id": "bath_wall", "n": "bathroom wall cabinet", "k": "case", "g": ["bathhang"], "w": [0.45, 0.62], "h": [0.56, 0.68], "d": [0.18, 0.24], "lay": "3:C/o", "levels": 1, "fill": ["folded", "box", ""], "hang": 1.25, "lb": 30},
	{"id": "over_toilet", "n": "over-the-toilet cabinet", "k": "case", "g": ["overtoilet"], "w": [0.58, 0.66], "h": [0.62, 0.72], "d": [0.20, 0.24], "lay": "3:C/2:o", "levels": 1, "fill": ["folded", "box", "vase"], "hang": 1.10, "lb": 35},
	{"id": "linen_tower", "n": "linen tower", "k": "case", "g": ["bathshelf"], "w": [0.36, 0.50], "h": [1.60, 1.95], "d": [0.30, 0.38], "lay": "4:g/d/3:c", "lb": 110},
	{"id": "linen_cabinet", "n": "linen cabinet", "k": "case", "g": ["bathshelf", "closet"], "w": [0.55, 0.80], "h": [1.65, 2.00], "d": [0.34, 0.42], "lay": "4:C/3:C", "lb": 180},
	{"id": "towel_shelf", "n": "towel shelf", "k": "case", "g": ["bathshelf"], "w": [0.36, 0.55], "h": [0.95, 1.55], "d": [0.28, 0.34], "lay": "3:o/3:o/2:b", "levels": 1, "fill": ["folded", "folded", "box", ""], "lb": 60},
	{"id": "bath_cart", "n": "rolling cart", "k": "rack", "g": ["bathfloor", "laundry", "kitchenrack"], "w": [0.36, 0.46], "h": [0.74, 0.86], "d": [0.30, 0.38], "levels": 3, "wheels": true, "lip": true, "post": "round", "fin": ["white_steel", "turquoise", "black_steel", "app_mint"], "fill": ["box", "folded", ""], "lb": 40},
	{"id": "hamper_wicker", "n": "laundry hamper", "k": "chest", "g": ["hamper"], "w": [0.42, 0.52], "h": [0.58, 0.68], "d": [0.32, 0.38], "lid": 0.03, "latch": false, "fin": ["wicker", "white_wicker", "dark_rattan", "grey_wicker"], "lb": 35},
	{"id": "hamper_round", "n": "round hamper", "k": "bin", "g": ["hamper"], "w": [0.40, 0.48], "h": [0.56, 0.66], "d": [0.40, 0.48], "lid_kind": "flat", "profile": [[0.92, 0.0], [1.0, 1.0]], "fin": ["wicker", "white_wicker", "bamboo", "rattan"], "lb": 35},
	{"id": "hamper_plastic", "n": "plastic hamper", "k": "bin", "g": ["hamper"], "w": [0.44, 0.52], "h": [0.56, 0.66], "d": [0.34, 0.40], "square": 5.0, "lid_kind": "flat", "profile": [[0.88, 0.0], [1.0, 1.0]], "fin": ["white_plastic", "grey_plastic", "blue_plastic", "pink_plastic", "teal_plastic"], "lb": 35},
	{"id": "hamper_cloth", "n": "canvas hamper", "k": "bin", "g": ["hamper"], "w": [0.42, 0.50], "h": [0.58, 0.68], "d": [0.34, 0.42], "square": 5.0, "handles": true, "profile": [[0.94, 0.0], [1.0, 1.0]], "cloth": true, "plain": true, "lb": 35},
	{"id": "toilet", "n": "toilet tank", "k": "toilet", "g": ["toilet"], "w": [0.40, 0.46], "h": [0.78, 0.80], "d": [0.68, 0.74], "plain": true, "lb": 5, "solid_h": 0.76},
	{"id": "tub", "n": "bathtub", "k": "tub", "g": ["tub"], "w": [1.50, 1.62], "h": [0.48, 0.56], "d": [0.74, 0.80]},
	{"id": "tub_curtain", "n": "bathtub", "k": "tub", "g": ["tub"], "w": [1.50, 1.62], "h": [0.48, 0.54], "d": [0.74, 0.80], "curtain": true},
	{"id": "tub_claw", "n": "clawfoot tub", "k": "tub", "g": ["tub"], "w": [1.45, 1.60], "h": [0.60, 0.66], "d": [0.72, 0.78], "claw": true, "rare": 0.4},

	# ---------------------------------------------------------------- laundry
	{"id": "washer_top", "n": "washing machine", "k": "washer", "top_load": true, "g": ["washer"], "w": [0.66, 0.70], "h": [0.92, 0.96], "d": [0.64, 0.70], "lb": 25},
	{"id": "washer_front", "n": "front-load washer", "k": "washer", "g": ["washer"], "w": [0.66, 0.70], "h": [0.92, 0.98], "d": [0.70, 0.78], "lb": 25},
	{"id": "dryer", "n": "dryer", "k": "washer", "g": ["dryer"], "w": [0.66, 0.70], "h": [0.92, 0.98], "d": [0.70, 0.76], "lb": 25},
	{"id": "washer_stack", "n": "stacked washer and dryer", "k": "washer", "stack": 2, "g": ["laundrystack"], "w": [0.62, 0.69], "h": [1.82, 1.94], "d": [0.70, 0.78], "parts": ["washer", "dryer"], "rename": true, "lb": 50},
	{"id": "laundry_basket", "n": "laundry basket", "k": "bin", "g": ["laundry", "hamper"], "w": [0.52, 0.64], "h": [0.26, 0.32], "d": [0.38, 0.44], "square": 4.0, "handles": true, "profile": [[0.84, 0.0], [1.0, 1.0]], "fin": ["white_plastic", "blue_plastic", "teal_plastic", "pink_plastic", "wicker"], "lb": 25},
	{"id": "laundry_sorter", "n": "laundry sorter", "k": "case", "g": ["laundry"], "w": [0.75, 0.98], "h": [0.72, 0.84], "d": [0.38, 0.44], "lay": "bbb", "wick": "grey_wicker", "lb": 60, "rare": 0.6},
	{"id": "utility_cabinet", "n": "utility cabinet", "k": "case", "g": ["laundry", "garagecab", "closet"], "w": [0.62, 0.90], "h": [1.65, 1.90], "d": [0.36, 0.46], "lay": "C", "style": ["budget", "shop", "plastic"], "lb": 250},

	# ---------------------------------------------------------------- hall and closets
	{"id": "console_drawers", "n": "console table", "k": "table", "g": ["entry"], "w": [0.90, 1.30], "h": [0.76, 0.86], "d": [0.30, 0.40], "lay": "dd", "lb": 35},
	{"id": "console_shelf", "n": "console table with shelf", "k": "table", "g": ["entry"], "w": [0.90, 1.35], "h": [0.76, 0.86], "d": [0.30, 0.40], "lay": "ddd", "shelf": true, "shelf_at": 0.2, "fill": ["box", "vase", "", "books"], "lb": 60},
	{"id": "entry_cabinet", "n": "entry cabinet", "k": "case", "g": ["entry"], "w": [0.80, 1.15], "h": [0.80, 0.92], "d": [0.32, 0.40], "lay": "2:dd/5:C", "lb": 120},
	{"id": "hall_tree", "n": "hall tree", "k": "hall_tree", "g": ["entry", "halltree"], "w": [0.85, 1.30], "h": [1.85, 2.08], "d": [0.38, 0.44], "lay": "ooo", "levels": 1, "fill": ["box", "", "", "folded"], "lb": 120, "solid_h": 0.45},
	{"id": "hall_tree_drawers", "n": "hall tree with drawers", "k": "hall_tree", "g": ["entry", "halltree"], "w": [0.90, 1.30], "h": [1.85, 2.08], "d": [0.38, 0.44], "lay": "dd", "levels": 1, "fill": ["box", ""], "lb": 130, "solid_h": 0.45, "rare": 0.7},
	{"id": "shoe_cabinet", "n": "shoe cabinet", "k": "case", "g": ["shoes", "entry"], "w": [0.65, 1.00], "h": [0.90, 1.25], "d": [0.22, 0.30], "lay": "f/f/f", "levels": 1, "lb": 45},
	{"id": "shoe_rack", "n": "shoe rack", "k": "rack", "g": ["shoes", "closet"], "w": [0.62, 1.00], "h": [0.42, 0.75], "d": [0.26, 0.32], "levels": 3, "wood": true, "fill": ["box", "", "box"], "lb": 45},
	{"id": "shoe_cubby", "n": "shoe cubby", "k": "case", "g": ["shoes", "closet"], "w": [0.60, 0.95], "h": [0.45, 0.95], "d": [0.30, 0.34], "lay": "ooo/ooo/ooo", "levels": 1, "fill": ["box", "", ""], "lb": 50},
	{"id": "umbrella_stand", "n": "umbrella stand", "k": "bin", "g": ["umbrella"], "w": [0.22, 0.28], "h": [0.48, 0.60], "d": [0.22, 0.28], "profile": [[0.90, 0.0], [0.84, 0.4], [1.0, 1.0]], "fin": ["copper", "brass", "powder", "black_steel", "wicker", "white"], "lb": 12},
	{"id": "key_cabinet", "n": "key cabinet", "k": "case", "g": ["hallhang"], "w": [0.24, 0.34], "h": [0.30, 0.42], "d": [0.08, 0.10], "lay": "c", "hang": 1.40, "lid": 0.0, "every": 2.0, "lb": 5},
	{"id": "mail_sorter", "n": "mail sorter", "k": "case", "g": ["hallhang"], "w": [0.32, 0.45], "h": [0.38, 0.50], "d": [0.11, 0.14], "lay": "2:o/2:o/1:dd", "levels": 1, "fill": ["paperbacks", ""], "hang": 1.30, "lid": 0.0, "lb": 8},
	{"id": "closet_system", "n": "closet organizer", "k": "case", "g": ["closetwall"], "w": [1.10, 1.60], "h": [1.90, 2.12], "d": [0.36, 0.44], "lay": "(o)(3:o/d/d/d)(o)", "fill": ["folded", "folded", "box", ""], "style": ["budget", "modern", "scandinavian"], "lb": 300},
	{"id": "wire_closet", "n": "wire closet shelves", "k": "rack", "g": ["closetwall", "closet"], "w": [0.90, 1.40], "h": [1.65, 1.95], "d": [0.34, 0.42], "levels": 5, "post": "round", "fin": ["white_steel"], "shelf": "white_steel", "lip": true, "fill": ["folded", "box", "folded", ""], "plain": true, "lb": 200},
	{"id": "closet_shelf", "n": "closet shelves", "k": "case", "g": ["closetwall", "closet"], "w": [0.80, 1.30], "h": [1.80, 2.10], "d": [0.32, 0.42], "lay": "o", "fill": ["folded", "box", "box", ""], "style": ["budget", "shop"], "lb": 240},
	{"id": "hat_box", "n": "hat box", "k": "bin", "g": ["closetfloor", "attic"], "w": [0.30, 0.38], "h": [0.18, 0.24], "d": [0.30, 0.38], "lid_kind": "flat", "profile": [[1.0, 0.0], [1.0, 1.0]], "cloth": true, "plain": true, "lb": 6, "rare": 0.5},

	# ---------------------------------------------------------------- boxes, totes, suitcases
	{"id": "box_small", "n": "small cardboard box", "k": "carton", "g": ["box"], "w": [0.32, 0.42], "h": [0.24, 0.32], "d": [0.28, 0.34], "plain": true, "lb": 35},
	{"id": "box_medium", "n": "cardboard box", "k": "carton", "g": ["box"], "w": [0.44, 0.52], "h": [0.38, 0.46], "d": [0.40, 0.46], "plain": true, "lb": 55},
	{"id": "box_large", "n": "large cardboard box", "k": "carton", "g": ["box"], "w": [0.52, 0.64], "h": [0.48, 0.60], "d": [0.46, 0.54], "plain": true, "lb": 65},
	{"id": "box_stack_2", "n": "stack of boxes", "k": "carton", "stack": 2, "g": ["box"], "w": [0.42, 0.50], "h": [0.72, 0.90], "d": [0.38, 0.46], "plain": true, "lb": 100},
	{"id": "box_stack_3", "n": "tall stack of boxes", "k": "carton", "stack": 3, "g": ["box"], "w": [0.42, 0.52], "h": [1.05, 1.35], "d": [0.40, 0.46], "plain": true, "lb": 150, "rare": 0.6},
	{"id": "tote", "n": "storage tote", "k": "tote", "g": ["box", "tote"], "w": [0.54, 0.72], "h": [0.32, 0.42], "d": [0.40, 0.48], "fin": ["grey_plastic", "clear_plastic", "blue_plastic", "black_plastic", "green_plastic"], "caps": ["grey_plastic", "blue_plastic", "yellow_plastic", "red_plastic", "black_plastic"], "lb": 75},
	{"id": "tote_big", "n": "large storage tote", "k": "tote", "g": ["tote", "garagefloor"], "w": [0.74, 0.86], "h": [0.42, 0.52], "d": [0.48, 0.54], "fin": ["black_plastic", "grey_plastic", "green_plastic"], "caps": ["yellow_plastic", "black_plastic", "orange_plastic", "red_plastic"], "lb": 110},
	{"id": "tote_small", "n": "small storage bin", "k": "tote", "g": ["tote", "closetfloor"], "w": [0.32, 0.42], "h": [0.18, 0.26], "d": [0.24, 0.32], "fin": ["clear_plastic", "white_plastic", "pink_plastic", "teal_plastic"], "caps": ["white_plastic", "blue_plastic", "teal_plastic", "pink_plastic"], "lb": 25},
	{"id": "crate_wood", "n": "wooden crate", "k": "crate", "g": ["box", "garagefloor", "attic"], "w": [0.42, 0.56], "h": [0.28, 0.36], "d": [0.32, 0.40], "fin": ["raw_pine", "old_pine", "barnwood", "stained_pine"], "plain": true, "lb": 60},
	{"id": "crate_milk", "n": "milk crate", "k": "crate", "milk": true, "g": ["box", "garagefloor", "kidfloor"], "w": [0.33, 0.35], "h": [0.27, 0.29], "d": [0.33, 0.35], "fin": ["blue_plastic", "red_plastic", "black_plastic", "green_plastic", "orange_plastic"], "lb": 45},
	{"id": "suitcase", "n": "suitcase", "k": "suitcase", "g": ["closetfloor", "attic"], "w": [0.40, 0.52], "h": [0.58, 0.78], "d": [0.24, 0.32], "fin": ["black_plastic", "navy", "gloss_red", "teal_plastic", "grey_plastic", "purple_plastic"], "lb": 50},
	{"id": "suitcase_old", "n": "leather suitcase", "k": "suitcase", "hard": false, "g": ["closetfloor", "attic"], "w": [0.50, 0.68], "h": [0.40, 0.50], "d": [0.17, 0.22], "leather": true, "plain": true, "lb": 35, "rare": 0.6},
	{"id": "file_box", "n": "file box", "k": "carton", "g": ["box", "officefloor"], "w": [0.32, 0.36], "h": [0.26, 0.30], "d": [0.38, 0.42], "plain": true, "lb": 40},

	# ---------------------------------------------------------------- home office
	{"id": "desk_double", "n": "pedestal desk", "k": "desk", "g": ["desk"], "w": [1.35, 1.65], "h": [0.74, 0.78], "d": [0.64, 0.76], "left": "2:d/2:d/3:d", "right": "2:d/2:d/3:d", "mid": "d", "lb": 140},
	{"id": "desk_single", "n": "desk", "k": "desk", "g": ["desk", "deskhome", "kiddesk"], "w": [1.05, 1.35], "h": [0.74, 0.77], "d": [0.52, 0.65], "right": "2:d/2:d/3:d", "lb": 70},
	{"id": "desk_door", "n": "desk with cupboard", "k": "desk", "g": ["desk", "deskhome"], "w": [1.10, 1.40], "h": [0.74, 0.77], "d": [0.54, 0.65], "left": "2:d/5:c", "mid": "d", "lb": 80},
	{"id": "desk_writing", "n": "writing desk", "k": "desk", "g": ["desk", "deskhome", "kiddesk"], "w": [0.98, 1.30], "h": [0.74, 0.78], "d": [0.48, 0.60], "mid": "ddd", "lb": 35},
	{"id": "desk_computer", "n": "computer desk", "k": "desk", "g": ["desk", "kiddesk"], "w": [1.05, 1.35], "h": [0.74, 0.76], "d": [0.52, 0.62], "right": "o", "fill": ["books", "box", "paperbacks", ""], "levels": 2, "up": {"h": 0.62, "gap": 0.0, "d": 0.42, "lay": "o3(e/o)o"}, "style": ["budget", "contemporary", "seventies"], "lb": 90},
	{"id": "desk_hutch", "n": "desk with hutch", "k": "desk", "g": ["desk"], "w": [1.30, 1.60], "h": [0.74, 0.78], "d": [0.60, 0.70], "left": "2:d/2:d/3:d", "right": "2:d/5:c", "up": {"h": 1.05, "gap": 0.42, "d": 0.45, "lay": "CoC"}, "fill": ["books", "vase", "box", ""], "levels": 2, "lb": 210},
	{"id": "desk_roll", "n": "rolltop desk", "k": "desk", "g": ["desk"], "w": [1.25, 1.50], "h": [0.74, 0.78], "d": [0.66, 0.76], "left": "d/d/d/d", "right": "d/d/d/d", "mid": "d", "roll": true, "style": ["mission", "colonial", "victorian", "seventies"], "lb": 160, "rare": 0.5},
	{"id": "file_2", "n": "2-drawer filing cabinet", "k": "case", "g": ["filing", "officefloor"], "w": [0.38, 0.42], "h": [0.68, 0.74], "d": [0.46, 0.62], "lay": "d/d", "style": ["office"], "lid": 0.0, "lb": 100},
	{"id": "file_3", "n": "3-drawer filing cabinet", "k": "case", "g": ["filing"], "w": [0.38, 0.46], "h": [0.98, 1.06], "d": [0.50, 0.62], "lay": "d/d/d", "style": ["office"], "lid": 0.0, "lb": 150},
	{"id": "file_4", "n": "4-drawer filing cabinet", "k": "case", "g": ["filing", "garagecab"], "w": [0.38, 0.46], "h": [1.30, 1.36], "d": [0.55, 0.68], "lay": "d/d/d/d", "style": ["office"], "lid": 0.0, "lb": 200},
	{"id": "file_lateral", "n": "lateral filing cabinet", "k": "case", "g": ["filing", "office"], "w": [0.76, 0.92], "h": [0.70, 1.02], "d": [0.44, 0.48], "lay": "d/d", "style": ["office"], "lid": 0.0, "lb": 220, "rare": 0.6},
	{"id": "file_wood", "n": "wood filing cabinet", "k": "case", "g": ["filing"], "w": [0.42, 0.50], "h": [0.70, 0.78], "d": [0.45, 0.52], "lay": "d/d", "lb": 100},
	{"id": "file_rolling", "n": "rolling file drawers", "k": "case", "g": ["officefloor"], "w": [0.36, 0.42], "h": [0.54, 0.62], "d": [0.46, 0.52], "lay": "2:d/2:d/3:d", "feet": "caster", "lb": 65},
	{"id": "printer_stand", "n": "printer stand", "k": "case", "g": ["officefloor", "office"], "w": [0.55, 0.70], "h": [0.60, 0.72], "d": [0.42, 0.50], "lay": "2:o/3:C", "levels": 1, "fill": ["paperbacks", "box", ""], "lb": 90},
	{"id": "supply_cabinet", "n": "supply cabinet", "k": "case", "g": ["office", "garagecab"], "w": [0.76, 0.92], "h": [1.70, 1.92], "d": [0.42, 0.48], "lay": "C", "style": ["office"], "lid": 0.0, "lb": 350, "rare": 0.6},
	{"id": "safe_small", "n": "small safe", "k": "safe", "g": ["safe"], "w": [0.36, 0.46], "h": [0.36, 0.56], "d": [0.36, 0.44], "fin": ["black_steel", "grey_steel", "beige_steel"], "plain": true, "lb": 60},
	{"id": "safe_gun", "n": "gun safe", "k": "safe", "g": ["gunsafe"], "w": [0.52, 0.76], "h": [1.40, 1.62], "d": [0.46, 0.56], "fin": ["black_steel", "green_steel", "gloss_grey"], "plain": true, "lb": 400},

	# ---------------------------------------------------------------- garage and shed
	{"id": "steel_shelves", "n": "steel shelves", "k": "rack", "g": ["shelving"], "w": [0.90, 1.25], "h": [1.75, 1.95], "d": [0.42, 0.50], "levels": 5, "cross": true, "fin": ["grey_steel", "black_steel", "beige_steel", "rusty_steel", "galvanized"], "shelf": "chipboard", "lb": 800, "plain": true},
	{"id": "steel_shelves_small", "n": "small steel shelves", "k": "rack", "g": ["shelving", "laundry"], "w": [0.72, 0.92], "h": [1.40, 1.55], "d": [0.30, 0.38], "levels": 4, "cross": true, "fin": ["grey_steel", "black_steel", "beige_steel"], "lb": 350, "plain": true},
	{"id": "wide_shelving", "n": "heavy-duty shelving", "k": "rack", "g": ["shelving"], "w": [1.50, 1.95], "h": [1.80, 2.00], "d": [0.50, 0.62], "levels": 4, "post": "beam", "thick": 0.05, "fin": ["orange", "blue_steel", "grey_steel"], "shelf": "chipboard", "lb": 1500, "plain": true, "rare": 0.6},
	{"id": "plastic_shelves", "n": "plastic shelves", "k": "rack", "g": ["shelving", "laundry", "shed"], "w": [0.76, 0.95], "h": [1.40, 1.85], "d": [0.38, 0.46], "levels": 5, "post": "round", "thick": 0.045, "fin": ["grey_plastic", "black_plastic", "white_plastic"], "lb": 300, "plain": true},
	{"id": "lumber_shelves", "n": "homemade shelves", "k": "rack", "g": ["shelving", "shed"], "w": [1.30, 2.10], "h": [1.70, 1.95], "d": [0.42, 0.60], "levels": 4, "post": "beam", "thick": 0.04, "fin": ["raw_pine", "old_pine"], "shelf": "chipboard", "lb": 700, "plain": true},
	{"id": "wire_rack", "n": "wire shelving", "k": "rack", "g": ["shelving", "pantry", "kitchenrack", "laundry"], "w": [0.90, 1.22], "h": [1.65, 1.85], "d": [0.36, 0.46], "levels": 5, "post": "round", "thick": 0.03, "wheels": true, "fin": ["stainless", "black_steel"], "wire": true, "plain": true, "lb": 500, "rare": 0.7},
	{"id": "workbench", "n": "workbench", "k": "desk", "g": ["workbench"], "w": [1.50, 2.20], "h": [0.88, 0.94], "d": [0.60, 0.72], "thick": 0.07, "heavy": true, "under": true, "pegs": true, "vise": true, "style": ["shop"], "fin": ["raw_pine", "old_pine", "stained_pine"], "plain": true, "lb": 350, "solid_h": 0.92},
	{"id": "workbench_drawers", "n": "workbench with drawers", "k": "desk", "g": ["workbench"], "w": [1.50, 2.10], "h": [0.88, 0.94], "d": [0.60, 0.70], "thick": 0.05, "left": "d/d/d/d", "ped": 0.55, "under": true, "pegs": true, "vise": true, "style": ["tools", "shop"], "plain": true, "lb": 450, "solid_h": 0.92},
	{"id": "workbench_steel", "n": "steel workbench", "k": "desk", "g": ["workbench"], "w": [1.40, 1.85], "h": [0.86, 0.92], "d": [0.58, 0.68], "thick": 0.05, "left": "d/d/d", "right": "c", "ped": 0.46, "pegs": true, "style": ["tools"], "lb": 500, "solid_h": 0.92},
	{"id": "tool_chest", "n": "rolling tool chest", "k": "case", "g": ["toolchest"], "w": [0.62, 1.05], "h": [0.84, 1.02], "d": [0.42, 0.52], "lay": "d/d/d/2:d/2:d", "style": ["tools"], "feet": "caster", "lid": 0.03, "lb": 400},
	{"id": "tool_tower", "n": "tool chest and cabinet", "k": "case", "g": ["toolchest"], "w": [0.66, 0.92], "h": [1.35, 1.58], "d": [0.44, 0.52], "lay": "d/d/2:d/2:d", "style": ["tools"], "feet": "caster", "up": {"split": 0.58, "d": 0.88, "lay": "ddd/d/d/2:d"}, "parts": ["bottom cabinet", "top chest"], "share": 0.6, "lb": 600},
	{"id": "tool_bench", "n": "wide tool cabinet", "k": "case", "g": ["toolchest", "workbench"], "w": [1.30, 1.65], "h": [0.90, 0.98], "d": [0.48, 0.60], "lay": "(d/d/d/2:d)2(d/d/2:d/2:d)", "style": ["tools"], "feet": "caster", "lid": 0.04, "lb": 900, "rare": 0.5},
	{"id": "parts_drawers", "n": "parts drawers", "k": "case", "g": ["garagehang"], "w": [0.38, 0.50], "h": [0.38, 0.55], "d": [0.15, 0.18], "lay": "dddd/dddd/dddd/dddd/dddd/dddd", "fin": ["blue_plastic", "grey_plastic", "black_plastic"], "fronts": ["clear_plastic"], "door": "lip", "pull": "cut", "style": ["plastic"], "hang": 1.25, "lid": 0.0, "lb": 25},
	{"id": "garage_wall", "n": "garage wall cabinet", "k": "case", "g": ["garagehang"], "w": [0.70, 1.00], "h": [0.62, 0.75], "d": [0.30, 0.36], "lay": "C", "style": ["tools", "shop"], "hang": 1.40, "lid": 0.0, "lb": 100},
	{"id": "garage_tall", "n": "garage cabinet", "k": "case", "g": ["garagecab"], "w": [0.76, 1.00], "h": [1.75, 2.00], "d": [0.46, 0.60], "lay": "C", "style": ["tools", "shop", "plastic"], "lb": 500},
	{"id": "locker_1", "n": "metal locker", "k": "case", "g": ["garagecab", "slim"], "w": [0.31, 0.40], "h": [1.75, 1.90], "d": [0.38, 0.48], "lay": "c", "every": 0.8, "style": ["office"], "lid": 0.0, "door": "flat", "lb": 90},
	{"id": "locker_3", "n": "triple locker", "k": "case", "g": ["garagecab", "kidshelf"], "w": [0.92, 1.05], "h": [1.65, 1.90], "d": [0.38, 0.46], "lay": "ccc", "every": 0.8, "fin": ["blue_steel", "green_steel", "grey_steel", "red_steel", "yellow_steel"], "style": ["office"], "lid": 0.0, "lb": 240, "rare": 0.6},
	{"id": "paint_cabinet", "n": "flammables cabinet", "k": "case", "g": ["garagecab"], "w": [0.60, 0.86], "h": [1.10, 1.62], "d": [0.42, 0.48], "lay": "C", "fin": ["yellow_steel"], "style": ["office"], "lid": 0.0, "plain": true, "lb": 350, "rare": 0.35},
	{"id": "toolbox", "n": "toolbox", "k": "chest", "g": ["garagefloor", "benchtop", "shed"], "w": [0.42, 0.56], "h": [0.22, 0.28], "d": [0.20, 0.25], "lid": 0.07, "top": "dome", "fin": ["red_steel", "black_steel", "yellow_plastic", "blue_steel", "grey_plastic"], "lb": 50},
	{"id": "gen_small", "n": "small generator", "k": "genset", "g": ["generator"], "w": [0.51, 0.51], "h": [0.43, 0.43], "d": [0.29, 0.29], "case": true, "heft": 47.0, "fin": ["red_steel", "red_steel", "blue_steel", "yellow_steel"], "plain": true, "rare": 0.7},
	{"id": "gen_mid", "n": "generator", "k": "genset", "g": ["generator"], "w": [0.68, 0.68], "h": [0.55, 0.55], "d": [0.52, 0.52], "heft": 105.0, "fin": ["yellow_steel", "red_steel", "blue_steel", "orange_steel"], "plain": true},
	{"id": "gen_big", "n": "big generator", "k": "genset", "g": ["generator"], "w": [0.82, 0.82], "h": [0.74, 0.74], "d": [0.68, 0.68], "wheels": true, "heft": 190.0, "fin": ["yellow_steel", "blue_steel", "black_steel", "orange_steel"], "plain": true, "rare": 0.5},
	{"id": "tackle_box", "n": "tackle box", "k": "chest", "g": ["garagefloor", "shed"], "w": [0.36, 0.44], "h": [0.20, 0.25], "d": [0.20, 0.24], "r": 0.012, "lid": 0.08, "top": "soft", "fin": ["green_plastic", "beige_plastic", "blue_plastic", "teal_plastic"], "lb": 20},
	{"id": "ammo_can", "n": "ammo can", "k": "chest", "g": ["garagefloor", "gunfloor"], "w": [0.28, 0.30], "h": [0.18, 0.20], "d": [0.15, 0.17], "lid": 0.025, "fin": ["green_steel"], "plain": true, "lb": 40, "rare": 0.5},
	{"id": "cooler", "n": "cooler", "k": "chest", "g": ["garagefloor", "shed", "cooler"], "w": [0.55, 0.80], "h": [0.36, 0.44], "d": [0.34, 0.42], "r": 0.025, "lid": 0.07, "top": "soft", "handles": true, "fin": ["red_plastic", "blue_plastic", "teal_plastic", "beige_plastic", "grey_plastic"], "white_lid": true, "lb": 70},
	{"id": "deck_box", "n": "deck box", "k": "chest", "g": ["garagefloor", "shed"], "w": [1.10, 1.40], "h": [0.52, 0.62], "d": [0.52, 0.62], "face": "ribs", "lid": 0.07, "top": "soft", "latch": false, "fin": ["beige_plastic", "grey_plastic", "black_plastic"], "lb": 250, "rare": 0.6},
	{"id": "slat_box", "n": "wooden storage box", "k": "chest", "g": ["garagefloor", "shed", "logs"], "w": [0.80, 1.20], "h": [0.45, 0.60], "d": [0.48, 0.58], "face": "slats", "fin": ["raw_pine", "old_pine", "barnwood", "amber_pine"], "lb": 180},
	{"id": "bucket", "n": "5-gallon bucket", "k": "bin", "g": ["garagefloor", "shed"], "w": [0.30, 0.31], "h": [0.36, 0.38], "d": [0.30, 0.31], "bail": true, "profile": [[0.88, 0.0], [1.0, 1.0]], "fin": ["orange_plastic", "white_plastic", "black_plastic", "blue_plastic"], "lb": 50},
	{"id": "barrel", "n": "barrel", "k": "bin", "g": ["garagefloor", "shed"], "w": [0.52, 0.60], "h": [0.80, 0.92], "d": [0.52, 0.60], "lid_kind": "flat", "profile": [[0.90, 0.0], [0.90, 0.06], [0.96, 0.33], [1.0, 0.35], [0.96, 0.37], [0.96, 0.64], [1.0, 0.66], [0.96, 0.68], [0.90, 1.0]], "fin": ["blue_plastic", "rusty_steel", "green_steel", "old_oak"], "lb": 400, "rare": 0.5},
	{"id": "sports_bin", "n": "sports bin", "k": "bin", "g": ["garagefloor", "kidfloor"], "w": [0.55, 0.75], "h": [0.62, 0.80], "d": [0.45, 0.55], "square": 6.0, "wire": true, "profile": [[1.0, 0.0], [1.0, 1.0]], "fin": ["black_steel", "blue_steel"], "plain": true, "lb": 90, "rare": 0.6},
	{"id": "potting_bench", "n": "potting bench", "k": "desk", "g": ["workbench", "shed"], "w": [1.05, 1.35], "h": [0.88, 0.94], "d": [0.50, 0.58], "heavy": true, "under": true, "mid": "dd", "up": {"h": 0.55, "gap": 0.32, "d": 0.38, "lay": "o"}, "levels": 1, "fill": ["vase", "box", "vase", ""], "fin": ["amber_pine", "old_pine", "raw_pine", "forest"], "style": ["rustic"], "lb": 200, "rare": 0.7},
	{"id": "water_heater", "n": "water heater", "k": "boiler", "g": ["boiler"], "w": [0.48, 0.56], "h": [1.35, 1.60], "d": [0.48, 0.56], "fin": ["white_steel", "beige_steel", "grey_steel"]},

	# ---------------------------------------------------------------- seats: things get lost between cushions
	{"id": "sofa_3", "n": "couch", "k": "sofa", "seats": 3, "g": ["sofa"], "w": [1.95, 2.25], "h": [0.80, 0.94], "d": [0.86, 0.98], "cushions": true, "lb": 15},
	{"id": "sofa_2", "n": "loveseat", "k": "sofa", "seats": 2, "g": ["loveseat"], "w": [1.40, 1.65], "h": [0.80, 0.94], "d": [0.84, 0.95], "cushions": true, "lb": 10},
	{"id": "armchair", "n": "armchair", "k": "sofa", "seats": 1, "g": ["armchair"], "w": [0.78, 0.98], "h": [0.80, 0.98], "d": [0.80, 0.92], "cushions": true, "lb": 5},
	{"id": "recliner", "n": "recliner", "k": "sofa", "seats": 1, "reclines": true, "g": ["armchair"], "w": [0.86, 1.00], "h": [0.98, 1.08], "d": [0.88, 0.98], "cushions": true, "arm": "wide", "lb": 5},
	{"id": "chair", "n": "chair", "k": "chair", "g": ["chair"], "w": [0.42, 0.46], "h": [0.86, 1.02], "d": [0.42, 0.46], "solid_h": 0.46, "item": 12},
	{"id": "office_chair", "n": "office chair", "k": "office_chair", "g": ["officechair"], "w": [0.58, 0.66], "h": [0.95, 1.15], "d": [0.58, 0.66], "solid_h": 0.5, "item": 30},

	# ---------------------------------------------------------------- beds
	{"id": "bed_queen", "n": "queen bed", "k": "bed", "g": ["bed"], "w": [1.56, 1.66], "h": [0.95, 1.30], "d": [2.08, 2.16], "solid_h": 0.55},
	{"id": "bed_king", "n": "king bed", "k": "bed", "g": ["bigbed"], "w": [1.93, 2.02], "h": [1.00, 1.35], "d": [2.08, 2.16], "solid_h": 0.55},
	{"id": "bed_twin", "n": "twin bed", "k": "bed", "g": ["smallbed"], "w": [0.99, 1.06], "h": [0.85, 1.15], "d": [1.98, 2.06], "solid_h": 0.55},
	{"id": "mattress", "n": "mattress", "k": "loose_mattress", "g": ["mattress"], "w": [0.95, 1.98], "h": [0.20, 0.24], "d": [1.88, 2.04], "plain": true},      # (off a bed: Placer)
	{"id": "bed_queen_drawers", "n": "queen storage bed", "k": "bed", "g": ["bed"], "w": [1.58, 1.66], "h": [0.95, 1.20], "d": [2.08, 2.14], "drawers": true, "solid_h": 0.55, "lb": 200, "rare": 0.5},
	{"id": "bed_twin_drawers", "n": "twin storage bed", "k": "bed", "g": ["smallbed"], "w": [1.00, 1.06], "h": [0.90, 1.10], "d": [1.98, 2.04], "drawers": true, "solid_h": 0.55, "lb": 130, "rare": 0.6},
	{"id": "bed_shelves", "n": "bookcase bed", "k": "bed", "g": ["bed"], "w": [1.58, 1.66], "h": [1.00, 1.15], "d": [2.24, 2.32], "shelves": "ooo", "levels": 2, "fill": ["paperbacks", "books", "vase", ""], "solid_h": 0.55, "lb": 90, "rare": 0.5},
	{"id": "bed_twin_shelves", "n": "twin bookcase bed", "k": "bed", "g": ["smallbed"], "w": [1.00, 1.06], "h": [0.95, 1.10], "d": [2.14, 2.22], "shelves": "oo", "levels": 2, "fill": ["paperbacks", "box", ""], "solid_h": 0.55, "lb": 60, "rare": 0.6},

	# ---------------------------------------------------------------- tables
	{"id": "dining_4", "n": "dining table", "k": "table", "g": ["dining"], "w": [1.10, 1.35], "h": [0.74, 0.77], "d": [0.76, 0.90]},
	{"id": "dining_6", "n": "long dining table", "k": "table", "g": ["bigdining"], "w": [1.60, 1.95], "h": [0.74, 0.77], "d": [0.88, 1.00]},
	{"id": "dining_round", "n": "round dining table", "k": "table", "g": ["dining"], "w": [0.98, 1.20], "h": [0.74, 0.77], "d": [0.98, 1.20], "round": true, "pedestal": true},
	{"id": "dining_drawer", "n": "farm table with drawer", "k": "table", "g": ["dining"], "w": [1.10, 1.35], "h": [0.75, 0.78], "d": [0.74, 0.86], "lay": "d", "lb": 25, "rare": 0.6},
	{"id": "vanity_table", "n": "vanity table", "k": "desk", "g": ["vanitytable"], "w": [0.92, 1.15], "h": [0.74, 0.78], "d": [0.42, 0.50], "left": "d/d/d", "right": "d/d/d", "ped": 0.26, "mid": "d", "mirror": 0.70, "lb": 50},

	# ---------------------------------------------------------------- for the eye
	{"id": "tv_flat", "n": "TV", "k": "tv", "g": ["screen"], "w": [0.95, 1.35], "h": [0.62, 0.82], "d": [0.20, 0.24], "on": true, "item": 28},
	{"id": "tv_tube", "n": "old TV", "k": "tv", "tube": true, "g": ["screen"], "w": [0.62, 0.78], "h": [0.50, 0.60], "d": [0.40, 0.44], "fin": ["black_plastic", "grey_plastic", "stained_pine", "dark_walnut"], "on": true, "rare": 0.4, "item": 45},
	{"id": "computer", "n": "computer", "k": "computer", "g": ["pc"], "w": [0.52, 0.62], "h": [0.42, 0.50], "d": [0.44, 0.46], "on": true, "item": 30},
	{"id": "table_lamp", "n": "table lamp", "k": "lamp", "g": ["lamp"], "w": [0.26, 0.36], "h": [0.44, 0.62], "d": [0.26, 0.36], "on": true, "item": 6},
	{"id": "floor_lamp", "n": "floor lamp", "k": "lamp", "g": ["floorlamp"], "w": [0.36, 0.44], "h": [1.45, 1.70], "d": [0.36, 0.44], "bump": false, "item": 12},
	{"id": "plant_big", "n": "potted plant", "k": "plant", "g": ["plant"], "w": [0.45, 0.70], "h": [0.85, 1.55], "d": [0.45, 0.70], "bump": false, "item": 35},
	{"id": "plant_small", "n": "house plant", "k": "plant", "g": ["tabletop"], "w": [0.20, 0.32], "h": [0.24, 0.42], "d": [0.20, 0.32], "on": true, "item": 5},
	{"id": "picture_wide", "n": "picture", "k": "picture", "type": "print", "g": ["picture"], "w": [0.55, 0.95], "h": [0.42, 0.65], "d": [0.03, 0.03], "hang": 1.38, "item": 9},
	{"id": "picture_tall", "n": "picture", "k": "picture", "type": "print", "g": ["picture"], "w": [0.34, 0.52], "h": [0.46, 0.72], "d": [0.03, 0.03], "hang": 1.34, "item": 6},
	{"id": "picture_small", "n": "picture", "k": "picture", "type": "print", "g": ["picture"], "w": [0.24, 0.32], "h": [0.24, 0.36], "d": [0.03, 0.03], "hang": 1.48, "item": 2},
	{"id": "picture_kids", "n": "picture", "k": "picture", "type": "print", "kids": true, "g": ["kidpicture"], "w": [0.30, 0.55], "h": [0.30, 0.50], "d": [0.03, 0.03], "hang": 1.30, "item": 3},
	{"id": "mirror", "n": "mirror", "k": "picture", "type": "mirror", "g": ["mirror"], "w": [0.45, 0.70], "h": [0.62, 0.95], "d": [0.03, 0.03], "hang": 1.18, "item": 14},
	{"id": "clock", "n": "wall clock", "k": "picture", "type": "clock", "g": ["wallclock"], "w": [0.26, 0.36], "h": [0.26, 0.36], "d": [0.04, 0.04], "hang": 1.72, "item": 2},
	{"id": "rug_big", "n": "rug", "k": "rug", "g": ["rug"], "w": [1.80, 2.60], "h": [0.02, 0.02], "d": [1.40, 1.90], "bump": false, "shade": false, "item": 30},
	{"id": "rug_small", "n": "mat", "k": "rug", "g": ["mat"], "w": [0.60, 0.95], "h": [0.02, 0.02], "d": [0.42, 0.60], "bump": false, "shade": false, "item": 4},
]

static var _by_id := _index()
static var _groups := _group()

const K = preload("res://scripts/skins.gd")
const St = preload("res://scripts/furniture_styles.gd")


## Every design there is: for homes (here), for offices, for McFatface, All-Mart, Weijer, Speedball, Clown Bitch, Taco Shell, Burger Queen, the mechanics, the weed shops, the gun stores and the pawn shops, for basements, for bunkers, malls, the police, the State Capitol, schools, hotels, fire stations and military bases.
static func all() -> Array:
	return DESIGNS + FurnitureOffice.DESIGNS + FurnitureMcFatface.DESIGNS + FurnitureAllMart.DESIGNS + FurnitureWeijer.DESIGNS + FurnitureSpeedball.DESIGNS + FurnitureClown.DESIGNS + FurnitureTaco.DESIGNS + FurnitureQueen.DESIGNS + FurnitureHospital.DESIGNS + FurnitureVulvalean.DESIGNS + FurnitureWeed.DESIGNS + FurnitureCellar.DESIGNS + FurnitureBunker.DESIGNS + FurnitureMall.DESIGNS + FurnitureGunPawn.DESIGNS + FurnitureCapitol.DESIGNS + FurnitureJustice.DESIGNS + FurnitureStadium.DESIGNS + FurnitureSchool.DESIGNS + FurnitureHotel.DESIGNS + FurnitureFire.DESIGNS + FurnitureMilitary.DESIGNS + FurnitureGear.DESIGNS + FurnitureAirport.DESIGNS + FurnitureDealer.DESIGNS + FurnitureStorage.DESIGNS + FurnitureOddities.DESIGNS


static func _index() -> Dictionary:
	var out := {}
	for d: Dictionary in all():
		out[d.id] = d
	return out


static func _group() -> Dictionary:
	var out := {}
	for d: Dictionary in all():
		for g: String in d.g:
			if not out.has(g):
				out[g] = []
			out[g].append(d)
	return out


## The styles a design is made for.
static func styles(d: Dictionary) -> Array:
	if not String(d.id).begins_with("o_"):
		return St.HOUSEHOLDS
	var out := []
	for style: String in St.OFFICES:
		if not style in out:
			out.append(style)
	return out


static func design(id: String) -> Dictionary:
	return _by_id[id]


static func has(id: String) -> bool:
	return _by_id.has(id)


static func in_group(g: String) -> Array:
	return _groups[g]


## One of the designs in a group, at most `most_w` wide if that can be had. {} if none fits.
## styles: designs that only exist in others are rarely taken.
static func choose(rng: RandomNumberGenerator, g: String, most_w := INF, styles: Array = []) -> Dictionary:
	var total := 0.0
	var fit := []
	var odds := []
	for d: Dictionary in _groups[g]:
		if float(d.w[0]) <= most_w:
			var chance: float = d.get("rare", 1.0)
			if not styles.is_empty() and d.has("style") and not (d.style as Array).any(func(o): return o in styles):
				chance *= 0.04
			fit.append(d)
			odds.append(chance)
			total += chance
	var x := rng.randf() * total
	for n in fit.size():
		var d: Dictionary = fit[n]
		x -= float(odds[n])
		if x <= 0.0:
			return d
	return fit.back() if not fit.is_empty() else {}


static func size(rng: RandomNumberGenerator, d: Dictionary, most_w := INF) -> Vector3:
	var a := rng.randf()
	var w := snappedf(lerpf(d.w[0], d.w[1], a), 0.01)
	return Vector3(minf(w, maxf(most_w, d.w[0])), snappedf(lerpf(d.h[0], d.h[1], rng.randf()), 0.01), snappedf(lerpf(d.d[0], d.d[1], rng.randf()), 0.01))


## How much a piece (or `share` of it) holds: always the same for the same design and size.
static func pounds(d: Dictionary, s: Vector3, share := 1.0) -> int:
	var mid := (float(d.w[0]) + float(d.w[1])) * (float(d.h[0]) + float(d.h[1])) * (float(d.d[0]) + float(d.d[1])) / 8.0
	var lb := float(d.lb) * share * s.x * s.y * s.z / mid
	return maxi(1, roundi(lb)) if lb < 20.0 else roundi(lb / 5.0) * 5


# ------------------------------------------------------------------ moving it

## Pounds of a piece with nothing in it for each square meter of its six sides, by builder. Wood and steel cases are LB_CASE.
const LB_CASE := 27.0
const LB := {"bed": 14.0, "ho_bed": 14.0, "loose_mattress": 7.5, "sofa": 13.0, "wd_couch": 13.0, "table": 12.0, "desk": 17.0, "workdesk": 20.0, "bin": 5.0, "tote": 4.5, "carton": 5.0,
	"crate": 9.0, "rack": 14.0, "chest": 18.0, "wall_shelf": 9.0, "fridge": 36.0, "stove": 38.0, "washer": 40.0, "dishwasher": 30.0, "oven_box": 25.0, "safe": 160.0,
	"filebox": 12.0, "wheelie": 7.0, "suitcase": 7.0, "briefcase": 5.0, "garment_rack": 5.0, "hall_tree": 14.0, "bunk_bed": 11.0, "sc_cot": 6.0, "camp_bench": 8.0,
	"meeting_table": 16.0, "pool": 75.0, "pingpong": 15.0, "foosball": 24.0, "piano": 80.0, "weights": 24.0, "treadmill": 45.0, "generator": 50.0, "keg": 60.0,
	"mf_table": 14.0, "office_cart": 9.0, "vending": 65.0, "server_rack": 50.0, "copier": 40.0, "vv_toolbox": 45.0, "gun_rack": 12.0, "litrack": 10.0, "tall_clock": 18.0,
	"wine": 12.0, "canning": 12.0, "hp_bed": 26.0, "hp_gurney": 18.0, "pd_bunk": 20.0, "fs_bunk": 15.0, "mb_bunk": 22.0, "mb_rack": 16.0, "mb_cot": 6.0, "mb_big": 60.0, "mb_jet": 220.0, "mb_bombs": 200.0, "mb_buoy": 160.0, "mb_stand": 25.0, "fs_table": 16.0, "fs_recliner": 16.0, "fs_dogbed": 4.0, "fs_foam": 30.0, "fs_cones": 5.0, "fs_fill": 40.0, "fs_extractor": 60.0, "sc_desk": 9.0, "sc_matstack": 7.0, "am_shelf": 16.0, "jars": 6.0}
## What is a part of the building, or bolted to it.
const FIXED := ["tub", "tub_sink", "toilet", "pedestal_sink", "boiler", "furnace", "octopus", "big_boiler", "softener", "pressure", "breakers", "sump", "hood", "worktop",
	"partition", "vv_twopost", "vv_fourpost", "vv_inground", "vv_scissor", "vv_frame", "vv_car", "vv_jacked", "vv_blocks", "vv_wreck", "vv_masked", "vv_boothlight", "vv_boothfilter",
	"vv_heater", "hp_platform", "hp_headwall", "hp_curtain", "hp_sink", "hp_scrubsink", "hp_grabbar", "hp_orlight", "hp_ct", "hp_mri", "hp_linac", "hp_xray", "hp_tube",
	"hp_pool2", "hp_hyper", "hp_whirlpool", "sc_court", "sc_hoop", "sc_bleachers", "sc_bleachershut", "sc_scoreboard", "sc_wallmats", "sc_volley", "sc_cage", "sc_seats", "sc_stage",
	"sc_pool", "sc_fountain", "sc_shower", "sc_fumehood", "sc_mopsink", "sc_swing", "sc_labwall", "sc_sinkcab", "sc_riser", "pd_combi", "pd_shower", "pd_oneway", "pd_wallscreens",
	"pd_hoop", "pd_bleachers", "pd_visitbooth", "pd_booth", "pd_mats", "mf_sink3", "mf_handsink", "mf_stall", "mf_urinal", "mf_washstand", "mf_hood", "mf_play", "mf_menu", "mf_name",
	"mf_drivetill", "mf_chute", "ml_fountain", "ml_carousel", "bq_stall", "bq_washstand", "bq_stage", "bq_carpet", "cb_stage", "sb_pump", "sb_air", "cp_dais", "sc_name", "vv_name",
	"wd_name", "gp_sign", "dl_counter", "dl_partscounter", "dl_rims", "dl_name", "dl_emblem", "dl_mascot", "ho_pool", "ho_tub", "ho_slide", "ho_bar", "ho_counter", "ho_countersmall", "ho_cage", "ho_name", "ho_fire", "ho_buffet", "ho_ptac", "ho_rail", "fs_pole", "fs_fill", "fs_name", "mb_name", "mb_big", "mb_jet", "mb_sandtable", "ap_checkin", "ap_airline", "ap_board", "ap_boardstand", "ap_xray", "ap_scanner", "ap_gate", "ap_walkway", "ap_carousel", "ap_belt", "ap_sorter", "ap_rental", "ap_foodbar", "ap_name", "ap_way", "ap_fbo", "rug", "ladder", "stairs"]
const FIXED_GROUPS := ["sink", "vanity"]
const LONGEST := 2.75                ## nobody gets anything longer round a corner


## What a piece weighs with nothing in it.
static func heft(d: Dictionary, s: Vector3) -> float:
	if d.has("item"):
		return float(d.item)
	if d.has("pack"):
		return float(Items.info(d.pack).lb)          # (Gear: set up or folded, it weighs the same)
	if d.has("heft"):
		return float(d.heft)
	var high := minf(s.y, float(d.get("solid_h", s.y)))
	var sides := 2.0 * (s.x * high + s.x * s.z + s.z * high)
	return maxf(roundf(sides * float(LB.get(d.k, LB_CASE))), 1.0)


## Why nobody can carry it off, however strong they are, or "".
static func fixed(d: Dictionary, s: Vector3) -> String:
	if String(d.k) in FIXED or (d.g as Array).any(func(g): return g in FIXED_GROUPS):
		return "It is built in."
	if maxf(s.x, maxf(s.y, s.z)) > LONGEST:
		return "It is too big to move."
	return ""


## Is it something to sleep on?
static func sleeps(d: Dictionary) -> bool:
	return String(d.k) in ["bed", "loose_mattress", "bunk_bed", "hp_bed", "ho_bed", "sc_cot", "pd_bunk", "fs_bunk", "mb_bunk", "mb_rack", "mb_cot", "cg_bag", "cg_pad", "cg_cot", "cg_solo", "cg_dome", "cg_pup", "cg_tunnel", "cg_house", "cg_round", "cg_blind", "hp_recliner", "hp_gurney"] or (String(d.k) in ["sofa", "wd_couch"] and float(d.w[0]) >= 1.3) or bool(d.get("reclines", false))


## What to call it: "Honey oak 6-drawer dresser", "White freezer".
static func title(d: Dictionary, look: Dictionary, part := "") -> String:
	var n: String = d.n
	if part != "":
		n = part if d.get("rename", false) else "%s, %s" % [n, part]
	if d.get("plain", false) or look.is_empty() or String(look.title) == "":
		return n[0].to_upper() + n.substr(1)
	# Not "Gray steel steel cabinet".
	for word: String in ["steel ", "glass "]:
		if n.begins_with(word) and String(look.title).to_lower().ends_with(word.strip_edges()):
			n = n.trim_prefix(word)
	return "%s %s" % [look.title, n]


const APPLIANCES := ["app_white", "app_white", "stainless", "stainless", "app_black", "almond", "black_stainless"]
const OLD_APPLIANCES := ["turquoise", "app_pink", "app_cream", "app_red", "app_mint", "app_blue", "app_white", "avocado", "harvest", "coppertone", "almond"]


## The look of one piece: the household's style, or what this design always looks like.
## app: the household's appliance finish.
static func look(rng: RandomNumberGenerator, d: Dictionary, style: String, finish := "", app := "") -> Dictionary:
	if d.has("style"):
		var own: Array = d.style
		if not style in own:
			style = St.pick(rng, own)
			finish = ""
		elif rng.randf() < 0.3:
			finish = ""
	if d.has("fin"):
		finish = St.pick(rng, d.fin)
	elif String(d.k) in ["fridge", "stove", "dishwasher", "washer", "oven_box", "hood"] or d.has("app"):
		if d.has("app"):
			finish = St.pick(rng, d.app)
		elif d.get("retro", false):
			finish = St.pick(rng, OLD_APPLIANCES)
		else:
			finish = app if app != "" else String(St.pick(rng, APPLIANCES))
	var steel: bool = d.get("steel", false)
	if steel and not d.has("fin"):
		# Filing cabinets and the like: painted steel all over, plain doors.
		if finish == "" or not finish.ends_with("_steel"):
			finish = St.pick(rng, St.STYLES[style].get("steel", ["grey_steel", "beige_steel", "black_steel"]))
	var l := St.look(rng, style, finish)
	if d.has("fin") or steel:
		l.front = l.body
		l.top = l.body
	if String(d.id).begins_with("m_") or String(d.id).begins_with("a_") or String(d.id).begins_with("c_"):
		l["theme"] = rng.randi() % 4      # (McFatFurnish has the restaurant's own)
	if String(d.id).begins_with("v_"):
		l["shop"] = rng.randi() % 2       # (VulvaleanFurnish knows whose shop it is)
	if steel:
		l.door = "flat"
		l.crown = 0.0
		l.ov = 0.0
		l.metal = St.CHROME if rng.randf() < 0.6 else St.NICKEL
		l.feet = "plinth" if rng.randf() < 0.6 else "none"
		if not String(l.pull) in ["bar", "cup", "edge"]:
			l.pull = St.pick(rng, ["cup", "bar", "edge"])
	if d.has("fronts"):
		l.front = St.colour(St.pick(rng, d.fronts))
	if d.has("caps"):
		l.front = St.colour(St.pick(rng, d.caps))
	if d.get("ribbed", false) and rng.randf() < 0.8:
		l.body.a = K.RIBBED / 255.0
	if d.get("wire", false):
		l.body.a = K.MESH / 255.0
	if d.get("white_lid", false):
		l.top = St.colour("white_plastic")
	if d.get("stone", false):
		l.top = St.pick(rng, [Color(0.88, 0.87, 0.84, K.MARBLE / 255.0), Color(0.90, 0.90, 0.88, K.ENAMEL / 255.0), Color(0.42, 0.40, 0.39, K.GRANITE / 255.0), Color(0.78, 0.74, 0.68, K.TERRAZZO / 255.0)])
	var cloth := Color(St.pick(rng, FurnitureMaker.FABRIC_COLOURS), int(St.pick(rng, [K.CLOTH, K.TWEED, K.STRIPED, K.PLAID, K.FLOWERS, K.DAMASK, K.CORDUROY, K.VELVET, K.LEATHER, K.LEATHER_WORN, K.TUFTED])) / 255.0)
	if not l.has("cloth"):
		l.cloth = cloth                 # (an office's own is set by its style)
	elif d.get("cushions", false):
		cloth = l.cloth
	if d.get("cloth", false):
		cloth.a = float(St.pick(rng, [K.CLOTH, K.CLOTH, K.STRIPED, K.TWEED, K.PLAID, K.FLOWERS])) / 255.0
	if d.get("upholstered", false) or d.get("cloth", false):
		l.body = cloth
		l.up = false
	if d.get("leather", false):
		l.body = Color(St.pick(rng, [Color(0.45, 0.28, 0.17), Color(0.30, 0.19, 0.13), Color(0.60, 0.42, 0.26)]), K.LEATHER_WORN / 255.0)
	if d.get("cushions", false):
		l.arm = d.get("arm", St.pick(rng, ["block", "rolled", "slim", "wide", "none"] if style != "midcentury" else ["slim", "slim", "none"]))
		l.title = {K.LEATHER: "Leather", K.LEATHER_WORN: "Worn leather", K.VELVET: "Velvet", K.CORDUROY: "Corduroy", K.PLAID: "Plaid", K.FLOWERS: "Floral",
			K.STRIPED: "Striped", K.TWEED: "Tweed", K.DAMASK: "Damask", K.TUFTED: "Tufted"}.get(int(roundf(cloth.a * 255.0)), "Cloth")
	if d.get("upholstered", false):
		l.title = "Upholstered"
	if l.has("steel") and String(d.k) != "swivel" and int(roundf(l.cloth.a * 255.0)) == K.CHAIR_MESH:
		l.cloth.a = K.CLOTH / 255.0       # only office chairs have seats of net
	if String(d.k) in ["swivel", "guest_chair", "beam_seat", "partition"]:
		l.title = ""
	if String(d.k) in ["bed", "loose_mattress"]:
		l.head = St.pick(rng, {"industrial": ["metal"], "rustic": ["log", "slats"], "colonial": ["sleigh", "panel"], "victorian": ["panel", "metal"], "modern": ["soft", "panel"],
			"mission": ["slats"], "contemporary": ["soft", "panel"], "deco": ["soft", "panel"], "kids": ["panel", "slats", "metal"]}.get(style, ["panel", "slats", "soft", "metal", "sleigh"]))
		l.bedding = Color(St.pick(rng, FurnitureMaker.FABRIC_COLOURS), int(St.pick(rng, [K.QUILT, K.QUILT, K.CLOTH, K.PLAID, K.STRIPED, K.FLOWERS, K.DAMASK, K.KNIT])) / 255.0).lightened(0.10)
		l.sheet = Color(St.pick(rng, [Color(0.90, 0.90, 0.88), Color(0.84, 0.88, 0.92), Color(0.92, 0.88, 0.80), Color(0.80, 0.84, 0.80)]), K.CLOTH / 255.0)
	if String(d.k) == "chair":
		l.chair = St.pick(rng, {"midcentury": ["padded", "cross"], "modern": ["parson", "metal"], "industrial": ["metal"], "farmhouse": ["cross", "ladder", "windsor"], "fifties": ["metal"],
			"mission": ["slat"], "colonial": ["windsor", "ladder", "padded"], "contemporary": ["parson", "padded"]}.get(style, ["slat", "ladder", "windsor", "padded", "cross"]))
	return l
