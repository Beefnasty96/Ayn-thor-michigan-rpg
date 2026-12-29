"""The Ruger 10/22, the Remington 700 and the Remington 870, from the makers' published sizes. f is 0 at the back of the
receiver and u is 0 in the middle of the bore. A stock comes with what the game needs to know about it: where the shoulder
is ("butt"), where the web of the hand is if it has a grip of its own ("hand"), where a bipod hangs ("bipod")."""
import numpy as np

import ar
import borrowed
from kit import Part, bend, oval, rounded


def _grip(p, f, u, look="polymer", w=31.0):
    """A grip like a pistol's that hangs from (f, u), the corner behind the trigger guard. Returns where the hand's web is."""
    p.loaf([(f + 2, u + 6), (f + 2, u - 6), (f - 5, u - 28), (f - 14, u - 62), (f - 21, u - 78), (f - 49, u - 74), (f - 51, u - 66), (f - 42, u - 34), (f - 39, u - 10), (f - 44, u + 2), (f - 40, u + 8)], w, look, 0.42, 5.0, bevel=0.6)
    p.sides([(f - 8, u - 24), (f - 18, u - 64), (f - 42, u - 62), (f - 34, u - 26)], w / 2, 0.4, "rubber", 0.3, sink=0.25)
    return (f - 33.0, u - 8.0)


def _stick(p, top, deep, w, line, look, lips=True):
    """A box magazine under `top` (f, u), with its floor."""
    h = deep / 2
    p.sweep(line, top, [(-h, -w / 2 + 1.2), (-h + 1.2, -w / 2), (h - 1.2, -w / 2), (h, -w / 2 + 1.2), (h, w / 2 - 1.2), (h - 1.2, w / 2), (-h + 1.2, w / 2), (-h, w / 2 - 1.2)], look, 0.5)
    ar._foot(p, line, top, deep, w, look, 4.0, 1.6)
    return p


def _stud(p, f, u):
    """Where a sling or a bipod hangs."""
    p.post(f, 0, u - 6, u + 1, 2.6, "steel", 6)
    return p.pin(f, u - 6, 3.0, -1.6, 1.6, "steel", 6)


# ---------------------------------------------------------------- Ruger 10/22

R22_BARRELS = {"sporter": 622.0, "threaded": 562.0, "bull": 660.0}
R22_TOP = 19.4
R22_LOW = -47.0                 # the bottom of the stock under the action


def r22_receiver():
    sec = [(15.4, -22), (15.4, 11), (13.0, 16.2), (7.5, R22_TOP), (-7.5, R22_TOP), (-13.0, 16.2), (-15.4, 11), (-15.4, -22)]
    back = [(l * 0.84, u if u < 0 else u * 0.62) for l, u in sec]
    port = Part().box(86, 134, -40, -6, -0.5, 11.5, "dark")
    p = Part().rings([[(-4, l, u) for l, u in back], [(9, l, u) for l, u in sec], [(165, l, u) for l, u in sec]], "black", 1.0, [port])
    for f in (22, 50, 112, 148):         # where a scope's base is screwed on
        p.post(f, 0, R22_TOP - 0.4, R22_TOP + 0.25, 1.9, "dark", 6)
    # The house of the trigger with its guard, the latch of the magazine in front of it and the safety across it.
    p.slab([(-12, -20), (80, -20), (80, -46), (-6, -46), (-12, -38)], 17, "polymer", 1.0)
    p.hoop([(-6, -42), (-10, -52), (-5, -64), (5, -69), (56, -69), (68, -62), (76, -44)], [(2, -44), (-2.5, -52), (1.5, -60.5), (8, -64.6), (54, -64.6), (62, -59.5), (68, -44)], -6.2, 6.2, "polymer", 0.7)
    p.slab([(70, -47.5), (81, -47.5), (84, -58), (75, -60)], 9, "polymer", 0.6)
    p.pin(63, -52, 2.8, -9.5, 9.5, "steel", 8, 0.4)
    return p


def r22_rail():
    return Part().bar([(7.5, R22_TOP - 1), (10, 22), (-10, 22), (-7.5, R22_TOP - 1)], 4, 160, "black", 0.4).rail(5, 159, 27.5)


def r22_bolt():
    p = Part().box(88, 132, -13.4, -5, 0.2, 10.8, "bright", 0.6)
    p.box(92, 110, -13.7, -13.2, 6.6, 9.0, "steel")                        # the extractor
    p.rod((126, -12, 4.6), (126, -29, 4.6), 3.3, "steel", 8).rod((126, -27, 4.6), (126, -33, 4.6), 4.6, "steel", 8, bevel=0.6)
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


def r22_sights(kind="sporter", style=""):
    """"": a gold bead in front and a folding leaf on the barrel. fiber: bright rods instead. peep: a post between ears in
    front and a ring at the back of the receiver. Returns the part and the line over it (rear sight, height)."""
    p = Part()
    end = R22_BARRELS[kind]
    r = 11.7 if kind == "bull" else 8.2
    top = r + 14.6
    if style == "peep":
        top = R22_TOP + 13.0
        p.hoop(oval(r + 2.6, r + 2.6, 10), oval(r - 0.3, r - 0.3, 10), end - 30, end - 12, "steel", 0.4, "f")
        p.box(end - 28, end - 14, -8, 8, r + 1, r + 4.4, "steel", 0.6)
        p.box(end - 22.5, end - 19.5, -1.1, 1.1, r + 4, top, "steel")
        for side in (1, -1):
            p.plate([(end - 27, r + 4), (end - 15, r + 4), (end - 17, top + 3.4), (end - 25, top + 3.4)], side * 6.2, side * 8.0, "steel", 0.4)
        p.box(6, 34, -8.6, 8.6, R22_TOP - 0.5, R22_TOP + 4.2, "steel", 0.8)
        p.both(12, 26, 6.0, 8.6, R22_TOP + 3, top + 5.6, "steel", 0.6)
        p.hoop(oval(5.4, 5.4, 10, top), oval(2.0, 2.0, 10, top), 17.5, 20.5, "steel", 0, "f")
        p.pin(19, top - 1, 3.6, -12.6, -8.4, "steel", 8, 0.5)             # the knob that moves it sideways
        return p, (19.0, top)
    p.slab([(end - 36, r - 1), (end - 10, r - 1), (end - 15, r + 5), (end - 21, r + 12.6), (end - 28, r + 12.6)], 5.4, "steel", 0.4)
    if kind != "bull":                   # the band the ramp sits on
        p.hoop(oval(r + 1.3, r + 1.3, 10), oval(r - 0.4, r - 0.4, 10), end - 36, end - 10, "steel", 0.3, "f")
    p.box(206, 233, -6.2, 6.2, 9.6, 13.6, "steel", 0.5)
    if style == "fiber":
        p.rod((end - 28.2, 0, top - 1.2), (end - 20.5, 0, top - 1.2), 1.25, "fiber", 6)
        p.box(214, 217.2, -9.4, 9.4, 12.6, top + 0.9, "steel", 0.3)
        p.box(213.6, 217.6, -1.9, 1.9, top - 2.6, top + 1.4, "dark")
        for side in (1, -1):
            p.rod((213.7, side * 4.6, top - 1.2), (217.4, side * 4.6, top - 1.2), 1.15, "tritium", 6)
        return p, (215.0, top)
    p.box(end - 28.4, end - 21, -1.3, 1.3, r + 12.2, top, "brass")
    p.box(214, 217, -9, 9, 12.6, top + 1.0, "steel", 0.3)
    p.box(213.6, 217.4, -1.6, 1.6, top - 2.2, top + 1.4, "dark")
    p.slab([(217, 13), (228, 13), (217, top - 3)], 7, "steel", 0.3)       # the leaf folds down forward
    return p, (215.0, top)


def r22_stock(kind):
    """birch: the carbine's, with its curved butt plate and the band around the barrel. synthetic: the same in black.
    target: a high comb, a grip like a pistol's and a wide, flat fore-end. folding: a grip and a tube that folds."""
    p = Part()
    if kind == "folding":
        p.slab([(400, -4), (402, -26), (394, -34), (170, -40), (150, -45), (122, R22_LOW), (-12, R22_LOW), (-32, -34), (-32, -2), (-10, -3), (-6, -3)], 42, "polymer", 3.0)
        hand = _grip(p, -2, -40)
        p.slab([(-28, 0), (-50, 0), (-54, -28), (-28, -30)], 34, "steel", 1.4)
        p.tube([(-250, 9), (-48, 9)], "steel", u=-10, n=8, bevel=0.5)
        p.slab([(-268, 6), (-248, 6), (-244, -20), (-252, -112), (-262, -118), (-270, -112)], 30, "rubber", 2.4)
        p.slab([(-250, -96), (-250, -86), (-54, -20), (-50, -28)], 9, "steel", 0.8)
        for side in (1, -1):
            for f in range(5):
                p.plate([(210 + f * 34, -12), (232 + f * 34, -12), (228 + f * 34, -24), (206 + f * 34, -24)], side * 20.6, side * 21.3, "dark")
        return p, {"butt": (-268, -50), "hand": hand, "hold": (260, -39)}
    if kind == "target":
        out = [(424, -6), (426, -32), (416, -42), (170, -47), (122, R22_LOW - 1), (-4, R22_LOW - 1), (-12, -66), (-20, -96), (-28, -122), (-56, -119), (-60, -108), (-54, -80), (-58, -66), (-74, -60), (-110, -66),
               (-296, -124), (-300, -122), (-300, -6), (-296, 2), (-130, 4), (-112, -2), (-96, -16), (-72, -26), (-52, -24), (-30, -6), (-10, -1), (0, -4), (60, -4)]
        p.loaf(out, 43, "polymer", 0.5, 5.5, bevel=0.8)
        p.slab([(418, -30), (420, -38), (412, -45), (176, -50), (170, -40)], 54, "polymer", 3.0)                 # the flat under the fore-end
        p.slab([(-296, 6), (-296, -126), (-314, -128), (-318, -60), (-314, 8)], 37, "rubber", 2.2)
        p.sides([(-140, 3), (-286, 1), (-286, -22), (-150, -18)], 20.6, 1.6, "rubber", 0.8)                     # where the cheek lies
        p.sides([(-10, -52), (-24, -110), (-50, -108), (-44, -62)], 21.5, 0.4, "rubber", 0.3, sink=3.0)
        for side in (1, -1):
            for k in range(4):
                p.plate(rounded(34, 7, 2.5, 230 + k * 46, -24), side * 20.9, side * 21.9, "dark")
        return p, {"butt": (-316, -62), "hand": (-48.0, -66.0), "hold": (260, -50)}
    look = "birch" if kind == "birch" else "polymer"
    out = [(396, -5), (398, -21), (388, -30), (300, -36), (190, -42), (146, -45.5), (122, R22_LOW), (-8, R22_LOW), (-28, -50), (-45, -56), (-70, -66), (-100, -78), (-150, -96), (-296, -152), (-303, -150),
           (-300, -96), (-300, -42), (-303, -36), (-200, -29), (-100, -21), (-76, -19), (-48, -9), (-24, -2), (-10, -1), (0, -4), (60, -4)]
    p.loaf(out, 41, look, 0.5, 5.5, bevel=0.8)
    if kind == "birch":                  # the curved plate, and the band around barrel and stock
        p.slab([(-297, -35), (-297, -152), (-306, -157), (-302, -126), (-300, -96), (-302, -64), (-308, -31)], 34, "polymer", 1.4)
        p.hoop(oval(21.6, 23, 14, -14), oval(19.6, 21, 14, -14), 380, 393, "steel", 0.4, "f")
        p.pin(386.5, -33, 2.4, -3, 3, "steel", 6)
    else:
        p.slab([(-296, -34), (-296, -153), (-312, -156), (-316, -96), (-314, -33)], 35, "rubber", 2.0)
        p.sides([(200, -14), (370, -11), (370, -24), (200, -29)], 20.0, 0.7, "rubber", 0.5)
        p.sides([(-22, -12), (-42, -20), (-74, -30), (-88, -62), (-50, -50), (-22, -42)], 20.0, 0.7, "rubber", 0.5)
    _stud(p, -250, -134)                             # for a sling
    return p, {"butt": (-304 if kind == "birch" else -314, -96), "hold": (260, -38.5)}


def r22_trigger(race=False):
    if race:
        return Part().slab([(34, -44), (42, -44), (42.6, -61.5), (37, -62.5)], 7.4, "red", 0.7)
    return Part().slab([(31, -44), (43, -44), (43, -48), (39.6, -54), (42, -61), (39, -62.4), (34.6, -56), (33, -49)], 6.6, "polymer", 0.7)


def r22_mag(kind):
    """10: the round-bellied one that ends level with the stock. 15, 25: sticks. 50: a drum. Returns it and its foot."""
    p = Part()
    p.slab([(82, -8), (119, -8), (119, R22_LOW - 0.8), (82, R22_LOW - 0.8)], 24, "polymer" if kind == "10" else "smoke", 1.6)
    low = R22_LOW - 0.8
    if kind == "10":
        p.tube([(119, 5.0), (120.2, 4.6)], "red", u=-28, n=6)               # the cap of the wheel inside
    elif kind == "50":
        c = -96.0
        p.tube([(83, 40), (86, 45), (115, 45), (118, 40)], "polymer", u=c, n=18, bevel=0.8)
        p.tube([(118, 13), (122, 11)], "polymer", u=c, n=6, bevel=0.6)     # the knob that winds it
        p.box(82.2, 83.2, -4, 4, c - 30, c + 30, "smoke")
        low = c - 45
    else:
        top = (101.5, R22_LOW + 3)
        line = bend(8, 46, 12) if kind == "15" else bend(8, 108, 30, 8)
        _stick(p, top, 31, 21, line, "smoke")
        f, d, a = line[-1]
        low = top[1] - d - 5
    q = Part().tube([(88, 2.9), (104, 2.9)], "brass", n=6).tube([(104, 2.7), (110, 2.2), (113, 1.0)], "copper", n=6)
    p.add(q.moved(u=-6))
    return p, (101.0, low)


# ---------------------------------------------------------------- Remington 700 in .308

R700_FACE = 146.0
R700_BARRELS = {"sporter": 559.0, "heavy": 610.0, "threaded": 508.0, "fluted": 660.0}
R700_LOW = -46.0


R700_LOOKS = {"MatteBlack": "steel", "Inside": "dark", "BoltSteel": "bright", "RecoilPad": "rubber", "Overmould": "polymer"}


def r700(names, into=None, keep=None, **looks):
    """From the Remington 700 of Chris's loot shooter (borrow.py), whose zero is the front of its bolt."""
    return borrowed.take(names, {**R700_LOOKS, **looks}, (R700_FACE, 0.0, 0.0), keep=keep, into=into)


R700_PLATE = 38.0               # in front of this the iron under the stock is the floor plate, behind it the trigger guard


def r700_receiver():
    p = r700(["r700_receiver", "r700_safety"])
    return r700("r700_triggerguard", p, lambda f, l, u, m: f < R700_PLATE)


def r700_floor():
    """The plate that swings down to empty it."""
    return r700("r700_triggerguard", keep=lambda f, l, u, m: f >= R700_PLATE)


def r700_well():
    """What takes box magazines instead of the floor plate: a frame, and a lever in front of the guard."""
    low = R700_LOW - 4.5
    p = Part().box(27, 33.5, -13, 13, low - 5, low + 4, "black", 0.8).box(98.5, 106, -13, 13, low - 5, low + 4, "black", 0.8)
    p.both(32, 100, 11.2, 13, low - 5, low + 4, "black", 0.6)
    p.slab([(22, low - 4), (29, low - 4), (29, low - 20), (25, low - 22)], 9, "black", 0.8)
    return p


def r700_bolt(knob="factory"):
    p = r700(["r700_bolt", "r700_shroud"])
    if knob != "factory":                # a long one of plastic over the ball
        p.rod((7, -38, -29.5), (7, -58, -46.5), 8.6, "polymer", 10, bevel=1.2)
    return p


def r700_barrel(kind):
    end = R700_FACE + R700_BARRELS[kind]
    p = Part()
    if kind == "sporter":
        p.tube([(166, 15.4), (212, 15.0), (272, 10.6), (end, 8.4)], "steel", n=12, bevel=0.4)
    elif kind == "fluted":               # as thick all the way, with grooves milled along it
        p.tube([(166, 15.4), (236, 15.4), (262, 12.2), (end, 11.0)], "soft", n=12, bevel=0.4)
        for k in range(6):
            t = np.radians(60 * k + 30)
            p.rod((300, 12.0 * np.cos(t), 12.0 * np.sin(t)), (end - 40, 11.0 * np.cos(t), 11.0 * np.sin(t)), 1.7, "dark", 4)
    else:
        p.tube([(166, 15.4), (232, 15.4), (300, 13.6), (end - (20 if kind == "threaded" else 0), 11.2)] + ([(end - 20, 7.9), (end, 7.9)] if kind == "threaded" else []), "soft", n=12, bevel=0.4)
    p.pit(end, 0, 0, 3.9, 7.4, 5, 10)
    return p, end


def r700_sights(kind="sporter"):
    """A bead on a ramp, and a notch that can be moved on the barrel. Returns the part and the line over it."""
    end = R700_FACE + R700_BARRELS[kind]
    r = 8.4 if kind == "sporter" else 11.2
    p = Part()
    p.slab([(end - 74, r - 1.5), (end - 14, r - 1.5), (end - 18, r + 4), (end - 26, r + 12), (end - 34, r + 12)], 6, "steel", 0.4)
    top = r + 13.6
    p.box(end - 34.4, end - 27, -1.3, 1.3, r + 11, top, "brass")
    p.hoop(oval(5.2, 5.2, 8, top - 1), oval(4.2, 4.2, 8, top - 1), end - 36, end - 25, "steel", 0, "f")      # a hood over the bead
    p.slab([(236, 9), (292, 9), (288, 15), (240, 19)], 9, "steel", 0.6)
    p.box(240, 243, -8, 8, 17, top + 1.0, "steel", 0.3)
    p.box(239.6, 243.4, -1.6, 1.6, top - 2.4, top + 1.4, "dark")
    p.pin(252, 15, 2.4, -6.4, -4, "steel", 6)
    return p, (241.0, top)


def r700_rail():
    return r700("r700_rail", MatteBlack="black")


def r700_stock(kind):
    """walnut: with a raised comb, a cheek piece, a dark tip and cap. synthetic: plain and black. tactical: a straight high
    comb with a rest that can be raised, a wide fore-end. chassis: aluminum, a grip like the M16's, adjustable."""
    if kind in ("walnut", "synthetic"):
        wood = kind == "walnut"
        p = r700(["r700_stock", "r700_slingstuds"], Overmould="walnut" if wood else "polymer")
        r700("r700_recoilpad", p, RecoilPad="pad" if wood else "rubber")
        return p, {"butt": (-351, -86), "bipod": (394, -37), "hold": (270, -35.5)}
    p, more = _r700_own(kind)
    back = {"chassis": 26.0, "tactical": 16.0}[kind]
    return p.moved(f=-back), {k: (v[0] - back, v[1]) for k, v in more.items()}


def _r700_own(kind):
    p = Part()
    if kind == "chassis":
        p.slab([(430, -8), (432, -30), (420, -40), (170, -46), (160, -50), (62, -50), (58, -42), (-40, -42), (-60, -32), (-60, -8), (-40, -4), (0, -6)], 44, "black", 3.4)
        for side in (1, -1):
            for k in range(6):
                p.plate(rounded(24, 8, 3, 214 + k * 36, -24), side * 21.6, side * 22.2, "dark")
        hand = _grip(p, -10, -42)
        p.slab([(-56, -4), (-124, -4), (-124, -28), (-56, -34)], 30, "black", 2.0)
        p.tube([(-312, 8.5), (-120, 8.5)], "steel", u=-15, n=8)
        p.slab([(-146, 2), (-292, 2), (-292, 14), (-286, 19), (-152, 19), (-146, 14)], 36, "rubber", 2.4)       # the cheek
        p.slab([(-124, -22), (-140, -22), (-300, -92), (-300, -108), (-282, -108), (-124, -36)], 18, "black", 1.4)
        p.slab([(-304, 4), (-304, -118), (-326, -120), (-330, -60), (-326, 6)], 38, "rubber", 2.4)
        p.slab([(-306, 2), (-306, -114), (-292, -114), (-292, 2)], 26, "black", 1.0)
        p.rail(300, 420, 30.0, side=180, axis=-12.0)
        return p, {"butt": (-328, -50), "hand": hand, "bipod": (400, -42), "hold": (270, -47)}
    if kind == "tactical":
        out = [(440, -8), (444, -22), (436, -40), (300, -44), (190, -46), (60, R700_LOW - 1), (-30, R700_LOW - 1), (-42, -54), (-50, -74), (-56, -98), (-84, -96), (-88, -84), (-86, -70), (-100, -62), (-140, -64),
               (-312, -112), (-318, -110), (-318, -2), (-312, 2), (-150, 2), (-124, -2), (-108, -10), (-88, -18), (-66, -19), (-46, -9), (-20, -4), (165, -4)]
        p.loaf(out, 46, "polymer", 0.5, 6.0, bevel=0.8)
        p.slab([(432, -30), (434, -38), (426, -45), (196, -50), (188, -42)], 56, "polymer", 3.0)                # wide and flat, for a rest
        p.slab([(-314, 2), (-314, -112), (-336, -115), (-340, -56), (-336, 4)], 39, "rubber", 2.4)
        p.slab([(-150, 3), (-290, 3), (-290, 15), (-284, 20), (-156, 20), (-150, 15)], 38, "polymer", 2.6)       # the comb, raised
        for f in (-190, -250):
            p.pin(f, -12, 4.6, 20.5, 26.5, "steel", 8, 0.6)                 # the knobs that hold it
        p.sides([(-44, -22), (-56, -92), (-82, -90), (-78, -30)], 22.3, 0.5, "rubber", 0.3, sink=3.0)
        _stud(p, 410, -45)
        _stud(p, -270, -100)
        return p, {"butt": (-338, -55), "bipod": (410, -51), "hold": (270, -50)}


def r700_trigger(race=False):
    if race:
        return Part().slab([(-5, -52), (3, -52), (3.6, -76), (-2, -77)], 8, "red", 0.7)
    return r700("r700_trigger", BoltSteel="steel")


def r700_mag(kind):
    """A steel box from below, 5 or 10 rounds. Returns it and its foot."""
    low = {"5": -88.0, "10": -134.0}[kind]
    p = Part().slab([(33, -16), (99, -16), (100, low + 2), (34, low - 3)], 22, "gray", 1.2)
    for side in (1, -1):                 # a rib pressed into each side
        p.plate([(42, -56), (92, -56), (93, low + 8), (43, low + 5)], side * 10.6, side * 11.8, "gray", 0.5)
    p.slab([(30, low + 1), (104, low + 5), (104, low - 1), (30, low - 6)], 26, "polymer", 1.2)
    return p, (67.0, low - 3)


# ---------------------------------------------------------------- Remington 870

R870_FACE = 180.0
R870_BARRELS = {"14": 356.0, "18": 470.0, "20": 508.0, "26": 660.0, "28": 711.0}
R870_TUBE = -30.0               # the axis of the magazine under the barrel
R870_TOP = 19.0
R870_BEAD = (60.0, 25.0)        # the line over the receiver and the bead


def r870_receiver():
    """41 mm wide, flat on its sides and round over the top; the shells go in from below, the empties out to the right."""
    port = Part().box(108, 182, -40, -5, -11, 9.5, "dark")
    load = Part().box(96, 190, -14, 14, -60, -36, "dark")
    sec = [(20.6, -45), (20.6, 8), (17.6, 14.6), (10.5, R870_TOP), (-10.5, R870_TOP), (-17.6, 14.6), (-20.6, 8), (-20.6, -45)]
    back = [(l * 0.86, u if u < 0 else u * 0.42) for l, u in sec]
    p = Part().rings([[(0, l, u) for l, u in back], [(16, l, u) for l, u in sec], [(214, l, u) for l, u in sec], [(217, l * 0.93, u * 0.95) for l, u in sec]], "steel", 1.4, [port, load])
    p.box(98, 188, -13.4, 13.4, -38, -37.6, "dark")
    p.plate([(100, -40), (186, -40), (178, -44), (104, -44)], -12, 12, "bright", 0.4)         # what lifts the shell
    # The trigger plate and guard, the safety behind the trigger and the latch of the slide in front of it.
    p.slab([(8, -42), (98, -42), (98, -49), (14, -49)], 22, "polymer", 1.0)
    p.hoop([(16, -46), (12, -62), (18, -76), (30, -80.5), (76, -80.5), (88, -72), (94, -46)], [(24, -48), (20.6, -62), (25, -73), (33, -76.4), (73, -76.4), (82, -70), (86, -48)], -7, 7, "polymer", 0.8)
    p.pin(27, -52, 3.4, -11, 11, "steel", 8, 0.5)
    p.slab([(88, -50), (97, -50), (96, -58), (90, -57)], 4, "steel", 0.4, l=8.5)
    for f in (36, 96):                   # the two pins that hold the trigger plate
        p.pin(f, -33, 2.8, -20.9, 20.9, "bright", 6)
    return p


def r870_bolt():
    return Part().box(110, 180, -18.6, -4, -10, 8.6, "bright", 1.0).box(150, 176, -19, -18, -3, 1, "steel")


def r870_barrel(kind):
    """14, 18: plain. 20: rifled for slugs, with rifle sights. 26, 28: with a rib along the top. Returns it, its end, its line of sight."""
    end = R870_FACE + R870_BARRELS[kind]
    p = Part().tube([(214, 14.4), (250, 12.6), (300, 11.4), (end, 10.8)], "steel", n=12, bevel=0.5)
    p.pit(end, 0, 0, 9.0, 10.6, 6, 12)
    p.hoop(oval(14.6, 14.6, 12, R870_TUBE), oval(12.6, 12.6, 12, R870_TUBE), 446, 462, "steel", 0.4, "f")      # the ring that holds it on the tube
    p.box(447, 461, -6, 6, -20, -9, "steel", 0.8)
    line = R870_BEAD
    if kind == "20":
        top = 29.0
        p.slab([(end - 58, 9.5), (end - 10, 9.5), (end - 14, 14), (end - 22, top - 2), (end - 30, top - 2)], 6, "steel", 0.4)
        p.box(end - 30.4, end - 23, -1.3, 1.3, top - 3, top, "white")
        p.slab([(300, 10), (356, 10), (352, 17), (304, 22)], 10, "steel", 0.6)
        p.box(304, 307.4, -9, 9, 20, top + 1.2, "steel", 0.3)
        p.box(303.6, 307.8, -1.8, 1.8, top - 2.6, top + 1.6, "dark")
        return p, end, (305.5, top)
    rib = kind in ("26", "28")
    if rib:
        p.box(216, end - 1, -4, 4, 16.6, 19, "steel", 0.3)
        for f in np.arange(236, end - 10, 44):
            p.box(f, f + 9, -2.6, 2.6, 9, 17, "steel")
        p.tube([(end - 150, 1.2), (end - 146, 1.2)], "white", u=20.0, n=6)        # the small bead halfway
    top = 19.0 if rib else 10.4
    if not rib:
        p.box(end - 15, end - 4, -2.4, 2.4, top - 0.6, top + 4.4, "steel", 0.5)    # the bead stands on a block
        top += 4.0
    p.tube([(end - 12, 1.7), (end - 7, 1.7)], "brass", u=top + 1.4, n=8)
    p.box(end - 12, end - 7, -1.2, 1.2, top - 0.6, top + 1, "steel")
    return p, end, line


def r870_tube(kind):
    """The magazine under the barrel: 4 rounds, or longer by two or four."""
    end = {"4": 464.0, "6": 574.0, "8": 690.0}[kind]
    p = Part().tube([(214, 12.6), (462, 12.6)], "steel", u=R870_TUBE, n=12)
    if kind == "4":
        p.tube([(462, 13.8), (480, 13.8), (486, 9)], "steel", u=R870_TUBE, n=12, bevel=0.6)
        for k in range(6):               # the cap is knurled
            t = np.radians(60 * k)
            p.rod((465, 13.8 * np.cos(t), R870_TUBE + 13.8 * np.sin(t)), (478, 13.8 * np.cos(t), R870_TUBE + 13.8 * np.sin(t)), 1.0, "dark", 4)
    else:
        p.tube([(462, 14.2), (476, 14.2), (478, 12.8), (end, 12.8), (end + 5, 10)], "steel", u=R870_TUBE, n=12, bevel=0.5)
        p.hoop(oval(15.2, 15.2, 12, R870_TUBE), oval(12.8, 12.8, 12, R870_TUBE), end - 44, end - 26, "black", 0.4, "f")
        p.hoop(oval(14, 14, 12, 0), oval(10.8, 10.8, 12, 0), end - 44, end - 26, "black", 0.4, "f")
        p.box(end - 44, end - 26, -5, 5, -18, -12, "black")
    return p


def r870_pump(kind):
    """walnut: long and smooth with a groove for the fingers. synthetic: short and ribbed. rail: rails on three sides.
    light: with a lamp built into its front. Returns it, the rail's (f, u, l) if it has one, and where its lamp is."""
    p = Part()
    for l in (-1, 1):                    # its two bars run into the receiver
        p.box(150, 262, l * 11.4 - 1.2, l * 11.4 + 1.2, -26, -20, "steel")
    c = R870_TUBE - 1.5
    if kind == "rail":
        p.bar(rounded(46, 44, 9, 0, R870_TUBE), 256, 424, "black", 1.4)
        p.rail(262, 418, 27.0, side=180, axis=R870_TUBE)
        for side in (90, 270):
            p.rail(262, 418, 27.0, side=side, axis=R870_TUBE)
        return p, (380.0, R870_TUBE - 27.0, 27.0), None
    if kind == "light":
        p.rings([[(f, l, u) for l, u in oval(a, b, 14, c)] for f, a, b in ((250, 19, 18), (258, 22.5, 21.5), (400, 22.5, 21.5), (410, 24, 26), (436, 24, 26))], "polymer", 1.0)
        p.tube([(436, 15.5), (452, 17.5), (470, 17.5), (472, 16.4)], "black", u=c - 8, n=12, bevel=0.6)
        p.tube([(472, 14.6), (472.4, 14.4)], "bulb", u=c - 8, n=12)
        p.tube([(472.4, 5.6), (472.8, 5.2)], "white", u=c - 8, n=8)
        p.sides([(300, c - 4), (392, c - 4), (392, c + 8), (300, c + 8)], 22.5, 0.6, "rubber", 0.5)              # the switches, under the thumbs
        for f in range(270, 396, 14):
            p.rings([[(f + d, l, u) for l, u in oval(23.3, 22.3, 14, c)] for d in (-2.2, 2.2)], "polymer", 0.0)
        return p, None, (472.0, c - 8)
    if kind == "walnut":
        p.rings([[(f, l, u) for l, u in oval(a, b, 14, c)] for f, a, b in ((236, 19, 18), (246, 22.5, 22), (300, 23.5, 23.5), (414, 21, 21), (426, 17.5, 17.0))], "walnut", 1.0)
        p.sides([(262, c - 13), (404, c - 11), (404, c + 3), (262, c + 4)], 22.4, 0.3, "checker", 0.0, sink=1.6)       # cut rough for the hand
        return p, None, None
    p.rings([[(f, l, u) for l, u in oval(a, b, 14, c)] for f, a, b in ((250, 19, 18), (258, 21.5, 20.5), (412, 20.5, 19.5), (422, 17.5, 16.5))], "polymer", 1.0)
    for f in range(272, 404, 11):        # ribs around it
        p.rings([[(f + d, l, u) for l, u in oval(22.0 - 0.008 * (f - 260), 21.0 - 0.008 * (f - 260), 14, c)] for d in (-2.6, 2.6)], "polymer", 0.0)
    return p, None, None


def r870_stock(kind):
    """walnut, synthetic: a full stock. tactical: a grip and the M4's sliding stock. grip: nothing but a grip.
    folding: a grip and a steel stock that folds up over the top."""
    p = Part()
    if kind in ("grip", "tactical", "folding"):
        p.slab([(4, 7), (4, -45), (-40, -45), (-52, -34), (-52, -6), (-24, 4)], 39, "polymer", 2.6)
        hand = _grip(p, -2, -42, w=33.0)
        if kind == "grip":
            return p, {"butt": (-56, -20), "hand": hand}
        if kind == "tactical":
            return p.add(ar.stock("m4").moved(f=-46, u=-14)), {"butt": (-46 - 250, -14 - 36), "hand": hand}
        for side in (1, -1):             # the two arms hinge on the sides
            p.pin(-18, -14, 7.5, side * 19.5, side * 24, "steel", 10, 0.8)
            p.plate([(-10, -8), (-10, -20), (-150, -29), (-292, -40), (-292, -30), (-150, -19)], side * 21.4, side * 24.4, "steel", 0.8)
            for k in range(5):           # holes to make them lighter
                f = -60 - k * 44
                p.plate(rounded(22, 4.4, 1.6, f, -18.3 + (f + 10) * 0.063), side * 21.2, side * 24.6, "dark")
        p.slab([(-287, -18), (-297, -18), (-303, -70), (-301, -136), (-291, -136), (-293, -70)], 53, "steel", 1.8)
        p.slab([(-297.4, -22), (-303.4, -70), (-301.4, -132), (-304.6, -132), (-306.6, -70), (-300.6, -22)], 45, "rubber", 0.6)
        return p, {"butt": (-301, -76), "hand": hand}
    look = "walnut" if kind == "walnut" else "polymer"
    out = [(3, 7), (3, -45), (-16, -48), (-36, -58), (-50, -76), (-60, -102), (-94, -97), (-99, -84), (-116, -76), (-140, -82), (-296, -166), (-301, -164),
           (-299, -110), (-299, -48), (-301, -42), (-220, -32), (-112, -19), (-90, -24), (-60, -22), (-30, -6)]
    p.loaf(out, 43, look, 0.5, 4.6, bevel=0.8)
    if kind == "walnut":
        p.slab([(-297, -41), (-297, -166), (-300.5, -166.6), (-300.5, -40.4)], 37, "white", 0.3)
        p.slab([(-300, -40), (-300, -167), (-316, -170), (-321, -106), (-317, -38)], 37, "pad", 2.0)           # the red rubber pad
        p.slab([(-59.4, -100.6), (-94.4, -95.6), (-95, -99.6), (-60, -105)], 30, "black", 0.9)
        cut = "checker"
    else:
        p.slab([(-297, -41), (-297, -166), (-316, -170), (-321, -106), (-317, -38)], 37, "rubber", 2.0)
        cut = "rubber"
    p.sides([(-34, -20), (-52, -34), (-64, -92), (-88, -88), (-84, -52), (-62, -30)], 21.5, 0.4, cut, 0.3, sink=1.6)
    _stud(p, -250, -146)
    return p, {"butt": (-318, -106)}


def r870_trigger(race=False):
    if race:
        return Part().slab([(48, -46), (56, -46), (56.6, -70), (51, -71)], 8, "red", 0.7)
    return Part().slab([(46, -46), (57, -46), (57, -52), (53, -60), (56, -69), (53, -70.4), (48.6, -62), (47, -54)], 7.4, "steel", 0.7)


def r870_ghost():
    """A ring at the back, between two ears, on a rail on the receiver. Returns it and where it is."""
    p = Part()
    p.box(20, 60, -9, 9, 18, 23, "black", 0.8)
    p.both(26, 36, 9.4, 12, 20, 44, "black", 0.8)
    p.hoop([(9 * np.cos(a), 34 + 9 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)], [(6 * np.cos(a), 34 + 6 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 10, endpoint=False)], 29, 32, "steel", 0, "f")
    p.box(28, 33, -3, 3, 22, 27, "steel")
    return p, (30.0, 34.0)


def r870_post(kind):
    end = R870_FACE + R870_BARRELS[kind]
    base = 18.0 if kind in ("26", "28") else 9.6
    p = Part().slab([(end - 40, base), (end - 4, base), (end - 10, base + 5), (end - 16, 33.6), (end - 20, 33.6)], 5.5, "steel", 0.4)
    for side in (1, -1):                 # ears beside the blade
        p.plate([(end - 34, base + 2), (end - 8, base + 2), (end - 13, 37), (end - 24, 37)], side * 5.2, side * 7.0, "steel", 0.4)
    return p.box(end - 20.6, end - 16, -1.3, 1.3, 30.4, 34.4, "fiber")


def r870_rail():
    return Part().bar([(9.5, 17), (10.4, 22), (-10.4, 22), (-9.5, 17)], 14, 204, "black", 0.4).rail(15, 203, 27.0)


def r870_saddle():
    """Six shells on its left side."""
    p = Part().plate([(40, 12), (196, 12), (196, -28), (40, -28)], 20.2, 23.2, "black", 0.8)
    for k in range(6):
        f = 54 + k * 25.6
        p.post(f, 31.6, -40, -31, 10.6, "brass", 8).post(f, 31.6, -31, 18, 10.0, "red", 8)
    p.plate([(42, 4), (194, 4), (194, -14), (42, -14)], 29.6, 32.6, "rubber", 0.6)
    return p


def r870_shield():
    """Sheet steel with holes over a plain barrel, so that the hand does not touch it hot."""
    n = 9
    outer = [(17.6 * np.cos(t), 17.6 * np.sin(t)) for t in np.linspace(np.radians(-28), np.radians(208), n)]
    inner = [(16.2 * np.cos(t), 16.2 * np.sin(t)) for t in np.linspace(np.radians(208), np.radians(-28), n)]
    p = Part().bar(outer + inner, 224, 444, "soft", 0.0)
    for k, deg in enumerate((38, 90, 142)):
        t = np.radians(deg)
        for f in range(236 + (9 if k == 1 else 0), 430, 18):
            p.rod((f, 17.2 * np.cos(t), 17.2 * np.sin(t)), (f, 17.9 * np.cos(t), 17.9 * np.sin(t)), 3.6, "dark", 6)
    for f in (232, 432):                 # the clamps that hold it under the barrel
        p.hoop(oval(18.4, 18.4, 12), oval(16.2, 16.2, 12), f, f + 7, "soft", 0.3, "f")
    return p
