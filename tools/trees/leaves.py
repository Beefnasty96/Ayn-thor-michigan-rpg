"""Draws the foliage: for every species two branch tips with their real leaves or needles, 256 x 256 pixels each.

A tip grows upwards from the middle of the lower edge, like the cards that grow.py hangs on the branches. How many
meters a picture shows is up to the crown (Spray.span); it never has more than 48 pixels per foot (texel.py).

Leaves are drawn 1.2 to 2 times their real size, as each of them stands for a few.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import texel

SIZE = 256
FINE = 4                        # drawn this much larger
PER_SPECIES = 2


# ---------------------------------------------------------------- outlines: from the stalk at (0, 0) to the tip at (0, 1)

def mirror(right):
    """The outline from its right half (points from the stalk to the tip)."""
    right = np.asarray(right, float)
    left = right[::-1] * (-1, 1)
    return np.concatenate([right, left])


def teeth(p, n, depth):
    """Saw teeth pointing to the tip along an outline."""
    out = []
    for a, b in zip(p[:-1], p[1:]):
        d = b - a
        side = np.array([d[1], -d[0]])
        for k in range(n):
            q = a + d * (k / n)
            out += [q, q + d * (.75 / n) + side * depth]
    return np.array(out + [p[-1]])


def simple(wide=.5, teeth_=1, tip=1.0, round_=0, flip=False, uneven=False, **_):
    t = np.linspace(0, 1, 15)
    at = .40 if not flip else .62                       # where it is widest
    if round_:
        at = .42
    w = np.where(t < at, np.sin(np.clip(t / at, 0, 1) * math.pi / 2) ** (.62 if not flip else .9),
                 np.cos(np.clip((t - at) / (1 - at), 0, 1) * math.pi / 2) ** (.85 * tip if not round_ else .55))
    p = np.stack([w * wide / 2, t], 1)
    p[0, 0] = p[-1, 0] = 0
    if teeth_:
        p = teeth(p, {1: 2, 2: 2, 3: 1, 4: 1}.get(teeth_, 1), {1: .05, 2: .10, 3: .16, 4: .16}[teeth_])
    q = mirror(p)
    if uneven:
        q[len(p):, 1] = q[len(p):, 1] * .94 + .06
    return q


def heart(teeth_=1, long=1.0, round_=0, uneven=False, **_):
    a = np.linspace(0, 1, 16)
    x = np.interp(a, [0, .10, .25, .45, .65, .85, 1], [0, .22, .42, .47, .36, .13 + .05 * round_, 0]) / long
    y = np.interp(a, [0, .10, .25, .45, .65, .85, 1], [.06, -.03, .04, .28, .58, .84, 1.0])
    p = np.stack([x, y], 1)
    if teeth_:
        p = teeth(p, 1, .10)
    q = mirror(p)
    if uneven:
        q[len(p):, 1] += .05 * (1 - q[len(p):, 1])
    return q


def delta(teeth_=1, **_):
    p = np.array([(0, .03), (.20, .0), (.42, .06), (.47, .16), (.40, .34), (.26, .58), (.11, .82), (0, 1)])
    return mirror(teeth(p, 2, .07))


def maple(depth=.5, teeth_=1, three=False, wide=1.0, long=1.0, **_):
    """Lobes like fingers: angle from the tip, length."""
    lobes = [(0, 1.0), (46, .88), (98, .56)] if not three else [(0, 1.0), (50, .74), (105, .34)]
    c = np.array([0, .24])
    reach = .76
    pts = []
    for k, (ang, r) in enumerate(lobes):
        a = math.radians(ang)
        d = np.array([math.sin(a) * wide, math.cos(a) * (long if ang == 0 else 1)])
        side = np.array([d[1], -d[0]])
        half = .11 + .10 * (1 - depth)
        tip = c + d * r * reach
        if k:
            # The notch before this lobe.
            m = math.radians((ang + lobes[k - 1][0]) / 2)
            rr = min(r, lobes[k - 1][1]) * (1 - depth) + .06
            pts.append(c + np.array([math.sin(m) * wide, math.cos(m)]) * reach * rr)
        lobe = [c + d * r * reach * .62 - side * half * (.9 if teeth_ else .7) * r, tip, c + d * r * reach * .62 + side * half * (.9 if teeth_ else .7) * r]
        if teeth_:
            lobe = [lobe[0], c + d * r * reach * .74 - side * half * .42 * r, tip, c + d * r * reach * .74 + side * half * .42 * r, lobe[2]]
        if k == 0:
            lobe = lobe[len(lobe) // 2:]
        pts += lobe
    pts += [c + np.array([.12, -.20]), np.array([0, .10])]
    p = np.array(pts)[::-1]
    p[-1, 0] = 0
    if teeth_ >= 2:
        p = teeth(p, 1 if teeth_ == 2 else 2, .13 if teeth_ < 4 else .16)
    return mirror(p)


def oak(kind, lobes=4, depth=.5, wide=.60, **_):
    n = lobes
    pts = [(0, 0), (.035, .05)]
    for k in range(n):
        t0 = .10 + .80 * k / n
        t = t0 + .80 / n * .62
        prof = math.sin(min(1.0, (t - .02) / .62) * math.pi / 2) if t < .62 else math.cos((t - .62) / .55 * math.pi / 2)
        w = wide / 2 * max(.34, prof)
        notch = w * (1 - depth)
        if kind == "oak_bur":
            w *= .72 if k < n / 2 else 1.18
            notch = w * (.22 if k == n // 2 else .62)
        step = .80 / n
        if kind == "oak_pointed":
            pts += [(notch, t0 + step * .02), (w * .78, t - step * .02), (w * 1.12, t + step * .10), (w * .92, t + step * .16),
                    (w * 1.06, t + step * .42), (w * .66, t + step * .30)]
        elif kind == "oak_wavy":
            pts += [(notch, t0 + step * .05), (w * .97, t0 + step * .45), (w, t0 + step * .75)]
        else:
            pts += [(notch, t0 + step * .05), (w * .86, t0 + step * .42), (w, t0 + step * .66), (w * .82, t0 + step * .92)]
    if kind == "oak_pointed":
        pts += [(wide * .10, .92), (wide * .20, .96), (0, 1.02)]
    else:
        pts += [(wide * .20, .92), (wide * .12, .985), (0, 1)]
    return mirror(pts)


def tulip(**_):
    return mirror([(0, .04), (.20, .0), (.46, .10), (.50, .24), (.34, .44), (.46, .70), (.40, .92), (.18, .86), (0, .74)])


def fan(**_):
    return mirror([(0, 0), (.10, .30), (.52, .62), (.46, .84), (.26, .97), (.07, .98), (0, .70)])


def star(**_):
    pts = []
    c = np.array([0, .32])
    for k, (ang, r) in enumerate([(0, .68), (62, .60), (124, .48)]):
        a = math.radians(ang)
        d = np.array([math.sin(a), math.cos(a)])
        s = np.array([d[1], -d[0]])
        if k:
            m = math.radians(ang - 31)
            pts.append(c + np.array([math.sin(m), math.cos(m)]) * .24)
        l = [c + d * r * .55 - s * .10, c + d * r, c + d * r * .55 + s * .10]
        pts += l if k else l[1:]
    pts += [np.array([.05, .16]), np.array([0, .14])]
    return mirror(np.array(pts)[::-1])


def mitten(rng, **_):
    k = rng.integers(3)
    if k == 0:
        return simple(.56, 0)
    r = [(0, 0), (.14, .16), (.28, .34), (.46, .46), (.50, .62), (.40, .66), (.22, .54), (.26, .72), (.15, .92), (0, 1)]
    if k == 1:
        return mirror(r)
    l = np.array([(0, 0), (.14, .16), (.25, .36), (.27, .60), (.16, .88), (0, 1)])
    return np.concatenate([np.array(r, float), l[::-1] * (-1, 1)])


def outline(leaf, rng):
    kind = leaf["kind"]
    o = {("teeth_" if k == "teeth" else "round_" if k == "round" else k): v for k, v in leaf.items() if k not in ("kind", "size", "color")}
    if kind.startswith("oak"):
        o.pop("teeth_", None)
        return oak(kind, **o)
    if kind == "mitten":
        return mitten(rng)
    return {"simple": simple, "heart": heart, "delta": delta, "maple": maple, "tulip": tulip, "fan": fan, "star": star}[kind](**o)


# ---------------------------------------------------------------- drawing

class Pad:
    """A picture in the making. Lengths are in shares of its edge, y upwards from the lower edge."""

    def __init__(self, seed):
        self.n = SIZE * FINE
        self.im = Image.new("RGBA", (self.n, self.n), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.rng = np.random.default_rng(seed)

    def xy(self, p):
        p = np.asarray(p, float)
        return [((.5 + x) * self.n, (1 - y) * self.n) for x, y in p]

    def poly(self, p, color):
        self.d.polygon(self.xy(p), fill=paint(color))

    def line(self, p, width, color):
        self.d.line(self.xy(p), fill=paint(color), width=max(1, round(width * self.n)), joint="curve")

    def dot(self, p, r, color):
        (x, y), = self.xy([p])
        r *= self.n
        self.d.ellipse((x - r, y - r, x + r, y + r), fill=paint(color))
        self.d.ellipse((x - r * .55, y - r * .65, x + r * .1, y), fill=paint(np.array(color) * 1.28))


def paint(c):
    return tuple(int(v) for v in np.clip(np.asarray(c, float)[:3], 0, 255)) + (255,)


def turn(p, a):
    c, s = math.cos(a), math.sin(a)
    return np.asarray(p) @ np.array([[c, s], [-s, c]])


def towards(a):
    """Direction for an angle from straight up, positive to the right."""
    return np.array([math.sin(a), math.cos(a)])


def put_leaf(pad, leaf, at, angle, size, light, shape=None):
    """One leaf blade with its stalk at `at`, seen a little from the side."""
    rng = pad.rng
    p = outline(leaf, rng) if shape is None else shape
    under = "under" in leaf and rng.random() < .20
    color = np.array(leaf["under"] if under else leaf["color"], float) * (.84 if under else 1)
    color = color * light * rng.uniform(.88, 1.12) * (1 + rng.normal(0, .025, 3))
    if leaf.get("shine") and rng.random() < .3:
        color = color * leaf["shine"] + 10
    squash = rng.uniform(.62, 1.0)                      # turned away from the eye
    bend = rng.uniform(-.14, .14)
    q = p * (squash, 1)
    q[:, 0] += bend * q[:, 1] ** 2
    place = lambda s: turn(np.asarray(s) * size, -angle) + at
    mid = np.stack([bend * np.linspace(0, 1, 6) ** 2, np.linspace(0, 1, 6)], 1)
    pad.poly(place(q * 1.05 - (0, .02)), color * .58)                    # its edge against the leaves behind it
    pad.poly(place(q), color * 1.06)
    left = q[:, 0] <= bend * q[:, 1] ** 2 + 1e-9
    half = np.concatenate([mid, q[left]])
    if left.sum() > 2:
        pad.poly(place(half), color * .90)
    if size * pad.n > 40:
        vein = color * (1.22 if not under else .86)
        pad.line(place(mid * (1, .94)), .0016, vein)
        ribs = leaf.get("ribs", 0)
        for k in range(1, ribs):
            t = k / ribs * .85 + .05
            w = leaf.get("wide", .5) * .40 * squash * math.sin(math.pi * min(1, t * 1.02)) ** .7
            for s in (-1, 1):
                pad.line(place([(bend * t * t, t), (bend * t * t + s * w, t + .12)]), .0009, color * (1.14 if s > 0 else 1.05))
        if leaf["kind"] in ("maple", "star"):
            for s in (-1, 1):
                pad.line(place([(0, .16), (s * .34 * squash, .62)]), .0010, vein)


def compound(pad, leaf, at, angle, size, light):
    """A leaf of many leaflets: ash, walnut, sumac, buckeye."""
    rng = pad.rng
    n = leaf["leaflets"]
    curve = rng.uniform(-.35, .35)
    col = leaf["color"]
    if leaf["kind"] == "palmate":
        blade = simple(leaf["wide"], 1, flip=True)
        order = sorted(range(n), key=lambda k: -abs(k - (n - 1) / 2))
        for k in order:
            a = (k - (n - 1) / 2) / ((n - 1) / 2) * 1.75
            put_leaf(pad, leaf, at, angle + a, size * .62 * (1 - .30 * abs(a) / 1.75), light, blade)
        return
    pairs = n // 2
    spine = lambda t: at + towards(angle + curve * t) * size * t
    t0 = .16
    pad.line([spine(t) for t in np.linspace(0, 1, 7)], .0032, np.array(col) * light * .92)
    gap = (1 - t0) / max(1, pairs + (.6 if n % 2 else 0))
    if leaf["kind"] == "bipinnate":
        for k in range(pairs):
            for s in (-1, 1):
                t = t0 + gap * k
                sub = dict(leaf, kind="pinnate", leaflets=11, wide=.5)
                compound(pad, sub, spine(t), angle + s * 1.05, size * .40 * math.sin(.6 + 2.0 * (k + .5) / pairs), light)
        return
    # As long as they can be without covering their neighbours much.
    length = min(gap * size / max(leaf["wide"], .2) * (1.15 if pairs > 4 else .95), size * .46)
    blade = simple(leaf["wide"], leaf.get("teeth", 0), round_=1 if leaf["wide"] > .5 and n > 9 else 0)
    for k in range(pairs):
        t = t0 + gap * k
        grow = 1 + (leaf.get("grow", 1) - 1) * k / max(1, pairs - 1)
        fall = 1 if pairs < 4 else .80 + .34 * math.sin(math.pi * (k + .8) / (pairs + .4))
        for s in (-1, 1):
            put_leaf(pad, leaf, spine(t), angle + curve * t + s * rng.uniform(.90, 1.20), length * grow * fall / max(1, leaf.get("grow", 1) ** .5), light, blade)
    if n % 2:
        put_leaf(pad, leaf, spine(1 - gap * .55), angle + curve, length * leaf.get("grow", 1) ** .5, light, blade)


def bunch(pad, at, color, n, r, spread):
    for _ in range(n):
        q = at + pad.rng.normal(0, spread, 2)
        pad.dot(q, r * pad.rng.uniform(.8, 1.15), np.array(color, float) * pad.rng.uniform(.75, 1.1))


def twig(pad, a, angle, length, width, color, bend=0.0):
    p = [a + towards(angle + bend * t) * length * t for t in np.linspace(0, 1, 6)]
    pad.line(p, width, color)
    return p


TWIG = np.array((96, 78, 60), float)


def broad(pad, leaf, span):
    """A leafy branch tip."""
    rng = pad.rng
    size = leaf["size"] / span
    parts = leaf["kind"] in ("pinnate", "bipinnate", "palmate")
    size *= 1.25 if parts else 1.65
    size = float(np.clip(size, .075 if not leaf.get("narrow") else .12, .42 if parts else .24))
    # Twigs in a fan, drawn first and mostly hidden.
    ways = []
    root = np.array([0, 0.0])
    top = twig(pad, root, rng.uniform(-.08, .08), .62, .010, TWIG, rng.uniform(-.25, .25))
    n = 9
    for k in range(n):
        s = 1 if k % 2 else -1
        t = .16 + .80 * k / n
        o = top[0] + (top[-1] - top[0]) * t
        a = s * (1.30 - .78 * t) + rng.normal(0, .10)
        ways.append(twig(pad, o, a, (.52 - .22 * t) * rng.uniform(.88, 1.1), .005, TWIG * 1.05, -s * .40))
    ways.append(top)
    # Leaves on them, from the back to the front.
    spots = []
    area = size * size * (.30 if not parts else .26) * (leaf.get("wide", .6) + .25 if not parts else 1)
    count = int(np.clip(.62 / area / leaf.get("airy", 1.0) ** 1.5, 9 if parts else 24, 420))
    if leaf.get("narrow"):
        count = int(count * .75)
    tries = 0
    while len(spots) < count and tries < count * 6:
        tries += 1
        w = ways[rng.integers(len(ways))]
        t = rng.random() ** .8
        k = min(int(t * 5), 4)
        o = w[k] + (w[k + 1] - w[k]) * (t * 5 - k)
        along = math.atan2(*(w[k + 1] - w[k]))
        a = along + rng.choice([-1, 1]) * rng.uniform(.25, 1.25)
        a += (math.pi * np.sign(a) * .55 - a) * leaf.get("droop", 0) * rng.uniform(.2, .8) if leaf.get("droop") else 0
        tipp = o + towards(a) * size
        r = math.hypot(tipp[0] / .47, (tipp[1] - .50) / .475)
        if r > 1 or o[1] < .05:
            continue
        spots.append((o + rng.normal(0, .012, 2), a, rng.random()))
    spots.sort(key=lambda s: s[2])
    for o, a, depth in spots:
        light = .58 + .52 * depth
        s = size * rng.uniform(.78, 1.12)
        if parts:
            compound(pad, leaf, o, a, s, light)
        else:
            if leaf.get("stalk") is not None:
                pad.line([o - towards(a) * s * .3, o], .003, leaf["stalk"])
            put_leaf(pad, leaf, o, a, s, light)
        if depth > .55 and rng.random() < .10:
            extras(pad, leaf, o, size, span)
    if "plume" in leaf:
        for x in (-.16, .14):
            for k in range(90):
                t = rng.random()
                pad.dot(np.array([x + rng.normal(0, .020 * (1.15 - t)), .74 + .17 * t]), .006, np.array(leaf["plume"]) * rng.uniform(.6, 1.2))


def extras(pad, leaf, at, size, span):
    """Fruit, seeds and cones."""
    rng = pad.rng
    if "fruit" in leaf:
        r = float(np.clip(.045 / span, .010, .030))
        for _ in range(1 if r > .018 else 3):
            pad.dot(at + rng.normal(0, .02, 2) - (0, .02), r, np.array(leaf["fruit"]) * rng.uniform(.85, 1.1))
    if "berries" in leaf:
        bunch(pad, at - (0, .02), leaf["berries"], 9, float(np.clip(.012 / span, .0055, .011)), .014)
    if "balls" in leaf:
        pad.dot(at + (0, .02), float(np.clip(.03 / span, .012, .024)), leaf["balls"])
    if "nuts" in leaf:
        pad.dot(at, float(np.clip(.04 / span, .012, .022)), leaf["nuts"])
    if "keys" in leaf:
        for k in range(7):
            a = rng.uniform(2.3, 4.0)
            pad.poly(turn(np.array([(0, 0), (.006, .012), (0, .040), (-.006, .012)]), -a) + at, np.array(leaf["keys"]) * rng.uniform(.8, 1.1))
    if "pods" in leaf:
        for k in range(2):
            x = rng.normal(0, .02)
            pad.line([at + (x, 0), at + (x + rng.normal(0, .01), -.22)], .006, np.array(leaf["pods"]) * rng.uniform(.85, 1.1))
    if "bracts" in leaf:
        for k in range(2):
            pad.poly(turn(simple(.22, 0) * size * .7, -rng.uniform(2.4, 3.9)) + at, np.array(leaf["bracts"]) * .95)
    if "cones" in leaf:
        r = float(np.clip(.02 / span, .008, .014))
        for _ in range(4):
            pad.dot(at + rng.normal(0, .02, 2), r, np.array(leaf["cones"]) * rng.uniform(.7, 1.1))


def strands(pad, leaf, span):
    """Weeping willow: long whips that hang down. The picture's upper edge is where they start."""
    rng = pad.rng
    size = .075
    whips = []
    for k in range(17):
        x = -.44 + .88 * (k + rng.uniform(-.3, .3)) / 16
        whips.append((x, rng.uniform(.70, .985), rng.random()))
    whips.sort(key=lambda w: w[2])
    for x, length, depth in whips:
        light = .58 + .5 * depth
        sway = rng.uniform(-.05, .05)
        at = lambda t: np.array([x + sway * math.sin(t * 2.2), 1 - length * t])
        pad.line([at(t) for t in np.linspace(0, 1, 9)], .004, np.array((150, 146, 70)) * light)
        for t in np.arange(.01, 1, .020):
            for s in (-1, 1):
                put_leaf(pad, dict(leaf, kind="simple"), at(t), math.pi + s * rng.uniform(.15, .75), size * rng.uniform(.7, 1.1) * (1 - .3 * t), light, simple(.17, 0))


# ---------------------------------------------------------------- needles

def needle(pad, at, angle, length, color, width=.0022):
    pad.line([at, at + towards(angle) * length], width, color)


def pine(pad, leaf, span):
    """Tufts of long needles at the ends of a branch."""
    rng = pad.rng
    size = float(np.clip(leaf["size"] / span * 1.35, .085, .20))
    col = np.array(leaf["color"], float)
    bark = np.array((112, 86, 62), float)
    tufts = []
    top = twig(pad, np.array([0, 0.0]), 0, .76, .014, bark, rng.uniform(-.2, .2))
    n = 11 if size > .13 else 15
    for k in range(n):
        s = 1 if k % 2 else -1
        t = .22 + .76 * k / n
        o = top[0] + (top[-1] - top[0]) * t
        a = s * (1.38 - .75 * t) + rng.normal(0, .10)
        w = twig(pad, o, a, (.44 - .24 * t) * rng.uniform(.80, 1.08), .008, bark * 1.05, -s * .5)
        tufts += [(w[-1], a - s * .4, rng.random()), (w[3], a, rng.random() * .7)]
        if size < .12:
            tufts.append((w[2], a, rng.random() * .5))
    tufts.append((top[-1], 0, 1.0))
    tufts.append((top[3], 0, .4))
    tufts.sort(key=lambda t: t[2])
    count = int(110 if leaf.get("tuft") else 95 if leaf.get("soft") else 84)
    for o, a, depth in tufts:
        light = .52 + .50 * depth
        stem = towards(a)
        for _ in range(count):
            back = rng.random()
            q = o - stem * back * size * (.55 if leaf.get("tuft") else .9)
            way = a + rng.normal(0, .85 if not leaf.get("soft") else .62) * (1 if not leaf.get("twist") else 1.15)
            if leaf.get("soft"):
                way += (math.pi * (1 if way > 0 else -1) - way) * .10
            c = col * light * rng.uniform(.72, 1.22) + np.array([6, 4, -4]) * rng.random()
            L = size * rng.uniform(.75, 1.08)
            needle(pad, q, way, L, c * .72, .0040 if not leaf.get("soft") else .0030)
            needle(pad, q, way, L, c, .0022 if not leaf.get("soft") else .0018)
        if "cones" in leaf and rng.random() < .10:
            pad.poly(turn(simple(.40, 0) * .065, -(a + math.pi * .9)) + o, np.array(leaf["cones"]) * .9)


def bough(pad, leaf, span):
    """The flat bough of a spruce, fir or hemlock: side twigs all along, needles on every twig."""
    rng = pad.rng
    kind = leaf["kind"]
    col = np.array(leaf["color"], float)
    size = float(np.clip(leaf["size"] / span * 1.9, .021, .050))
    bark = np.array((104, 80, 60), float)
    lines = []
    main = [np.array([0, 0.0]) + towards(rng.uniform(-.05, .05) + rng.uniform(-.12, .12) * t) * .95 * t for t in np.linspace(0, 1, 8)]
    n = 17 if kind != "hemlock" else 21
    drop = .5 if leaf.get("hang") else 0
    for k in range(n):
        for s in (-1, 1):
            t = .03 + .93 * (k + rng.uniform(0, .5)) / n
            i = min(int(t * 7), 6)
            o = main[i] + (main[i + 1] - main[i]) * (t * 7 - i)
            length = (.46 * math.sin(math.pi * min(1.0, .24 + .80 * t)) ** .9 + .03) * rng.uniform(.80, 1.08)
            a = s * (1.02 - .34 * t) + rng.normal(0, .06)
            w = [o + towards(a - s * (.42 - drop * 1.2) * u) * length * u for u in np.linspace(0, 1, 6)]
            lines.append((w, rng.random(), .0040))
            if length > .16:
                for m in range(int(length / .058)):
                    u = .25 + .70 * m / max(1, int(length / .058))
                    j = min(int(u * 5), 4)
                    q = w[j] + (w[j + 1] - w[j]) * (u * 5 - j)
                    ss = 1 if m % 2 else -1
                    b = a + ss * .75
                    l2 = length * .34 * (1.1 - .7 * u)
                    lines.append(([q + towards(b - ss * .3 * v) * l2 * v for v in np.linspace(0, 1, 4)], rng.random() * .9, .0030))
    lines.sort(key=lambda l: l[1])
    lines.append((main, 1.0, .0085))
    if leaf.get("feather"):
        bark = bark * (1.05, 1.0, .8)
    for w, depth, width in lines:
        pad.line(w, width, bark * (.6 + .4 * depth))
        light = .55 + .50 * depth
        total = sum(np.linalg.norm(b - a) for a, b in zip(w[:-1], w[1:]))
        step = .0052 if kind == "spruce" else .0058
        for t in np.arange(0, 1, step / max(total, .01)):
            k = min(int(t * (len(w) - 1)), len(w) - 2)
            o = w[k] + (w[k + 1] - w[k]) * (t * (len(w) - 1) - k)
            along = math.atan2(*(w[k + 1] - w[k]))
            tip = 1.18 if t > .86 else 1.0                    # the fresh green of this year
            for s in (-1, 1):
                a = along + s * (rng.uniform(.35, 1.0) if kind == "spruce" else rng.uniform(.85, 1.25))
                under = "under" in leaf and rng.random() < .10
                c = np.array(leaf["under"], float) * .8 if under else col * light * tip * rng.uniform(.78, 1.18)
                needle(pad, o, a, size * rng.uniform(.75, 1.05) * (1 if t < .9 else .8), c, .0042 if kind != "hemlock" else .0046)
    if "cones" in leaf:
        for _ in range(4):
            q = main[rng.integers(3, 7)] + rng.normal(0, .10, 2)
            pad.poly(turn(simple(.36, 0) * float(np.clip(.09 / span, .045, .10)), -rng.uniform(2.7, 3.6)) + q, np.array(leaf["cones"]) * .95)
    if "berries" in leaf:
        for _ in range(16):
            pad.dot(main[rng.integers(2, 7)] + rng.normal(0, .14, 2) * (1, .5), .009, leaf["berries"])


def larch(pad, leaf, span):
    """Thin twigs with a small brush of soft needles every few centimeters."""
    rng = pad.rng
    col = np.array(leaf["color"], float)
    bark = np.array((128, 98, 70), float)
    lines = []
    main = twig(pad, np.array([0, 0.0]), 0, .94, .009, bark, rng.uniform(-.15, .15))
    lines.append(main)
    for k in range(20):
        s = 1 if k % 2 else -1
        t = .06 + .88 * k / 20
        o = main[0] + (main[-1] - main[0]) * t
        length = (.44 * math.sin(math.pi * min(1, .26 + .78 * t)) + .03) * rng.uniform(.8, 1.1)
        lines.append(twig(pad, o, s * (1.12 - .35 * t), length, .0045, bark * .95, s * .25))
        if length > .2:
            lines.append(twig(pad, lines[-1][2], s * (.55 - .3 * t), length * .45, .0035, bark * .9))
    for w in lines:
        total = sum(np.linalg.norm(b - a) for a, b in zip(w[:-1], w[1:]))
        for t in np.arange(.04, 1.0, .026 / max(total, .03)):
            k = min(int(t * 5), 4)
            o = w[k] + (w[k + 1] - w[k]) * (t * 5 - k)
            light = rng.uniform(.62, 1.10)
            size = float(np.clip(leaf["size"] / span * 1.7, .024, .042))
            for a in np.linspace(0, math.tau, 17)[:-1]:
                needle(pad, o, a + rng.normal(0, .15), size * rng.uniform(.7, 1.05), col * light * rng.uniform(.85, 1.15), .0030)
    if "cones" in leaf:
        for _ in range(9):
            pad.dot(main[rng.integers(1, 5)] + rng.normal(0, .12, 2) * (1, .5), .011, leaf["cones"])


def cedar(pad, leaf, span, loose=False):
    """Fans of scales (white-cedar), or loose plumes of them (juniper)."""
    rng = pad.rng
    col = np.array(leaf["color"], float)

    def fan_(o, a, length, light, level):
        w = [o + towards(a + rng.uniform(-.1, .1) * t) * length * t for t in np.linspace(0, 1, 5)]
        c = col * light * rng.uniform(.88, 1.14)
        pad.line(w, .0150 if level == 2 else .0115, c * .62)
        pad.line(w, .0105 if level == 2 else .0080, c)
        if level < 2:
            n = max(4, int(length / (.024 if not loose else .030)))
            for k in range(n):
                s = 1 if k % 2 else -1
                t = .08 + .88 * k / n
                j = min(int(t * 4), 3)
                q = w[j] + (w[j + 1] - w[j]) * (t * 4 - j)
                fan_(q, a + s * rng.uniform(.55, .85), length * (.52 if level == 0 else .34) * (1.12 - .72 * t), light * rng.uniform(.92, 1.08), level + 1)

    main = twig(pad, np.array([0, 0.0]), 0, .70, .011, np.array((120, 84, 58), float), rng.uniform(-.2, .2))
    fans = []
    for k in range(19):
        s = 1 if k % 2 else -1
        t = .08 + .90 * k / 19
        o = main[0] + (main[-1] - main[0]) * t
        fans.append((o, s * (1.10 - .78 * t) + rng.normal(0, .14), (.40 - .12 * t) * rng.uniform(.8, 1.1), rng.random()))
    fans.append((main[-1], 0, .26, 1.0))
    fans.sort(key=lambda f: f[3])
    for o, a, length, depth in fans:
        fan_(o, a, length, .56 + .50 * depth, 0)
    if "berries" in leaf:
        for _ in range(26):
            pad.dot(np.array([rng.normal(0, .17), rng.uniform(.25, .85)]), .0075, np.array(leaf["berries"]) * rng.uniform(.8, 1.1))


# ----------------------------------------------------------------

def draw(leaf, span, seed):
    """One branch tip as an RGBA picture (uint8), `span` meters wide and high."""
    pad = Pad(seed)
    kind = leaf["kind"]
    if kind == "pine":
        pine(pad, leaf, span)
    elif kind in ("spruce", "fir", "hemlock"):
        bough(pad, leaf, span)
    elif kind == "larch":
        larch(pad, leaf, span)
    elif kind in ("cedar", "juniper"):
        cedar(pad, leaf, span, kind == "juniper")
    elif kind == "strands":
        strands(pad, leaf, span)
    else:
        broad(pad, leaf, span)
    a = np.asarray(pad.im).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255
    a = stretch(a)
    n = pad.n
    # Never more than 48 pixels per foot: a small picture is made coarser.
    sharp = min(SIZE, span * texel.PER_METER)
    small = max(16, round(sharp))
    im = [Image.fromarray(a[..., k]).resize((small, small), Image.BOX if small * FINE == n else Image.LANCZOS) for k in range(4)]
    if small != SIZE:
        im = [i.resize((SIZE, SIZE), Image.BICUBIC) for i in im]
    a = np.clip(np.stack([np.asarray(i) for i in im], -1), 0, 255)
    # A free edge, so that nothing is cut off, and colour under the gaps for the coarser mipmaps.
    al = a[..., 3]
    al[:, :2] = al[:, -2:] = 0
    al[:2] = 0
    rgb = bleed(a[..., :3], al)
    return np.dstack([rgb, al]).clip(0, 255).astype(np.uint8)


def stretch(a):
    """What is empty beside and above the branch would be drawn for nothing: widened to fill the picture, a third at most."""
    n = a.shape[0]
    al = a[..., 3] > 0
    if al.mean() < .02:
        return a
    x = np.nonzero(al.mean(0) > .012)[0]
    y = np.nonzero(al.mean(1) > .012)[0]
    half = max(n / 2 - x[0], x[-1] - n / 2) + n * .012
    half = float(np.clip(half, n * .375, n / 2))
    top = float(np.clip(y[0] - n * .012, 0, n * .25))
    return np.stack([np.asarray(Image.fromarray(a[..., k]).resize((n, n), Image.BILINEAR, box=(n / 2 - half, top, n / 2 + half, n))) for k in range(4)], -1)


def bleed(pre, al):
    """Premultiplied colour and alpha -> colour that goes on past the edges of what is drawn."""
    out = pre / np.maximum(al, 1e-3)[..., None] * 255
    known = al > 24
    c, w = np.where(known[..., None], out, 0), known.astype(np.float32)
    # Box blurs through running sums: wider and wider until every pixel has a colour.
    done = known.copy()
    res = np.where(known[..., None], out, 0)
    for s in (2, 6, 20, 80, 256):
        if done.all():
            break
        sw = box(w, s)
        ok = (sw > 1e-4) & ~done
        for k in range(3):
            v = box(c[..., k], s) / np.maximum(sw, 1e-4)
            res[..., k][ok] = v[ok]
        done |= ok
    return res


def box(a, r):
    p = np.pad(a, ((r + 1, r), (r + 1, r))).cumsum(0).cumsum(1)
    n = 2 * r + 1
    return (p[n:, n:] - p[:-n, n:] - p[n:, :-n] + p[:-n, :-n]) / (n * n)
