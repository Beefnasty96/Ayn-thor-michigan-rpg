"""The Glock 17 in 9 mm and the Glock 21 in .45 ACP. The pistol itself is the Glock of Chris's loot shooter (borrow.py): slide,
frame, barrel, trigger, sights and magazines. The 21 is that pistol made as much longer and wider as the real one is. What can
be put on instead is built here. f is 0 at the back of the slide, u is 12.4 in the middle of the bore."""
import numpy as np

import borrowed
from kit import Part, rounded

# long, w, h: the slide. sf, sl: how much longer and wider than the loot shooter's pistol.
G17 = {"long": 186.5, "w": 25.6, "h": 24.9, "bore": 12.4, "caliber": 4.5, "sf": 1.0, "sl": 1.0}
G21 = {"long": 193.6, "w": 28.4, "h": 24.9, "bore": 12.4, "caliber": 5.75, "sf": 1.038, "sl": 1.11}
RAKE = 0.404                    # the grip goes back this much for every millimeter down: 22 degrees
LOOKS = {"GlockFrame": "polymer", "GlockSlide": "steel", "GlockGrip": "polymer", "Inside": "dark", "MagPolymer": "polymer", "BarrelSteel": "gray",
         "SightPolymer": "polymer", "SightWhite": "white"}


def theirs(s, names, into=None, keep=None, **looks):
    return borrowed.take(names, {**LOOKS, **looks}, (72.5 * s["sf"], 0.0, 12.4), (s["sf"], s["sl"], 1.0), keep, 0.9, into)


def slide(s, cut=False):
    """cut: lightened, with grooves in front as well and windows that show the barrel."""
    L, w, h, k = s["long"], s["w"], s["h"], s["sl"]
    # (Theirs is the Glock 18: without the lever on the left that picks bursts.)
    p = theirs(s, "g18_slide", SightPolymer=None, SightWhite=None, keep=lambda f, l, u, m: l < 12.9 * k or not (5 * s["sf"] < f < 20 * s["sf"]))
    if cut:
        for i in range(5):
            f0 = L - 44.0 + 3.7 * i
            p.sides([(f0, 4.5), (f0 + 1.8, 4.5), (f0 + 1.8, h - 4.6), (f0, h - 4.6)], w / 2 + 0.25, 0.12, "dark")
        p.sides(rounded(30, 6.5, 1.6, L - 82, h - 9.5), w / 2 + 0.25, 0.12, "dark")
        p.box(L - 98, L - 66, -4.6, 4.6, h - 0.4, h + 0.12, "dark")
        p.box(L - 96, L - 68, -2.6, 2.6, h - 0.3, h + 0.2, "bright")           # the barrel, seen through the window
    return p


def _lines(s):
    """Where the front and the back of the grip are at a height."""
    k = s["sf"]
    return (lambda u: (61.7 + RAKE * (u + 53.6)) * k), (lambda u: (18.2 + RAKE * (u + 23.6)) * k)


def _bottom(s):
    """The two ends of the grip's bottom: it rises to the back."""
    k = s["sf"]
    return (42.5 * k, -99.8), (-6.0 * k, -83.6)


def frame(s):
    return theirs(s, "g18_frame")


def well(s):
    """A funnel of aluminum around the bottom of the grip that guides the magazine in."""
    g = 31.6 * s["sl"]
    (f0, u0), (f1, u1) = _bottom(s)
    p = Part().slab([(f0 + 6.5, u0 - 3.5), (f1 - 5.5, u1 - 2.0), (f1 + 1.0, u1 + 13), (f0 + 10.5, u0 + 12)], g + 8.5, "black", 2.6)
    return p


def sleeve(s):
    """Rubber pulled over the grip."""
    g = 29.2 * s["sl"]
    F, B = _lines(s)
    out = [(F(-44) + 2.0, -44), (F(-49) + 2.2, -49), (F(-58) + 3.4, -58), (F(-67) + 2.0, -67), (F(-78) + 3.4, -78), (F(-88) + 2.0, -88), (F(-92) + 2.0, -92),
           (B(-80) - 3.2, -80), (B(-66) - 2.6, -66), (B(-48) - 2.0, -48), (B(-44) - 2.0, -44)]
    p = Part().loaf(out, g + 3.4, "rubber", 0.42, 4.2, bevel=0.5)
    for u in (-50, -59, -68, -77):       # ribs across its sides
        p.sides([(F(u) - 9, u - 1.6), (B(u) + 9, u - 1.6), (B(u) + 9, u + 1.6), (F(u) - 9, u + 1.6)], g / 2 + 1.7, 0.5, "rubber", 0.2)
    return p


def trigger(s, race=False):
    if race:                             # flat in front
        k = s["sf"]
        p = Part().slab([(74.5 * k, -8), (82 * k, -8), (82.5 * k, -31.0), (78.0 * k, -32.4)], 6.6, "red", 0.7)
        return p.slab([(80.4 * k, -12), (83.6 * k, -12.5), (84.0 * k, -29.6), (80.4 * k, -29)], 2.4, "bright", 0.2)
    return theirs(s, "g18_trigger")


def barrel(s, name, kind="factory"):
    b, L = s["bore"], s["long"]
    end = 186.2 * s["sf"]
    muzzle = end if kind == "factory" else L + (14.0 if kind == "threaded" else 39.0)
    r = 7.0 if name == "g17" else 7.6
    p = theirs(s, "g18_barrel", BarrelSteel="gray" if kind != "long" else "bright")
    if kind != "factory":
        p.tube([(end - 1, r), (muzzle, r)], "gray" if kind == "threaded" else "bright", u=b, n=12)
        p.pit(muzzle, b, 0, s["caliber"], r, 5, 10, 18)
    if kind == "threaded":
        for k in range(4):
            p.tube([(L + 2.4 + k * 2.8, r + 0.35), (L + 3.8 + k * 2.8, r + 0.35)], "soft", u=b, n=12)
    if kind == "long":                   # with ports on top
        for k in range(3):
            p.box(L + 6 + k * 9, L + 11 + k * 9, -2.2, 2.2, b + r - 1.0, b + r + 0.12, "dark")
    return p, muzzle


TALL = 4.4                      # how much higher the sights for a suppressor stand


def sights(s, kind=""):
    """"": plastic with the white bracket; night: steel with three glowing dots; tall: those, high enough to see over a
    suppressor or through a red dot's window; fiber: a red rod in front and a plain black notch."""
    h = s["h"]
    only = lambda f, l, u, m: m in ("SightPolymer", "SightWhite")
    if kind == "":
        return theirs(s, "g18_slide", keep=only, GlockSlide=None, Inside=None, GlockFrame=None)
    if kind == "fiber":
        p = theirs(s, "g18_slide", keep=lambda f, l, u, m: only(f, l, u, m) and f > 100, GlockSlide=None, Inside=None, GlockFrame=None, SightPolymer="steel", SightWhite="fiber")
        return theirs(s, "g18_slide", p, lambda f, l, u, m: only(f, l, u, m) and f < 100, GlockSlide=None, Inside=None, GlockFrame=None, SightPolymer="steel", SightWhite="steel")
    p = theirs(s, "g18_slide", keep=only, GlockSlide=None, Inside=None, GlockFrame=None, SightPolymer="steel", SightWhite="tritium")
    if kind == "tall":
        for v in p.bm.verts:
            v.co.z = h - 0.4 + (v.co.z - h + 0.4) * (1 + TALL / 4.8)
    return p


def reflex(s):
    """A small red dot sight on the slide."""
    h = s["h"]
    p = Part()
    p.box(6, 51, -12.4, 12.4, h - 0.4, h + 4.4, "black", 0.9)
    p.box(9, 30, -11.4, 11.4, h + 4.0, h + 8.2, "black", 1.4)
    p.hoop([(-12.0, h + 3.6), (12.0, h + 3.6), (12.0, h + 19.0), (8.4, h + 23.2), (-8.4, h + 23.2), (-12.0, h + 19.0)],
           [(-9.6, h + 6.0), (9.6, h + 6.0), (9.6, h + 17.6), (7.2, h + 20.6), (-7.2, h + 20.6), (-9.6, h + 17.6)], 38, 45, "black", 0.6, "f")
    for side in (1, -1):
        p.plate([(28, h + 4), (44, h + 4), (44, h + 15.0)], side * 11.8, side * 9.8, "black")
    p.bar([(-9.8, h + 5.9), (9.8, h + 5.9), (9.8, h + 17.7), (7.4, h + 20.8), (-7.4, h + 20.8), (-9.8, h + 17.7)], 41.4, 41.9, "window")
    return p


def _squeezed(p, s, much, floor=10.0):
    """Shortens a long magazine by `much` along the grip: what is below the grip moves up, the floor plate stays as thick."""
    a = np.array([-RAKE, 0.0, -1.0]) / np.hypot(RAKE, 1.0)
    low = max(np.array(v.co) @ a for v in p.bm.verts)
    top = np.array([_bottom(s)[0][0], 0.0, _bottom(s)[0][1]]) @ a + 14.0     # (a little below the grip, under the band)
    for v in p.bm.verts:
        d = np.array(v.co) @ a
        if d > top:
            back = much if d > low - floor else much * (d - top) / (low - floor - top)
            v.co -= type(v.co)(a * back)
    return p


def magazine(s, name, kind="std"):
    """std; plus: two more rounds in a deeper floor; mid, long: sticking out of the grip; drum."""
    if kind == "mid":
        return _squeezed(theirs(s, "g18_mag33"), s, 46.0)
    p = theirs(s, {"std": "g18_mag17", "plus": "g18_mag19", "long": "g18_mag33", "drum": "g18_mag17"}[kind])
    if kind == "drum":
        (f0, u0), (f1, u1) = _bottom(s)
        c = ((f0 + f1) / 2 - 14, (u0 + u1) / 2 - 40)
        p.slab([(f0 + 2, u0 + 4), (f1 + 6, u1 + 4), (f1 - 4, u1 - 22), (f0 - 8, u0 - 22)], 21.0 * s["sl"], "polymer", 1.2)
        p.rings([[(c[0] + r * np.cos(t), l, c[1] + r * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 14, endpoint=False)]
                 for l, r in ((-33, 36), (-28, 41), (28, 41), (33, 36))], "polymer", 0.8)
        for side in (1, -1):
            p.pin(c[0], c[1], 13, side * 32, side * 35, "steel", 10, 0.6)
    return p


def suppressor(r, long, bore, front=True):
    """Its own axis at u 0, screwed on at f 0."""
    p = Part()
    p.tube([(-9, r * 0.62), (0, r * 0.62)], "soft", n=12, bevel=0.5)
    p.tube([(-1, r * 0.80), (2.5, r), (long - 2.5, r), (long, r * 0.84)], "soft", n=12, bevel=0.5)
    for f in (14, 20, long - 14):
        p.tube([(f, r + 0.25), (f + 2.2, r + 0.25)], "steel", n=12)
    p.pit(long, 0, 0, bore + 1.2, r, 8, 10, 18)
    return p


def compensator(w, h, bore):
    p = Part()
    cuts = [Part().box(6 + k * 9, 11 + k * 9, -w / 2 + 3, w / 2 - 3, 2, 40, "dark") for k in range(3)]
    p.bar(rounded(w, h, 3, 0, -0.5), -11, 34, "soft", 0.6, cuts)
    p.pit(34, 0, 0, bore + 0.8, 9, 5, 10, 18)
    return p


def pistol_light(green=False):
    """Hangs on the rail under the slide: f 0 is the front of the frame, u 0 the bottom of the dust cover."""
    p = Part()
    p.box(-34, 2, -9.5, 9.5, -4.5, 3.0, "polymer", 0.8)
    p.both(-30, -4, 9.0, 15.4, -1.0, 8.2, "polymer", 0.7)
    if green:                            # a laser
        p.bar(rounded(23, 17, 3.5, 0, -12.0), -38, 1, "polymer", 0.8)
        p.tube([(0.5, 5.2), (2, 5.0)], "steel", u=-12, n=10)
        p.tube([(2, 2.2), (2.3, 2.0)], "tritium", u=-12, n=8)
    else:
        p.bar(rounded(25, 20, 4, 0, -13.0), -40, -6, "polymer", 0.9)
        p.tube([(-8, 11.5), (-2, 14.0), (13, 14.0)], "polymer", u=-13, n=12, bevel=0.6)
        p.tube([(13, 11.8), (13.4, 11.6)], "bulb", u=-13, n=12)
        p.tube([(13.4, 5.0), (13.7, 4.6)], "white", u=-13, n=8)
    p.both(-45, -38, 3.5, 12.0, -16, -9, "polymer", 0.8)        # the switches
    return p
