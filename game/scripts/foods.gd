class_name Foods
extends RefCounted
## Everything that can be eaten or drunk: how much of it there is, how many calories, how long it keeps, and what it takes to open it.
## The calories are real ones, per 100 grams, from USDA FoodData Central (SR Legacy); see ATTRIBUTION.md.
## An item of food may have "left": the portions that are still there, "open": the time on `clock` at which it was opened, and
## "born": the time at which it was picked (without it, it lay there when the game began).

const PACE := 10.0                   ## food goes bad so much faster than in reality, as weight comes and goes (Nourishment.PACE)
const DAY := 86400.0
const CALLED := ["", "a little old", "rotten"]
const OLD_AT := 1.0                  ## of the days it keeps ...
const ROTTEN_AT := 1.6               ## ... and from here on nobody should eat it
const FOUND := [1.0, 8.0]            ## days that food had been lying there when the game began
const OPENER := "can_opener"
const KNIVES := ["hunting_knife", "kitchen_knife", "pocket_knife", "multitool", "survival_knife", "combat_knife", "bayonet", "machete",
	"folding_knife", "bushcraft_knife", "skinning_knife", "fillet_knife", "boot_knife", "tanto_knife", "trench_knife", "karambit", "steak_knife", "paring_knife", "boning_knife", "carving_knife", "bread_knife", "cleaver"]      ## these open a can, too, but the hand may slip
const OPENS_IN := 3.0                ## seconds with a can opener ...
const STABS_IN := 8.0                ## ... and with a knife
const SLIPS := 0.15                  ## how often the knife cuts the hand
const GULP := 12.0                   ## fluid ounces at a time
const BURNT := 0.6                   ## of its calories, if it burnt
const GRAMS := 453.592               ## in a pound
const OUNCE := 29.6                  ## grams of a fluid ounce

## The foods ItemKinds has: [grams one can eat, calories per 100 grams, portions, days it keeps (0: for years), kind].
## kind: "c" a can, needs a can opener or a knife, "j" a jar: both keep for years, and the days count from when it is opened;
## "r" raw meat or eggs, "x" has to be cooked first, "d" to drink, "k" a pack of several foods, see PACKS.
const FOOD := {
	# Cans and jars.
	"canned_soup": [390, 47, 2, 3, "c"], "canned_beans": [440, 105, 2, 3, "c"], "canned_corn": [400, 64, 2, 3, "c"], "canned_tuna": [142, 116, 1, 3, "c"],
	"canned_fruit": [400, 72, 2, 4, "c"], "big_can": [2750, 100, 12, 3, "c"], "pet_food_can": [374, 95, 2, 3, "c"], "jar_sauce": [680, 50, 4, 5, "j"],
	"jam": [340, 278, 12, 60, "j"], "pickles": [710, 12, 8, 90, "j"], "peanut_butter": [510, 598, 16, 0, "j"], "baby_food": [113, 57, 1, 2, "j"],
	"canned_jar": [450, 68, 3, 7, "j"], "egg_jar": [1150, 155, 23, 60, "j"], "food_tub": [5200, 12, 60, 120, "j"],
	# Dry.
	"cereal": [510, 384, 10, 0, ""], "crackers": [400, 418, 8, 0, ""], "oatmeal": [510, 371, 10, 0, ""], "chips": [130, 532, 3, 0, ""], "pretzels": [260, 384, 5, 0, ""],
	"popcorn_bag": [170, 498, 4, 0, ""], "candy_bar": [45, 535, 1, 0, ""], "candy_bag": [215, 394, 5, 0, ""], "gum": [35, 268, 1, 0, ""], "cookies": [260, 480, 6, 0, ""],
	"jerky": [105, 410, 3, 0, ""], "sugar": [1800, 387, 60, 0, ""], "pet_food_bag": [6700, 350, 60, 0, ""], "ration_carton": [7440, 0, 1, 0, "k"],
	"gummies": [80, 396, 4, 0, ""], "weed_brownie": [80, 405, 1, 10, ""], "weed_chocolate": [85, 535, 4, 0, ""], "taco_shell": [26, 476, 1, 0, ""],
	"shell_carton": [5100, 476, 100, 0, ""], "sauce_packet": [12, 109, 1, 0, ""],
	"pasta": [454, 371, 4, 0, "x"], "rice": [900, 370, 10, 0, "x"], "flour": [2250, 364, 20, 0, "x"], "mac_cheese": [206, 360, 2, 0, "x"], "cocoa": [330, 228, 10, 0, "x"],
	# Bread and cakes.
	"bread": [567, 265, 10, 10, ""], "bagels": [490, 264, 5, 8, ""], "bun_bag": [650, 270, 8, 9, ""], "bread_crate": [3400, 270, 42, 9, ""], "pie": [128, 316, 1, 4, ""],
	"cream_pie": [350, 268, 3, 2, ""], "cake": [1300, 389, 12, 6, ""], "muffin": [125, 377, 1, 5, ""], "donut": [80, 421, 1, 4, ""],
	# From the cold.
	"yogurt": [170, 95, 1, 9, ""], "butter": [454, 717, 16, 30, ""], "cheese": [227, 410, 4, 25, ""], "cheese_wheel": [4050, 410, 40, 120, ""], "eggs": [600, 143, 12, 24, "r"],
	"ground_beef": [454, 254, 4, 2, "r"], "chicken": [960, 127, 5, 2, "r"], "steak": [440, 190, 2, 3, "r"], "pork_chops": [660, 174, 4, 3, "r"], "bacon": [440, 417, 8, 7, "r"],
	"fresh_fish": [560, 119, 3, 2, "r"], "fish_fillet": [310, 148, 2, 2, "r"], "lunch_meat": [225, 299, 4, 7, ""], "hot_dogs": [450, 315, 8, 9, ""],
	"potato_salad": [440, 143, 3, 3, ""], "frozen_pizza": [530, 263, 4, 3, ""], "ice_cream": [890, 207, 6, 1, ""], "frozen_vegetables": [450, 72, 4, 4, ""],
	"frozen_dinner": [300, 140, 1, 2, ""], "fish_sticks": [530, 277, 6, 2, ""], "ice_cream_bar": [85, 290, 1, 1, ""], "whipped_cream": [380, 257, 6, 20, ""],
	"food_carton": [8700, 200, 50, 3, ""], "ring_box": [3900, 276, 30, 3, ""], "food_pail": [11000, 217, 60, 2, "r"], "food_pan": [2600, 14, 20, 4, ""],
	# Out of a kitchen, ready to eat.
	"fries": [130, 312, 1, 1, ""], "burger": [220, 260, 1, 1, ""], "meal_box": [260, 250, 1, 1, ""], "lunch_tray": [550, 130, 2, 1, ""], "taco": [175, 226, 1, 1, ""],
	"onion_rings": [850, 411, 6, 1, ""], "hot_dog": [90, 290, 1, 1, ""], "frozen_dessert": [300, 130, 1, 1, ""], "meal_tray": [700, 110, 2, 1, ""],
	# Fruit and vegetables.
	"apple": [180, 52, 1, 45, ""], "orange": [150, 47, 1, 30, ""], "lemon": [84, 29, 1, 35, ""], "bananas": [360, 89, 3, 8, ""], "fruit": [170, 52, 1, 30, ""],
	"onion": [170, 40, 1, 70, ""], "potato": [213, 77, 1, 70, ""], "lettuce": [500, 14, 5, 8, ""], "cabbage": [880, 25, 6, 40, ""], "broccoli": [340, 34, 3, 8, ""],
	"corn_cob": [150, 86, 1, 8, ""], "pumpkin": [3800, 26, 16, 90, ""],
	# In packs.
	"soda_pack": [4260, 38, 12, 0, "d"], "beer_pack": [2130, 43, 6, 0, "d"], "milk_crate": [12500, 61, 50, 3, "d"],
}

const RED := Color(0.74, 0.13, 0.10)
const BLUE := Color(0.15, 0.32, 0.60)
const GREEN := Color(0.18, 0.44, 0.22)
const YELLOW := Color(0.92, 0.72, 0.18)
const NAVY := Color(0.12, 0.17, 0.36)
const CREAM := Color(0.92, 0.88, 0.76)
const BROWN := Color(0.40, 0.25, 0.15)
const PURPLE := Color(0.42, 0.20, 0.46)
const TEAL := Color(0.10, 0.44, 0.46)
const PINK := Color(0.86, 0.46, 0.54)
const ORANGE := Color(0.88, 0.44, 0.12)
const TAN := Color(0.60, 0.48, 0.33)

## More canned goods, and what grows: [name, pounds, row of goods it belongs into, look (ItemMaker), then as in FOOD].
## The look of a can: ["tin", radius, height, depth if it isn't round, label, what is in it, what the label shows].
const MORE := {
	# For the trail and the field. (A meal of the army is a lot: 1,250 calories.)
	"trail_mix": ["Bag of trail mix", 0.6, "g_chips", ["gear", "trail_mix"], 255, 484, 5, 0, ""],
	"energy_bar": ["Energy bar", 0.15, "g_candy", ["gear", "energy_bar"], 68, 382, 1, 0, ""],
	# Canned vegetables.
	"can_peas": ["Can of peas", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, GREEN, Color(0.52, 0.66, 0.24), "dots"], 425, 53, 2, 3, "c"],
	"can_green_beans": ["Can of green beans", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, CREAM, Color(0.36, 0.52, 0.20), "sticks"], 411, 15, 2, 3, "c"],
	"can_carrots": ["Can of carrots", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, BLUE, Color(0.94, 0.50, 0.14), "slices"], 411, 23, 2, 3, "c"],
	"can_mixed_vegetables": ["Can of mixed vegetables", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, GREEN, Color(0.92, 0.56, 0.18), "mixed"], 425, 36, 2, 3, "c"],
	"can_tomatoes": ["Can of tomatoes", 1.0, "g_cans", ["tin", 0.037, 0.11, 0, CREAM, Color(0.80, 0.14, 0.10), "whole"], 411, 18, 2, 3, "c"],
	"can_big_tomatoes": ["Big can of tomatoes", 2.0, "g_cans", ["tin", 0.050, 0.118, 0, YELLOW, Color(0.80, 0.14, 0.10), "whole"], 794, 18, 4, 3, "c"],
	"can_tomato_paste": ["Can of tomato paste", 0.45, "g_cans", ["tin", 0.027, 0.088, 0, RED, Color(0.86, 0.24, 0.14), "whole"], 170, 82, 1, 4, "c"],
	"can_mushrooms": ["Can of mushrooms", 0.55, "g_cans", ["tin", 0.034, 0.062, 0, BROWN, Color(0.82, 0.72, 0.56), "slices"], 113, 25, 1, 3, "c"],
	"can_potatoes": ["Can of potatoes", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, GREEN, Color(0.90, 0.80, 0.52), "whole"], 425, 44, 2, 3, "c"],
	"can_yams": ["Can of sweet potatoes", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, NAVY, Color(0.90, 0.46, 0.14), "whole"], 425, 91, 2, 3, "c"],
	"can_beets": ["Can of beets", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, CREAM, Color(0.50, 0.06, 0.22), "slices"], 425, 31, 2, 3, "c"],
	"can_spinach": ["Can of spinach", 1.0, "g_cans", ["tin", 0.037, 0.11, 0, YELLOW, Color(0.16, 0.36, 0.14), "leaf"], 383, 23, 2, 3, "c"],
	"can_sauerkraut": ["Can of sauerkraut", 1.0, "g_cans", ["tin", 0.037, 0.11, 0, RED, Color(0.88, 0.86, 0.62), "leaf"], 411, 19, 2, 3, "c"],
	"can_asparagus": ["Can of asparagus", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, GREEN, Color(0.56, 0.62, 0.34), "sticks"], 425, 19, 2, 3, "c"],
	"can_pumpkin": ["Can of pumpkin", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, BROWN, Color(0.92, 0.48, 0.10), "whole"], 425, 34, 2, 3, "c"],
	"can_hominy": ["Can of hominy", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, TEAL, Color(0.94, 0.90, 0.74), "dots"], 425, 72, 2, 3, "c"],
	"can_creamed_corn": ["Can of creamed corn", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, GREEN, Color(0.96, 0.82, 0.36), "bowl"], 418, 72, 2, 3, "c"],
	# Beans.
	"can_kidney_beans": ["Can of kidney beans", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, RED, Color(0.46, 0.12, 0.10), "dots"], 425, 84, 2, 3, "c"],
	"can_black_beans": ["Can of black beans", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, YELLOW, Color(0.12, 0.09, 0.10), "dots"], 425, 91, 2, 3, "c"],
	"can_chickpeas": ["Can of chickpeas", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, BLUE, Color(0.86, 0.72, 0.44), "dots"], 425, 88, 2, 3, "c"],
	"can_lima_beans": ["Can of lima beans", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, GREEN, Color(0.74, 0.78, 0.48), "dots"], 432, 79, 2, 3, "c"],
	"can_refried_beans": ["Can of refried beans", 1.1, "g_cans", ["tin", 0.037, 0.112, 0, GREEN, Color(0.56, 0.34, 0.22), "bowl"], 440, 91, 2, 3, "c"],
	"can_chili": ["Can of chili with beans", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, RED, Color(0.44, 0.16, 0.08), "bowl"], 425, 103, 2, 3, "c"],
	# Fruit.
	"can_pineapple": ["Can of pineapple", 1.4, "g_cans", ["tin", 0.043, 0.115, 0, YELLOW, Color(0.98, 0.84, 0.30), "rings"], 567, 60, 3, 4, "c"],
	"can_pears": ["Can of pears", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, GREEN, Color(0.90, 0.88, 0.62), "whole"], 425, 74, 2, 4, "c"],
	"can_fruit_cocktail": ["Can of fruit cocktail", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, TEAL, Color(0.96, 0.66, 0.26), "mixed"], 425, 70, 2, 4, "c"],
	"can_mandarins": ["Can of mandarin oranges", 0.8, "g_cans", ["tin", 0.034, 0.095, 0, BLUE, Color(0.98, 0.58, 0.14), "slices"], 312, 61, 2, 4, "c"],
	"can_apricots": ["Can of apricots", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, CREAM, Color(0.96, 0.62, 0.22), "whole"], 425, 83, 2, 4, "c"],
	"can_plums": ["Can of plums", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, PURPLE, Color(0.36, 0.12, 0.30), "whole"], 425, 89, 2, 4, "c"],
	"can_cherry_filling": ["Can of cherry pie filling", 1.45, "g_cans", ["tin", 0.043, 0.115, 0, CREAM, Color(0.72, 0.05, 0.12), "dots"], 595, 115, 4, 3, "c"],
	"can_applesauce": ["Can of applesauce", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, RED, Color(0.90, 0.80, 0.48), "bowl"], 425, 68, 2, 4, "c"],
	"can_cranberry": ["Can of cranberry sauce", 1.0, "g_cans", ["tin", 0.037, 0.11, 0, NAVY, Color(0.62, 0.05, 0.12), "dots"], 397, 159, 3, 4, "c"],
	"can_olives": ["Can of black olives", 0.6, "g_cans", ["tin", 0.034, 0.085, 0, GREEN, Color(0.13, 0.11, 0.13), "rings"], 170, 116, 2, 3, "c"],
	# Meat and fish.
	"can_salmon": ["Can of salmon", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, PINK, Color(0.92, 0.52, 0.42), "fish"], 418, 138, 3, 3, "c"],
	"can_sardines": ["Can of sardines", 0.28, "g_cans", ["tin", 0.052, 0.024, 0.030, RED, Color(0.62, 0.66, 0.70), "fish"], 106, 208, 1, 3, "c"],
	"can_chicken": ["Can of chicken", 0.4, "g_cans", ["tin", 0.042, 0.042, 0, BLUE, Color(0.92, 0.82, 0.66), "block"], 142, 165, 1, 3, "c"],
	"can_ham": ["Canned ham", 1.1, "g_cans", ["tin", 0.055, 0.062, 0.040, RED, Color(0.90, 0.52, 0.48), "block"], 454, 167, 4, 3, "c"],
	"can_luncheon_meat": ["Can of luncheon meat", 0.85, "g_cans", ["tin", 0.048, 0.085, 0.028, NAVY, Color(0.92, 0.60, 0.54), "block"], 340, 315, 4, 3, "c"],
	"can_corned_beef": ["Can of corned beef", 0.85, "g_cans", ["tin", 0.046, 0.080, 0.032, GREEN, Color(0.70, 0.30, 0.24), "block"], 340, 250, 3, 3, "c"],
	"can_hash": ["Can of corned beef hash", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, YELLOW, Color(0.64, 0.30, 0.20), "bowl"], 425, 164, 2, 3, "c"],
	"can_crab": ["Can of crab meat", 0.5, "g_cans", ["tin", 0.042, 0.045, 0, TEAL, Color(0.94, 0.70, 0.60), "block"], 170, 83, 1, 3, "c"],
	"can_oysters": ["Can of oysters", 0.65, "g_cans", ["tin", 0.034, 0.085, 0, NAVY, Color(0.72, 0.68, 0.56), "whole"], 227, 74, 1, 3, "c"],
	# Whole meals and soups.
	"can_stew": ["Can of beef stew", 1.4, "g_cans", ["tin", 0.043, 0.115, 0, RED, Color(0.46, 0.24, 0.12), "bowl"], 567, 99, 2, 3, "c"],
	"can_ravioli": ["Can of ravioli", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, BLUE, Color(0.86, 0.32, 0.12), "block"], 425, 77, 2, 3, "c"],
	"can_spaghetti": ["Can of spaghetti and meatballs", 1.05, "g_cans", ["tin", 0.037, 0.11, 0, YELLOW, Color(0.88, 0.34, 0.12), "bowl"], 411, 100, 2, 3, "c"],
	"can_chicken_soup": ["Can of chicken noodle soup", 0.8, "g_cans", ["tin", 0.034, 0.10, 0, RED, Color(0.94, 0.78, 0.36), "bowl"], 305, 48, 1, 3, "c"],
	"can_tomato_soup": ["Can of tomato soup", 0.8, "g_cans", ["tin", 0.034, 0.10, 0, RED, Color(0.86, 0.22, 0.08), "bowl"], 305, 66, 1, 3, "c"],
	"can_mushroom_soup": ["Can of mushroom soup", 0.8, "g_cans", ["tin", 0.034, 0.10, 0, RED, Color(0.80, 0.74, 0.62), "bowl"], 298, 79, 1, 3, "c"],
	"can_vegetable_soup": ["Can of vegetable beef soup", 0.8, "g_cans", ["tin", 0.034, 0.10, 0, RED, Color(0.68, 0.34, 0.14), "bowl"], 305, 63, 1, 3, "c"],
	"can_chowder": ["Can of clam chowder", 1.3, "g_cans", ["tin", 0.043, 0.11, 0, NAVY, Color(0.92, 0.88, 0.76), "bowl"], 524, 72, 2, 3, "c"],
	# For the kitchen.
	"can_condensed_milk": ["Can of condensed milk", 1.0, "g_cans", ["tin", 0.037, 0.083, 0, BLUE, Color(0.98, 0.95, 0.86), "bowl"], 397, 321, 5, 5, "c"],
	"can_evaporated_milk": ["Can of evaporated milk", 0.9, "g_cans", ["tin", 0.037, 0.10, 0, CREAM, Color(0.98, 0.96, 0.90), "bowl"], 354, 134, 3, 4, "c"],
	"can_coconut_milk": ["Can of coconut milk", 1.0, "g_cans", ["tin", 0.037, 0.11, 0, GREEN, Color(0.96, 0.95, 0.92), "whole"], 400, 197, 3, 4, "c"],
	"can_gravy": ["Can of gravy", 0.75, "g_cans", ["tin", 0.034, 0.10, 0, YELLOW, Color(0.50, 0.32, 0.18), "bowl"], 291, 53, 2, 3, "c"],
	# Jars somebody filled at home, from cellar shelves.
	"jar_tomatoes": ["Jar of tomatoes", 1.7, "", ["jar", 0.039, 0.16, 0, "red"], 450, 18, 2, 5, "j"],
	"jar_beans": ["Jar of green beans", 1.7, "", ["jar", 0.039, 0.16, 0, "green"], 450, 15, 2, 5, "j"],
	"jar_peaches": ["Jar of peaches", 1.8, "", ["jar", 0.039, 0.16, 0, "orange"], 480, 72, 2, 7, "j"],
	"jar_beets": ["Jar of beets", 1.7, "", ["jar", 0.039, 0.16, 0, "wine"], 450, 31, 2, 10, "j"],
	"jar_cherries": ["Jar of cherries", 1.8, "", ["jar", 0.039, 0.16, 0, "wine"], 480, 83, 2, 7, "j"],
	"jar_kraut": ["Jar of sauerkraut", 1.7, "", ["jar", 0.039, 0.16, 0, "bread"], 450, 19, 2, 30, "j"],
	"jar_carrots": ["Jar of carrots", 1.7, "", ["jar", 0.039, 0.16, 0, "orange"], 450, 23, 2, 5, "j"],
	# Vegetables. The look: ["veg", radius or half the length, height, stretch, color, how it is made (ItemMaker._veg_...)].
	"tomato": ["Tomato", 0.35, "p_tomatoes", ["veg", 0.036, 0, 0, Color(0.80, 0.14, 0.09), "tomato"], 150, 18, 1, 9, ""],
	"carrot": ["Carrot", 0.18, "p_carrots", ["veg", 0.10, 0.018, 0, Color(0.92, 0.46, 0.12), "root"], 72, 41, 1, 25, ""],
	"parsnip": ["Parsnip", 0.3, "p_carrots", ["veg", 0.11, 0.022, 0, Color(0.88, 0.80, 0.60), "root"], 120, 75, 1, 30, ""],
	"cucumber": ["Cucumber", 0.65, "p_cucumbers", ["veg", 0.11, 0.024, 0, Color(0.16, 0.38, 0.14), "long"], 290, 15, 1, 9, ""],
	"zucchini": ["Zucchini", 0.45, "p_cucumbers", ["veg", 0.095, 0.022, 1, Color(0.30, 0.48, 0.20), "long"], 196, 17, 1, 9, ""],
	"eggplant": ["Eggplant", 1.1, "p_peppers", ["veg", 0.10, 0.046, 2, Color(0.22, 0.08, 0.24), "long"], 450, 25, 3, 9, ""],
	"bell_pepper": ["Bell pepper", 0.35, "p_peppers", ["veg", 0.040, 0.085, 0, Color(0.20, 0.46, 0.14), "pepper"], 150, 20, 1, 12, ""],
	"hot_pepper": ["Hot pepper", 0.08, "p_peppers", ["veg", 0.05, 0.009, 0, Color(0.78, 0.12, 0.08), "chili"], 30, 40, 1, 14, ""],
	"green_beans": ["Handful of green beans", 0.5, "p_cucumbers", ["veg", 0.065, 0.0055, 14, Color(0.34, 0.54, 0.18), "sticks"], 220, 31, 2, 8, ""],
	"pea_pods": ["Handful of pea pods", 0.6, "p_cucumbers", ["veg", 0.045, 0.008, 12, Color(0.44, 0.66, 0.24), "sticks"], 145, 81, 1, 6, ""],
	"sweet_potato": ["Sweet potato", 0.5, "p_potatoes", ["veg", 0.085, 0.034, 0, Color(0.66, 0.32, 0.20), "tuber"], 200, 86, 1, 50, ""],
	"garlic": ["Head of garlic", 0.13, "p_potatoes", ["veg", 0.024, 0.040, 0, Color(0.94, 0.91, 0.86), "bulb"], 45, 149, 1, 120, ""],
	"beet": ["Beet", 0.35, "p_roots", ["veg", 0.034, 0.064, 0, Color(0.42, 0.08, 0.20), "turnip"], 136, 43, 1, 30, ""],
	"turnip": ["Turnip", 0.45, "p_roots", ["veg", 0.040, 0.072, 1, Color(0.92, 0.88, 0.86), "turnip"], 185, 28, 1, 40, ""],
	"radishes": ["Bunch of radishes", 0.45, "p_roots", ["veg", 0.014, 0.028, 7, Color(0.80, 0.10, 0.24), "bunch"], 170, 16, 1, 12, ""],
	"rhubarb": ["Stalks of rhubarb", 0.5, "p_roots", ["veg", 0.15, 0.011, 5, Color(0.72, 0.18, 0.22), "sticks"], 210, 21, 1, 9, ""],
	"cauliflower": ["Cauliflower", 1.6, "p_greens", ["veg", 0.075, 0, 1, Color(0.94, 0.92, 0.84), "florets"], 600, 25, 4, 11, ""],
	"celery": ["Celery", 1.1, "p_greens", ["veg", 0.036, 0.30, 0, Color(0.60, 0.76, 0.38), "celery"], 450, 14, 4, 18, ""],
	"spinach": ["Bunch of spinach", 0.55, "p_greens", ["veg", 0.085, 0.20, 0, Color(0.16, 0.42, 0.16), "leaves"], 230, 23, 2, 6, ""],
	"kale": ["Bunch of kale", 0.55, "p_greens", ["veg", 0.10, 0.26, 1, Color(0.22, 0.42, 0.26), "leaves"], 230, 35, 2, 8, ""],
	"asparagus": ["Bunch of asparagus", 0.75, "p_greens", ["veg", 0.11, 0.0065, 13, Color(0.40, 0.58, 0.26), "spears"], 300, 20, 2, 7, ""],
	"leek": ["Leek", 0.4, "p_greens", ["veg", 0.17, 0.016, 0, Color(0.30, 0.50, 0.26), "leek"], 120, 61, 1, 15, ""],
	"green_onions": ["Green onions", 0.25, "p_greens", ["veg", 0.14, 0.006, 6, Color(0.32, 0.56, 0.24), "leek"], 100, 32, 1, 9, ""],
	"brussels_sprouts": ["Bag of Brussels sprouts", 1.0, "p_greens", ["veg", 0.017, 0.10, 0, Color(0.48, 0.66, 0.30), "net"], 445, 43, 4, 13, ""],
	"butternut_squash": ["Butternut squash", 2.7, "p_squash", ["veg", 0.13, 0.054, 0, Color(0.88, 0.70, 0.44), "butternut"], 1000, 45, 5, 80, ""],
	"acorn_squash": ["Acorn squash", 1.5, "p_squash", ["veg", 0.060, 0.12, 0, Color(0.12, 0.28, 0.14), "acorn"], 500, 40, 3, 70, ""],
	"mushrooms": ["Box of mushrooms", 0.55, "p_berries", ["veg", 0.022, 0.05, 0, Color(0.90, 0.84, 0.74), "box"], 227, 22, 2, 7, ""],
	# Fruit.
	"pear": ["Pear", 0.4, "p_pears", ["veg", 0.036, 0.095, 0, Color(0.72, 0.76, 0.28), "pear"], 178, 57, 1, 16, ""],
	"avocado": ["Avocado", 0.45, "p_pears", ["veg", 0.037, 0.092, 1, Color(0.14, 0.20, 0.10), "pear"], 136, 160, 1, 8, ""],
	"peach": ["Peach", 0.35, "p_peaches", ["veg", 0.036, 0, 0, Color(0.94, 0.58, 0.32), "stone"], 150, 39, 1, 8, ""],
	"apricot": ["Apricot", 0.09, "p_peaches", ["veg", 0.021, 0, 0, Color(0.96, 0.64, 0.24), "stone"], 35, 48, 1, 7, ""],
	"plum": ["Plum", 0.15, "p_peaches", ["veg", 0.024, 0, 0, Color(0.34, 0.12, 0.30), "stone"], 66, 46, 1, 9, ""],
	"mango": ["Mango", 0.75, "p_peaches", ["veg", 0.055, 0.040, 1, Color(0.90, 0.52, 0.18), "tuber"], 207, 60, 1, 9, ""],
	"cherries": ["Bag of sweet cherries", 0.95, "p_grapes", ["veg", 0.012, 0.05, 1, Color(0.42, 0.04, 0.10), "box"], 400, 63, 3, 9, ""],
	"sour_cherries": ["Box of sour cherries", 0.7, "p_grapes", ["veg", 0.010, 0.05, 1, Color(0.86, 0.10, 0.10), "box"], 300, 50, 3, 5, ""],
	"grapes": ["Bunch of grapes", 1.05, "p_grapes", ["veg", 0.013, 0, 0, Color(0.36, 0.14, 0.32), "grapes"], 460, 67, 4, 11, ""],
	"blueberries": ["Box of blueberries", 0.7, "p_berries", ["veg", 0.0075, 0.045, 0, Color(0.24, 0.30, 0.56), "box"], 300, 57, 2, 10, ""],
	"strawberries": ["Box of strawberries", 1.0, "p_berries", ["veg", 0.016, 0.06, 2, Color(0.82, 0.10, 0.12), "box"], 440, 32, 3, 5, ""],
	"raspberries": ["Box of raspberries", 0.4, "p_berries", ["veg", 0.010, 0.04, 0, Color(0.80, 0.14, 0.28), "box"], 170, 52, 1, 4, ""],
	"blackberries": ["Box of blackberries", 0.4, "p_berries", ["veg", 0.011, 0.04, 0, Color(0.18, 0.08, 0.20), "box"], 170, 43, 1, 4, ""],
	"cranberries": ["Bag of cranberries", 0.77, "p_berries", ["veg", 0.009, 0.06, 0, Color(0.66, 0.06, 0.12), "box"], 340, 46, 3, 30, ""],
	"kiwi": ["Kiwi", 0.18, "p_berries", ["veg", 0.024, 0.032, 0, Color(0.44, 0.33, 0.18), "tuber"], 69, 61, 1, 20, ""],
	"lime": ["Lime", 0.15, "p_lemons", ["veg", 0.026, 0.031, 0, Color(0.36, 0.60, 0.18), "tuber"], 60, 30, 1, 30, ""],
	"grapefruit": ["Grapefruit", 0.75, "p_oranges", ["veg", 0.053, 0, 0, Color(0.94, 0.64, 0.28), "citrus"], 236, 33, 2, 40, ""],
	"watermelon": ["Watermelon", 15.0, "p_melons", ["veg", 0.17, 0.125, 0, Color(0.24, 0.46, 0.20), "melon"], 4400, 30, 16, 20, ""],
	"cantaloupe": ["Cantaloupe", 3.2, "p_melons", ["veg", 0.075, 0.075, 1, Color(0.80, 0.68, 0.44), "melon"], 750, 34, 4, 12, ""],
	"fresh_pineapple": ["Pineapple", 3.3, "p_melons", ["veg", 0.058, 0.17, 0, Color(0.78, 0.54, 0.16), "pineapple"], 905, 50, 5, 8, ""],

	# Pasta, noodles and rice.
	"spaghetti": ["Box of spaghetti", 1.1, "g_pasta", ["pack", 0.075, 0.27, 0.045, BLUE, Color(0.94, 0.80, 0.46), "sticks"], 454, 371, 4, 0, "x"],
	"penne": ["Bag of penne", 1.05, "g_pasta", ["pouch", 0.13, 0.22, 0.06, NAVY, Color(0.94, 0.80, 0.46), "grains"], 454, 371, 4, 0, "x"],
	"macaroni": ["Box of macaroni", 1.1, "g_pasta", ["pack", 0.11, 0.18, 0.05, RED, Color(0.94, 0.80, 0.46), "rings"], 454, 371, 4, 0, "x"],
	"rotini": ["Bag of rotini", 1.05, "g_pasta", ["pouch", 0.13, 0.22, 0.06, GREEN, Color(0.94, 0.80, 0.46), "grains"], 454, 371, 4, 0, "x"],
	"bow_ties": ["Box of bow tie pasta", 1.1, "g_pasta", ["pack", 0.12, 0.2, 0.05, TEAL, Color(0.94, 0.80, 0.46), "bows"], 454, 371, 4, 0, "x"],
	"fettuccine": ["Box of fettuccine", 1.1, "g_pasta", ["pack", 0.075, 0.27, 0.045, CREAM, Color(0.94, 0.80, 0.46), "sticks"], 454, 371, 4, 0, "x"],
	"lasagna_noodles": ["Box of lasagna noodles", 1.1, "g_pasta", ["pack", 0.12, 0.27, 0.04, YELLOW, Color(0.90, 0.62, 0.30), "block"], 454, 371, 4, 0, "x"],
	"egg_noodles": ["Bag of egg noodles", 0.8, "g_pasta", ["pouch", 0.18, 0.26, 0.09, YELLOW, Color(0.94, 0.80, 0.46), "sticks"], 340, 384, 4, 0, "x"],
	"ramen": ["Pack of instant noodles", 0.2, "g_pasta", ["pouch", 0.13, 0.11, 0.03, ORANGE, Color(0.94, 0.80, 0.46), "sticks"], 85, 440, 1, 0, ""],
	"cup_noodles": ["Cup of instant noodles", 0.18, "g_pasta", ["cup", 0.048, 0.105, 0, RED, Color(0.94, 0.80, 0.46), "bowl"], 64, 455, 1, 0, ""],
	"ramen_case": ["Case of instant noodles", 2.6, "g_pasta", ["pack", 0.34, 0.13, 0.26, ORANGE, Color(0.94, 0.80, 0.46), "bowl"], 1020, 0, 1, 0, "k"],
	"rice_brown": ["Bag of brown rice", 2.05, "g_pasta", ["pouch", 0.16, 0.22, 0.07, BROWN, Color(0.72, 0.54, 0.34), "grains"], 907, 367, 10, 0, "x"],
	"rice_jasmine": ["Bag of jasmine rice", 2.05, "g_pasta", ["pouch", 0.16, 0.22, 0.07, GREEN, Color(0.95, 0.93, 0.86), "grains"], 907, 365, 10, 0, "x"],
	"rice_basmati": ["Bag of basmati rice", 2.05, "g_pasta", ["pouch", 0.16, 0.22, 0.07, PURPLE, Color(0.95, 0.93, 0.86), "grains"], 907, 360, 10, 0, "x"],
	"rice_wild": ["Bag of wild rice", 0.55, "g_pasta", ["pouch", 0.12, 0.17, 0.05, CREAM, Color(0.24, 0.16, 0.12), "grains"], 227, 357, 4, 0, "x"],
	"rice_instant": ["Box of instant rice", 0.95, "g_pasta", ["pack", 0.14, 0.19, 0.055, RED, Color(0.95, 0.93, 0.86), "bowl"], 397, 375, 8, 0, "x"],
	"rice_mix": ["Box of chicken flavored rice", 0.5, "g_pasta", ["pack", 0.12, 0.16, 0.035, ORANGE, Color(0.92, 0.76, 0.40), "bowl"], 196, 355, 3, 0, "x"],
	"rice_pouch": ["Pouch of cooked rice", 0.6, "g_pasta", ["pouch", 0.14, 0.18, 0.035, BLUE, Color(0.95, 0.93, 0.86), "bowl"], 250, 150, 1, 0, ""],
	"rice_sack": ["Big sack of rice", 20.3, "g_pasta", ["pouch", 0.36, 0.52, 0.15, CREAM, Color(0.74, 0.13, 0.10), "grains"], 9070, 365, 100, 0, "x"],
	"lentils": ["Bag of lentils", 1.05, "g_pasta", ["pouch", 0.14, 0.18, 0.05, TEAL, Color(0.60, 0.44, 0.24), "grains"], 454, 352, 6, 0, "x"],
	"dry_beans": ["Bag of dry beans", 2.05, "g_pasta", ["pouch", 0.16, 0.22, 0.07, NAVY, Color(0.80, 0.62, 0.46), "dots"], 907, 347, 12, 0, "x"],

	# What preppers store: freeze dried meals, which can be eaten dry, ...
	"fd_stew": ["Freeze dried beef stew", 0.36, "preps", ["pouch", 0.17, 0.22, 0.045, NAVY, Color(0.56, 0.28, 0.14), "bowl"], 135, 430, 2, 0, ""],
	"fd_chili_mac": ["Freeze dried chili mac", 0.37, "preps", ["pouch", 0.17, 0.22, 0.045, RED, Color(0.80, 0.36, 0.14), "bowl"], 140, 420, 2, 0, ""],
	"fd_lasagna": ["Freeze dried lasagna", 0.36, "preps", ["pouch", 0.17, 0.22, 0.045, GREEN, Color(0.84, 0.40, 0.18), "block"], 136, 450, 2, 0, ""],
	"fd_chicken_rice": ["Freeze dried chicken and rice", 0.37, "preps", ["pouch", 0.17, 0.22, 0.045, YELLOW, Color(0.94, 0.86, 0.62), "bowl"], 142, 440, 2, 0, ""],
	"fd_teriyaki": ["Freeze dried teriyaki chicken", 0.36, "preps", ["pouch", 0.17, 0.22, 0.045, TEAL, Color(0.52, 0.26, 0.12), "bowl"], 138, 410, 2, 0, ""],
	"fd_eggs": ["Freeze dried eggs with bacon", 0.27, "preps", ["pouch", 0.17, 0.22, 0.045, BLUE, Color(0.96, 0.82, 0.34), "bowl"], 96, 540, 2, 0, ""],
	"fd_granola": ["Granola with milk and blueberries", 0.35, "preps", ["pouch", 0.17, 0.22, 0.045, PURPLE, Color(0.74, 0.52, 0.28), "bowl"], 130, 460, 2, 0, ""],
	"fd_ice_cream": ["Freeze dried ice cream sandwich", 0.1, "preps", ["pouch", 0.12, 0.1, 0.025, PINK, Color(0.40, 0.25, 0.15), "block"], 28, 500, 1, 0, ""],
	# ... big cans, sealed for 25 years, ...
	"bigcan_eggs": ["Big can of powdered eggs", 2.8, "preps", ["tin", 0.078, 0.175, 0, YELLOW, Color(0.97, 0.84, 0.36), "whole"], 1000, 592, 20, 90, "cx"],
	"bigcan_milk": ["Big can of powdered milk", 4.3, "preps", ["tin", 0.078, 0.175, 0, BLUE, Color(0.95, 0.94, 0.90), "whole"], 1700, 362, 50, 90, "c"],
	"bigcan_potatoes": ["Big can of potato flakes", 2.5, "preps", ["tin", 0.078, 0.175, 0, BROWN, Color(0.94, 0.88, 0.66), "leaf"], 850, 354, 24, 90, "cx"],
	"bigcan_strawberries": ["Big can of freeze dried strawberries", 1.0, "preps", ["tin", 0.078, 0.175, 0, PINK, Color(0.80, 0.12, 0.14), "dots"], 200, 350, 10, 90, "c"],
	"bigcan_beef": ["Big can of freeze dried beef", 2.5, "preps", ["tin", 0.078, 0.175, 0, RED, Color(0.46, 0.22, 0.14), "block"], 850, 480, 24, 90, "c"],
	"bigcan_corn": ["Big can of freeze dried corn", 1.9, "preps", ["tin", 0.078, 0.175, 0, GREEN, Color(0.96, 0.80, 0.26), "dots"], 600, 370, 16, 90, "c"],
	"bigcan_stew": ["Big can of freeze dried beef stew", 2.7, "preps", ["tin", 0.078, 0.175, 0, NAVY, Color(0.56, 0.28, 0.14), "bowl"], 950, 430, 14, 90, "c"],
	"bigcan_rice": ["Big can of white rice", 6.0, "preps", ["tin", 0.078, 0.175, 0, CREAM, Color(0.74, 0.13, 0.10), "grains"], 2450, 365, 50, 90, "cx"],
	"bigcan_wheat": ["Big can of wheat", 6.1, "preps", ["tin", 0.078, 0.175, 0, BROWN, Color(0.86, 0.66, 0.34), "grains"], 2500, 340, 50, 90, "cx"],
	"bigcan_beans": ["Big can of pinto beans", 5.6, "preps", ["tin", 0.078, 0.175, 0, TEAL, Color(0.80, 0.60, 0.42), "dots"], 2250, 347, 46, 90, "cx"],
	"bigcan_oats": ["Big can of rolled oats", 3.1, "preps", ["tin", 0.078, 0.175, 0, BLUE, Color(0.90, 0.80, 0.60), "grains"], 1150, 379, 25, 90, "c"],
	"bigcan_crackers": ["Big can of pilot crackers", 3.9, "preps", ["tin", 0.078, 0.175, 0, GREEN, Color(0.88, 0.70, 0.42), "slices"], 1500, 420, 60, 90, "c"],
	# ... bars and biscuits, ...
	"ration_bar": ["Emergency ration bar", 1.65, "preps", ["pack", 0.13, 0.05, 0.1, Color(0.78, 0.79, 0.80), Color(0.88, 0.44, 0.12), "block"], 720, 500, 9, 0, ""],
	"survival_crackers": ["Tin of survival crackers", 7.8, "preps", ["tin", 0.115, 0.34, 0.105, Color(0.36, 0.38, 0.24), Color(0.86, 0.66, 0.36), "slices"], 3180, 430, 40, 60, "c"],
	"hardtack": ["Bag of hardtack", 0.55, "preps", ["pouch", 0.13, 0.17, 0.05, CREAM, Color(0.82, 0.64, 0.38), "slices"], 225, 390, 6, 0, ""],
	"pemmican": ["Pemmican bar", 0.25, "preps", ["pack", 0.05, 0.03, 0.12, RED, Color(0.40, 0.18, 0.12), "block"], 100, 560, 2, 0, ""],
	"protein_bar": ["Protein bar", 0.15, "preps", ["pack", 0.045, 0.025, 0.13, NAVY, Color(0.46, 0.28, 0.16), "block"], 60, 370, 1, 0, ""],
	"honey": ["Jar of honey", 1.5, "g_jars", ["jar", 0.040, 0.14, 0, "gold"], 454, 304, 16, 0, "j"],
	# ... and buckets.
	"food_bucket": ["Bucket of emergency meals", 7.6, "preps", ["pail", 0.15, 0.37, 0, RED, Color(0.80, 0.50, 0.22), "bowl"], 2140, 0, 1, 0, "k"],
	"bucket_rice": ["Bucket of rice", 26.6, "preps", ["pail", 0.15, 0.37, 0, BLUE, Color(0.95, 0.93, 0.86), "grains"], 11300, 365, 125, 0, "x"],
	"bucket_beans": ["Bucket of dry beans", 25.8, "preps", ["pail", 0.15, 0.37, 0, TEAL, Color(0.80, 0.60, 0.42), "dots"], 10900, 347, 120, 0, "x"],
	"bucket_wheat": ["Bucket of wheat", 26.6, "preps", ["pail", 0.15, 0.37, 0, BROWN, Color(0.86, 0.66, 0.34), "grains"], 11300, 340, 125, 0, "x"],
	"bucket_pasta": ["Bucket of macaroni", 13.6, "preps", ["pail", 0.15, 0.37, 0, YELLOW, Color(0.94, 0.80, 0.46), "rings"], 5400, 371, 60, 0, "x"],
	"bucket_oats": ["Bucket of rolled oats", 12.6, "preps", ["pail", 0.15, 0.37, 0, GREEN, Color(0.90, 0.80, 0.60), "grains"], 4900, 379, 110, 0, ""],

	# MREs, and what is in them.
	"mre": ["MRE", 1.65, "preps", ["pouch", 0.2, 0.29, 0.055, TAN, Color(0.16, 0.12, 0.09), "!MRE"], 620, 0, 1, 0, "k"],
	"mre_chili": ["Pouch of chili with beans", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.46, 0.16, 0.08), "bowl"], 227, 112, 1, 0, ""],
	"mre_stew": ["Pouch of beef stew", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.56, 0.28, 0.14), "bowl"], 227, 95, 1, 0, ""],
	"mre_ravioli": ["Pouch of beef ravioli", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.88, 0.40, 0.16), "slices"], 227, 115, 1, 0, ""],
	"mre_spaghetti": ["Pouch of spaghetti with beef", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.86, 0.34, 0.14), "bowl"], 227, 110, 1, 0, ""],
	"mre_chicken_rice": ["Pouch of chicken and rice", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.94, 0.86, 0.62), "bowl"], 227, 108, 1, 0, ""],
	"mre_tuna": ["Pouch of lemon pepper tuna", 0.28, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.84, 0.70, 0.58), "fish"], 113, 115, 1, 0, ""],
	"mre_tortellini": ["Pouch of cheese tortellini", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.92, 0.72, 0.32), "rings"], 227, 112, 1, 0, ""],
	"mre_meatballs": ["Pouch of meatballs", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.50, 0.24, 0.14), "dots"], 227, 135, 1, 0, ""],
	"mre_burrito": ["Pouch of chicken burrito bowl", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.78, 0.50, 0.22), "bowl"], 227, 122, 1, 0, ""],
	"mre_chili_mac": ["Pouch of chili and macaroni", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.84, 0.44, 0.16), "bowl"], 227, 128, 1, 0, ""],
	"mre_pizza": ["Slice of pepperoni pizza", 0.28, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.86, 0.50, 0.20), "block"], 113, 290, 1, 0, ""],
	"mre_hash": ["Pouch of hash browns with bacon", 0.53, "preps", ["pouch", 0.12, 0.18, 0.022, TAN, Color(0.82, 0.60, 0.30), "bowl"], 227, 130, 1, 0, ""],
	"mre_crackers": ["Pack of MRE crackers", 0.11, "preps", ["pouch", 0.1, 0.1, 0.016, TAN, Color(0.88, 0.70, 0.42), "slices"], 38, 460, 1, 0, ""],
	"mre_cheese": ["Cheese spread", 0.12, "preps", ["pouch", 0.05, 0.11, 0.012, TAN, Color(0.96, 0.66, 0.16), "block"], 43, 420, 1, 0, ""],
	"mre_peanut_butter": ["Packet of peanut butter", 0.12, "preps", ["pouch", 0.05, 0.11, 0.012, TAN, Color(0.62, 0.38, 0.16), "block"], 43, 590, 1, 0, ""],
	"mre_pound_cake": ["Pound cake", 0.19, "preps", ["pouch", 0.09, 0.11, 0.024, TAN, Color(0.92, 0.76, 0.44), "block"], 71, 410, 1, 0, ""],
	"mre_cookies": ["MRE cookies", 0.16, "preps", ["pouch", 0.09, 0.11, 0.02, TAN, Color(0.62, 0.40, 0.20), "slices"], 57, 480, 1, 0, ""],
	"mre_trail_mix": ["Pack of trail mix", 0.16, "preps", ["pouch", 0.09, 0.12, 0.02, TAN, Color(0.62, 0.38, 0.20), "grains"], 57, 500, 1, 0, ""],
	"mre_fruit": ["Pouch of apple pieces", 0.31, "preps", ["pouch", 0.11, 0.15, 0.02, TAN, Color(0.92, 0.80, 0.44), "whole"], 127, 85, 1, 0, ""],
	"mre_candy": ["Pack of candy", 0.11, "preps", ["pouch", 0.07, 0.09, 0.014, TAN, Color(0.78, 0.16, 0.16), "dots"], 36, 480, 1, 0, ""],
}

## What comes out of a pack: [name of the menu or "", [id, ...]] for each of its menus.
const PACKS := {
	"mre": [
		["chili with beans", ["mre_chili", "mre_crackers", "mre_cheese", "mre_pound_cake", "mre_candy", "mre_fruit"]],
		["beef stew", ["mre_stew", "mre_crackers", "mre_peanut_butter", "mre_cookies", "mre_trail_mix"]],
		["beef ravioli", ["mre_ravioli", "mre_crackers", "mre_cheese", "mre_cookies", "mre_trail_mix"]],
		["spaghetti", ["mre_spaghetti", "mre_crackers", "mre_cheese", "mre_pound_cake", "mre_candy", "mre_fruit"]],
		["chicken and rice", ["mre_chicken_rice", "mre_crackers", "mre_peanut_butter", "mre_trail_mix", "mre_candy"]],
		["lemon pepper tuna", ["mre_tuna", "mre_crackers", "mre_peanut_butter", "mre_pound_cake", "mre_trail_mix", "mre_fruit"]],
		["cheese tortellini", ["mre_tortellini", "mre_crackers", "mre_peanut_butter", "mre_cookies", "mre_fruit"]],
		["meatballs", ["mre_meatballs", "mre_crackers", "mre_cheese", "mre_cookies", "mre_candy"]],
		["chicken burrito bowl", ["mre_burrito", "mre_crackers", "mre_cheese", "mre_trail_mix", "mre_pound_cake"]],
		["chili and macaroni", ["mre_chili_mac", "mre_crackers", "mre_peanut_butter", "mre_pound_cake", "mre_candy"]],
		["pepperoni pizza", ["mre_pizza", "mre_crackers", "mre_cheese", "mre_cookies", "mre_trail_mix", "mre_fruit"]],
		["hash browns with bacon", ["mre_hash", "mre_crackers", "mre_peanut_butter", "mre_trail_mix", "mre_fruit"]],
	],
	"ration_carton": [["", ["mre", "mre", "mre", "mre", "mre", "mre", "mre", "mre", "mre", "mre", "mre", "mre"]]],
	"food_bucket": [["", ["fd_stew", "fd_stew", "fd_chili_mac", "fd_chili_mac", "fd_lasagna", "fd_lasagna", "fd_chicken_rice", "fd_chicken_rice", "fd_teriyaki", "fd_teriyaki",
		"fd_eggs", "fd_eggs", "fd_eggs", "fd_granola", "fd_granola", "fd_granola"]]],
	"ramen_case": [["", ["ramen", "ramen", "ramen", "ramen", "ramen", "ramen", "ramen", "ramen", "ramen", "ramen", "ramen", "ramen"]]],
}

## What a fluid ounce of a drink gives, and how many days it keeps (0: for years).
const DRINKS := {
	"soda": [11.7, 0], "energy": [13.1, 0], "weed_soda": [11.7, 0], "beer": [12.8, 0], "wine": [25.0, 0], "milk": [18.4, 3], "juice": [14.0, 9], "cream": [39.0, 4], "shake": [36.0, 1],
}

## Seconds the game has been played, asleep or awake, by which food gets older. ThingsKept has it on the disk.
static var clock := 0.0
## What Items wants to know about the things in MORE: id -> {"n", "lb", "shelf", "look"}.
static var kinds := _kinds()


static func _kinds() -> Dictionary:
	var out := {}
	for id: String in MORE:
		var m: Array = MORE[id]
		out[id] = {"n": m[0], "lb": m[1], "shelf": m[2], "look": m[3]}
	return out


## [grams, calories per 100 grams, portions, days, kind] of a food, or [].
static func of(id: String) -> Array:
	if id in [Fish.ID, Fish.CUT]:
		return [200.0, Fish.LEAN, 1, 2, "r"]
	return FOOD[id] if FOOD.has(id) else (MORE[id] as Array).slice(4) if MORE.has(id) else []


## The same of one thing: every fish has another weight.
static func facts(it: Dictionary) -> Array:
	return Fish.food(it) if Fish.is_a(it) else of(it.id)


static func has(id: String) -> bool:
	return id in [Fish.ID, Fish.CUT] or FOOD.has(id) or MORE.has(id)


static func is_a(id: String, kind: String) -> bool:
	var f := of(id)
	return not f.is_empty() and String(f[4]).contains(kind)


## Is it something to drink that has calories?
static func drink(it: Dictionary) -> bool:
	return is_a(it.id, "d") or (ItemKinds.VESSELS.has(it.id) and DRINKS.has(Items.liquid(it).k))


static func edible(it: Dictionary) -> bool:
	return has(it.id) or drink(it)


## A can nobody has opened.
static func shut(it: Dictionary) -> bool:
	return is_a(it.id, "c") and not it.has("open") and not it.has("cooked")


## Raw meat and eggs.
static func raw(it: Dictionary) -> bool:
	return is_a(it.id, "r") and not it.has("cooked")


## Nobody can eat it before it is cooked (Cooking).
static func uncooked(it: Dictionary) -> bool:
	return is_a(it.id, "x") and not it.has("cooked")


## Several foods in one pack, which only has to be torn open.
static func pack(it: Dictionary) -> bool:
	return PACKS.has(it.id)


## Which menu of its kind a pack is: [name, [id, ...]].
static func menu(it: Dictionary) -> Array:
	var all: Array = PACKS[it.id]
	return all[posmod(_lot(it) if it.has("of") else int(it.get("v", 0)), all.size())]


## The things in a pack. A carton of MREs has each menu once.
static func parts(it: Dictionary) -> Array:
	var ids: Array = menu(it)[1]
	return range(ids.size()).map(func(q): return Items.make(ids[q], ({"v": q} if PACKS.has(ids[q]) else {}).merged({"q": Stars.of(it)})))


## A number of its own for each thing that was part of the furniture.
static func _lot(it: Dictionary) -> int:
	return hash([it.id, it.of.get("r", 0), it.of.get("n", 0)])


static func portions(it: Dictionary) -> int:
	return int(it.get("left", facts(it)[2]))


const RICH := [0.93, 1.0, 1.08]      ## how much there is in food of each quality


## (The stars of a fish say how big it is: that is in its weight already.)
static func rich(it: Dictionary) -> float:
	return 1.0 if Fish.is_a(it) else Stars.by(it, RICH)


## Calories in all that is left of it.
static func calories(it: Dictionary) -> float:
	if pack(it):
		return parts(it).reduce(func(sum, p): return sum + calories(p), 0.0)
	var f := facts(it)
	if f.is_empty():
		var l := Items.liquid(it)
		return float(l.oz) * float(DRINKS[l.k][0]) if DRINKS.has(l.k) else 0.0
	return float(f[0]) * float(f[1]) / 100.0 * portions(it) / float(f[2]) * int(it.get("n", 1)) * (BURNT if it.has("burnt") else 1.0) * rich(it)


## Pounds that are gone from it.
static func eaten(it: Dictionary) -> float:
	if not it.has("left"):
		return 0.0
	var f := facts(it)
	return 0.0 if f.is_empty() else float(f[0]) / GRAMS * (1.0 - portions(it) / float(f[2]))


# ------------------------------------------------------------------ fresh and rotten

## Days it keeps from the day its age counts, or 0 if it keeps for years.
static func keeps(it: Dictionary) -> float:
	if it.has("cooked"):
		return Cooking.KEEPS * Stars.by(it, Stars.KEEPS)
	var f := facts(it)
	if f.is_empty():
		return float(DRINKS.get(Items.liquid(it).k, [0, 0])[1]) if ItemKinds.VESSELS.has(it.id) else 0.0
	return 0.0 if not it.has("open") and (String(f[4]).contains("c") or String(f[4]).contains("j")) else float(f[3]) * (1.0 if Fish.is_a(it) else Stars.by(it, Stars.KEEPS))


## How many days old it is. Everything that was there from the start has an age of its own, always the same.
static func age(it: Dictionary) -> float:
	if it.has("cooked"):
		return maxf(clock - float(it.cooked), 0.0) / DAY * PACE
	if it.has("open") and not is_a(it.id, "d"):
		return maxf(clock - float(it.open), 0.0) / DAY * PACE
	if it.has("born"):
		return maxf(clock - float(it.born), 0.0) / DAY * PACE
	var n := _lot(it) if it.has("of") else hash([it.id, int(it.get("v", 0))])
	return lerpf(FOUND[0], FOUND[1], posmod(n, 997) / 996.0) + clock / DAY * PACE


## 0 fresh, 1 a little old, 2 rotten.
static func stage(it: Dictionary) -> int:
	if it.has("spoiled"):
		return 2
	var days := keeps(it)
	if days <= 0.0:
		return 0
	var part := age(it) / days
	return 2 if part >= ROTTEN_AT else 1 if part >= OLD_AT else 0


# ------------------------------------------------------------------ in words

static func say(kcal: float) -> String:
	return "%d cal" % roundi(kcal)


## For the lists: "225 cal, rotten".
static func note(it: Dictionary) -> String:
	var out := say(calories(it))
	if it.has("open") and is_a(it.id, "c"):
		out += ", open"
	if it.has("burnt"):
		out += ", burnt"
	if stage(it) > 0:
		out += ", " + CALLED[stage(it)]
	elif it.has("done") and not it.has("cooked"):
		out += ", " + Cooking.how_far(it)
	elif raw(it):
		out += ", raw"
	return out


## A line about the food somebody looks at in the lists. can: what they have to open it with, "" for nothing.
static func about(it: Dictionary, tool := "") -> String:
	var out := "%s: %s" % [Items.title(it), Fish.about(it) + say(calories(it)).replace(" cal", " calories")]
	if pack(it):
		var names := {}
		for p: Dictionary in parts(it):
			var n: String = Items.info(p.id).n
			for word: String in ["Pouch of ", "Pack of ", "Packet of ", "Slice of ", "Freeze dried ", "MRE "]:
				n = n.trim_prefix(word)
			n = n if n == "MRE" else n.to_lower()
			names[n] = int(names.get(n, 0)) + 1
		return out + ".  In it: %s." % (("%d MREs, all different" % parts(it).size()) if names.has("MRE") else ", ".join(names.keys().map(func(n): return n if names[n] == 1 else "%d x %s" % [names[n], n])))
	var f := facts(it)
	if not f.is_empty() and portions(it) > 1:
		out += ", %d portions" % portions(it)
	if shut(it):
		return out + (".  Opens with your %s." % String(Items.info(tool).n).to_lower() if tool != "" else ".  You need a can opener or a knife to open it.") + ("  A knife can slip." if tool in KNIVES else "")
	if it.has("burnt"):
		return out + ".  Burnt: some of it is only coal."
	var how := Cooking.tip(it)
	if uncooked(it):
		return out + (".  Cook it first.  %s." % how if how != "" else ".  Has to be cooked before anybody can eat it.")
	if stage(it) == 2:
		return out + ".  Rotten: it will make you sick."
	if stage(it) == 1:
		return out + ".  A little old: rotten in %s." % _time((keeps(it) * ROTTEN_AT - age(it)))
	if raw(it):
		out += ".  Raw: it can make you sick" + (".  " + how if how != "" else "")
	elif how != "" and keeps(it) <= 0.0:
		out += ".  " + how
	if keeps(it) > 0.0:
		return out + ".  Fresh for %s." % _time(keeps(it) - age(it))
	return out + "."


## How long so many days are in the time of the game.
static func _time(days: float) -> String:
	var h := days * 24.0 / PACE
	return "%d days" % roundi(h / 24.0) if h >= 47.0 else "%d hours" % roundi(h) if h >= 1.5 else "an hour" if h > 0.6 else "a few minutes"


# ------------------------------------------------------------------ eating

## What to press the button for: "Open", "Eat", "Drink" or "" for things that are no food.
static func verb(it: Dictionary) -> String:
	return "" if not edible(it) else "Cut into fillets" if Fish.cuts(it) else "Open" if shut(it) or pack(it) else "Drink" if drink(it) else "Eat"


## What one of them carries to open a can with: a can opener before any knife, the best of its kind. {} for nothing.
static func opener(have: Array) -> Dictionary:
	return Stars.best(have, [OPENER] + KNIVES)


## Why nobody can eat it at all, or "".
static func why_not(it: Dictionary) -> String:
	if not edible(it):
		return "That is no food."
	if uncooked(it):
		return "That has to be cooked first: on a stove or a campfire."
	return ""


## The next portion: {"kcal", "lb" in the stomach, "bad": how much it upsets it (BodyHealth.eat_spoiled), "secs"}.
static func bite(it: Dictionary) -> Dictionary:
	var f := facts(it)
	var kcal := 0.0
	var grams := 0.0
	if f.is_empty():
		var l := Items.liquid(it)
		var oz := minf(float(l.oz), GULP)
		kcal = oz * float(DRINKS[l.k][0])
		grams = oz * OUNCE
	else:
		grams = float(f[0]) / float(f[2])
		kcal = grams * float(f[1]) / 100.0 * (BURNT if it.has("burnt") else 1.0) * rich(it)
		grams *= Cooking.gain(it)
	# (Drinks are soon gone from the stomach.)
	return {"kcal": kcal, "lb": grams / GRAMS * (0.35 if drink(it) else 1.0), "bad": [0.0, 0.3, 1.0][stage(it)] if stage(it) > 0 else 0.5 if raw(it) else 0.0,
		"secs": clampf(1.5 + grams / (110.0 if drink(it) else 60.0), 2.0, 7.0)}


## Takes the next portion off. True if nothing is left of it (bottles stay).
static func take_bite(it: Dictionary) -> bool:
	var f := facts(it)
	if f.is_empty():
		Items.pour_out(it, GULP)
		return false
	var left := portions(it) - 1
	if left <= 0:
		return true
	it["left"] = left
	if is_a(it.id, "j") and not it.has("open"):
		it["open"] = clock
	return false
