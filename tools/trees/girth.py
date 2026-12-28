"""How thick the trunk of a tree is for its height.

Between other trees: the height curves that the U.S. Forest Service fitted to measured trees and uses for Michigan (Forest
Vegetation Simulator, Lake States variant, overview section 4.1; its code: ls/htdbh.f). Curtis-Arney:
height = 4.5 + a * exp(-b * thickness ^ c), in feet and inches, solved here for the thickness.

Alone, with light from all sides, a tree of the same height has a trunk about twice as thick: young ones are some 46 times as
high as thick, old ones 24 times.
"""
import math

CURVES = {
    "red_pine": (266.4562, 3.99314, -.38600), "scotch_pine": (142.7468, 3.97261, -.58710), "white_pine": (2108.8442, 5.65948, -.18563),
    "spruce": (2163.9468, 6.26881, -.21614), "softwood": (212.7933, 3.47155, -.32585), "redcedar": (926.1803, 4.46209, -.20054),
    "black_ash": (178.9308, 4.92861, -.63777), "green_ash": (404.9692, 3.39020, -.25510), "white_ash": (91.3528, 6.99605, -1.22938),
    "cottonwood": (190.9797, 3.69279, -.52730), "red_maple": (268.5564, 3.11433, -.29411), "sugar_maple": (209.8555, 2.95281, -.36787),
    "black_cherry": (364.0248, 3.55987, -.27263), "elm": (1005.8067, 4.64740, -.20336), "birch": (170.5253, 2.68834, -.40081),
    "basswood": (293.5715, 3.52262, -.35122), "beech": (526.1393, 3.89232, -.22587), "white_oak": (170.1331, 3.27816, -.48744),
    "swamp_white_oak": (182.6306, 3.12898, -.46391), "bur_oak": (196.0565, 3.00672, -.38500), "red_oak": (700.0636, 4.10607, -.21393),
    "black_oak": (224.7163, 3.11649, -.35982), "hickory": (337.6685, 3.62726, -.32083), "butternut": (285.8798, 3.52139, -.31937),
    "ironwood": (109.7324, 2.25026, -.41297), "black_locust": (880.2845, 4.59642, -.21824), "hackberry": (484.7530, 3.93933, -.25999),
    "dogwood": (863.0501, 4.38560, -.14812), "apple": (574.0201, 3.86374, -.16319), "black_gum": (319.9788, 3.67313, -.30651),
    "sycamore": (644.3568, 3.92046, -.21445), "willow": (408.2772, 3.81808, -.27211), "sassafras": (755.1038, 4.39496, -.21779),
}

# Which curve a species follows, by its key or the last word of it. The rest: hackberry, as the Forest Service does.
LIKE = {
    "hemlock": "red_pine", "jack_pine": "red_pine", "scots_pine": "scotch_pine", "austrian_pine": "scotch_pine", "pine": "red_pine",
    "fir": "spruce", "tamarack": "spruce", "larch": "spruce", "white_cedar": "spruce", "arborvitae": "spruce", "redcedar": "redcedar",
    "ash": "green_ash", "boxelder": "butternut", "maple": "red_maple", "black_maple": "sugar_maple", "norway_maple": "sugar_maple",
    "slippery_elm": "elm", "cherry": "black_cherry", "pin_cherry": "hackberry", "linden": "basswood", "chestnut_oak": "white_oak",
    "chinkapin_oak": "white_oak", "northern_pin_oak": "bur_oak", "scarlet_oak": "bur_oak", "oak": "red_oak", "quaking_aspen": "hickory",
    "bigtooth_aspen": "hickory", "balsam_poplar": "hickory", "poplar": "cottonwood", "walnut": "butternut", "musclewood": "ironwood",
    "mulberry": "hackberry", "london_plane": "sycamore", "tulip_tree": "black_cherry", "american_chestnut": "cottonwood", "pear": "apple", "crabapple": "apple",
    "bald_cypress": "white_pine", "dawn_redwood": "white_pine", "flowering_dogwood": "dogwood", "alternate_dogwood": "dogwood",
}
SLIM = {"young": 46, "grown": 36, "old": 24}                    # height by thickness of trees that stand alone
NEEDLES = {"young": 50, "grown": 42, "old": 32}


def curve(key):
    for name in (key, key.split("_", 1)[-1], key.split("_")[-1]):
        if name in CURVES or name in LIKE:
            return CURVES[LIKE.get(name, name)]
    return CURVES["hackberry"]


def trunk(key, height, form, needles, spur):
    """Radius at breast height in meters. `form`: grow.FORMS, `spur`: more than 1 for kinds that grow stout when alone."""
    if form in SLIM:
        return height / (NEEDLES if needles else SLIM)[form] * spur / 2
    a, b, c = curve(key)
    share = min((height / .3048 - 4.5) / a, .985)
    inches = (-math.log(share) / b) ** (1 / c) if share > 0 else 0
    # Some curves end below the tallest trees: never slimmer or stouter than trees in the woods get.
    return min(max(inches * .0254, height / 105), height / 40) / 2
