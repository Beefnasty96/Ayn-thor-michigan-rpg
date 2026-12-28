"""More pieces, part 1: underwear, shirts, dresses, suits for the whole body, pants and skirts. Read catalog.py first; it brings
these files in at its end, so that the pieces there keep their pictures' numbers."""
from catalog import C, DESERT, GOLD, LEAVES, LIME, SAFETY, STEEL, WOODLAND, add, dark, do
from fabrics import (WHITE, badge, buttons, camo, cargo, chest_band, cuff, denim, digital, dots, flowers, hem, knit, leather, nordic, panel, pants_front, part, plaid, plain, pocket, quilt, rgb, seam,
                     shiny, side_stripe, sleeves, stamp, stripes, tape, tie, tie_dye, yoke, zipper)
from prints import (argyle, belt, blocks, cables, cap_of, chain, checks, flames, fuzzy, galaxy, herringbone, patches, placket, ribs_across, sash, scales, sequins, shirt_front, skeleton, splashes,
                    spots, stars, suspenders, tiger)

LEO, LEO_DARK, COW = rgb("b98a4e"), rgb("2c1d12"), rgb("d8d4ca")
LEOPARD = (spots, LEO, LEO_DARK)
ARMY = [rgb("767760"), rgb("4e5241"), rgb("a29b7c")]
NAVY_CAMO = [rgb("4a5868"), rgb("262f3d"), rgb("8a97a3")]
GOLDEN, TROOPER = rgb("a8842c"), rgb("2a3f63")


def table(shape, rows, tags="", finish=(), **more):
    """Many pieces of one shape: (name, steps, tags[, {made, thick, sex}]). `finish` are steps they all end with."""
    for name, steps, t, *k in rows:
        steps = steps if isinstance(steps, list) else [steps]
        add(name, shape, do(*steps, *finish), f"{tags} {t}", **(more | (k[0] if k else {})))


# ==================================================================== next to the skin
for n in ("White", "Gray", "Black"):
    add(f"{n} undershirt", "undershirt", do((plain, C[n], 0.03), (hem, dark(C[n], 0.88), {"wide": 0.010})), "under winter work")
add("Ribbed undershirt", "undershirt", do((stripes, C["White"], dark(C["White"], 0.9), 0.012, 0.4, {"up": True})), "under home")
for n, col in (("White", C["Cream"]), ("Gray", C["Gray"]), ("Black", C["Black"]), ("Red", C["Red"]), ("Navy", C["Navy"])):
    waffle = do((knit, col, 0.014, 0.12), (cuff, dark(col, 0.85), 0.03))
    add(f"{n} thermal undershirt", "thermal_top", waffle, "under winter hunter work", made="thermal")
    add(f"{n} long johns", "long_johns", waffle, "under winter hunter work", made="thermal")
add("Camo thermal undershirt", "thermal_top", do((camo, LEAVES)), "under hunter")
add("Camo long johns", "long_johns", do((camo, LEAVES)), "under hunter")
add("Merino undershirt", "thermal_top", do((plain, C["Charcoal"], 0.03)), "under winter snow", made="wool", thick=0.8)
add("Merino long johns", "long_johns", do((plain, C["Charcoal"], 0.03)), "under winter snow", made="wool", thick=0.8)
for n, col in (("Red", C["Red"]), ("Cream", C["Cream"]), ("Gray", C["Gray"])):
    add(f"{n} union suit", "union_suit", do((knit, col, 0.014, 0.12), (buttons, WHITE), (cuff, dark(col, 0.85), 0.03)), "under winter farm miner", made="thermal")
add("Heated union suit", "union_suit", do((plain, C["Black"], 0.03), (seam, C["Red"]), (badge, C["Red"], {"r": 0.010})), "under snow", made="fleece", thick=1.6)
table("boxers", [
    ("White boxers", (plain, C["White"]), ""), ("Plaid boxers", (plaid, C["Blue"], C["Navy"], WHITE, 0.05), ""), ("Heart boxers", (dots, C["White"], C["Red"], 0.05, 0.25), ""),
    ("Smiley boxers", (dots, C["Navy"], C["Yellow"], 0.06, 0.32), ""), ("Striped boxers", (stripes, C["White"], C["Sky blue"], 0.03, 0.5, {"up": True}), "")], "under home", [(hem, C["Gray"], {"wide": 0.014})], made="cotton")
table("tights", [
    ("Black tights", (plain, C["Black"]), "office church student"), ("Tan tights", (plain, rgb("9a7452")), "office church"), ("White tights", (plain, C["White"]), "church medical"),
    ("Red striped tights", (stripes, C["White"], C["Red"], 0.05), "party elf"), ("Purple striped tights", (stripes, C["Black"], C["Purple"], 0.05), "witch party"),
    ("Wool tights", (knit, C["Charcoal"]), "winter student", {"made": "wool", "thick": 0.7})], "under")

# ==================================================================== t-shirts
for n, base, what, ink, t in (
        ("Moose t-shirt", "Brown", "MOOSE", "Cream", "hunter tourist"), ("Black bear t-shirt", "Forest green", "BEAR", "Black", "hunter tourist"), ("Lone wolf t-shirt", "Black", "WOLF", "Gray", "rock biker"), ("Cat person t-shirt", "Lavender", "CAT", "Black", "home student"),
        ("Snake t-shirt", "Black", "SNAKE", "Green", "rock"), ("Rooster t-shirt", "Cream", "ROOSTER", "Red", "farm"), ("Turtle t-shirt", "Mint", "TURTLE", "Forest green", "summer"), ("Maple leaf t-shirt", "White", "MAPLE", "Red", "tourist"),
        ("White oak t-shirt", "Olive", "OAK", "Cream", "tourist"), ("Sunshine t-shirt", "Sky blue", "SUN", "Yellow", "summer hippie"), ("Moon t-shirt", "Navy", "MOON", "Cream", "hippie student"), ("Harbor t-shirt", "White", "ANCHOR", "Navy", "fisher tourist"),
        ("Guitar t-shirt", "Maroon", "GUITAR", "Mustard", "rock"), ("Lumberjack games t-shirt", "Red", "AXES", "White", "lumberjack sport"), ("Morel hunter t-shirt", "Tan", "MUSHROOM", "Brown", "hippie tourist"), ("Ghost t-shirt", "Purple", "GHOST", "White", "student rock"),
        ("Alien t-shirt", "Black", "ALIEN", "Green", "student rock"), ("Coffee first t-shirt", "Gray", "COFFEE", "Brown", "home office"), ("Pizza t-shirt", "Yellow", "PIZZA", "Red", "student home"), ("Snow day t-shirt", "Teal", "SNOW", "White", "winter"),
        ("Lighthouse t-shirt", "Navy", "LIGHTHOUSE", "White", "tourist"), ("Mackinac bridge t-shirt", "Orange", "BRIDGE", "Navy", "tourist"), ("Trillium t-shirt", "Forest green", "TRILLIUM", "White", "hippie tourist"), ("Canoe trip t-shirt", "Rust", "CANOE", "Cream", "tourist fisher"),
        ("Band camp t-shirt", "Blue", "NOTE", "White", "student"), ("Cactus t-shirt", "Peach", "CACTUS", "Forest green", "summer"), ("King t-shirt", "Black", "CROWN", "Mustard", "party"), ("Ace of spades t-shirt", "White", "SPADE", "Black", "rock biker"),
        ("Cherry festival t-shirt", "White", "CHERRY", "Red", "tourist summer"), ("Robin t-shirt", "Sky blue", "ROBIN", "Rust", "tourist home"), ("Peace t-shirt", "White", "PEACE", "Purple", "hippie"), ("Saturn t-shirt", "Navy", "PLANET", "Orange", "student"),
        ("Physics club t-shirt", "Green", "ATOM", "White", "student lab"), ("Fallout shelter t-shirt", "Yellow", "NUKE", "Black", "rock"), ("Archery t-shirt", "White", "TARGET", "Red", "sport hunter"), ("Watching you t-shirt", "Black", "EYE", "White", "rock"),
        ("Banana t-shirt", "Teal", "BANANA", "Yellow", "student summer"), ("Chili cook-off t-shirt", "Black", "FLAME", "Orange", "food home"), ("I want to believe t-shirt", "Charcoal", "UFO", "Mint", "student rock"), ("Backyard football t-shirt", "Rust", "FOOTBALL", "White", "sport"),
        ("Hockey night t-shirt", "Red", "STICKS", "White", "sport"), ("Tractor pull t-shirt", "Green", "TRACTOR", "Yellow", "farm"), ("Dinosaur t-shirt", "Orange", "DINO", "Forest green", "home student"), ("Bigfoot t-shirt", "Olive", "BIGFOOT", "Black", "hunter tourist"),
        ("Crossbones t-shirt", "Black", "BONES", "White", "rock biker"), ("Blood drive t-shirt", "White", "DROP", "Red", "home"), ("Lucky t-shirt", "Forest green", "CLOVER", "Mint", "party"), ("Yin yang t-shirt", "Gray", "YIN", "Black", "hippie"), ("Rubber duck t-shirt", "Sky blue", "DUCK", "Yellow", "home"),
        ("906 t-shirt", "Forest green", "906", "Mustard", "tourist"), ("Troll t-shirt", "Brown", "TROLL", "Mint", "tourist"), ("Fudgie t-shirt", "Pink", "FUDGIE", "Brown", "tourist"), ("Paczki day t-shirt", "Purple", "PACZKI|DAY", "White", "home food"),
        ("Lake effect t-shirt", "Navy", "LAKE|EFFECT", "Sky blue", "winter tourist"), ("Number one mom t-shirt", "Pink", "#1|MOM", "Maroon", "home"), ("World's worst golfer t-shirt", "White", "FORE!", "Green", "golf"), ("Not today t-shirt", "Black", "NOT|TODAY", "Red", "rock"),
        ("Go away t-shirt", "Gray", "GO|AWAY", "Black", "home rock"), ("Bingo t-shirt", "Red", "BINGO", "White", "home church"), ("Nap champion t-shirt", "Navy", "NAP|CHAMP", "Cream", "home"), ("Potholes t-shirt", "Orange", "FIX THE|ROADS", "Black", "construction"),
        ("Zombie run t-shirt", "Lavender", "5K|RUN", "Black", "gym sport"), ("Local 313 t-shirt", "Navy", "LOCAL|313", "Yellow", "work mechanic")):
    add(n, "tee", do((plain, C[base]), (hem, dark(C[base], 0.8), {"wide": 0.014}), (stamp, what, C[ink])), "casual " + t)
table("tee", [
    ("Tuxedo t-shirt", [(plain, C["Black"]), (shirt_front,)], "party"), ("Skeleton t-shirt", (skeleton,), "rock costume"), ("Galaxy t-shirt", (galaxy,), "student hippie"), ("Leopard t-shirt", LEOPARD, "party rock"),
    ("Paint-splattered t-shirt", (splashes, C["White"], [C["Red"], C["Blue"], C["Yellow"], C["Green"]]), "painter work home"), ("Sunset t-shirt", (blocks, C["Purple"], C["Orange"], C["Yellow"]), "summer beach"),
    ("Retro block t-shirt", (blocks, C["Mustard"], C["Rust"], C["Brown"]), "student"), ("Beach block t-shirt", (blocks, C["Teal"], C["White"], C["Peach"]), "summer beach"), ("Fire and ice tie-dye t-shirt", (tie_dye, [C["Red"], C["Sky blue"], WHITE]), "hippie"),
    ("Green tie-dye t-shirt", (tie_dye, [C["Forest green"], C["Yellow"], WHITE]), "hippie"), ("Purple tie-dye t-shirt", (tie_dye, [C["Purple"], C["Hot pink"], WHITE]), "hippie")], "casual", made="cotton")
for n in ("Purple", "Cream", "Rust", "Brown", "Mint", "Charcoal"):
    add(f"{n} pocket t-shirt", "tee", do((plain, C[n]), (pocket, 0.085, 1.29, 0.07, 0.075, {"both": False})), "casual work")
table("sleeveless", [
    ("Gray muscle shirt", [(plain, C["Gray"]), (stamp, "GYM", C["Red"])], "gym"), ("Black muscle shirt", (plain, C["Black"]), "gym rock"), ("Striped muscle shirt", (stripes, C["Red"], C["White"], 0.05), "party farm"), ("Camo muscle shirt", (camo, WOODLAND), "hunter farm"),
    ("Sleeveless flannel shirt", [(plaid, C["Red"], C["Black"]), (buttons,)], "farm rock"), ("Sleeveless denim shirt", [(denim, rgb("6483a0"), 0.2), (buttons, STEEL)], "biker rock farm")], "casual summer")
for n, a, b, t in (("Green basketball jersey", "Green", "White", "3"), ("Purple basketball jersey", "Purple", "Yellow", "24"), ("Track team singlet", "Maroon", "White", "MI"), ("Wrestling singlet top", "Navy", "Red", "W")):
    add(n, "tank", do((plain, C[a]), (panel, C[b], 0.025), (hem, C[b]), (stamp, t, C[b])), "sport gym", made="mesh", thick=1.4)

# ==================================================================== long sleeves
for n, a, b in (("Gray", "Gray", "White"), ("Navy", "Navy", "Cream"), ("Rust", "Rust", "Cream"), ("Forest green", "Forest green", "Tan"), ("Cream", "Cream", "Brown")):
    add(f"{n} henley", "tee_long", do((plain, C[a]), (placket, C[b]), (cuff, dark(C[a], 0.8), 0.02)), "casual work farm winter")
table("tee_long", [
    ("Navy striped long sleeve shirt", (stripes, C["White"], C["Navy"], 0.045), "casual student sailor"), ("Red striped long sleeve shirt", (stripes, C["White"], C["Red"], 0.045), "casual student pirate"),
    ("Mime shirt", (stripes, C["White"], C["Black"], 0.045), "mime"), ("Convict shirt", (stripes, C["White"], C["Charcoal"], 0.13), "costume prison"), ("Moto long sleeve shirt", [(plain, C["Black"]), (stamp, "BOLT", C["Orange"])], "biker rock motocross"),
    ("Ski team long sleeve shirt", [(plain, C["Navy"]), (stamp, "SNOW", WHITE)], "snow sport"), ("Surf Lake Michigan shirt", [(plain, C["White"]), (stamp, "WAVE", C["Teal"])], "casual summer"), ("Black metal long sleeve shirt", [(plain, C["Black"]), (stamp, "SKULL", WHITE)], "rock"),
    ("Deer season shirt", [(plain, C["Brown"]), (stamp, "DEER", C["Orange"])], "hunter casual"), ("Skeleton long sleeve shirt", (skeleton,), "costume rock")])
for n, a, b, num, what in (("Hound Dogs hockey jersey", "Red", "White", "9", "WOLF"), ("Lakeshore hockey jersey", "Black", "Orange", "27", "WAVE"), ("Copper Country hockey jersey", "Mustard", "Black", "12", "AXES"), ("Soo hockey jersey", "Sky blue", "Navy", "66", "ANCHOR"),
                           ("Flint hockey jersey", "Orange", "Navy", "81", "FLAME"), ("Goon squad hockey jersey", "Purple", "White", "99", "SKULL")):
    add(n, "big_jersey", do((plain, C[a]), (chest_band, C[b], {"y": 0.93, "high": 0.06}), (chest_band, C[b], {"y": 9.0, "high": 0.10}), (stamp, what, C[b], {"size": 0.19}), (stamp, num, C[b], {"back": True, "size": 0.28})), "hockey sport casual")
for n, a, b, num in (("Detroit football jersey", "Sky blue", "Gray", "97"), ("Ann Arbor football jersey", "Navy", "Mustard", "21"), ("East Lansing football jersey", "Forest green", "White", "10"), ("Kalamazoo football jersey", "Brown", "Mustard", "44"),
                     ("Big Rapids football jersey", "Maroon", "Mustard", "55"), ("Practice football jersey", "White", "Red", "00")):
    add(n, "big_jersey", do((plain, C[a]), (chest_band, C[b], {"y": 9.0, "high": 0.07}), (hem, C[b], {"where": "neck", "wide": 0.02}), (stamp, num, C[b], {"size": 0.23}), (stamp, num, C[b], {"back": True, "size": 0.28})), "football sport casual")
for n, a, b in (("Green", "Green", "White"), ("Red", "Red", "Navy"), ("Yellow", "Yellow", "Green")):
    add(f"{n} soccer jersey", "tee", do((stripes, C[a], C[b], 0.10, 0.5, {"up": True}), (hem, C[b], {"where": "neck"})), "sport soccer")
add("Referee shirt", "tee", do((stripes, C["White"], C["Black"], 0.05, 0.5, {"up": True}), (hem, C["Black"], {"where": "neck"})), "referee sport", made="mesh", thick=1.6)
for n, a, b, what in (("Lansing baseball jersey", "Red", "White", "LANSING"), ("Cherry Pickers baseball jersey", "Cream", "Red", "PICKERS"), ("Softball league jersey", "Teal", "Yellow", "BEERS")):
    add(n, "shirt_short", do((plain, C[a]), (stamp, what, C[b], {"y": 1.28, "size": 0.20}), (sleeves, C[b], 0.55), (buttons, C[b])), "baseball sport casual")

# ==================================================================== shirts with buttons
for n, a, b, d in (("Orange", "Orange", "Brown", "Cream"), ("Teal", "Teal", "Navy", "White"), ("Pink", "Pink", "Gray", "White"), ("White", "White", "Black", "Red"), ("Brown", "Brown", "Black", "Mustard"), ("Maroon", "Maroon", "Navy", "Cream"), ("Olive", "Olive", "Brown", "Orange"), ("Buffalo check", "Red", "Black", None)):
    add(f"{n} flannel shirt", "shirt", do((plaid, C[a], C[b], C[d] if d else None, {"size": 0.085 if d else 0.13}), (buttons, WHITE), (pocket, {"flap": True})), "farm casual work winter hunter lumberjack")
table("shirt", [
    ("Pearl snap denim shirt", [(denim, rgb("7d97ae"), 0.3), (buttons, WHITE), (pocket, {"flap": True})], "farm casual"), ("Roses cowboy shirt", [(plain, C["Black"]), (yoke, C["Red"]), (stamp, "TRILLIUM", C["Pink"], {"x": 0.085, "y": 1.30, "size": 0.07}), (buttons,)], "farm party"),
    ("Turquoise cowboy shirt", [(plain, C["Teal"]), (yoke, C["Cream"]), (buttons, STEEL)], "farm"), ("Tan safari shirt", [(plain, C["Tan"]), (buttons, C["Brown"]), (pocket, {"flap": True})], "tourist hunter"), ("Pirate shirt", [(plain, C["Cream"]), (placket, C["Brown"])], "pirate renfaire"),
    ("Red silk shirt", [(shiny, C["Red"]), (buttons,)], "party", {"made": "silk"}), ("Gold silk shirt", [(shiny, GOLDEN), (buttons,)], "party", {"made": "silk"}), ("Leopard shirt", [LEOPARD, (buttons,)], "party rock"), ("Snakeskin print shirt", [(scales, rgb("8c8a5a"), rgb("33331f")), (buttons,)], "party rock"),
    ("Corduroy shirt", [(knit, rgb("6d4a2b"), 0.014), (buttons,), (pocket, {"flap": True})], "casual student winter"), ("Chambray shirt", [(plain, rgb("7f97ad"), 0.10), (buttons,)], "office casual work"), ("Paisley shirt", [(flowers, C["Maroon"], [C["Mustard"], C["Teal"]], 0.045), (buttons,)], "hippie party")])
for n, a, p in (("Flamingo", "Mint", ["Hot pink", "White"]), ("Orange", "Orange", ["White", "Yellow"]), ("Purple", "Purple", ["Lavender", "Mint"]), ("White", "White", ["Red", "Teal", "Green"]), ("Yellow", "Yellow", ["Red", "Green"])):
    add(f"{n} Hawaiian shirt", "shirt_short", do((flowers, C[a], [C[q] for q in p], 0.075, 0.36), (buttons,)), "summer party tourist beach")
table("shirt_short", [
    ("Red bowling shirt", [(plain, C["Red"]), (panel, C["Black"], 0.06), (part, 2, C["Black"])], "casual party"), ("Flaming bowling shirt", (flames, C["Black"]), "casual party rock"), ("Pink bowling shirt", [(plain, C["Pink"]), (panel, C["Charcoal"], 0.06), (part, 2, C["Charcoal"])], "casual party"),
    ("Scout shirt", [(plain, C["Khaki"]), (pocket, {"flap": True}), (badge, C["Red"], {"y": 1.35, "r": 0.012}), (badge, C["Blue"], {"x": -0.085, "y": 1.35, "r": 0.012}), (part, 2, C["Olive"])], "scout")], finish=[(buttons,)])
for n in ("Tan", "Black", "Gray", "Maroon"):
    add(f"{n} short sleeve work shirt", "shirt_short", do((plain, C[n]), (buttons, dark(C[n])), (pocket, {"flap": True}), (badge, WHITE, {"r": 0.012, "wide": 2.0, "y": 1.335})), "work mechanic store")
for n, a, t, u in (("White shirt and blue tie", "White", "Blue", None), ("White shirt and green tie", "White", "Green", "Yellow"), ("Pink shirt and gray tie", "Pink", "Charcoal", None), ("Black shirt and red tie", "Black", "Red", None), ("Yellow shirt and brown tie", "Yellow", "Brown", None),
                   ("White shirt and duck tie", "White", "Sky blue", "Yellow"), ("Lavender dress shirt", "Lavender", None, None), ("Gray dress shirt", "Gray", None, None), ("Mint dress shirt", "Mint", None, None)):
    add(n, "shirt_tucked", do((plain, C[a], 0.02), (buttons, dark(C[a], 0.75), {"line": dark(C[a], 0.8)}), (cuff, dark(C[a], 0.9), 0.035), *([(tie, C[t], C[u] if u else None)] if t else [])), "office formal")
table("shirt_tucked", [
    ("White shirt and suspenders", [(plain, C["White"], 0.02), (buttons,), (suspenders, C["Red"])], "office formal farm amish"), ("Striped shirt and suspenders", [(stripes, C["White"], C["Red"], 0.03, 0.4, {"up": True}), (suspenders, C["Black"]), (part, 2, WHITE)], "clown band party"),
    ("Checked dress shirt", [(plaid, C["White"], C["Lavender"], C["Blue"], 0.035), (buttons,)], "office"), ("Tuxedo shirt", [(stripes, C["White"], dark(C["White"], 0.85), 0.014, 0.4, {"up": True}), (buttons, C["Black"])], "formal circus"),
    ("Clergy shirt", [(plain, C["Black"], 0.03), (part, 2, C["Black"]), (badge, WHITE, {"x": 0.0, "y": 1.462, "r": 0.014, "wide": 1.3})], "clergy"), ("Pilot shirt", [(plain, C["White"], 0.02), (tie, C["Black"]), (badge, GOLD, {"y": 1.33, "r": 0.010, "wide": 2.5})], "pilot"),
    ("Trooper uniform shirt", [(plain, TROOPER, 0.02), (pocket, {"flap": True}), (badge, GOLD, {"y": 1.335, "r": 0.018}), (tie, C["Black"]), (cuff, C["Navy"], 0.03)], "trooper"), ("Plain blue Amish shirt", [(plain, rgb("44587c"), 0.03), (suspenders, C["Black"])], "amish")])

# ==================================================================== sweaters and hoodies
for n in ("Cream", "Gray", "Navy", "Rust", "Teal"):
    add(f"{n} cable knit sweater", "sweater", do((cables, C[n]), (cuff, dark(C[n], 0.85), 0.035)), "winter casual fisher home", made="wool", thick=1.2)
for n, a, b in (("Green", "Forest green", "Mustard"), ("Pink", "Pink", "Gray"), ("Navy", "Navy", "Red")):
    add(f"{n} argyle sweater", "sweater", do((argyle, C[a], C[b], C["White"]), (cuff, dark(C[a], 0.85), 0.03)), "golf office winter student", made="wool")
for n, a, b, what in (("Reindeer sweater", "Red", "White", "DEER"), ("Snowflake sweater", "Sky blue", "White", "SNOW"), ("Moose sweater", "Forest green", "Tan", "MOOSE"), ("Cat sweater", "Lavender", "Black", "CAT"), ("Duck sweater", "Navy", "Yellow", "DUCK"), ("Heart sweater", "Cream", "Red", "HEART")):
    add(n, "sweater", do((knit, C[a]), (stamp, what, C[b], {"size": 0.20, "y": 1.22}), (cuff, C[b], 0.02)), "winter holiday home")
table("sweater", [("Patchwork sweater", (patches, [C["Rust"], C["Teal"], C["Mustard"], C["Maroon"], C["Cream"]]), "hippie home"), ("Leopard sweater", LEOPARD, "party rock"), ("Army sweater", [(knit, C["Olive"], 0.014), (yoke, dark(C["Olive"], 0.75), 1.36)], "army", {"thick": 1.2})], "winter", made="wool")
for n in ("Gray", "Maroon", "Forest green", "Navy", "Mustard", "Red"):
    add(f"{n} turtleneck", "turtleneck", do((knit, C[n], 0.012, 0.10)), "winter office casual")
for n, a, b in (("Navy quarter zip", "Navy", "White"), ("Gray quarter zip", "Gray", "Black"), ("Green quarter zip", "Forest green", "White")):
    add(n, "quarter_zip", do((plain, C[a]), (zipper, C[b], {"low": 1.32}), (part, 2, dark(C[a], 0.85)), (cuff, dark(C[a], 0.8), 0.03)), "winter casual golf office", made="fleece", thick=0.9)
for n, a, b in (("Teal", "Teal", "Hot pink"), ("Cream", "Cream", "Navy"), ("Red", "Red", "Charcoal")):
    add(f"{n} fleece pullover", "quarter_zip", do((fuzzy, C[a], 0.15), (zipper, C[b], {"low": 1.32}), (part, 2, C[b])), "winter casual tourist snow", made="fleece", thick=1.2)


def hoodie(name, col, tags, *more, first=None):
    add(name, "hoodie", do(first or (plain, col), (cuff, dark(col, 0.8), 0.04), (pocket, 0.0, 1.03, 0.22, 0.12, {"both": False}), (part, 2, dark(col, 0.88)), *more), "casual winter " + tags, made="fleece", thick=1.0)


for n in ("Maroon", "Mustard", "Pink", "White", "Sky blue", "Brown", "Orange"):
    hoodie(f"{n} hoodie", C[n], "student")
for n, a, what, ink, t in (("Detroit hoodie", "Black", "DET|ROIT", "White", ""), ("Grand Rapids hoodie", "Teal", "GR", "Cream", "student"), ("Yooper hoodie", "Forest green", "YOOPER", "Mustard", "tourist"), ("Wolf hoodie", "Gray", "WOLF", "Black", "rock"), ("Ghost hoodie", "Purple", "GHOST", "White", "student"),
                           ("Moose hoodie", "Brown", "MOOSE", "Tan", "hunter tourist"), ("Hockey hoodie", "Navy", "STICKS", "White", "sport hockey"), ("Football hoodie", "Maroon", "FOOTBALL", "Mustard", "sport football"), ("Peace hoodie", "Mint", "PEACE", "Purple", "hippie"),
                           ("Robotics club hoodie", "Orange", "ROBO|CLUB", "Black", "student lab"), ("Lifeguard hoodie", "Red", "CROSS", "White", "beach"), ("Marquette hoodie", "Mustard", "MQT", "Forest green", "student tourist")):
    hoodie(n, C[a], t, (stamp, what, C[ink], {"y": 1.23}))
hoodie("Skeleton hoodie", C["Black"], "rock costume", first=(skeleton,))
hoodie("Flame hoodie", C["Black"], "rock", first=(flames, C["Black"]))
hoodie("Galaxy hoodie", C["Navy"], "student hippie", first=(galaxy,))

# ==================================================================== at work
for n, a, p in (("Dinosaur", "Mint", ["Green", "Orange"]), ("Heart", "White", ["Red", "Pink"]), ("Christmas", "Forest green", ["Red", "White"])):
    add(f"{n} scrubs top", "scrubs", do((flowers, C[a], [C[q] for q in p], 0.06), (hem, C[p[0]], {"wide": 0.018})), "medical")
for n in ("Navy", "Black", "Gray"):
    add(f"{n} scrubs top", "scrubs", do((plain, C[n], 0.02), (hem, dark(C[n], 0.7), {"wide": 0.018}), (pocket, {"x": 0.085, "y": 1.26, "both": False})), "medical")
for n, a, b, line, back, t in (("Hotel clerk shirt", "Maroon", "Mustard", "H", "FRONT|DESK", "store"), ("Lawn crew shirt", "Green", "White", "LC", "LAWN|CREW", "work"), ("Pizza place shirt", "Red", "Green", "P", "PIZZA", "food"), ("Coffee shop shirt", "Brown", "Cream", "C", "COFFEE", "food"),
                               ("Pawn shop shirt", "Black", "Mustard", "$", "WE BUY|GOLD", "store"), ("Zoo keeper shirt", "Khaki", "Green", "Z", "ZOO", "ranger")):
    add(n, "polo", do((plain, C[a]), (part, 2, C[b]), (stamp, line, C[b], {"x": 0.080, "y": 1.29, "size": 0.065}), (stamp, back, C[b], {"back": True, "size": 0.24})), t)

# ==================================================================== blouses and tops
table("blouse", [
    ("Lace blouse", (dots, C["White"], dark(C["White"], 0.85), 0.018, 0.30), "", {"made": "lace", "thick": 1.4}), ("Leopard blouse", LEOPARD, "party"), ("Striped blouse", (stripes, C["White"], C["Navy"], 0.03, 0.4, {"up": True}), ""),
    ("Emerald silk blouse", (shiny, C["Forest green"]), "", {"made": "silk"}), ("Mustard blouse", (plain, C["Mustard"]), ""), ("Teal flowered blouse", (flowers, C["Teal"], [C["White"], C["Peach"]]), "")], "office casual church", [(buttons, WHITE, {"top": 1.34})])
table("tunic", [
    ("White peasant tunic", (plain, C["Cream"]), "renfaire"), ("Flowered tunic", (flowers, C["Rust"], [C["Cream"], C["Mustard"]]), ""), ("Tie-dye tunic", (tie_dye, [C["Teal"], C["Purple"], C["White"]]), ""), ("Teal tunic", (plain, C["Teal"]), ""),
    ("Block print tunic", (flowers, C["Maroon"], [C["Mustard"], C["Orange"]], 0.040), ""), ("Striped tunic", (stripes, C["Navy"], C["White"], 0.05, 0.3), "")], "hippie casual church tourist", [(hem, C["Brown"], {"wide": 0.02})])
add("Medieval tunic", "tunic", do((plain, C["Forest green"], 0.08), (belt, C["Brown"]), (hem, C["Tan"], {"wide": 0.02})), "renfaire knight", sex="", made="wool")
add("Viking tunic", "tunic", do((plain, C["Rust"], 0.08), (belt, C["Black"]), (hem, C["Mustard"], {"wide": 0.02})), "renfaire viking knight", sex="", made="wool")
table("off_shoulder", [("White off-shoulder top", (plain, C["White"]), ""), ("Red off-shoulder top", (plain, C["Red"]), ""), ("Flowered off-shoulder top", (flowers, C["Sky blue"], [C["White"], C["Pink"]]), ""), ("Striped off-shoulder top", (stripes, C["White"], C["Navy"], 0.04), "")], "summer party casual", [(hem, C["White"], {"wide": 0.02})])
table("crop", [("Orange crop top", (plain, C["Orange"]), ""), ("Tie-dye crop top", (tie_dye, [C["Hot pink"], C["Yellow"], C["Sky blue"]]), "hippie"), ("Leopard crop top", LEOPARD, ""), ("Gold sequin crop top", (sequins, GOLDEN), ""), ("Camo crop top", (camo, WOODLAND), "")], "summer party student", made="cotton")

# ==================================================================== dresses
table("mini_dress", [
    ("Little black dress", (plain, C["Black"], 0.02), "formal"), ("Red mini dress", (plain, C["Red"]), ""), ("Silver sequin dress", (sequins, rgb("8f949a")), ""), ("Gold sequin dress", (sequins, GOLDEN), ""), ("Leopard mini dress", LEOPARD, ""), ("Neon pink mini dress", (plain, rgb("dd2f8a")), ""),
    ("Denim mini dress", (denim, rgb("55789a"), 0.2), "casual"), ("Mod block mini dress", (blocks, C["White"], C["Black"], C["White"]), "")], "party")
table("maxi_dress", [
    ("Flowered maxi dress", (flowers, C["Navy"], [C["White"], C["Pink"], C["Green"]], 0.07), "summer hippie tourist"), ("White maxi dress", (plain, C["White"]), "summer wedding"), ("Rust maxi dress", (plain, C["Rust"]), "summer hippie"),
    ("Tie-dye maxi dress", (tie_dye, [C["Orange"], C["Hot pink"], C["Purple"], C["Blue"]]), "summer hippie"), ("Teal maxi dress", (plain, C["Teal"]), "summer church"), ("Sunflower maxi dress", (flowers, C["Black"], [C["Yellow"], C["Mustard"]], 0.08), "summer hippie church"),
    ("Greek goddess dress", [(plain, C["White"], 0.03), (belt, GOLD, {"buckle": None})], "costume party"), ("Emerald evening gown", (shiny, rgb("12603f")), "formal", {"made": "silk"}), ("Red evening gown", (shiny, C["Red"]), "formal party", {"made": "silk"})])
table("shirt_dress", [
    ("Blue shirt dress", [(plain, C["Sky blue"]), (belt, C["Navy"], {"high": 0.012})], "office casual church"), ("Denim shirt dress", [(denim, rgb("6a87a3"), 0.2), (belt, C["Brown"], {"high": 0.012})], "farm casual"), ("Plaid shirt dress", (plaid, C["Red"], C["Navy"], C["Cream"]), "casual church"),
    ("Khaki shirt dress", [(plain, C["Khaki"]), (belt, C["Brown"], {"high": 0.012})], "office casual"), ("Diner waitress dress", [(plain, C["Pink"]), (part, 2, WHITE), (cuff, WHITE, 0.02)], "food"), ("Nurse dress", [(plain, C["White"], 0.02), (stamp, "CROSS", C["Red"], {"x": 0.08, "y": 1.29, "size": 0.05})], "medical costume")], finish=[(buttons,)])
for n in ("Gray", "Cream", "Maroon", "Black", "Forest green"):
    add(f"{n} sweater dress", "sweater_dress", do((cables, C[n]), (cuff, dark(C[n], 0.85), 0.03)), "winter office casual", made="wool")
for n, a, b, t in (("Pink princess dress", "Pink", "White", "costume party"), ("Blue princess dress", "Sky blue", "White", "costume party"), ("Yellow ball gown", "Yellow", "Mustard", "formal costume"), ("Lace wedding gown", "White", "Cream", "wedding"), ("Black Victorian gown", "Black", "Purple", "costume"),
                   ("Prom dress", "Purple", "Lavender", "formal party"), ("Teal ball gown", "Teal", "Mint", "formal party")):
    add(n, "ball_gown", do((dots, C[a], C[b], 0.045, 0.16) if b in ("White", "Cream") else (shiny, C[a]), (belt, C[b], {"buckle": None}), (hem, C[b], {"wide": 0.02})), t, made="silk", thick=1.4)
table("dress", [
    ("Purple dress", (plain, C["Purple"], 0.02), ""), ("Forest green dress", (plain, C["Forest green"], 0.02), ""), ("Mustard dress", (plain, C["Mustard"], 0.02), ""), ("Plaid dress", (plaid, C["Navy"], C["Green"], WHITE), ""),
    ("Flowered tea dress", (flowers, C["Cream"], [C["Red"], C["Green"]], 0.05), ""), ("Cherry dress", (flowers, C["White"], [C["Red"]], 0.05), "")], "office church party", [(hem, C["Cream"], {"wide": 0.01})])
table("long_dress", [
    ("Blue Amish dress", [(plain, rgb("2c3b5c"), 0.03), (belt, C["Black"], {"high": 0.012, "buckle": None})], "amish"), ("Gray Amish dress", [(plain, C["Charcoal"], 0.03), (belt, C["Black"], {"high": 0.012, "buckle": None})], "amish"),
    ("Medieval dress", [(plain, C["Maroon"]), (hem, GOLD, {"wide": 0.02}), (belt, GOLD, {"high": 0.010, "buckle": None})], "renfaire knight viking", {"made": "wool"}), ("Green peasant dress", [(plain, C["Forest green"]), (yoke, C["Cream"], 1.30), (belt, C["Brown"], {"buckle": None})], "renfaire pirate"),
    ("Witch dress", [(plain, C["Black"]), (belt, C["Purple"]), (hem, C["Purple"], {"wide": 0.02})], "witch"), ("Nun's habit", (plain, C["Black"], 0.03), "nun", {"made": "wool", "thick": 0.8})])

# ==================================================================== one suit for the whole body
FLAPS = [(pocket, {"flap": True})]


def racing(edge, word):
    return [(side_stripe, edge, 1, 0.05), (chest_band, edge, {"y": 1.24, "high": 0.06}), (stamp, "TURBO", word, {"size": 0.16, "y": 1.24}), (belt, C["Black"])]


RACE = {"made": "turnout", "thick": 0.6}
for n, first, more, t, k in (
        ("Blue coveralls", C["Blue"], FLAPS, "mechanic work", {}), ("Gray coveralls", C["Gray"], FLAPS, "mechanic work farm", {}), ("Navy coveralls", C["Navy"], FLAPS, "mechanic work", {}), ("Olive coveralls", C["Olive"], FLAPS, "farm army", {}), ("Brown duck coveralls", C["Brown"], FLAPS, "farm construction winter", {"made": "lined_canvas"}),
        ("White painter's coveralls", C["White"], [], "painter lab", {}), ("Safety orange coveralls", SAFETY, [(tape, STEEL, LIME, {"rows": (0.30, 0.38, 1.10)})], "construction work", {}), ("Slasher's coveralls", C["Navy"], [(splashes, C["Navy"], [rgb("4a0d0d")], 0.06)], "costume", {}),
        ("Green flight suit", C["Olive"], [(badge, C["Black"], {"wide": 2.0, "r": 0.012, "y": 1.33}), *FLAPS], "pilot army", {"made": "turnout", "thick": 0.4}), ("Orange astronaut suit", C["Orange"], [(stamp, "SPACE", WHITE, {"back": True, "size": 0.24}), (badge, C["Blue"], {"r": 0.020})], "costume pilot", {}),
        ("Orange prison jumpsuit", C["Orange"], [(stamp, "INMATE", C["Black"], {"back": True, "size": 0.25})], "prison", {"made": "cotton"}), ("Ghost hunter jumpsuit", C["Khaki"], [(stamp, "GHOST", C["Black"], {"back": True, "size": 0.2}), (belt, C["Black"])], "costume", {}),
        ("Red racing suit", C["Red"], racing(WHITE, C["Black"]), "race", RACE), ("Blue racing suit", C["Blue"], racing(WHITE, C["Black"]), "race", RACE), ("Black racing suit", C["Black"], racing(C["Yellow"], C["Red"]), "race", RACE)):
    add(n, "coveralls", do((plain, first, 0.06), (seam, dark(first)), (zipper, STEEL), *more), t, **k)
add("Striped prison jumpsuit", "coveralls", do((stripes, C["White"], C["Black"], 0.10), (zipper, STEEL)), "prison costume", made="cotton")
TIGHT = {"made": "stretch", "thick": 1.3}
table("wetsuit", [
    ("Black wetsuit", (plain, C["Black"], 0.03), "diver"), ("Blue wetsuit", [(plain, C["Black"], 0.03), (side_stripe, C["Blue"], 1, 0.06)], "diver"), ("Skeleton bodysuit", (skeleton,), "costume", TIGHT), ("Red devil bodysuit", (plain, C["Red"]), "costume", TIGHT),
    ("Superhero suit", [(plain, C["Blue"]), (stamp, "BOLT", C["Yellow"], {"size": 0.16}), (belt, C["Yellow"])], "hero", TIGHT), ("Villain suit", [(plain, C["Purple"]), (stamp, "SKULL", C["Green"], {"size": 0.16}), (belt, C["Green"])], "hero", TIGHT),
    ("Speed skating suit", [(plain, C["Red"]), (chest_band, WHITE, {"y": 1.2, "high": 0.04})], "sport", TIGHT), ("Disco jumpsuit", (sequins, C["White"]), "party", {"made": "nylon"}), ("Cyclist's suit", (blocks, C["Yellow"], C["Yellow"], C["Black"]), "bike", TIGHT),
    ("Chain mail suit", (chain,), "knight", {"made": "chain_mail", "thick": 1.0})])

# ==================================================================== pants
for n, col, shape, k, t in (
        ("Acid wash jeans", "8fa6bb", "jeans", {"fade": 0.8}, "rock"), ("Dirty work jeans", "4a4f4c", "jeans", {}, "farm work"), ("Carpenter jeans", "8c7c5c", "jeans", {"fade": 0.2}, "work construction painter"), ("Slim gray jeans", "55595f", "slim", {}, "student rock"),
        ("Slim red jeans", "7e2524", "slim", {"fade": 0.2}, "student rock"), ("Slim green jeans", "3e4a33", "slim", {"fade": 0.2}, "student"), ("Baggy light blue jeans", "7f9cb6", "baggy", {}, "student"), ("Baggy gray jeans", "6a6d72", "baggy", {}, "student rock"),
        ("White bell-bottoms", "d0ccc2", "bootcut", {"fade": 0.0}, "party hippie"), ("Black boot-cut jeans", "242428", "bootcut", {"fade": 0.2}, "farm biker"), ("Baggy white painter's jeans", "cfcac0", "baggy", {"fade": 0.0}, "painter")):
    add(n, shape, do((denim, rgb(col), k), (pants_front, dark(rgb(col), 0.45), rgb("4a3322") if shape in ("jeans", "bootcut") else None)), "casual " + t)
add("Flame jeans", "baggy", do((flames, rgb("26262a"), {"y": 0.05, "high": 0.35}), (pants_front, C["Black"], C["Black"])), "rock", made="denim")
add("Patchwork jeans", "bootcut", do((patches, [rgb("34506f"), rgb("7390ab"), rgb("222f45"), rgb("8d5a3a")])), "hippie", made="denim")
add("Kevlar jeans", "jeans", do((denim, rgb("2b3a4c"), 0.2), (seam, C["Mustard"]), (pants_front, C["Black"], C["Black"])), "biker", made="kevlar", thick=0.4)
for n in ("Olive chinos", "Maroon chinos", "Sky blue chinos", "White slacks", "Charcoal slacks"):
    col = C[n.rsplit(" ", 1)[0]]
    add(n, "slacks", do((plain, col, 0.03), (seam, dark(col, 0.7), 0.4), (pants_front, dark(col), rgb("3a2416"))), "office casual golf" + " chef sailor" * (n[0] == "W"), made="cotton", thick=1.5)
table("slacks", [
    ("Tuxedo pants", [(plain, C["Black"], 0.02), (side_stripe, C["Charcoal"], 1, 0.022)], "formal circus"), ("Trooper uniform pants", [(plain, TROOPER, 0.02), (side_stripe, C["Black"], 1, 0.022)], "trooper"), ("Band uniform pants", [(plain, C["Navy"], 0.02), (side_stripe, C["Mustard"], 1, 0.022)], "band"),
    ("Brown tweed pants", (herringbone, C["Brown"], dark(C["Brown"], 0.7)), "office golf", {"made": "wool"}), ("Gray herringbone pants", (herringbone, C["Gray"], C["Charcoal"]), "office formal", {"made": "wool"}), ("Pilot pants", [(plain, C["Black"], 0.02), (side_stripe, C["Mustard"], 1, 0.012)], "pilot"),
    ("Butler pants", (stripes, C["Charcoal"], C["Black"], 0.025, 0.4, {"up": True}), "formal"), ("Green plaid golf pants", (plaid, C["Green"], C["Yellow"], WHITE, 0.06), "golf party clown", {"made": "cotton"})], finish=[(pants_front, C["Black"], C["Black"])])
table("slim", [
    ("Black leather pants", (leather, rgb("18181a")), "biker", {"made": "leather"}), ("Brown leather pants", (leather, rgb("4a2f1e")), "renfaire knight", {"made": "leather"}), ("Snakeskin pants", (scales, rgb("85835a"), rgb("2d2d1c")), "party", {"made": "leather"}),
    ("Leopard pants", LEOPARD, "party", {"made": "cotton"}), ("Zebra pants", (tiger, C["White"], C["Black"]), "party", {"made": "cotton"}), ("Tartan punk pants", (plaid, C["Red"], C["Black"], C["Yellow"]), "", {"made": "cotton"})], "rock", [(pants_front, C["Black"], C["Black"], STEEL)])
PUFFY = {"made": "insulated", "thick": 1.0}
table("baggy", [
    ("Orange motocross pants", [(blocks, C["Black"], C["Orange"], C["Black"], {"y0": 0.45, "y1": 0.70}), (side_stripe, WHITE, 1, 0.03)], "motocross", {"made": "armored", "thick": 0.6}), ("Blue motocross pants", [(blocks, C["Blue"], C["White"], C["Blue"], {"y0": 0.45, "y1": 0.70}), (side_stripe, C["Yellow"], 1, 0.02)], "motocross", {"made": "armored", "thick": 0.6}),
    ("Armored riding pants", [(plain, C["Black"], 0.05), (cap_of, C["Charcoal"], 0.50), (seam, C["Red"])], "biker motocross", {"made": "armored", "thick": 0.9}), ("Navy camo pants", [(digital, NAVY_CAMO), (cargo, C["Black"]), (pants_front, C["Black"], C["Black"])], "army", {"made": "canvas"}),
    ("Desert camo pants", [(camo, DESERT), (cargo, C["Brown"]), (pants_front, C["Brown"], C["Tan"])], "army", {"made": "canvas"}), ("Blaze orange hunting pants", [(plain, SAFETY), (cargo, C["Brown"]), (pants_front, C["Brown"], C["Brown"])], "hunter", {"made": "lined_canvas"}),
    ("SWAT pants", [(plain, C["Black"], 0.05), (cargo, C["Charcoal"]), (cap_of, C["Charcoal"], 0.50)], "swat", {"made": "canvas", "thick": 1.3}), ("Red snow pants", (quilt, C["Red"], 0.11), "winter snow", PUFFY), ("Purple snow pants", (quilt, C["Purple"], 0.11), "winter snow", PUFFY), ("White snow pants", (quilt, C["White"], 0.11), "winter snow", PUFFY)])
table("joggers", [
    ("Gray joggers", (plain, C["Gray"]), "casual student gym home"), ("Black joggers", (plain, C["Black"]), "casual student gym home"), ("Olive joggers", [(plain, C["Olive"]), (cargo, dark(C["Olive"]))], "casual student"), ("Maroon joggers", (plain, C["Maroon"]), "casual student gym home"), ("Pink joggers", (plain, C["Pink"]), "casual gym home"),
    ("Camo joggers", (camo, WOODLAND), "casual student hunter"), ("Navy soccer pants", [(plain, C["Navy"]), (side_stripe, WHITE, 2)], "sport soccer", {"made": "nylon", "thick": 1.2}), ("Green soccer pants", [(plain, C["Green"]), (side_stripe, WHITE, 2)], "sport soccer", {"made": "nylon", "thick": 1.2})])
table("wide_leg", [
    ("Khaki palazzo pants", (plain, C["Khaki"]), "office casual", {"sex": "w"}), ("Flowered palazzo pants", (flowers, C["Black"], [C["Red"], C["White"]]), "summer party", {"sex": "w"}), ("Tie-dye wide pants", (tie_dye, [C["Blue"], C["Purple"], C["White"]]), "hippie"), ("Raver pants", [(plain, C["Black"]), (side_stripe, LIME, 1, 0.03)], "rock party"),
    ("White sailor pants", (plain, C["White"], 0.03), "sailor"), ("Clown pants", (dots, C["Yellow"], C["Red"], 0.09, 0.32), "clown"), ("Disco pants", (shiny, C["White"]), "party"), ("Karate pants", (plain, C["White"], 0.03), "karate"), ("Pirate pants", (stripes, C["White"], C["Red"], 0.05, 0.5), "pirate"), ("Genie pants", (shiny, C["Purple"]), "costume", {"made": "silk"})], sex="")
table("capris", [("Blue capris", (denim, rgb("5b7c9c"), 0.2), ""), ("White capris", (plain, C["White"]), ""), ("Black capris", (plain, C["Black"]), ""), ("Pink capris", (plain, C["Pink"]), ""), ("Gingham capris", (plaid, C["White"], C["Red"], None, 0.04), "")], "summer casual tourist", [(pants_front, C["Navy"])])
table("bike_shorts", [("Black bike shorts", (plain, C["Black"]), ""), ("Neon bike shorts", (plain, LIME), ""), ("Blue compression shorts", (plain, C["Blue"]), "sport"), ("Striped bike shorts", (stripes, C["Black"], C["Hot pink"], 0.12, 0.3), "")], "gym bike", [(hem, C["Gray"], {"wide": 0.02})])
SWIM = {"made": "nylon", "thick": 0.8}
table("shorts", [
    ("Pineapple swim trunks", (flowers, C["Mint"], [C["Yellow"], C["Green"]], 0.08, 0.34), "summer beach", SWIM), ("Flame swim trunks", (flames, C["Black"], {"y": 0.52, "high": 0.22}), "summer beach", SWIM), ("Striped swim trunks", (stripes, C["White"], C["Navy"], 0.06), "summer beach", SWIM),
    ("Seersucker shorts", (stripes, C["White"], C["Sky blue"], 0.02, 0.5, {"up": True}), "golf summer"), ("Red shorts", (plain, C["Red"]), "summer casual"), ("Mail carrier shorts", (plain, C["Charcoal"]), "mail"), ("Scout shorts", (plain, C["Olive"]), "scout"), ("Lederhosen", [(leather, rgb("6a4a2c")), (pants_front, C["Forest green"], C["Black"])], "party costume"),
    ("Red boxing trunks", [(shiny, C["Red"]), (side_stripe, WHITE, 1, 0.03)], "boxer", {"made": "nylon"}), ("Blue boxing trunks", [(shiny, C["Blue"]), (side_stripe, C["Yellow"], 1, 0.03)], "boxer", {"made": "nylon"}), ("White soccer shorts", [(plain, C["White"]), (side_stripe, C["Black"], 1, 0.03)], "soccer sport gym", {"made": "nylon"})])
for n, first, t in (("White football pants", (plain, C["White"]), "football"), ("Gray football pants", (plain, C["Gray"]), "football"), ("Gold football pants", (shiny, GOLDEN), "football"), ("White baseball pants", (plain, C["White"]), "baseball"), ("Gray baseball pants", (plain, C["Gray"]), "baseball"),
                    ("Pinstripe baseball pants", (stripes, C["White"], C["Navy"], 0.03, 0.16, {"up": True}), "baseball")):
    add(n, "football_pants", do(first, (belt, C["Black"], {"y": 0.965, "high": 0.014}), (side_stripe, C["Red"], 1, 0.014)), t + " sport", made="foam" if t == "football" else "nylon", thick=0.7 if t == "football" else 1.6)
for n in ("Black", "Red", "Navy"):
    add(f"{n} hockey pants", "hockey_pants", do((plain, C[n]), (side_stripe, WHITE, 1, 0.03), (ribs_across, 0.25, 0.09)), "hockey")
table("snow_bibs", [
    ("Black snow bibs", (plain, C["Black"], 0.05), "snow winter"), ("Red snow bibs", (plain, C["Red"], 0.05), "snow winter"), ("Snowmobile bibs", (blocks, C["Black"], C["Black"], C["Green"], {"y0": 0.40, "y1": 0.9}), "snow"), ("Camo hunting bibs", (camo, LEAVES), "hunter"),
    ("Brown duck bibs", (plain, rgb("7a552f"), 0.08), "farm construction winter", {"made": "lined_canvas", "thick": 1.2}), ("Ice fishing bibs", (plain, C["Blue"], 0.05), "fisher winter snow")], finish=[(zipper, STEEL), (part, 3, C["Black"])], made="insulated")
table("overalls", [("Hickory striped overalls", (stripes, C["White"], C["Blue"], 0.018, 0.4, {"up": True}), "farm"), ("Olive overalls", (plain, C["Olive"], 0.06), "farm work"), ("Patched overalls", (patches, [rgb("3a5674"), rgb("4a6a8b"), rgb("2a3f58"), rgb("7a4a3a")]), "farm hippie clown"), ("Pink overalls", (denim, rgb("b57a8a"), 0.2), "casual student")],
      finish=[(pocket, 0.0, 1.21, 0.13, 0.10, {"both": False}), (pants_front, C["Navy"])])
table("sweatpants", [("Buffalo check pajama pants", (plaid, C["Red"], C["Black"], None, 0.12), ""), ("Cow pajama pants", (spots, COW, C["Black"], 0.07, False), ""), ("Heart pajama pants", (dots, C["White"], C["Red"], 0.05, 0.25), ""), ("Star pajama pants", (stars, C["Navy"], C["Yellow"]), "")], "home")
table("leggings", [("Leopard leggings", LEOPARD, "party"), ("Neon pink leggings", (plain, rgb("dd2f8a")), ""), ("Striped leggings", (stripes, C["Black"], C["White"], 0.05), "party"), ("Plaid leggings", (plaid, C["Red"], C["Black"], WHITE, 0.05), "student"), ("Fleece-lined leggings", (plain, C["Charcoal"]), "winter", {"made": "fleece"}),
                   ("Vinyl leggings", (shiny, C["Black"]), "party rock", {"made": "vinyl"})], "gym casual", made="stretch")

# ==================================================================== skirts
table("pencil_skirt", [("Black pencil skirt", (plain, C["Black"], 0.02), ""), ("Gray pencil skirt", (plain, C["Gray"], 0.02), ""), ("Navy pencil skirt", (plain, C["Navy"], 0.02), "pilot"), ("Red pencil skirt", (plain, C["Red"], 0.02), ""), ("Tweed pencil skirt", (herringbone, C["Brown"], C["Tan"]), "", {"made": "wool"}), ("Leather pencil skirt", (leather, rgb("1b1b1d")), "party")], "office formal church")
table("full_skirt", [("Poodle skirt", (plain, C["Pink"]), "costume"), ("Polka dot swing skirt", (dots, C["Red"], C["White"]), ""), ("Black swing skirt", (plain, C["Black"]), ""), ("Plaid swing skirt", (plaid, C["Forest green"], C["Red"], C["Yellow"]), ""), ("Patchwork skirt", (patches, [C["Rust"], C["Teal"], C["Mustard"], C["Maroon"]]), "renfaire"), ("Square dance skirt", (flowers, C["Blue"], [C["White"], C["Red"]]), "")],
      "party casual hippie church", [(hem, C["Black"], {"wide": 0.02})])
table("tutu", [("Pink tutu", (plain, C["Pink"], 0.12), ""), ("Black tutu", (plain, C["Black"], 0.12), "rock"), ("Rainbow tutu", (tie_dye, [C["Red"], C["Yellow"], C["Green"], C["Blue"], C["Purple"]]), "clown"), ("White tutu", (plain, C["White"], 0.10), "")], "party costume", made="lace", thick=3.0)
table("kilt", [("Red tartan kilt", (plaid, C["Red"], C["Forest green"], C["Yellow"]), "kilt"), ("Blue tartan kilt", (plaid, C["Navy"], C["Forest green"], C["White"]), "kilt"), ("Black utility kilt", [(plain, C["Black"], 0.05), (seam, STEEL)], "kilt rock", {"made": "canvas"}), ("Leather battle kilt", (leather, rgb("4c3320")), "renfaire gladiator viking", {"made": "leather"}),
               ("Armored battle kilt", (leather, rgb("33241a")), "gladiator raider", {"made": "heavy_leather"})], finish=[(belt, C["Black"], {"y": 0.99})])
table("mini", [("Leopard mini skirt", LEOPARD, "party"), ("Plaid mini skirt", (plaid, C["Red"], C["Black"], C["White"], 0.05), "party rock"), ("White tennis skirt", (plain, C["White"]), "gym sport")], made="cotton")
table("skirt", [("Navy skirt", (plain, C["Navy"]), ""), ("Suede skirt", (plain, rgb("8a5f3a"), 0.10), "")], "office casual church")
table("long_skirt", [("Long tie-dye skirt", (tie_dye, [C["Teal"], C["White"], C["Blue"]]), "hippie"), ("Long plaid skirt", (plaid, C["Maroon"], C["Navy"], C["Mustard"]), ""), ("Long white skirt", (plain, C["White"]), "renfaire"), ("Mermaid skirt", (scales, C["Teal"], C["Navy"], 0.03), "costume")], "church casual")
add("Nordic wool skirt", "skirt", do((nordic, C["Navy"], C["White"])), "winter church")
add("Beauty queen dress", "maxi_dress", do((shiny, C["Sky blue"]), (sash, WHITE)), "costume party", made="silk")
add("Checkered flag dress", "mini_dress", do((checks, C["White"], C["Black"], 0.045)), "race party")
add("Teddy bear hoodie", "hoodie", do((fuzzy, C["Tan"], 0.2)), "casual winter home", made="fleece", thick=1.4)
