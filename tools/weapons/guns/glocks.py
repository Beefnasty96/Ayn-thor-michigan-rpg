"""The Glock 17 in 9 mm and the Glock 21 in .45 ACP, from Glock's published sizes. f is 0 at the back of the slide, u is 0
where the slide meets the frame."""
import numpy as np

from kit import Part, arc, rounded

# slide: length, width, height. guard: how far everything in front of the grip is moved for the longer .45 round.
G17 = {"long": 186.0, "w": 25.5, "h": 21.6, "bore": 12.4, "caliber": 4.5, "frame": 28.0, "grip": 30.5, "deep": 0.0, "low": -108.0}
G21 = {"long": 193.0, "w": 28.5, "h": 23.2, "bore": 13.0, "caliber": 5.75, "frame": 31.0, "grip": 33.5, "deep": 4.0, "low": -109.0}
BARREL = {"g17": 114.0, "g21": 117.0}


def slide(s):
    L, w, h = s["long"], s["w"], s["h"]
    c = 3.6
    body = [(w / 2, 0), (w / 2, h - c), (w / 2 - c, h), (-w / 2 + c, h), (-w / 2, h - c), (-w / 2, 0)]
    port = Part().box(98, 134, -20, 4.0, h - 13.5, h + 10, "dark")
    under = Part().box(4, L - 26, -8.8, 8.8, -5, h - 12.0, "dark")
    p = Part().bar(body, 1.5, L - 7, "steel", 0.55, [port, under])
    # The nose is narrower, with the corners taken off.
    nose = [(l * 0.90, max(u, 0.6) if u < 1 else u - (0.9 if u > h - 1 else 0)) for l, u in body]
    p.rings([[(L - 7, l, u) for l, u in body], [(L, l, u) for l, u in nose]], "steel", 0.4)
    p.rings([[(1.5, l, u) for l, u in body], [(0, l * 0.95, u * 0.97 + 0.3) for l, u in body]], "polymer", 0.3)      # the back plate
    # Gripping grooves: dark strips between ridges.
    for f0 in [7.0 + 3.6 * k for k in range(7)] + [L - 36.0 + 3.6 * k for k in range(5)]:
        for side in (1, -1):
            p.plate([(f0, 1.6), (f0 + 1.7, 1.6), (f0 + 2.3, h - c - 0.6), (f0 + 0.6, h - c - 0.6)], side * (w / 2 - 0.3), side * (w / 2 + 0.12), "dark")
    # The hole for the barrel and the end of the spring's rod.
    p.pit(L, s["bore"], 0, 7.6, 8, 3)
    p.tube([(L, 3.6), (L + 0.5, 3.4)], "polymer", u=3.6, n=8)
    # The extractor behind the port.
    p.box(84, 98, -w / 2 - 0.3, -w / 2 + 0.6, h - 10.0, h - 7.0, "bright", 0.3)
    return p


def frame(s):
    L, w, g, d = s["long"], s["frame"], s["grip"], s["deep"]
    low = s["low"]
    p = Part()
    # The dust cover with its rail, under the slide.
    cover = [(w / 2 - 0.8, 1.6), (w / 2, 0.6), (w / 2, -9.5), (w / 2 - 3.2, -13.5), (-w / 2 + 3.2, -13.5), (-w / 2, -9.5), (-w / 2, 0.6), (-w / 2 + 0.8, 1.6)]
    slots = [Part().box(112 + d, L - 8, side * (w / 2 - 2.0), side * (w / 2 + 3), -7.6, -4.8, "dark") for side in (1, -1)]
    slots.append(Part().box(L - 32, L - 26.8, -30, 30, -20, -10.6, "dark"))
    end = [(l * 0.94, min(u, 0.4) if u > 0 else u + 1.4) for l, u in cover]
    p.bar(cover, 60, L - 4, "polymer", 0.9, slots)
    p.rings([[(L - 4, l, u) for l, u in cover], [(L - 1.5, l, u) for l, u in end]], "polymer")
    # Behind it the frame, and the tang over the hand.
    p.slab([(-1.5, 1.4), (64, 1.4), (64, -15), (30, -21), (4, -25), (-4.5, -20.5), (-14.5, -14.0), (-16.0, -11.0), (-14.0, -8.6), (-4, -5.0)], w - 1.0, "polymer", 1.4)
    # The grip, 21 degrees off upright, with the hump at the heel of the hand.
    front = [(63 + d, -14), (63.0 + d, -38), (59.5 + d, -50), (53.0 + d, -66), (46.0 + d, -84), (39.5 + d, -100)]
    heel = [(36.0 + d, low), (-13.5, low + 4)]
    back = [(-13.0, -90), (-9.0, -74), (-3.6, -58), (0.0, -42), (0.5, -30), (-3.0, -20.5), (4, -13)]
    p.loaf(front + heel + back, g, "polymer", 0.42, 5.2, bevel=0.6)
    # Rough panels where the hand holds on.
    for side in (1, -1):
        p.plate([(49 + d, -46), (47.0 + d, -58), (37.5 + d, -84), (30.5 + d, -100), (-6.5, -96), (-2.0, -76), (4.5, -58), (9.5, -44)], side * (g / 2 - 0.6), side * (g / 2 + 0.35), "rubber", 0.3)
    # The trigger guard, square in front.
    guard = [(60 + d, -14), (60 + d, -36), (64 + d, -42.4), (72 + d, -44.6), (107 + d, -44.6), (112.6 + d, -41.0), (114.4 + d, -34), (113 + d, -22), (117 + d, -13)]
    hole = [(68.5 + d, -14.6), (67 + d, -32), (70.5 + d, -38.6), (75 + d, -40.4), (104 + d, -40.4), (108 + d, -38.0), (109.2 + d, -32), (106.6 + d, -20), (103 + d, -14.6)]
    p.hoop(guard, hole, -6.5, 6.5, "polymer", 0.9)
    p.box(62 + d, 116 + d, -w / 2 + 1.0, w / 2 - 1.0, -14.8, -6, "polymer", 1.2)
    # The well for the magazine, seen from below.
    p.plate([(31 + d, low - 0.0), (31 + d, low + 1), (-9, low + 5), (-9, low + 3.2)], -11.0, 11.0, "dark")
    # Controls: slide stop, takedown latch, magazine catch, pins.
    p.plate([(36, 0.6), (57, 0.6), (58.5, -2.2), (41, -3.6), (36, -2.6)], w / 2 - 1.0, w / 2 + 1.0, "steel", 0.3)
    p.both(78, 85, w / 2 - 1.2, w / 2 + 0.7, -5.8, -1.2, "steel", 0.4)
    p.pin(56.0 + d, -32, 4.0, g / 2 - 4.5, g / 2 - 1.2, "polymer", bevel=0.5)
    for f, u in ((66 + d, -9.8), (75 + d, -9.0), (2, -11.5)):
        p.pin(f, u, 1.7, -w / 2 + 0.2, w / 2 - 0.2, "steel", 6)
    return p


def trigger(s, race=False):
    d = s["deep"]
    look = "red" if race else "polymer"
    p = Part()
    if race:                             # flat in front
        p.slab([(70 + d, -14), (78 + d, -14), (78.5 + d, -36.0), (73.6 + d, -37.0)], 7.4, look, 0.7)
        p.slab([(76 + d, -18), (79.8 + d, -18.5), (80.2 + d, -34.6), (76 + d, -34)], 2.6, "bright", 0.2)
        return p
    p.slab([(72 + d, -13), (82 + d, -13), (83.0 + d, -18), (79.4 + d, -25), (80.4 + d, -32), (84.0 + d, -37.4), (81.0 + d, -38.2), (75.4 + d, -33), (74.0 + d, -25)], 7.6, look, 0.8)
    p.slab([(80 + d, -17), (84.0 + d, -18), (81.2 + d, -25), (82.0 + d, -31.0), (79 + d, -31)], 2.6, "polymer", 0.2)
    return p


def barrel(s, name, kind="factory"):
    b, L = s["bore"], s["long"]
    muzzle = L + 0.6 if kind == "factory" else L + (14.0 if kind == "threaded" else 39.0)
    r = 7.0 if name == "g17" else 7.35
    look = {"factory": "steel", "threaded": "steel", "long": "bright"}[kind]
    p = Part()
    p.box(98.4, 133.4, -9.6, 3.4, b - 6, s["h"] - 0.5, "bright" if kind != "factory" else "gray", 0.6)       # the chamber in the port
    p.tube([(134, r), (muzzle, r)], look, u=b, n=12, bevel=0.4 if kind != "threaded" else 0)
    if kind == "threaded":
        for k in range(4):
            p.tube([(L + 2.4 + k * 2.8, r + 0.35), (L + 3.8 + k * 2.8, r + 0.35)], "soft", u=b, n=12)
    if kind == "long":                   # with ports on top
        for k in range(3):
            p.box(L + 6 + k * 9, L + 11 + k * 9, -2.2, 2.2, b + r - 1.0, b + r + 0.12, "dark")
    p.pit(muzzle, b, 0, s["caliber"], r, 5, 10, 18)
    return p, muzzle


def sights(s, night=False):
    L, h = s["long"], s["h"]
    p = Part()
    metal = "steel" if night else "polymer"
    front = L - 15.5
    p.plate([(front - 3.4, h - 0.4), (front + 3.6, h - 0.4), (front + 2.6, h + 4.6), (front - 3.4, h + 4.6)], -1.9, 1.9, metal)
    rear = Part().box(-20, 30, -1.95, 1.95, h + 1.9, h + 12, "dark")
    p.plate([(3.6, h - 0.4), (12.6, h - 0.4), (10.6, h + 4.8), (4.0, h + 4.8)], -8.6, 8.6, metal, 0.3, [rear])
    dot = "tritium" if night else "white"
    p.box(front - 3.62, front - 3.3, -0.95, 0.95, h + 2.2, h + 4.1, dot)
    if night:
        for side in (1, -1):
            p.box(3.6, 4.0, side * 4.4 - 0.9, side * 4.4 + 0.9, h + 2.2, h + 4.0, dot)
    else:                                # the white bracket
        p.box(3.4, 3.7, -3.0, -2.3, h + 0.7, h + 4.4, dot)
        p.box(3.4, 3.7, 2.3, 3.0, h + 0.7, h + 4.4, dot)
        p.box(3.4, 3.7, -3.0, 3.0, h + 0.6, h + 1.3, dot)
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


def magazine(s, name, kind="std"):
    d, low = s["deep"], s["low"]
    w = 20.6 if name == "g17" else 22.8
    lean = np.tan(np.radians(20.5))
    more = {"std": 0.0, "long": 77.0 if name == "g17" else 82.0, "drum": 10.0}[kind]

    def at(f, u):                        # along the grip
        return f + (u + 60) * lean, u

    end = low - 1.0 - more
    p = Part()
    p.slab([at(6.5, -26), at(43.5 + d, -22), at(43.5 + d, end + 3), at(6.5, end + 0.8)], w, "polymer", 1.4)
    if kind == "long":
        for k in range(5):               # where one counts the rounds
            u = end + 14 + k * 13
            f = at(4, u)[0]
            p.both(f + 10.4, f + 13.6, w / 2 - 0.3, w / 2 + 0.12, u - 1.6, u + 1.6, "brass")
    p.slab([at(2.5, end + 6.0), at(54 + d, end + 1.8), at(56 + d, end - 3.0), at(3.0, end - 2.0)], w + 5.0, "polymer", 1.5)
    if kind == "drum":
        c = at(20 + d / 2, end - 34)
        p.rings([[(c[0] + r * np.cos(a), l, c[1] + r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 14, endpoint=False)]
                 for l, r in ((-33, 36), (-28, 41), (28, 41), (33, 36))], "polymer", 0.8)
        for side in (1, -1):
            p.pin(c[0], c[1], 13, side * 32, side * 35, "steel", 10, 0.6)
    # The top round, looking out.
    r = 4.9 if name == "g17" else 5.9
    q = Part().tube([(4, r), (24, r)], "brass", n=8).tube([(24, r * 0.97), (30.5, r * 0.72), (33, r * 0.3)], "copper", n=8)
    p.add(q.moved(f=at(10, -20)[0], u=-19.5, pitch=9))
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
