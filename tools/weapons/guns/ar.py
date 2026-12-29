"""The M4A1 and the M16A2: one family, every part fits both. The rifles as they leave the factory are the model from Chris's
loot shooter (borrow.py): receivers, bolt, charging handle, carry handle, the M4's stock, the A2 stock, grip, round handguards,
barrels, front sight, flash hider and the 30 round magazine. What can be put on instead is built here, to the same sizes.
f is 0 at the back of the upper receiver, u is 0 in the middle of the bore."""
import numpy as np

import borrowed
from kit import Part, bend, oval, rounded

FACE = 182.2                    # where the round starts
BARRELS = {"10": 262.0, "14": 368.3, "16": 406.0, "18": 457.0, "20": 508.0}       # inches: length in mm
GAS = {"10": 385.0, "14": 385.0, "16": 385.0, "18": 524.7, "20": 524.7}           # where the front sight sits (the port is under its rear band)
TOP = 30.4                      # top of the rail
SIGHT = 64.9                    # line of sight
THEIRS = (164.5, 0.0, 0.0)      # the loot shooter's model has its zero at the front of the bolt carrier's travel
LOOKS = {"finish": "black", "chromed": "bright", "bolt": "gray", "finish_dark": "steel", "finish_alu": "black", "polymer": "polymer", "polymer_rough": "rubber",
         "finish_bright": "gray", "finish_secondary": "steel", "StanagBody": "gray", "StanagFloor": "gray", "StanagFollower": "tan", "StanagBrass": "brass",
         "StanagBullet": "copper", "mag": "gray"}


def theirs(names, into=None, shift=(0.0, 0.0, 0.0), **looks):
    return borrowed.take(names, {**LOOKS, **looks}, (THEIRS[0] + shift[0], shift[1], shift[2]), into=into)
WELL = (118.0, 179.0)           # the magazine, front to back
RAKE = 0.47                     # the grip goes back this much for every millimeter down


# ---------------------------------------------------------------- receivers

def lower():
    return theirs(["m4_lower", "m4_mag_release", "m4_bolt_release", "m4_selector"])


def upper_flat():
    return theirs(["m4_upper", "m4_forward_assist", "m4_dustcoveropen"])


def handle():
    """The carry handle with the A2 rear sight, screwed on the flat receiver."""
    return theirs("m4_rearsight")


def upper_a2():
    return theirs("m4_rearsight", upper_flat())


def bolt():
    return theirs("m4_bolt")


def charge(wide=False):
    """What one pulls back to load. wide: with a big latch on both sides."""
    p = theirs("m4_charginghandle")
    if wide:
        for side in (1, -1):
            p.rings([[(f, side * l, u) for f, u in ((-5.5, 18.2), (5.5, 18.2), (5.5, 27.6), (-5.5, 27.6))] for l in (21, 26)] +
                    [[(f, side * 33, u) for f, u in ((-5.5, 18.6), (0, 18.6), (0, 27.2), (-5.5, 27.2))]], "polymer", 0.7)
    return p


def trigger(race=False):
    if race:
        return Part().slab([(61, -46), (67, -46), (67.6, -66), (63.2, -67)], 6.8, "red", 0.6)
    return theirs("m4_trigger")


def _strap(front, back, top, low):
    """Where a raked grip ends: the front of its bottom, the back of it, and how high the back is (the bottom is square to the rake)."""
    drop = top - low
    f0 = front - RAKE * drop
    f1 = (back - RAKE * drop + RAKE * RAKE * f0) / (1 + RAKE * RAKE)
    return f0, f1, low + (f0 - f1) * RAKE


def grip(kind):
    """a2: slim, with one nub for the middle finger. round: fuller, rubber, a hump for the palm. moe: straight sides, a cap at the bottom, no nub."""
    p = Part()
    if kind == "a2":
        return theirs("m4_grip")
    if kind == "round":
        f0, f1, u1 = _strap(46, -10, -47, -150)
        out = [(46, -47), (46, -55), (42.5, -60), (36, -75), (27, -96), (16, -122), (f0 + 1, -150), (f1, u1), (f1 - 3, u1 + 7), (-38, -112), (-32, -92), (-21, -72), (-15, -56), (-18, -47), (-14, -41), (-5, -47)]
        p.loaf(out, 32, "rubber", 0.5, 5.0, bevel=0.6)
        p.sides([(34, -66), (4, -134), (-38, -124), (-12, -64)], 16.0, 0.5, "polymer", 0.4)
        return p
    f0, f1, u1 = _strap(46, -9, -47, -148)
    out = [(46, -47), (46, -55), (42, -60), (f0 + 2, -143), (f0 - 1, -149), (f1 + 1, u1 - 2), (f1 - 2.5, u1 + 4), (-24, -78), (-13, -55), (-14, -46), (-10, -42), (-4, -47)]
    p.loaf(out, 30, "polymer", 0.38, 4.2, bevel=0.6)
    for k in range(5):                   # ridges across the front and the back
        u = -72 - k * 14
        d = -47 - u
        p.box(46 - RAKE * d - 4.5, 46 - RAKE * d + 0.9, -9, 9, u - 2, u + 2, "polymer", 0.4)
        p.box(-9 - RAKE * d - 3.0, -9 - RAKE * d + 2, -9, 9, u + 4, u + 8, "polymer", 0.4)
    p.sides([(33, -68), (6, -128), (-34, -118), (-9, -66)], 15.0, 0.45, "rubber", 0.3)
    return p


# ---------------------------------------------------------------- stocks

def _tube(p):
    """The tube the spring is in, with the nut and the plate that hold it."""
    return theirs("m4_buffer_tube", p)


def stock(kind):
    p = Part()
    if kind == "a2":                     # the long fixed one of the M16A2
        borrowed.take("m16_buttstock", {**LOOKS, "finish": "steel"}, THEIRS, keep=lambda f, l, u, m: m != "finish" or f > -260, into=p)
        return p.slab([(-268.4, -97.2), (-275.4, 18.6), (-281.6, 17.6), (-275.0, -97.2)], 44.4, "rubber", 1.2)     # the butt plate, flat on the slanted end
    if kind == "m4":                     # slides on the tube, here on its last notch
        return theirs("m4_buttstock", _tube(p))
    if kind == "slim":                   # a light one with a hole in its web
        _tube(p)
        p.bar(rounded(37, 41, 9, 0, 1.5), -250, -80, "polymer", 1.0)
        p.hoop([(-80, -17), (-80, -41), (-112, -45), (-240, -94), (-254, -94), (-254, -17)], [(-122, -18), (-122, -31), (-134, -37), (-226, -73), (-240, -70), (-240, -18)], -11, 11, "polymer", 1.0)
        p.slab([(-246, 23), (-256, 23), (-262, 17), (-268, -90), (-262, -97), (-246, -95)], 36, "rubber", 2.0)
        p.slab([(-82, -41), (-118, -44.5), (-121, -50), (-82, -48)], 11.0, "polymer", 0.8)
        p.sides(rounded(20, 6, 2, -214, 2), 18.5, 0.4, "dark")
        return p
    if kind == "wide":                   # with room for batteries beside the tube, and a rubber pad
        _tube(p)
        p.loaf([(-80, 21), (-88, 25.5), (-246, 25.5), (-252, 20), (-252, -90), (-244, -96), (-226, -94), (-170, -50), (-142, -41), (-88, -41), (-80, -33)], 46, "polymer", 0.34, 5.0, bevel=0.8)
        p.box(-265, -250, -17, 17, -96, 23.5, "rubber", 2.6)
        p.sides([(-226, -22), (-164, -22), (-176, -38), (-222, -78)], 22.6, 0.5, "dark")
        p.slab([(-84, -40), (-122, -42), (-126, -49), (-84, -48)], 12, "polymer", 1.0)
        for side in (1, -1):
            p.tube([(-244, 9.6), (-92, 9.6), (-88, 8)], "polymer", u=8, l=side * 17.5, n=8, bevel=0.6)
        return p
    if kind in ("pdw", "precise"):
        return _own(kind).moved(f=10.0)  # (drawn for a receiver that ends 10 mm further back)
    return p


def _own(kind):
    p = Part()
    if kind == "pdw":                    # two rods and a plate: short
        p.tube([(-112, 15.2), (-37, 15.2)], "black", n=12, bevel=0.8)
        p.tube([(-37, 17.8), (-25.5, 17.8)], "steel", n=12, bevel=0.5)
        p.bar(rounded(52, 34, 6, 0, -3), -58, -22, "black", 1.0)
        for side in (1, -1):
            p.tube([(-208, 3.3), (-30, 3.3)], "steel", l=side * 20.5, u=-5, n=8)
        p.slab([(-204, 20), (-214, 16), (-216, -66), (-208, -72), (-204, -68)], 50, "black", 1.6)
        p.box(-221, -214, -19, 19, -70, 18, "rubber", 1.6)
        return p
    # precise: fixed, the cheek and the butt can be screwed up and out
    p.loaf([(-22, 18), (-70, 21), (-244, 21), (-248, 16), (-248, -86), (-238, -92), (-218, -84), (-196, -56), (-74, -44), (-22, -21.5)], 44, "polymer", 0.3, 5.0, bevel=0.8)
    p.slab([(-74, 20), (-78, 29.5), (-202, 29.5), (-206, 20)], 37, "polymer", 2.2)
    for f in (-104, -176):
        p.tube([(f - 5, 4), (f + 5, 4)], "steel", u=13, n=8).pin(f, 13, 7.5, 22, 26, "steel", 10, 0.6)
    p.box(-262, -257, -4, 4, -40, -30, "steel").box(-262, -257, -4, 4, -6, 4, "steel")
    p.box(-278, -260, -18, 18, -92, 24, "rubber", 2.6)
    p.pin(-252, -18, 9, 22, 27, "steel", 10, 0.6)
    p.sides(rounded(26, 8, 3, -214, -66), 22, 0.4, "dark")
    return p


# ---------------------------------------------------------------- barrels and what is on them

def barrel(kind):
    end = FACE + BARRELS[kind]
    g = GAS[kind]
    p = Part()
    if kind in ("14", "20"):             # the two the rifles come with
        theirs("m4_barrel" if kind == "14" else "m16_barrel", p)
    else:
        stops = [(175, 12.4), (224, 12.4), (228, 8.3), (g - 22, 8.3), (g - 19, 9.5), (g + 19, 9.5)]
        if kind == "18":
            stops = [(175, 12.4), (224, 12.4), (228, 10.4), (g - 22, 10.4), (g - 19, 9.5), (g + 19, 9.5), (g + 22, 10.2)]
        wide = {"10": 9.0, "16": 9.2, "18": 10.2}[kind]
        stops += [(end - 17, wide), (end - 16, 6.3), (end, 6.3)]
        p.tube(stops, "black", n=12)
        p.pit(end, 0, 0, 2.9, 6.3, 5, 8)
    p.rod((150, 0, 17.8), (g - 4, 0, 17.8), 1.9, "gray", 6)                   # the gas tube
    return p, end


def front(low=False):
    """The front sight on the gas port, its own zero at GAS. low: only a block, for under a long handguard."""
    p = Part()
    if low:
        p.tube([(-12, 12.6), (12, 12.6)], "soft", n=10, bevel=0.6)
        p.box(-12, 12, -6.5, 6.5, 8, 23.5, "soft", 0.8)
        for f in (-6, 6):
            p.post(f, 0, -13.2, -11, 2.2, "steel", 6)
        return p
    return theirs(["m4_gas_block", "m4_handguard_cap_front"], p, (-GAS["14"], 0, 0))


def hider():
    """The birdcage flash hider, its zero at the end of the barrel it is screwed on."""
    return theirs("m4_flash_hider", shift=(-(FACE + BARRELS["14"]), 0, 0))


def _delta(p):
    """The ring one pulls back to take the handguard off."""
    return theirs("m4_handguard_cap_rear", p, polymer="soft")


def guard(kind, size):
    """size: carbine (to the front sight at 385), rifle (to 513), cqb (a free one for the short barrel). Returns the part and,
    with rails, (where something hangs under it, how low, how far out at the side)."""
    f1 = {"carbine": GAS["14"] - 21.0, "rifle": GAS["20"] - 21.0, "cqb": 428.0}[size]
    p = Part()
    if kind == "plain":                  # two shells of plastic with a sheet inside against the heat
        _delta(p)
        if size == "carbine":
            return theirs(["m4src_handguard_upper", "m4src_handguard_lower", "m4src_heeatshield"], p), None
        return theirs("m16_handguard", p), None
    if kind == "moe":                    # flat sides with slots, a flat bottom
        _delta(p)
        sec = [(15, -27), (24, -19), (24, 14), (15, 25.5), (-15, 25.5), (-24, 14), (-24, -19), (-15, -27)]
        end = [(l * 0.86, u * 0.86) for l, u in sec]
        p.rings([[(220, l * 0.9, u * 0.9) for l, u in sec], [(225, l, u) for l, u in sec], [(f1 - 7, l, u) for l, u in sec], [(f1, l, u) for l, u in end]], "polymer", 0.9)
        for k in range(int((f1 - 246) // 34)):
            f = 236 + k * 34
            p.sides(rounded(24, 6.5, 2, f + 12, 3), 24, 0.4, "dark")
            p.box(f, f + 24, -3.2, 3.2, -27.5, -26.7, "dark")
        p.box(224, f1 - 6, -6, 6, 24.5, 27.0, "polymer", 0.6)
        return p, (f1 - 46, -27.0, 24.4)
    if kind == "quad":                   # aluminum with a rail on every side
        _delta(p)
        box = [(12, -21), (21, -12), (21, 12), (12, 24.5), (-12, 24.5), (-21, 12), (-21, -12), (-12, -21)]
        p.bar(box, 222, f1, "black", 0.8)
        p.rail(223, f1 - 1, TOP)
        p.rail(223, f1 - 1, 27.0, side=180)
        for side in (90, 270):
            p.rail(223, f1 - 1, 26.5, side=side)
        for f in np.arange(238, f1 - 20, 22):                                 # holes between the rails
            for sl in (1, -1):
                for su in (1, -1):
                    p.rod((f, sl * 16.2, su * 16.4 + (0.8 if su > 0 else 0)), (f + 12, sl * 16.2, su * 16.4 + (0.8 if su > 0 else 0)), 2.6, "dark", 6)
        return p, (f1 - 50, -27.0, 26.5)
    # free: long and slim, held only at the receiver, with slots for what one wants
    if size != "cqb":
        f1 = 532.0
    sec = rounded(38, 41, 11, 0, 0)
    p.bar(sec, 198, f1, "black", 0.8)
    p.pit(f1, 0, 0, 13.5, 16, 4, 10)
    p.tube([(196, 22.5), (212, 22.5)], "black", n=12, bevel=0.6)             # the clamp on the barrel nut
    for f in (201, 208):
        p.pin(f, -17, 2.4, -14.5, 14.5, "steel", 6)
    p.bar([(9.5, 19), (9.5, 25.7), (-9.5, 25.7), (-9.5, 19)], 198, f1 - 0.5, "black", 0.5)
    p.rail(199, f1 - 1, TOP)
    for k in range(int((f1 - 232) // 42)):
        f = 222 + k * 42
        p.sides(rounded(32, 7, 2, f + 16, 0), 19.0, 0.42, "dark")
        for side in (1, -1):
            a = np.radians(45)
            mid = np.array([side * 23.3 * np.cos(a), -23.3 * np.sin(a)])
            t = np.array([side * np.sin(a), np.cos(a)]) * 3.0
            p.rings([[(g, *(m + s * t)) for m, s in ((mid * 0.99, 1), (mid * 0.99, -1), (mid * 1.012, -1), (mid * 1.012, 1))] for g in (f, f + 32)], "dark")
            mid = np.array([side * 23.3 * np.cos(a), 23.3 * np.sin(a)])
            t = np.array([side * np.sin(a), -np.cos(a)]) * 3.0
            p.rings([[(g, *(m + s * t)) for m, s in ((mid * 0.99, 1), (mid * 0.99, -1), (mid * 1.012, -1), (mid * 1.012, 1))] for g in (f + 5, f + 27)], "dark")
        p.box(f, f + 32, -3.4, 3.4, -20.62, -20.3, "dark")
    return p, (f1 - 60, -20.5, 19.0)


# ---------------------------------------------------------------- magazines

def _between(line, d0, d1):
    """The part of a magazine's line from d0 to d1 down it."""
    ds = [s[1] for s in line]
    at = lambda d: tuple(float(np.interp(d, ds, [s[k] for s in line])) for k in range(3))
    return [at(d0)] + [s for s in line if d0 < s[1] < d1] + [at(d1)]


def _foot(p, line, top, deep, w, look, thick=5.0, more=1.5):
    """The floor plate, square to the end of the line."""
    f, d, a = line[-1]
    f, u = top[0] + f, top[1] - d
    c, s = np.cos(a), np.sin(a)
    rows = []
    for t, grow in ((-1.0, more), (thick, more), (thick + 1.2, more - 1.2)):
        rows.append([(f + x * c + t * s, l, u + x * s - t * c) for x, l in ((-deep / 2 - grow, -w / 2 - grow), (deep / 2 + grow, -w / 2 - grow), (deep / 2 + grow, w / 2 + grow), (-deep / 2 - grow, w / 2 + grow))])
    return p.rings(rows, look, 0.6)


def mag(kind):
    """20: straight aluminum. 30: aluminum, straight and then bent. 30p, 40: plastic, ribbed; the 30 has a window. 60: a drum.
    100: two drums, one on each side."""
    p = Part()
    if kind == "30":
        return theirs("m4_magazine")
    w, deep = 22.4, WELL[1] - WELL[0]
    top = ((WELL[0] + WELL[1]) / 2, -11.0)
    h = deep / 2
    sec = [(-h, -w / 2 + 1.5), (-h + 1.5, -w / 2), (h - 4, -w / 2), (h, -w / 2 + 4), (h, w / 2 - 4), (h - 4, w / 2), (-h + 1.5, w / 2), (-h, w / 2 - 1.5)]
    line = {"20": bend(118, 118, 0), "30p": bend(64, 182, 15.5), "40": bend(64, 234, 22.5, 8), "60": bend(72, 72, 0), "100": bend(84, 84, 0)}[kind]
    metal = kind == "20"
    look = "gray" if metal else "polymer"
    p.sweep(line, top, sec, look, 0.6)
    if metal:
        _foot(p, line, top, deep, w, look, 3.2, 1.2)
        long = line[-1][1]
        for x in (-17.0, 13.0):          # ribs pressed into the sheet, and the seam at the back
            for side in (1, -1):
                p.sweep(_between(line, 8, long - 6), top, [(x - 2.2, side * (w / 2 - 0.5)), (x + 2.2, side * (w / 2 - 0.5)), (x + 1.3, side * (w / 2 + 0.75)), (x - 1.3, side * (w / 2 + 0.75))], look)
        p.sweep(_between(line, 8, long - 2), top, [(-h - 0.8, -3), (-h + 0.5, -3), (-h + 0.5, 3), (-h - 0.8, 3)], look)
    elif kind in ("30p", "40"):
        _foot(p, line, top, deep, w, look, 5.5, 2.6)
        grip_ = _between(line, 96, line[-1][1])
        for k, (x0, x1) in enumerate(((-h - 0.9, -h + 9), (h - 9, h + 0.9))):   # rough front and back, where the hand pulls it out
            p.sweep(grip_, top, [(x0, -w / 2 - 0.9), (x1, -w / 2 - 0.9), (x1, w / 2 + 0.9), (x0, w / 2 + 0.9)], "rubber", 0.4)
        p.sweep(_between(line, 64, 78), top, [(-h - 1.6, -5), (-h + 1, -5), (-h + 1, 5), (-h - 1.6, 5)], look)       # stops it going in too far
        if kind == "30p":
            for side in (1, -1):
                p.sweep(_between(line, 84, line[-1][1] - 6), top, [(-12, side * (w / 2 - 0.4)), (-5, side * (w / 2 - 0.4)), (-5, side * (w / 2 + 0.4)), (-12, side * (w / 2 + 0.4))], "smoke")
    elif kind == "60":
        u = top[1] - 72 - 42
        p.tube([(WELL[0] - 4, 50), (WELL[0] - 1, 57), (WELL[1] + 1, 57), (WELL[1] + 4, 50)], look, u=u, n=18, bevel=0.8)
        p.tube([(WELL[0] - 9, 14), (WELL[0] - 4, 14)], look, u=u, n=10, bevel=0.6)
        p.box(WELL[0] - 10.5, WELL[0] - 8.5, -3, 3, u - 30, u + 4, "steel", 0.5)      # the lever to load it
        p.box(WELL[1] + 3.6, WELL[1] + 4.4, -4, 4, u - 34, u + 34, "smoke")
    else:
        u = top[1] - 84 - 26
        for side in (1, -1):
            p.tube([(WELL[0] - 2, 40), (WELL[0] + 1, 46), (WELL[1] - 1, 46), (WELL[1] + 2, 40)], look, u=u, l=side * 50, n=16, bevel=0.8)
            p.tube([(WELL[0] - 5, 12), (WELL[0] - 2, 12)], "steel", u=u, l=side * 50, n=8, bevel=0.5)
        p.box(WELL[0] + 2, WELL[1] - 2, -50, 50, u - 6, u + 34, look, 2.0)
    # The top round, and the lips that hold it.
    q = Part().tube([(-30, 4.8), (2, 4.6), (5, 3.2), (11, 3.2)], "brass", n=8).tube([(11, 2.8), (19, 2.4), (25, 0.8)], "copper", n=8)
    p.add(q.moved(f=top[0], u=top[1] + 1.5, l=2.4))
    return p


# ---------------------------------------------------------------- folding sights (zero on top of the rail)

def flip_rear():
    up = SIGHT - TOP
    p = Part().box(-14, 16, -12.6, 12.6, -5.5, 5, "black", 0.8)
    p.both(-4, 4, 5, 8, 4, up - 7.5, "black", 0.8)
    p.hoop([(7.0 * np.cos(a), up + 7 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)],
           [(4.4 * np.cos(a), up + 4.4 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)], -2, 2, "black", 0, "f")
    p.box(-2.5, 2.5, -7.4, 7.4, up - 11.5, up - 6.1, "black", 0.5)
    p.pin(9, 1, 5, 12, 16, "steel", 8, 0.6)
    return p


def flip_front():
    up = SIGHT - TOP
    p = Part().box(-14, 14, -12.6, 12.6, -5.5, 5, "black", 0.8)
    p.both(-5, 5, 5, 8.4, 4, up + 4.5, "black", 0.9)
    p.box(-4, 4, -8, 8, 4, up - 11.5, "black", 0.6)
    p.box(-1.1, 1.1, -1.1, 1.1, up - 12.5, up, "steel")
    return p
