"""Who the characters are. Change numbers here and run build.py again."""
from body import adult

BROWN = (0.24, 0.15, 0.09)
DARK = (0.13, 0.085, 0.065)

FROWN = {"eyebrows/eyebrows-angle-down": 0.8, "eyebrows/eyebrows-trans-forward": 0.4}

MAN = {
    "torso/torso-vshape-incr": 0.35, "torso/measure-shoulder-dist-incr": 0.35,
    "chin/chin-width-incr": 0.45, "chin/chin-bones-incr": 0.5, "chin/chin-prominent-incr": 0.35,
    "cheek/*-cheek-bones-incr": 0.35, "neck/neck-scale-horiz-incr": 0.5,
    "nose/nose-scale-vert-incr": 0.2, "head/head-rectangular": 0.35, **FROWN,
    "hands/*-hand-scale-incr": 0.35, "feet/*-foot-scale-incr": 0.2,
}
WOMAN = {
    "chin/chin-triangle": 0.35, "cheek/*-cheek-bones-incr": 0.3, "eyes/*-eye-scale-incr": 0.35,
    "nose/nose-scale-horiz-decr": 0.3, "hands/*-hand-scale-incr": 0.2,
}
HURT = {
    "cheek/*-cheek-volume-decr": 1.0, "cheek/*-cheek-inner-decr": 0.8, "cheek/*-cheek-bones-incr": 0.7,
    "eyes/*-eye-bag-incr": 0.8, "head/head-age-incr": 0.5, "nose/nose-volume-decr": 0.5,
    "expression/units/caucasian/mouth-open": 0.75, "expression/units/caucasian/mouth-retraction": 0.35,
    "expression/units/caucasian/mouth-upward-retraction": 0.45,
}

THIN = {"torso/measure-shoulder-dist-incr": 0.0, "torso/torso-vshape-incr": 0.0}
BIG = THIN | {"stomach/stomach-tone-decr": 0.8, "stomach/stomach-pregnant-incr": 0.55, "torso/torso-scale-depth-incr": 0.5, "torso/torso-scale-horiz-incr": 0.4,
              "neck/neck-double-incr": 0.7, "cheek/*-cheek-volume-decr": 0.0, "cheek/*-cheek-inner-decr": 0.3}

TRUNKS = {"cut": "trunks", "color": (0.155, 0.16, 0.175), "band": (0.07, 0.07, 0.08), "puff": 0.004, "soft": 14}
OLIVE = (0.17, 0.18, 0.11)

ROTTEN = {
    "zombie": True, "socket": (0.30, 0.22, 0.24), "socket_depth": 0.95, "lash": (0.12, 0.04, 0.04),
    "sclera": (0.66, 0.62, 0.46), "iris": (0.62, 0.66, 0.60), "iris_size": 0.46, "pupil": (0.40, 0.43, 0.40),
    "texture": 1024, "triangles": 7500, "face_detail": 0.45,     # simpler than the players
    "shine": 0.3, "teeth": (0.52, 0.44, 0.26), "relief": 1.7,
}

SHORT = {"cols": 26, "cap_rows": 7, "lift": 0.011, "messy": 0.9, "quiff": 0.013, "edge": [88, 86, 74, 72, 70, 66]}
LONG = {"cols": 30, "cap_rows": 7, "tail_rows": 7, "lift": 0.013, "messy": 0.5, "open": 0.66, "tip": -0.03,
        "edge": [90, 90, 90, 78, 72, 67]}

CHARACTERS = {
    "man": {
        "seed": 11, "shape": adult("male", 0.86, 0.48) | MAN, "skin": (0.80, 0.64, 0.51), "lips": (0.66, 0.42, 0.36), "hair": BROWN,
        "sclera": (0.90, 0.88, 0.84), "iris": (0.30, 0.22, 0.13), "stubble": 0.30, "body_hair": 0.42, "relief": 0.75,
        "brow": {"from": -0.017, "to": 0.026, "up": 0.0190, "slope": 0.10, "arch": 0.0020, "thick": 0.0054},
        "scalp": {"dark": 0.55}, "style": SHORT, "clothes": [TRUNKS],
        "moves": "person", "wounds": [],
    },
    "woman": {
        "seed": 12, "shape": adult("female", 0.60, 0.42) | WOMAN, "skin": (0.88, 0.73, 0.64), "lips": (0.74, 0.38, 0.38), "hair": DARK,
        "sclera": (0.92, 0.90, 0.87), "iris": (0.25, 0.32, 0.22), "relief": 0.7,
        "brow": {"from": -0.013, "to": 0.025, "up": 0.0205, "slope": 0.06, "arch": 0.0036, "thick": 0.0028},
        "scalp": {"dark": 0.8}, "style": LONG, "moves": "person", "wounds": [],
        "clothes": [{"cut": "briefs", "color": OLIVE, "band": (0.12, 0.13, 0.08), "puff": 0.004, "soft": 14},
                    {"cut": "top", "color": OLIVE, "puff": 0.005, "soft": 16}],
    },
    "zombie_man": {
        "seed": 23, "shape": adult("male", 0.42, 0.24) | MAN | HURT | THIN, "skin": (0.55, 0.56, 0.44),
        "rot": (0.36, 0.40, 0.27), "bruise": (0.27, 0.21, 0.27), "lips": (0.30, 0.20, 0.19), "hair": (0.13, 0.11, 0.09),
        "nails": (0.16, 0.13, 0.09), "stubble": 0.3, "scalp": {"dark": 0.45, "line": 0.012},
        "brow": {"from": -0.017, "to": 0.027, "up": 0.0195, "slope": 0.05, "arch": 0.0015, "thick": 0.0036, "dark": 0.6},
        "clothes": [{"cut": "jeans", "color": (0.17, 0.20, 0.26), "puff": 0.012, "soft": 40, "torn": 0.75, "cuff": 0.085},
                    {"cut": "shirt", "color": (0.36, 0.17, 0.14), "plaid": (0.10, 0.09, 0.10), "puff": 0.015, "soft": 40, "torn": 0.95, "sleeve": 0.85, "hem": -0.09}],
        "wounds": [("neck_l", 0.042), ("forearm_r", 0.045), ("cheek_r", 0.020)], "moves": "zombie", **ROTTEN,
    },
    "zombie_woman": {
        "seed": 38, "shape": adult("female", 0.40, 0.24) | WOMAN | HURT, "skin": (0.60, 0.60, 0.50),
        "rot": (0.40, 0.43, 0.32), "bruise": (0.30, 0.22, 0.30), "lips": (0.32, 0.18, 0.18), "hair": (0.17, 0.13, 0.09),
        "nails": (0.17, 0.13, 0.09), "scalp": {"dark": 0.7},
        "brow": {"from": -0.013, "to": 0.027, "up": 0.0205, "slope": 0.0, "arch": 0.0030, "thick": 0.0026, "dark": 0.6},
        "style": LONG | {"messy": 1.8, "tip": -0.01},
        "clothes": [{"cut": "jeans", "color": (0.13, 0.135, 0.15), "puff": 0.010, "soft": 34, "torn": 1.0, "cuff": 0.12},
                    {"cut": "vest", "color": (0.31, 0.37, 0.38), "puff": 0.013, "soft": 34, "torn": 0.4, "sleeve": 0.02, "hem": -0.05}],
        "wounds": [("shoulder_r", 0.040), ("forearm_l", 0.040), ("shin_r", 0.040)], "moves": "zombie", **ROTTEN,
    },
    "zombie_big": {
        "seed": 57, "shape": adult("male", 0.45, 1.0, 0.0) | MAN | HURT | BIG,
        "skin": (0.52, 0.52, 0.47), "rot": (0.33, 0.37, 0.30), "bruise": (0.29, 0.20, 0.27), "lips": (0.30, 0.18, 0.18),
        "hair": (0.16, 0.14, 0.12), "nails": (0.16, 0.13, 0.09), "body_hair": 0.35, "stubble": 0.45, "scalp": {"dark": 0.35, "line": 0.03},
        "brow": {"from": -0.017, "to": 0.028, "up": 0.0195, "slope": 0.05, "arch": 0.0015, "thick": 0.0045, "dark": 0.6},
        "clothes": [{"cut": "jeans", "color": (0.25, 0.22, 0.16), "puff": 0.011, "soft": 34, "torn": 0.7, "cuff": 0.09, "rise": -0.02}],
        "wounds": [("belly_l", 0.062), ("upperarm_r", 0.045), ("neck_l", 0.036)], "moves": "zombie", **ROTTEN,
    },
}
