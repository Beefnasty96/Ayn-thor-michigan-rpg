"""Textures of the barns and farmyards: fieldstone, shingles, silo staves, hay, barn quilts, an old painted
advertisement. make_furniture_textures.py puts them on the second page of its sheet (they keep their own colours)."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from make_textures import N, X, Y, courses, grime, step, voronoi, wood_grain

FONTS = Path(__file__).resolve().parent / "fonts"


def plain(t, color, light=0.05):
    t.c = np.array(color, float)[None, None] * (1 + light * t.noise(0.4, 1.8) + light * 0.6 * t.noise(0.015, 0.8))[..., None]


def straws(t, count, length, width, colors, spread=np.pi, way=0.0, dark=0.6):
    """Stalks lying over each other, the last ones lightest."""
    s = N * 2
    im = Image.fromarray((np.clip(t.c, 0, 1) * 255).astype(np.uint8)).resize((s, s), Image.BILINEAR)
    d = ImageDraw.Draw(im)
    pal = np.array(colors, float)
    k = s / t.w
    for q in range(count):
        x, y = t.rng.random(2) * s
        a = way + t.rng.uniform(-spread, spread)
        L = t.rng.uniform(*length) * k
        c = np.clip(pal[t.rng.integers(len(pal))] * t.rng.normal(1, 0.09) * (dark + (1.1 - dark) * q / count), 0, 1)
        dx, dy = math.cos(a) * L, math.sin(a) * L * t.w / t.hm
        for ox in (0, s, -s):
            for oy in (0, s, -s):
                if -L < x + ox < s + L and -L * 2 < y + oy < s + L * 2:
                    d.line([x + ox, y + oy, x + ox + dx, y + oy + dy], fill=tuple((c * 255).astype(int)), width=max(1, int(t.rng.uniform(*width) * k)))
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255


HAY = [(0.72, 0.62, 0.36), (0.64, 0.56, 0.31), (0.78, 0.69, 0.43), (0.58, 0.53, 0.28), (0.66, 0.60, 0.38)]


def stone(t):
    """Fieldstones as they came off the fields, laid in mortar."""
    ids, d = voronoi(t, 46, 1.25, 2)
    pal = np.array([(0.52, 0.49, 0.45), (0.60, 0.53, 0.44), (0.44, 0.41, 0.40), (0.56, 0.42, 0.35), (0.63, 0.60, 0.55), (0.40, 0.42, 0.44), (0.50, 0.44, 0.36)])
    t.c = pal[t.rng.integers(0, len(pal), 46)][ids]
    t.tone(ids, 0.09, 0.02)
    t.shade(0.07 * t.noise(0.05, 1.4) + 0.05 * t.noise(0.012, 0.7))
    inside = step(0.010, 0.030, d + 0.004 * t.noise(0.04, 1.2))
    dome = np.sqrt(np.clip(d / 0.10, 0, 1))
    t.h += inside * (0.02 + 0.03 * dome)
    t.shade(-0.22 * (1 - dome) * inside)
    t.paint(1 - inside, np.array((0.63, 0.60, 0.54)) * (1 + 0.07 * t.noise(0.012, 0.6)[..., None]))
    grime(t, 0.09, 0.8)


def shingles(t):
    rows = 12
    ids, d, u, v = courses(t, rows, t.hm / rows, lambda q: t.rng.uniform(0.7, 1.3, 11), lambda q: t.rng.random())
    plain(t, (0.40, 0.38, 0.35), 0.03)
    t.tone(ids, 0.11, 0.025)
    t.shade(0.07 * t.noise(0.01, 0.5))
    low = v / (t.hm / rows)
    t.h += low * 0.010
    t.shade(-0.38 * step(0.14, 0.0, low) - 0.30 * step(0.006, 0.002, d) + 0.07 * step(0.7, 1.0, low))
    t.paint(step(1.0, 2.4, t.noise(0.35, 1.6)) * 0.35, (0.34, 0.38, 0.26))      # moss
    grime(t, 0.08, 0.7)


def staves(t):
    """The side of a concrete silo: staves, and the steel hoops that hold them."""
    ids, d, u, v = courses(t, 2, t.hm / 2, lambda q: [1] * 6, lambda q: 0.0)
    plain(t, (0.66, 0.64, 0.60), 0.045)
    ids2 = (X * 6).astype(int) + 6 * ((Y + 0.5 * ((X * 6).astype(int) % 2)) % 1.0 * 1).astype(int)
    t.tone(ids2, 0.045, 0.01)
    x = np.abs((X * 6) % 1.0 - 0.0)
    joint = np.minimum(x, 1 - x) * t.w / 6
    y = np.abs((Y + 0.5 * ((X * 6).astype(int) % 2)) % 1.0)
    joint = np.minimum(joint, np.minimum(y, 1 - y) * t.hm)
    t.shade(-0.30 * step(0.010, 0.002, joint))
    streak = np.clip(t.noise(0.5, 1.4, 6.0, 0.25), 0, 3)
    t.shade(-0.07 * streak)
    for h in (0.25, 0.75):
        e = np.abs(Y - h) * t.hm
        t.shade(-0.22 * step(0.040, 0.012, np.where(Y > h, e, 9)))
        t.paint((e < 0.010).astype(float), (0.40, 0.33, 0.28))
        t.h += 0.012 * (e < 0.010)
    # Rust runs down from the hoops.
    for h in (0.25, 0.75):
        run = np.clip(1 - ((Y - h) % 1.0) * 4, 0, 1) * np.clip(t.noise(0.10, 1.2, 1.0, 0.08), 0, 2) * 0.22
        t.paint(run, (0.52, 0.38, 0.28))


def straw(t):
    """Loose straw over a barn's floor."""
    plain(t, (0.50, 0.42, 0.24), 0.03)
    straws(t, 1500, (0.10, 0.26), (0.014, 0.022), HAY, dark=0.72)


def dirt(t):
    """Trodden earth with bits of straw."""
    plain(t, (0.40, 0.32, 0.23), 0.08)
    t.shade(0.05 * t.noise(0.012, 0.6))
    straws(t, 150, (0.06, 0.16), (0.012, 0.018), HAY, dark=0.8)
    ids, d = voronoi(t, 700)
    few = (t.rng.random(700) < 0.05)[ids]
    t.paint(few * step(0.004, 0.012, d), (0.50, 0.46, 0.41))


def bale(t):
    """The long side of a small bale with its two strings."""
    plain(t, (0.50, 0.43, 0.24), 0.08)
    straws(t, 620, (0.05, 0.16), (0.007, 0.011), HAY, 0.35, math.pi / 2, 0.70)
    straws(t, 60, (0.05, 0.14), (0.007, 0.010), HAY, 0.6, 0.0, 0.9)
    flake = np.abs((X * 9 + 0.12 * t.noise(0.2, 1.2)) % 1.0 - 0.5)
    t.shade(-0.30 * step(0.10, 0.0, flake))
    e = np.minimum(np.minimum(X, 1 - X) * t.w, np.minimum(Y, 1 - Y) * t.hm)
    t.shade(-0.40 * step(0.035, 0.0, e))
    for y in (0.27, 0.73):
        q = np.abs(Y - y) * t.hm
        t.shade(-0.25 * step(0.018, 0.004, q))
        t.paint((q < 0.0065).astype(float), (0.80, 0.50, 0.22))


def spiral(t):
    """The end of a round bale."""
    plain(t, (0.46, 0.39, 0.22), 0.08)
    r = np.hypot(X - 0.5, Y - 0.5) * 2
    a = np.arctan2(Y - 0.5, X - 0.5)
    s = N * 2
    im = Image.fromarray((np.clip(t.c, 0, 1) * 255).astype(np.uint8)).resize((s, s))
    d = ImageDraw.Draw(im)
    for q in range(5200):
        rr, aa = math.sqrt(t.rng.random()) * s * 0.52, t.rng.uniform(0, 2 * math.pi)
        x, y = s / 2 + math.cos(aa) * rr, s / 2 + math.sin(aa) * rr
        b = aa + math.pi / 2 + t.rng.normal(0, 0.22)
        L = t.rng.uniform(0.02, 0.07) * s
        c = np.clip(np.array(HAY[t.rng.integers(5)]) * t.rng.normal(1, 0.1) * (0.6 + 0.5 * q / 5200), 0, 1)
        d.line([x, y, x + math.cos(b) * L, y + math.sin(b) * L], fill=tuple((c * 255).astype(int)), width=4)
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255
    turn = (r * 7 - a / (2 * math.pi) + 0.10 * t.noise(0.2, 1.2)) % 1.0
    t.shade(-0.32 * step(0.22, 0.0, np.minimum(turn, 1 - turn)) - 0.30 * step(0.90, 1.02, r))


def ears(t):
    """Ears of corn piled up in a crib."""
    plain(t, (0.24, 0.16, 0.09), 0.1)
    s = N * 2
    im = Image.fromarray((np.clip(t.c, 0, 1) * 255).astype(np.uint8)).resize((s, s))
    d = ImageDraw.Draw(im)
    k = s / t.w
    for q in range(230):
        x, y = t.rng.random(2) * s
        a = t.rng.normal(0, 0.55) + (math.pi if t.rng.random() < 0.5 else 0)
        L, w = t.rng.uniform(0.15, 0.20) * k, t.rng.uniform(0.020, 0.026) * k
        c = np.array([(0.90, 0.68, 0.20), (0.86, 0.60, 0.16), (0.94, 0.76, 0.32), (0.74, 0.42, 0.14)][t.rng.integers(4)]) * (0.55 + 0.5 * q / 230)
        ca, sa = math.cos(a), math.sin(a)
        for ox in (0, s, -s):
            for oy in (0, s, -s):
                if not (-L < x + ox < s + L and -L < y + oy < s + L):
                    continue
                P = lambda u, v: (x + ox + ca * u - sa * v, y + oy + sa * u + ca * v)  # noqa: E731
                d.polygon([P(-L / 2 + 5, 5 - w * .9), P(L * .3 + 5, 5 - w * .9), P(L / 2 + 5, 5), P(L * .3 + 5, 5 + w * .9), P(-L / 2 + 5, 5 + w * .9)], fill=(24, 15, 8))
                d.polygon([P(-L / 2, -w), P(L * .3, -w), P(L / 2, 0), P(L * .3, w), P(-L / 2, w)], fill=tuple((np.clip(c, 0, 1) * 255).astype(int)))
                for v in (-0.6, -0.2, 0.2, 0.6):
                    d.line([P(-L / 2, v * w), P(L * .32, v * w)], fill=tuple((np.clip(c * 0.72, 0, 1) * 255).astype(int)), width=2)
                d.ellipse([P(-L / 2, 0)[0] - w * .7, P(-L / 2, 0)[1] - w * .7, P(-L / 2, 0)[0] + w * .7, P(-L / 2, 0)[1] + w * .7], fill=tuple((np.clip(np.array((0.66, 0.50, 0.34)) * (0.6 + 0.4 * q / 230), 0, 1) * 255).astype(int)))
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255


def quilt(t, blocks, back):
    """A painted square of a quilt, as they hang on barns: the block is given in triangles on a 4 x 4 grid."""
    s = N * 2
    im = Image.new("RGB", (s, s), back)
    d = ImageDraw.Draw(im)
    m = s * 0.045
    k = (s - 2 * m) / 4
    for col, pts in blocks:
        for q in range(4):                       # the same in all four corners
            p = pts
            for _ in range(q):
                p = [(4 - y, x) for x, y in p]
            d.polygon([(m + x * k, m + y * k) for x, y in p], fill=col)
    d.rectangle([0, 0, s - 1, s - 1], outline=(246, 243, 234), width=int(m))
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255
    t.shade(0.03 * t.noise(0.3, 1.5) + 0.02 * t.noise(0.01, 0.6))
    grime(t, 0.05, 0.6)


def quilt_star(t):
    blue, red, gold, cream = (34, 62, 120), (178, 40, 38), (232, 172, 48), (244, 238, 222)
    quilt(t, [(blue, [(0, 0), (1, 0), (1, 1), (0, 1)]), (red, [(2, 0), (3, 1), (2, 2)]), (gold, [(2, 0), (1, 1), (2, 2)]), (blue, [(1, 1), (2, 2), (1, 2)]),
              (red, [(1, 0), (2, 0), (1, 1)]), (gold, [(0.5, 0), (1, 0.5), (0.5, 1), (0, 0.5)])], cream)


def quilt_wheel(t):
    green, rust, gold, white = (36, 92, 62), (190, 86, 34), (240, 196, 80), (240, 240, 232)
    quilt(t, [(green, [(0, 0), (2, 0), (0, 2)]), (white, [(0.5, 0.5), (1.5, 0.5), (0.5, 1.5)]), (rust, [(2, 2), (2, 0), (3, 1)]), (gold, [(2, 2), (2, 0), (1, 1)]),
              (green, [(2, 2), (2.5, 1.5), (2.5, 0.5), (3, 1), (3, 2)])], (246, 240, 224))


def mural(t):
    """An old advertisement painted on the boards of a barn, half gone."""
    n = 14
    ids = (X * n).astype(int)
    t.c = np.ones((N, N, 3)) * np.array((0.15, 0.14, 0.14))
    s = N * 2
    im = Image.new("L", (s, s), 0)
    gold = Image.new("L", (s, s), 0)
    d, g = ImageDraw.Draw(im), ImageDraw.Draw(gold)
    f = lambda name, px: ImageFont.truetype(str(FONTS / name), px)  # noqa: E731

    def line(dr, y, words, name, px, wide):
        font = f(name, px)
        px = int(px * min(1.0, wide * s / font.getlength(words)))
        dr.text((s / 2, y * s), words, font=f(name, px), fill=255, anchor="mm")

    line(d, 0.12, "CHEW", "AlfaSlabOne-Regular.ttf", 190, 0.6)
    line(g, 0.36, "MULE BREATH", "AlfaSlabOne-Regular.ttf", 300, 0.94)
    line(g, 0.58, "TOBACCO", "AlfaSlabOne-Regular.ttf", 260, 0.94)
    line(d, 0.77, "TREAT YOURSELF", "Rye-Regular.ttf", 130, 0.86)
    line(d, 0.90, "TO THE WORST", "Rye-Regular.ttf", 130, 0.86)
    white = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    yellow = np.asarray(gold.resize((N, N), Image.LANCZOS), float) / 255
    worn = 1 - 0.75 * step(0.2, 1.4, t.noise(0.35, 1.4, 1.0, 0.25))
    t.paint(white * worn, (0.90, 0.88, 0.82))
    t.paint(yellow * worn, (0.90, 0.72, 0.24))
    bare = step(0.8, 1.8, t.noise(0.22, 1.3, 1.6, 0.14))
    t.paint(bare * 0.8, np.array((0.46, 0.41, 0.36)) * (1 + 0.10 * t.noise(0.02, 1.0, 1.0, 0.05)[..., None]))
    t.tone(ids, 0.07, 0.01)
    e = np.abs((X * n) % 1.0 - 0.5)
    t.shade(-0.55 * step(0.47, 0.495, e))
    wood_grain(t, ids, "y", 0.05)


def lugs(t):
    """The tread of a tractor's back tire, round the tire along x: bars like arrow heads."""
    plain(t, (0.13, 0.13, 0.13), 0.06)
    v = np.abs(Y - 0.5) * 2
    bar = np.abs(((X * 4 + 0.55 * v + 0.5 * (Y > 0.5)) % 1.0) - 0.5)
    on = step(0.30, 0.22, bar) * step(1.0, 0.94, v) * step(0.0, 0.06, v)
    t.h += on * 0.012
    t.shade(0.40 * on - 0.25 * step(0.36, 0.30, np.abs(bar - 0.33) + 0.27))
    t.paint(step(0.6, 2.0, t.noise(0.3, 1.5)) * 0.35, (0.30, 0.25, 0.19))


def sack(t):
    """A sack of chicken feed."""
    s = N * 2
    im = Image.new("RGB", (s, s), (214, 198, 162))
    d = ImageDraw.Draw(im)
    f = lambda name, px: ImageFont.truetype(str(FONTS / name), px)  # noqa: E731
    d.rectangle([0, s * .08, s, s * .15], fill=(178, 44, 36))
    d.rectangle([0, s * .86, s, s * .93], fill=(178, 44, 36))
    d.text((s / 2, s * .25), "CLUCK YEAH", font=f("AlfaSlabOne-Regular.ttf", 142), fill=(178, 44, 36), anchor="mm")
    d.text((s / 2, s * .77), "LAYER MASH", font=f("AlfaSlabOne-Regular.ttf", 132), fill=(40, 52, 92), anchor="mm")
    d.ellipse([s * .27, s * .33, s * .73, s * .69], fill=(240, 196, 72))
    # A hen.
    w = (250, 248, 240)
    d.ellipse([s * .37, s * .44, s * .60, s * .62], fill=w)
    d.polygon([(s * .40, s * .52), (s * .33, s * .40), (s * .46, s * .47)], fill=w)
    d.polygon([(s * .53, s * .50), (s * .57, s * .39), (s * .63, s * .40), (s * .61, s * .55)], fill=w)
    d.ellipse([s * .555, s * .365, s * .635, s * .435], fill=w)
    d.polygon([(s * .63, s * .39), (s * .67, s * .405), (s * .63, s * .415)], fill=(226, 130, 30))
    for x in (.572, .592, .612):
        d.ellipse([s * x - 13, s * .343, s * x + 13, s * .377], fill=(200, 40, 36))
    d.ellipse([s * .605, s * .388, s * .616, s * .399], fill=(20, 20, 20))
    for x in (.46, .52):
        d.line([s * x, s * .61, s * x, s * .665], fill=(226, 130, 30), width=9)
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255
    fold = t.noise(0.30, 2.6)
    t.h += 0.004 * fold
    t.shade(0.06 * fold + 0.03 * np.sin(X * 2 * np.pi * 60) * np.sin(Y * 2 * np.pi * 60))
    grime(t, 0.08, 0.4)


# Pictures of several colours: make_furniture_textures.py keeps more than four of them, although they take a tint.
PRINTS = {"FM_STONE", "FM_DIRT", "FM_STRAW", "FM_BALE", "FM_SPIRAL", "FM_EARS", "FM_QUILT_A", "FM_QUILT_B", "FM_MURAL", "FM_SACK"}

# name, function, meters covered (x, y), roughness
SKINS = [
    ("FM_STONE", stone, 1.8, 1.8, .95), ("FM_SHINGLES", shingles, 1.8, 1.8, .95), ("FM_STAVES", staves, 1.6, 1.6, .90), ("FM_STRAW", straw, 1.6, 1.6, 1),
    ("FM_DIRT", dirt, 1.8, 1.8, 1), ("FM_BALE", bale, .92, .42, 1), ("FM_SPIRAL", spiral, 1, 1, 1), ("FM_EARS", ears, .9, .9, .80),
    ("FM_QUILT_A", quilt_star, 1, 1, .70), ("FM_QUILT_B", quilt_wheel, 1, 1, .70), ("FM_MURAL", mural, 1, 1, .90), ("FM_LUGS", lugs, 1.0, .5, .95),
    ("FM_SACK", sack, 1, 1, .95),
]
