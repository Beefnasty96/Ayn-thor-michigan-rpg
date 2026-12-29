"""Draws the garden plants, wild plants and crops: python tools/plants/draw.py [--only=NAME,NAME]

game/textures/plants.webp   a sheet of 8 x 10 pictures, 256 x 256 pixels each: twigs, leaves, flowers (PICTURES below)
game/scripts/plant_pics.gd  their numbers

They are hung on cards by game/scripts/plant_kit.gd, like the branch tips of the trees (tools/trees), and drawn with the same
brushes (tools/trees/leaves.py). What is GREY in a picture takes the colour of the single plant; what has a colour keeps it
(plant.gdshader). A picture grows upwards from the middle of its lower edge.

The number behind each name is how many meters its picture shows, for the limit of 48 pixels per foot.
"""
import math
import os
import sys
import zlib
from multiprocessing import Pool

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "trees"))
import leaves as L
from leaves import Pad, towards, turn, simple, heart, maple, put_leaf, twig

GAME = os.path.join(HERE, "..", "..", "game")
PER_METER = 48 / .3048
COLUMNS, ROWS = 8, 10

GREY = (158, 158, 158)          # becomes the colour of the plant
GREEN = (92, 132, 54)
DEEP = (66, 104, 44)
STEM = (112, 140, 66)
TWIG = np.array((104, 80, 56), float)
YELLOW = (236, 188, 52)


# ---------------------------------------------------------------- brushes

def blade(pad, root, angle, length, width, color, bend=0.0, fold=.86):
    """A blade of grass or a long narrow leaf, bent to one side, one half of it darker."""
    t = np.linspace(0, 1, 9)
    mid = [np.asarray(root, float)]
    for a, b in zip(t[:-1], t[1:]):
        mid.append(mid[-1] + towards(angle + bend * (a + b) / 2) * length * (b - a))
    mid = np.array(mid)
    way = np.gradient(mid, axis=0)
    way /= np.linalg.norm(way, axis=1)[:, None] + 1e-9
    side = np.stack([way[:, 1], -way[:, 0]], 1) * (width / 2 * np.clip(np.sin(np.pi * np.clip(.22 + .80 * t, 0, 1)) ** .7, .02, 1))[:, None]
    c = np.array(color, float)
    pad.poly(np.concatenate([mid + side * 1.35, (mid - side * 1.35)[::-1]]), c * .60)
    pad.poly(np.concatenate([mid + side, (mid - side)[::-1]]), c)
    pad.poly(np.concatenate([mid, (mid - side)[::-1]]), c * fold)
    return mid


def head(pad, at, r, petals, color, eye=YELLOW, tilt=.75, wide=.62, rows=1, eye_r=.30, light=1.0):
    """A flower seen a little from the side."""
    rng = pad.rng
    a0 = rng.uniform(0, math.tau)
    flat = np.array([1, tilt])
    c = np.array(color, float) * light
    for row in range(rows):
        s = r * (1 - .30 * row)
        shape = simple(wide, 0, round_=1)
        for k in range(petals):
            a = a0 + math.tau * (k + .5 * row) / petals + rng.normal(0, .06)
            p = turn(shape * s, -a) * flat + at
            pad.poly(turn(shape * s * 1.08, -a) * flat + at, c * .62)
            pad.poly(p, c * rng.uniform(.88, 1.10) * (1 + .10 * row))
    if eye is not None:
        q = np.array([(math.cos(a), math.sin(a) * tilt) for a in np.linspace(0, math.tau, 13)[:-1]]) * r * eye_r + at
        pad.poly(q, np.array(eye, float) * .72)
        pad.poly((q - at) * .72 + at + (0, r * .05), np.array(eye, float))


def spray(pad, leaf, count, size, ways, shadow=.55):
    """Leaves along twigs, from the back to the front: ways = [points, ...]."""
    rng = pad.rng
    spots = []
    for _ in range(count):
        w = ways[rng.integers(len(ways))]
        t = rng.random() ** .75 * (len(w) - 1)
        k = min(int(t), len(w) - 2)
        o = w[k] + (w[k + 1] - w[k]) * (t - k)
        a = math.atan2(*(w[k + 1] - w[k])) + rng.choice([-1, 1]) * rng.uniform(.15, 1.25)
        tip = o + towards(a) * size
        if math.hypot(tip[0] / .48, (tip[1] - .50) / .485) > 1:
            continue
        spots.append((o, a, rng.random()))
    spots.sort(key=lambda s: s[2])
    for o, a, depth in spots:
        put_leaf(pad, leaf, o, a, size * rng.uniform(.78, 1.12), shadow + (1.08 - shadow) * depth)
    return spots


def fan(pad, n=9, spread=1.30, color=TWIG, reach=.52):
    """The twigs of a branch tip."""
    rng = pad.rng
    top = twig(pad, np.array([0, 0.0]), rng.uniform(-.08, .08), .66, .010, color, rng.uniform(-.2, .2))
    ways = [top]
    for k in range(n):
        s = 1 if k % 2 else -1
        t = .12 + .84 * k / n
        o = top[0] + (top[-1] - top[0]) * t
        ways.append(twig(pad, o, s * (spread - .78 * t) + rng.normal(0, .1), (reach - .22 * t) * rng.uniform(.88, 1.1), .006, color * 1.05, -s * .4))
    return ways


def inside(pad, leaf, size, count=900):
    """A closed surface of leaves: what a dense shrub is like behind its outer twigs. No gaps."""
    rng = pad.rng
    pad.poly([(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)], np.array(leaf["color"], float) * .42)
    for k in range(count):
        depth = k / count
        o = np.array([rng.uniform(-.56, .56), rng.uniform(-.06, 1.02)])
        put_leaf(pad, leaf, o, rng.uniform(-1.9, 1.9), size * rng.uniform(.8, 1.15), .46 + .50 * depth)


def ground(pad, leaf, size, count, top, wide=.47, low=.0):
    """A mound of leaves on stalks, seen from the side; `top(x)`: how high it is at x."""
    rng = pad.rng
    spots = []
    for _ in range(count):
        x = rng.uniform(-wide, wide)
        y = low + (top(x) - low) * rng.random() ** .7
        spots.append((x, y, rng.random() * .6 + .4 * (1 - y)))
    spots.sort(key=lambda s: s[2])
    for x, y, depth in spots:
        a = x / wide * 1.05 + rng.normal(0, .50)
        o = np.array([x, y]) - towards(a) * size * .5
        o[1] = max(o[1], .002)
        put_leaf(pad, leaf, o, a, size * rng.uniform(.8, 1.15), (.50 + .22 * min(1, y / .6)) + .36 * depth)


def mound(high, power=2.4):
    return lambda x: high * (1 - (abs(x) / .5) ** power) ** .5


# ---------------------------------------------------------------- shrubs: a twig, a twig with something on it, and the inside

BOX = dict(kind="simple", color=GREY, wide=.60, round=1, teeth=0, shine=1.15)
HYDRANGEA = dict(kind="simple", color=GREY, wide=.70, teeth=2, ribs=6)
SPIREA = dict(kind="simple", color=GREY, wide=.42, teeth=1)
ROSE = dict(kind="simple", color=GREY, wide=.62, teeth=1)


def boxwood(pad, k):
    spray(pad, BOX, 330, .105, fan(pad, 11))


def privet(pad, k):
    spray(pad, dict(BOX, wide=.44, round=0), 290, .125, fan(pad, 10))


def box_inside(pad, k):
    inside(pad, BOX, .085, 1100)


def hydrangea(pad, k):
    spray(pad, HYDRANGEA, 70, .27, fan(pad, 8))
    if k:
        for x, y, r in ((-.17, .60, .17), (.20, .66, .16), (.01, .84, .15)):
            c = np.array([(226, 142, 176), (150, 158, 218), (224, 214, 160)][pad.rng.integers(2)] if k == 1 else (226, 222, 176), float)
            for q in range(75):
                p = pad.rng.normal(0, .42, 2)
                p *= min(1, 1 / max(1e-6, np.linalg.norm(p)))
                light = .66 + .36 * (q / 75) + .10 * p[1]
                head(pad, np.array([x, y]) + p * r * (1, .86), .036, 4, c, eye=None, tilt=.9, wide=.9, light=light)


def hydrangea_inside(pad, k):
    inside(pad, HYDRANGEA, .22, 260)


def spirea(pad, k):
    ways = fan(pad, 12, 1.15)
    spray(pad, SPIREA, 330, .11, ways)
    if k:
        for w in ways:
            for q in range(26):
                p = w[-1] + pad.rng.normal(0, .030, 2) * (1.5, .8)
                pad.dot(p, .011, np.array((214, 96, 142), float) * pad.rng.uniform(.72, 1.12))


def spirea_inside(pad, k):
    inside(pad, SPIREA, .10, 1000)


def rose(pad, k):
    ways = fan(pad, 9)
    spots = spray(pad, ROSE, 190, .14, ways)
    if k:
        for w in ways[:8]:
            c = np.array((212, 48, 70), float)
            at = w[-1] + pad.rng.normal(0, .02, 2)
            head(pad, at, .075, 7, c, eye=None, wide=.9, rows=3)
            pad.dot(at, .012, c * .7)


def rose_inside(pad, k):
    inside(pad, ROSE, .12, 720)


def needles(pad, sides, long, needle, width, wide_twig, tips=1.16, droop=.35, flat=False):
    """A twig of a conifer with gaps between its side twigs, so that one sees what it is made of."""
    rng = pad.rng
    c = np.array(GREY, float)
    bark = np.array((112, 86, 62), float)
    main = twig(pad, np.array([0, 0.0]), rng.uniform(-.05, .05), .90, .012, bark, rng.uniform(-.12, .12))
    lines = [(main, 1.0)]
    for q in range(sides):
        for s in (-1, 1):
            t = .06 + .84 * (q + rng.uniform(.1, .5)) / sides
            i = min(int(t * 5), 4)
            o = main[i] + (main[i + 1] - main[i]) * (t * 5 - i)
            l = long * math.sin(math.pi * min(1, .28 + .74 * t)) ** .8 * rng.uniform(.82, 1.08)
            a = s * (1.10 - .45 * t)
            w = twig(pad, o, a, l, .006, bark, -s * droop)
            lines.append((w, rng.random()))
            if l > .2:
                for u, z in ((2, s), (3, -s)):
                    lines.append((twig(pad, w[u], a + z * .7, l * .42, .005, bark, -z * .3), rng.random()))
    lines.sort(key=lambda e: e[1])
    for w, depth in lines:
        total = sum(np.linalg.norm(b - a) for a, b in zip(w[:-1], w[1:]))
        n = int(total / .0105)
        for q in range(n):
            t = q / n * 4.999
            i = int(t)
            o = w[i] + (w[i + 1] - w[i]) * (t - i)
            along = math.atan2(*(w[i + 1] - w[i]))
            light = (.62 + .44 * depth) * (tips if q > n * .72 else 1)
            for s in (-1, 1):
                a = along + s * rng.uniform(*((.7, 1.1) if not flat else (.25, .5)))
                col = c * light * rng.uniform(.82, 1.12) * (1.08 if s > 0 else .86)
                L.needle(pad, o, a, needle * rng.uniform(.8, 1.1), col * .55, width * 1.7)
                L.needle(pad, o, a, needle * rng.uniform(.8, 1.05), col, width)
    return lines


def yew(pad, k):
    lines = needles(pad, 7, .40, .062, .0095, 1)
    if k:
        for w, _ in lines[::2]:
            pad.dot(w[3], .020, (204, 44, 40))


def needles_inside(pad, k):
    rng = pad.rng
    pad.poly([(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)], np.array(GREY, float) * .40)
    for q in range(420):
        o = np.array([rng.uniform(-.56, .56), rng.uniform(-.06, 1.0)])
        a = rng.uniform(-1.2, 1.2)
        light = .48 + .46 * q / 420
        for t in np.linspace(0, .13, 14):
            for s in (-1, 1):
                L.needle(pad, o + towards(a) * t, a + s * rng.uniform(.6, 1.1), .034, np.array(GREY, float) * light * rng.uniform(.8, 1.15), .0050)


def arborvitae(pad, k):
    needles(pad, 9, .42, .034, .016, 1, 1.22, .55, True)


def spruce(pad, k):
    needles(pad, 8, .38, .046, .0085, 1, 1.25)


# ---------------------------------------------------------------- perennials

def hosta(pad, k):
    """One leaf: plain, with a pale edge, with a pale middle."""
    shape = heart(0, .98) * (.92, .86) + (0, .12)
    c = np.array(GREY, float)
    edge, inner = c, c
    cream = np.array((226, 222, 150), float)
    if k == 1:
        edge = cream
    if k == 2:
        inner = cream * (.93, .98, .82)
    pad.line([(0, 0), (0, .2)], .035, np.array((150, 172, 104), float) * .9)
    pad.poly(shape * (1.02, 1.01), edge * .62)
    pad.poly(shape, edge)
    small = (shape - (0, .52)) * (.76, .80) + (0, .52)
    pad.poly(small, inner)
    # Ribs that run in bows from the stalk to the tip, each with a light and a dark side.
    for j in range(-6, 7):
        f = j / 6.6
        t = np.linspace(0, 1, 14)
        w = np.interp(t, [0, .10, .30, .5, .75, 1], [.02, .24, .41, .39, .22, 0])
        p = np.stack([f * w, .13 + .85 * t], 1)
        tone = edge if abs(f) > .74 else inner
        pad.line(p, .009, tone * .78)
        pad.line(p + (.010, 0), .007, tone * 1.13)
    shade_half(pad, .86)


def shade_half(pad, f):
    """The left half of a leaf is darker, as it is folded along the middle."""
    a = np.asarray(pad.im).astype(np.float32)
    a[:, :a.shape[1] // 2, :3] *= f
    pad.im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    pad.d = L.ImageDraw.Draw(pad.im)


def hosta_bloom(pad, k):
    for x in (-.24, .0, .22):
        a = x * .5
        root = np.array([x * .5, 0])
        w = twig(pad, root, a, .92 - abs(x) * .4, .013, np.array(STEM, float), x * .5)
        for q in range(15):
            t = .45 + .52 * q / 15
            i = min(int(t * 5), 4)
            o = w[i] + (w[i + 1] - w[i]) * (t * 5 - i)
            s = 1 if q % 2 else -1
            put_leaf(pad, dict(kind="simple", color=(176, 146, 206), wide=.42, teeth=0), o, a + s * 1.9, .085 * (1.2 - .6 * t), pad.rng.uniform(.8, 1.1))


def patch(leaf, size, count, high):
    def go(pad):
        ground(pad, leaf, size, count, mound(high))
    return go


def scatter(pad, n, high, low=.36):
    """Where the flowers of a clump are, from the back to the front."""
    rng = pad.rng
    out = []
    for _ in range(n * 30):
        if len(out) >= n:
            break
        x = rng.uniform(-.40, .40)
        y = rng.uniform(low, 1) * (mound(high)(x))
        if all(math.hypot(x - p[0], y - p[1]) > .30 / math.sqrt(n) for p in out):
            out.append((x, y))
    return [np.array(p) for p in sorted(out, key=lambda p: -p[1])]


PETAL = (172, 172, 172)


def petunia(pad, k):
    ground(pad, dict(kind="simple", color=GREEN, wide=.55, teeth=0, round=1), .14, 210, mound(.80))
    for p in scatter(pad, 17, .88):
        head(pad, p, .088, 5, PETAL, eye=(222, 206, 130), wide=1.0, eye_r=.20, tilt=pad.rng.uniform(.65, .95))


def marigold(pad, k):
    ground(pad, dict(kind="simple", color=DEEP, wide=.30, teeth=2), .15, 250, mound(.78))
    for p in scatter(pad, 13, .90, .45):
        head(pad, p, .082, 11, PETAL, eye=None, wide=.62, rows=3, tilt=pad.rng.uniform(.6, .9))
        pad.dot(p + (0, .008), .014, np.array(PETAL) * .8)


def geranium(pad, k):
    ground(pad, dict(kind="maple", color=GREEN, depth=.16, teeth=1), .20, 90, mound(.66))
    for p in scatter(pad, 7, .88, .75):
        pad.line([(p[0] * .5, .2), p], .009, STEM)
        for _ in range(24):
            q = pad.rng.normal(0, .034, 2)
            head(pad, p + q, .034, 5, PETAL, eye=None, wide=.8, light=.72 + .32 * pad.rng.random())


def daisies(pad, k):
    ground(pad, dict(kind="simple", color=GREEN, wide=.28, teeth=1), .20, 130, mound(.55))
    for p in scatter(pad, 12, .92, .55):
        pad.line([(p[0] * .6, .1), p], .0075, STEM)
        head(pad, p, .080, 13, PETAL, eye=(222, 172, 44), wide=.36, tilt=pad.rng.uniform(.5, .9), eye_r=.32)


def coneflower(pad, k):
    ground(pad, dict(kind="simple", color=DEEP, wide=.36, teeth=1), .25, 80, mound(.55))
    for p in scatter(pad, 9, .95, .62):
        pad.line([(p[0] * .5, .1), p], .010, np.array(STEM) * .95)
        for a in np.linspace(-1.25, 1.25, 9):
            put_leaf(pad, dict(kind="simple", color=PETAL, wide=.34, teeth=0), p, math.pi + a * 1.05, .098, pad.rng.uniform(.82, 1.08))
        for q in range(26):
            o = pad.rng.uniform(-1, 1, 2) * (.028, .020)
            pad.dot(p + (0, .012) + o, .0075, np.array((176, 92, 36)) * pad.rng.uniform(.6, 1.2))


def salvia(pad, k):
    ground(pad, dict(kind="simple", color=(104, 134, 78), wide=.32, teeth=1), .15, 190, mound(.52))
    for j in range(17):
        x = pad.rng.uniform(-.30, .30)
        top = np.array([x * 1.35, .60 + .36 * pad.rng.random() * (1 - abs(x))])
        root = np.array([x, .22])
        pad.line([root, top], .008, STEM)
        for t in np.linspace(.30, 1, 24):
            for s in (-1, 0, 1):
                pad.dot(root + (top - root) * t + (s * .013 * (1.3 - t), 0), .0085, np.array(PETAL) * pad.rng.uniform(.66, 1.05))


def fountain(pad, k):
    """Ornamental grass: bows of thin blades, with foxtails, feathers or a mist of seeds."""
    rng = pad.rng
    n = 105
    for q in range(n):
        d = q / n
        a = rng.normal(0, .26 if k == 1 else .40)
        blade(pad, (a * .09, 0), a * .55, rng.uniform(.52, .90 if k != 1 else .80), .017, np.array(GREY) * (.55 + .52 * d), a * (1.9 if k != 1 else .7))
    seed = np.array([(206, 178, 132), (214, 186, 128), (190, 142, 128)][k], float)
    for q in range([13, 11, 22][k]):
        a = rng.normal(0, .24 if k != 1 else .10)
        m = blade(pad, (a * .08, 0), a * .6, rng.uniform(.74, .97), .007, np.array((176, 168, 96)), a * 1.1)
        if k == 2:
            for _ in range(60):
                t = rng.integers(4, 9)
                pad.dot(m[t] + rng.normal(0, .034, 2), .0045, seed * rng.uniform(.7, 1.15))
            continue
        for t in np.linspace(.62 if k == 0 else .55, 1, 40):
            i = min(int(t * 8), 7)
            o = m[i] + (m[i + 1] - m[i]) * (t * 8 - i)
            w = math.sin(math.pi * min(1, .12 + (t - .55) / .5)) * (.052 if k == 0 else .034)
            for s in (-1, 1):
                L.needle(pad, o, math.atan2(*(m[i + 1] - m[i])) + s * rng.uniform(.3, .9), w, seed * rng.uniform(.68, 1.12), .0055)


# ---------------------------------------------------------------- weeds and wild plants

def weed(pad, k):
    rng = pad.rng
    if k == 0:                                      # crabgrass and what else comes up
        for q in range(46):
            a = rng.normal(0, .55)
            blade(pad, (a * .06, 0), a * .7, rng.uniform(.45, .92), .036, np.array((124, 150, 74)) * (.58 + .5 * q / 46), a * .9)
    elif k == 1:                                    # plantain with its spikes
        for q in range(17):
            a = rng.normal(0, .75)
            put_leaf(pad, dict(kind="simple", color=(100, 138, 62), wide=.44, teeth=0, ribs=4), (a * .03, 0), a, rng.uniform(.5, .74), .6 + .45 * q / 17)
        for a in (-.28, -.05, .16, .34):
            m = blade(pad, (a * .1, 0), a, .88, .012, STEM, a * .3)
            for t in range(5, 9):
                for _ in range(16):
                    pad.dot(m[t] + rng.normal(0, .012, 2), .009, np.array((128, 112, 66)) * rng.uniform(.75, 1.15))
    else:                                           # clover
        ground(pad, dict(kind="heart", color=(96, 142, 66), teeth=0, long=1.0), .17, 110, mound(.62))
        for p in scatter(pad, 6, .92, .8):
            pad.line([(p[0] * .7, .1), p], .010, STEM)
            for _ in range(46):
                pad.dot(p + rng.normal(0, .028, 2), .014, np.array((228, 214, 222)) * rng.uniform(.72, 1.05))


def dandelion(pad, k):
    rng = pad.rng
    if k == 0:                                      # one leaf with its teeth
        right = [(0, 0), (.03, .08)]
        for j in range(6):
            t = .12 + .125 * j
            w = .07 + .16 * math.sin(math.pi * (.15 + .75 * j / 6))
            right += [(w * .35, t), (w * 1.25, t + .015), (w * .75, t + .085)]
        right += [(.13, .90), (0, 1)]
        shape = L.mirror(right) * (1.35, .98)
        c = np.array((92, 138, 54), float)
        pad.poly(shape * 1.0 + (0, .005), c * .6)
        pad.poly((shape - (0, .5)) * (.90, .975) + (0, .5), c)
        shade_half(pad, .86)
        pad.line([(0, 0), (0, .92)], .030, (164, 174, 112))
        return
    for x, y, what in ((-.20, .70, 0), (.06, .86, 1), (.24, .58, 0)):
        blade(pad, (x * .15, 0), x * .55, y * .98, .022, (156, 160, 96), x * .7)
        p = np.array([x, y])
        if what == 0:
            head(pad, p, .125, 17, (240, 196, 34), eye=(236, 170, 26), wide=.26, rows=3, tilt=.62)
        else:
            for a in np.linspace(0, math.tau, 46):
                r = .105 * rng.uniform(.7, 1.05)
                L.needle(pad, p, a, r, (206, 206, 196), .006)
                pad.dot(p + towards(a) * r, .011, (226, 226, 218))
            pad.dot(p, .018, (150, 130, 92))


def grass(pad, k):
    """A tuft of grass; the second kind has some seeds on it."""
    rng = pad.rng
    n = 84
    for q in range(n):
        d = q / n
        x = rng.uniform(-.22, .22)
        a = x * 1.7 + rng.normal(0, .24)
        long = rng.uniform(.42, .94) * (1 - .55 * abs(x))
        blade(pad, (x, -.01), a * .6, long, .026 if k != 1 else .021, np.array(GREY) * (.52 + .56 * d), a * rng.uniform(.3, 1.4))
    if k == 1:
        for q in range(8):
            x = rng.uniform(-.17, .17)
            m = blade(pad, (x, 0), x * 1.0, rng.uniform(.78, .97), .008, (158, 156, 92), x)
            for _ in range(26):
                t = rng.integers(6, 9)
                pad.dot(m[t] + rng.normal(0, .015, 2) * (1, 1.6), .0065, np.array((172, 156, 98)) * rng.uniform(.7, 1.1))


def reeds(pad, k):
    rng = pad.rng
    n = 44
    for q in range(n):
        d = q / n
        x = rng.uniform(-.22, .22)
        a = x * .9 + rng.normal(0, .10)
        blade(pad, (x, -.01), a * .5, rng.uniform(.55, .97), .020, np.array(GREY) * (.52 + .56 * d), a * rng.uniform(.2, 1.8))
    for q in range([4, 5, 0][k]):                      # the third kind is only leaves
        x = rng.uniform(-.26, .26)
        y = rng.uniform(.70, .90)
        if k == 1:                                  # cattails
            top = np.array([x * 1.15, y])
            pad.line([(x, 0), top + (0, .09)], .007, (150, 146, 84))
            pad.line([top - (0, .13), top], .030, (76, 48, 30))
            pad.line([top - (-.004, .125), top - (-.004, .005)], .012, (118, 78, 48))
        else:                                       # reed canary grass
            m = blade(pad, (x, 0), x * .3, y + .06, .006, (176, 164, 104), x * .6)
            for _ in range(44):
                t = rng.integers(6, 9)
                pad.dot(m[t] + rng.normal(0, .009, 2) * (1, 2.6), .0060, np.array((160, 144, 94)) * rng.uniform(.66, 1.1))


def wheat(pad, k):
    rng = pad.rng
    for q in range(26):
        x = rng.uniform(-.34, .34)
        a = x * .25 + rng.normal(0, .05)
        light = .56 + .48 * q / 26
        if q % 2 == 0:
            blade(pad, (x, rng.uniform(.1, .4)), a + rng.choice([-1, 1]) * .5, .30, .016, np.array(GREY) * light, rng.uniform(-1, 1))
        m = blade(pad, (x, 0), a, rng.uniform(.74, .86), .010, np.array(GREY) * light, a + rng.normal(0, .25))
        o, way = m[-1], math.atan2(*(m[-1] - m[-2]))
        for j in range(8):
            p = o + towards(way) * j * .0145
            for s in (-1, 1):
                put_leaf(pad, dict(kind="simple", color=np.array(GREY) * 1.12, wide=.5, teeth=0), p, way + s * .42, .034, light * 1.05)
                L.needle(pad, p, way + s * .16, .085, np.array(GREY) * light * 1.16, .0030)


def fern(pad, k):
    """One frond: narrow side leaves all along the stalk, each with its own lobes, the longest ones low down."""
    c = np.array(GREY, float)
    bend = .10 if k else -.10
    at = lambda t: np.array([bend * t * t, t * .985])
    n = 17
    for q in range(n):
        t = .10 + .84 * q / (n - 1)
        long = .36 * np.interp(t, [.10, .20, .34, .60, .85, 1], [.66, .92, 1, .74, .34, .10]) * pad.rng.uniform(.94, 1.05)
        for s in (-1, 1):
            a = s * (1.30 - .45 * t)
            u = np.linspace(0, 1, 41)
            lobes = .62 + .38 * np.abs(np.sin(np.pi * u * 7))
            w = .030 * np.interp(t, [.1, .5, 1], [1, .92, .5]) * (1.05 - .80 * u ** 1.6) * lobes
            line = np.array([at(t) + towards(a - s * .22 * v) * long * v for v in u])
            side = np.array([(math.cos(a), -math.sin(a))]) * w[:, None]
            tone = c * (.80 + .26 * t) * pad.rng.uniform(.92, 1.08)
            pad.poly(np.concatenate([line + side * 1.22, (line - side * 1.22)[::-1]]), tone * .60)
            pad.poly(np.concatenate([line + side, line[::-1]]), tone * (1.12 if s < 0 else .90))
            pad.poly(np.concatenate([line, (line - side)[::-1]]), tone * (1.12 if s > 0 else .90))
            pad.line(line, .0045, c * .70)
    pad.line([at(t) for t in np.linspace(0, 1, 8)], .012, (136, 134, 76))


def wild(pad, k):
    """What blooms in meadows and at the roads in July: the petals of the first take the colour of the plant."""
    rng = pad.rng
    low = {0: dict(wide=.30), 1: dict(wide=.24, teeth=2), 2: dict(wide=.24), 3: dict(wide=.45), 4: dict(wide=.5)}[k]
    for q in range(24):
        a = rng.normal(0, .5)
        blade(pad, (a * .2, 0), a * .7, rng.uniform(.25, .52), .020, np.array((110, 140, 66)) * rng.uniform(.6, 1.05), a)
    tops = [np.array([x + rng.normal(0, .03), y]) for x, y in ((-.30, .68), (-.12, .86), (.08, .72), (.26, .90), (.36, .58), (-.02, .56))]
    for p in tops:
        root = np.array([p[0] * .35, 0])
        mid = (root + p) / 2 + (p[0] * .15, 0)
        pad.line(L_curve(root, mid, p), .009, np.array(STEM) * .92)
        for j in range(5):
            o = root + (p - root) * (.18 + .13 * j)
            put_leaf(pad, dict(kind="simple", color=(98, 134, 60), **{"teeth": 0, **low}), o, rng.choice([-1, 1]) * rng.uniform(.6, 1.2), .15 - .012 * j, rng.uniform(.7, 1.05))
        if k == 0:                                  # daisies and their kin
            head(pad, p, .080, 12, PETAL, eye=(216, 166, 40), wide=.38, tilt=rng.uniform(.5, .85), eye_r=.32)
        elif k == 1:                                # Queen Anne's lace
            for j in range(15):
                a = (j / 14 - .5) * 2
                q = p + (a * .095, .030 - .035 * a * a)
                pad.line([p - (0, .05), q], .0045, STEM)
                for _ in range(11):
                    pad.dot(q + rng.normal(0, .011, 2) * (1, .6), .0068, np.array((236, 236, 214)) * rng.uniform(.78, 1.04))
        elif k == 2:                                # goldenrod
            for j in range(9):
                o = p - (0, .030 * j)
                s = 1 if j % 2 else -1
                for u in np.linspace(0, 1, 15):
                    q = o + (s * u * (.035 + .012 * j), .03 * u - .05 * u * u)
                    pad.dot(q + rng.normal(0, .005, 2), .0085, np.array((232, 184, 38)) * rng.uniform(.74, 1.08))
        elif k == 3:                                # black-eyed Susan
            head(pad, p, .088, 11, (240, 178, 30), eye=(74, 42, 26), wide=.44, tilt=rng.uniform(.55, .85), eye_r=.30)
        else:                                       # knapweed, clover, bergamot
            for _ in range(50):
                a = rng.normal(0, .8)
                L.needle(pad, p - (0, .012), a, rng.uniform(.035, .066), np.array((176, 104, 186)) * rng.uniform(.70, 1.12), .0075)
            pad.dot(p - (0, .018), .020, (96, 116, 62))


def L_curve(a, b, c, n=8):
    t = np.linspace(0, 1, n)[:, None]
    return a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t ** 2


# ---------------------------------------------------------------- crops

def long_leaf(pad, k):
    """The blade of corn and its kind, with a pale rib; the lower edge is where it holds on to the stalk."""
    c = np.array(GREY, float)
    t = np.linspace(0, 1, 16)
    w = .30 * np.interp(t, [0, .12, .35, .6, .85, 1], [.62, .92, 1, .84, .42, 0]) * (1 + .10 * np.sin(t * 24))
    p = np.stack([w, t * .99], 1)
    pad.poly(L.mirror(p), c * .62)
    pad.poly(L.mirror(p * (.93, .985)), c)
    for j in (-.7, -.45, -.22, .22, .45, .7):
        pad.line(np.stack([w * j, t * .97], 1), .010, c * (.86 if j < 0 else 1.10))
    shade_half(pad, .84)
    pad.line([(0, 0), (0, .94)], .036, np.array((178, 190, 128)))


def clip(pad, outline):
    """Wipes away what was drawn past the edge of a leaf."""
    m = Image.new("L", pad.im.size, 0)
    L.ImageDraw.Draw(m).polygon(pad.xy(outline), fill=255)
    pad.im.putalpha(L.Image.fromarray(np.minimum(np.asarray(pad.im)[..., 3], np.asarray(m))))
    pad.d = L.ImageDraw.Draw(pad.im)


def broad_leaf(pad, k):
    shape = [lambda: heart(1, 1.05) * (.98, .97), lambda: maple(.22, 1) * (.86, .98), lambda: simple(.52, 0, flip=True) * (1.1, .98)][k]()
    c = np.array(GREY, float)
    shape = shape + (0, .01)
    pad.poly(shape, c * .60)
    pad.poly((shape - (0, .5)) * (.95, .965) + (0, .5), c)
    shade_half(pad, .85)
    pale = np.array([(168, 180, 116), (168, 180, 116), (186, 170, 130)][k], float)
    pad.line([(0, 0), (0, .93)], .026 if k != 2 else .045, pale)
    n = 6 if k != 2 else 9
    for j in range(n):
        t = .12 + .72 * j / n
        r = (.34 if k == 0 else .36 if k == 1 else .20) * math.sin(math.pi * min(1, .32 + .68 * t))
        for s in (-1, 1):
            pad.line([(0, t), (s * r * .55, t + .09), (s * r, t + .20)], .012, c * (1.16 if s > 0 else 1.0))
    clip(pad, shape)


def cabbage(pad, k):
    c = np.array(GREY, float)
    a = np.linspace(0, math.tau, 60)
    r = .47 * (1 + .035 * np.sin(a * 11) + .02 * np.sin(a * 17 + 1))
    p = np.stack([np.sin(a) * r, .5 - np.cos(a) * r], 1)
    pad.poly(p, c * .66)
    pad.poly((p - (0, .5)) * .94 + (0, .5), c * 1.02)
    for j in range(-4, 5):
        f = j * .24
        for q in range(3):
            pad.line(L_curve(np.array([0, .04]), np.array([f * .25, .4]), np.array([f * .42, .92 - abs(f) * .32])), .022 - .006 * q, (np.array((206, 218, 188)) if q else c * .84))
    pad.line([(0, .02), (0, .85)], .045, (212, 222, 194))


def corn_top(pad, k):
    rng = pad.rng
    for q in range(12):
        a = rng.normal(0, .30)
        m = blade(pad, (0, .0), a * .5, rng.uniform(.6, .97), .012, (164, 146, 84), a * 1.6)
        for t in np.linspace(.3, 1, 30):
            i = min(int(t * 8), 7)
            o = m[i] + (m[i + 1] - m[i]) * (t * 8 - i)
            pad.poly(turn(simple(.4, 0) * .040, -(a + rng.choice([-1, 1]) * .5)) + o, np.array((172, 142, 80)) * rng.uniform(.68, 1.12))


def ear(pad, k):
    """An ear of corn in its husk, with the silk."""
    for q in range(7):
        a = (q / 6 - .5) * .5
        put_leaf(pad, dict(kind="simple", color=(142, 168, 82), wide=.40, teeth=0, ribs=0), (0, .02), a, .80 - abs(a) * .3, .72 + .06 * q)
    for q in range(60):
        a = pad.rng.normal(0, .7)
        blade(pad, (pad.rng.normal(0, .035), .74), a, pad.rng.uniform(.12, .24), .013, np.array((150, 84, 46)) * pad.rng.uniform(.7, 1.3), a * 1.4)


def sunflower(pad, k):
    c = np.array([0, .5])
    for row, (r, n, f) in enumerate(((.49, 21, .84), (.44, 19, 1.02))):
        for q in range(n):
            a = math.tau * (q + .5 * row) / n + pad.rng.normal(0, .05)
            put_leaf(pad, dict(kind="simple", color=(242, 184, 30), wide=.38, teeth=0), c + towards(a) * r * .34, a, r * .66 * pad.rng.uniform(.9, 1.06), f)
    for r, col in ((.235, (92, 58, 26)), (.20, (120, 78, 32)), (.12, (78, 62, 28))):
        pad.poly([c + towards(a) * r for a in np.linspace(0, math.tau, 24)], col)
    for q in range(230):
        a = q * 2.39996
        pad.dot(c + towards(a) * .22 * math.sqrt(q / 230), .0085, np.array((150, 98, 38)) * (1.15 - .5 * (q < 70)) * pad.rng.uniform(.7, 1.1))


def sorghum(pad, k):
    pad.line([(0, 0), (0, .5)], .035, (150, 160, 90))
    for q in range(430):
        y = q / 430
        t = 1 - y
        w = .26 * math.sin(math.pi * min(1, .14 + .80 * t)) ** .8
        pad.dot(np.array([pad.rng.uniform(-w, w), .16 + .78 * t]), .021, np.array((168, 84, 44)) * pad.rng.uniform(.62, 1.15))


def soy(pad, k):
    ground(pad, dict(kind="simple", color=GREY, wide=.72, teeth=0, ribs=5), .19, 175, mound(.96))


def potato(pad, k):
    ground(pad, dict(kind="simple", color=GREY, wide=.62, teeth=0, ribs=5), .17, 190, mound(.86))
    for p in scatter(pad, 6, .95, .85):
        for _ in range(3):
            head(pad, p + pad.rng.normal(0, .03, 2), .042, 5, (222, 208, 236), eye=YELLOW, wide=.9)


def alfalfa(pad, k):
    rng = pad.rng
    for q in range(24):
        x = rng.uniform(-.30, .30)
        a = x * .7 + rng.normal(0, .08)
        m = blade(pad, (x * .6, 0), a, rng.uniform(.62, .90), .010, STEM, a * .3)
        light = .58 + .48 * q / 24
        for j in range(17):
            t = .16 + .80 * j / 17
            i = min(int(t * 8), 7)
            o = m[i] + (m[i + 1] - m[i]) * (t * 8 - i)
            for s in (-.7, 0, .7):
                put_leaf(pad, dict(kind="simple", color=GREY, wide=.46, teeth=0), o, a + (1 if j % 2 else -1) * .9 + s, .070, light)
        if q % 2:
            for _ in range(34):
                pad.dot(m[-1] + rng.normal(0, .014, 2) * (1, 1.7), .0095, np.array((142, 96, 190)) * rng.uniform(.7, 1.15))


def blueberry(pad, k):
    spots = spray(pad, dict(kind="simple", color=GREY, wide=.50, teeth=0), 230, .135, fan(pad, 10))
    for o, a, d in spots[-24:]:
        for _ in range(4):
            pad.dot(o + pad.rng.normal(0, .022, 2), .0165, np.array((84, 100, 168)) * pad.rng.uniform(.75, 1.15))


def grapes(pad, k):
    spray(pad, dict(kind="maple", color=GREY, depth=.26, teeth=2, three=True), 130, .19, fan(pad, 9))
    for x in (-.16, .13):
        for q in range(62):
            t = q / 62
            pad.dot(np.array([x + pad.rng.normal(0, .034 * (1.1 - .8 * t)), .44 - .22 * t]), .019, np.array((84, 54, 104)) * pad.rng.uniform(.66, 1.18))


# ---------------------------------------------------------------- the sheet

# ---------------------------------------------------------------- the floor of the woods, and tall wild flowers

def forest(pad, k):
    rng = pad.rng
    if k == 0:                                      # trillium: three leaves, three petals
        for x, y in ((-.24, .50), (.22, .44), (.02, .70), (-.05, .34)):
            pad.line([(x * .5, 0), (x, y)], .013, (120, 120, 72))
            for a in (-1.45, 1.45, .15 if x < 0 else -.15):
                put_leaf(pad, dict(kind="simple", color=(84, 134, 58), wide=.74, teeth=0, ribs=4), (x, y), a + rng.normal(0, .1), .25, rng.uniform(.80, 1.05))
            p = np.array([x, y + .10])
            pad.line([(x, y), p], .010, STEM)
            head(pad, p, .115, 3, (238, 236, 226), eye=(228, 190, 70), wide=.80, tilt=.72, eye_r=.20)
    elif k == 1:                                    # mayapple: umbrellas
        for x, y, r in ((-.22, .56, .28), (.20, .70, .31), (.02, .40, .24)):
            pad.line([(x * .6, 0), (x, y)], .016, (132, 160, 88))
            for q in range(9):
                a = (q / 8 - .5) * 3.5
                put_leaf(pad, dict(kind="simple", color=(96, 146, 64), wide=.46, teeth=1, ribs=3), (x, y + .02), a, r * (1 - .16 * abs(math.cos(a))), .74 + .30 * abs(q - 4) / 4)
        head(pad, np.array([.05, .36]), .060, 7, (240, 238, 226), wide=.7, tilt=.8)
    elif k == 2:                                    # bunchberry
        for x, y in ((-.30, .30), (.30, .34), (-.10, .50), (.14, .56), (.0, .24)):
            pad.line([(x * .7, 0), (x, y)], .016, (120, 116, 72))
            for q in range(6):
                put_leaf(pad, dict(kind="simple", color=(82, 134, 60), wide=.62, teeth=0, ribs=4), (x, y), (q - 2.5) * .66, .23, .72 + .06 * q)
            for q in range(11):
                pad.dot(np.array([x, y + .05]) + rng.normal(0, .026, 2), .026, np.array((212, 52, 40)) * rng.uniform(.75, 1.12))
    else:                                           # pink lady's slipper
        for q in range(5):
            put_leaf(pad, dict(kind="simple", color=(96, 142, 70), wide=.40, teeth=0, ribs=5), (0, .01), (q - 2) * .52, .50, .70 + .07 * q)
        for x, y in ((-.13, .72), (.15, .84)):
            m = blade(pad, (x * .3, 0), x * .9, y, .012, (126, 146, 84), x * .4)
            p = m[-1]
            for a in (-1.9, 1.9, .2):
                put_leaf(pad, dict(kind="simple", color=(150, 104, 92), wide=.30, teeth=0), p, a, .12, .95)
            a = np.linspace(0, math.tau, 20)
            shell = np.stack([np.sin(a) * .058, -np.cos(a) * .080 - .070], 1) + p
            pad.poly(shell * 1.0, (168, 82, 112))
            pad.poly((shell - p) * (.80, .84) + p + (.004, -.010), (226, 138, 164))
            pad.line([p - (0, .02), p - (0, .13)], .008, (172, 84, 112))


def mushrooms(pad, k):
    rng = pad.rng
    cap = [(176, 124, 74), (206, 54, 38)][k]
    for x, y, r in ((-.24, .38, .15), (.22, .30, .13), (.02, .66, .24), (-.36, .18, .09), (.38, .16, .08)):
        root = np.array([x * .8, 0])
        p = np.array([x, y])
        w = r * .22
        pad.poly([root - (w * 1.2, 0), root + (w * 1.2, 0), p + (w * .8, 0), p - (w * .8, 0)], (190, 180, 156))
        pad.poly([root - (w * 1.2, 0), root - (w * .1, 0), p - (w * .1, 0), p - (w * .8, 0)], (226, 218, 196))
        a = np.linspace(-math.pi / 2, math.pi / 2, 15)
        dome = np.stack([np.sin(a) * r, np.cos(a) * r * .78], 1)
        rim = np.stack([np.sin(a[::-1]) * r, -np.cos(a[::-1]) * r * .16], 1)
        c = np.array(cap, float)
        pad.poly(np.concatenate([dome, rim]) + p, c * .66)
        pad.poly(np.concatenate([dome * (.96, .97), rim * (.9, .1)]) + p, c)
        pad.poly(dome * (.55, .72) + p + (-r * .22, r * .14), c * 1.18)
        if k:
            for _ in range(9):
                b = rng.uniform(-1.1, 1.1)
                h = rng.uniform(.25, .85)
                pad.dot(p + (math.sin(b) * r * h, math.cos(b) * r * .74 * h), r * .075, (238, 230, 212))


def sapling(pad, k):
    """A young maple in the shade of the others."""
    rng = pad.rng
    m = blade(pad, (0, 0), rng.uniform(-.05, .05), .72, .016, (112, 92, 68), .15)
    leaves_ = []
    for q in range(6):
        o = m[min(3 + q, 8)]
        for s in (-1, 1):
            a = s * rng.uniform(.75, 1.15)
            e = o + towards(a) * rng.uniform(.03, .15 - .012 * q)
            pad.line([o, e], .008, (132, 100, 72))
            leaves_.append((e, a * 1.2, .27 - .014 * q))
            if q % 2 == 0:
                leaves_.append((o, s * rng.uniform(1.5, 2.0), .22))
        leaves_.append((o, rng.uniform(-.5, .5), .21))
    leaves_ += [(m[-1], .75, .20), (m[-1], -.75, .20), (m[-1], 0, .23)]
    for q, (e, a, r) in enumerate(leaves_):
        put_leaf(pad, dict(kind="maple", color=GREY, depth=.24, teeth=1), e, a, r, .66 + .40 * q / len(leaves_))


def bracken(pad, k):
    """One frond: a wide triangle of smaller ones."""
    c = np.array(GREY, float)
    pad.line([(0, 0), (0, .96)], .015, (150, 138, 84))
    for q in range(9):
        t = .24 + .70 * q / 8
        long = .50 * (1.03 - t) / .79 + .03
        for s in (-1, 1):
            a = s * (1.36 - .50 * t)
            root = np.array([0, t])
            for u in np.linspace(.06, 1, max(4, round(long * 34))):
                o = root + towards(a - s * .15 * u) * long * u
                r = .105 * (long / .5) ** .5 * (1.08 - .85 * u)
                for z in (-1, 1):
                    put_leaf(pad, dict(kind="simple", color=c, wide=.36, teeth=0, ribs=0), o, a + z * 1.15, r, (.76 + .22 * t) * (1.08 if z * s < 0 else .90))
            pad.line([root, root + towards(a - s * .08) * long * .95], .006, c * .72)


def sedge(pad, k):
    """Thin and soft, falling to all sides."""
    rng = pad.rng
    for q in range(150):
        d = q / 150
        a = rng.normal(0, .55)
        blade(pad, (a * .10, 0), a * .45, rng.uniform(.45, .86), .0125, np.array(GREY) * (.52 + .56 * d), a * rng.uniform(1.4, 2.8))


def horsetail(pad, k):
    rng = pad.rng
    c = np.array(GREY, float)
    for x, high in ((-.26, .66), (.24, .74), (-.05, .94), (.10, .52), (-.38, .46), (.38, .50)):
        root = np.array([x * .8, 0])
        pad.line([root, (x, high)], .013, c * .82)
        n = round(high * 13)
        for q in range(2, n):
            t = q / n
            o = root + (np.array([x, high]) - root) * t
            for s in np.linspace(-1, 1, 9):
                L.needle(pad, o, s * 1.25, .155 * (1.12 - t) * (.75 + .25 * abs(s)), c * rng.uniform(.82, 1.14), .0055)
            pad.dot(o, .010, (92, 76, 56))


def tall_wild(pad, k):
    """Milkweed, aster, Joe-Pye weed, cardinal flower, lupine, jewelweed."""
    rng = pad.rng
    count = [3, 6, 3, 3, 4, 6][k]
    leaf = [dict(color=(108, 144, 82), wide=.46), dict(color=(96, 130, 62), wide=.24), dict(color=(88, 126, 58), wide=.34, teeth=2), dict(color=(84, 126, 58), wide=.30, teeth=1),
            dict(color=(92, 136, 66), wide=.22), dict(color=(112, 154, 72), wide=.52, teeth=1)][k]
    for j in range(count):
        x = ((j + .5) / count - .5) * .72 + rng.normal(0, .03)
        y = rng.uniform(.70, .90) if k != 5 else rng.uniform(.55, .84)
        root, p = np.array([x * .45, 0]), np.array([x, y])
        line = L_curve(root, (root + p) / 2 + (x * .12, 0), p)
        pad.line(line, .013 if k in (0, 2) else .010, (134, 116, 88) if k == 2 else STEM)
        n = [6, 7, 5, 7, 5, 6][k]
        for q in range(n):
            o = line[min(7, 1 + round(q * 6 / n))]
            size = [.20, .11, .23, .14, .16, .15][k] * (1.1 - .45 * q / n)
            if k == 4:                              # leaves like fingers of a hand
                a0 = rng.choice([-1, 1]) * rng.uniform(.5, 1.2)
                e = o + towards(a0) * .10
                pad.line([o, e], .006, STEM)
                for f in np.linspace(-1.5, 1.5, 8):
                    put_leaf(pad, dict(kind="simple", teeth=0, **leaf), e, a0 + f, .10, rng.uniform(.75, 1.05))
                continue
            for s in ((-1, 1) if k in (0, 2) else (rng.choice([-1, 1]),)):
                put_leaf(pad, dict(kind="simple", **{"teeth": 0, **leaf}), o, s * rng.uniform(.8, 1.25), size, rng.uniform(.72, 1.05))
        if k == 0:                                  # balls of small stars
            for o, r in ((p, .085), (p - (.10, .08), .062), (p + (.09, -.07), .062)):
                for q in range(60):
                    d = rng.normal(0, .42, 2)
                    d *= min(1, 1 / max(1e-6, np.linalg.norm(d)))
                    pad.dot(o + d * r, .012, np.array((206, 142, 164)) * (.68 + .40 * q / 60) * (1 + .10 * d[1]))
        elif k == 1:
            for q in range(9):
                o = p + (rng.normal(0, .075), rng.uniform(-.17, .05))
                pad.line([p - (0, .16), o], .005, STEM)
                head(pad, o, .044, 11, np.array((146, 118, 204)) * rng.uniform(.88, 1.1), eye=(228, 184, 62), wide=.34, tilt=rng.uniform(.6, .95), eye_r=.34)
        elif k == 2:
            for q in range(150):
                a = rng.uniform(-1, 1)
                o = p + (a * .135, (1 - a * a) * .085 * rng.uniform(-.5, 1))
                pad.dot(o, .011, np.array((186, 120, 150)) * rng.uniform(.68, 1.14))
        elif k in (3, 4):                           # spikes, the lowest flowers open first
            c = np.array((176, 38, 48) if k == 3 else (98, 96, 194), float)
            for q in range(17):
                t = q / 16
                o = p + (0, -.27 + .33 * t)
                for s in (-1, 0, 1):
                    if k == 3:
                        put_leaf(pad, dict(kind="simple", color=c, wide=.46, teeth=0, ribs=0), o, s * 1.35 + rng.normal(0, .2), .056 * (1.15 - .85 * t), rng.uniform(.76, 1.12))
                    else:
                        pad.dot(o + (s * .034 * (1.1 - .75 * t), 0), .021 * (1.1 - .5 * t), c * rng.uniform(.74, 1.22) if rng.random() < .8 else np.array((214, 200, 226)))
        else:
            for q in range(4):
                o = p + (rng.normal(0, .09), rng.uniform(-.22, .02))
                pad.line([o + (0, .035), o], .004, STEM)
                put_leaf(pad, dict(kind="simple", color=(236, 138, 34), wide=.62, teeth=0, ribs=0), o + (.028, 0), -1.4, .062, 1.0)
                pad.dot(o + (.022, -.008), .017, (244, 166, 56))
                pad.dot(o + (.026, -.012), .006, (176, 60, 24))


PICTURES = [
    # Shrubs, three each: a twig, one with flowers or berries, the inside.
    ("BOXWOOD", .45, boxwood, 0), ("PRIVET", .45, privet, 0), ("BOXWOOD_IN", .9, box_inside, 0),
    ("HYDRANGEA", .62, hydrangea, 0), ("HYDRANGEA_BLOOM", .62, hydrangea, 1), ("HYDRANGEA_IN", .9, hydrangea_inside, 0),
    ("SPIREA", .5, spirea, 0), ("SPIREA_BLOOM", .5, spirea, 1), ("SPIREA_IN", .9, spirea_inside, 0),
    ("ROSE", .5, rose, 0), ("ROSE_BLOOM", .5, rose, 1), ("ROSE_IN", .9, rose_inside, 0),
    ("YEW", .5, yew, 0), ("YEW_BERRIES", .5, yew, 1), ("YEW_IN", .9, needles_inside, 0),
    ("ARBORVITAE", .5, arborvitae, 0), ("SPRUCE", .5, spruce, 0), ("HYDRANGEA_WHITE", .62, hydrangea, 2),
    ("HOSTA", .32, hosta, 0), ("HOSTA_EDGED", .32, hosta, 1), ("HOSTA_BRIGHT", .32, hosta, 2), ("HOSTA_BLOOM", .55, hosta_bloom, 0),
    # Beds of flowers, any of them in any colour.
    ("PETUNIA", .5, petunia, 0), ("MARIGOLD", .5, marigold, 0), ("GERANIUM", .5, geranium, 0), ("DAISIES", .55, daisies, 0),
    ("CONEFLOWER", .6, coneflower, 0), ("SALVIA", .55, salvia, 0),
    ("FOUNTAIN", 1.0, fountain, 0), ("FEATHER", 1.0, fountain, 1), ("SWITCH", 1.0, fountain, 2),
    ("WEED_GRASS", .28, weed, 0), ("WEED_PLANTAIN", .28, weed, 1), ("WEED_CLOVER", .28, weed, 2), ("DANDELION_LEAF", .17, dandelion, 0), ("DANDELION", .24, dandelion, 1),
    # Wild plants.
    ("GRASS", .55, grass, 0), ("GRASS_SEED", .55, grass, 1), ("GRASS_THICK", .55, grass, 2),
    ("REED", 1.3, reeds, 0), ("CATTAIL", 1.3, reeds, 1), ("WHEAT", .9, wheat, 0), ("FERN", .75, fern, 0), ("FERN_B", .75, fern, 1),
    ("WILD", .6, wild, 0), ("WILD_LACE", .6, wild, 1), ("WILD_GOLDENROD", .6, wild, 2), ("WILD_SUSAN", .6, wild, 3), ("WILD_KNAPWEED", .6, wild, 4),
    # Crops.
    ("LONG_LEAF", .75, long_leaf, 0), ("LEAF", .34, broad_leaf, 0), ("LEAF_LOBED", .40, broad_leaf, 1), ("LEAF_BEET", .42, broad_leaf, 2), ("CABBAGE", .32, cabbage, 0),
    ("TASSEL", .42, corn_top, 0), ("EAR", .32, ear, 0), ("SUNFLOWER", .42, sunflower, 0), ("SORGHUM", .30, sorghum, 0),
    ("SOY", .75, soy, 0), ("POTATO", .70, potato, 0), ("ALFALFA", .60, alfalfa, 0), ("BLUEBERRY", .5, blueberry, 0), ("GRAPES", .7, grapes, 0),
    ("REED_LEAVES", 1.3, reeds, 2),
    # More for the woods and the wild.
    ("TRILLIUM", .42, forest, 0), ("MAYAPPLE", .5, forest, 1), ("BUNCHBERRY", .30, forest, 2), ("LADY_SLIPPER", .42, forest, 3), ("MUSHROOMS", .26, mushrooms, 0), ("MUSHROOMS_RED", .26, mushrooms, 1),
    ("SAPLING", .9, sapling, 0), ("BRACKEN", .8, bracken, 0), ("SEDGE", .5, sedge, 0), ("HORSETAIL", .6, horsetail, 0),
    ("MILKWEED", .95, tall_wild, 0), ("ASTER", .8, tall_wild, 1), ("LUPINE", .7, tall_wild, 4), ("JOE_PYE", 1.3, tall_wild, 2), ("CARDINAL", .9, tall_wild, 3), ("JEWELWEED", .8, tall_wild, 5),
]
FULL = {n for n, *_ in PICTURES if n.endswith("_IN")}


def picture(k):
    name, span, draw, which = PICTURES[k]
    pad = Pad(zlib.crc32(name.encode()))
    draw(pad, which)
    a = np.asarray(pad.im).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255
    small = min(L.SIZE, max(32, round(span * PER_METER)))
    im = [Image.fromarray(a[..., q]).resize((small, small), Image.LANCZOS) for q in range(4)]
    if small != L.SIZE:
        im = [i.resize((L.SIZE, L.SIZE), Image.BICUBIC) for i in im]
    a = np.clip(np.stack([np.asarray(i) for i in im], -1), 0, 255)
    al = a[..., 3]
    if name in FULL:
        al[:] = 255
        return a.clip(0, 255).astype(np.uint8)
    al[:, :2] = al[:, -2:] = 0
    al[:2] = 0
    rgb = L.bleed(a[..., :3], al)
    return np.dstack([rgb, al]).clip(0, 255).astype(np.uint8)


def shape(al):
    """Half the width that is needed at the lower edge, at 0.45 and at the top of a card, so that little is drawn for nothing."""
    x = np.abs((np.arange(L.SIZE) + .5) / L.SIZE - .5) + .008
    need = np.array([x[r > 60].max() if (r > 60).any() else 0 for r in al[::-1]])
    v = (np.arange(L.SIZE) + .5) / L.SIZE
    w = np.array([max(.02, need[:4].max()), .02, .02])
    for _ in range(300):
        lack = need - np.interp(v, [0, .45, 1], w)
        k = int(np.argmax(lack))
        if lack[k] <= .004:
            break
        i = 0 if v[k] < .45 else 1
        f = (v[k] - (0, .45)[i]) / (.45, .55)[i]
        w[i] = min(.5, w[i] + lack[k] * (1 - f) * .6 + .002)
        w[i + 1] = min(.5, w[i + 1] + lack[k] * f * .6 + .002)
    return [round(float(q), 3) for q in w]


def main():
    only = dict(a.lstrip("-").split("=") for a in sys.argv[1:]).get("only", "")
    path = os.path.join(GAME, "textures", "plants.webp")
    todo = [k for k, p in enumerate(PICTURES) if not only or p[0] in only.split(",")]
    with Pool() as pool:
        made = dict(zip(todo, pool.map(picture, todo, 1)))
    n = L.SIZE
    sheet = np.zeros((ROWS * n, COLUMNS * n, 4), np.uint8) if not only else np.array(Image.open(path).convert("RGBA"))
    for k, p in made.items():
        y, x = k // COLUMNS * n, k % COLUMNS * n
        sheet[y:y + n, x:x + n] = p
    Image.fromarray(sheet).save(path, quality=90, alpha_quality=95, method=4, exact=True)
    cell = lambda k: sheet[k // COLUMNS * n:k // COLUMNS * n + n, k % COLUMNS * n:k % COLUMNS * n + n, 3]
    with open(os.path.join(GAME, "scripts", "plant_pics.gd"), "w") as f:
        f.write("extends RefCounted\n## The pictures in textures/plants.webp. Written by tools/plants/draw.py: don't change it here.\n\n")
        for k, p in enumerate(PICTURES):
            f.write(f"const {p[0]} := {k}\n")
        f.write("\n## Half the width of each picture at its lower edge, at 0.45 of its height and at its top, in shares of its width.\nconst SHAPE := [\n")
        for k in range(len(PICTURES)):
            f.write(f"\t{shape(cell(k))},\n")
        f.write("]\n")
    print(len(made), "pictures of", len(PICTURES))


if __name__ == "__main__":
    main()
