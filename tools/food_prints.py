"""Pictures for the furniture textures of the vegetables and fruit in shops: heaps seen from above and in front.

Each one draws on a 512 px canvas (PIL) that goes on seamlessly on all sides. make_furniture_textures.py puts them on the second
page of its sheet."""
import math

N = 512


def shade(c, k):
    return tuple(int(max(0, min(255, v * k))) for v in c)


def pile(cols, n, one, ground=None):
    """n things on a heap, the last ones on top. one(d, x, y, a, c, rng): draws one at x, y, turned by a."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ground or shade(cols[0], 0.35))
        for _ in range(n):
            x, y, a = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, math.tau)
            c = shade(cols[int(rng.integers(len(cols)))], rng.uniform(0.84, 1.08))
            state = rng.bit_generator.state
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    rng.bit_generator.state = state          # the same one on every side
                    if -110 < x + ox < N + 110 and -110 < y + oy < N + 110:
                        one(d, x + ox, y + oy, a, c, rng)
    return go


def turned(x, y, a, pts):
    ca, sa = math.cos(a), math.sin(a)
    return [(x + p * ca - q * sa, y + p * sa + q * ca) for p, q in pts]


def body(d, x, y, a, c, profile, gleam=0.35):
    """A thing with this outline: (along, half its width), ..., lit from above."""
    pts = [(p, -w) for p, w in profile] + [(p, w) for p, w in reversed(profile)]
    d.polygon(turned(x, y, a, pts), fill=c, outline=shade(c, 0.6))
    s = 1 if math.cos(a) < 0 else -1
    lit = [(p, s * w * 0.75) for p, w in profile[1:-1]] + [(p, s * w * gleam) for p, w in reversed(profile[1:-1])]
    if len(lit) >= 3:
        d.polygon(turned(x, y, a, lit), fill=shade(c, 1.22))


def ball(d, x, y, r, c, squash=1.0):
    d.ellipse([x - r, y - r * squash, x + r, y + r * squash], fill=c, outline=shade(c, 0.6), width=2)
    d.ellipse([x - r * 0.55, y - r * squash * 0.62, x - r * 0.05, y - r * squash * 0.15], fill=shade(c, 1.32))


def star(d, x, y, a, r, c, n=5):
    pts = []
    for k in range(n * 2):
        q = r if k % 2 == 0 else r * 0.3
        pts.append((x + q * math.cos(a + math.pi * k / n), y + q * math.sin(a + math.pi * k / n)))
    d.polygon(pts, fill=c)


GREEN, DARK = (70, 140, 54), (44, 98, 42)


def tomato(d, x, y, a, c, rng):
    ball(d, x, y, 32, c, 0.88)
    if rng.random() < 0.6:
        star(d, x + 4, y - 5, a, 15, GREEN)


def carrot(d, x, y, a, c, rng):
    for k in (-0.35, 0.0, 0.35):
        d.line(turned(x, y, a, [(-52, 0), (-84, 40 * k)]), fill=GREEN, width=6)
    body(d, x, y, a, c, [(-56, 5), (-52, 14), (-20, 13), (30, 7), (64, 1)])
    for p in (-34, -8, 16):
        d.line(turned(x, y, a, [(p, -7), (p, 2)]), fill=shade(c, 0.74), width=2)


def pepper(d, x, y, a, c, rng):
    body(d, x, y, a, c, [(-34, 14), (-28, 30), (0, 32), (28, 25), (38, 12)])
    d.line(turned(x, y, a, [(-26, 0), (32, 0)]), fill=shade(c, 0.68), width=3)
    d.line(turned(x, y, a, [(-32, 0), (-50, 5)]), fill=DARK, width=9)


def cucumber(d, x, y, a, c, rng):
    body(d, x, y, a, c, [(-74, 5), (-64, 15), (0, 18), (62, 15), (74, 5)])
    if c[0] < 90:                                            # (zucchini have a pale end)
        d.line(turned(x, y, a, [(-74, 0), (-86, 0)]), fill=(170, 180, 110), width=9)


def cob(d, x, y, a, c, rng):
    body(d, x, y, a, (238, 202, 84), [(-60, 16), (-20, 20), (40, 15), (66, 4)], 0.3)
    for p in range(-30, 60, 9):
        d.line(turned(x, y, a, [(p, -12), (p, 12)]), fill=(206, 160, 50), width=2)
    for s in (-1, 1):
        d.polygon(turned(x, y, a, [(-72, 0), (-50, 24 * s), (0, 25 * s), (46, 14 * s), (4, 9 * s), (-40, 3 * s)]), fill=c, outline=shade(c, 0.65))


def squash(d, x, y, a, c, rng):
    if c[1] > c[0]:                                          # acorn squash, ribbed
        ball(d, x, y, 40, c, 0.9)
        for k in range(5):
            b = a + math.tau * k / 5
            d.line([(x, y), (x + 36 * math.cos(b), y + 32 * math.sin(b))], fill=shade(c, 0.62), width=4)
        ball(d, x, y, 5, (176, 160, 110))
    else:
        body(d, x, y, a, c, [(-68, 8), (-60, 18), (-14, 19), (12, 32), (42, 34), (62, 16)])
        d.line(turned(x, y, a, [(-66, 0), (-80, 2)]), fill=(130, 110, 70), width=9)


def peach(d, x, y, a, c, rng):
    ball(d, x, y, 29, c)
    d.chord([x - 27, y - 27, x + 27, y + 27], math.degrees(a), math.degrees(a) + 130, fill=(206, 70, 50))
    d.line(turned(x, y, a + 2.2, [(-26, 0), (4, 5)]), fill=shade(c, 0.62), width=3)


def pear(d, x, y, a, c, rng):
    body(d, x, y, a, c, [(-46, 6), (-38, 14), (-12, 17), (10, 29), (30, 27), (42, 10)])
    d.line(turned(x, y, a, [(-44, 0), (-60, 5)]), fill=(96, 70, 40), width=5)


def berries(d, rng):
    """Boxes full of berries, a kind to each."""
    kinds = [((206, 34, 44), 15), ((58, 72, 140), 9), ((196, 40, 74), 10), ((78, 46, 98), 11)]
    order = [0, 1, 2, 0, 3, 0, 1, 2, 0]
    s = N / 3
    d.rectangle([0, 0, N, N], fill=(38, 60, 44))
    for k, which in enumerate(order):
        x0, y0 = k % 3 * s, k // 3 * s
        c, r = kinds[which]
        d.rectangle([x0 + 6, y0 + 6, x0 + s - 6, y0 + s - 6], fill=shade(c, 0.4))
        for _ in range(int(9000 / r / r * 2.6) + 60):
            x, y = rng.uniform(x0 + 8 + r, x0 + s - 8 - r), rng.uniform(y0 + 8 + r, y0 + s - 8 - r)
            ball(d, x, y, r, shade(c, rng.uniform(0.82, 1.15)))
            if which == 0:
                star(d, x, y - r * 0.7, rng.uniform(0, 6), 8, GREEN)
        d.rectangle([x0 + 5, y0 + 5, x0 + s - 5, y0 + s - 5], outline=(206, 214, 204), width=6)


def grapes(d, x, y, a, c, rng):
    d.line(turned(x, y, a, [(-66, 4), (-30, 0)]), fill=(120, 92, 50), width=7)
    for p, w in ((-34, 1), (-22, 2), (-6, 3), (10, 2), (24, 2), (38, 1), (50, 0)):
        for q in range(-w, w + 1):
            px, py = turned(x, y, a, [(p + rng.uniform(-4, 4), q * 15 + rng.uniform(-4, 4))])[0]
            ball(d, px, py, 12, shade(c, rng.uniform(0.86, 1.14)))


def root(d, x, y, a, c, rng):
    """Beets, turnips and radishes with their leaves."""
    r = 26 if c[1] < 100 and c[0] < 170 else 30 if c[0] > 215 else 17
    for k in (-0.6, -0.2, 0.2, 0.6):
        d.line(turned(x, y, a, [(-r, 0), (-r - 34, 54 * k)]), fill=shade(GREEN, 0.9 + k * 0.2), width=8)
    body(d, x, y, a, c, [(-r, r * 0.4), (-r * 0.6, r * 0.9), (0, r), (r * 0.6, r * 0.7), (r * 1.1, r * 0.2), (r * 1.7, 1)])
    if r == 30:
        d.chord([x - r * 0.9, y - r * 0.9, x + r * 0.9, y + r * 0.9], math.degrees(a) + 110, math.degrees(a) + 250, fill=(150, 70, 130))


def melon(d, x, y, a, c, rng):
    if c[1] > c[0]:                                          # a watermelon
        d.ellipse([x - 74, y - 60, x + 74, y + 60], fill=c, outline=shade(c, 0.55), width=3)
        for k in (-0.62, -0.2, 0.2, 0.62):
            pts = [(x + 74 * math.sin(k + math.sin(q * 1.9) * 0.05) * math.cos(q / 8 * math.pi - math.pi / 2), y + 58 * math.sin(q / 8 * math.pi - math.pi / 2)) for q in range(9)]
            d.line(pts, fill=(34, 76, 40), width=9, joint="curve")
    else:
        ball(d, x, y, 50, c)
        for k in range(-3, 4):
            d.arc([x - 50, y - 50 + k * 13, x + 50, y + 50 + k * 13], 20, 160, fill=shade(c, 1.2), width=2)
            d.arc([x - 50 + k * 13, y - 50, x + 50 + k * 13, y + 50], 110, 250, fill=shade(c, 1.2), width=2)


## name, draw, meters across and up, roughness
PRINTS = [
    ("P_TOMATOES", pile([(204, 42, 30), (216, 58, 34), (188, 34, 30)], 700, tomato), .9, .9, .40),
    ("P_CARROTS", pile([(232, 122, 34), (240, 138, 44), (220, 106, 30)], 560, carrot), .9, .9, .60),
    ("P_PEPPERS", pile([(58, 132, 48), (200, 38, 34), (236, 184, 48), (66, 144, 56)], 560, pepper), .9, .9, .35),
    ("P_CUCUMBERS", pile([(48, 104, 46), (92, 142, 62), (56, 116, 50)], 460, cucumber), .9, .9, .45),
    ("P_CORN", pile([(122, 166, 70), (140, 180, 84), (106, 150, 62)], 420, cob), .9, .9, .70),
    ("P_SQUASH", pile([(222, 176, 112), (214, 164, 98), (46, 82, 44)], 360, squash), .9, .9, .60),
    ("P_PEACHES", pile([(240, 164, 82), (244, 180, 98), (234, 146, 74)], 760, peach), .9, .9, .80),
    ("P_PEARS", pile([(190, 194, 84), (206, 204, 100), (176, 182, 78)], 620, pear), .9, .9, .55),
    ("P_BERRIES", berries, .6, .6, .45),
    ("P_GRAPES", pile([(92, 38, 78), (150, 176, 84), (104, 44, 86), (160, 184, 92)], 320, grapes), .9, .9, .40),
    ("P_ROOTS", pile([(128, 32, 60), (226, 214, 214), (206, 44, 78)], 520, root), .9, .9, .65),
    ("P_MELONS", pile([(78, 134, 70), (204, 180, 122), (84, 142, 74)], 190, melon), 1.4, 1.4, .55),
]
