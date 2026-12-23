class_name FurnitureStyles
extends RefCounted
## The look of furniture: finishes (a wood, a paint, a metal), and styles that say which
## finishes, doors, handles and feet go together. Every household gets a main style and a
## second one, so a home looks lived in but not random.

const K = preload("res://scripts/skins.gd")

## name -> [what to call it, texture, colour]
const FINISHES := {
	# woods
	"white_oak": ["White oak", K.OAK, Color(0.72, 0.60, 0.44)], "honey_oak": ["Honey oak", K.OAK, Color(0.70, 0.47, 0.25)],
	"golden_oak": ["Golden oak", K.OAK, Color(0.62, 0.41, 0.20)], "dark_oak": ["Dark oak", K.OAK, Color(0.36, 0.23, 0.14)],
	"fumed_oak": ["Fumed oak", K.OAK, Color(0.44, 0.31, 0.20)], "maple": ["Maple", K.MAPLE, Color(0.80, 0.66, 0.47)],
	"birch": ["Birch", K.MAPLE, Color(0.85, 0.75, 0.59)], "beech": ["Beech", K.MAPLE, Color(0.77, 0.58, 0.41)],
	"ash": ["Ash", K.OAK, Color(0.79, 0.70, 0.56)], "walnut": ["Walnut", K.WALNUT, Color(0.42, 0.28, 0.19)],
	"light_walnut": ["Light walnut", K.WALNUT, Color(0.56, 0.40, 0.27)], "dark_walnut": ["Dark walnut", K.WALNUT, Color(0.29, 0.19, 0.13)],
	"teak": ["Teak", K.WALNUT, Color(0.58, 0.37, 0.20)], "cherry": ["Cherry", K.CHERRY, Color(0.54, 0.28, 0.17)],
	"dark_cherry": ["Dark cherry", K.CHERRY, Color(0.38, 0.17, 0.12)], "mahogany": ["Mahogany", K.MAHOGANY, Color(0.42, 0.19, 0.12)],
	"red_mahogany": ["Red mahogany", K.MAHOGANY, Color(0.50, 0.21, 0.14)], "rosewood": ["Rosewood", K.MAHOGANY, Color(0.34, 0.16, 0.12)],
	"pine": ["Pine", K.PINE, Color(0.80, 0.63, 0.40)], "amber_pine": ["Amber pine", K.PINE, Color(0.74, 0.50, 0.26)],
	"stained_pine": ["Stained pine", K.PINE, Color(0.48, 0.31, 0.19)], "raw_pine": ["Bare pine", K.PINE, Color(0.84, 0.73, 0.55)],
	"driftwood": ["Driftwood gray", K.LIMED, Color(0.56, 0.53, 0.49)], "whitewash": ["Whitewashed", K.LIMED, Color(0.78, 0.75, 0.70)],
	"greige": ["Weathered gray", K.LIMED, Color(0.46, 0.42, 0.37)], "ebony": ["Ebonized", K.OAK, Color(0.15, 0.13, 0.12)],
	"espresso": ["Espresso", K.MAPLE, Color(0.22, 0.15, 0.12)], "burl": ["Burl walnut", K.BURL, Color(0.52, 0.33, 0.19)],
	"olive_burl": ["Burl ash", K.BURL, Color(0.66, 0.50, 0.30)], "old_oak": ["Old oak", K.OLD_WOOD, Color(0.50, 0.35, 0.21)],
	"old_pine": ["Old pine", K.OLD_WOOD, Color(0.66, 0.48, 0.29)], "barnwood": ["Barnwood", K.BARN, Color(0.50, 0.43, 0.36)],
	"dark_barnwood": ["Dark barnwood", K.BARN, Color(0.34, 0.26, 0.20)], "chipboard": ["Particle board", K.CHIPBOARD, Color(0.70, 0.57, 0.40)],
	"butcher": ["Butcher block", K.BUTCHER, Color(0.72, 0.54, 0.34)],
	# paints
	"white": ["White", K.PAINT, Color(0.90, 0.90, 0.88)], "antique": ["Antique white", K.PAINT, Color(0.86, 0.82, 0.73)],
	"cream": ["Cream", K.PAINT, Color(0.88, 0.83, 0.68)], "sage": ["Sage", K.PAINT, Color(0.57, 0.63, 0.52)],
	"navy": ["Navy", K.PAINT, Color(0.18, 0.25, 0.37)], "black": ["Black", K.PAINT, Color(0.13, 0.13, 0.14)],
	"charcoal": ["Charcoal", K.PAINT, Color(0.28, 0.29, 0.31)], "dove": ["Dove gray", K.PAINT, Color(0.66, 0.66, 0.65)],
	"duck_egg": ["Duck egg blue", K.PAINT, Color(0.61, 0.72, 0.70)], "powder": ["Powder blue", K.PAINT, Color(0.62, 0.73, 0.82)],
	"slate_blue": ["Slate blue", K.PAINT, Color(0.36, 0.45, 0.55)], "teal": ["Teal", K.PAINT, Color(0.17, 0.42, 0.43)],
	"mint": ["Mint", K.PAINT, Color(0.65, 0.82, 0.72)], "butter": ["Butter yellow", K.PAINT, Color(0.90, 0.80, 0.52)],
	"mustard": ["Mustard", K.PAINT, Color(0.77, 0.57, 0.20)], "barn_red": ["Barn red", K.PAINT, Color(0.50, 0.17, 0.14)],
	"red": ["Red", K.PAINT, Color(0.72, 0.15, 0.13)], "forest": ["Forest green", K.PAINT, Color(0.18, 0.31, 0.23)],
	"olive": ["Olive", K.PAINT, Color(0.40, 0.41, 0.25)], "blush": ["Blush pink", K.PAINT, Color(0.85, 0.68, 0.66)],
	"coral": ["Coral", K.PAINT, Color(0.84, 0.46, 0.38)], "lavender": ["Lavender", K.PAINT, Color(0.68, 0.62, 0.77)],
	"chocolate": ["Chocolate", K.PAINT, Color(0.30, 0.20, 0.16)], "orange": ["Orange", K.PAINT, Color(0.85, 0.43, 0.15)],
	"sky": ["Sky blue", K.PAINT, Color(0.40, 0.62, 0.80)], "lime": ["Lime", K.PAINT, Color(0.60, 0.72, 0.28)],
	# laminates and plastics
	"white_lam": ["White laminate", K.PLASTIC, Color(0.89, 0.89, 0.88)], "black_lam": ["Black laminate", K.PLASTIC, Color(0.12, 0.12, 0.13)],
	"grey_lam": ["Gray laminate", K.PLASTIC, Color(0.52, 0.53, 0.54)], "beech_lam": ["Beech laminate", K.MAPLE, Color(0.79, 0.62, 0.44)],
	"oak_lam": ["Oak laminate", K.OAK, Color(0.66, 0.50, 0.33)], "gloss_white": ["Gloss white", K.ENAMEL, Color(0.92, 0.92, 0.92)],
	"gloss_grey": ["Gloss gray", K.ENAMEL, Color(0.42, 0.43, 0.45)], "gloss_red": ["Gloss red", K.ENAMEL, Color(0.62, 0.10, 0.10)],
	"clear_plastic": ["Clear plastic", K.PLASTIC, Color(0.74, 0.79, 0.81)], "white_plastic": ["White plastic", K.PEBBLED, Color(0.88, 0.88, 0.86)],
	"grey_plastic": ["Gray plastic", K.PEBBLED, Color(0.42, 0.44, 0.46)], "black_plastic": ["Black plastic", K.PEBBLED, Color(0.15, 0.15, 0.16)],
	"blue_plastic": ["Blue plastic", K.PEBBLED, Color(0.18, 0.33, 0.56)], "red_plastic": ["Red plastic", K.PEBBLED, Color(0.68, 0.15, 0.13)],
	"green_plastic": ["Green plastic", K.PEBBLED, Color(0.18, 0.36, 0.24)], "beige_plastic": ["Beige plastic", K.PEBBLED, Color(0.76, 0.70, 0.59)],
	"orange_plastic": ["Orange plastic", K.PEBBLED, Color(0.88, 0.42, 0.12)], "purple_plastic": ["Purple plastic", K.PEBBLED, Color(0.42, 0.28, 0.56)],
	"teal_plastic": ["Teal plastic", K.PEBBLED, Color(0.16, 0.50, 0.52)], "yellow_plastic": ["Yellow plastic", K.PEBBLED, Color(0.90, 0.74, 0.20)],
	"pink_plastic": ["Pink plastic", K.PEBBLED, Color(0.86, 0.50, 0.60)],
	# metals
	"steel": ["Steel", K.STEEL, Color(0.60, 0.62, 0.64)], "grey_steel": ["Gray steel", K.STEEL, Color(0.45, 0.47, 0.48)],
	"beige_steel": ["Tan steel", K.STEEL, Color(0.67, 0.61, 0.50)], "black_steel": ["Black steel", K.STEEL, Color(0.14, 0.14, 0.15)],
	"green_steel": ["Army green steel", K.STEEL, Color(0.31, 0.36, 0.25)], "blue_steel": ["Blue steel", K.STEEL, Color(0.20, 0.32, 0.50)],
	"red_steel": ["Red steel", K.ENAMEL, Color(0.66, 0.10, 0.09)], "yellow_steel": ["Yellow steel", K.ENAMEL, Color(0.88, 0.67, 0.12)],
	"stainless": ["Stainless steel", K.BRUSHED, Color(0.68, 0.69, 0.70)], "black_stainless": ["Black stainless", K.BRUSHED, Color(0.24, 0.24, 0.26)],
	"galvanized": ["Galvanized", K.GALVANIZED, Color(0.62, 0.65, 0.67)], "rusty_steel": ["Rusty", K.RUSTY, Color(0.46, 0.45, 0.42)],
	"copper": ["Copper", K.HAMMERED, Color(0.66, 0.37, 0.24)], "brass": ["Brass", K.BRUSHED, Color(0.70, 0.54, 0.27)],
	"white_steel": ["White metal", K.ENAMEL, Color(0.88, 0.88, 0.87)],
	# weaves
	"rattan": ["Rattan", K.RATTAN, Color(0.74, 0.57, 0.36)], "dark_rattan": ["Dark rattan", K.RATTAN, Color(0.40, 0.27, 0.18)],
	"white_wicker": ["White wicker", K.WICKER, Color(0.86, 0.85, 0.81)], "wicker": ["Wicker", K.WICKER, Color(0.69, 0.52, 0.32)],
	"grey_wicker": ["Gray wicker", K.WICKER, Color(0.52, 0.50, 0.47)], "bamboo": ["Bamboo", K.BAMBOO, Color(0.78, 0.62, 0.36)],
	# appliances
	"almond": ["Almond", K.ENAMEL, Color(0.84, 0.78, 0.65)], "app_white": ["White", K.ENAMEL, Color(0.90, 0.90, 0.90)],
	"app_black": ["Black", K.ENAMEL, Color(0.10, 0.10, 0.11)], "avocado": ["Avocado green", K.ENAMEL, Color(0.44, 0.48, 0.24)],
	"harvest": ["Harvest gold", K.ENAMEL, Color(0.78, 0.58, 0.24)], "coppertone": ["Coppertone", K.ENAMEL, Color(0.42, 0.24, 0.16)],
	"turquoise": ["Turquoise", K.ENAMEL, Color(0.42, 0.72, 0.70)], "app_pink": ["Pink", K.ENAMEL, Color(0.87, 0.62, 0.64)],
	"app_red": ["Red", K.ENAMEL, Color(0.68, 0.09, 0.09)], "app_cream": ["Cream", K.ENAMEL, Color(0.90, 0.85, 0.70)],
	"app_blue": ["Pale blue", K.ENAMEL, Color(0.58, 0.72, 0.82)], "app_mint": ["Mint green", K.ENAMEL, Color(0.64, 0.80, 0.70)],
	# offices: laminates, linoleum and more steel
	"cherry_lam": ["Cherry laminate", K.CHERRY, Color(0.50, 0.27, 0.17)], "mahogany_lam": ["Mahogany laminate", K.MAHOGANY, Color(0.38, 0.19, 0.14)],
	"maple_lam": ["Maple laminate", K.MAPLE, Color(0.82, 0.67, 0.48)], "walnut_lam": ["Walnut laminate", K.WALNUT, Color(0.47, 0.33, 0.22)],
	"elm_lam": ["Gray elm laminate", K.LIMED, Color(0.52, 0.48, 0.43)], "putty_lam": ["Putty laminate", K.PLASTIC, Color(0.71, 0.67, 0.58)],
	"mauve_lam": ["Mauve laminate", K.PLASTIC, Color(0.55, 0.44, 0.47)], "slate_lam": ["Slate laminate", K.FORMICA, Color(0.33, 0.36, 0.39)],
	"sand_lam": ["Sand laminate", K.FORMICA, Color(0.76, 0.70, 0.60)], "teal_lam": ["Teal laminate", K.PLASTIC, Color(0.20, 0.40, 0.41)],
	"lino_green": ["Green linoleum", K.LINOLEUM, Color(0.25, 0.34, 0.27)], "lino_grey": ["Gray linoleum", K.LINOLEUM, Color(0.40, 0.42, 0.42)],
	"lino_brown": ["Brown linoleum", K.LINOLEUM, Color(0.34, 0.22, 0.16)], "lino_black": ["Black linoleum", K.LINOLEUM, Color(0.14, 0.14, 0.14)],
	"glass": ["Glass", K.ENAMEL, Color(0.55, 0.70, 0.69)], "black_glass": ["Black glass", K.ENAMEL, Color(0.07, 0.07, 0.08)],
	"putty_steel": ["Putty steel", K.STEEL, Color(0.71, 0.67, 0.58)], "light_steel": ["Light gray steel", K.STEEL, Color(0.72, 0.73, 0.73)],
	"charcoal_steel": ["Charcoal steel", K.STEEL, Color(0.25, 0.26, 0.28)], "silver_steel": ["Silver steel", K.BRUSHED, Color(0.62, 0.63, 0.65)],
	"walnut_steel": ["Brown steel", K.STEEL, Color(0.33, 0.24, 0.19)], "mist_steel": ["Mist green steel", K.STEEL, Color(0.52, 0.60, 0.54)],
	"orange_steel": ["Orange steel", K.ENAMEL, Color(0.82, 0.38, 0.12)], "burgundy_steel": ["Burgundy steel", K.STEEL, Color(0.42, 0.16, 0.18)],
	"mustard_steel": ["Mustard steel", K.ENAMEL, Color(0.76, 0.58, 0.20)], "teal_steel": ["Teal steel", K.ENAMEL, Color(0.15, 0.40, 0.42)],
	"perf_steel": ["Perforated steel", K.PERFORATED, Color(0.62, 0.63, 0.64)], "slat_wood": ["Slatted wood", K.SLATS, Color(0.62, 0.44, 0.27)],
}

const BLACK_IRON := Color(0.12, 0.12, 0.13, K.HAMMERED / 255.0)
const BLACK_METAL := Color(0.13, 0.13, 0.14, K.STEEL / 255.0)
const BRASS := Color(0.70, 0.54, 0.27, K.BRUSHED / 255.0)
const OLD_BRASS := Color(0.44, 0.33, 0.18, K.HAMMERED / 255.0)
const NICKEL := Color(0.66, 0.66, 0.65, K.BRUSHED / 255.0)
const CHROME := Color(0.78, 0.79, 0.80, K.ENAMEL / 255.0)
const BRONZE := Color(0.25, 0.18, 0.13, K.HAMMERED / 255.0)
const COPPER := Color(0.62, 0.36, 0.24, K.HAMMERED / 255.0)
const PORCELAIN := Color(0.92, 0.92, 0.90, K.ENAMEL / 255.0)
const GLASS_KNOB := Color(0.74, 0.83, 0.86, K.ENAMEL / 255.0)
const TAN_LEATHER := Color(0.55, 0.36, 0.21, K.LEATHER / 255.0)

const HOUSE_WOODS := ["honey_oak", "golden_oak", "maple", "cherry", "walnut", "pine", "beech", "stained_pine"]

## body: finishes of the piece. front: finishes of doors and drawers, if they differ from the body.
## top: finishes of its top, if that differs. paint: textures a painted finish may have.
const STYLES := {
	"farmhouse": {"body": ["white", "antique", "sage", "navy", "charcoal", "duck_egg"], "top": ["honey_oak", "stained_pine", "fumed_oak", "butcher"],
		"paint": [K.PAINT, K.RUBBED], "door": ["shaker", "bead"], "pull": ["cup", "knob"], "metal": [BLACK_IRON, BRONZE, NICKEL], "feet": ["block", "turned", "plinth"], "ov": 0.022, "crown": 0.5},
	"midcentury": {"body": ["teak", "walnut", "light_walnut"], "door": ["flat", "flat", "cane"], "pull": ["cut", "knob", "bar", "edge"], "metal": [BRASS, BLACK_METAL],
		"feet": ["splay"], "ov": 0.0, "crown": 0.0},
	"colonial": {"body": ["cherry", "dark_cherry", "mahogany", "red_mahogany"], "door": ["raised"], "pull": ["bail"], "metal": [BRASS, OLD_BRASS],
		"feet": ["bracket", "bun"], "ov": 0.03, "crown": 1.0},
	"modern": {"body": ["gloss_white", "gloss_grey", "black_lam", "white_oak", "ebony"], "front": ["gloss_white", "white_oak", "walnut", "gloss_grey"],
		"door": ["flat"], "pull": ["none", "bar", "edge"], "metal": [NICKEL, BLACK_METAL, CHROME], "feet": ["plinth", "sled"], "ov": 0.0, "crown": 0.0},
	"rustic": {"body": ["barnwood", "dark_barnwood", "amber_pine", "old_pine"], "door": ["plank"], "pull": ["ring", "knob"], "metal": [BLACK_IRON],
		"feet": ["block"], "ov": 0.03, "crown": 0.3},
	"industrial": {"body": ["black_steel", "grey_steel", "old_oak"], "front": ["old_oak", "dark_barnwood", "black_steel", "grey_steel"], "top": ["old_oak", "dark_barnwood", "stained_pine"],
		"door": ["flat", "mesh"], "pull": ["bar", "cup"], "metal": [BLACK_METAL, OLD_BRASS], "feet": ["sled", "caster"], "ov": 0.01, "crown": 0.0},
	"mission": {"body": ["fumed_oak", "golden_oak", "dark_oak"], "door": ["shaker"], "pull": ["ring", "wood"], "metal": [COPPER, BRONZE],
		"feet": ["block"], "ov": 0.035, "crown": 0.4},
	"victorian": {"body": ["dark_walnut", "rosewood", "mahogany", "burl"], "door": ["raised"], "pull": ["bail", "wood"], "metal": [OLD_BRASS],
		"feet": ["bun", "turned"], "ov": 0.035, "crown": 1.0},
	"scandinavian": {"body": ["birch", "white", "ash", "beech"], "front": ["white", "birch", "dove", "mint"], "door": ["flat"], "pull": ["wood", "strap", "cut"], "metal": [TAN_LEATHER],
		"feet": ["splay", "block"], "ov": 0.0, "crown": 0.0},
	"budget": {"body": ["white_lam", "beech_lam", "oak_lam", "black_lam", "grey_lam", "espresso"], "door": ["flat", "shaker"], "pull": ["knob", "bar"], "metal": [NICKEL, BLACK_METAL, PORCELAIN],
		"feet": ["plinth", "none"], "ov": 0.004, "crown": 0.0},
	"fifties": {"body": ["turquoise", "app_pink", "app_cream", "app_mint", "app_red", "app_white"], "door": ["flat", "lip"], "pull": ["bar", "cup"], "metal": [CHROME],
		"feet": ["hairpin", "plinth"], "ov": 0.01, "crown": 0.0},
	"cottage": {"body": ["powder", "butter", "mint", "barn_red", "cream", "forest", "slate_blue"], "paint": [K.CHIPPED, K.RUBBED, K.CRACKLE], "door": ["bead", "raised", "louver"],
		"pull": ["knob"], "metal": [PORCELAIN, BLACK_IRON], "feet": ["bun", "bracket"], "ov": 0.025, "crown": 0.6},
	"deco": {"body": ["burl", "olive_burl", "ebony", "dark_walnut"], "front": ["burl", "olive_burl"], "door": ["flat"], "pull": ["edge", "bar"], "metal": [BRASS, CHROME],
		"feet": ["plinth"], "ov": 0.012, "crown": 0.0},
	"shabby": {"body": ["antique", "blush", "duck_egg", "white", "lavender"], "paint": [K.CHIPPED, K.CRACKLE], "door": ["raised"], "pull": ["knob", "bail"], "metal": [GLASS_KNOB, OLD_BRASS],
		"feet": ["turned", "bun"], "ov": 0.03, "crown": 0.9},
	"tropical": {"body": ["bamboo", "rattan", "dark_rattan", "wicker"], "front": ["rattan", "wicker"], "top": ["teak", "amber_pine"], "door": ["cane"], "pull": ["ring"], "metal": [OLD_BRASS],
		"feet": ["block"], "ov": 0.02, "crown": 0.0},
	"seventies": {"body": ["dark_oak", "golden_oak", "teak"], "door": ["raised", "louver"], "pull": ["bail", "ring"], "metal": [OLD_BRASS],
		"feet": ["plinth"], "ov": 0.03, "crown": 0.5},
	"contemporary": {"body": ["driftwood", "greige", "whitewash", "charcoal", "dove"], "door": ["shaker", "flat"], "pull": ["bar", "knob"], "metal": [NICKEL, BLACK_METAL],
		"feet": ["block", "plinth"], "ov": 0.012, "crown": 0.2},
	"kids": {"body": ["white", "sky", "blush", "butter", "mint", "lime", "coral", "lavender"], "front": ["white", "red", "sky", "butter", "lime", "orange", "coral", "lavender"],
		"door": ["flat"], "pull": ["wood"], "metal": [NICKEL], "feet": ["plinth", "bun"], "ov": 0.008, "crown": 0.0},
	# not households, but what some things always look like
	"office": {"body": ["beige_steel", "grey_steel", "black_steel", "green_steel"], "door": ["flat"], "pull": ["cup", "bar"], "metal": [CHROME, NICKEL], "feet": ["none"], "ov": 0.0, "crown": 0.0},
	"plastic": {"body": ["white_plastic", "grey_plastic", "black_plastic", "clear_plastic"], "front": ["clear_plastic", "teal_plastic", "pink_plastic", "white_plastic", "blue_plastic"], "door": ["flat"],
		"pull": ["cut"], "metal": [NICKEL], "feet": ["caster", "none"], "ov": 0.0, "crown": 0.0},
	"tools": {"body": ["red_steel", "black_steel", "blue_steel", "yellow_steel", "grey_steel", "green_steel"], "door": ["flat"], "pull": ["edge", "bar"], "metal": [CHROME], "feet": ["caster"], "ov": 0.0, "crown": 0.0},
	"shop": {"body": ["raw_pine", "chipboard", "old_pine", "grey_steel", "white_lam"], "door": ["flat"], "pull": ["wood", "bar"], "metal": [NICKEL, BLACK_IRON], "feet": ["none"], "ov": 0.0, "crown": 0.0},
	# Offices. steel: finishes of filing cabinets and the like. panel: cloth of the partitions.
	# seat: what the chairs are covered with. legs: what desks and tables stand on (OfficeMaker).
	# near: styles that turn up in the same office.
	"corporate": {"body": ["cherry_lam", "mahogany_lam", "walnut_lam", "maple_lam"], "top": ["cherry_lam", "mahogany_lam", "maple_lam", "slate_lam"], "door": ["flat"], "pull": ["bar", "bar", "cut"], "metal": [NICKEL, BLACK_METAL],
		"feet": ["plinth"], "ov": 0.006, "crown": 0.0, "steel": ["black_steel", "charcoal_steel", "putty_steel"], "legs": ["panel", "panel", "t"],
		"panel": [Color(0.44, 0.46, 0.50), Color(0.38, 0.42, 0.50), Color(0.54, 0.52, 0.48)], "panel_skin": [K.PANEL_CLOTH, K.PANEL_WEAVE],
		"seat": [Color(0.15, 0.16, 0.20), Color(0.22, 0.28, 0.42), Color(0.35, 0.14, 0.17)], "seat_skin": [K.PANEL_CLOTH, K.TWEED, K.LEATHER], "near": ["executive", "budget_office", "nineties"]},
	"executive": {"body": ["mahogany", "dark_cherry", "dark_walnut", "red_mahogany"], "front": ["burl", "mahogany", "dark_cherry", "dark_walnut"], "door": ["raised"], "pull": ["bail", "knob"], "metal": [BRASS, OLD_BRASS],
		"feet": ["plinth", "bracket"], "ov": 0.03, "crown": 0.9, "steel": ["walnut_steel", "black_steel"], "legs": ["panel", "turned"],
		"panel": [Color(0.40, 0.30, 0.26), Color(0.30, 0.36, 0.33)], "panel_skin": [K.HERRINGBONE, K.PANEL_CLOTH],
		"seat": [Color(0.33, 0.12, 0.11), Color(0.17, 0.25, 0.19), Color(0.12, 0.11, 0.11), Color(0.36, 0.22, 0.14)], "seat_skin": [K.LEATHER, K.TUFTED, K.LEATHER], "near": ["lawfirm", "corporate"]},
	"lawfirm": {"body": ["cherry", "dark_oak", "mahogany", "dark_cherry"], "door": ["shaker", "raised"], "pull": ["bail", "ring", "knob"], "metal": [OLD_BRASS, BRONZE],
		"feet": ["bracket", "plinth"], "ov": 0.025, "crown": 0.8, "steel": ["walnut_steel", "green_steel", "black_steel"], "legs": ["turned", "panel"],
		"panel": [Color(0.28, 0.33, 0.28), Color(0.42, 0.32, 0.26)], "panel_skin": [K.HERRINGBONE],
		"seat": [Color(0.16, 0.26, 0.20), Color(0.36, 0.16, 0.14), Color(0.30, 0.19, 0.13)], "seat_skin": [K.LEATHER, K.TUFTED, K.LEATHER_WORN], "near": ["executive", "schoolhouse"]},
	"tanker": {"body": ["green_steel", "grey_steel", "beige_steel", "putty_steel", "mist_steel"], "top": ["lino_green", "lino_grey", "lino_brown", "lino_black"], "door": ["flat"], "pull": ["edge", "cup", "bar"], "metal": [CHROME, NICKEL],
		"feet": ["block", "none"], "ov": 0.0, "crown": 0.0, "steel": ["green_steel", "grey_steel", "beige_steel", "mist_steel"], "legs": ["square"],
		"panel": [Color(0.50, 0.55, 0.48), Color(0.56, 0.54, 0.46)], "panel_skin": [K.PERFORATED, K.PANEL_CLOTH],
		"seat": [Color(0.24, 0.33, 0.25), Color(0.42, 0.24, 0.16), Color(0.30, 0.32, 0.34)], "seat_skin": [K.LEATHER, K.LEATHER_WORN], "near": ["government", "schoolhouse"]},
	"government": {"body": ["beige_steel", "putty_steel", "grey_steel"], "front": ["beige_steel", "putty_steel", "grey_steel", "walnut_steel"], "top": ["oak_lam", "walnut_lam", "putty_lam", "sand_lam"], "door": ["flat"], "pull": ["cup", "bar", "edge"], "metal": [CHROME, NICKEL],
		"feet": ["none", "plinth"], "ov": 0.004, "crown": 0.0, "steel": ["beige_steel", "putty_steel", "grey_steel", "black_steel"], "legs": ["square", "t", "panel"],
		"panel": [Color(0.56, 0.52, 0.45), Color(0.40, 0.46, 0.52), Color(0.48, 0.52, 0.46)], "panel_skin": [K.PANEL_CLOTH, K.PANEL_WEAVE],
		"seat": [Color(0.20, 0.26, 0.38), Color(0.40, 0.24, 0.17), Color(0.14, 0.14, 0.15)], "seat_skin": [K.TWEED, K.LEATHER, K.PANEL_CLOTH], "near": ["tanker", "nineties", "budget_office"]},
	"startup": {"body": ["white_lam", "birch", "white_steel"], "front": ["white_lam", "birch", "teal", "mustard", "coral"], "top": ["birch", "maple", "white_lam", "butcher"], "door": ["flat"], "pull": ["cut", "none", "edge"], "metal": [BLACK_METAL, NICKEL],
		"feet": ["plinth", "sled", "none"], "ov": 0.0, "crown": 0.0, "steel": ["white_steel", "charcoal_steel", "teal_steel", "mustard_steel", "orange_steel"], "legs": ["a", "loop", "square", "lift"],
		"panel": [Color(0.36, 0.56, 0.56), Color(0.78, 0.60, 0.26), Color(0.44, 0.46, 0.48)], "panel_skin": [K.VELVET, K.PANEL_CLOTH],
		"seat": [Color(0.12, 0.12, 0.13), Color(0.20, 0.46, 0.48), Color(0.80, 0.42, 0.18), Color(0.55, 0.57, 0.58)], "seat_skin": [K.CHAIR_MESH, K.CLOTH, K.CHAIR_MESH], "near": ["nordic", "loft", "glassy"]},
	"loft": {"body": ["black_steel", "old_oak", "charcoal_steel"], "front": ["old_oak", "black_steel", "dark_barnwood"], "top": ["old_oak", "stained_pine", "butcher", "dark_barnwood"], "door": ["flat", "mesh"], "pull": ["bar", "cup"], "metal": [BLACK_METAL, OLD_BRASS],
		"feet": ["sled", "none", "block"], "ov": 0.01, "crown": 0.0, "steel": ["black_steel", "charcoal_steel", "rusty_steel", "green_steel"], "legs": ["loop", "a", "pipe"],
		"panel": [Color(0.32, 0.32, 0.33), Color(0.50, 0.42, 0.32)], "panel_skin": [K.PERFORATED, K.PANEL_CLOTH],
		"seat": [Color(0.42, 0.27, 0.17), Color(0.13, 0.13, 0.13), Color(0.40, 0.40, 0.38)], "seat_skin": [K.LEATHER_WORN, K.CHAIR_MESH, K.TWEED], "near": ["startup", "tanker"]},
	"nineties": {"body": ["putty_lam", "oak_lam", "grey_lam", "mauve_lam"], "front": ["putty_lam", "grey_lam", "oak_lam"], "top": ["oak_lam", "sand_lam", "grey_lam", "putty_lam"], "door": ["flat"], "pull": ["bar", "edge", "cut"], "metal": [BLACK_METAL, NICKEL],
		"feet": ["plinth", "none"], "ov": 0.006, "crown": 0.0, "steel": ["putty_steel", "beige_steel", "burgundy_steel", "charcoal_steel"], "legs": ["panel", "t", "panel"],
		"panel": [Color(0.55, 0.46, 0.50), Color(0.38, 0.50, 0.52), Color(0.58, 0.55, 0.52)], "panel_skin": [K.PANEL_CLOTH, K.CONFETTI, K.PANEL_WEAVE],
		"seat": [Color(0.28, 0.26, 0.42), Color(0.20, 0.40, 0.42), Color(0.45, 0.24, 0.32)], "seat_skin": [K.CONFETTI, K.PANEL_CLOTH, K.CONFETTI], "near": ["corporate", "government", "budget_office"]},
	"disco": {"body": ["walnut_lam", "teak", "dark_oak", "black_lam"], "front": ["walnut_lam", "teak", "orange", "mustard", "app_cream"], "top": ["walnut_lam", "teak", "app_cream"], "door": ["flat", "louver"], "pull": ["cut", "edge", "bar"], "metal": [CHROME],
		"feet": ["plinth", "sled"], "ov": 0.004, "crown": 0.0, "steel": ["orange_steel", "mustard_steel", "walnut_steel", "beige_steel"], "legs": ["loop", "panel", "t"],
		"panel": [Color(0.74, 0.42, 0.20), Color(0.62, 0.52, 0.26), Color(0.42, 0.30, 0.22)], "panel_skin": [K.TWEED, K.PANEL_WEAVE],
		"seat": [Color(0.76, 0.38, 0.14), Color(0.60, 0.48, 0.20), Color(0.38, 0.24, 0.16), Color(0.40, 0.44, 0.22)], "seat_skin": [K.TWEED, K.LEATHER, K.CORDUROY], "near": ["tanker", "corporate"]},
	"nordic": {"body": ["birch", "white", "ash", "beech"], "front": ["white", "dove", "sage", "birch", "powder"], "top": ["birch", "ash", "white_lam"], "door": ["flat"], "pull": ["cut", "strap", "wood"], "metal": [TAN_LEATHER],
		"feet": ["splay", "block"], "ov": 0.0, "crown": 0.0, "steel": ["white_steel", "light_steel", "mist_steel"], "legs": ["wood", "a", "wood"],
		"panel": [Color(0.62, 0.66, 0.64), Color(0.50, 0.58, 0.54), Color(0.72, 0.66, 0.58)], "panel_skin": [K.VELVET, K.PANEL_CLOTH],
		"seat": [Color(0.50, 0.56, 0.54), Color(0.34, 0.38, 0.42), Color(0.72, 0.62, 0.48)], "seat_skin": [K.CLOTH, K.TWEED, K.KNIT], "near": ["startup", "glassy"]},
	"glassy": {"body": ["gloss_white", "white_lam", "black_lam", "gloss_grey"], "front": ["gloss_white", "gloss_grey", "white_oak", "walnut"], "top": ["glass", "black_glass", "gloss_white", "glass"], "door": ["flat"], "pull": ["none", "edge", "bar"], "metal": [CHROME, NICKEL],
		"feet": ["sled", "plinth"], "ov": 0.0, "crown": 0.0, "steel": ["silver_steel", "white_steel", "black_steel"], "legs": ["loop", "chrome", "a"],
		"panel": [Color(0.66, 0.74, 0.76), Color(0.30, 0.31, 0.33)], "panel_skin": [K.ENAMEL, K.PANEL_CLOTH],
		"seat": [Color(0.10, 0.10, 0.11), Color(0.88, 0.88, 0.86), Color(0.45, 0.46, 0.48)], "seat_skin": [K.LEATHER, K.CHAIR_MESH, K.LEATHER], "near": ["startup", "corporate"]},
	"budget_office": {"body": ["beech_lam", "oak_lam", "black_lam", "grey_lam", "elm_lam", "white_lam"], "door": ["flat"], "pull": ["bar", "knob"], "metal": [NICKEL, BLACK_METAL],
		"feet": ["plinth", "none"], "ov": 0.004, "crown": 0.0, "steel": ["light_steel", "black_steel", "putty_steel", "grey_steel"], "legs": ["panel", "t", "square", "fold"],
		"panel": [Color(0.42, 0.44, 0.47), Color(0.30, 0.40, 0.54), Color(0.50, 0.36, 0.34)], "panel_skin": [K.PANEL_CLOTH, K.CLOTH],
		"seat": [Color(0.13, 0.13, 0.14), Color(0.22, 0.32, 0.52), Color(0.46, 0.18, 0.18)], "seat_skin": [K.CLOTH, K.CHAIR_MESH, K.PANEL_CLOTH], "near": ["government", "nineties", "corporate"]},
	"schoolhouse": {"body": ["golden_oak", "honey_oak", "dark_oak", "old_oak"], "door": ["raised", "shaker"], "pull": ["ring", "wood", "cup"], "metal": [OLD_BRASS, BLACK_IRON],
		"feet": ["block", "plinth"], "ov": 0.028, "crown": 0.7, "steel": ["green_steel", "walnut_steel", "black_steel"], "legs": ["turned", "wood", "panel"],
		"panel": [Color(0.40, 0.30, 0.22), Color(0.34, 0.38, 0.30)], "panel_skin": [K.HERRINGBONE],
		"seat": [Color(0.34, 0.20, 0.13), Color(0.22, 0.28, 0.20)], "seat_skin": [K.LEATHER_WORN, K.LEATHER], "near": ["tanker", "lawfirm"]},
}

const OFFICES := ["corporate", "corporate", "executive", "lawfirm", "tanker", "government", "government", "startup", "loft", "nineties", "nineties", "disco", "nordic", "glassy",
	"budget_office", "budget_office", "schoolhouse"]

const HOUSEHOLDS := ["farmhouse", "midcentury", "colonial", "modern", "rustic", "industrial", "mission", "victorian", "scandinavian",
	"budget", "fifties", "cottage", "deco", "shabby", "tropical", "seventies", "contemporary"]


static func pick(rng: RandomNumberGenerator, a: Array) -> Variant:
	return a[rng.randi() % a.size()]


## A finish as a vertex colour. paint: another texture for painted finishes.
static func colour(finish: String, paint := 0) -> Color:
	var f: Array = FINISHES[finish]
	var skin: int = paint if paint > 0 and int(f[1]) == K.PAINT else int(f[1])
	return Color(f[2], skin / 255.0)


static func title(finish: String) -> String:
	return FINISHES[finish][0]


## Is it bare wood? (its doors have upright grain, its insides are the same)
static func wooden(finish: String) -> bool:
	return int(FINISHES[finish][1]) <= K.BUTCHER


## Everything the builder needs to know about how a piece looks. `finish` "": one of the style's.
static func look(rng: RandomNumberGenerator, style: String, finish := "") -> Dictionary:
	var s: Dictionary = STYLES[style]
	if finish == "":
		finish = pick(rng, s.body)
	var skin: int = pick(rng, s.get("paint", [K.PAINT]))
	var body := colour(finish, skin)
	var front_finish: String = finish
	if s.has("front") and rng.randf() < 0.55:
		front_finish = pick(rng, s.front)
	var fronts := colour(front_finish, skin)
	var top := body
	if s.has("top") and rng.randf() < 0.6:
		top = colour(pick(rng, s.top))
	var l := {"style": style, "finish": finish, "title": title(finish), "body": body, "front": fronts, "top": top,
		"metal": pick(rng, s.metal), "door": pick(rng, s.door), "pull": pick(rng, s.pull), "feet": pick(rng, s.feet),
		"ov": float(s.ov), "crown": float(s.crown) if rng.randf() < 0.8 else 0.0, "up": wooden(front_finish) or int(FINISHES[front_finish][1]) == K.PAINT,
		"round": 0.012 if style in ["deco", "fifties", "kids"] else 0.005}
	if s.has("steel"):
		l.merge({"steel": colour(pick(rng, s.steel)), "legs": pick(rng, s.legs), "panel": Color(pick(rng, s.panel), int(pick(rng, s.panel_skin)) / 255.0),
			"cloth": Color(pick(rng, s.seat), int(pick(rng, s.seat_skin)) / 255.0)})
	return l
