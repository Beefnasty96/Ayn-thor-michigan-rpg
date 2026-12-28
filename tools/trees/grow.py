"""Grows the trees: a trunk, limbs and twigs as tubes, and branch tips (cards with a picture of leaves.py) at their ends.

Every species has a crown of its own (species.py) and MODELS trees: saplings, trees that grew up between others and have a
high, narrow crown, and trees that stood alone. No two are alike.

y is up, meters, the trunk stands at (0, 0).
"""
import math

import numpy as np

import girth

# Which models a species has: name, share of the full height (from, to), crown from which share of the height, share of the full width.
STAND, OPEN = 0, 1              # grew between others, stood alone
FORMS = [
    ("sapling", STAND, (.26, .36), .22, .34),
    ("pole", STAND, (.58, .70), .45, .46),
    ("tall", STAND, (.96, 1.06), .52, .62),
    ("tall", STAND, (.86, .96), .46, .66),
    ("leaning", STAND, (.80, .92), .50, .60),
    ("young", OPEN, (.44, .54), .18, .62),
    ("grown", OPEN, (.82, .92), .22, .98),
    ("old", OPEN, (.90, 1.0), .26, 1.12),
]
SHRUB_FORMS = [("small", OPEN, (.50, .62), 0, .62), ("tall", OPEN, (.95, 1.1), 0, .85), ("wide", OPEN, (.72, .85), 0, 1.12),
               ("shade", STAND, (.75, .9), 0, .80), ("old", OPEN, (.88, 1.0), 0, 1.0)]
CONIFERS = {"spruce", "norway_spruce", "black_spruce", "fir", "hemlock", "larch", "cedar", "pencil", "pyramid_conifer"}
PINES = {"white_pine", "red_pine", "jack_pine", "irregular_pine"}


def forms(s):
    return SHRUB_FORMS if s["shrub"] or s["crown"][0] in ("shrub", "mat") else FORMS


def norm(v):
    return v / max(1e-9, math.sqrt(float(v @ v)))


def vec(x, y, z):
    return np.array([x, y, z], float)


def around(a, slope=0.0):
    return vec(math.cos(a) * math.cos(slope), math.sin(slope), math.sin(a) * math.cos(slope))


class Tree:
    def __init__(self, rng):
        self.rng = rng
        self.tubes = []                 # (sides, [(x, y, z, r), ...])
        self.cards = []                 # (foot, along, across, length, share of the length that it is wide, shade 0..1, picture, bend)
        self.middle = 0.0               # light falls on the crown as on a ball around this height ...
        self.round = 1.0                # ... stretched by this
        self.up = 0.0                   # and this much from above
        self.height = 1.0
        self.radius = 1.0

    def tube(self, points, radii, sides):
        self.tubes.append((sides, [(p[0], p[1], p[2], r) for p, r in zip(points, radii)]))

    def card(self, foot, along, length, shade=1.0, roll=None, across=None, bend=0.0, wide=1.0):
        along = norm(along)
        if across is None:
            ref = vec(0, 1, 0) if abs(along[1]) < .9 else vec(1, 0, 0)
            a = norm(np.cross(ref, along))
            b = np.cross(along, a)
            roll = self.rng.uniform(0, math.pi) if roll is None else roll
            across = a * math.cos(roll) + b * math.sin(roll)
        self.cards.append((np.asarray(foot, float), along, norm(across), float(length), float(wide), float(shade), int(self.rng.integers(2)), float(bend)))


def curve(a, b, c, n):
    """Points on the bow from a to c that heads for b first."""
    t = np.linspace(0, 1, n)[:, None]
    return a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t ** 2


# ---------------------------------------------------------------- broadleaf crowns

def outline(kind, t):
    """Half the width of a crown at height t (0 its lower edge, 1 the top), about 1 at most."""
    t = min(1.0, max(0.0, t))
    if kind == "oval":
        return math.sin(math.pi * min(1, .10 + .90 * t) ** .85) ** .60
    if kind == "round":
        return math.sqrt(max(0.0, 1 - (1.72 * t - .78) ** 2)) if t < 1 else .25
    if kind == "spreading":
        return max(.12, 1 - max(0.0, t - .28) ** 2.0 * 1.75) * min(1, .72 + t)
    if kind == "vase":
        return (.26 + .74 * min(1, t / .70) ** .85) * math.sqrt(max(0.0, 1 - max(0, (t - .70) / .33) ** 2.2) + .02)
    if kind == "pyramid":
        return (1 - .84 * t) ** .85 * min(1, .55 + 3 * t)
    if kind == "egg":
        return math.sin(math.pi * min(1, .16 + .84 * t) ** .62) ** .75
    if kind == "column":
        return min(1, .6 + 2 * t) * math.sqrt(max(.02, 1 - t ** 3))
    if kind == "aspen":
        return math.sin(math.pi * min(1, .14 + .86 * t) ** .80) ** .70
    if kind in ("umbrella", "flat"):
        return (.30 + .70 * min(1, t / .72)) * math.sqrt(max(0.02, 1 - max(0, (t - .66) / .40) ** 2.4))
    if kind == "tiered":
        return max(.15, 1 - .70 * t)
    if kind == "irregular":
        return math.sin(math.pi * min(1, .12 + .88 * t) ** .90) ** .55
    if kind == "weeping":
        return math.sqrt(max(0.05, 1 - (1.25 * t - .30) ** 2))
    raise KeyError(kind)


def broadleaf(tree, kind, H, W, base, form, size, density, stems, r0):
    """`size`: length of a branch tip, `density`: more or fewer of them, `r0`: how thick the trunk is (girth.py)."""
    rng = tree.rng
    stand = form[1] == STAND
    old = form[0] == "old"
    if kind in ("umbrella", "flat"):
        base = max(base, .42)
    if kind == "aspen":
        base = max(base, .46 if form[0] != "sapling" else .30)
    if kind == "column":
        base = .06
    if kind == "vase" and not stand:
        base = max(base, .28)
    hb = H * base
    crown = H - hb
    R = W / 2
    tree.middle = hb + crown * .42
    tree.round = R / max(.5, crown * .5)
    tree.up = .25
    lead = {"pyramid": .95, "column": .9, "oval": .80, "egg": .78, "aspen": .93, "tiered": .90}.get(kind, .58)
    if stand:
        lead = max(lead, .80)
    lean = around(rng.uniform(0, math.tau)) * H * (rng.uniform(.10, .16) if form[0] == "leaning" else rng.uniform(0, .025))
    offs = [vec(0, 0, 0)]
    n_st = 1
    if stems > 1 and form[0] != "sapling" and rng.random() < (.75 if not stand else .45):
        n_st = min(stems, 3)
        offs = [around(math.tau * k / n_st + rng.uniform(-.5, .5)) * r0 * 1.7 for k in range(n_st)]
        r0 *= .74
    axes = []
    for k, o in enumerate(offs):
        away = norm(o) * R * .42 if n_st > 1 else vec(0, 0, 0)
        top = hb + crown * lead * (1 - .08 * k)
        t = np.linspace(0, 1, 7 if H > 9 else 5)
        wob = rng.normal(0, .0032 * H, (len(t), 3)) * (np.sin(np.pi * t)[:, None] ** .6)
        pts = np.array([o + vec(0, top * q, 0) + (lean + away) * q ** 1.4 for q in t]) + wob * (1, 0, 1)
        pts[0] = o - vec(0, .35, 0)
        radii = r0 * np.interp(t, [0, .10, .45, 1], [1.38, 1.0, .74, .16])
        tree.tube(pts, radii, 7 if r0 > .14 else 5)
        axes.append((pts, radii, top))

    def axis_at(k, y):
        pts, radii, top = axes[k]
        q = float(np.clip(y / top, 0, 1)) * (len(pts) - 1)
        i = min(int(q), len(pts) - 2)
        f = q - i
        return pts[i] * (1 - f) + pts[i + 1] * f, radii[i] * (1 - f) + radii[i + 1] * f

    shift = lambda y: lean * min(1.2, y / max(1.0, hb + crown * lead)) ** 1.4
    # Limbs: their ends lie spread out over the crown.
    area = 4 * math.pi * ((R * R * 2 + R * crown) / 3) ** 1.0
    n_limbs = int(np.clip(5 + area / 26, 5, 15))
    if form[0] == "sapling":
        n_limbs = 5
    want = density * (26 + 3.4 * area / size ** 2)
    n_cards = int(np.clip(want, 26, 230 if stand else 300))
    size *= float(np.clip(math.sqrt(want / n_cards), 1, 1.38))       # wide crowns: larger tips instead of ever more of them
    tips = []
    gold = 2.39996
    a0 = rng.uniform(0, math.tau)
    for k in range(n_limbs):
        t = (k + .5) / n_limbs
        t = .10 + .82 * t ** (.85 if kind not in ("umbrella", "flat", "vase") else .55)
        if kind == "tiered":
            t = (math.floor(t * 5) + .5) / 5.0
        a = a0 + k * gold + rng.normal(0, .25)
        rr = R * outline(kind, t) * rng.uniform(.52, .80) * (1 + (.28 * rng.normal() if kind == "irregular" else .10 * rng.normal()))
        y = hb + crown * t
        tips.append((around(a) * max(.05, rr) + vec(0, y, 0) + shift(y), a, t))
    tips.append((vec(0, hb + crown * .88, 0) + shift(H * .9) + around(rng.uniform(0, 6.3)) * R * .08, 0, .88))
    # Clusters of tips around the end of each limb, kept apart from each other.
    spots = []
    per = max(3, round(n_cards / 2.3 / len(tips)))
    reach = max(size * .55, 1.12 * math.sqrt(area / len(tips) / math.pi))
    dead = {int(rng.integers(len(tips) - 1))} if old and rng.random() < .8 else set()
    for li, (tip, a, t) in enumerate(tips):
        mine = []
        if li not in dead:
            for _ in range(per):
                best, score = None, -1
                for _try in range(7):
                    q = tip + norm(rng.normal(0, 1, 3)) * reach * rng.random() ** .45 * (1, .72 if kind != "tiered" else .22, 1)
                    ty = (q[1] - hb) / crown
                    if ty < -.03 or ty > 1.0:
                        continue
                    c = shift(q[1])
                    rad = math.hypot(q[0] - c[0], q[2] - c[2])
                    lim = max(.12, R * outline(kind, ty)) - size * .28
                    if rad > lim:
                        f = max(.05, lim) / rad
                        q = vec(c[0] + (q[0] - c[0]) * f, q[1], c[2] + (q[2] - c[2]) * f)
                    near = min([float(np.linalg.norm(q - o)) for o in spots[-40:] + mine] + [9.0])
                    if near > score:
                        best, score = q, near
                if best is not None:
                    mine.append(best)
        # The limb itself: out of the trunk, bowed.
        k_ax = int(np.argmin([np.linalg.norm(axis_at(k, tip[1] * .7)[0] - tip * (1, .7, 1)) for k in range(len(axes))]))
        c = axis_at(k_ax, tip[1])[0]
        out = math.hypot(tip[0] - c[0], tip[2] - c[2])
        rise = {"vase": 1.7, "column": 2.6, "aspen": .75, "tiered": .15, "spreading": .55, "flat": .9, "umbrella": 1.1, "oval": 1.0, "pyramid": .45, "egg": 1.4}.get(kind, .85)
        ys = float(np.clip(tip[1] - out * rise * rng.uniform(.8, 1.2) - crown * .05, hb * .82, hb + crown * lead * .92))
        start, rs = axis_at(k_ax, ys)
        rl = min(rs * .62, r0 * (.42 if n_limbs < 9 else .34))
        bow = start + (tip - start) * .5 + vec(0, (tip[1] - start[1]) * (-.10 if rise < 1.2 else .16) + rng.uniform(-.05, .10) * out, 0)
        limb = curve(start, bow, tip, 4)
        tree.tube(limb, [rl, rl * .74, rl * .48, rl * .22], 4 if rl > .05 else 3)
        if li in dead:
            for _ in range(2):
                q = limb[2]
                tree.tube([q, q + norm(rng.normal(0, 1, 3) + (0, .4, 0)) * rng.uniform(.8, 1.6)], [rl * .34, rl * .10], 3)
            continue
        fine = curve(start, bow, tip, 9)[3:]
        for m, q in enumerate(mine):
            j = fine[int(np.argmin(np.linalg.norm(fine - q, axis=1) + np.linspace(.5, 0, len(fine))))]
            d = float(np.linalg.norm(q - j))
            if d > size * .45 and m % 3 == 0 and rl > .024:
                tree.tube([j, q], [max(.012, rl * .26), max(.007, rl * .09)], 3)
            spots.append(q)
    # The leaves.
    total = n_cards / max(1, len(spots))
    mid = vec(0, hb + crown * .34, 0)
    tree_cards = 0.0
    for q in spots:
        c = shift(q[1])
        ty = (q[1] - hb) / crown
        rad = math.hypot(q[0] - c[0], q[2] - c[2]) / max(.2, R * outline(kind, ty))
        depth = float(np.clip(max(rad, abs(ty - .35) / .65), 0, 1))
        out = norm((q - mid - c) * (1, .8, 1) + rng.normal(0, .15, 3))
        tree_cards += total
        first = rng.uniform(0, math.pi)
        n = int(tree_cards)
        tree_cards -= n
        for m in range(n):
            way = norm(out + rng.normal(0, .55, 3) + (0, .30 if kind not in ("weeping",) else -.2, 0))
            if kind == "tiered":
                way = norm(way * (1, .25, 1))
            shade = (.50 + .34 * depth + .16 * min(1, ty)) * rng.uniform(.90, 1.10)
            s = size * rng.uniform(.82, 1.14)
            if form[0] == "sapling":
                s *= .8
            tree.card(q - way * s * .40, way, s, shade, roll=first + math.pi * m / max(1, n) + rng.normal(0, .2), bend=rng.uniform(.02, .14))
        if kind == "weeping" and rad > .42:
            # Whips that hang down nearly to the ground.
            L = min(q[1] - .5, size * rng.uniform(1.3, 2.1))
            for m in range(1 if len(tree.cards) % 3 else 2):
                a = math.atan2(q[2] - c[2], q[0] - c[0]) + rng.normal(0, .5)
                side = around(a + math.pi / 2)
                foot = q + around(a) * size * .25 - vec(0, L, 0)
                tree.card(foot, vec(0, 1, 0) - around(a) * .06, L, (.52 + .45 * depth) * rng.uniform(.9, 1.1), across=side, bend=0)
    tree.height = H
    tree.radius = R


def snag(tree, H, conifer):
    """A dead tree: grey wood, a few limbs, often without its top."""
    rng = tree.rng
    r0 = .009 * H + .03
    t = np.linspace(0, 1, 6)
    lean = around(rng.uniform(0, 6.3)) * H * rng.uniform(0, .09)
    pts = np.array([vec(0, H * q, 0) + lean * q ** 1.3 for q in t]) + rng.normal(0, .010 * H, (6, 3)) * (1, 0, 1) * np.sin(np.pi * t)[:, None]
    pts[0, 1] = -.35
    broken = rng.random() < .55
    tree.tube(pts, r0 * np.array([1.35, 1, .86, .70, .50, .30 if broken else .05]), 7)
    n = rng.integers(9, 18) if conifer else rng.integers(5, 10)
    for k in range(n):
        q = rng.uniform(.30, .97)
        i = min(int(q * 5), 4)
        p = pts[i] + (pts[i + 1] - pts[i]) * (q * 5 - i)
        a = k * 2.4 + rng.normal(0, .4)
        L = H * ((.05 + .10 * (1 - q)) if conifer else rng.uniform(.10, .26)) * rng.uniform(.6, 1.2)
        tip = p + around(a, rng.uniform(-.25, .2) if conifer else rng.uniform(.4, .95)) * L
        r = r0 * (.13 if conifer else .30 * (1.1 - q * .6))
        if conifer:
            tree.tube([p, tip], [r, r * .25], 3)
            continue
        limb = curve(p, p + (tip - p) * .5 + vec(0, -.10 * L, 0), tip, 3)
        tree.tube(limb, [r, r * .6, r * .2], 4)
        for _ in range(rng.integers(1, 4)):
            f = limb[1] + (limb[2] - limb[1]) * rng.uniform(0, .9)
            tree.tube([f, f + norm(tip - p + rng.normal(0, .6, 3) * L) * L * rng.uniform(.25, .55)], [r * .38, r * .06], 3)
    tree.height, tree.radius, tree.middle = H, H * .2, H * .5


def shrub(tree, H, W, form, size, density, stems, mat):
    rng = tree.rng
    R = W / 2
    n = stems + int(rng.integers(0, 3))
    tree.middle, tree.round, tree.up = H * .30, R / H, .30
    tree.height, tree.radius = H, R
    area = math.pi * R * math.sqrt(R * R + H * H) * 1.25
    n_cards = int(np.clip(density * (12 + 2.1 * area / size ** 2), 14, 96 if not mat else 70))
    ends = []
    for k in range(n):
        a = k * 2.39996 + rng.uniform(-.4, .4)
        f = math.sqrt((k + .5) / n)
        h = H * (.98 - (.50 if not mat else .35) * f ** 2) * rng.uniform(.84, 1.04) - size * .30
        tip = around(a) * max(0, R * f - size * .22) + vec(0, max(size * .22, h), 0)
        foot = around(a + rng.normal(0, .6)) * R * .10 * rng.uniform(.2, 1.4) - vec(0, .12, 0)
        bow = foot + (tip - foot) * (.30, .72, .30) if not mat else foot + (tip - foot) * (.6, .4, .6)
        limb = curve(foot, bow, tip, 4)
        r = .010 + .0055 * H * rng.uniform(.8, 1.4)
        tree.tube(limb, [r, r * .8, r * .55, r * .25], 4 if r > .025 else 3)
        ends.append(limb)
    for k in range(n_cards):
        limb = ends[k % n]
        q = 1 - rng.random() ** 1.6 * .62 if k >= n else 1.0
        i = min(int(q * 3), 2)
        p = limb[i] + (limb[i + 1] - limb[i]) * (q * 3 - i) + rng.normal(0, size * .20, 3)
        out = norm((p - vec(0, H * .15, 0)) * (1, .9, 1) + rng.normal(0, .3, 3) * R)
        way = norm(out + rng.normal(0, .40, 3) + (0, .42 if not mat else .12, 0))
        p[1] = max(p[1], size * .30)
        s = size * rng.uniform(.80, 1.15)
        deep = float(np.clip(max(p[1] / H, math.hypot(p[0], p[2]) / R), 0, 1))
        tree.card(p - way * s * .42, way, s, (.46 + .54 * deep) * rng.uniform(.9, 1.1), bend=rng.uniform(.02, .12))


# ---------------------------------------------------------------- conifers

def trunk_straight(tree, H, r0, wobble=.004, n=6):
    rng = tree.rng
    t = np.linspace(0, 1, n)
    lean = around(rng.uniform(0, math.tau)) * H * rng.uniform(0, .02)
    pts = np.array([vec(0, H * q, 0) + lean * q for q in t]) + rng.normal(0, wobble * H, (n, 3)) * (1, 0, 1) * np.sin(np.pi * t)[:, None]
    pts[0, 1] = -.35
    tree.tube(pts, r0 * np.interp(t, [0, .10, 1], [1.35, 1.0, .05]), 7 if r0 > .10 else 5)
    return lambda y: vec(np.interp(y / H, t, pts[:, 0]), y, np.interp(y / H, t, pts[:, 2]))


SPIRE = {   # how the branches of a conifer stand: shape of the cone, slope of the lowest and the highest branches, meters between whorls,
            # branches in a whorl, how wide a bough is for its length, lowest branches of a tree in the open and in the woods, unevenness
    "spruce": (.88, -.30, .70, .62, 6, .82, .04, .34, .10),
    "norway_spruce": (.80, -.42, .65, .78, 6, .80, .05, .32, .12),
    "black_spruce": (.55, -.55, .60, .46, 5, .95, .08, .40, .30),
    "fir": (1.0, -.16, .75, .56, 6, .85, .05, .36, .08),
    "hemlock": (.66, -.22, .20, .74, 6, .92, .06, .26, .20),
    "larch": (.80, -.12, .45, .72, 6, .80, .14, .42, .18),
    "cedar": (.74, .10, 1.05, .46, 7, .95, .03, .28, .14),
    "pencil": (.42, .75, 1.30, .34, 7, 1.0, .02, .10, .10),
    "pyramid_conifer": (.92, .05, .70, .66, 7, .85, .10, .30, .10),
}


def conifer(tree, kind, H, W, form, density, r0, size):
    rng = tree.rng
    power, low, high, step, n, broad, base_open, base_stand, uneven = SPIRE[kind]
    stand = form[1] == STAND
    base = base_stand if stand and form[0] != "sapling" else base_open
    R = W / 2
    axis = trunk_straight(tree, H, r0)
    tree.height, tree.radius = H, R
    tree.middle, tree.round, tree.up = H * .5, 0.0, .55
    y = H * base
    turn = rng.uniform(0, math.tau)
    scale = float(np.clip(H / 16, .36, 1.35))
    step *= scale / density
    rows = 0
    while y < H * .985:
        t = (y - H * base) / (H * (1 - base))
        r = R * ((1 - t) ** power * min(1, .72 + 1.6 * t) + .035)
        if kind == "black_spruce":
            r = R * (.95 * (1 - t) ** .8 * min(1, .5 + t) + (.30 if .80 < t < .96 else 0) + .06)
        if kind == "cedar" and stand:
            r *= 1.0 - .25 * max(0, .3 - t)
        m = n if t < .86 else max(3, n - 2)
        for k in range(m):
            a = turn + math.tau * k / m + rng.normal(0, .16)
            L = max(r * rng.uniform(1 - uneven * 2.2, 1 + uneven * .8), .22 * scale)
            slope = low + (high - low) * t ** 1.6 + rng.normal(0, .08)
            foot = axis(y + rng.uniform(-.25, .25) * step)
            way = around(a, slope)
            inner = foot + way * L * .04
            shade = (.50 + .30 * t + .20) * rng.uniform(.84, 1.10)
            roll = rng.choice([-1, 1]) * rng.uniform(.30, 1.05)
            # A bough as long as the branch, and on long branches a second one farther out.
            if L > 2.6 * max(1, scale * .8) and kind not in ("larch",):
                tree.card(inner, way, L * .70, shade * .80, roll=roll, bend=-.10 if low < 0 else .05, wide=broad)
                tree.card(foot + way * L * .42 + vec(0, -.02 * L, 0), way + vec(0, .10, 0), L * .60, shade, roll=-roll, bend=.06, wide=broad)
            else:
                tree.card(inner, way, L, shade, roll=roll, bend=.08, wide=broad)
            if L > 1.4 and rows % 2 == 0 and k % 2 == 0:
                tree.tube([foot, foot + way * L * .60], [max(.012, .010 * L), .005], 3)
        turn += 2.4
        y += step * (1 - .52 * t) * rng.uniform(.85, 1.15)
        rows += 1
    top = axis(H * .955)
    tip = vec(0, 1, 0) if kind != "hemlock" else norm(vec(rng.normal(), 1.0, rng.normal()))
    for q in range(2):
        tree.card(top - vec(0, .7 * scale, 0), tip, max(.8, 1.55 * scale), 1.0, roll=q * math.pi / 2, bend=0, wide=.36 if kind != "black_spruce" else .6)
    if stand and base > .2:
        # Dead stubs under the crown.
        for k in range(8):
            yy = H * base * rng.uniform(.35, 1.0)
            a = rng.uniform(0, math.tau)
            p = axis(yy)
            tree.tube([p, p + around(a, rng.uniform(-.3, .1)) * R * rng.uniform(.25, .5)], [.016 * scale, .004], 3)


def pine(tree, kind, H, W, form, density, spur, r0, size):
    rng = tree.rng
    stand = form[1] == STAND
    R = W / 2
    young = form[0] in ("sapling", "young")
    base = {"white_pine": (.18, .42), "red_pine": (.34, .60), "jack_pine": (.20, .42), "irregular_pine": (.32, .50)}[kind][1 if stand else 0]
    if young:
        base = .08 if not stand else .16
    axis = trunk_straight(tree, H, r0, {"white_pine": .003, "red_pine": .002}.get(kind, .012), 7)
    tree.height, tree.radius = H, R
    tree.middle, tree.round, tree.up = H * (base * .5 + .5), .25, .50
    gap = {"white_pine": 1.55, "red_pine": 1.15, "jack_pine": .95, "irregular_pine": 1.25}[kind] * float(np.clip(H / 20, .40, 1.2))
    y = H * base
    turn = rng.uniform(0, math.tau)
    wind = rng.uniform(0, math.tau)                     # white pines have longer branches on one side
    while y < H * .965:
        t = (y - H * base) / (H * (1 - base))
        if young or kind == "jack_pine":
            r = R * ((1 - t) ** .75 * min(1, .75 + t) + .08)
        elif kind == "white_pine":
            r = R * (min(1, .55 + 1.6 * t) * max(.10, 1 - t ** 2.2) + .05)
        else:
            r = R * math.sqrt(max(.04, 1 - (1.55 * t - .55) ** 2))
        m = 5 if kind != "jack_pine" else 4
        for k in range(m):
            a = turn + math.tau * k / m + rng.normal(0, .25)
            L = r * rng.uniform(.62, 1.10)
            if kind == "white_pine" and not young:
                L *= 1 + .28 * math.cos(a - wind)
                if rng.random() < .16:
                    continue
            if kind in ("jack_pine", "irregular_pine") and rng.random() < .18:
                continue
            slope = {"white_pine": .04, "red_pine": .18, "jack_pine": .22, "irregular_pine": .15}[kind] + .55 * t ** 2 + rng.normal(0, .10)
            foot = axis(y + rng.uniform(-.2, .2) * gap)
            tip = foot + around(a, slope) * L
            tip[1] += L * .10
            limb = curve(foot, foot + (tip - foot) * .55 - vec(0, L * .06, 0), tip, 3)
            rr = max(.012, .013 * L * spur + .006)
            if L > .9:
                tree.tube(limb if L > 3 else limb[::2], [rr, rr * .7, rr * .25] if L > 3 else [rr, rr * .25], 3)
            count = max(1, int(round(L * density / size * 1.42)))
            shade = (.52 + .30 * t) * rng.uniform(.88, 1.12)
            for c in range(count):
                q = 1 - .68 * c / max(1, count)
                p = limb[0] + (limb[2] - limb[0]) * q
                side = (1 if c % 2 else -1) * (0 if c == 0 else rng.uniform(.5, .95))
                way = around(a + side, slope * .5 + rng.uniform(.10, .42))
                s = size * rng.uniform(.82, 1.12) * (.80 if young else 1)
                tree.card(p - way * s * .38, way, s, min(1.0, shade * (.80 + .28 * q)), roll=rng.uniform(-.75, .75) + (math.pi / 2 if c % 3 == 2 else 0), bend=-.10)
        turn += 1.3
        y += gap * (1 - .42 * t) * rng.uniform(.80, 1.2)
    top = axis(H * .93)
    for q in range(3):
        tree.card(top - vec(0, size * .35, 0), vec(rng.normal(0, .25), 1, rng.normal(0, .25)), size * (.9 if not young else .75), 1.0, roll=q * 1.05)
    if base > .3:
        for k in range(6):
            p = axis(H * base * rng.uniform(.45, 1.0))
            tree.tube([p, p + around(rng.uniform(0, 6.3), rng.uniform(-.2, .2)) * R * rng.uniform(.2, .45)], [.022, .006], 3)


# ----------------------------------------------------------------

# How stout a kind gets when it stands alone, next to others of its height.
THICK = {"beech": 1.1, "white_oak": 1.25, "bur_oak": 1.3, "sycamore": 1.25, "cottonwood": 1.3, "weeping_willow": 1.35, "silver_maple": 1.2, "white_pine": 1.2,
         "white_cedar": 1.35, "black_willow": 1.25, "catalpa": 1.15, "hemlock": 1.1, "bald_cypress": 1.35, "dawn_redwood": 1.35, "quaking_aspen": .8,
         "northern_pin_oak": .9, "black_spruce": .85, "honeylocust": .9, "apple": 1.5, "crack_willow": 1.3}


def tip_size(s):
    """Length of a branch tip in meters: the picture of leaves.py shows this much."""
    kind, H, W = s["crown"]
    if kind == "mat":
        return .80
    if kind == "shrub":
        return float(np.clip(.52 + .12 * H, .72, 1.25))
    if kind in PINES:
        return {"white_pine": 2.5, "red_pine": 2.2, "jack_pine": 1.5, "irregular_pine": 1.75}[kind]
    if kind in CONIFERS:
        return float(np.clip(W * .30, .75, 2.4))
    return float(np.clip(.95 + .070 * H, 1.15, 2.65))


def grow(s, k, seed):
    """Model k of a species."""
    form = forms(s)[k]
    rng = np.random.default_rng(seed)
    tree = Tree(rng)
    kind, H, W = s["crown"]
    H = H * rng.uniform(*form[2])
    W = W * form[4] * rng.uniform(.92, 1.08)
    size = tip_size(s)
    spur = THICK.get(s["key"], 1.0)
    r0 = girth.trunk(s["key"], H, form[0], kind in CONIFERS or kind in PINES, spur)
    airy = 1 / s["leaves"].get("airy", 1.0) if kind not in CONIFERS else 1.0
    if kind in ("shrub", "mat"):
        shrub(tree, H, W, form, size, airy * (1 if form[1] == OPEN else .7), s["stems"], kind == "mat")
    elif kind in CONIFERS:
        W *= 1.18 if form[1] == STAND else 1.0
        if kind == "pencil":
            W = max(W, s["crown"][2] * .7)
        conifer(tree, kind, H, W, form, airy, r0, size)
    elif kind in PINES:
        W *= 1.1 if form[1] == STAND else 1.0
        pine(tree, kind, H, W, form, airy, spur, r0, size)
    else:
        broadleaf(tree, kind, H, W, form[3], form, size, airy, s["stems"], r0)
    return tree


def grow_snag(k, seed):
    tree = Tree(np.random.default_rng(seed))
    snag(tree, tree.rng.uniform(7, 19), k % 2 == 1)
    return tree
