"""More pictures to print on clothes, and more kinds of cloth and trim, in the same way as fabrics.py."""
import numpy as np

import fabrics
from fabrics import STAR_STEEL, WHITE, knit, plain, seam
from paint import smooth

ON, OFF = 255, 0


def _p(d, *pts, fill=ON):
    d.polygon([(x * 4, y * 4) for x, y in pts], fill=fill)


def _o(d, x, y, rx, ry=None, fill=ON):
    ry = rx if ry is None else ry
    d.ellipse(((x - rx) * 4, (y - ry) * 4, (x + rx) * 4, (y + ry) * 4), fill=fill)


def _l(d, *pts, wide=4, fill=ON):
    d.line([(x * 4, y * 4) for x, y in pts], fill=fill, width=int(wide * 4), joint="curve")


def _r(d, x0, y0, x1, y1, fill=ON):
    d.rectangle((x0 * 4, y0 * 4, x1 * 4, y1 * 4), fill=fill)


def _moose(d):
    _p(d, (36, 48), (64, 48), (60, 74), (66, 90), (56, 98), (44, 98), (34, 90), (40, 74))
    for s in (-1, 1):
        x = lambda v: 50 + s * v
        _p(d, (x(10), 46), (x(18), 34), (x(24), 12), (x(30), 26), (x(36), 6), (x(41), 24), (x(48), 12), (x(48), 36), (x(34), 48), (x(18), 50))
        _o(d, x(6), 62, 2.5, fill=OFF)


def _bear(d):
    for x in (28, 72):
        _o(d, x, 28, 13)
    _o(d, 50, 54, 36)
    _o(d, 50, 68, 16, 13, OFF); _o(d, 50, 63, 7, 5)
    for x in (36, 64):
        _o(d, x, 46, 4, fill=OFF)


def _wolf(d):
    _p(d, (18, 8), (36, 28), (64, 28), (82, 8), (86, 50), (66, 72), (50, 96), (34, 72), (14, 50))
    _p(d, (28, 48), (44, 54), (32, 56), fill=OFF); _p(d, (72, 48), (56, 54), (68, 56), fill=OFF); _p(d, (44, 82), (56, 82), (50, 90), fill=OFF)


def _cat(d):
    _p(d, (16, 12), (38, 30), (62, 30), (84, 12), (86, 58), (68, 86), (32, 86), (14, 58))
    for x in (34, 66):
        _o(d, x, 52, 6, 8, OFF)
    _p(d, (45, 66), (55, 66), (50, 72), fill=OFF)


def _snake(d):
    _l(d, *[(50 + 26 * np.sin(k / 3.2), 14 + k * 2.6) for k in range(30)], wide=9)
    _o(d, 52, 13, 9, 7)


def _rooster(d):
    _p(d, (30, 30), (44, 24), (52, 44), (74, 48), (92, 24), (90, 66), (66, 82), (44, 78), (34, 60)); _o(d, 38, 28, 10)
    _p(d, (30, 20), (34, 8), (40, 16), (46, 8), (48, 22)); _p(d, (20, 28), (30, 24), (30, 33)); _l(d, (56, 80), (54, 98), wide=3); _l(d, (64, 80), (66, 98), wide=3); _o(d, 36, 26, 2, fill=OFF)


def _turtle(d):
    _o(d, 50, 54, 30, 24)
    for x, y in ((22, 36), (78, 36), (24, 76), (76, 76)):
        _o(d, x, y, 10, 7)
    _o(d, 50, 20, 9, 12)
    for a, b in (((50, 32), (50, 76)), ((24, 54), (76, 54)), ((32, 38), (68, 70)), ((68, 38), (32, 70))):
        _l(d, a, b, wide=1.8, fill=OFF)


def _maple(d):
    _p(d, (50, 4), (58, 22), (70, 14), (68, 38), (88, 32), (82, 46), (96, 54), (70, 70), (72, 80), (53, 76), (54, 98), (46, 98), (47, 76), (28, 80), (30, 70), (4, 54), (18, 46), (12, 32), (32, 38), (30, 14), (42, 22))


def _oak(d):
    for x, y, r in ((50, 18, 13), (34, 34, 13), (66, 34, 13), (32, 56, 13), (68, 56, 13), (50, 46, 20), (50, 70, 12)):
        _o(d, x, y, r)
    _l(d, (50, 60), (50, 98), wide=5)


def _sun(d):
    _o(d, 50, 50, 22)
    for k in range(12):
        a = k * np.pi / 6
        _l(d, (50 + 29 * np.cos(a), 50 + 29 * np.sin(a)), (50 + 45 * np.cos(a), 50 + 45 * np.sin(a)), wide=6)


def _moon(d):
    _o(d, 46, 50, 42); _o(d, 66, 42, 36, fill=OFF)


def _anchor(d):
    _o(d, 50, 14, 10); _o(d, 50, 14, 4.5, fill=OFF); _r(d, 46, 22, 54, 90); _r(d, 30, 32, 70, 39)
    d.arc((40, 80, 360, 370), 10, 170, fill=ON, width=32)


def _guitar(d):
    _o(d, 32, 72, 24); _o(d, 46, 54, 17); _o(d, 38, 64, 7, fill=OFF); _l(d, (50, 50), (88, 10), wide=7); _r(d, 82, 3, 96, 15)


def _axes(d):
    for s in (-1, 1):
        x = lambda v: 50 + s * v
        _l(d, (x(-32), 94), (x(26), 16), wide=6); _p(d, (x(16), 10), (x(34), 34), (x(48), 26), (x(44), 6), (x(28), 0))


def _mushroom(d):
    d.pieslice((40, 40, 360, 330), 180, 360, fill=ON); _r(d, 38, 46, 62, 92)
    for x, y, r in ((34, 32, 6), (56, 22, 7), (72, 38, 5)):
        _o(d, x, y, r, fill=OFF)


def _ghost(d):
    _o(d, 50, 38, 32); _r(d, 18, 38, 82, 84)
    for x in (29, 50, 71):
        _o(d, x, 84, 10.5)
    for x in (38, 62):
        _o(d, x, 38, 6, 9, OFF)


def _alien(d):
    _p(d, (50, 98), (22, 66), (12, 40), (22, 14), (50, 4), (78, 14), (88, 40), (78, 66))
    _p(d, (20, 38), (44, 58), (42, 66), (26, 58), fill=OFF); _p(d, (80, 38), (56, 58), (58, 66), (74, 58), fill=OFF)


def _coffee(d):
    _p(d, (20, 38), (72, 38), (66, 92), (26, 92)); _o(d, 76, 56, 14, 15); _o(d, 76, 56, 7, 8, OFF)
    for x in (32, 46, 60):
        _l(d, (x, 30), (x + 5, 22), (x - 3, 14), (x + 3, 5), wide=4)


def _pizza(d):
    _p(d, (8, 22), (92, 22), (50, 98)); _r(d, 4, 8, 96, 19)
    for x, y in ((34, 34), (60, 40), (48, 62)):
        _o(d, x, y, 7, fill=OFF)


def _snow(d):
    for k in range(6):
        a = k * np.pi / 3
        q = lambda r, o=0.0: (50 + r * np.cos(a + o), 50 + r * np.sin(a + o))
        _l(d, (50, 50), q(46), wide=6); _l(d, q(28), q(42, 0.36), wide=4.5); _l(d, q(28), q(42, -0.36), wide=4.5)


def _lighthouse(d):
    _p(d, (40, 26), (60, 26), (67, 94), (33, 94)); _r(d, 36, 20, 64, 26); _r(d, 42, 8, 58, 20); _p(d, (38, 9), (62, 9), (50, 0))
    for y in (40, 64):
        _r(d, 30, y, 70, y + 10, OFF)
    _p(d, (66, 10), (98, 2), (98, 24)); _p(d, (34, 10), (2, 2), (2, 24))


def _bridge(d):
    _r(d, 2, 66, 98, 73)
    for x in (26, 74):
        _r(d, x - 3.5, 14, x + 3.5, 92)
    _l(d, *[(x, 18 + 0.075 * (x - 50) ** 2 * -1 + 44) for x in range(26, 75, 4)], wide=3); _l(d, (2, 62), (26, 16), wide=3); _l(d, (98, 62), (74, 16), wide=3)
    for x in range(8, 98, 7):
        _l(d, (x, 50), (x, 66), wide=1.6)


def _flower(d):
    for k in range(3):
        a = k * 2 * np.pi / 3 - np.pi / 2
        c, s = np.cos(a), np.sin(a)
        _p(d, (50 - 6 * s, 50 + 6 * c), (50 + 26 * c - 17 * s, 50 + 26 * s + 17 * c), (50 + 47 * c, 50 + 47 * s), (50 + 26 * c + 17 * s, 50 + 26 * s - 17 * c), (50 + 6 * s, 50 - 6 * c))
    _o(d, 50, 50, 7, fill=OFF)


def _canoe(d):
    _p(d, (2, 44), (16, 56), (84, 56), (98, 44), (88, 76), (12, 76)); _l(d, (30, 92), (68, 14), wide=5); _o(d, 70, 12, 7, 10)


def _note(d):
    _o(d, 26, 80, 15, 11); _o(d, 74, 70, 15, 11); _r(d, 35, 18, 41, 80); _r(d, 83, 8, 89, 70); _p(d, (35, 18), (89, 8), (89, 24), (35, 34))


def _cactus(d):
    _r(d, 40, 10, 60, 96); _o(d, 50, 11, 10); _r(d, 12, 32, 26, 56); _r(d, 12, 48, 42, 60); _r(d, 74, 24, 88, 48); _r(d, 58, 40, 88, 52)


def _crown(d):
    _p(d, (8, 28), (28, 54), (50, 14), (72, 54), (92, 28), (84, 84), (16, 84))


def _spade(d):
    _p(d, (50, 4), (88, 50), (50, 66), (12, 50)); _o(d, 30, 54, 19); _o(d, 70, 54, 19); _p(d, (50, 54), (66, 96), (34, 96))


def _cherry(d):
    _o(d, 28, 74, 20); _o(d, 72, 70, 20); _l(d, (30, 56), (46, 22), (60, 8), wide=4); _l(d, (70, 52), (62, 26), (60, 8), wide=4); _p(d, (60, 8), (84, 2), (96, 18), (76, 22))


def _bird(d):
    _o(d, 44, 52, 28, 22); _o(d, 68, 32, 15); _p(d, (80, 28), (97, 34), (80, 38)); _p(d, (24, 48), (2, 70), (10, 78), (36, 64)); _l(d, (44, 72), (42, 94), wide=3); _l(d, (54, 72), (56, 94), wide=3); _o(d, 71, 29, 2.5, fill=OFF)


def _peace(d):
    _o(d, 50, 50, 46); _o(d, 50, 50, 37, fill=OFF); _r(d, 46, 8, 54, 92); _l(d, (50, 50), (22, 78), wide=8); _l(d, (50, 50), (78, 78), wide=8)


def _planet(d):
    _o(d, 50, 50, 26); d.arc((8, 130, 392, 270), 0, 360, fill=ON, width=16); _o(d, 50, 44, 25, 20)


def _atom(d):
    _o(d, 50, 50, 8)
    for k in range(3):
        a = np.linspace(0, 2 * np.pi, 40)
        c, s = np.cos(k * np.pi / 3), np.sin(k * np.pi / 3)
        x, y = 45 * np.cos(a), 16 * np.sin(a)
        _l(d, *zip(50 + x * c - y * s, 50 + x * s + y * c), wide=3.5)


def _nuke(d):
    for k in range(3):
        a = k * 120 + 60
        d.pieslice((12, 12, 388, 388), a, a + 60, fill=ON)
    _o(d, 50, 50, 15, fill=OFF); _o(d, 50, 50, 9)


def _target(d):
    for r, f in ((47, ON), (37, OFF), (27, ON), (17, OFF), (8, ON)):
        _o(d, 50, 50, r, fill=f)


def _lips(d):
    _p(d, (4, 48), (32, 26), (50, 36), (68, 26), (96, 48), (70, 74), (50, 80), (30, 74)); _p(d, (12, 48), (50, 52), (88, 48), (50, 58), fill=OFF)


def _eye(d):
    _p(d, (2, 50), (26, 26), (50, 18), (74, 26), (98, 50), (74, 74), (50, 82), (26, 74)); _o(d, 50, 50, 24, fill=OFF); _o(d, 50, 50, 15)


def _banana(d):
    d.chord((20, -60, 380, 350), 10, 170, fill=ON); d.chord((50, -130, 350, 250), 0, 180, fill=OFF); _r(d, 88, 36, 95, 48)


def _flame(d):
    _p(d, (50, 2), (66, 28), (72, 22), (86, 60), (76, 88), (50, 98), (24, 88), (14, 60), (28, 34), (36, 46)); _p(d, (50, 52), (62, 72), (56, 90), (44, 90), (38, 72), fill=OFF)


def _saucer(d):
    d.pieslice((120, 60, 280, 240), 180, 360, fill=ON); _o(d, 50, 44, 46, 13); _p(d, (36, 60), (64, 60), (84, 98), (16, 98))


def _football(d):
    _p(d, (2, 50), (22, 28), (50, 20), (78, 28), (98, 50), (78, 72), (50, 80), (22, 72)); _r(d, 34, 47, 66, 52, OFF)
    for x in (38, 48, 58):
        _r(d, x, 40, x + 4, 60, OFF)


def _puck(d):
    for s in (-1, 1):
        _l(d, (50 - s * 34, 6), (50 + s * 22, 84), (50 + s * 42, 88), wide=8)
    _o(d, 50, 28, 11, 6)


def _tractor(d):
    _o(d, 30, 66, 26); _o(d, 30, 66, 11, fill=OFF); _o(d, 80, 76, 15); _o(d, 80, 76, 6, fill=OFF); _r(d, 44, 42, 92, 64); _r(d, 24, 12, 54, 18); _r(d, 26, 14, 31, 44); _r(d, 48, 14, 53, 44); _r(d, 76, 22, 81, 42)


def _dino(d):
    _p(d, (10, 12), (44, 10), (48, 28), (34, 32), (46, 46), (66, 54), (98, 48), (74, 72), (66, 74), (68, 96), (56, 96), (52, 76), (42, 76), (38, 96), (28, 96), (30, 66), (24, 40), (22, 34), (10, 28)); _o(d, 30, 18, 2.5, fill=OFF)


def _bigfoot(d):
    _o(d, 52, 13, 11); _p(d, (36, 24), (66, 24), (72, 56), (64, 60), (84, 90), (74, 97), (54, 70), (40, 96), (24, 96), (36, 62), (36, 40), (18, 60), (12, 54))


def _bones(d):
    for s in (-1, 1):
        a, b = (50 - s * 34, 20), (50 + s * 34, 80)
        _l(d, a, b, wide=9)
        for x, y in (a, b):
            _o(d, x - 5, y + s * 0, 8); _o(d, x + 5, y + 4, 8)


def _drop(d):
    _p(d, (50, 2), (74, 48), (26, 48)); _o(d, 50, 62, 32)


def _clover(d):
    for x, y in ((34, 34), (66, 34), (34, 62), (66, 62)):
        _o(d, x, y, 18)
    _l(d, (50, 50), (58, 98), wide=5)


def _yin(d):
    _o(d, 50, 50, 46); d.pieslice((24, 24, 376, 376), 90, 270, fill=OFF); _o(d, 50, 28, 22, fill=OFF); _o(d, 50, 72, 22); _o(d, 50, 28, 7); _o(d, 50, 72, 7, fill=OFF); d.arc((16, 16, 384, 384), 0, 360, fill=ON, width=12)


def _duck(d):
    _p(d, (12, 56), (34, 52), (52, 50), (60, 34), (90, 48), (80, 78), (56, 88), (28, 84)); _o(d, 60, 28, 17); _p(d, (74, 24), (95, 30), (75, 36)); _o(d, 64, 24, 2.8, fill=OFF)


fabrics.DRAWINGS.update({"MOOSE": _moose, "BEAR": _bear, "WOLF": _wolf, "CAT": _cat, "SNAKE": _snake, "ROOSTER": _rooster, "TURTLE": _turtle, "MAPLE": _maple, "OAK": _oak, "SUN": _sun, "MOON": _moon, "ANCHOR": _anchor, "GUITAR": _guitar,
                         "AXES": _axes, "MUSHROOM": _mushroom, "GHOST": _ghost, "ALIEN": _alien, "COFFEE": _coffee, "PIZZA": _pizza, "SNOW": _snow, "LIGHTHOUSE": _lighthouse, "BRIDGE": _bridge, "TRILLIUM": _flower, "CANOE": _canoe, "NOTE": _note,
                         "CACTUS": _cactus, "CROWN": _crown, "SPADE": _spade, "CHERRY": _cherry, "ROBIN": _bird, "PEACE": _peace, "PLANET": _planet, "ATOM": _atom, "NUKE": _nuke, "TARGET": _target, "LIPS": _lips, "EYE": _eye, "BANANA": _banana,
                         "FLAME": _flame, "UFO": _saucer, "FOOTBALL": _football, "STICKS": _puck, "TRACTOR": _tractor, "DINO": _dino, "BIGFOOT": _bigfoot, "BONES": _bones, "DROP": _drop, "CLOVER": _clover, "YIN": _yin, "DUCK": _duck})


# -------------------------------------------------------------------- cloth

def fuzzy(c, color, strong=0.45):
    """Fur, real or not: tufts that hang down."""
    c.rgb[:] = color
    c.rgb *= (1 - strong / 2 + strong * c.noise(c.p, 0.022, 2, (1.0, 0.45, 1.0)))[:, None]


def spots(c, color, dark, size=0.040, ring=True):
    """A leopard, or a cow with ring=False."""
    fuzzy(c, color, 0.15)
    n = c.noise(c.p, size, 1)
    if ring:
        c.on((n > 0.60) & (n < 0.80), dark); c.on(n >= 0.80, np.array(color) * 0.72)
    else:
        c.on(n > 0.56, dark)


def tiger(c, color, dark, size=0.055):
    fuzzy(c, color, 0.15)
    q = (np.where(c.t > 0.03, c.t * 0.3, c.y) + 0.05 * c.noise(c.p, 0.06, 2)) / size
    c.on((q % 1) < 0.34 + 0.25 * (c.noise(c.p + 3, 0.05, 1) - 0.5), dark)


def scales(c, color, dark, size=0.020):
    plain(c, color, 0.10)
    b = c.y / size
    a = c.around / size + (np.floor(b) % 2) * 0.5
    c.on(np.hypot(a % 1 - 0.5, b % 1 - 1.0) > 0.72, dark, 0.7)


def chain(c, color=STAR_STEEL):
    plain(c, np.array(color) * 0.62, 0.05)
    a, b = c.around / 0.011, c.y / 0.011
    c.on(np.abs(np.hypot(a % 1 - 0.5, b % 1 - 0.5) - 0.34) < 0.15, np.minimum(np.array(color) * 1.15, 1))


def metal(c, color=STAR_STEEL, rivets=True, bands=0.0):
    """Hammered plate, lighter where it faces the sky."""
    plain(c, np.array(color) * 0.80, 0.10)
    n = c.canvas.n
    c.on(smooth(0.1, 0.95, n[:, 1] * 0.5 + n[:, 2] * 0.45 + 0.35 * c.noise(c.p, 0.05, 2)), np.minimum(np.array(color) * 1.35 + 0.05, 1), 0.65)
    if bands:
        c.on(np.abs((np.where(c.t > 0.03, c.t * 0.3, c.y) / bands) % 1 - 0.5) > 0.44, np.array(color) * 0.35, 0.8)
    if rivets:
        c.on((np.abs(c.edge - 0.012) < 0.005) & ((c.around / 0.030) % 1 < 0.35) & (c.kind == 0), np.array(color) * 0.35, 0.8)


def cables(c, color, size=0.055):
    knit(c, color, 0.012, 0.10)
    a = c.around / size
    w = np.abs((a + 0.10 * np.sin(c.y / 0.012)) % 1 - 0.5)
    c.on(np.abs(w - 0.20) < 0.05, np.array(color) * 0.62, 0.7)


def argyle(c, color, other, line, size=0.075):
    knit(c, color, 0.012, 0.06)
    a, b = c.around / size, c.y / size / 1.5
    u, v = a + b, a - b
    c.on((np.floor(u) % 2 == 0) & (np.floor(v) % 2 == 0), other)
    c.on((np.abs((u + 0.5) % 1 - 0.5) < 0.05) | (np.abs((v + 0.5) % 1 - 0.5) < 0.05), line, 0.7)


def checks(c, color, other, size=0.030):
    """Squares, for racing flags, ska bands and houndstooth from afar."""
    plain(c, color, 0.03)
    c.on((np.floor(c.around / size) + np.floor(np.where(c.t > 0.03, c.t * 0.3, c.y) / size)) % 2 == 0, other)


def herringbone(c, color, other, size=0.028):
    plain(c, color)
    a, b = c.around / size, c.y / size
    c.on(((b + np.where(np.floor(a) % 2 == 0, a % 1, 1 - a % 1)) * 2) % 1 < 0.45, other, 0.75)


def blocks(c, top_, middle, low, y0=1.10, y1=1.26, arms=None):
    """Three broad bands of color."""
    plain(c, middle)
    c.on(c.y > y1, top_); c.on(c.y < y0, low)
    c.on(c.t > 0.10, top_ if arms is None else arms)


def patches(c, colors, size=0.10):
    a, b = np.floor(c.around / size).astype(int), np.floor(np.where(c.t > 0.03, c.t * 0.3, c.y) / size).astype(int)
    pal = np.array(colors, np.float32)
    c.rgb[:] = pal[(a * 7 + b * 13 + (a * b) % 5) % len(pal)]
    c.on((np.abs((c.around / size) % 1 - 0.5) > 0.46) | (np.abs((np.where(c.t > 0.03, c.t * 0.3, c.y) / size) % 1 - 0.5) > 0.46), (0.10, 0.09, 0.08), 0.6)


def two_halves(c, left, right):
    """A jester: one color on each side, swapped below the belt."""
    plain(c, left)
    c.on((c.x < 0) ^ (c.y < 0.97), right)


def sequins(c, color):
    plain(c, np.array(color) * 0.75, 0.05)
    c.on(c.noise(c.p, 0.008, 1) > 0.62, np.minimum(np.array(color) * 1.7 + 0.15, 1), 0.8)


def stars(c, color, other, size=0.070):
    plain(c, color)
    row = np.floor(c.y / size)
    u, v = (c.around / size + row * 0.5) % 1 - 0.5, (c.y / size) % 1 - 0.5
    a, r = np.arctan2(u, v), np.hypot(u, v)
    c.on(r < 0.20 + 0.10 * np.cos(5 * a), other)


def splashes(c, color, others, size=0.030):
    plain(c, color)
    for k, q in enumerate(others):
        c.on(c.noise(c.p + 2.3 * (k + 1), size, 1) > 0.80, q)


def galaxy(c):
    c.rgb[:] = (0.05, 0.04, 0.13)
    c.on(smooth(0.45, 0.80, c.noise(c.p, 0.12, 3)), (0.36, 0.12, 0.42), 0.9); c.on(smooth(0.5, 0.85, c.noise(c.p + 5, 0.10, 3)), (0.10, 0.30, 0.55), 0.8)
    c.on(c.noise(c.p, 0.007, 1) > 0.86, WHITE)


def flames(c, color, low=(0.85, 0.62, 0.10), mid=(0.80, 0.26, 0.05), y=0.90, high=0.24):
    """Coming up from the hem."""
    plain(c, color)
    h = (np.where(c.t > 0.03, (2 - c.t) * 0.3, c.y - y)) / high + 0.55 * np.abs((c.around / 0.055) % 1 - 0.5) + 0.25 * c.noise(c.p, 0.05, 2)
    c.on(h < 0.80, mid); c.on(h < 0.52, low)


def skeleton(c, color=(0.05, 0.05, 0.06), bone=(0.84, 0.83, 0.76)):
    plain(c, color, 0.03)
    front = c.trunk & (c.y > 0.95)
    c.on(front & (c.ax < 0.012) & (c.y < 1.42), bone)
    for k in range(6):
        y = 1.36 - k * 0.042
        c.on(front & (np.abs(c.y - y + c.ax * 0.25) < 0.0085) & (c.ax < 0.125 - k * 0.004) & (c.ax > 0.018), bone)
    c.on(c.trunk & (np.abs(np.hypot(c.ax - 0.055, (c.y - 0.955) * 1.2) - 0.045) < 0.014) & (c.y > 0.86), bone)
    c.on((c.t > 0.10) & (np.abs(c.around) < 0.012) & (np.abs(c.t % 1) > 0.05), bone)
    leg = (c.y < 0.84) & (c.t < 0.03)
    c.on(leg & (np.abs(c.ax - 0.10) < 0.014) & (np.abs(c.y - 0.49) > 0.035), bone); c.on(leg & (np.hypot(c.ax - 0.10, c.y - 0.49) < 0.026), bone)


# -------------------------------------------------------------------- trim

def placket(c, color=WHITE, line=None, low=1.30):
    """A few buttons at the neck."""
    f = c.front & (c.kind == 0) & (c.y > low)
    c.on(f & (np.abs(c.ax - 0.015) < 0.003), line if line is not None else c.rgb.mean(0) * 0.5, 0.8)
    c.on(f & (np.hypot(c.x, (c.y - low) % 0.038 - 0.019) < 0.0062), color)


def sash(c, color, wide=0.036, back=True, flip=False):
    """From one shoulder to the other hip."""
    d = np.abs(((-c.x if flip else c.x) - (c.y - 1.22) * 0.55) * 0.876)
    c.on(c.trunk & (d < wide) & (c.y > 0.9) & (back | (c.z > 0)), color)


def suspenders(c, color, belt=None):
    c.on(c.trunk & (np.abs(c.ax - 0.080) < 0.014) & (c.kind == 0) & (c.y > 0.9), color)
    if belt is not None:
        c.on(c.trunk & (np.abs(c.y - 0.965) < 0.022), belt)


def belt(c, color, y=1.02, high=0.020, buckle=(0.74, 0.62, 0.28)):
    c.on(c.trunk & (np.abs(c.y - y) < high), color)
    if buckle is not None:
        c.on(c.front & (np.abs(c.y - y) < high * 1.1) & (c.ax < 0.024), buckle); c.on(c.front & (np.abs(c.y - y) < high * 0.55) & (c.ax < 0.013), color)


def shirt_front(c, color=(0.86, 0.85, 0.82), tie_=(0.06, 0.06, 0.07), button=(0.08, 0.08, 0.09)):
    """What a printed tuxedo shows."""
    d = 0.42 * np.clip(c.y - 1.08, 0, 0.4)
    f = c.front & (c.kind == 0)
    c.on(f & (c.ax < d * 0.62) & (c.y > 1.08), color)
    c.on(f & (np.abs(c.ax - d * 0.62) < 0.016) & (c.y > 1.08), np.array(tie_) * 0.6)
    c.on(f & (np.abs(c.y - 1.395) < 0.008 + c.ax * 0.45) & (c.ax < 0.042), tie_)
    c.on(f & (np.hypot(c.x, (c.y - 1.10) % 0.065 - 0.032) < 0.006) & (c.y > 1.10) & (c.y < 1.36), button)


def straps_across(c, color, rows=(1.05, 1.16, 1.27), high=0.010, buckle=None):
    for y in rows:
        c.on(c.trunk & (np.abs(c.y - y) < high), color)
        if buckle is not None:
            c.on(c.front & (np.abs(c.y - y) < high * 1.3) & (c.ax < 0.016), buckle)


def ribs_across(c, amount=0.40, size=0.034, where=None):
    """Padding sewn in rows, up and down the body or along an arm."""
    q = np.where(c.t > 0.03, c.t * 0.3, c.y) / size
    c.rgb *= (1 - amount * (np.abs(q % 1 - 0.5) > 0.40) * (1.0 if where is None else where))[:, None]


def cap_of(c, color, y, r=0.050, line=None):
    """The hard shell of a knee or elbow pad: in front on a leg, behind on an arm."""
    arm = c.t > 0.03
    d = np.where(arm, np.hypot((c.t - 1.0) * 0.30 * 1.1, c.around * 0.9), np.hypot(c.ax - 0.10, (c.y - y) * 0.9))
    f = np.where(arm, c.z < -0.045, c.z > 0.0)
    c.on(f & (d < r), color)
    if line is not None:
        c.on(f & (np.abs(d - r) < 0.006), line)


def visor(c, color, y=1.655, high=0.036, rim=None):
    m = (c.z > 0.035) & (np.abs(c.y - y) < high)
    if rim is not None:
        c.on((c.z > 0.028) & (np.abs(c.y - y) < high + 0.010), rim)
    c.on(m, color)
    c.on(m & (np.abs(c.y - y - 0.012 - c.x * 0.25) < 0.005), WHITE, 0.45)


def slits(c, color=(0.03, 0.03, 0.035), y=1.658, high=0.010, wide=0.050, breaths=True):
    """The eyes of a mask or a knight's helmet, and holes to breathe through."""
    c.on((c.z > 0.02) & (np.abs(c.y - y) < high) & (c.ax > 0.008) & (c.ax < wide), color)
    if breaths:
        c.on((c.z > 0.03) & (c.y < 1.615) & (c.y > 1.555) & (np.hypot((c.ax / 0.016) % 1 - 0.5, (c.y / 0.016) % 1 - 0.5) < 0.28) & (c.ax < 0.045), color)


def eyes(c, color=(0.03, 0.03, 0.035), r=0.019, y=1.658, x=0.033, tilt=0.0):
    c.on((c.z > 0.02) & (np.hypot((c.ax - x) * 0.85, c.y - y - (c.ax - x) * tilt) < r), color)


def mouth(c, color, y=1.578, wide=0.040, high=0.012, teeth=None, smile=0.0):
    d = np.abs(c.y - y - smile * (c.ax / 0.04) ** 2 * 0.02)
    m = (c.z > 0.02) & (c.ax < wide) & (d < high * np.sqrt(np.clip(1 - (c.ax / wide) ** 2, 0, 1)))
    c.on(m, color)
    if teeth is not None:
        c.on(m & ((c.ax / 0.012) % 1 > 0.25) & (d < high * 0.75), teeth)


def toes(c, color, x=0.0):
    """Where feet show between straps, the sole keeps its color; this darkens the inside."""
    c.on((c.y > 0.020), color)


def laces(c, color, low=0.05, high=0.40):
    f = (c.z > 0.0) & (np.abs(c.ax - 0.10) < 0.018) & (c.y > low) & (c.y < high)
    c.on(f & (((c.y + np.abs(c.ax - 0.10)) / 0.020) % 1 < 0.35), color)


def moon_face(c, skin, *, brows=None):
    """A rubber mask of somebody."""
    plain(c, skin, 0.05)
    eyes(c); mouth(c, (0.25, 0.05, 0.05))
    if brows is not None:
        c.on((c.z > 0.02) & (np.abs(c.y - 1.688 - (c.ax - 0.03) * 0.15) < 0.006) & (c.ax > 0.010) & (c.ax < 0.055), brows)
