"""The long guns: M4A1 and M16A2 (one family, parts fit both), Ruger 10/22, Remington 700 and Remington 870, from published
sizes. f is 0 at the back of the receiver, u is 0 in the middle of the bore."""
import numpy as np

from kit import Part, arc, rounded


def _oval(rl, ru, n=12, u=0.0, turn=None):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + (np.pi / n if turn is None else np.radians(turn))
    return [(rl * np.cos(t), u + ru * np.sin(t)) for t in a]


# ---------------------------------------------------------------- the AR family

AR_FACE = 180.0                 # where the round starts
AR_BARRELS = {"10": 262.0, "14": 368.0, "16": 406.0, "18": 457.0, "20": 508.0}       # inches: length in mm
AR_GAS = {"10": 385.0, "14": 385.0, "16": 385.0, "18": 508.0, "20": 508.0}           # where the front sight stands
AR_TOP = 32.5                   # top of the rail
AR_SIGHT = 66.0                 # line of sight


def ar_lower():
    p = Part()
    # The body with the well for the magazine.
    p.slab([(-3, -13), (166, -13), (172, -17), (172, -24), (158, -30), (158, -64), (86, -69.5), (86, -36), (74, -33), (4, -36), (-3, -30)], 22.5, "black", 0.9)
    p.slab([(84, -26), (160, -26), (160, -63.5), (157, -65.5), (87, -70.6), (84, -69)], 29.5, "black", 1.4)
    for side in (1, -1):                 # a pressed panel on the well
        p.plate([(92, -34), (152, -34), (152, -57), (92, -61)], side * 14.6, side * 15.3, "black", 0.5)
    # The ring the stock's tube is screwed into.
    p.tube([(-9, 17.0), (12, 17.0)], "black", u=0, n=12, bevel=0.8)
    p.slab([(-9, 0), (12, 0), (12, -30), (-3, -30)], 21, "black", 0.8)
    # The trigger guard.
    p.hoop([(34, -33), (30, -50), (34, -65), (44, -68.6), (88, -68.6), (88, -33)], [(41, -33), (38, -50), (41, -62), (46, -64.6), (84, -64.6), (84, -33)], -5.5, 5.5, "black", 0.6)
    # Selector, magazine catch, bolt catch, pins.
    p.pin(34, -25, 5.0, 11, 13.6, "steel", bevel=0.5)
    p.plate([(31, -23.4), (50, -23.8), (51.5, -25.6), (50, -27), (31, -27)], 13, 15.4, "steel", 0.4)
    p.pin(80, -27, 4.6, -16.8, -11, "steel", bevel=0.5)
    p.plate([(76, -15), (83, -15), (84, -26), (78, -31), (75, -27)], 11, 14.6, "steel", 0.4)
    for f, u in ((14, -18), (164, -19), (58, -24), (40, -30)):
        p.pin(f, u, 3.0 if u > -20 else 1.8, -11.8, 11.8, "steel", 8)
    return p


def _ar_upper(p):
    port = Part().box(98, 166, -30, -7.5, -9, 8.5, "dark")
    p.bar([(9.5, -14), (11.6, -9), (14.6, -2), (14.6, 10), (11, 19), (-11, 19), (-14.6, 10), (-14.6, -2), (-11.6, -9), (-9.5, -14)], 2, 195, "black", 0.7, [port])
    p.tube([(193, 17.6), (201, 17.6)], "soft", n=14, bevel=0.6)              # the barrel nut
    # Dust cover hanging open, deflector, forward assist.
    p.plate([(100, -8), (164, -8), (164, -20), (100, -20)], -15.6, -14.2, "black", 0.4)
    p.rings([[(97, l, u) for l, u in ((-14, -4), (-14, 9), (-20.5, 5), (-20.5, -1))], [(84, l, u) for l, u in ((-13.6, -4), (-13.6, 9), (-14.6, 5), (-14.6, -1))]], "black", 0.5)
    p.tube([(56, 6.6), (74, 6.6)], "black", u=0, l=-16.5, n=8, bevel=0.6)
    p.tube([(49, 5.2), (56, 5.2)], "steel", u=0, l=-17.5, n=8, bevel=0.6)
    return p


def ar_upper_flat():
    p = _ar_upper(Part())
    p.bar([(10, 18), (10, 27), (-10, 27), (-10, 18)], 2, 195, "black", 0.4)
    p.rail(3, 194, AR_TOP)
    return p


def _handle(p, rail=False):
    """Carry handle with the A2 rear sight. rail: the one that is screwed on."""
    low = AR_TOP - 2 if rail else 17.0
    if rail:
        p.bar([(11, low - 2), (12.6, low), (9, low + 7), (-9, low + 7), (-12.6, low), (-11, low - 2)], 4, 158, "black", 0.6)
        for f in (32, 126):
            p.pin(f, low + 0.6, 7.0, 11, 18, "steel", 8, 0.8)
    outer = [(0, low + 3), (-2, 46), (4, 54), (14, 59.6), (44, 60.4), (60, 60.4), (140, 58.6), (162, low + 4)]
    inner = [(44, low + 6), (42, 46), (44, 49), (50, 53), (62, 54.4), (90, 54.4), (131, 52.6), (146, low + 6)]
    p.hoop(outer, inner, -8.6, 8.6, "black", 1.0)
    # The rear sight: two ears, a wheel, a ring to look through.
    p.both(12, 40, 7.0, 9.6, 56, 76, "black", 0.8)
    p.pin(26, 69, 5.6, -14.6, -9, "steel", 8, 0.6)
    p.pin(26, 54.5, 5.6, -10.4, 10.4, "steel", 10, 0.4)
    p.hoop([(6.4 * np.cos(a), AR_SIGHT + 6.6 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)],
           [(4.3 * np.cos(a), AR_SIGHT + 4.3 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)], 25, 27, "steel", 0, "f")
    p.box(24.5, 27.5, -2.6, 2.6, 57, 60.6, "steel")
    return p


def ar_upper_a2():
    p = _ar_upper(Part())
    p.bar([(9, 17), (9, 22), (-9, 22), (-9, 17)], 2, 195, "black", 0.6)
    return _handle(p)


def ar_bolt():
    return Part().box(100, 164, -13.4, -4, -8, 7.6, "bright", 0.8).pin(150, 0, 1.6, -13.7, -13, "dark", 6)


def ar_charge():
    p = Part().box(-7, 30, -7, 7, 19.5, 26, "black", 0.6)
    p.box(-8, 4, -20, 20, 20, 26.4, "black", 0.9)
    return p


def ar_trigger(race=False):
    if race:
        return Part().slab([(54, -32), (61, -32), (61.6, -58), (56.6, -59)], 7.6, "red", 0.7)
    return Part().slab([(53, -32), (62, -32), (62.4, -40), (59.6, -48), (62.4, -56.5), (60, -58), (55, -51), (53.4, -42)], 7.0, "steel", 0.7)


def ar_grip(kind):
    p = Part()
    if kind == "a2":
        p.loaf([(33, -34), (30.5, -52), (31.4, -58), (24, -76), (13, -116), (5, -121), (-23, -121), (-26, -115), (-16, -84), (-9, -56), (-9, -44), (-4, -34)], 27, "polymer", 0.4, 4.2, bevel=0.6)
    else:                                # fuller, with a hump and steeper
        p.loaf([(33, -34), (31, -52), (27, -72), (21, -100), (15, -118), (6, -122), (-22, -122), (-26, -116), (-18, -92), (-16, -74), (-13, -54), (-17, -43), (-13, -36)], 31, "polymer", 0.45, 5.0, bevel=0.6)
        for side in (1, -1):
            p.plate([(24, -58), (13, -108), (-17, -108), (-8, -62)], side * 15.0, side * 15.9, "rubber", 0.4)
    return p


def _tube(p, end=-190.0):
    p.tube([(end, 14.6), (-9, 14.6)], "black", n=12, bevel=0.6)
    p.tube([(-15, 18.4), (-9, 18.4)], "steel", n=12, bevel=0.4)
    return p


def ar_stock(kind):
    p = Part()
    if kind == "a2":                     # the long fixed one
        p.loaf([(-9, 17.5), (-40, 18.5), (-255, 18.5), (-262, 14), (-262, -104), (-256, -108), (-240, -105), (-60, -34), (-30, -21), (-9, -17)], 38, "polymer", 0.45, 6.5, bevel=0.6)
        p.box(-265, -261, -17, 17, -106, 16, "rubber", 0.8)
        p.box(-219, -200, -4, 4, -96, -90, "steel", 0.8)
    elif kind == "m4":
        _tube(p)
        p.tube([(-240, 21), (-98, 21)], "polymer", n=12, bevel=1.0)
        p.slab([(-240, -6), (-112, -6), (-108, -22), (-120, -33), (-150, -36), (-176, -54), (-214, -98), (-226, -106), (-246, -106), (-250, -100), (-250, 16), (-243, 21)], 26, "polymer", 1.4)
        p.slab([(-150, -14), (-102, -14), (-104, -24), (-146, -33)], 14, "polymer", 1.0)
        for side in (1, -1):             # a hollow in its side
            p.plate([(-226, -24), (-172, -24), (-184, -46), (-222, -84)], side * 12.8, side * 13.15, "dark")
        for u in (-86, -60, -34, -8):
            p.box(-251.2, -249, -12, 12, u - 5, u + 5, "rubber")
    else:                                # an adjustable one with a wide cheek and a rubber pad
        _tube(p)
        p.loaf([(-96, 20), (-104, 24), (-236, 24), (-240, 18), (-240, -100), (-232, -106), (-212, -104), (-172, -52), (-148, -42), (-104, -42), (-96, -34)], 42, "polymer", 0.35, 5.0, bevel=0.8)
        p.box(-253, -238, -16, 16, -106, 22, "rubber", 2.6)
        for side in (1, -1):
            p.plate([(-220, -18), (-158, -18), (-172, -36), (-216, -76)], side * 20.6, side * 21.2, "dark")
        p.slab([(-150, -38), (-112, -38), (-114, -48), (-140, -50)], 12, "polymer", 1.0)
    return p


def ar_barrel(kind):
    end = AR_FACE + AR_BARRELS[kind]
    p = Part()
    heavy = kind in ("18", "20")
    p.tube([(196, 11.5), (250, 9.8), (AR_GAS[kind] - 14, 9.6), (AR_GAS[kind] + 14, 9.4), (end - 24, 9.4 if heavy else 8.6), (end - 17, 6.3), (end, 6.3)], "soft", n=10)
    p.tube([(200, 3.4), (AR_GAS[kind] + 2, 3.4)], "steel", u=18.5, n=6)       # the gas tube
    p.pit(end, 0, 0, 2.9, 6.3, 5, 8)
    return p, end


def ar_front(low=False):
    """The front sight with the gas port, its own zero where the gas port is. low: only a block, for under a long handguard."""
    p = Part()
    if low:
        p.tube([(-11, 12.4), (11, 12.4)], "steel", n=10, bevel=0.6)
        p.box(-11, 11, -6, 6, 8, 23, "steel", 0.8)
        return p
    for f in (-13, 13):
        p.tube([(f - 5, 13), (f + 5, 13)], "soft", n=10, bevel=0.6)
    p.slab([(-17, 8), (18, 8), (17, 20), (8, 45), (6.5, 52), (-6, 52), (-7, 44), (-10, 25), (-17, 20)], 9.0, "soft", 0.9)
    for side in (1, -1):                 # ears beside the post
        p.plate([(-7, 48), (7, 48), (5, 74), (-4, 74)], side * 5.2, side * 8.4, "soft", 0.7)
    p.box(-6.6, 6.4, -8, 8, 46, 53, "soft", 0.7)
    p.box(-1.1, 1.1, -1.1, 1.1, 52, AR_SIGHT, "steel")
    p.slab([(2, -12), (12, -12), (10, -24), (4, -24)], 6, "soft", 0.5)       # where the bayonet and the sling go
    return p


def ar_guard(kind, size):
    """size: carbine (to the front sight at 385), rifle (508), cqb (a free one for the short barrel)."""
    f0, f1 = 203.0, {"carbine": 371.0, "rifle": 494.0, "cqb": 428.0}[size]
    p = Part()
    if kind == "plain":
        p.tube([(196, 27), (206, 27), (211, 24.5)], "steel", n=14, bevel=0.5)
        r0, r1 = (27.5, 27.0) if size == "carbine" else (28.5, 24.5)
        cut = 10 if size == "carbine" else 16
        p.rings([[(f0 + 7, l, u) for l, u in _oval(r0 - 2.5, r0 - 1, 14, 1)], [(f0 + 16, l, u) for l, u in _oval(r0, r0 + 1.5, 14, 1)],
                 [(f1 - 12, l, u) for l, u in _oval(r1, r1 + 1.5, 14, 1)], [(f1, l, u) for l, u in _oval(r1 - 3, r1 - 1.5, 14, 1)]], "polymer", 0.8)
        for k in range(cut):             # ribs all the way along
            f = f0 + 22 + k * (f1 - f0 - 40) / (cut - 1)
            r = r0 + (r1 - r0) * (f - f0 - 16) / (f1 - f0 - 28)
            p.rings([[(g, l, u) for l, u in _oval(r + 0.9, r + 2.4, 14, 1)] for g in (f - 2.2, f + 2.2)], "polymer", 0.0)
        for f in np.linspace(f0 + 34, f1 - 34, 5 if size == "carbine" else 9):
            for side in (1, -1):
                p.post(f, side * 7.4, 14, 1 + r0 + (r1 - r0) * (f - f0 - 16) / (f1 - f0 - 28) + 0.9, 2.6, "dark", 6)
        p.tube([(f1 - 1, 20), (f1 + 3, 20)], "steel", n=12)
        return p, None
    if kind == "quad":
        p.tube([(196, 27), (206, 27), (211, 24.5)], "steel", n=14, bevel=0.5)
        box = [(12, -21), (21, -12), (21, 14), (12, 25), (-12, 25), (-21, 14), (-21, -12), (-12, -21)]
        p.bar(box, f0 + 6, f1, "black", 0.8)
        p.rail(f0 + 7, f1 - 1, AR_TOP)
        p.rail(f0 + 7, f1 - 1, 27.0, side=180)
        for side in (90, 270):
            p.rail(f0 + 7, f1 - 1, 26.5, side=side, axis=1.0)
        return p, (f1 - 50, -27.0, 26.5)
    # A long, slim, free floating one with slots.
    if size != "cqb":
        f1 = 527.0
    box = rounded(39, 42, 11, 0, 0)
    p.bar(box, 197, f1, "black", 0.8)
    p.pit(f1, 0, 0, 13.5, 16, 4, 10)
    p.bar([(9, 19), (9, 27), (-9, 27), (-9, 19)], 197, f1 - 0.5, "black", 0.5)
    p.rail(198, f1 - 1, AR_TOP)
    n = int((f1 - 225) // 42)
    for k in range(n):
        f = 214 + k * 42
        for side in (1, -1):
            p.plate(rounded(32, 7, 2, f + 16, 0), side * 19.2, side * 19.62, "dark")
            q = [(-6, 21.0), (6, 21.0)]
            a = np.radians(45)
            c = 23.7
            mid = np.array([side * c * np.cos(a), -c * np.sin(a)]) * 1.0
            t = np.array([side * np.sin(a), np.cos(a)]) * 3.0
            m2 = mid * 1.012
            p.rings([[(g, *(m + s * t)) for m, s in ((mid * 0.99, 1), (mid * 0.99, -1), (m2, -1), (m2, 1))] for g in (f, f + 32)], "dark")
        p.box(f, f + 32, -3.4, 3.4, -21.12, -20.8, "dark")
    return p, (f1 - 60, -21.0, 19.6)


def ar_mag(kind):
    """20 straight, 30 curved, 40 curved and long, 60 two and two abreast."""
    p = Part()
    w = 22.4
    long = {"20": 128, "30": 184, "40": 232, "60": 196}[kind]
    look = {"20": "gray", "30": "gray", "40": "polymer", "60": "polymer"}[kind]
    n = 3 if kind == "20" else 7

    def at(s):                           # along its length: where the front edge is, and which way it points
        k = max(s - 60, 0) / 150.0
        return 147 + 24 * k * k * (0 if kind == "20" else 1), -14 - s, (0 if kind == "20" else 0.24 * k)

    rows = []
    for s in np.linspace(0, long, n):
        f, u, a = at(s)
        c, d = np.cos(a), np.sin(a)
        rows.append([(f + x * c, l, u + x * d * -1.0) for x, l in ((-59, -w / 2), (0, -w / 2 + 4), (1.0, -w / 2 + 6), (1.0, w / 2 - 6), (0, w / 2 - 4), (-59, w / 2))])
    if kind == "60":                     # it widens under the well
        wide = [r if k < 3 else [(f, l * (1.45 if k > 3 else 1.2), u) for f, l, u in r] for k, r in enumerate(rows)]
        rows = wide
    p.rings(rows, look, 0.7)
    k = 1.45 if kind == "60" else 1.0
    f, u, a = at(long)
    c, d = np.cos(a), np.sin(a)
    foot = [(f + x * c, u - x * d) for x in (-62, 4)]
    p.slab([(foot[0][0], foot[0][1] + 1), (foot[1][0], foot[1][1] + 1), (foot[1][0] + 1, foot[1][1] - 6), (foot[0][0], foot[0][1] - 6)], w * k + 3, look, 1.0)
    for x in (-44, -30, -16):            # pressed ribs
        a1, a2 = at(60), at(long - 8)
        mids = [at(s) for s in np.linspace(62, long - 10, 3 if kind == "20" else 5)]
        for side in (1, -1):
            if kind == "60":
                continue
            rib = [(f + (x + e) * np.cos(a), side * (w / 2 + h), u - (x + e) * np.sin(a)) for f, u, a in mids for e, h in ((0, 0),)]
            for (f, l, u), (f2, l2, u2) in zip(rib, rib[1:]):
                p.rings([[(f - 2.2, l - side, u), (f + 2.2, l - side, u), (f + 1.4, l + side * 0.8, u), (f - 1.4, l + side * 0.8, u)],
                         [(f2 - 2.2, l - side, u2), (f2 + 2.2, l - side, u2), (f2 + 1.4, l + side * 0.8, u2), (f2 - 1.4, l + side * 0.8, u2)]], look)
    # The top round.
    q = Part().tube([(90, 4.8), (122, 4.6), (125, 3.2), (131, 3.2)], "brass", n=8).tube([(131, 2.8), (139, 2.4), (145, 0.8)], "copper", n=8)
    p.add(q.moved(u=-10, l=2))
    return p


def flip_rear():
    """A folding rear sight on the rail, its zero on top of the rail."""
    p = Part().box(-14, 16, -12.6, 12.6, -4, 5, "black", 0.8)
    p.both(-4, 4, 5, 8, 4, 26, "black", 0.8)
    p.hoop([(7.0 * np.cos(a), 33.5 + 7 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)],
           [(4.4 * np.cos(a), 33.5 + 4.4 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)], -2, 2, "black", 0, "f")
    p.box(-2.5, 2.5, -7.4, 7.4, 22, 27.4, "black", 0.5)
    p.pin(9, 1, 5, 12, 16, "steel", 8, 0.6)
    return p


def flip_front():
    p = Part().box(-14, 14, -12.6, 12.6, -4, 5, "black", 0.8)
    p.both(-5, 5, 5, 8.4, 4, 38, "black", 0.9)
    p.box(-4, 4, -8, 8, 4, 22, "black", 0.6)
    p.box(-1.1, 1.1, -1.1, 1.1, 21, 33.5, "steel")
    return p


# ---------------------------------------------------------------- what goes on a rail (zero on top of the rail)

def dot():
    """A tube with a red dot in it, as high as the iron sights."""
    p = Part()
    p.box(-20, 20, -13, 13, -4, 4, "black", 0.9)
    p.slab([(-14, 3), (14, 3), (11, 19), (-11, 19)], 16, "black", 0.9)
    c = 35.5
    p.add(_shell([(-34, 18), (-30, 19.4), (-14, 19.4), (-10, 18), (10, 18), (14, 19.8), (32, 19.8), (34, 18.4)], c, 15.4))
    p.tube([(26.5, 15.2), (27.0, 15.2)], "window", u=c, n=12)
    p.tube([(-4, 6.8), (10, 6.8)], "black", u=c + 13, l=-17, n=8, bevel=0.6)       # battery and switch
    p.pin(4, c, 7.6, -25, -17, "black", 10, 0.8)
    p.pin(0, 0, 6, 12.6, 18, "steel", 8, 0.8)
    return p


def _shell(stops, u, bore, look="black", n=12):
    """A tube one can look through."""
    import bmesh
    from kit import NAMES
    p = Part()
    bm = bmesh.new()
    a = [np.pi * (2 * k + 1) / n for k in range(n)]
    rows = [[bm.verts.new((f, r * np.cos(t), u + r * np.sin(t))) for t in a] for f, r in stops]
    rows += [[bm.verts.new((f, bore * np.cos(t), u + bore * np.sin(t))) for t in a] for f in (stops[-1][0] - 0.3, stops[0][0] + 0.3)]
    for r, q in zip(rows, rows[1:] + rows[:1]):
        for i in range(n):
            bm.faces.new((r[i], r[(i + 1) % n], q[(i + 1) % n], q[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    p._take(bm, look, set())
    return p


def holo():
    """A window in a hood."""
    p = Part()
    p.box(-46, 44, -14, 14, -4, 9, "black", 1.0)
    p.box(-44, 6, -17, 17, 8, 23, "black", 1.6)
    p.both(6, 42, 14.6, 17, 8, 20, "black", 0.6)
    p.box(6, 42, -15, 15, 8, 14, "black", 0.6)
    p.hoop([(-20, 13), (20, 13), (20, 48), (15.5, 53.5), (-15.5, 53.5), (-20, 48)], [(-16.4, 18.5), (16.4, 18.5), (16.4, 46), (13.4, 50), (-13.4, 50), (-16.4, 46)], -16, 34, "black", 0.8, "f")
    p.bar([(-16.6, 18.4), (16.6, 18.4), (16.6, 46), (13.4, 50.2), (-13.4, 50.2), (-16.6, 46)], 20, 20.5, "window")
    for f in (-38, -30):
        p.box(f - 3, f + 3, -17.4, 17.4, 12, 17, "rubber", 0.4)
    p.pin(-10, 2, 6, 14, 20, "steel", 8, 0.8)
    return p


def acog():
    """A short scope with a fixed 4 times."""
    p = Part()
    p.box(-30, 32, -12.6, 12.6, -4, 4, "black", 0.9)
    p.slab([(-26, 3), (28, 3), (40, 18), (-44, 18)], 15, "black", 1.0)
    c = 33.0
    p.add(_shell([(-74, 18.6), (-70, 20), (-48, 20), (-40, 17), (0, 17), (20, 20), (32, 23), (70, 23), (73, 21.6)], c, 15.6, n=10))
    p.box(-34, 6, -12, 12, 46, 53, "black", 1.4)
    p.box(-34, 50, -1.7, 1.7, 52, 54.4, "fiber")                               # collects light for its cross
    p.pin(-14, c, 7, -24, -14, "black", 10, 0.8)
    p.tube([(-66, 15.8), (-65.5, 15.8)], "lens", u=c, n=10)
    p.tube([(60, 15.8), (60.5, 15.8)], "lens", u=c, n=10)
    for f in (-14, 18):
        p.pin(f, 0, 5.4, 12.4, 17.6, "steel", 8, 0.8)
    return p


def scope(kind):
    """hunting: 3 to 9 times, slim. long: 4 to 16 times, with turrets. combat: 1 to 6 times."""
    p = Part()
    c = {"hunting": 30.0, "long": 34.0, "combat": 37.0}[kind]
    if kind == "hunting":
        stops, bell, eye = [(-150, 18.5), (-146, 20), (-104, 20), (-90, 12.7), (76, 12.7), (112, 23.5), (158, 23.5), (160, 22.4)], 18.6, 15.6
        rings = (-44, 48)
    elif kind == "long":
        stops, bell, eye = [(-168, 20.5), (-164, 22), (-116, 22), (-100, 15), (84, 15), (128, 28.5), (196, 28.5), (198, 27.4)], 23.0, 17.0
        rings = (-50, 58)
    else:
        stops, bell, eye = [(-132, 20.5), (-128, 22), (-84, 22), (-70, 15), (128, 15), (131, 14.6)], 12.6, 17.0
        rings = (-38, 46)
    p.tube(stops, "steel" if kind == "hunting" else "black", u=c, n=12, bevel=0.5)
    r = 12.7 if kind == "hunting" else 15.0
    for f in rings:
        p.box(f - 8, f + 8, -13, 13, -4, 5, "black", 0.8)
        p.slab([(f - 7, 4), (f + 7, 4), (f + 7, c), (f - 7, c)], 14, "black", 0.8)
        p.tube([(f - 8, r + 3), (f + 8, r + 3)], "black", u=c, n=10, bevel=0.7)
        p.pin(f, 0, 4.6, 12.6, 17, "steel", 6, 0.6)
    big = {"hunting": 8.6, "long": 13.0, "combat": 10.5}[kind]
    tall = {"hunting": 8, "long": 20, "combat": 13}[kind]
    p.post(-2, 0, c + r - 2, c + r + tall, big, "black", 10)
    p.pin(-2, c, big, -r - tall, -r + 2, "black", 10, 0.6)
    if kind == "long":
        p.pin(-2, c, big, r - 2, r + 14, "black", 10, 0.6)
    ey = stops[0][0]
    p.tube([(ey + 24, stops[2][1] + 1.6), (ey + 36, stops[2][1] + 1.6)], "rubber", u=c, n=12, bevel=0.5)          # turns the power
    p.tube([(ey - 0.4, eye), (ey + 0.1, eye)], "dark", u=c, n=12)
    p.tube([(ey - 0.7, eye - 2), (ey - 0.4, eye - 2)], "lens", u=c, n=12)
    fr = stops[-1][0]
    p.tube([(fr, bell), (fr + 0.4, bell)], "dark", u=c, n=12)
    p.tube([(fr + 0.4, bell - 1), (fr + 0.8, bell - 1)], "lens", u=c, n=12)
    return p


# ---------------------------------------------------------------- under and beside the fore-end (zero on the rail, hanging down)

def fore_vertical():
    p = Part().box(-20, 20, -14, 14, -4, 5, "polymer", 1.0)
    p.rings([[(x, y, u) for x, y in _oval(r * 1.06, r, 10)] for u, r in ((-3, 13), (-9, 15), (-24, 13.6), (-60, 14.2), (-84, 15.6), (-88, 14))], "polymer", 0.8)
    for u in (-30, -42, -54, -66):
        p.rings([[(x, y, u + d) for x, y in _oval(15.7, 14.9, 10)] for d in (-2, 2)], "rubber")
    return p


def fore_angled():
    p = Part().box(-48, 44, -13, 13, -4, 5, "polymer", 1.0)
    p.loaf([(-52, -3), (46, -3), (48, -8), (30, -16), (-6, -33), (-22, -37), (-32, -34), (-40, -16)], 27, "polymer", 0.5, 3.6, bevel=0.6)
    return p


def rail_light(laser=False):
    """Hangs on a side rail: its zero on the rail, away from the gun is +l."""
    p = Part().box(-18, 18, -4, 7, -11, 11, "polymer", 0.9)
    if laser:
        p.plate([(-34, -13), (38, -13), (38, 13), (-34, 13)], 6, 25, "polymer", 1.4)
        p.tube([(38, 4.6), (39.4, 4.4)], "steel", u=4, l=15, n=8)
        p.tube([(39.4, 2.2), (39.8, 2.0)], "tritium", u=4, l=15, n=8)
        p.box(-36, -33, 10, 20, -6, 6, "rubber", 0.6)
        return p
    p.tube([(-52, 11), (-49, 12), (28, 12), (40, 16.6), (62, 16.6), (64, 15.4)], "black", l=18, n=12, bevel=0.6)
    p.tube([(-59, 9), (-52, 9)], "rubber", l=18, n=10, bevel=0.6)
    p.tube([(64, 13.8), (64.4, 13.6)], "bulb", l=18, n=12)
    p.tube([(64.4, 5.4), (64.8, 5.0)], "white", l=18, n=8)
    return p


# ---------------------------------------------------------------- on the muzzle (zero at the muzzle)

def flash_hider(r=11.0, long=38.0, bore=4.0):
    cuts = []
    p = Part().tube([(-16, r * 0.9), (-6, r), (long - 16, r)], "soft", n=10, bevel=0.6)
    for a in range(6):
        t = np.radians(36 * a - 0)
        l, u = np.cos(t) * (r * 0.956), np.sin(t) * (r * 0.956)
        q = Part().box(0, long - 20, -1.6, 1.6, -0.3, 0.3, "dark")
        from mathutils import Matrix
        q.bm.transform(Matrix.Translation((0, l, u)) @ Matrix.Rotation(t - np.pi / 2, 4, "X"))
        p.add(q)
    p.pit(long - 16, 0, 0, bore + 1.4, r, 5, 10, 18)
    return p


def brake(r=12.0, long=54.0, bore=4.0):
    """Blows the gas to the sides, against the kick."""
    cuts = [Part().box(4 + 12 * k, 11 + 12 * k, -30, 30, -r * 0.45, r * 0.45, "dark") for k in range(3)]
    p = Part().tube([(-16, r * 0.86), (-10, r), (long - 16, r)], "soft", n=10, bevel=0.5, cuts=cuts)
    p.pit(long - 16, 0, 0, bore + 1.2, r, 5, 10, 18)
    return p


# ---------------------------------------------------------------- Ruger 10/22

R22_BARRELS = {"sporter": 622.0, "threaded": 562.0, "bull": 660.0}


def r22_receiver():
    port = Part().box(86, 133, -40, -6, 0, 12, "dark")
    p = Part().bar([(14.4, -22), (14.4, 12), (9.5, 19), (-9.5, 19), (-14.4, 12), (-14.4, -22)], 0, 165, "black", 1.0, [port])
    # The house of the trigger, with its guard.
    p.slab([(-14, -20), (78, -20), (78, -43), (-8, -43), (-14, -36)], 16, "polymer", 1.0)
    p.hoop([(-8, -38), (-12, -50), (-6, -64), (4, -68.5), (60, -68.5), (70, -62), (76, -40)], [(0, -40), (-4.5, -50), (0, -60.5), (7, -64.2), (57, -64.2), (65, -59), (69, -40)], -6, 6, "polymer", 0.7)
    p.pin(74, -38, 3.2, -10.6, 10.6, "steel", 8, 0.4)
    p.slab([(66, -44), (78, -44), (80, -52), (72, -53)], 9, "polymer", 0.6)       # lets the magazine go
    for f, u in ((20, 12), (140, 12), (12, -14), (70, -14)):
        p.pin(f, u if u < 0 else 8, 1.8, -14.8, 14.8, "steel", 6)
    return p


def r22_rail():
    return Part().bar([(9.5, 18), (10, 22), (-10, 22), (-9.5, 18)], 4, 160, "black", 0.4).rail(5, 159, 27.5)


def r22_bolt():
    p = Part().box(88, 131, -12.6, -5, 0.6, 11.4, "bright", 0.6)
    p.plate([(121, 2.4), (129, 2.4), (131, 7.6), (123, 7.6)], -36, -12, "steel", 0.8)
    return p


def r22_barrel(kind):
    end = R22_BARRELS[kind]
    p = Part()
    if kind == "bull":
        p.tube([(163, 11.7), (end, 11.7)], "soft", n=12, bevel=0.8)
    else:
        p.tube([(163, 11.7), (200, 11.4), (330, 9.2), (end - (18 if kind == "threaded" else 0), 7.9)] + ([(end - 18, 6.3), (end, 6.3)] if kind == "threaded" else []), "steel", n=10)
    p.pit(end, 0, 0, 2.9, 6.0, 5, 8)
    return p, end


def r22_sights(kind="sporter"):
    """A gold bead in front, a folding leaf at the back."""
    p = Part()
    end = R22_BARRELS[kind]
    r = 11.7 if kind == "bull" else 8.2
    p.slab([(end - 34, r - 1), (end - 12, r - 1), (end - 16, r + 5), (end - 22, r + 13), (end - 27, r + 13)], 5, "steel", 0.4)
    top = r + 14.6
    p.box(end - 27.4, end - 21, -1.3, 1.3, r + 12.4, top, "brass")
    v = Part().rings([[(f, l, u) for l, u in ((0, top - 2.6), (4.6, top + 6), (-4.6, top + 6))] for f in (180, 260)], "dark")
    p.box(206, 232, -6, 6, 10, 13.4, "steel", 0.5)
    p.box(214, 217, -9, 9, 12.6, top + 1.0, "steel", 0.3)
    p.box(213.6, 217.4, -1.6, 1.6, top - 2.2, top + 1.4, "dark")
    return p


def r22_stock(kind):
    """birch: the carbine stock with a barrel band. synthetic: the same in black. folding: with a grip and a tube to fold."""
    p = Part()
    look = "birch" if kind == "birch" else "polymer"
    top = -3.0
    if kind == "folding":
        p.slab([(400, -4), (402, -26), (394, -34), (170, -40), (150, -45), (122, -46), (122, -40), (-12, -38), (-32, -30), (-32, -2), (-10, top), (-6, top)], 42, look, 3.0)
        p.loaf([(-2, -30), (4, -44), (-2, -62), (-12, -96), (-18, -108), (-28, -112), (-52, -108), (-54, -100), (-42, -66), (-38, -44), (-44, -32)], 30, "polymer", 0.42, 5.0, bevel=0.6)
        p.slab([(-28, 0), (-50, 0), (-54, -28), (-28, -30)], 34, "steel", 1.4)
        p.tube([(-250, 9), (-48, 9)], "steel", u=-10, n=8, bevel=0.5)
        p.slab([(-268, 6), (-248, 6), (-244, -20), (-252, -112), (-262, -118), (-270, -112)], 30, "rubber", 2.4)
        p.slab([(-250, -96), (-250, -86), (-54, -20), (-50, -28)], 9, "steel", 0.8)
        for side in (1, -1):
            for f in range(5):
                p.plate([(210 + f * 34, -12), (232 + f * 34, -12), (228 + f * 34, -24), (206 + f * 34, -24)], side * 20.6, side * 21.3, "dark")
        return p, None
    # The fore-end and the butt are one piece; drawn as a side outline that is rounder at the rim.
    out = [(396, -5), (398, -20), (388, -29), (300, -35), (190, -42), (146, -45), (122, -45.5), (122, -43), (-16, -43), (-26, -46), (-40, -49), (-62, -53), (-86, -62), (-120, -76), (-300, -141), (-309, -139),
           (-303, -80), (-303, -22), (-309, -17), (-240, -11), (-130, -7), (-92, -7), (-62, -16), (-42, -15), (-22, -4), (60, -4)]
    p.loaf(out, 41, look, 0.5, 5.5, bevel=0.8)
    p.slab([(-298, -16), (-298, -139), (-310, -141), (-314, -80), (-314, -16)], 33, "rubber" if kind != "birch" else "polymer", 1.6)
    if kind == "birch":                  # the band around barrel and stock
        p.hoop(_oval(21.6, 23, 14, -14), _oval(19.6, 21, 14, -14), 380, 393, "steel", 0.4, "f")
    else:
        for side in (1, -1):
            p.plate([(200, -14), (370, -11), (370, -24), (200, -29)], side * 20.0, side * 20.7, "rubber", 0.5)
            p.plate([(-22, -14), (-42, -22), (-74, -26), (-88, -48), (-50, -42), (-22, -38)], side * 20.0, side * 20.7, "rubber", 0.5)
    return p, None


def r22_trigger(race=False):
    if race:
        return Part().slab([(34, -42), (42, -42), (42.6, -61), (37, -62)], 7.4, "red", 0.7)
    return Part().slab([(31, -42), (43, -42), (43, -47), (39.6, -53), (42, -60.4), (39, -61.8), (34.6, -55), (33, -48)], 6.6, "polymer", 0.7)


def r22_mag(kind):
    p = Part()
    if kind == "10":                     # the round-bellied one, flush with the stock
        p.slab([(82, -8), (119, -8), (119, -46), (115, -50), (86, -50), (82, -46)], 24, "polymer", 1.6)
        p.pin(100, -28, 9, -12.6, 12.6, "steel", 8)
    else:
        rows = []
        for s in np.linspace(0, 1, 7):
            u = -8 - 152 * s
            f = 119 + 30 * max(s - 0.25, 0) ** 1.6
            a = 0.30 * max(s - 0.25, 0)
            rows.append([(f + x * np.cos(a), l, u - x * np.sin(a)) for x, l in ((-36, -12), (0, -12), (0, 12), (-36, 12))])
        p.rings(rows, "polymer", 1.2)
        f, u = rows[-1][1][0], rows[-1][1][2]
        p.slab([(f - 40, u + 10), (f + 3, u + 2), (f + 3, u - 6), (f - 41, u + 3)], 28, "polymer", 1.2)
    q = Part().tube([(88, 2.9), (104, 2.9)], "brass", n=6).tube([(104, 2.7), (110, 2.2), (113, 1.0)], "copper", n=6)
    p.add(q.moved(u=-6))
    return p


# ---------------------------------------------------------------- Remington 700 in .308

R700_FACE = 146.0
R700_BARRELS = {"sporter": 559.0, "heavy": 610.0, "threaded": 508.0}


def r700_receiver():
    port = Part().box(66, 142, -30, 1.5, 0.5, 30, "dark")
    p = Part().tube([(0, 17.2), (168, 17.2)], "steel", n=14, bevel=0.6, cuts=[port])
    p.box(68, 140, -8.6, 8.6, -14, 1.4, "dark")                                  # down into the magazine
    p.slab([(2, 6), (-10, 8), (-52, -2), (-54, -8), (0, -14)], 18, "steel", 1.6)  # the tang
    p.box(166, 173, -15, 15, -24, 0, "steel", 0.8)                               # the lug against the kick
    p.box(-14, -3, -14.5, -9.5, -2, 9, "steel", 0.8)                              # the safety
    # The iron underneath: guard and floor.
    p.hoop([(-24, -42), (-20, -58), (-8, -68.5), (42, -68.5), (54, -60), (60, -42)], [(-15, -42), (-13, -56), (-5, -64.4), (39, -64.4), (48, -57), (52, -42)], -6.5, 6.5, "steel", 0.7)
    p.slab([(-40, -40), (62, -40), (62, -46.5), (-26, -46)], 15, "steel", 1.0)
    return p


def r700_floor():
    return Part().slab([(60, -38), (158, -38), (156, -46.5), (62, -47.5)], 23, "steel", 1.2)


def r700_bolt(knob="factory"):
    p = Part().tube([(-24, 8.0), (-20, 10.6), (4, 10.8), (4.5, 8.9), (142, 8.9)], "bright", n=10, bevel=0.4)
    p.box(-14, 2, -14, 0, -6, 4, "steel", 1.0)
    # The handle goes out to the right and down.
    line = [(-6, -11, -3), (-9, -28, -9), (-14, -44, -17), (-19, -56, -24)]
    from mathutils import Vector
    rows = []
    for k, (f, l, u) in enumerate(line):
        r = (6.4, 5.0, 4.4, 4.4)[k]
        rows.append([(f + r * np.cos(t), l - 0.30 * r * np.sin(t), u + 0.95 * r * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 8, endpoint=False)])
    p.rings(rows, "steel", 0.0)
    c = Vector(line[-1])
    way = (Vector(line[-1]) - Vector(line[-2])).normalized()
    a, b = way.orthogonal().normalized(), way.cross(way.orthogonal()).normalized()
    ball = ((-3, 5), (2, 9.6), (9, 11), (16, 9.4), (20, 5)) if knob == "factory" else ((-4, 6), (2, 9), (22, 11.6), (30, 11.6), (34, 8))
    p.rings([[tuple(c + way * d + (a * np.cos(t) + b * np.sin(t)) * r) for t in np.linspace(0, 2 * np.pi, 10, endpoint=False)] for d, r in ball], "steel" if knob == "factory" else "polymer", 0.4)
    return p


def r700_barrel(kind):
    end = R700_FACE + R700_BARRELS[kind]
    p = Part()
    if kind == "sporter":
        p.tube([(166, 15.4), (212, 15.0), (272, 10.6), (end, 8.4)], "steel", n=12, bevel=0.4)
    else:
        p.tube([(166, 15.4), (232, 15.4), (300, 13.6), (end - (20 if kind == "threaded" else 0), 11.2)] + ([(end - 20, 7.9), (end, 7.9)] if kind == "threaded" else []), "soft", n=12, bevel=0.4)
    p.pit(end, 0, 0, 3.9, 7.4, 5, 10)
    return p, end


def r700_sights(kind="sporter"):
    end = R700_FACE + R700_BARRELS[kind]
    r = 8.4 if kind == "sporter" else 11.2
    p = Part()
    p.slab([(end - 74, r - 1.5), (end - 14, r - 1.5), (end - 18, r + 4), (end - 26, r + 12), (end - 34, r + 12)], 6, "steel", 0.4)
    top = r + 13.6
    p.box(end - 34.4, end - 27, -1.3, 1.3, r + 11, top, "brass")
    p.slab([(236, 9), (292, 9), (288, 15), (240, 19)], 9, "steel", 0.6)
    p.box(240, 243, -8, 8, 17, top + 1.0, "steel", 0.3)
    p.box(239.6, 243.4, -1.6, 1.6, top - 2.4, top + 1.4, "dark")
    return p


def r700_rail():
    p = Part()
    p.bar([(9.5, 10), (10, 21), (-10, 21), (-9.5, 10)], 2, 62, "black", 0.4).bar([(9.5, 10), (10, 21), (-10, 21), (-9.5, 10)], 143, 170, "black", 0.4)
    p.bar([(9.5, 19.6), (10.4, 22), (-10.4, 22), (-9.5, 19.6)], 2, 170, "black", 0.3)
    p.rail(3, 169, 26.0)
    return p


def r700_stock(kind):
    """walnut: with a raised cheek. synthetic. chassis: aluminum, a grip like the M16's, adjustable."""
    p = Part()
    if kind == "chassis":
        p.slab([(430, -8), (432, -30), (420, -40), (170, -46), (160, -50), (62, -50), (58, -42), (-40, -42), (-60, -32), (-60, -8), (-40, -4), (0, -6)], 44, "black", 3.4)
        for side in (1, -1):
            for k in range(6):
                p.plate(rounded(24, 8, 3, 214 + k * 36, -24), side * 21.6, side * 22.2, "dark")
        p.loaf([(-10, -38), (-10, -56), (-18, -78), (-26, -112), (-34, -118), (-62, -116), (-64, -108), (-54, -76), (-50, -52), (-56, -40)], 31, "polymer", 0.42, 5.0, bevel=0.6)
        p.slab([(-56, -4), (-124, -4), (-124, -28), (-56, -34)], 30, "black", 2.0)
        p.tube([(-312, 8.5), (-120, 8.5)], "steel", u=-15, n=8)
        p.slab([(-146, 2), (-292, 2), (-292, 14), (-286, 19), (-152, 19), (-146, 14)], 36, "rubber", 2.4)       # the cheek
        p.slab([(-124, -22), (-140, -22), (-300, -92), (-300, -108), (-282, -108), (-124, -36)], 18, "black", 1.4)
        p.slab([(-304, 4), (-304, -118), (-326, -120), (-330, -60), (-326, 6)], 38, "rubber", 2.4)
        p.slab([(-306, 2), (-306, -114), (-292, -114), (-292, 2)], 26, "black", 1.0)
        return p
    look = "birch" if kind == "walnut" else "polymer"
    cheek = 3 if kind == "walnut" else -4
    out = [(452, -8), (456, -18), (448, -28), (430, -34), (300, -38), (190, -43), (160, -45), (60, -45), (-30, -44), (-44, -46), (-66, -58), (-86, -68), (-98, -68), (-110, -62), (-130, -66), (-316, -130), (-324, -128),
           (-318, -70), (-318, -18), (-324, -12), (-250, cheek - 4), (-150, cheek), (-118, cheek - 4), (-92, -16), (-66, -18), (-46, -8), (0, -4), (165, -4)]
    p.loaf(out, 44, look, 0.52, 6.0, bevel=0.8)
    p.slab([(-314, -13), (-314, -128), (-334, -131), (-340, -70), (-338, -12)], 36, "rubber", 2.0)
    for side in (1, -1):                 # checkering
        grip = "rubber"
        p.plate([(-48, -20), (-70, -26), (-84, -32), (-98, -58), (-82, -60), (-58, -48), (-44, -40)], side * 21.4, side * 22.15, "birch" if kind == "walnut" else grip, 0.4)
        p.plate([(200, -14), (400, -12), (386, -27), (214, -32)], side * 21.4, side * 22.15, "birch" if kind == "walnut" else grip, 0.4)
    if kind == "walnut":
        p.slab([(450, -7), (457, -18), (449, -29), (431, -35), (424, -35), (434, -8)], 40, "polymer", 3.0)       # a dark tip
    return p


def r700_trigger(race=False):
    if race:
        return Part().slab([(12, -42), (20, -42), (20.6, -61), (15, -62)], 8, "red", 0.7)
    return Part().slab([(9, -42), (20, -42), (20, -47), (16.4, -53), (19, -61), (16, -62), (12, -55), (10.6, -48)], 7.4, "steel", 0.7)


def r700_mag(kind):
    """A box from below, 5 or 10 rounds."""
    low = {"5": -82.0, "10": -128.0}[kind]
    p = Part().slab([(64, -14), (146, -14), (148, low + 2), (66, low - 3)], 25, "gray", 1.2)
    p.slab([(60, low + 1), (152, low + 5), (152, low - 1), (60, low - 6)], 28, "polymer", 1.2)
    q = round308().moved(f=105, u=-10)
    return p.add(q)


def round308():
    p = Part().tube([(-35, 6.0), (-34, 6.0)], "brass", n=8).tube([(-34, 5.2), (-33, 5.2)], "brass", n=8)
    p.tube([(-33, 6.0), (6, 5.8), (10, 4.3), (16, 4.3)], "brass", n=8)
    return p.tube([(16, 3.9), (26, 3.2), (35, 0.9)], "copper", n=8)


# ---------------------------------------------------------------- Remington 870

R870_FACE = 180.0
R870_BARRELS = {"14": 356.0, "18": 470.0, "26": 660.0, "28": 711.0}
R870_TUBE = -30.0               # the axis of the magazine under the barrel


def r870_receiver():
    port = Part().box(108, 182, -40, -5, -11, 9.5, "dark")
    load = Part().box(96, 190, -13, 13, -60, -36, "dark")
    p = Part().slab([(0, 8), (6, 19), (212, 19), (216, 15), (216, -40), (212, -45), (92, -45), (18, -45), (4, -36), (0, -20)], 32, "steel", 2.4, [port, load])
    p.box(98, 188, -12.4, 12.4, -38, -37.6, "dark")
    p.plate([(100, -40), (186, -40), (178, -44), (104, -44)], -11, 11, "bright", 0.4)         # what lifts the shell
    # The trigger plate and guard.
    p.slab([(8, -42), (98, -42), (98, -49), (14, -49)], 20, "polymer", 1.0)
    p.hoop([(16, -46), (12, -62), (18, -76), (30, -80.5), (76, -80.5), (88, -72), (94, -46)], [(24, -48), (20.6, -62), (25, -73), (33, -76.4), (73, -76.4), (82, -70), (86, -48)], -7, 7, "polymer", 0.8)
    p.pin(82, -47, 3.8, -13, 13, "steel", 8, 0.5)
    for f in (30, 88):
        p.pin(f, -34, 2.6, -16.5, 16.5, "steel", 6)
    return p


def r870_bolt():
    return Part().box(110, 180, -14.6, -4, -10, 8.6, "bright", 1.0).box(150, 176, -15, -14, -3, 1, "steel")


def r870_barrel(kind):
    end = R870_FACE + R870_BARRELS[kind]
    p = Part().tube([(214, 14.4), (250, 12.6), (300, 11.4), (end, 10.8)], "steel", n=12, bevel=0.5)
    p.pit(end, 0, 0, 9.0, 10.6, 6, 12)
    p.hoop(_oval(14.6, 14.6, 12, R870_TUBE), _oval(12.6, 12.6, 12, R870_TUBE), 446, 462, "steel", 0.4, "f")      # the ring that holds it on the tube
    p.box(447, 461, -6, 6, -20, -9, "steel", 0.8)
    rib = kind in ("26", "28")
    if rib:
        p.box(216, end - 1, -4, 4, 16.6, 19, "steel", 0.3)
        for f in np.arange(236, end - 10, 44):
            p.box(f, f + 9, -2.6, 2.6, 9, 17, "steel")
    top = 19.0 if rib else 10.4
    p.tube([(end - 12, 1.7), (end - 7, 1.7)], "brass", u=top + 1.4, n=8)
    p.box(end - 12, end - 7, -1.2, 1.2, top - 0.6, top + 1, "steel")
    return p, end


def r870_tube(kind):
    """The magazine under the barrel: 4 rounds, or longer by two or four."""
    end = {"4": 464.0, "6": 574.0, "8": 690.0}[kind]
    p = Part().tube([(214, 12.2), (462, 12.2)], "steel", u=R870_TUBE, n=12)
    if kind == "4":
        p.tube([(462, 13.6), (480, 13.6), (486, 9)], "steel", u=R870_TUBE, n=12, bevel=0.6)
    else:
        p.tube([(462, 14), (476, 14), (478, 12.6), (end, 12.6), (end + 5, 10)], "steel", u=R870_TUBE, n=12, bevel=0.5)
        p.hoop(_oval(15, 15, 12, R870_TUBE), _oval(12.6, 12.6, 12, R870_TUBE), end - 44, end - 26, "black", 0.4, "f")
        p.hoop(_oval(14, 14, 12, 0), _oval(10.8, 10.8, 12, 0), end - 44, end - 26, "black", 0.4, "f")
        p.box(end - 44, end - 26, -5, 5, -18, -12, "black")
    return p


def r870_pump(kind):
    p = Part()
    for l in (-1, 1):                    # its two bars run into the receiver
        p.box(150, 262, l * 11.4 - 1.2, l * 11.4 + 1.2, -26, -20, "steel")
    if kind == "rail":
        p.bar(rounded(46, 44, 9, 0, R870_TUBE), 256, 424, "black", 1.4)
        p.rail(262, 418, 27.0, side=180, axis=R870_TUBE)
        for side in (90, 270):
            p.rail(262, 418, 27.0, side=side, axis=R870_TUBE)
        return p, (380.0, R870_TUBE - 27.0, 27.0)
    look = "birch" if kind == "walnut" else "polymer"
    n = 14
    p.rings([[(f, l, u) for l, u in _oval(a, b, n, R870_TUBE - 1.5)] for f, a, b in ((250, 19, 18), (258, 21.5, 20.5), (412, 20.5, 19.5), (422, 17.5, 16.5))], look, 1.0)
    for f in range(272, 404, 11):        # ribs around it
        p.rings([[(f + d, l, u) for l, u in _oval(22.0 - 0.008 * (f - 260), 21.0 - 0.008 * (f - 260), n, R870_TUBE - 1.5)] for d in (-2.6, 2.6)], look, 0.0)
    return p, None


def r870_stock(kind):
    p = Part()
    if kind == "grip":                   # nothing but a grip
        p.loaf([(4, 4), (4, -44), (-6, -56), (-16, -80), (-26, -112), (-36, -118), (-64, -114), (-66, -106), (-52, -74), (-46, -48), (-36, -14), (-22, 2)], 33, "polymer", 0.42, 5.0, bevel=0.8)
        return p
    if kind == "tactical":               # grip and a stock to slide
        p.loaf([(3, 4), (3, -44), (-6, -56), (-16, -80), (-26, -112), (-36, -118), (-64, -114), (-66, -106), (-52, -74), (-46, -50), (-54, -34), (-54, 2)], 33, "polymer", 0.42, 5.0, bevel=0.8)
        q = ar_stock("wide")
        return p.add(q.moved(f=-46, u=-14))
    look = "birch" if kind == "walnut" else "polymer"
    out = [(3, 6), (3, -44), (-14, -46), (-34, -54), (-56, -72), (-76, -84), (-92, -84), (-104, -74), (-130, -80), (-296, -150), (-305, -148), (-299, -90), (-299, -44), (-305, -37), (-220, -27), (-110, -18), (-84, -24), (-56, -22), (-30, -6)]
    p.loaf(out, 42, look, 0.5, 6.0, bevel=0.8)
    p.slab([(-295, -38), (-295, -148), (-314, -151), (-320, -92), (-318, -38)], 36, "rubber", 2.0)
    for side in (1, -1):
        p.plate([(-32, -16), (-58, -30), (-78, -42), (-92, -72), (-76, -76), (-50, -58), (-28, -44)], side * 20.4, side * 21.15, look if kind == "walnut" else "rubber", 0.4)
    return p


def r870_trigger(race=False):
    if race:
        return Part().slab([(48, -46), (56, -46), (56.6, -70), (51, -71)], 8, "red", 0.7)
    return Part().slab([(46, -46), (57, -46), (57, -52), (53, -60), (56, -69), (53, -70.4), (48.6, -62), (47, -54)], 7.4, "steel", 0.7)


def r870_ghost():
    """A ring at the back and a post in front of a rail on the receiver."""
    p = Part()
    p.box(20, 60, -9, 9, 18, 23, "black", 0.8)
    p.both(26, 36, 9.4, 12, 20, 44, "black", 0.8)
    p.hoop([(9 * np.cos(a), 34 + 9 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)], [(6 * np.cos(a), 34 + 6 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)], 29, 32, "steel", 0, "f")
    p.box(28, 33, -3, 3, 22, 27, "steel")
    return p


def r870_post(kind):
    end = R870_FACE + R870_BARRELS[kind]
    base = 18.0 if kind in ("26", "28") else 9.6
    p = Part().slab([(end - 40, base), (end - 4, base), (end - 10, base + 5), (end - 16, 33.6), (end - 20, 33.6)], 5.5, "steel", 0.4)
    return p.box(end - 20.6, end - 16, -1.3, 1.3, 30.4, 34.4, "fiber")


def r870_rail():
    return Part().bar([(9.5, 17), (10.4, 22), (-10.4, 22), (-9.5, 17)], 14, 204, "black", 0.4).rail(15, 203, 27.0)


def r870_saddle():
    """Six shells on its left side."""
    p = Part().plate([(40, 12), (196, 12), (196, -28), (40, -28)], 15.6, 18.6, "black", 0.8)
    for k in range(6):
        f = 54 + k * 25.6
        p.post(f, 27, -40, -31, 10.6, "brass", 8).post(f, 27, -31, 18, 10.0, "red", 8)
    p.plate([(42, 4), (194, 4), (194, -14), (42, -14)], 25, 28, "rubber", 0.6)
    return p


def shell(empty=False):
    """A 12 gauge shell, 70 mm. The empty one is open at its front."""
    p = Part().tube([(-35, 11.1), (-33.4, 11.1)], "brass", n=10).tube([(-33.4, 10.2), (-19, 10.2)], "brass", n=10)
    p.tube([(-19, 10.0), (24 if not empty else 34, 10.0)], "red", n=10)
    if empty:
        p.pit(34, 0, 0, 9, 10, 5, 10)
    return p
