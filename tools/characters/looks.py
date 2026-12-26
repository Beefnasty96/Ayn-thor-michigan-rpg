"""Who the characters are. Change numbers here and run build.py again.

shape: proportions against the base body (1 = the same). `trunk` is a list of (height, width, depth) from the hips up;
`bust` and `belly` are meters forward. Everything else is told on the base body, whatever the shape."""

BROWN = (0.23, 0.145, 0.085)
DARK = (0.115, 0.075, 0.060)

WOMAN = {
    "size": 0.945, "trunk": [(0.80, 1.02, 0.96), (0.92, 1.06, 1.0), (1.00, 0.94, 0.90), (1.10, 0.80, 0.80), (1.22, 0.82, 0.84), (1.34, 0.82, 0.84), (1.43, 0.80, 0.82)],
    "bust": 0.042, "arm": 0.80, "forearm": 0.80, "leg": 0.94, "shin": 0.86, "hand": 0.88, "foot": 0.88, "neck": 0.80, "head": 0.96,
    "arm_long": 0.95, "leg_long": 1.02, "neck_long": 1.05,
}
THIN = {
    "size": 0.985, "trunk": [(0.85, 0.94, 0.90), (1.00, 0.92, 0.82), (1.12, 0.90, 0.80), (1.25, 0.92, 0.84), (1.43, 0.92, 0.88)],
    "arm": 0.84, "leg": 0.90, "neck": 0.86,
}
BIG = {
    "size": 1.02, "trunk": [(0.80, 1.10, 1.10), (0.95, 1.24, 1.16), (1.06, 1.42, 1.30), (1.18, 1.28, 1.24), (1.32, 1.10, 1.14), (1.43, 1.06, 1.08)],
    "belly": 0.12, "arm": 1.24, "forearm": 1.16, "leg": 1.16, "shin": 1.12, "hand": 1.06, "foot": 1.04, "neck": 1.22, "head": 1.03, "neck_long": 0.9,
}

TRUNKS = {"cut": "trunks", "color": (0.155, 0.16, 0.175), "band": (0.07, 0.07, 0.08)}
OLIVE = (0.17, 0.18, 0.11)

EYES = {"wide": 0.0145, "high": 0.0066, "iris": 0.0054, "lash": 0.0011}
DEAD_EYES = {"wide": 0.0150, "high": 0.0078, "iris": 0.0042, "lash": 0.0013, "tilt": 0.02}
MANS_BROW = {"from": -0.017, "to": 0.022, "up": 0.0165, "slope": 0.10, "arch": 0.0018, "thick": 0.0046}
WOMANS_BROW = {"from": -0.014, "to": 0.021, "up": 0.0165, "slope": 0.05, "arch": 0.0036, "thick": 0.0026}

ROTTEN = {
    "zombie": True, "texture": 512, "socket": (0.34, 0.25, 0.27), "socket_depth": 0.95, "lash": (0.12, 0.04, 0.04),
    "sclera": (0.70, 0.66, 0.50), "iris": (0.66, 0.70, 0.64), "pupil": (0.42, 0.45, 0.42), "eye": DEAD_EYES,
    "shine": 0.0, "teeth": (0.62, 0.53, 0.33), "nails": (0.16, 0.13, 0.09), "moves": "zombie",
}

SHORT = {"cols": 16, "cap_rows": 5, "lift": 0.013, "messy": 0.7, "quiff": 0.015, "edge": [100, 98, 86, 74, 72, 70]}
LONG = {"cols": 18, "cap_rows": 5, "tail_rows": 5, "lift": 0.015, "messy": 0.5, "open": 0.62, "tip": -0.03, "edge": [90, 90, 90, 80, 74, 70]}

CHARACTERS = {
    "man": {
        "seed": 11, "texture": 1024, "shape": {}, "skin": (0.78, 0.60, 0.47), "lips": (0.64, 0.38, 0.33), "hair": BROWN, "eye": EYES,
        "sclera": (0.92, 0.90, 0.86), "iris": (0.30, 0.20, 0.11), "stubble": 0.32, "body_hair": 0.25, "nipples": True, "brow": MANS_BROW,
        "scalp": {"dark": 0.9}, "style": SHORT, "clothes": [TRUNKS], "moves": "person", "wounds": [],
    },
    "woman": {
        "seed": 12, "texture": 1024, "shape": WOMAN, "skin": (0.86, 0.69, 0.59), "lips": (0.72, 0.34, 0.34), "hair": DARK, "lipstick": 0.85, "lip": 0.0065, "mouth_wide": 0.021,
        "eye": EYES | {"wide": 0.0150, "high": 0.0078, "iris": 0.0060, "lash": 0.0015, "tilt": 0.12}, "sclera": (0.94, 0.92, 0.89), "iris": (0.22, 0.31, 0.19), "brow": WOMANS_BROW,
        "scalp": {"dark": 0.95}, "style": LONG, "moves": "person", "wounds": [],
        "clothes": [{"cut": "briefs", "color": OLIVE, "band": (0.12, 0.13, 0.08)}, {"cut": "top", "color": OLIVE}],
    },
    "zombie_man": ROTTEN | {
        "seed": 23, "shape": THIN, "skin": (0.55, 0.57, 0.44), "rot": (0.36, 0.41, 0.27), "bruise": (0.27, 0.21, 0.27), "lips": (0.30, 0.17, 0.16), "hair": (0.13, 0.11, 0.09),
        "stubble": 0.3, "scalp": {"dark": 0.75, "line": 0.012}, "brow": MANS_BROW | {"dark": 0.7, "thick": 0.0036},
        "clothes": [{"cut": "jeans", "color": (0.17, 0.20, 0.26), "torn": 0.75, "cuff": 0.085},
                    {"cut": "shirt", "color": (0.36, 0.17, 0.14), "plaid": (0.10, 0.09, 0.10), "torn": 0.95, "sleeve": 0.85, "hem": -0.09}],
        "wounds": [("neck_l", 0.042), ("forearm_r", 0.045), ("cheek_r", 0.020)],
    },
    "zombie_woman": ROTTEN | {
        "seed": 38, "shape": WOMAN | {"arm": 0.76, "leg": 0.88}, "skin": (0.60, 0.61, 0.50), "rot": (0.40, 0.44, 0.32), "bruise": (0.30, 0.22, 0.30), "lips": (0.32, 0.16, 0.16),
        "hair": (0.17, 0.13, 0.09), "scalp": {"dark": 0.9}, "brow": WOMANS_BROW | {"dark": 0.6, "slope": 0.0},
        "style": LONG | {"messy": 1.8, "tip": -0.01},
        "clothes": [{"cut": "jeans", "color": (0.13, 0.135, 0.15), "torn": 1.0, "cuff": 0.12},
                    {"cut": "vest", "color": (0.31, 0.37, 0.38), "torn": 0.4, "sleeve": 0.02, "hem": -0.05}],
        "wounds": [("shoulder_r", 0.040), ("forearm_l", 0.040), ("shin_r", 0.040)],
    },
    "zombie_big": ROTTEN | {
        "seed": 57, "shape": BIG, "arms_out": 9, "skin": (0.52, 0.53, 0.47), "rot": (0.33, 0.38, 0.30), "bruise": (0.29, 0.20, 0.27), "lips": (0.30, 0.16, 0.16),
        "hair": (0.16, 0.14, 0.12), "body_hair": 0.35, "nipples": True, "stubble": 0.45, "scalp": {"dark": 0.6, "line": 0.03}, "brow": MANS_BROW | {"dark": 0.7},
        "clothes": [{"cut": "jeans", "color": (0.25, 0.22, 0.16), "torn": 0.7, "cuff": 0.09, "rise": -0.02}],
        "wounds": [("belly_l", 0.062), ("upperarm_r", 0.045), ("neck_l", 0.036)],
    },
}
