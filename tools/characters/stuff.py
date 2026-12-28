"""What clothes are made of, and from that how warm they are and what they keep out.

Every piece gets three numbers: an R-value, and how many percent of bites and of scratches it stops where it covers the
body. They follow from its material and from how thick the shape is cut (catalog.py), so a new piece needs no numbers.

R-values are the ones on the label of a sleeping pad or a wall, in ft2 F h / BTU; 0.88 of them are one "clo", what a business suit
is worth. Those for whole layers agree with the tables in ISO 9920 for a shirt, jeans, a sweater or a parka."""

# id: (what the player reads, weight against ordinary cotton of the same cut, R, percent of bites, percent of scratches) for one normal layer
MATERIALS = {
    "cotton": ("Cotton", 1.0, 0.25, 3, 8), "linen": ("Linen", 0.9, 0.15, 3, 8), "silk": ("Silk", 0.6, 0.25, 2, 6), "lace": ("Lace", 0.5, 0.08, 1, 3), "stretch": ("Spandex", 0.8, 0.22, 3, 9),
    "terry": ("Terry cloth", 1.6, 0.55, 5, 12), "flannel": ("Flannel", 1.2, 0.50, 5, 13), "thermal": ("Waffle cotton", 1.2, 0.60, 5, 12), "fleece": ("Fleece", 1.5, 0.80, 6, 15), "wool": ("Wool", 1.7, 0.95, 8, 18),
    "heavy_wool": ("Heavy wool", 2.3, 1.40, 14, 30), "suiting": ("Suit cloth", 1.3, 0.45, 6, 16), "corduroy": ("Corduroy", 1.7, 0.55, 11, 26), "denim": ("Denim", 1.9, 0.50, 14, 32), "canvas": ("Canvas", 1.8, 0.50, 15, 34),
    "nylon": ("Nylon", 0.9, 0.25, 7, 20), "mesh": ("Mesh", 0.8, 0.12, 2, 7), "straw": ("Straw", 0.8, 0.20, 4, 12), "felt": ("Felt", 1.3, 0.55, 8, 20), "paper": ("Paper", 0.2, 0.05, 1, 2), "latex": ("Latex", 0.3, 0.03, 2, 5),
    "neoprene": ("Neoprene", 2.4, 1.10, 16, 36), "rubber": ("Rubber", 2.6, 0.35, 24, 52), "vinyl": ("Vinyl", 1.5, 0.20, 12, 30),
    "down": ("Down", 1.3, 3.40, 13, 30), "insulated": ("Insulated nylon", 1.8, 2.30, 16, 36), "lined_canvas": ("Lined canvas", 2.6, 1.70, 22, 46), "shearling": ("Sheepskin", 3.2, 2.40, 34, 60), "fur": ("Fur", 3.0, 2.60, 28, 52), "fake_fur": ("Fake fur", 2.0, 1.60, 14, 32),
    "suede": ("Suede", 2.4, 0.60, 26, 50), "leather": ("Leather", 3.0, 0.70, 36, 64), "heavy_leather": ("Thick leather", 4.2, 0.90, 50, 78), "armored": ("Leather with pads", 4.6, 1.10, 64, 86),
    "foam": ("Foam padding", 1.6, 1.80, 38, 58), "plastic": ("Hard plastic", 2.6, 0.45, 80, 93), "fiberglass": ("Fiberglass", 3.0, 0.60, 86, 96), "turnout": ("Fire-resistant cloth", 4.0, 2.10, 42, 72),
    "kevlar": ("Kevlar", 4.2, 0.90, 68, 84), "plates": ("Kevlar and plates", 11.0, 1.00, 88, 94), "chain_mail": ("Chain mail", 12.0, 0.10, 82, 97), "steel": ("Steel", 11.0, 0.12, 95, 99), "tin": ("Tin foil", 0.5, 0.15, 3, 8), "cardboard": ("Cardboard", 1.6, 0.90, 20, 38),
}


def facts(material, thick, lb, usual):
    """A piece's numbers. thick: against one normal layer; lb: what this shape weighs in its `usual` material."""
    _, heavy, r, bite, scratch = MATERIALS[material]
    through = lambda percent: 100 * (1 - (1 - percent / 100) ** thick)
    return {"lb": max(round(lb * heavy / MATERIALS[usual][1], 1), 0.1 if lb else 0.0), "r": round(r * thick, 2), "bite": round(through(bite)), "scratch": round(through(scratch))}


# How a piece is painted mostly says what it is made of. By slot, where that makes a difference.
PAINTED = {
    "denim": "denim", "leather": "leather", "flannel": "flannel",
    "quilt": {"": "insulated", "outer": "down"},
    "knit": {"": "wool", "hat": "wool"}, "nordic": {"": "wool"},
    "shiny": {"": "nylon", "feet": "leather", "hands": "latex", "hat": "plastic"},
    "frame": {"": "plastic"}, "metal": "steel", "chain": "chain_mail", "cables": "wool", "argyle": "wool", "herringbone": "wool",
}
# What a name gives away comes first; the first that fits counts. (words, slots or "" for all, material, thickness or None for the shape's own)
NAMED = [
    ("plate carrier", "", "plates", 1.0), ("bulletproof", "", "kevlar", 1.0), ("firefighter helmet", "", "fiberglass", 1.2), ("firefighter gloves", "", "heavy_leather", 0.9), ("firefighter boots", "", "rubber", 2.0),
    ("firefighter", "", "turnout", 1.2), ("steel toe", "", "heavy_leather", 1.7), ("army helmet", "", "kevlar", 1.5), ("motorcycle helmet", "", "fiberglass", 1.3), ("hard hat", "", "plastic", 1.0), ("bike helmet", "", "foam", 1.4),
    ("football helmet", "", "plastic", 1.3), ("rubber", "", "rubber", None), ("waders", "", "neoprene", 0.9), ("fuzzy winter", "", "shearling", 0.9), ("snow boots", "", "insulated", 1.6), ("winter boots", "", "insulated", 1.5),
    ("suede", "", "suede", None), ("canvas high-tops", "", "canvas", 1.2), ("sheepskin", "", "shearling", 1.0), ("thermal", "top", "thermal", 1.2), ("flannel", "top", "flannel", 1.0), ("jersey", "top", "mesh", 1.6),
    ("parka", "", "insulated", 1.4), ("trench", "", "canvas", 1.0), ("doctor", "outer", "cotton", 1.3), ("lab coat", "", "cotton", 1.3), ("bathrobe", "", "terry", 1.3), ("windbreaker", "", "nylon", 1.1), ("rain", "outer", "vinyl", 1.0),
    ("hunting jacket", "", "lined_canvas", 1.1), ("work jacket", "", "lined_canvas", 1.0), ("construction jacket", "", "insulated", 0.9), ("police jacket", "", "insulated", 0.8), ("sheriff jacket", "", "insulated", 0.8),
    ("paramedic jacket", "", "insulated", 0.8), ("security jacket", "", "insulated", 0.7), ("plaid wool jacket", "", "heavy_wool", 1.0), ("varsity", "outer", "wool", 1.3), ("bomber", "outer", "insulated", 0.7), ("snow camo jacket", "", "insulated", 1.0),
    ("open plaid jacket", "", "wool", 1.0), ("corduroy", "", "corduroy", 1.0), ("safety vest", "", "mesh", 1.2), ("life jacket", "", "foam", 1.0), ("fishing vest", "", "canvas", 0.8), ("all-mart vest", "", "nylon", 0.8), ("suit vest", "", "suiting", 1.0), ("hunting vest", "", "insulated", 0.8),
    ("tweed", "", "wool", 1.0), ("track", "", "nylon", 1.0), ("pajama", "", "flannel", 0.9), ("scrubs", "", "cotton", 1.0), ("prison", "", "cotton", 1.1), ("cowboy hat", "", "felt", 1.2), ("leather satchel", "", "leather", 0.8),
    ("ski gloves", "", "insulated", 1.1), ("tactical", "hands", "armored", 0.6), ("garden gloves", "", "canvas", 0.8), ("gray work gloves", "", "canvas", 1.1), ("hunting gloves", "", "fleece", 1.0), ("sweatband", "", "terry", 1.0), ("headband", "", "terry", 1.0),
    ("trapper", "", "fake_fur", 1.1), ("sun hat", "", "straw", 1.0), ("socks", "", "cotton", 1.4), ("slippers", "", "fleece", 1.2), ("wedding dress", "", "silk", 1.2), ("gown", "top", "cotton", 0.8), (" tie", "top", "cotton", 1.2), ("chef's pants", "", "cotton", 1.2), ("camisole", "", "silk", 1.0),
    ("overalls", "", "denim", 1.1), ("work pants", "", "canvas", 1.1), ("cargo", "", "canvas", 1.0), ("army", "bottom top", "canvas", 0.8), ("hunting", "bottom", "canvas", 1.0), ("camo pants", "", "canvas", 0.9), ("snow pants", "", "insulated", 1.0),
    ("bandana", "", "cotton", 1.0), ("neck warmer", "", "fleece", 1.2), ("straw", "", "straw", 1.0), ("swim", "", "nylon", 0.8), ("basketball shorts", "", "mesh", 1.4), ("running", "bottom", "nylon", 0.7), ("gym shorts", "", "mesh", 1.4),
    ("running shoes", "", "mesh", 3.0), ("sneakers", "", "canvas", 1.4), ("basketball shoes", "", "suede", 1.0),
]


def of(name, slot, painted, usual, thick):
    """(material, thickness) of a piece."""
    low = name.lower()
    for words, slots, material, how in NAMED:
        if words in low and (not slots or slot in slots.split()):
            return material, how or thick
    m = PAINTED.get(painted, usual)
    if isinstance(m, dict):
        m = m.get(slot, m[""])
    return (m, thick) if m == usual else (m, 1.0 if m in ("down", "insulated") else thick)
