"""Every piece of clothing in the game: what it is called, which shape it has and how it is painted.

Add a line here and run wardrobe.py again to get a new one. The numbers of old pieces stay the same as long as new
ones go at the end of the list (the game itself goes by id)."""
import stuff
from fabrics import (BLACK, WHITE, badge, bag, buttons, camo, cap_badge, cap_front, cargo, chest_band, cuff, denim, digital, dots, fade, flowers, frame, hat_band, hem,
                     knit, lapels, leather, nordic, panel, pants_front, part, plaid, plain, pocket, quilt, rgb, seam, shiny, side_stripe, sleeves, sole, stamp, stripes,
                     swoosh, tape, tie, tie_dye, yoke, zipper)

# shape: (slot, layer from the skin out, pounds, what it is usually made of, how thick: 1 is one normal layer)
SHAPE_FACTS = {
    "tee": ("top", 3, 0.4, "cotton", 1.0), "tee_v": ("top", 3, 0.4, "cotton", 0.9), "tee_long": ("top", 3, 0.5, "cotton", 1.2), "tank": ("top", 3, 0.3, "cotton", 0.8), "polo": ("top", 3, 0.5, "cotton", 1.2), "shirt": ("top", 3, 0.6, "cotton", 1.3),
    "shirt_short": ("top", 3, 0.5, "cotton", 1.0), "shirt_open": ("top", 3, 0.7, "cotton", 1.3), "shirt_tucked": ("top", 1, 0.6, "cotton", 1.1), "sweater": ("top", 3, 1.3, "wool", 1.0), "turtleneck": ("top", 3, 1.0, "wool", 0.8),
    "hoodie": ("top", 3, 1.6, "fleece", 1.0), "scrubs": ("top", 3, 0.5, "cotton", 0.9), "crop": ("top", 1, 0.2, "cotton", 0.8), "camisole": ("top", 1, 0.2, "silk", 0.8), "blouse": ("top", 3, 0.4, "cotton", 0.9), "sports_bra": ("top", 1, 0.2, "stretch", 1.0),
    "sundress": ("top", 3, 0.6, "cotton", 0.8), "dress": ("top", 3, 0.8, "cotton", 1.0), "long_dress": ("top", 3, 1.2, "cotton", 1.2), "gown": ("top", 3, 0.5, "cotton", 0.8),
    "jeans": ("bottom", 2, 1.6, "denim", 1.0), "slim": ("bottom", 2, 1.3, "denim", 0.9), "baggy": ("bottom", 2, 1.7, "denim", 1.0), "bootcut": ("bottom", 2, 1.6, "denim", 1.0), "slacks": ("bottom", 2, 1.1, "suiting", 1.0),
    "sweatpants": ("bottom", 2, 1.2, "fleece", 0.8), "leggings": ("bottom", 2, 0.5, "stretch", 1.0), "shorts": ("bottom", 2, 0.7, "cotton", 1.3), "long_shorts": ("bottom", 2, 0.8, "cotton", 1.4), "short_shorts": ("bottom", 2, 0.5, "cotton", 1.2),
    "skirt": ("bottom", 2, 0.6, "cotton", 1.0), "mini": ("bottom", 2, 0.4, "cotton", 1.0), "long_skirt": ("bottom", 2, 1.0, "cotton", 1.1), "overalls": ("bottom", 4, 2.2, "denim", 1.1),
    "jacket": ("outer", 5, 2.2, "canvas", 1.1), "jacket_open": ("outer", 5, 2.2, "canvas", 1.0), "zip_hoodie": ("outer", 5, 1.7, "fleece", 1.0), "puffer": ("outer", 5, 2.4, "down", 1.0), "puffer_vest": ("outer", 5, 1.2, "down", 0.8),
    "blazer": ("outer", 5, 2.0, "suiting", 1.4), "vest": ("outer", 5, 0.8, "suiting", 1.0), "vest_open": ("outer", 5, 0.8, "canvas", 0.8), "coat": ("outer", 5, 4.5, "heavy_wool", 1.1), "short_coat": ("outer", 5, 3.5, "heavy_wool", 1.0), "apron": ("outer", 5, 0.6, "canvas", 0.8),
    "sneakers": ("feet", 1, 1.6, "canvas", 1.4), "high_tops": ("feet", 1, 2.0, "canvas", 1.5), "shoes": ("feet", 1, 1.9, "leather", 1.0), "boots": ("feet", 1, 3.4, "leather", 1.5), "tall_boots": ("feet", 3, 4.2, "leather", 1.3), "slippers": ("feet", 1, 0.6, "fleece", 1.2),
    "socks": ("feet", 1, 0.1, "cotton", 1.4), "gloves": ("hands", 4, 0.2, "wool", 0.8), "work_gloves": ("hands", 4, 0.3, "leather", 1.0), "fingerless": ("hands", 4, 0.1, "wool", 0.7),
    "beanie": ("hat", 1, 0.2, "wool", 1.0), "cap": ("hat", 1, 0.2, "cotton", 1.4), "cap_back": ("hat", 1, 0.2, "cotton", 1.4), "bucket": ("hat", 1, 0.2, "canvas", 0.7), "cowboy": ("hat", 1, 0.4, "felt", 1.2), "sun_hat": ("hat", 1, 0.3, "straw", 1.0),
    "hard_hat": ("hat", 1, 0.9, "plastic", 1.0), "helmet": ("hat", 1, 0.8, "plastic", 1.1), "ear_flaps": ("hat", 1, 0.4, "fake_fur", 1.1), "headband": ("hat", 1, 0.1, "terry", 1.0),
    "glasses": ("face", 1, 0.1, "plastic", 1.0), "sunglasses": ("face", 1, 0.1, "plastic", 1.0), "goggles": ("face", 1, 0.2, "plastic", 1.0), "mask": ("face", 1, 0.0, "paper", 1.0), "bandana": ("face", 1, 0.1, "cotton", 1.0),
    "scarf": ("neck", 6, 0.4, "wool", 1.2), "backpack": ("back", 7, 1.8, "nylon", 1.6), "small_pack": ("back", 7, 1.0, "nylon", 1.3), "hiking_pack": ("back", 7, 4.4, "nylon", 2.0), "sling": ("back", 7, 0.8, "canvas", 0.8), "waist_pack": ("back", 7, 0.5, "nylon", 1.0),
    # ---- the shapes of garments_more.py
    "undershirt": ("under", 0, 0.2, "cotton", 0.7), "thermal_top": ("under", 0, 0.5, "thermal", 1.0), "long_johns": ("under", 0, 0.5, "thermal", 1.0), "union_suit": ("under", 0, 1.0, "thermal", 1.0), "boxers": ("under", 0, 0.2, "cotton", 0.8), "tights": ("under", 0, 0.1, "stretch", 0.5),
    "tunic": ("top", 3, 0.6, "cotton", 1.0), "big_jersey": ("top", 3, 0.8, "mesh", 1.8), "quarter_zip": ("top", 3, 1.2, "fleece", 0.9), "sleeveless": ("top", 3, 0.3, "cotton", 0.9), "off_shoulder": ("top", 3, 0.3, "cotton", 0.9),
    "mini_dress": ("top", 3, 0.5, "cotton", 0.9), "maxi_dress": ("top", 3, 0.9, "cotton", 0.9), "shirt_dress": ("top", 3, 0.8, "cotton", 1.1), "sweater_dress": ("top", 3, 1.6, "wool", 0.9), "ball_gown": ("top", 3, 3.5, "silk", 1.6), "coveralls": ("top", 3, 2.6, "canvas", 0.9), "wetsuit": ("top", 3, 3.6, "neoprene", 1.0),
    "joggers": ("bottom", 2, 1.0, "fleece", 0.7), "wide_leg": ("bottom", 2, 1.0, "cotton", 1.1), "capris": ("bottom", 2, 0.7, "cotton", 1.3), "bike_shorts": ("bottom", 2, 0.3, "stretch", 1.1), "football_pants": ("bottom", 2, 1.4, "foam", 0.7), "hockey_pants": ("bottom", 2, 2.8, "foam", 1.3),
    "snow_bibs": ("bottom", 4, 2.6, "insulated", 1.0), "pencil_skirt": ("bottom", 2, 0.6, "suiting", 1.0), "full_skirt": ("bottom", 2, 0.8, "cotton", 1.0), "tutu": ("bottom", 2, 0.4, "lace", 2.0), "kilt": ("bottom", 2, 1.6, "wool", 1.1),
    "bomber": ("outer", 5, 2.2, "insulated", 0.7), "cardigan": ("outer", 5, 1.3, "wool", 1.0), "sweater_vest": ("outer", 5, 0.7, "wool", 0.9), "long_puffer": ("outer", 5, 3.6, "down", 1.1), "fur_coat": ("outer", 5, 5.5, "fake_fur", 1.2), "robe": ("outer", 5, 1.6, "cotton", 1.4), "poncho": ("outer", 5, 1.4, "wool", 1.0),
    "big_suit": ("outer", 5, 4.5, "insulated", 1.0), "shoulder_pads": ("outer", 5, 4.0, "plastic", 0.9), "chest_guard": ("outer", 5, 1.8, "foam", 1.6), "heavy_vest": ("outer", 5, 7.0, "kevlar", 1.2), "cuirass": ("outer", 5, 11.0, "steel", 1.0),
    "ankle_boots": ("feet", 1, 2.2, "leather", 1.1), "sandals": ("feet", 1, 0.8, "leather", 0.7), "flip_flops": ("feet", 1, 0.4, "rubber", 0.6), "clogs": ("feet", 1, 0.8, "rubber", 0.6), "moccasins": ("feet", 1, 0.8, "suede", 0.8), "mukluks": ("feet", 3, 2.8, "shearling", 1.0),
    "ski_boots": ("feet", 3, 7.5, "plastic", 1.2), "hip_boots": ("feet", 3, 4.8, "rubber", 1.2),
    "mittens": ("hands", 4, 0.3, "wool", 1.5), "gauntlets": ("hands", 4, 0.8, "leather", 1.4), "long_gloves": ("hands", 4, 0.1, "silk", 1.0), "hockey_gloves": ("hands", 4, 1.0, "foam", 1.6), "boxing_gloves": ("hands", 4, 1.2, "foam", 2.4),
    "elbow_pads": ("arms", 4, 0.5, "plastic", 0.8), "forearm_guards": ("arms", 4, 0.7, "leather", 1.3), "arm_guards": ("arms", 4, 1.2, "leather", 1.2), "shoulder_guards": ("arms", 4, 2.4, "leather", 1.3), "arm_warmers": ("arms", 4, 0.2, "wool", 0.7), "wristbands": ("arms", 4, 0.1, "terry", 1.2),
    "knee_pads": ("legs", 4, 0.7, "plastic", 0.8), "shin_guards": ("legs", 4, 0.9, "plastic", 0.8), "leg_guards": ("legs", 4, 2.6, "plastic", 1.0), "thigh_guards": ("legs", 4, 1.6, "leather", 1.3), "full_leg_guards": ("legs", 4, 4.0, "leather", 1.2), "leg_warmers": ("legs", 4, 0.3, "wool", 0.8), "gaiters": ("legs", 4, 0.6, "nylon", 1.5), "chaps": ("legs", 4, 3.4, "leather", 1.2),
    "hood": ("hat", 1, 0.3, "fleece", 1.0), "head_scarf": ("hat", 1, 0.2, "cotton", 1.0), "veil": ("hat", 1, 0.4, "cotton", 1.1), "balaclava": ("hat", 1, 0.2, "wool", 0.8), "full_helmet": ("hat", 1, 3.4, "fiberglass", 1.4), "cage_helmet": ("hat", 1, 2.6, "plastic", 1.3), "horned_helmet": ("hat", 1, 3.0, "steel", 0.8),
    "top_hat": ("hat", 1, 0.4, "felt", 1.2), "derby": ("hat", 1, 0.4, "felt", 1.3), "fedora": ("hat", 1, 0.3, "felt", 1.1), "flat_cap": ("hat", 1, 0.3, "wool", 0.9), "beret": ("hat", 1, 0.2, "wool", 0.9), "visor": ("hat", 1, 0.2, "cotton", 1.0), "sombrero": ("hat", 1, 0.7, "straw", 1.2), "cone_hat": ("hat", 1, 0.1, "cardboard", 0.5),
    "wizard_hat": ("hat", 1, 0.3, "felt", 0.9), "santa_hat": ("hat", 1, 0.2, "fleece", 1.0), "chef_hat": ("hat", 1, 0.2, "cotton", 1.0), "crown": ("hat", 1, 1.2, "steel", 0.3), "mortarboard": ("hat", 1, 0.3, "cotton", 1.2), "animal_ears": ("hat", 1, 0.1, "fake_fur", 0.3), "bunny_ears": ("hat", 1, 0.1, "fake_fur", 0.3),
    "antlers": ("hat", 1, 0.2, "felt", 0.5), "earmuffs": ("hat", 1, 0.2, "fake_fur", 1.0), "head_lamp": ("hat", 1, 0.2, "stretch", 1.0), "do_rag": ("hat", 1, 0.1, "cotton", 1.0), "shower_cap": ("hat", 1, 0.1, "vinyl", 0.4),
    "face_mask": ("face", 1, 0.4, "plastic", 0.7), "gas_mask": ("face", 1, 1.6, "rubber", 1.4), "half_mask": ("face", 1, 0.5, "rubber", 1.0), "welding_mask": ("face", 1, 1.2, "plastic", 1.1), "clown_nose": ("face", 1, 0.1, "foam", 0.5), "fake_beard": ("face", 1, 0.2, "fake_fur", 0.8), "eye_patch": ("face", 1, 0.1, "leather", 0.6),
    "neck_gaiter": ("neck", 6, 0.2, "fleece", 1.0), "neck_guard": ("neck", 6, 0.5, "foam", 1.3), "bow_tie": ("neck", 6, 0.1, "silk", 1.0), "necklace": ("neck", 6, 0.1, "steel", 0.1), "thick_chain": ("neck", 6, 0.6, "steel", 0.2), "lei": ("neck", 6, 0.1, "paper", 1.0), "stole": ("neck", 6, 0.4, "silk", 1.2), "cape": ("neck", 6, 1.2, "cotton", 1.2), "short_cape": ("neck", 6, 0.9, "wool", 1.0),
    "duffel_bag": ("back", 7, 1.6, "canvas", 1.0), "guitar_case": ("back", 7, 6.5, "nylon", 2.0), "quiver": ("back", 7, 1.4, "leather", 1.0), "air_tank": ("back", 7, 18.0, "steel", 1.0), "wings": ("back", 7, 0.5, "lace", 1.0),
}
SLOTS = ("under", "top", "outer", "bottom", "feet", "hands", "arms", "legs", "hat", "face", "neck", "back")
WHOLE = ("sundress", "dress", "long_dress", "gown", "mini_dress", "maxi_dress", "shirt_dress", "sweater_dress", "ball_gown", "coveralls", "wetsuit")      # nothing is worn on the legs with these
WOMENS = ("crop", "camisole", "blouse", "sports_bra", "leggings", "short_shorts", "skirt", "mini", "long_skirt", "sun_hat", *WHOLE[:3],
          "tights", "tunic", "off_shoulder", "mini_dress", "maxi_dress", "shirt_dress", "sweater_dress", "ball_gown", "capris", "pencil_skirt", "full_skirt", "tutu", "long_gloves")

COLORS = {
    "White": rgb("dcd9d0"), "Black": rgb("1b1b1e"), "Gray": rgb("7d7f82"), "Charcoal": rgb("3a3c40"), "Navy": rgb("1d2a47"), "Blue": rgb("2c5590"), "Sky blue": rgb("7fa9c9"), "Teal": rgb("1f6b6c"),
    "Green": rgb("2f6a3c"), "Forest green": rgb("22402c"), "Olive": rgb("585a34"), "Mint": rgb("9cc7ad"), "Yellow": rgb("d9b43a"), "Mustard": rgb("b0832a"), "Orange": rgb("c8641f"), "Rust": rgb("8d4522"),
    "Red": rgb("a32a27"), "Maroon": rgb("5c1c24"), "Pink": rgb("d38ea0"), "Hot pink": rgb("c43d77"), "Purple": rgb("58346f"), "Lavender": rgb("a496c4"), "Brown": rgb("5c3f2a"), "Tan": rgb("b09a72"),
    "Khaki": rgb("9a8a62"), "Cream": rgb("d9cdb0"), "Beige": rgb("bcab8b"), "Peach": rgb("dba488"),
}
C = COLORS
STEEL, GOLD = rgb("9aa0a6"), rgb("c9a13c")
LIME, SAFETY = rgb("b7d327"), rgb("e2621b")
WOODLAND = [rgb("55593a"), rgb("2d3b26"), rgb("4a3524"), rgb("191a18")]
DESERT = [rgb("b39e74"), rgb("8b7449"), rgb("d0c096")]
LEAVES = [rgb("7a6a48"), rgb("3e3520"), rgb("a08f66"), rgb("4e5a30")]
SNOW = [rgb("cfd3d4"), rgb("8d9496"), rgb("53585a")]

ITEMS = []
_ids = set()


def add(name, shape, paint, tags="casual", sex=None, made=None, thick=None):
    """made: the material, if neither the paint nor the name tells (stuff.py). sex "": also for those who usually don't wear it."""
    key = "".join(ch if ch.isalnum() else "_" for ch in name.lower()).strip("_")
    while "__" in key:
        key = key.replace("__", "_")
    assert key not in _ids, name
    _ids.add(key)
    slot, layer, lb, usual, how = SHAPE_FACTS[shape]
    material, how = (made, thick or how) if made else stuff.of(name, slot, getattr(paint, "cloth", ""), usual, thick or how)
    ITEMS.append({"id": key, "name": name, "shape": shape, "slot": slot, "layer": layer, "made": material, **stuff.facts(material, how, lb, usual), "tags": tags.split(),
                  "sex": ("w" if shape in WOMENS else "") if sex is None else sex, "whole": shape in WHOLE, "paint": paint})


def do(*steps):
    """A painter from steps: (function, arguments...) or (function, arguments..., {options})."""
    def paint(c):
        for f, *a in steps:
            k = a.pop() if a and isinstance(a[-1], dict) else {}
            f(c, *a, **k)
    paint.cloth = steps[0][0].__name__
    return paint


def dark(c, k=0.55):
    return tuple(x * k for x in c)


def light(c, k=1.35, plus=0.04):
    return tuple(min(x * k + plus, 1) for x in c)


# ==================================================================== shirts
for n in ("White", "Black", "Gray", "Navy", "Red", "Forest green", "Mustard", "Sky blue", "Maroon", "Olive", "Orange", "Pink", "Teal"):
    add(f"{n} t-shirt", "tee", do((plain, C[n]), (hem, dark(C[n], 0.8), {"wide": 0.014})), "casual summer" + (" plain" if n in ("White", "Black", "Gray", "Navy") else ""))
for n, base, what, ink, tags in (
        ("Mitten State t-shirt", "Navy", "MITTEN", C["Yellow"], "casual tourist"), ("Up North t-shirt", "Forest green", "UP|NORTH", WHITE, "casual tourist"),
        ("Yooper t-shirt", "Red", "YOOPER", WHITE, "casual tourist"), ("Lake life t-shirt", "Sky blue", "WAVE", C["Navy"], "casual summer tourist"),
        ("Skull t-shirt", "Black", "SKULL", WHITE, "casual rock"), ("Smiley t-shirt", "Yellow", "SMILE", C["Black"], "casual"), ("Star t-shirt", "Charcoal", "STAR", C["Red"], "casual rock"),
        ("Lightning t-shirt", "Black", "BOLT", C["Yellow"], "casual rock"), ("Deer camp t-shirt", "Olive", "DEER", C["Cream"], "casual hunter"), ("Gone fishing t-shirt", "Gray", "FISH", C["Navy"], "casual hunter"),
        ("Big paw t-shirt", "Orange", "PAW", C["Navy"], "casual"), ("Pine tree t-shirt", "Cream", "PINE", C["Forest green"], "casual tourist"), ("Muscle car t-shirt", "White", "CAR", C["Red"], "casual"),
        ("Old Glory t-shirt", "Navy", "FLAG", WHITE, "casual farm"), ("Heart t-shirt", "White", "HEART", C["Red"], "casual"), ("Staff t-shirt", "Black", "STAFF", WHITE, "casual rock"),
        ("Class of 26 t-shirt", "Purple", "CLASS|OF 26", WHITE, "casual student"), ("World's okayest dad t-shirt", "Gray", "OKAYEST|DAD", C["Black"], "casual home"),
        ("Free hugs t-shirt", "Hot pink", "FREE|HUGS", WHITE, "casual"), ("I survived t-shirt", "White", "I SUR|VIVED", C["Red"], "casual"), ("Euchre champ t-shirt", "Green", "EUCHRE|CHAMP", WHITE, "casual home"),
        ("Ope t-shirt", "Teal", "OPE!", WHITE, "casual tourist"), ("Detroit t-shirt", "Black", "DET|ROIT", C["Gray"], "casual"), ("Say yes to pop t-shirt", "Red", "IT'S|POP", WHITE, "casual")):
    add(n, "tee", do((plain, C[base]), (hem, dark(C[base], 0.8), {"wide": 0.014}), (stamp, what, ink)), tags)
for n, a, b, k in (("Blue striped t-shirt", "White", "Blue", {}), ("Red striped t-shirt", "Cream", "Red", {}), ("Black striped t-shirt", "Gray", "Black", {"size": 0.08}), ("Sailor t-shirt", "White", "Navy", {"size": 0.035, "share": 0.35}),
                   ("Bumblebee t-shirt", "Yellow", "Black", {"size": 0.10})):
    add(n, "tee", do((stripes, C[a], C[b], k), (hem, C[b], {"where": "neck"})), "casual summer")
add("Rainbow tie-dye t-shirt", "tee", do((tie_dye, [C["Red"], C["Orange"], C["Yellow"], C["Green"], C["Blue"], C["Purple"]])), "casual hippie summer")
add("Blue tie-dye t-shirt", "tee", do((tie_dye, [C["Blue"], C["Sky blue"], C["White"]])), "casual hippie summer")
add("Camo t-shirt", "tee", do((camo, WOODLAND)), "casual hunter")
for n, a, b in (("Red ringer t-shirt", "White", "Red"), ("Navy ringer t-shirt", "Gray", "Navy"), ("Green ringer t-shirt", "Cream", "Green")):
    add(n, "tee", do((plain, C[a]), (hem, C[b], {"wide": 0.02, "where": "neck"}), (hem, C[b], {"wide": 0.02, "where": "sleeves"})), "casual student")
for n in ("White", "Gray", "Black", "Peach", "Lavender"):
    add(f"{n} v-neck", "tee_v", do((plain, C[n]), (hem, dark(C[n], 0.82), {"wide": 0.012})), "casual")
for n, a, b in (("Red raglan shirt", "White", "Red"), ("Navy raglan shirt", "Gray", "Navy"), ("Black raglan shirt", "White", "Black"), ("Green raglan shirt", "Cream", "Forest green")):
    add(n, "tee_long", do((plain, C[a]), (sleeves, C[b]), (hem, C[b], {"where": "neck"})), "casual student")
for n in ("White", "Black", "Navy", "Olive"):
    add(f"{n} long sleeve shirt", "tee_long", do((plain, C[n]), (cuff, dark(C[n], 0.8), 0.02)), "casual plain")
add("Waffle thermal shirt", "tee_long", do((knit, C["Cream"], 0.02, 0.12), (cuff, dark(C["Cream"], 0.8), 0.04)), "casual winter work")
add("Red thermal shirt", "tee_long", do((knit, C["Maroon"], 0.02, 0.12), (cuff, dark(C["Maroon"], 0.8), 0.04)), "casual winter work")
add("Camo long sleeve shirt", "tee_long", do((camo, LEAVES)), "hunter")
add("Safety yellow work shirt", "tee_long", do((plain, LIME), (tape, STEEL, SAFETY)), "construction")
for n in ("White", "Black", "Gray", "Red", "Navy"):
    add(f"{n} tank top", "tank", do((plain, C[n]), (hem, dark(C[n], 0.8))), "summer casual gym")
for n, num, a, b in (("Red basketball jersey", "23", "Red", "White"), ("Blue basketball jersey", "7", "Blue", "White"), ("Teal basketball jersey", "33", "Teal", "White"), ("Black basketball jersey", "11", "Black", "Red")):
    add(n, "tank", do((plain, C[a]), (panel, C[b], 0.025), (hem, C[b]), (stamp, num, C[b]), (stamp, num, C[b], {"back": True, "size": 0.22})), "sport summer")
for n, num, a, b in (("Blue football jersey", "20", "Blue", "White"), ("Green football jersey", "16", "Forest green", "White"), ("Navy football jersey", "2", "Navy", "Yellow"), ("White football jersey", "81", "White", "Blue")):
    add(n, "tee", do((plain, C[a]), (chest_band, C[b], {"y": 9.0, "high": 0.05}), (hem, C[b], {"where": "neck"}), (stamp, num, C[b], {"size": 0.20}), (stamp, num, C[b], {"back": True, "size": 0.26})), "sport casual")
for n, num, a, b in (("Red hockey jersey", "19", "Red", "White"), ("Green hockey jersey", "4", "Green", "White"), ("Yellow hockey jersey", "88", "Mustard", "Black")):
    add(n, "sweater", do((plain, C[a]), (chest_band, C[b], {"y": 1.00, "high": 0.06}), (chest_band, C[b], {"y": 9.0, "high": 0.08}), (stamp, num, C[b], {"back": True, "size": 0.26}), (stamp, "STAR", C[b])), "sport casual winter")
add("Navy pinstripe baseball jersey", "shirt_short", do((stripes, C["White"], C["Navy"], 0.03, 0.16, {"up": True}), (stamp, "D", C["Navy"], {"x": 0.075, "y": 1.29, "size": 0.06}), (buttons, C["Navy"])), "sport casual")
add("Gray baseball jersey", "shirt_short", do((plain, C["Gray"]), (stamp, "DETROIT", C["Navy"], {"y": 1.28, "size": 0.21}), (buttons, C["Navy"])), "sport casual")
add("Bowling shirt", "shirt_short", do((plain, C["Black"]), (panel, C["Cream"], 0.06), (part, 2, C["Cream"]), (buttons,)), "casual party")
add("Lucky strike bowling shirt", "shirt_short", do((plain, C["Teal"]), (yoke, C["Cream"]), (part, 2, C["Cream"]), (buttons,)), "casual party")
for n in ("White", "Navy", "Red", "Sky blue", "Green", "Khaki"):
    add(f"{n} polo", "polo", do((plain, C[n]), (part, 2, dark(C[n], 0.86)), (hem, dark(C[n], 0.86), {"where": "sleeves"}), (buttons, WHITE, {"low": 1.36, "step": 0.03})), "office casual golf")
add("Striped golf polo", "polo", do((stripes, C["White"], C["Teal"], {"size": 0.06, "share": 0.3}), (part, 2, C["Teal"])), "golf casual")
# flannel
for n, a, b, c2 in (("Red flannel shirt", "Red", "Black", None), ("Green flannel shirt", "Forest green", "Black", C["Yellow"]), ("Blue flannel shirt", "Blue", "Navy", WHITE), ("Yellow flannel shirt", "Mustard", "Brown", C["Red"]),
                    ("Gray flannel shirt", "Gray", "Charcoal", WHITE), ("Purple flannel shirt", "Purple", "Black", C["Lavender"])):
    add(n, "shirt", do((plaid, C[a], C[b], c2), (buttons, WHITE), (pocket, {"flap": True})), "farm casual work winter hunter")
for n, a, b, c2 in (("Open red flannel", "Red", "Navy", WHITE), ("Open brown flannel", "Brown", "Black", C["Tan"]), ("Open teal flannel", "Teal", "Navy", C["Mustard"])):
    add(n, "shirt_open", do((plaid, C[a], C[b], c2)), "casual farm rock")
add("Open denim shirt", "shirt_open", do((denim, rgb("52708f"), 0.2), (pocket, {"flap": True})), "casual rock")
add("Denim shirt", "shirt", do((denim, rgb("466585"), 0.2), (buttons, STEEL), (pocket, {"flap": True})), "farm casual")
add("Black denim shirt", "shirt", do((denim, rgb("2a2b2f"), 0.2), (buttons, STEEL), (pocket, {"flap": True})), "rock casual")
add("White cowboy shirt", "shirt", do((plain, C["Cream"]), (yoke, C["Maroon"]), (buttons, STEEL), (pocket, {"flap": True})), "farm")
add("Black cowboy shirt", "shirt", do((plain, C["Black"]), (yoke, C["Red"]), (buttons, WHITE), (pocket, {"flap": True})), "farm")
for n in ("Khaki", "Olive", "Gray", "Navy"):
    add(f"{n} work shirt", "shirt", do((plain, C[n]), (buttons, dark(C[n])), (pocket, {"flap": True})), "work farm")
for n, a, p in (("Red Hawaiian shirt", "Red", [C["Yellow"], C["White"], C["Green"]]), ("Blue Hawaiian shirt", "Blue", [C["White"], C["Sky blue"], C["Mint"]]), ("Black Hawaiian shirt", "Black", [C["Hot pink"], C["Orange"], C["Green"]]),
                ("Green Hawaiian shirt", "Teal", [C["Cream"], C["Peach"], C["Yellow"]])):
    add(n, "shirt_short", do((flowers, C[a], p, 0.075, 0.36), (buttons,)), "summer party tourist")
add("Checked summer shirt", "shirt_short", do((plaid, C["White"], C["Sky blue"], None, 0.05), (buttons,)), "summer office casual")
add("Yellow summer shirt", "shirt_short", do((plain, C["Yellow"]), (buttons,), (pocket, {"x": 0.08, "both": False})), "summer casual")
# dress shirts, with and without ties
for n, a, t, u in (("White dress shirt", "White", None, None), ("Blue dress shirt", "Sky blue", None, None), ("Pink dress shirt", "Pink", None, None), ("Black dress shirt", "Black", None, None), ("White shirt and red tie", "White", "Red", None),
                   ("White shirt and black tie", "White", "Black", None), ("Blue shirt and navy tie", "Sky blue", "Navy", "White"), ("White shirt and striped tie", "White", "Forest green", "Yellow"), ("Gray shirt and purple tie", "Gray", "Purple", None)):
    add(n, "shirt_tucked", do((plain, C[a], 0.02), (buttons, dark(C[a], 0.75), {"line": dark(C[a], 0.8)}), (cuff, dark(C[a], 0.9), 0.035), *([(tie, C[t], C[u] if u else None)] if t else [])), "office formal")
add("Pinstripe dress shirt", "shirt_tucked", do((stripes, C["White"], C["Blue"], 0.022, 0.25, {"up": True}), (part, 2, WHITE), (buttons,)), "office formal")
# sweaters and hoodies
for n in ("Cream", "Navy", "Forest green", "Maroon", "Gray", "Mustard"):
    add(f"{n} knit sweater", "sweater", do((knit, C[n], 0.024), (cuff, dark(C[n], 0.85), 0.035)), "winter casual office home")
for n, a, b in (("Red Nordic sweater", "Red", "White"), ("Blue Nordic sweater", "Navy", "White"), ("Green Nordic sweater", "Forest green", "Cream")):
    add(n, "sweater", do((nordic, C[a], C[b]), (cuff, C[b], 0.02)), "winter holiday")
add("Ugly Christmas sweater", "sweater", do((nordic, C["Forest green"], C["Red"]), (stamp, "PINE", WHITE, {"size": 0.20, "y": 1.17})), "winter holiday")
add("Argyle sweater", "sweater", do((knit, C["Charcoal"]), (dots, C["Charcoal"], C["Teal"], 0.09, 0.42)), "winter office golf")
add("Striped sweater", "sweater", do((stripes, C["Cream"], C["Rust"], {"size": 0.10}), (cuff, C["Rust"], 0.03)), "winter casual")
add("Freddy sweater", "sweater", do((stripes, C["Maroon"], C["Forest green"], {"size": 0.08})), "winter casual rock")
for n in ("Black", "White", "Brown"):
    add(f"{n} turtleneck", "turtleneck", do((knit, C[n], 0.012, 0.10)), "winter office casual")
for n in ("Gray", "Black", "Navy", "Red", "Forest green", "Purple"):
    add(f"{n} hoodie", "hoodie", do((plain, C[n]), (cuff, dark(C[n], 0.8), 0.04), (pocket, 0.0, 1.03, 0.22, 0.12, {"both": False}), (part, 2, dark(C[n], 0.88))), "casual student winter plain")
for n, a, what, ink, t in (("Michigan hoodie", "Navy", "MICH|IGAN", C["Yellow"], "student tourist"), ("Great Lakes hoodie", "Teal", "GREAT|LAKES", WHITE, "tourist"), ("Skull hoodie", "Black", "SKULL", C["Red"], "rock"),
                           ("Bolt hoodie", "Charcoal", "BOLT", C["Orange"], "student"), ("Ann Arbor hoodie", "Mustard", "ANN|ARBOR", C["Navy"], "student tourist"), ("Lansing hoodie", "Green", "LAN|SING", WHITE, "student tourist")):
    add(n, "hoodie", do((plain, C[a]), (cuff, dark(C[a], 0.8), 0.04), (pocket, 0.0, 1.03, 0.22, 0.12, {"both": False}), (part, 2, dark(C[a], 0.88)), (stamp, what, ink, {"y": 1.23})), "casual winter " + t)
add("Camo hoodie", "hoodie", do((camo, LEAVES), (cuff, C["Brown"], 0.04)), "hunter casual winter")
add("Blaze orange hoodie", "hoodie", do((plain, SAFETY), (cuff, dark(SAFETY, 0.8), 0.04), (pocket, 0.0, 1.03, 0.22, 0.12, {"both": False})), "hunter construction winter")
add("Tie-dye hoodie", "hoodie", do((tie_dye, [C["Purple"], C["Hot pink"], C["Sky blue"]]), (cuff, C["Purple"], 0.03)), "hippie casual")
# at work
for n in ("Teal", "Blue", "Green", "Maroon", "Purple", "Pink"):
    add(f"{n} scrubs top", "scrubs", do((plain, C[n], 0.02), (hem, dark(C[n], 0.8), {"wide": 0.018}), (pocket, {"x": 0.085, "y": 1.26, "both": False})), "medical")
add("Cartoon scrubs top", "scrubs", do((flowers, C["Sky blue"], [C["Yellow"], C["Pink"], C["White"]], 0.06), (hem, C["Blue"], {"wide": 0.018})), "medical")
for n, a, b, line, back in (("McFatface crew shirt", "Red", "Yellow", "M", "McFATFACE"), ("Weijer team shirt", "Navy", "Red", "W", "WEIJER"), ("Speedball cashier shirt", "Red", "White", "S", "SPEEDBALL"), ("Clown Bitch crew shirt", "White", "Red", "CB", "CLOWN|BITCH"),
                            ("Taco Shell crew shirt", "Purple", "Hot pink", "TS", "TACO|SHELL"), ("Burger Queen crew shirt", "Brown", "Orange", "BQ", "BURGER|QUEEN"), ("420 Blaze It shirt", "Black", "Green", "420", "BLAZE|IT"),
                            ("Pothead Express shirt", "Green", "Yellow", "PX", "POTHEAD|EXPRESS")):
    add(n, "polo" if a != "Black" else "tee", do((plain, C[a]), (part, 2, C[b]), (hem, C[b], {"where": "sleeves"}), (stamp, line, C[b], {"x": 0.080, "y": 1.29, "size": 0.065}), (stamp, back, C[b], {"back": True, "size": 0.24})), "food" if a in ("Red", "White", "Purple", "Brown") and "Speed" not in n else "store")
add("Vulvalean mechanic shirt", "shirt_short", do((plain, C["Forest green"]), (panel, C["White"], 0.03), (stamp, "VL", C["Red"], {"x": 0.08, "y": 1.29, "size": 0.06}), (stamp, "VULVA|LEAN", WHITE, {"back": True, "size": 0.23}), (buttons,)), "mechanic")
add("Family Steal mechanic shirt", "shirt_short", do((stripes, C["Gray"], C["Navy"], 0.03, 0.3, {"up": True}), (badge, WHITE, {"r": 0.018, "wide": 1.6}), (stamp, "FAMILY|STEAL", C["Red"], {"back": True, "size": 0.23}), (buttons,)), "mechanic")
add("Police uniform shirt", "shirt_tucked", do((plain, C["Navy"], 0.02), (buttons, STEEL), (pocket, {"flap": True}), (badge, GOLD, {"x": 0.085, "y": 1.335, "r": 0.017}), (stamp, "STAR", C["Navy"], {"x": 0.085, "y": 1.335, "size": 0.024}), (tie, C["Black"])), "police")
add("Sheriff uniform shirt", "shirt_tucked", do((plain, C["Tan"], 0.02), (buttons, C["Brown"]), (pocket, {"flap": True}), (part, 2, C["Brown"]), (badge, GOLD, {"x": 0.085, "y": 1.335, "r": 0.018}), (tie, C["Brown"])), "sheriff")
add("Park ranger shirt", "shirt", do((plain, C["Gray"], 0.02), (buttons, C["Black"]), (pocket, {"flap": True, "color": dark(C["Gray"], 0.9)}), (badge, GOLD, {"x": 0.085, "y": 1.335}), (part, 2, C["Forest green"])), "ranger")
add("Security guard shirt", "shirt_tucked", do((plain, C["White"], 0.02), (buttons, C["Black"]), (badge, GOLD, {"y": 1.32}), (stamp, "SECURITY", C["Black"], {"back": True, "size": 0.26}), (tie, C["Black"])), "security")
add("Paramedic shirt", "shirt_tucked", do((plain, C["Navy"], 0.02), (stamp, "CROSS", C["Red"], {"x": 0.085, "size": 0.05, "y": 1.30}), (stamp, "EMS", WHITE, {"back": True, "size": 0.22}), (buttons, STEEL)), "ems")
add("Mail carrier shirt", "shirt_short", do((plain, C["Sky blue"]), (stripes, C["Sky blue"], light(C["Sky blue"]), 0.03, 0.2, {"up": True}), (badge, C["Navy"], {"wide": 1.6}), (buttons,)), "mail")
add("Prison jumpsuit top", "scrubs", do((plain, C["Orange"]), (stamp, "INMATE", C["Black"], {"back": True, "size": 0.26}), (hem, dark(C["Orange"]))), "prison")
add("Army shirt", "shirt", do((digital, [rgb("767760"), rgb("4e5241"), rgb("a29b7c")]), (pocket, {"flap": True}), (badge, C["Black"], {"wide": 2.2, "r": 0.010, "y": 1.33})), "army")
add("Woodland army shirt", "shirt", do((camo, WOODLAND), (pocket, {"flap": True})), "army hunter")
add("Chef's jacket", "shirt", do((plain, C["White"], 0.02), (buttons, C["Black"], {"step": 0.05, "low": 1.0}), (part, 2, WHITE)), "chef")
add("Hospital gown", "gown", do((dots, C["Mint"], C["Teal"], 0.05, 0.16), (hem, C["Teal"])), "patient")
# hers
for n in ("White", "Black", "Pink", "Yellow", "Red"):
    add(f"{n} crop top", "crop", do((plain, C[n]), (hem, dark(C[n], 0.85))), "summer casual party student")
for n in ("White", "Black", "Lavender", "Teal"):
    add(f"{n} camisole", "camisole", do((plain, C[n]), (hem, dark(C[n], 0.85))), "summer casual home")
for n, a, p in (("Flowered blouse", "Cream", ["Pink", "Red", "Green"]), ("Blue flowered blouse", "Navy", ["White", "Sky blue"]), ("Sunflower blouse", "White", ["Yellow", "Mustard"])):
    add(n, "blouse", do((flowers, C[a], [C[q] for q in p])), "casual office summer")
for n in ("White", "Sky blue", "Peach", "Black", "Maroon"):
    add(f"{n} blouse", "blouse", do((plain, C[n], 0.02), (hem, dark(C[n], 0.85)), (buttons, WHITE, {"top": 1.34})), "office casual")
add("Polka dot blouse", "blouse", do((dots, C["Red"], C["White"])), "casual office")
for n in ("Black", "Hot pink", "Teal", "Gray"):
    add(f"{n} sports bra", "sports_bra", do((plain, C[n]), (hem, light(C[n]))), "gym")
for n, a, p in (("Yellow sundress", "Yellow", ["White"]), ("Red flowered sundress", "Red", ["White", "Pink"]), ("Blue flowered sundress", "Sky blue", ["White", "Yellow"]), ("White flowered sundress", "White", ["Pink", "Lavender", "Green"])):
    add(n, "sundress", do((flowers, C[a], [C[q] for q in p])), "summer party tourist")
for n in ("Black", "Red", "Navy", "Teal"):
    add(f"{n} dress", "dress", do((plain, C[n], 0.02), (hem, dark(C[n], 0.8))), "party office formal")
add("Polka dot dress", "dress", do((dots, C["Black"], C["White"])), "party casual")
add("Gingham dress", "dress", do((plaid, C["White"], C["Sky blue"], None, 0.05)), "farm casual")
add("Retro waitress dress", "dress", do((plain, C["Mint"]), (hem, WHITE), (chest_band, WHITE, {"y": 1.02, "high": 0.03, "arms": False})), "food")
add("Pioneer dress", "long_dress", do((flowers, C["Brown"], [C["Cream"]], 0.05, 0.16)), "church")
add("Black gown", "long_dress", do((plain, C["Black"], 0.02)), "formal church")
add("Wedding dress", "long_dress", do((plain, rgb("e6e3dc"), 0.02), (dots, rgb("e6e3dc"), rgb("cfcac0"), 0.03, 0.2)), "wedding")
add("Bridesmaid dress", "long_dress", do((plain, C["Lavender"], 0.02)), "wedding formal")

# ==================================================================== legs
for n, col, shape, k in (("Blue jeans", "34506f", "jeans", {}), ("Dark blue jeans", "222f45", "jeans", {"fade": 0.25}), ("Light blue jeans", "7390ab", "jeans", {}), ("Black jeans", "222226", "jeans", {"fade": 0.2}), ("Gray jeans", "5d6167", "jeans", {}),
                         ("Ripped jeans", "456383", "jeans", {"holes": True}), ("Slim blue jeans", "2f4866", "slim", {}), ("Slim black jeans", "1e1e22", "slim", {"fade": 0.2}), ("Ripped slim jeans", "7893ad", "slim", {"holes": True}),
                         ("Slim white jeans", "cfccc4", "slim", {"fade": 0.0}), ("Baggy blue jeans", "4b6888", "baggy", {}), ("Baggy black jeans", "2a2a2e", "baggy", {}), ("Bell-bottom jeans", "3a5878", "bootcut", {}), ("Cowboy jeans", "2b415e", "bootcut", {})):
    add(n, shape, do((denim, rgb(col), k), (pants_front, dark(rgb(col), 0.45), rgb("4a3322") if shape in ("jeans", "bootcut") else None)), "casual " + ("farm work " if shape in ("jeans", "bootcut") else "student ") + ("rock" if "lack" in n or "ipped" in n else ""))
for n, a in (("Khaki pants", "Khaki"), ("Gray slacks", "Gray"), ("Black slacks", "Black"), ("Navy slacks", "Navy"), ("Brown slacks", "Brown"), ("Beige slacks", "Beige")):
    add(n, "slacks", do((plain, C[a], 0.03), (seam, dark(C[a], 0.7), 0.4), (pants_front, dark(C[a]), C["Black"] if a != "Brown" else rgb("2e1c12"))), "office formal" + (" casual golf store" if a in ("Khaki", "Beige") else ""))
add("Pinstripe suit pants", "slacks", do((stripes, C["Charcoal"], C["Gray"], 0.03, 0.12, {"up": True}), (pants_front, C["Black"], C["Black"])), "office formal")
add("Plaid golf pants", "slacks", do((plaid, C["Cream"], C["Green"], C["Red"]), (pants_front, C["Brown"], WHITE)), "golf")
add("Police uniform pants", "slacks", do((plain, rgb("161d30"), 0.03), (side_stripe, C["Blue"]), (pants_front, C["Black"], C["Black"], STEEL)), "police security ems")
add("Sheriff uniform pants", "slacks", do((plain, C["Brown"], 0.03), (side_stripe, C["Tan"]), (pants_front, C["Black"], C["Black"])), "sheriff")
add("Mail carrier pants", "slacks", do((plain, C["Charcoal"], 0.03), (side_stripe, C["Red"]), (pants_front, C["Black"], C["Black"])), "mail")
for n, a in (("Olive cargo pants", "Olive"), ("Tan cargo pants", "Tan"), ("Black cargo pants", "Black"), ("Gray cargo pants", "Charcoal")):
    add(n, "baggy", do((plain, C[a]), (cargo, dark(C[a])), (seam, dark(C[a])), (pants_front, dark(C[a]), dark(C[a], 0.4))), "work casual army hunter ranger" + (" ems security" if a == "Black" else ""))
add("Army pants", "baggy", do((digital, [rgb("767760"), rgb("4e5241"), rgb("a29b7c")]), (cargo, C["Black"]), (pants_front, C["Black"], C["Tan"])), "army")
add("Woodland camo pants", "baggy", do((camo, WOODLAND), (cargo, C["Black"]), (pants_front, C["Black"], C["Black"])), "army hunter")
add("Hunting pants", "baggy", do((camo, LEAVES), (cargo, C["Brown"]), (pants_front, C["Brown"], C["Brown"])), "hunter")
add("Snow camo pants", "baggy", do((camo, SNOW), (cargo, C["Charcoal"])), "army winter")
add("Brown work pants", "jeans", do((plain, C["Brown"], 0.08), (seam, dark(C["Brown"])), (pants_front, dark(C["Brown"]), C["Black"])), "work construction farm mechanic")
add("Tan work pants", "jeans", do((plain, C["Tan"], 0.08), (seam, dark(C["Tan"])), (pants_front, dark(C["Tan"]), C["Brown"])), "work construction farm")
add("Navy work pants", "jeans", do((plain, C["Navy"], 0.06), (seam, dark(C["Navy"])), (pants_front, dark(C["Navy"]), C["Black"])), "work mechanic")
add("Safety work pants", "baggy", do((plain, SAFETY), (tape, STEEL, LIME, {"rows": (0.30, 0.38), "upright": False}), (pants_front, dark(SAFETY), C["Black"])), "construction")
add("Snow pants", "baggy", do((quilt, C["Navy"], 0.11)), "winter")
add("Black snow pants", "baggy", do((quilt, C["Black"], 0.11)), "winter")
for n, a, b in (("Gray sweatpants", "Gray", None), ("Black sweatpants", "Black", None), ("Navy sweatpants", "Navy", None), ("Black track pants", "Black", "White"), ("Red track pants", "Red", "White"), ("Navy track pants", "Navy", "Yellow"), ("Green track pants", "Green", "White")):
    add(n, "sweatpants", do((plain, C[a]), (cuff, dark(C[a], 0.8), 0.04), *([(side_stripe, C[b], 3 if b == "White" else 1)] if b else [])), "sport casual home student" + (" gym" if b else ""))
for n, a, b in (("Red plaid pajama pants", "Red", "Black"), ("Blue plaid pajama pants", "Navy", "Green"), ("Pink plaid pajama pants", "Pink", "White")):
    add(n, "sweatpants", do((plaid, C[a], C[b], WHITE)), "home")
add("Duck pajama pants", "sweatpants", do((dots, C["Sky blue"], C["Yellow"], 0.07, 0.22)), "home")
for n in ("Teal", "Blue", "Green", "Maroon", "Purple", "Pink"):
    add(f"{n} scrubs pants", "sweatpants", do((plain, C[n], 0.02), (seam, dark(C[n]))), "medical")
add("Prison jumpsuit pants", "sweatpants", do((plain, C["Orange"]), (seam, dark(C["Orange"]))), "prison")
add("Chef's pants", "sweatpants", do((plaid, C["White"], C["Black"], None, 0.035)), "chef")
for n in ("Black", "Gray", "Purple", "Navy", "Teal"):
    add(f"{n} leggings", "leggings", do((plain, C[n]), (hem, light(C[n], 1.2), {"wide": 0.03})), "gym casual student")
add("Galaxy leggings", "leggings", do((tie_dye, [C["Purple"], C["Navy"], C["Hot pink"]]),), "gym hippie")
add("Camo leggings", "leggings", do((camo, WOODLAND)), "gym casual")
for n, a in (("Khaki shorts", "Khaki"), ("Navy shorts", "Navy"), ("Olive shorts", "Olive"), ("Gray shorts", "Gray")):
    add(n, "shorts", do((plain, C[a]), (seam, dark(C[a])), (pants_front, dark(C[a]), rgb("4a3322"))), "summer casual golf tourist")
add("Denim shorts", "shorts", do((denim, rgb("4b6b8c")), (pants_front, C["Navy"], rgb("4a3322"))), "summer casual")
add("Plaid shorts", "shorts", do((plaid, C["Cream"], C["Navy"], C["Red"])), "summer casual golf")
for n, a, p in (("Flowered swim trunks", "Teal", ["White", "Yellow"]), ("Red swim trunks", "Red", ["White"]), ("Shark swim trunks", "Navy", ["Gray", "White"])):
    add(n, "shorts", do((flowers, C[a], [C[q] for q in p], 0.08, 0.34)), "summer beach")
for n, a, b in (("Red basketball shorts", "Red", "White"), ("Black basketball shorts", "Black", "Red"), ("Blue basketball shorts", "Blue", "White"), ("Gray gym shorts", "Gray", "Black")):
    add(n, "long_shorts", do((plain, C[a]), (side_stripe, C[b], 1, 0.035), (hem, C[b])), "sport gym summer")
for n, a in (("Tan cargo shorts", "Tan"), ("Olive cargo shorts", "Olive"), ("Camo cargo shorts", None)):
    add(n, "long_shorts", do((camo, WOODLAND) if a is None else (plain, C[a]), (cargo, C["Black"] if a is None else dark(C[a])), (pants_front, C["Black"], C["Black"])), "summer casual tourist" + (" hunter" if a is None else ""))
for n, f in (("Cutoff jean shorts", (denim, rgb("5e7f9f"))), ("Black jean shorts", (denim, rgb("242428"))), ("White shorts", (plain, C["White"])), ("Pink running shorts", (plain, C["Hot pink"])), ("Black running shorts", (plain, C["Black"]))):
    add(n, "short_shorts", do(f, *([(side_stripe, WHITE), (hem, WHITE)] if "running" in n else [(pants_front, C["Navy"])])), "summer " + ("gym" if "running" in n else "casual student"))
for n, f in (("Black skirt", (plain, C["Black"])), ("Gray skirt", (plain, C["Gray"])), ("Red plaid skirt", (plaid, C["Red"], C["Navy"], C["Yellow"])), ("Green plaid skirt", (plaid, C["Forest green"], C["Navy"], WHITE)), ("Flowered skirt", (flowers, C["Cream"], [C["Red"], C["Green"]])),
             ("Denim skirt", (denim, rgb("3e5c7c"), 0.1))):
    add(n, "skirt", do(f), "casual office student church")
for n, f in (("Black mini skirt", (plain, C["Black"])), ("Denim mini skirt", (denim, rgb("6a89a8"), 0.1)), ("Red leather mini skirt", (leather, C["Maroon"])), ("Hot pink mini skirt", (plain, C["Hot pink"]))):
    add(n, "mini", do(f), "party student summer")
for n, f in (("Long black skirt", (plain, C["Black"])), ("Long flowered skirt", (flowers, C["Maroon"], [C["Cream"], C["Mustard"]])), ("Hippie skirt", (tie_dye, [C["Orange"], C["Purple"], C["Teal"]])), ("Long denim skirt", (denim, rgb("37516e"), 0.1))):
    add(n, "long_skirt", do(f), "church casual hippie")
for n, f, ln in (("Denim overalls", (denim, rgb("3a5674")), C["Navy"]), ("Striped railroad overalls", (stripes, C["Cream"], C["Navy"], 0.022, 0.4, {"up": True}), C["Navy"]), ("Brown duck overalls", (plain, rgb("7a552f"), 0.08), rgb("3b2612")),
                 ("Black overalls", (denim, rgb("26262a")), C["Black"]), ("White painter's overalls", (plain, C["White"]), C["Gray"])):
    add(n, "overalls", do(f, (pocket, 0.0, 1.21, 0.13, 0.10, {"both": False, "line": ln}), (pants_front, ln)), "farm work" + (" painter" if "ainter" in n else ""))
add("Fishing waders", "overalls", do((plain, C["Olive"], 0.02), (part, 3, C["Black"])), "fisher")
add("Firefighter pants", "overalls", do((plain, rgb("8d7a4a"), 0.06), (part, 3, C["Red"]), (tape, STEEL, LIME, {"rows": (0.24, 0.34), "upright": False})), "fire")

# ==================================================================== over the shirt
for n, f, extra in (("Blue jean jacket", (denim, rgb("4a6a8b"), 0.2), [(buttons, STEEL), (pocket, {"flap": True})]), ("Black jean jacket", (denim, rgb("26272b"), 0.2), [(buttons, STEEL), (pocket, {"flap": True})]),
                    ("Black leather jacket", (leather, rgb("17171a")), [(zipper, STEEL)]), ("Brown leather jacket", (leather, rgb("4a2f1e")), [(zipper, GOLD), (pocket, 0.10, 1.05, 0.08, 0.10)]), ("Brown work jacket", (plain, rgb("7a552f"), 0.08), [(part, 2, C["Brown"]), (zipper, GOLD), (pocket, 0.10, 1.05, 0.10, 0.11)]),
                    ("Green work jacket", (plain, C["Forest green"], 0.06), [(zipper,), (pocket, 0.10, 1.05, 0.10, 0.11)]), ("Army field jacket", (plain, C["Olive"], 0.06), [(zipper, C["Black"]), (pocket, {"flap": True}), (pocket, 0.10, 1.03, 0.11, 0.12, {"flap": True})]),
                    ("Camo hunting jacket", (camo, LEAVES), [(zipper, C["Brown"]), (pocket, 0.10, 1.05, 0.11, 0.12, {"flap": True})]), ("Snow camo jacket", (camo, SNOW), [(zipper, C["Charcoal"])]),
                    ("Blaze orange hunting jacket", (plain, SAFETY), [(zipper, C["Brown"]), (pocket, 0.10, 1.05, 0.11, 0.12, {"flap": True})]), ("Navy windbreaker", (shiny, C["Navy"]), [(zipper, WHITE), (chest_band, C["White"], {"y": 1.25, "high": 0.05})]),
                    ("Red windbreaker", (shiny, C["Red"]), [(zipper, WHITE), (chest_band, C["Navy"], {"y": 1.25, "high": 0.09})]), ("Retro windbreaker", (shiny, C["Teal"]), [(chest_band, C["Hot pink"], {"y": 1.27, "high": 0.10}), (chest_band, C["Yellow"], {"y": 1.20, "high": 0.03}), (zipper, WHITE)]),
                    ("Yellow raincoat", (shiny, C["Yellow"]), [(buttons, C["Black"]), (pocket, 0.10, 1.03, 0.11, 0.12, {"flap": True})]), ("Clear blue rain jacket", (shiny, C["Sky blue"]), [(zipper, WHITE)]), ("Plaid wool jacket", (plaid, C["Red"], C["Black"], None, 0.12), [(buttons, C["Black"]), (pocket, 0.10, 1.05, 0.11, 0.12)]),
                    ("Green plaid wool jacket", (plaid, C["Forest green"], C["Black"], None, 0.12), [(buttons, C["Black"]), (pocket, 0.10, 1.05, 0.11, 0.12)]), ("Sheepskin jacket", (plain, rgb("8a6440"), 0.08), [(part, 2, C["Cream"]), (cuff, C["Cream"], 0.03), (buttons, C["Brown"])]),
                    ("Tan bomber jacket", (plain, C["Tan"]), [(cuff, C["Brown"], 0.05), (part, 2, C["Brown"]), (zipper, GOLD)])):
    t = "winter casual"
    if "work" in n or "wool" in n or "Sheep" in n: t = "winter work farm"
    if "unt" in n: t = "hunter winter"
    if "Army" in n or "Snow" in n: t = "army winter casual"
    if "leather" in n or "jean" in n: t = "rock biker casual"
    if "ain" in n and "coat" in n or "rain" in n: t = "rain fisher"
    if "breaker" in n: t = "sport casual golf"
    add(n, "jacket", do(f, *extra), t)
for n, a, b, what in (("Varsity jacket", "Navy", "Mustard", "M"), ("Red varsity jacket", "Maroon", "Cream", "E"), ("Green varsity jacket", "Forest green", "White", "L")):
    add(n, "jacket", do((plain, C[a]), (sleeves, C[b]), (cuff, C[b], 0.02), (buttons, C[b]), (stamp, what, C[b], {"x": 0.085, "y": 1.28, "size": 0.09})), "student sport")
add("Police jacket", "jacket", do((plain, rgb("161d30"), 0.03), (zipper,), (badge, GOLD, {"y": 1.30, "r": 0.018}), (stamp, "POLICE", WHITE, {"back": True, "size": 0.28}), (sleeves, rgb("141a2b"))), "police winter")
add("Sheriff jacket", "jacket", do((plain, C["Brown"], 0.03), (zipper, GOLD), (badge, GOLD, {"y": 1.30, "r": 0.018}), (stamp, "SHERIFF", C["Yellow"], {"back": True, "size": 0.28}), (part, 2, dark(C["Brown"]))), "sheriff winter")
add("Paramedic jacket", "jacket", do((plain, C["Navy"], 0.03), (tape, STEEL, LIME), (zipper,), (stamp, "EMS", WHITE, {"back": True, "size": 0.2, "y": 1.30})), "ems winter")
add("Security jacket", "jacket", do((plain, C["Black"], 0.03), (zipper,), (badge, C["Yellow"], {"r": 0.018}), (stamp, "SECURITY", C["Yellow"], {"back": True, "size": 0.28})), "security winter")
add("Firefighter coat", "jacket", do((plain, rgb("8d7a4a"), 0.06), (tape, STEEL, LIME, {"rows": (0.96, 1.20), "upright": False}), (part, 2, C["Black"]), (stamp, "FIRE", LIME, {"back": True, "size": 0.2, "y": 1.33}), (buttons, STEEL)), "fire")
add("Black firefighter coat", "jacket", do((plain, C["Black"], 0.06), (tape, STEEL, C["Yellow"], {"rows": (0.96, 1.20), "upright": False}), (buttons, STEEL)), "fire")
add("Construction jacket", "jacket", do((plain, LIME), (tape, STEEL, SAFETY), (zipper, C["Black"]), (part, 2, C["Black"])), "construction winter")
add("Orange construction jacket", "jacket", do((plain, SAFETY), (tape, STEEL, LIME), (zipper, C["Black"]), (part, 2, C["Charcoal"])), "construction winter")
for n, f in (("Open leather jacket", (leather, rgb("1a1a1c"))), ("Open jean jacket", (denim, rgb("587899"), 0.2)), ("Open army jacket", (plain, C["Olive"], 0.06)), ("Open corduroy jacket", (knit, rgb("7b5a35"), 0.018)), ("Open plaid jacket", (plaid, C["Navy"], C["Black"], C["Gray"], 0.11))):
    add(n, "jacket_open", do(f, (pocket, 0.12, 1.05, 0.08, 0.10)), "casual rock biker" if "leath" in n or "jean" in n else "casual farm")
add("Biker gang jacket", "jacket_open", do((leather, rgb("151517")), (stamp, "SKULL", WHITE, {"back": True, "size": 0.24})), "biker")
for n in ("Gray", "Black", "Navy", "Red", "Olive"):
    add(f"{n} zip-up hoodie", "zip_hoodie", do((plain, C[n]), (cuff, dark(C[n], 0.8), 0.04), (zipper, STEEL), (pocket, 0.09, 1.02, 0.12, 0.12), (part, 2, dark(C[n], 0.88))), "casual student winter")
add("Track jacket", "zip_hoodie", do((plain, C["Black"]), (side_stripe, WHITE, 3), (zipper, WHITE), (cuff, C["White"], 0.02)), "sport gym")
for n in ("Black", "Red", "Navy", "Orange", "Forest green", "Purple", "White"):
    add(f"{n} puffer coat", "puffer", do((quilt, C[n]), (zipper, C["Black"] if n != "Black" else STEEL)), "winter")
add("Camo puffer coat", "puffer", do((camo, LEAVES), (zipper, C["Black"])), "winter hunter")
for n in ("Red", "Navy", "Black", "Olive"):
    add(f"{n} puffer vest", "puffer_vest", do((quilt, C[n]), (zipper,)), "winter casual farm")
add("Blaze orange hunting vest", "puffer_vest", do((quilt, SAFETY, 0.12), (zipper, C["Black"]), (pocket, 0.10, 1.05, 0.12, 0.13)), "hunter")
add("Life jacket", "puffer_vest", do((quilt, C["Orange"], 0.14), (chest_band, C["Black"], {"y": 1.05, "high": 0.025}), (chest_band, C["Black"], {"y": 1.18, "high": 0.025}), (zipper, C["Black"])), "fisher beach")
for n, f in (("Black suit jacket", (plain, C["Black"], 0.02)), ("Navy suit jacket", (plain, C["Navy"], 0.02)), ("Gray suit jacket", (plain, C["Gray"], 0.02)), ("Charcoal pinstripe suit jacket", (stripes, C["Charcoal"], C["Gray"], 0.03, 0.12, {"up": True})), ("Brown tweed jacket", (knit, C["Brown"], 0.02)),
             ("Powder blue tuxedo jacket", (plain, C["Sky blue"], 0.02)), ("White dinner jacket", (plain, C["White"], 0.02)), ("Plaid sport coat", (plaid, C["Beige"], C["Brown"], C["Navy"]))):
    lap = {"Black suit jacket": rgb("0f0f12"), "Powder blue tuxedo jacket": C["Black"], "White dinner jacket": C["Black"]}.get(n)
    add(n, "blazer", do(f, *([(lapels, lap), (part, 2, lap)] if lap else [(lapels, C["Charcoal"] if "Gray" in n else C["Navy"] if "Navy" in n else dark(C["Beige"], 0.8) if "Plaid" in n else dark(C["Brown"], 0.8) if "tweed" in n else dark(C["Charcoal"], 0.8))]),
                        (buttons, C["Black"], {"top": 1.20, "low": 1.0}), (pocket, 0.115, 1.04, 0.08, 0.02)), "formal office")
for n, f, extra in (("Safety vest", (plain, LIME), [(tape, STEEL, SAFETY), (zipper, C["Black"])]), ("Orange safety vest", (plain, SAFETY), [(tape, STEEL, LIME), (zipper, C["Black"])]), ("Suit vest", (plain, C["Charcoal"], 0.02), [(buttons, C["Black"])]), ("Brown suit vest", (knit, C["Brown"], 0.02), [(buttons, C["Black"])]),
                    ("Bulletproof vest", (plain, C["Black"], 0.04), [(chest_band, C["Charcoal"], {"y": 1.10, "high": 0.10}), (stamp, "POLICE", WHITE, {"y": 1.27, "size": 0.17}), (stamp, "POLICE", WHITE, {"back": True, "size": 0.24})]),
                    ("Army plate carrier", (plain, C["Tan"], 0.05), [(chest_band, C["Khaki"], {"y": 1.10, "high": 0.13}), (pocket, 0.055, 1.10, 0.09, 0.12, {"flap": True}), (badge, C["Black"], {"x": 0.0, "y": 1.29, "wide": 2.5, "r": 0.012})])):
    add(n, "vest", do(f, *extra), "construction" if "afety" in n else "office formal" if "uit" in n else "police security" if "Bullet" in n else "army")
add("All-Mart vest", "vest_open", do((plain, C["Blue"]), (hem, C["Yellow"]), (badge, WHITE, {"x": 0.095, "y": 1.27, "r": 0.014, "wide": 2.0}), (stamp, "ALL-|MART", C["Yellow"], {"back": True, "size": 0.22})), "store")
add("Biker vest", "vest_open", do((leather, rgb("18181a")), (stamp, "SKULL", WHITE, {"back": True, "size": 0.22}), (badge, C["Red"], {"x": 0.10})), "biker")
add("Denim vest", "vest_open", do((denim, rgb("50708f"), 0.2), (stamp, "BOLT", C["Red"], {"back": True, "size": 0.2})), "rock biker")
add("Fishing vest", "vest_open", do((plain, C["Khaki"]), (pocket, 0.10, 1.26, 0.07, 0.07, {"flap": True}), (pocket, 0.11, 1.08, 0.09, 0.11, {"flap": True})), "fisher")
for n, f, extra in (("Black trench coat", (plain, C["Black"], 0.03), []), ("Tan trench coat", (plain, C["Tan"], 0.03), [(chest_band, dark(C["Tan"]), {"y": 1.03, "high": 0.035, "arms": False})]), ("Gray wool coat", (knit, C["Charcoal"], 0.02), []), ("Doctor's coat", (plain, C["White"], 0.02), [(pocket, 0.12, 1.05, 0.10, 0.12), (pocket, 0.105, 1.27, 0.07, 0.07, {"both": False})]),
                    ("Leather duster", (leather, rgb("3a271a")), []), ("Plaid bathrobe", (plaid, C["Maroon"], C["Navy"], C["Mustard"]), [(chest_band, C["Navy"], {"y": 1.03, "high": 0.035, "arms": False})]), ("Blue bathrobe", (knit, C["Sky blue"], 0.02), [(chest_band, C["Blue"], {"y": 1.03, "high": 0.035, "arms": False})])):
    add(n, "coat", do(f, *extra), "medical lab" if "octor" in n else "home" if "robe" in n else "winter formal office")
for n, f in (("Navy pea coat", (knit, C["Navy"], 0.018)), ("Red wool coat", (knit, C["Red"], 0.018)), ("Camel coat", (knit, rgb("a37c4c"), 0.018)), ("Green parka", (plain, C["Olive"], 0.05)), ("Lab coat", (plain, C["White"], 0.02))):
    add(n, "short_coat", do(f, (pocket, 0.12, 1.04, 0.10, 0.12), (part, 2, dark(C["Olive"]) if "parka" in n else WHITE if "Lab" in n else C["Charcoal"])), "lab medical" if "Lab" in n else "winter office casual")
for n, a, what, ink, t in (("White chef's apron", "White", None, None, "chef food"), ("Black apron", "Black", None, None, "chef food"), ("Kiss the cook apron", "Red", "KISS|THE|COOK", WHITE, "home chef"), ("Butcher's apron", "White", None, C["Maroon"], "butcher"), ("Weijer deli apron", "Navy", "DELI", WHITE, "store food"),
                           ("Coffee shop apron", "Forest green", "STAR", WHITE, "food"), ("Leather work apron", None, None, None, "work mechanic"), ("Gardening apron", "Green", "PINE", C["Cream"], "farm home")):
    add(n, "apron", do((leather, rgb("5d3d25")) if a is None else (plain, C[a]), *([(stamp, what, ink, {"y": 1.19, "size": 0.16})] if what else []), *([(fade, C["White"], C["Maroon"], 0.55, 1.15)] if "Butcher" in n else [])), t)

# ==================================================================== feet
for n, a, s, w in (("White sneakers", "White", "White", None), ("Black sneakers", "Black", "White", None), ("Red sneakers", "Red", "White", "White"), ("Blue running shoes", "Blue", "White", "Yellow"), ("Gray running shoes", "Gray", "White", "Orange"), ("Pink running shoes", "Hot pink", "White", "White"),
                   ("Neon running shoes", None, "Black", "Black"), ("Navy sneakers", "Navy", "White", "White"), ("Old brown sneakers", "Brown", "Tan", None)):
    col = LIME if a is None else C[a]
    add(n, "sneakers", do((plain, col), (sole, dark(C[s], 0.95), {"tongue": light(col, 1.2)}), *([(swoosh, C[w])] if w else [])), "casual sport gym student" + (" summer" if w else " store food"))
for n, a, t in (("Black canvas high-tops", "Black", "White"), ("Red canvas high-tops", "Red", "White"), ("White basketball shoes", "White", None), ("Purple high-tops", "Purple", "White"), ("Blue canvas high-tops", "Blue", "White")):
    add(n, "high_tops", do((plain, C[a]), (sole, WHITE, {"toe": C[t] if t else None, "tongue": light(C[a], 1.25)})), "student rock sport casual")
for n, a in (("Black dress shoes", rgb("17171a")), ("Brown dress shoes", rgb("4c2e1c")), ("Oxblood dress shoes", rgb("4a1a1a"))):
    add(n, "shoes", do((shiny, a), (sole, dark(a, 0.4), {"high": 0.016})), "office formal police mail security sheriff")
add("Tan suede shoes", "shoes", do((plain, C["Tan"], 0.08), (sole, C["Brown"], {"tongue": dark(C["Tan"], 0.85)})), "casual office golf")
add("White nurse shoes", "shoes", do((plain, C["White"], 0.02), (sole, C["Gray"])), "medical chef")
add("Black work shoes", "shoes", do((plain, C["Black"]), (sole, C["Charcoal"], {"tongue": C["Charcoal"]})), "food store work security chef")
add("Boat shoes", "shoes", do((leather, rgb("6b4326")), (sole, WHITE, {"tongue": C["Cream"]})), "summer golf fisher tourist")
for n, a, s, extra in (("Tan work boots", rgb("a5763f"), rgb("4a3420"), {"tongue": rgb("7b5429")}), ("Brown work boots", rgb("553722"), rgb("231710"), {"tongue": rgb("3c2616")}), ("Black combat boots", rgb("1a1a1c"), rgb("0c0c0d"), {"tongue": rgb("2a2a2d")}), ("Tan combat boots", rgb("a08c64"), rgb("5f5136"), {"tongue": rgb("857247")}),
                       ("Hiking boots", rgb("5e5a44"), rgb("26231c"), {"tongue": rgb("a3452a")}), ("Gray hiking boots", rgb("65686b"), rgb("232527"), {"tongue": rgb("2c6d78")}), ("Steel toe boots", rgb("3c2a1d"), rgb("17100b"), {"toe": rgb("8d9196"), "tongue": rgb("2a1c12")})):
    add(n, "boots", do((leather, a), (sole, s, {"high": 0.028, **extra})), "work farm construction mechanic hunter" if "work" in n or "Steel" in n else "army police rock biker fire ems" if "combat" in n else "hunter tourist ranger casual")
add("Fuzzy winter boots", "boots", do((plain, rgb("a27f55"), 0.12), (cuff, C["Cream"], 0.05), (sole, C["Brown"])), "winter casual", "w")
add("Snow boots", "boots", do((plain, C["Charcoal"]), (cuff, C["Gray"], 0.05), (sole, C["Black"], {"high": 0.05})), "winter")
add("Red cowboy boots", "tall_boots", do((leather, rgb("74261d")), (sole, C["Black"])), "farm party")
add("Brown cowboy boots", "tall_boots", do((leather, rgb("6a4328")), (sole, C["Black"])), "farm")
add("Black riding boots", "tall_boots", do((shiny, rgb("19191c")), (sole, C["Black"])), "biker rock formal")
add("Green rubber boots", "tall_boots", do((shiny, C["Forest green"]), (cuff, C["Black"], 0.02), (sole, C["Black"])), "farm fisher rain")
add("Yellow rubber boots", "tall_boots", do((shiny, C["Yellow"]), (sole, C["Brown"])), "rain fisher")
add("Firefighter boots", "tall_boots", do((plain, C["Black"]), (cuff, C["Yellow"], 0.03), (sole, C["Charcoal"], {"toe": C["Mustard"]})), "fire")
for n, f in (("Plaid slippers", (plaid, C["Red"], C["Black"], None, 0.04)), ("Pink fuzzy slippers", (plain, C["Pink"], 0.18)), ("Gray slippers", (knit, C["Gray"])), ("Hospital slippers", (plain, C["Mint"]))):
    add(n, "slippers", do(f, (cuff, C["Cream"], 0.012), (sole, C["Charcoal"], {"high": 0.012})), "patient" if "ospital" in n else "home")
for n, f in (("White socks", (plain, C["White"])), ("Black socks", (plain, C["Black"])), ("Striped tube socks", (plain, C["White"])), ("Wool socks", (knit, C["Gray"]))):
    add(n, "socks", do(f, *([(cuff, C["Red"], 0.02)] if "tube" in n else [(cuff, C["Maroon"], 0.03)] if "Wool" in n else [])), "home sport patient")

# ==================================================================== hands
for n, f, s, t in (("Black winter gloves", (knit, C["Black"]), "gloves", "winter"), ("Red winter gloves", (knit, C["Red"]), "gloves", "winter"), ("Blue ski gloves", (quilt, C["Blue"], 0.04), "work_gloves", "winter"), ("Black leather gloves", (leather, rgb("18181a")), "gloves", "biker formal police winter"),
                   ("Blue medical gloves", (shiny, rgb("4a7fb0")), "gloves", "medical lab ems"), ("White medical gloves", (shiny, C["White"]), "gloves", "medical lab"), ("Tan work gloves", (leather, rgb("a6834f")), "work_gloves", "work farm construction"), ("Gray work gloves", (plain, C["Gray"], 0.1), "work_gloves", "work mechanic construction"),
                   ("Garden gloves", (flowers, C["Cream"], [C["Green"], C["Red"]], 0.04), "work_gloves", "farm home"), ("Firefighter gloves", (plain, rgb("a07b36"), 0.1), "work_gloves", "fire"), ("Yellow rubber gloves", (shiny, C["Yellow"]), "work_gloves", "home food"), ("Camo hunting gloves", (camo, LEAVES), "gloves", "hunter"),
                   ("Fingerless leather gloves", (leather, rgb("1b1b1d")), "fingerless", "biker rock"), ("Fingerless wool gloves", (knit, C["Gray"]), "fingerless", "winter homeless"), ("Tactical gloves", (plain, C["Tan"]), "fingerless", "army")):
    add(n, s, do(f, (cuff, C["Black"] if "Tan" in n or "actical" in n else C["Charcoal"], 0.014)) if "medical" not in n and "rubber" not in n else do(f), t)

# ==================================================================== heads
for n, a, b in (("Black beanie", "Black", None), ("Gray beanie", "Gray", None), ("Navy beanie", "Navy", None), ("Red beanie", "Red", None), ("Green striped beanie", "Forest green", "White"), ("Blue striped beanie", "Blue", "Mustard"), ("Orange hunting beanie", None, None)):
    col = SAFETY if a is None else C[a]
    add(n, "beanie", do((knit, col, 0.012), *([(stripes, col, C[b], 0.04, 0.4)] if b else []), (hem, dark(col, 0.8), {"wide": 0.045})), "winter casual" + (" hunter" if a is None else " rock"))
for n, a, b, what, ink, t in (("Detroit cap", "Navy", "Navy", "D", WHITE, "casual sport"), ("Mitten cap", "Navy", "Yellow", "MITTEN", C["Yellow"], "casual tourist"), ("Black cap", "Black", "Black", None, None, "casual rock"), ("Red cap", "Red", "Red", None, None, "casual farm"), ("Green seed cap", "Forest green", "Yellow", "STAR", C["Yellow"], "farm"),
                              ("Deer camp cap", "Brown", "Tan", "DEER", C["Cream"], "hunter"), ("Fishing cap", "Tan", "Olive", "FISH", C["Navy"], "fisher summer"), ("McFatface cap", "Red", "Red", "M", C["Yellow"], "food_mcfat food"), ("Taco Shell cap", "Purple", "Hot pink", "TS", WHITE, "food"), ("Burger Queen cap", "Brown", "Orange", "BQ", C["Orange"], "food"),
                              ("Clown Bitch cap", "Red", "Red", "CB", WHITE, "food"), ("Speedball cap", "Red", "Black", "S", WHITE, "store"), ("Vulvalean cap", "Forest green", "White", "VL", C["Red"], "mechanic"), ("Police cap", "Navy", "Black", "STAR", GOLD, "police"), ("Sheriff cap", "Brown", "Brown", "STAR", GOLD, "sheriff"), ("Security cap", "Black", "Black", "STAR", C["Yellow"], "security")):
    add(n, "cap", do((plain, C[a]), (part, 1, C[b]), *([(cap_badge, what, ink)] if what else [])), t)
add("Trucker cap", "cap", do((plain, C["Black"]), (cap_front, C["White"]), (cap_badge, "CAR", C["Red"])), "farm mechanic casual")
add("Orange trucker cap", "cap", do((plain, C["Brown"]), (cap_front, SAFETY), (part, 1, SAFETY), (cap_badge, "DEER", C["Black"])), "hunter")
add("Camo cap", "cap", do((camo, LEAVES, 0.05),), "hunter casual")
add("Army cap", "cap", do((digital, [rgb("767760"), rgb("4e5241"), rgb("a29b7c")]),), "army")
for n, a in (("Backward black cap", "Black"), ("Backward red cap", "Red"), ("Backward blue cap", "Blue")):
    add(n, "cap_back", do((plain, C[a]), (part, 1, dark(C[a], 0.85))), "student casual sport")
for n, f in (("Tan bucket hat", (plain, C["Tan"])), ("Camo bucket hat", (camo, WOODLAND, 0.05)), ("Flowered bucket hat", (flowers, C["Sky blue"], [C["White"], C["Yellow"]])), ("Fisherman's hat", (plain, C["Olive"]))):
    add(n, "bucket", do(f, *([(hat_band, C["Brown"])] if "ish" in n else [])), "fisher" if "ish" in n else "army hunter" if "Camo" in n else "summer tourist beach")
for n, f, b in (("Brown cowboy hat", (leather, rgb("5d3f27")), C["Black"]), ("Black cowboy hat", (plain, C["Black"]), STEEL), ("Straw cowboy hat", (knit, C["Tan"], 0.012), C["Brown"]), ("White cowboy hat", (plain, C["Cream"]), C["Brown"])):
    add(n, "cowboy", do(f, (hat_band, b)), "farm")
add("Ranger hat", "cowboy", do((plain, C["Tan"], 0.03), (hat_band, C["Brown"])), "ranger sheriff")
for n, a, b in (("Straw sun hat", "Tan", "Red"), ("White sun hat", "White", "Navy"), ("Black sun hat", "Black", "White")):
    add(n, "sun_hat", do((knit, C[a], 0.012), (hat_band, C[b])), "summer beach church")
for n, col in (("Yellow hard hat", rgb("d8a91e")), ("White hard hat", C["White"]), ("Orange hard hat", SAFETY), ("Blue hard hat", C["Blue"])):
    add(n, "hard_hat", do((shiny, col), (part, 1, dark(col, 0.92))), "construction")
add("Red firefighter helmet", "hard_hat", do((shiny, C["Red"]), (cap_badge, "FIRE", C["Yellow"], {"size": 0.05})), "fire")
add("Black firefighter helmet", "hard_hat", do((shiny, C["Black"]), (cap_badge, "FIRE", C["Yellow"], {"size": 0.05})), "fire")
for n, f, t in (("Red bike helmet", (shiny, C["Red"]), "sport_bike"), ("Blue bike helmet", (shiny, C["Blue"]), "sport_bike"), ("Army helmet", (digital, [rgb("767760"), rgb("4e5241"), rgb("a29b7c")]), "army"), ("Black motorcycle helmet", (shiny, C["Black"]), "biker"), ("Football helmet", (shiny, C["Navy"]), "football")):
    add(n, "helmet", do(f, *([(stripes, C["Black"], C["Red"], 0.05, 0.6, {"up": True})] if t == "sport_bike" and "Red" in n else [])), t)
for n, f, b in (("Red plaid trapper hat", (plaid, C["Red"], C["Black"]), C["Cream"]), ("Brown trapper hat", (leather, rgb("5a3c25")), C["Tan"]), ("Camo trapper hat", (camo, LEAVES), C["Brown"]), ("Black trapper hat", (plain, C["Black"]), C["Gray"])):
    add(n, "ear_flaps", do(f, (part, 2, b)), "winter hunter farm")
for n, a in (("White sweatband", "White"), ("Red sweatband", "Red"), ("Pink headband", "Hot pink"), ("Black headband", "Black")):
    add(n, "headband", do((knit, C[a], 0.01, 0.1)), "gym")
# faces and necks
for n, lens, rim, s in (("Black-rimmed glasses", rgb("a9b6bb"), C["Black"], "glasses"), ("Wire glasses", rgb("b6c1c4"), STEEL, "glasses"), ("Tortoiseshell glasses", rgb("b0b6b0"), rgb("5a3518"), "glasses"), ("Red-rimmed glasses", rgb("b0bcc0"), C["Red"], "glasses"),
                        ("Black sunglasses", rgb("0e0f12"), C["Black"], "sunglasses"), ("Aviator sunglasses", rgb("3d3320"), GOLD, "sunglasses"), ("Blue mirror sunglasses", rgb("2d5f92"), C["White"], "sunglasses"), ("Pink sunglasses", rgb("5b2740"), C["Hot pink"], "sunglasses"),
                        ("Safety goggles", rgb("b9cbd0"), C["Gray"], "goggles"), ("Ski goggles", rgb("b36a1f"), C["Black"], "goggles")):
    add(n, s, do((frame, lens, rim)), {"glasses": "office casual medical student", "sunglasses": "summer casual police biker beach"}.get(s, "construction lab" if "Safety" in n else "winter"))
for n, f in (("Surgical mask", (plain, rgb("8fb3c6"))), ("White dust mask", (plain, C["White"])), ("Black face mask", (plain, C["Black"]))):
    add(n, "mask", do(f), "medical" if "urg" in n else "construction lab painter" if "dust" in n else "casual food")
for n, f in (("Red bandana", (dots, C["Red"], C["White"], 0.022, 0.25)), ("Black skull bandana", (dots, C["Black"], C["White"], 0.03, 0.3)), ("Blue bandana", (dots, C["Blue"], C["White"], 0.022, 0.25))):
    add(n, "bandana", do(f), "biker farm rock")
for n, f in (("Red scarf", (knit, C["Red"])), ("Gray scarf", (knit, C["Gray"])), ("Plaid scarf", (plaid, C["Tan"], C["Black"], C["Red"], 0.05)), ("Blue and yellow scarf", (stripes, C["Navy"], C["Mustard"], 0.03, 0.5)), ("Camo neck warmer", (camo, LEAVES, 0.05))):
    add(n, "scarf", do(f), "winter hunter" if "Camo" in n else "winter")
# ==================================================================== backs
for n, s, f, p, t in (("Black school backpack", "backpack", (plain, C["Black"]), C["Charcoal"], "student"), ("Red school backpack", "backpack", (plain, C["Red"]), dark(C["Red"], 0.7), "student"), ("Blue school backpack", "backpack", (plain, C["Blue"]), C["Navy"], "student"), ("Army backpack", "backpack", (digital, [rgb("767760"), rgb("4e5241"), rgb("a29b7c")]), None, "army"),
                      ("Camo hunting backpack", "backpack", (camo, LEAVES), None, "hunter"), ("Small purple backpack", "small_pack", (plain, C["Purple"]), C["Hot pink"], "student"), ("Small leather backpack", "small_pack", (leather, rgb("6a4328")), None, "casual student"), ("Teddy bear backpack", "small_pack", (plain, rgb("96683d"), 0.15), rgb("c39b68"), "student"),
                      ("Orange hiking backpack", "hiking_pack", (plain, C["Orange"]), C["Charcoal"], "tourist"), ("Green hiking backpack", "hiking_pack", (plain, C["Forest green"]), C["Olive"], "tourist ranger"), ("Blue hiking backpack", "hiking_pack", (plain, C["Blue"]), C["Black"], "tourist"),
                      ("Messenger bag", "sling", (plain, C["Olive"]), None, "student casual"), ("Mail carrier bag", "sling", (plain, C["Navy"]), None, "mail"), ("Leather satchel", "sling", (leather, rgb("5a3a22")), None, "office"), ("Brown purse", "sling", (leather, rgb("7a4a2a")), None, "office casual her"), ("Red purse", "sling", (leather, C["Red"]), None, "party casual her"),
                      ("Black fanny pack", "waist_pack", (plain, C["Black"]), None, "tourist"), ("Neon fanny pack", "waist_pack", (plain, C["Hot pink"]), None, "tourist gym"), ("Tool belt", "waist_pack", (leather, rgb("6b4526")), None, "construction work")):
    add(n, s, do(f, (part, 3, C["Black"] if "eather" not in n and "purse" not in n else rgb("33200f")), (bag, C["Black"], p)), t, "w" if "purse" in n else None)

# ==================================================================== who wears what
# chance of each slot, and the tags its pieces are picked by. "sex" when only for one. weight: how often it is met.
THEMES = {
    "casual": {"weight": 22, "top": (1, "casual"), "bottom": (1, "casual"), "feet": (0.92, "casual"), "outer": (0.20, "casual"), "hat": (0.22, "casual"), "face": (0.12, "casual"), "back": (0.08, "casual")},
    "summer": {"weight": 12, "top": (1, "summer"), "bottom": (1, "summer"), "feet": (0.8, "casual summer"), "hat": (0.22, "summer"), "face": (0.25, "summer")},
    "winter": {"weight": 14, "top": (1, "winter plain"), "bottom": (1, "casual winter"), "feet": (0.97, "winter work"), "outer": (0.85, "winter"), "hat": (0.65, "winter"), "hands": (0.55, "winter"), "neck": (0.4, "winter")},
    "farm": {"weight": 9, "top": (1, "farm plain"), "bottom": (1, "farm"), "feet": (0.97, "farm"), "outer": (0.25, "farm"), "hat": (0.6, "farm"), "hands": (0.25, "farm")},
    "office": {"weight": 9, "top": (1, "office"), "bottom": (1, "office"), "feet": (0.9, "office"), "outer": (0.45, "office"), "face": (0.35, "office"), "back": (0.12, "office")},
    "construction": {"weight": 6, "top": (1, "work plain construction"), "bottom": (1, "construction"), "feet": (1, "construction"), "outer": (0.75, "construction"), "hat": (0.7, "construction"), "hands": (0.5, "construction"), "face": (0.2, "construction"), "back": (0.3, "construction")},
    "medical": {"weight": 5, "top": (1, "medical"), "bottom": (1, "medical"), "feet": (0.95, "medical"), "outer": (0.25, "medical"), "face": (0.4, "medical"), "hands": (0.35, "medical"), "match": True},
    "patient": {"weight": 2, "top": (1, "patient"), "feet": (0.5, "patient")},
    "food": {"weight": 5, "top": (1, "food"), "bottom": (1, "office store"), "feet": (0.95, "food"), "outer": (0.3, "food"), "hat": (0.6, "food")},
    "store": {"weight": 4, "top": (1, "store plain"), "bottom": (1, "store casual"), "feet": (0.95, "store"), "outer": (0.5, "store")},
    "police": {"weight": 3, "top": (1, "police"), "bottom": (1, "police"), "feet": (1, "police"), "outer": (0.5, "police"), "hat": (0.5, "police"), "face": (0.2, "police")},
    "sheriff": {"weight": 2, "top": (1, "sheriff"), "bottom": (1, "sheriff"), "feet": (1, "sheriff"), "outer": (0.3, "sheriff"), "hat": (0.6, "sheriff")},
    "fire": {"weight": 2, "top": (1, "plain"), "bottom": (1, "fire"), "feet": (1, "fire"), "outer": (0.8, "fire"), "hat": (0.7, "fire"), "hands": (0.5, "fire")},
    "ems": {"weight": 2, "top": (1, "ems"), "bottom": (1, "ems"), "feet": (1, "ems"), "outer": (0.3, "ems"), "hands": (0.6, "ems")},
    "army": {"weight": 3, "top": (1, "army"), "bottom": (1, "army"), "feet": (1, "army"), "outer": (0.6, "army"), "hat": (0.6, "army"), "hands": (0.4, "army"), "back": (0.4, "army")},
    "hunter": {"weight": 6, "top": (1, "hunter"), "bottom": (1, "hunter"), "feet": (1, "hunter"), "outer": (0.55, "hunter"), "hat": (0.7, "hunter"), "hands": (0.3, "hunter"), "back": (0.3, "hunter")},
    "fisher": {"weight": 3, "top": (1, "plain farm"), "bottom": (1, "fisher"), "feet": (0.9, "fisher"), "outer": (0.4, "fisher"), "hat": (0.7, "fisher")},
    "gym": {"weight": 5, "top": (1, "gym"), "bottom": (1, "gym"), "feet": (0.95, "gym"), "hat": (0.3, "gym"), "outer": (0.12, "gym")},
    "sport": {"weight": 5, "top": (1, "sport"), "bottom": (1, "sport"), "feet": (0.95, "sport"), "hat": (0.25, "sport"), "outer": (0.15, "sport")},
    "student": {"weight": 8, "top": (1, "student"), "bottom": (1, "student"), "feet": (0.95, "student"), "outer": (0.2, "student"), "hat": (0.15, "student"), "back": (0.45, "student"), "face": (0.2, "student")},
    "rock": {"weight": 5, "top": (1, "rock"), "bottom": (1, "rock"), "feet": (0.95, "rock"), "outer": (0.5, "rock"), "hat": (0.25, "rock"), "hands": (0.2, "rock"), "face": (0.1, "rock")},
    "biker": {"weight": 3, "top": (1, "rock plain"), "bottom": (1, "rock"), "feet": (1, "biker"), "outer": (0.9, "biker"), "hat": (0.2, "biker"), "hands": (0.5, "biker"), "face": (0.5, "biker")},
    "home": {"weight": 7, "top": (1, "home plain"), "bottom": (1, "home"), "feet": (0.6, "home"), "outer": (0.35, "home")},
    "formal": {"weight": 4, "top": (1, "formal"), "bottom": (1, "formal"), "feet": (0.92, "formal"), "outer": (0.7, "formal")},
    "wedding": {"weight": 1, "sex": "w", "top": (1, "wedding"), "feet": (0.5, "formal")},
    "tourist": {"weight": 5, "top": (1, "tourist"), "bottom": (1, "tourist"), "feet": (0.95, "tourist"), "hat": (0.45, "tourist"), "face": (0.3, "summer"), "back": (0.55, "tourist")},
    "golf": {"weight": 2, "top": (1, "golf"), "bottom": (1, "golf"), "feet": (0.95, "golf"), "outer": (0.1, "golf")},
    "beach": {"weight": 2, "top": (0.35, "summer"), "bottom": (1, "beach"), "feet": (0.2, "summer"), "hat": (0.3, "beach"), "face": (0.35, "beach")},
    "mechanic": {"weight": 3, "top": (1, "mechanic"), "bottom": (1, "mechanic"), "feet": (1, "mechanic"), "hat": (0.4, "mechanic"), "hands": (0.35, "mechanic")},
    "chef": {"weight": 2, "top": (1, "chef"), "bottom": (1, "chef"), "feet": (1, "chef"), "outer": (0.7, "chef")},
    "prison": {"weight": 1, "top": (1, "prison"), "bottom": (1, "prison"), "feet": (0.7, "home")},
    "mail": {"weight": 1, "top": (1, "mail"), "bottom": (1, "mail"), "feet": (1, "mail"), "back": (0.8, "mail")},
    "security": {"weight": 2, "top": (1, "security"), "bottom": (1, "security"), "feet": (1, "security"), "outer": (0.3, "security"), "hat": (0.5, "security")},
    "ranger": {"weight": 1, "top": (1, "ranger"), "bottom": (1, "ranger"), "feet": (1, "ranger"), "hat": (0.7, "ranger"), "back": (0.2, "ranger")},
    "church": {"weight": 2, "sex": "w", "top": (1, "church office"), "bottom": (1, "church"), "feet": (0.9, "office"), "hat": (0.3, "church")},
    "hippie": {"weight": 2, "top": (1, "hippie"), "bottom": (1, "hippie summer"), "feet": (0.5, "casual"), "face": (0.3, "summer")},
    "rain": {"weight": 2, "top": (1, "plain"), "bottom": (1, "casual"), "feet": (0.95, "rain"), "outer": (1, "rain")},
    "undressed": {"weight": 3, "top": (0.35, "plain"), "bottom": (0.45, "home"), "feet": (0.3, "home")},
}
if __name__ != "__main__":
    import catalog_more  # noqa: F401: the other files of the catalog; they use what is above
    import catalog_outer  # noqa: F401
    import catalog_gear  # noqa: F401
    import who_wears  # noqa: F401
else:
    from collections import Counter

    from catalog import ITEMS, THEMES        # the ones those files have filled, not this script's own
    print(len(ITEMS), "pieces", Counter(i["slot"] for i in ITEMS))
    print("shapes not used:", set(SHAPE_FACTS) - {i["shape"] for i in ITEMS})
    tags = {t for i in ITEMS for t in i["tags"]}
    for t, th in THEMES.items():
        for slot, w in th.items():
            if isinstance(w, tuple):
                for sex in ("m", "w"):
                    n = [i for i in ITEMS if i["slot"] == slot and i["sex"] in ("", sex) and set(i["tags"]) & set(w[1].split())]
                    if not n and th.get("sex", sex) == sex:
                        print("nothing for", t, slot, sex)
