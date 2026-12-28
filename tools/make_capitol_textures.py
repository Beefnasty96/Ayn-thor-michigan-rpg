#!/usr/bin/env python3
"""Draws the paintings, stencils, carpets, glass and signs of the State Capitol in Lansing (scripts/capitol*.gd).

The real ones cover nine acres of walls and ceilings; these are drawn after descriptions of them, none is a photograph
or a copy of one, so there is nothing to license.

  game/textures/capitol.jpg       a grid of 256 px layers
  game/scripts/capitol_pics.gd    their numbers for GDScript

  python3 tools/make_capitol_textures.py [--sheet sheet.jpg] [--only NAME,NAME]
"""
import argparse
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from make_furniture_textures import ROOT, _font

SIZE, BIG = 256, 512
GRID, ROWS = 8, 12

GOLD, GOLD_HI, GOLD_LOW = (202, 160, 74), (240, 210, 130), (140, 98, 40)
TERRA, BRICK, TEAL, DEEP = (176, 92, 62), (128, 52, 40), (74, 128, 122), (34, 70, 72)
CREAM, IVORY, BUFF, OLIVE = (232, 216, 182), (244, 236, 214), (206, 178, 132), (120, 118, 74)
NAVY, BLUE, SKY, SILVER = (28, 42, 82), (62, 92, 148), (136, 166, 200), (196, 202, 208)
WALNUT, WALNUT_LOW, WALNUT_HI = (122, 78, 48), (78, 46, 28), (166, 114, 72)
INK, PAPER = (30, 26, 24), (242, 234, 214)
RUBY, ETCH = (150, 24, 30), (246, 236, 230)


# ------------------------------------------------------------------ helpers

def canvas(col, w=BIG, h=BIG):
    im = Image.new("RGB", (w, h), col)
    return im, ImageDraw.Draw(im)


def noise(seed, power=1.6, w=BIG, h=BIG, stretch=(1.0, 1.0)):
    """Smooth random values, 0..1, that repeat without a seam."""
    r = np.random.default_rng(seed)
    f = np.fft.rfft2(r.standard_normal((h, w)))
    fy = np.fft.fftfreq(h)[:, None] * h * stretch[1]
    fx = np.fft.rfftfreq(w)[None] * w * stretch[0]
    k = np.sqrt(fx * fx + fy * fy)
    k[0, 0] = 1
    v = np.fft.irfft2(f / k ** power, (h, w))
    v -= v.min()
    return v / v.max()


def grain(im, amount=10, seed=1, power=0.6):
    a = np.asarray(im, float)
    return Image.fromarray(np.clip(a + (noise(seed, power, im.width, im.height)[..., None] - 0.5) * 2 * amount, 0, 255).astype(np.uint8))


def lit(height, col, deep=3.0):
    """A relief with this height, carved from col, lit from the upper left."""
    gy, gx = np.gradient(height)
    s = np.clip(1.0 + (gx + gy) * deep, 0.45, 1.5)
    s *= 0.82 + 0.22 * np.clip(height / max(height.max(), 1e-6), 0, 1)
    return Image.fromarray(np.clip(np.array(col, float)[None, None] * s[..., None], 0, 255).astype(np.uint8))


def polar(cx, cy, r, a):
    return cx + r * np.cos(a), cy + r * np.sin(a)


def rosette(d, x, y, r, n, col, heart=None, line=None):
    for k in range(n):
        a = 2 * np.pi * k / n
        px, py = polar(x, y, r * 0.58, a)
        w = r * 0.95 * np.sin(np.pi / n)
        pts = []
        for q in range(12):
            b = 2 * np.pi * q / 12
            u, v = np.cos(b) * r * 0.42, np.sin(b) * w
            pts.append((px + u * np.cos(a) - v * np.sin(a), py + u * np.sin(a) + v * np.cos(a)))
        d.polygon(pts, fill=col, outline=line)
    d.ellipse([x - r * 0.22, y - r * 0.22, x + r * 0.22, y + r * 0.22], fill=heart or col, outline=line)


def fleur(d, x, y, r, col, turn=0.0):
    def p(u, v):
        return x + (u * np.cos(turn) - v * np.sin(turn)) * r, y + (u * np.sin(turn) + v * np.cos(turn)) * r
    d.polygon([p(0, -1), p(0.24, -0.45), p(0.13, 0.12), p(-0.13, 0.12), p(-0.24, -0.45)], fill=col)
    for s in (-1, 1):
        d.line([p(s * 0.10, 0.10), p(s * 0.36, -0.22), p(s * 0.62, -0.40), p(s * 0.80, -0.18), p(s * 0.66, 0.02)], fill=col, width=max(2, int(r * 0.17)), joint="curve")
    d.rectangle([min(p(-0.4, 0.10)[0], p(0.4, 0.24)[0]), min(p(-0.4, 0.10)[1], p(0.4, 0.24)[1]), max(p(-0.4, 0.10)[0], p(0.4, 0.24)[0]), max(p(-0.4, 0.10)[1], p(0.4, 0.24)[1])], fill=col)
    d.polygon([p(-0.12, 0.24), p(0.12, 0.24), p(0.26, 0.66), p(0, 0.5), p(-0.26, 0.66)], fill=col)


def leaf(d, x, y, a, long, wide, col, vein=None):
    pts = [(0, 0)]
    for s in (1, -1):
        for q in (range(1, 8) if s == 1 else range(6, 0, -1)):
            t = q / 7
            pts.append((t * long, s * wide * np.sin(np.pi * t ** 0.8) * 0.5))
    c, n = np.cos(a), np.sin(a)
    d.polygon([(x + u * c - v * n, y + u * n + v * c) for u, v in pts], fill=col)
    if vein:
        d.line([(x, y), (x + long * 0.86 * c, y + long * 0.86 * n)], fill=vein, width=max(1, int(wide * 0.1)))


def scroll(d, x, y, r, a0, hand, col, w=7, leaves=None):
    """A tendril that rolls up, as all the stencils have; hand 1 or -1: which way."""
    pts = []
    for q in range(46):
        t = q / 45
        a = a0 + hand * t * 3.6 * np.pi / 1.55
        s = r * (1 - 0.80 * t)
        pts.append((x + s * np.cos(a), y + s * np.sin(a)))
    d.line(pts, fill=col, width=w, joint="curve")
    ex, ey = pts[-1]
    d.ellipse([ex - w * 1.3, ey - w * 1.3, ex + w * 1.3, ey + w * 1.3], fill=col)
    if leaves:
        for q in (6, 13, 20):
            (ax, ay), (bx, by) = pts[q], pts[q + 1]
            leaf(d, ax, ay, np.arctan2(by - ay, bx - ax) - hand * 0.9, r * 0.52, r * 0.26, leaves)


def text(d, words, cx, cy, size, col, most=None, line=None, bold=True):
    f = _font(size, bold) if _takes_two() else _font(size)
    w = d.textlength(words, font=f)
    if most and w > most:
        size = max(8, int(size * most / w))
        f = _font(size, bold) if _takes_two() else _font(size)
    d.text((cx, cy), words, font=f, fill=col, anchor="mm", stroke_width=2 if line else 0, stroke_fill=line)


def _takes_two():
    import inspect
    return len(inspect.signature(_font).parameters) > 1


# ------------------------------------------------------------------ outside

_relief = None


def relief(k):
    """The gable over the east front, "The Rise and Progress of Michigan": a woman with a book and a globe between what the
    state lived from: the plow and the horn of plenty, ships, mines and the woods. Four pictures side by side."""
    def go():
        global _relief
        if _relief is None:
            w, h = BIG * 4, BIG
            im = Image.new("L", (w, h), 0)
            d = ImageDraw.Draw(im)

            def man(x, y, s, robe=True, arm=0.5, sit=False, lv=200):
                # y: where the feet are; s: height in pixels
                if sit:
                    d.polygon([(x - s * 0.16, y), (x + s * 0.36, y), (x + s * 0.34, y - s * 0.32), (x + s * 0.08, y - s * 0.38), (x + s * 0.10, y - s * 0.72), (x - s * 0.14, y - s * 0.72), (x - s * 0.18, y - s * 0.3)], fill=lv)
                    top = y - s * 0.74
                else:
                    d.polygon([(x - s * 0.19, y), (x + s * 0.20, y), (x + s * 0.11, y - s * 0.48), (x + s * 0.15, y - s * 0.80), (x - s * 0.15, y - s * 0.80), (x - s * 0.10, y - s * 0.48)], fill=lv)
                    for q in (-0.10, -0.03, 0.05, 0.12):
                        d.line([(x + s * q * 0.6, y - s * 0.5), (x + s * q * 1.3, y)], fill=lv - 70, width=5)
                    top = y - s * 0.82
                d.ellipse([x - s * 0.075, top - s * 0.16, x + s * 0.075, top + s * 0.02], fill=lv + 40)
                for e in (-1, 1):
                    d.line([(x + e * s * 0.13, top + s * 0.06), (x + e * s * 0.27, top + s * (0.22 if e * arm < 0 else 0.10)), (x + e * s * 0.36, top + s * (0.05 if e * arm > 0 else 0.30))], fill=lv + 20, width=int(s * 0.07), joint="curve")

            base = h - 26
            d.rectangle([0, base, w, h], fill=120)
            c = w // 2
            # Michigan, with the book and the globe.
            man(c, base, 400, arm=1, lv=190)
            d.rectangle([c + 120, base - 330, c + 190, base - 270], fill=235)
            d.ellipse([c - 200, base - 215, c - 110, base - 125], fill=235)
            d.line([(c - 155, base - 215), (c - 155, base - 125)], fill=150, width=5)
            d.arc([c - 180, base - 215, c - 130, base - 125], 0, 360, fill=150, width=5)
            # To the left somebody sits and looks at her, then the plow, the horn of plenty, corn and a wigwam.
            man(c - 340, base, 290, sit=True, arm=1, lv=180)
            d.polygon([(c - 560, base), (c - 470, base - 190), (c - 380, base)], fill=110)
            x = c - 650
            d.line([(x - 90, base - 30), (x + 70, base - 60), (x + 120, base - 120)], fill=215, width=16)
            d.line([(x + 40, base - 58), (x + 110, base - 96)], fill=215, width=12)
            d.polygon([(x - 100, base), (x - 10, base - 66), (x + 6, base)], fill=235)
            d.ellipse([x - 160, base - 70, x - 90, base], outline=220, width=12)
            for q in range(7):
                r = 40 - q * 5
                d.ellipse([x - 230 - q * 26 - r, base - 24 - q * 5 - r * 0.5 - 12, x - 230 - q * 26 + r, base - 24 - q * 5 + r * 0.5 + 6], fill=170 + q * 8)
            for q in range(9):
                d.ellipse([x - 215 + (q % 3) * 22, base - 62 + (q // 3) * 20, x - 193 + (q % 3) * 22, base - 40 + (q // 3) * 20], fill=236)
            # To the right a ship, an anchor, barrels, a miner at the rock and logs with a saw.
            man(c + 330, base, 280, arm=-1, lv=180)
            x = c + 520
            d.polygon([(x - 90, base - 50), (x + 100, base - 50), (x + 70, base - 4), (x - 66, base - 4)], fill=215)
            d.line([(x - 10, base - 50), (x - 10, base - 210)], fill=215, width=9)
            d.polygon([(x - 4, base - 200), (x - 4, base - 70), (x + 82, base - 70)], fill=196)
            d.polygon([(x - 18, base - 180), (x - 18, base - 70), (x - 78, base - 70)], fill=186)
            x = c + 690
            d.rounded_rectangle([x - 34, base - 90, x + 26, base], 14, fill=205)
            d.line([(x - 40, base - 62), (x + 32, base - 62)], fill=150, width=5)
            d.line([(x + 50, base - 8), (x + 112, base - 106)], fill=220, width=10)
            d.arc([x + 62, base - 132, x + 158, base - 60], 200, 330, fill=236, width=12)
            for q in range(3):
                d.ellipse([x + 170 + q * 46, base - 44, x + 214 + q * 46, base], fill=215)
                d.ellipse([x + 182 + q * 46, base - 32, x + 202 + q * 46, base - 12], fill=160)
            d.ellipse([x + 193, base - 82, x + 237, base - 40], fill=205)
            hgt = np.asarray(im, float) / 255
            smooth = np.asarray(im.filter(ImageFilter.GaussianBlur(7)), float) / 255
            fine = np.asarray(im.filter(ImageFilter.GaussianBlur(2)), float) / 255
            v = smooth * 9 + fine * 5 + noise(4, 1.3, w, h) * 0.6
            _relief = lit(v, (206, 190, 158), 0.9)
            assert hgt.size
        return _relief.crop((k * BIG, 0, (k + 1) * BIG, BIG))
    return go


def cut_stone(rows):
    def go():
        im, d = canvas((205, 192, 164))
        im = grain(im, 16, 3)
        d = ImageDraw.Draw(im)
        for q, (words, size) in enumerate(rows):
            y = BIG * (q + 0.5) / len(rows)
            text(d, words, BIG // 2 + 2, y + 3, size, (240, 230, 206), BIG - 60)
            text(d, words, BIG // 2, y, size, (96, 84, 66), BIG - 60)
        return im
    return go


def arms(d, cx, cy, r, back=None):
    """The coat of arms: an elk and a moose hold a shield with a man on a peninsula, an eagle over it, three mottos."""
    if back:
        d.ellipse([cx - r * 1.25, cy - r * 1.25, cx + r * 1.25, cy + r * 1.25], fill=back)
    brown, tan = (112, 72, 40), (150, 106, 62)
    for s, horn in ((-1, "elk"), (1, "moose")):
        x = cx + s * r * 0.62
        d.polygon([(x - s * r * 0.24, cy - r * 0.36), (x + s * r * 0.10, cy - r * 0.44), (x + s * r * 0.22, cy + r * 0.30), (x + s * r * 0.16, cy + r * 0.62), (x + s * r * 0.04, cy + r * 0.62), (x + s * r * 0.0, cy + r * 0.10)], fill=brown if s < 0 else (84, 60, 42))
        d.line([(x - s * r * 0.10, cy - r * 0.20), (x - s * r * 0.34, cy - r * 0.02)], fill=brown, width=max(2, int(r * 0.08)))
        d.ellipse([x - r * 0.19 - s * r * 0.12, cy - r * 0.62, x + r * 0.11 - s * r * 0.08, cy - r * 0.36], fill=tan if s < 0 else (96, 70, 50))
        for q in range(3 if horn == "elk" else 2):
            a = -np.pi / 2 + s * (0.15 + q * 0.38)
            ex, ey = polar(x - s * r * 0.06, cy - r * 0.58, r * (0.44 if horn == "elk" else 0.30), a)
            d.line([(x - s * r * 0.06, cy - r * 0.56), (ex, ey)], fill=(214, 190, 140), width=max(2, int(r * (0.035 if horn == "elk" else 0.10))))
    pts = [(cx - r * 0.36, cy - r * 0.42), (cx + r * 0.36, cy - r * 0.42), (cx + r * 0.36, cy + r * 0.12), (cx, cy + r * 0.56), (cx - r * 0.36, cy + r * 0.12)]
    d.polygon(pts, fill=(92, 140, 190), outline=GOLD_HI, width=max(2, int(r * 0.03)))
    d.rectangle([cx - r * 0.33, cy - r * 0.40, cx + r * 0.33, cy - r * 0.24], fill=NAVY)
    text(d, "TUEBOR", cx, cy - r * 0.32, int(r * 0.13), GOLD_HI, r * 0.6)
    d.pieslice([cx - r * 0.14, cy - r * 0.12, cx + r * 0.14, cy + r * 0.16], 180, 360, fill=GOLD_HI)
    d.polygon([(cx - r * 0.34, cy + r * 0.12), (cx - r * 0.04, cy + r * 0.04), (cx + r * 0.10, cy + r * 0.10), (cx, cy + r * 0.52)], fill=(86, 128, 64))
    d.line([(cx - r * 0.10, cy + r * 0.08), (cx - r * 0.10, cy - r * 0.08)], fill=INK, width=max(2, int(r * 0.05)))
    # The eagle.
    d.polygon([(cx, cy - r * 0.92), (cx + r * 0.36, cy - r * 1.02), (cx + r * 0.42, cy - r * 0.76), (cx + r * 0.10, cy - r * 0.56), (cx - r * 0.10, cy - r * 0.56), (cx - r * 0.42, cy - r * 0.76), (cx - r * 0.36, cy - r * 1.02)], fill=(120, 82, 46))
    d.ellipse([cx - r * 0.08, cy - r * 1.02, cx + r * 0.08, cy - r * 0.84], fill=IVORY)
    for words, y, w, col in (("E PLURIBUS UNUM", -0.50, 0.62, (176, 44, 40)), ("SI QUAERIS PENINSULAM AMOENAM", 0.70, 1.7, IVORY), ("CIRCUMSPICE", 0.90, 0.9, IVORY)):
        d.rounded_rectangle([cx - r * w * 0.55, cy + r * (y - 0.075), cx + r * w * 0.55, cy + r * (y + 0.075)], r * 0.05, fill=col)
        text(d, words, cx, cy + r * y, int(r * 0.11), IVORY if col[0] == 176 else NAVY, r * w)


def flag_state():
    im, d = canvas((30, 52, 116))
    arms(d, 256, 262, 170)
    return im


def flag_usa(holes=0):
    im, d = canvas((240, 236, 226))
    for k in range(13):
        if k % 2 == 0:
            d.rectangle([0, BIG * k / 13, BIG, BIG * (k + 1) / 13], fill=(178, 34, 46))
    d.rectangle([0, 0, BIG * 0.42, BIG * 7 / 13], fill=(38, 46, 92))
    for r in range(9):
        for c in range(6 if r % 2 == 0 else 5):
            x, y = BIG * 0.42 * (c + (0.5 if r % 2 == 0 else 1.0)) / 6, BIG * 7 / 13 * (r + 0.6) / 9.2
            d.regular_polygon((x, y, 9), 5, fill=(246, 244, 238))
    return im


def battle_flag(k):
    """A regiment's colors as they hang in the cases of the rotunda: faded, torn, with gold paint."""
    def go():
        im, d = canvas((24, 22, 24))
        r = np.random.default_rng(40 + k)
        if k == 1:
            f = flag_usa()
        else:
            f, fd = canvas([(44, 58, 104), None, (120, 40, 44)][k])
            fd.polygon([(256, 150), (430, 110), (470, 200), (330, 300), (182, 300), (42, 200), (82, 110)], fill=(160, 118, 62))
            fd.ellipse([222, 120, 290, 196], fill=(226, 214, 180))
            fd.polygon([(210, 230), (302, 230), (302, 300), (256, 350), (210, 300)], fill=(190, 60, 54))
            fd.rounded_rectangle([60, 372, 452, 430], 20, fill=(188, 60, 52))
            text(fd, ["1st MICHIGAN INFANTRY", "", "24th MICHIGAN VOLUNTEERS"][k], 256, 402, 40, GOLD_HI, 370)
        a = np.asarray(f, float)
        a = a * (0.62 + 0.3 * noise(k, 1.4)[..., None]) + np.array([26, 20, 8])
        mask = Image.new("L", (BIG, BIG), 0)
        md = ImageDraw.Draw(mask)
        edge = [(24, 24), (488, 24)] + [(488 - r.uniform(0, 90) * (0.3 + q / 14), 24 + q * 33) for q in range(1, 14)] + [(480 - q * 46, 470 - r.uniform(0, 60)) for q in range(10)] + [(24, 470)]
        md.polygon(edge, fill=255)
        for _ in range(16):
            x, y, s = r.uniform(80, 470), r.uniform(60, 440), r.uniform(5, 26)
            md.polygon([polar(x, y, s * r.uniform(0.5, 1.2), q * 0.9) for q in range(7)], fill=0)
        im.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), (0, 0), mask)
        d = ImageDraw.Draw(im)
        d.rectangle([10, 0, 26, 512], fill=(110, 80, 48))
        return im
    return go


def blocks(col, rows, cols, joint, deep, vary, seed):
    """Courses of dressed stone. joint: how wide in pixels; deep: how much darker; vary: how far apart the blocks' colors are."""
    def go():
        r = np.random.default_rng(seed)
        n = noise(seed, 1.1)
        fine_ = noise(seed + 1, 0.5)
        a = np.zeros((BIG, BIG, 3))
        h, w = BIG / rows, BIG / cols
        y, x = np.mgrid[0:BIG, 0:BIG]
        row = (y // h).astype(int)
        shift = (row % 2) * w * 0.5
        block = ((x + shift) // w).astype(int) % cols
        tone = r.uniform(-1, 1, (rows, cols, 3)) * 0.4 + r.uniform(-1, 1, (rows, cols, 1)) * 1.5
        a[:] = np.array(col, float)
        a += tone[row, block] * vary + ((n - 0.5) * 22 + (fine_ - 0.5) * 16)[..., None]
        dy, dx = y % h, (x + shift) % w
        d = np.minimum(np.minimum(dy, h - 1 - dy), np.minimum(dx, w - 1 - dx))
        edge = np.clip(1 - d / joint, 0, 1)
        a *= (1 - deep * edge ** 1.5)[..., None]
        if joint > 8:                                    # a bevel: light above, dark below
            up = np.clip(1 - np.abs(dy - joint * 1.2) / joint, 0, 1) * (dy < h / 2)
            low = np.clip(1 - np.abs(h - 1 - dy - joint * 1.2) / joint, 0, 1) * (dy > h / 2)
            a *= (1 + 0.16 * up - 0.16 * low)[..., None]
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return go


def paint(col, seed, much=12):
    """Painted iron or plaster, a little uneven."""
    def go():
        a = np.array(col, float)[None, None] + ((noise(seed, 1.5) - 0.5) * 2 * much + (noise(seed + 1, 0.4) - 0.5) * much * 0.6)[..., None]
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return go


# ------------------------------------------------------------------ the rotunda

def glass_tile():
    """One of the 976 panes of the floor: thick, rough glass in an iron frame."""
    n = noise(11, 1.2)
    a = np.array([168, 190, 186], float)[None, None] * (0.80 + 0.32 * n[..., None])
    y, x = np.mgrid[0:BIG, 0:BIG] / BIG - 0.5
    a *= (1.08 - 0.5 * (x * x + y * y))[..., None]
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, BIG - 1, BIG - 1], outline=(46, 44, 42), width=26)
    d.rectangle([24, 24, BIG - 25, BIG - 25], outline=(104, 116, 112), width=5)
    return im


def starry():
    y, x = np.mgrid[0:BIG, 0:BIG] / (BIG / 2) - 1
    r = np.sqrt(x * x + y * y)
    a = np.array([16, 26, 66], float) * (1.25 - 0.5 * r)[..., None] + noise(5, 1.7)[..., None] * np.array([12, 20, 46])
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    g = np.random.default_rng(111)
    for q in range(111):
        a, s = g.uniform(0, 2 * np.pi), np.sqrt(g.uniform(0, 0.92))
        px, py = polar(256, 256, s * 250, a)
        z = g.choice([4, 5, 7, 10])
        for t in range(4):
            b = t * np.pi / 2
            d.polygon([polar(px, py, z, b), polar(px, py, z * 0.3, b + 0.78), polar(px, py, z * 0.3, b - 0.78)], fill=(248, 222, 140))
    return im


MUSES = [("ART", TERRA, "palette"), ("AGRICULTURE", (96, 128, 70), "sheaf"), ("LAW", (70, 92, 150), "scroll"), ("SCIENCE", (160, 60, 60), "globe"), ("JUSTICE", (126, 82, 140), "scales"), ("INDUSTRY", (178, 128, 58), "wheel"),
         ("COMMERCE", (56, 128, 128), "ship"), ("EDUCATION", (190, 110, 120), "book")]


def muse(k):
    """A woman on a cloud before a gold sky, with what she stands for."""
    def go():
        name, robe, thing = MUSES[k]
        n = noise(20 + k, 1.8)[..., None]
        y = np.linspace(0, 1, BIG)[:, None, None]
        a = np.array([236, 206, 140]) * (1 - y) + np.array([164, 178, 196]) * y + (n - 0.5) * 60
        im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        d = ImageDraw.Draw(im)
        for q in range(9):
            x, r = 40 + q * 55, 44 + (q * 37 % 30)
            d.ellipse([x - r, 410 - r * 0.5, x + r, 410 + r * 0.9], fill=(214, 206, 204) if q % 2 else (236, 226, 214))
        dark = tuple(int(c * 0.66) for c in robe)
        hi = tuple(min(255, int(c * 1.32 + 14)) for c in robe)
        s = 1 if k % 2 else -1
        def p(u, v):
            return 256 + s * u, v
        # The robe falls in folds over her knees to the cloud.
        d.polygon([p(-52, 206), p(48, 200), p(66, 280), p(120, 316), p(140, 440), p(-96, 440), p(-78, 320)], fill=robe)
        for u0, u1 in ((-40, -80), (-14, -40), (16, 8), (44, 60), (72, 104)):
            d.line([p(u0, 230), p((u0 + u1) / 2 - 6, 330), p(u1, 438)], fill=dark, width=9, joint="curve")
            d.line([p(u0 + 10, 236), p((u0 + u1) / 2 + 5, 330), p(u1 + 11, 438)], fill=hi, width=5, joint="curve")
        d.polygon([p(-60, 214), p(60, 196), p(70, 226), p(-54, 246)], fill=(240, 232, 216))
        skin, shade = (232, 190, 156), (198, 146, 114)
        d.rounded_rectangle([256 - 15, 142, 256 + 15, 184], 8, fill=shade)
        d.polygon([p(-50, 186), p(-20, 172), p(20, 172), p(50, 184), p(46, 212), p(-52, 220)], fill=skin)
        d.ellipse([256 - 29, 84, 256 + 29, 156], fill=skin)
        d.pieslice([256 - 37, 70, 256 + 37, 148], 172, 372, fill=(96, 60, 36))
        d.ellipse([256 - s * 40 - 14, 98, 256 - s * 40 + 14, 134], fill=(96, 60, 36))
        d.line([(256 - 34, 96), (256 + 34, 96)], fill=GOLD_HI, width=6)
        for e in (-1, 1):
            d.ellipse([256 + e * 11 - 4, 116, 256 + e * 11 + 4, 122], fill=(60, 40, 30))
        d.line([(248, 140), (264, 140)], fill=(176, 80, 70), width=4)
        for e, tip in ((1, (150, 236)), (-1, (-126, 262))):
            d.line([p(e * 44, 196), p(e * 96, 246), p(*tip)], fill=skin, width=23, joint="curve")
            d.ellipse([p(*tip)[0] - 13, tip[1] - 13, p(*tip)[0] + 13, tip[1] + 13], fill=skin)
        x, z = p(160, 222)
        if thing == "palette":
            d.ellipse([x - 52, z - 38, x + 44, z + 34], fill=(150, 104, 60), outline=INK, width=3)
            for q, c in enumerate(((200, 40, 40), (240, 200, 60), (50, 100, 170), (70, 140, 70), (240, 240, 236))):
                px, py = polar(x - 4, z - 2, 27, 2.6 + q * 0.75)
                d.ellipse([px - 8, py - 8, px + 8, py + 8], fill=c)
        elif thing == "sheaf":
            for q in range(13):
                a = -np.pi / 2 + (q - 6) * 0.11
                ex, ey = polar(x, z + 60, 150, a)
                d.line([(x, z + 60), (ex, ey)], fill=(206, 166, 70), width=5)
                d.ellipse([ex - 7, ey - 15, ex + 7, ey + 15], fill=(232, 194, 90))
            d.rectangle([x - 22, z + 6, x + 22, z + 18], fill=BRICK)
        elif thing == "scroll":
            d.rectangle([x - 40, z - 60, x + 40, z + 56], fill=PAPER, outline=GOLD_LOW, width=3)
            for q in range(6):
                d.line([(x - 28, z - 40 + q * 16), (x + 28, z - 40 + q * 16)], fill=(110, 96, 80), width=4)
            for y0 in (-66, 52):
                d.rounded_rectangle([x - 48, z + y0, x + 48, z + y0 + 16], 7, fill=(214, 196, 154), outline=GOLD_LOW, width=2)
        elif thing == "globe":
            d.ellipse([x - 48, z - 48, x + 48, z + 48], fill=(72, 116, 160), outline=GOLD_LOW, width=5)
            d.polygon([(x - 30, z - 24), (x + 4, z - 34), (x + 16, z - 6), (x - 10, z + 22), (x - 34, z + 4)], fill=(120, 150, 84))
            d.arc([x - 24, z - 48, x + 24, z + 48], 0, 360, fill=(180, 200, 214), width=3)
            d.line([(x - 48, z), (x + 48, z)], fill=(180, 200, 214), width=3)
        elif thing == "scales":
            d.line([(x, z - 80), (x, z + 14)], fill=GOLD_LOW, width=7)
            d.line([(x - 62, z - 66), (x + 62, z - 66)], fill=GOLD_LOW, width=7)
            for e in (-1, 1):
                d.line([(x + e * 60, z - 66), (x + e * 60 - 24, z - 12)], fill=GOLD_LOW, width=3)
                d.line([(x + e * 60, z - 66), (x + e * 60 + 24, z - 12)], fill=GOLD_LOW, width=3)
                d.chord([x + e * 60 - 28, z - 32, x + e * 60 + 28, z + 10], 0, 180, fill=GOLD)
        elif thing == "wheel":
            for q in range(12):
                a = q * np.pi / 6
                d.line([(x, z), polar(x, z, 60, a)], fill=(84, 78, 74), width=14)
            d.ellipse([x - 48, z - 48, x + 48, z + 48], fill=(112, 106, 100), outline=INK, width=4)
            d.ellipse([x - 14, z - 14, x + 14, z + 14], fill=INK)
        elif thing == "ship":
            d.polygon([(x - 58, z + 14), (x + 58, z + 14), (x + 40, z + 44), (x - 42, z + 44)], fill=(110, 70, 42))
            for q, (w, h) in enumerate(((44, 70), (40, 84), (30, 60))):
                m = x - 36 + q * 34
                d.line([(m, z + 14), (m, z - h)], fill=INK, width=4)
                d.polygon([(m + 3, z - h + 6), (m + 3 + w * 0.6, z - 10), (m + 3, z + 6)], fill=IVORY, outline=(160, 150, 130))
        else:
            d.polygon([(x, z + 26), (x - 58, z + 12), (x - 52, z - 44), (x, z - 28), (x + 52, z - 44), (x + 58, z + 12)], fill=PAPER, outline=GOLD_LOW, width=4)
            d.line([(x, z - 28), (x, z + 26)], fill=GOLD_LOW, width=4)
            for q in range(4):
                d.line([(x - 44, z - 26 + q * 11), (x - 9, z - 16 + q * 11)], fill=(120, 104, 84), width=3)
                d.line([(x + 44, z - 26 + q * 11), (x + 9, z - 16 + q * 11)], fill=(120, 104, 84), width=3)
        im = grain(im, 9, 60 + k, 0.8)
        d = ImageDraw.Draw(im)
        d.rectangle([0, 0, BIG, 26], fill=GOLD)
        d.rectangle([0, 470, BIG, BIG], fill=NAVY)
        text(d, name, 256, 492, 34, GOLD_HI, 400)
        for x in (0, BIG - 26):
            d.rectangle([x, 0, x + 26, BIG], fill=GOLD)
            d.rectangle([x + 9, 0, x + 17, BIG], fill=GOLD_LOW)
        d.rectangle([0, 9, BIG, 16], fill=GOLD_LOW)
        d.rectangle([0, 464, BIG, 471], fill=GOLD)
        return im
    return go


def cove():
    im, d = canvas(DEEP)
    for s in (-1, 1):
        scroll(d, 256 + s * 92, 190, 78, np.pi / 2 + s * np.pi / 2, -s, GOLD, 10, TEAL)
        scroll(d, 256 + s * 96, 366, 62, np.pi / 2 + s * np.pi / 2, s, GOLD, 9, TERRA)
        scroll(d, 256 + s * 190, 280, 42, -np.pi / 2, s, GOLD_LOW, 7)
    fleur(d, 256, 110, 74, GOLD_HI)
    rosette(d, 256, 266, 52, 8, TERRA, GOLD_HI, GOLD_LOW)
    d.rectangle([0, 0, BIG, 26], fill=GOLD)
    d.rectangle([0, 9, BIG, 16], fill=GOLD_LOW)
    d.rectangle([0, 464, BIG, BIG], fill=NAVY)
    d.rectangle([0, 464, BIG, 471], fill=GOLD)
    for q in range(8):
        d.ellipse([q * 64 + 24, 484, q * 64 + 40, 500], fill=GOLD)
    return grain(im, 7, 80)


def coffer():
    """A sunk panel of the inner dome with a rosette."""
    im, d = canvas((206, 186, 146))
    d.rectangle([22, 22, 490, 490], fill=(168, 142, 98))
    d.polygon([(22, 22), (490, 22), (430, 82), (82, 82), (82, 430), (22, 490)], fill=(132, 106, 70))
    d.rectangle([82, 82, 430, 430], fill=(70, 104, 118))
    d.rectangle([82, 82, 430, 430], outline=GOLD, width=9)
    rosette(d, 256, 256, 126, 8, GOLD, GOLD_HI, GOLD_LOW)
    rosette(d, 256, 256, 66, 8, GOLD_HI, TERRA, GOLD_LOW)
    for x in (22, 490):
        for y in (22, 490):
            d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=GOLD_HI)
    return grain(im, 8, 81)


# ------------------------------------------------------------------ stencils: two bands to a layer

def bands(one, two):
    def go():
        im = Image.new("RGB", (BIG, BIG))
        for q, (ground, a, b, c, kind) in enumerate((one, two)):
            part, d = canvas(ground, BIG, BIG // 2)
            h = BIG // 2
            for y0, y1, col in ((0, 14, b), (18, 24, c), (h - 24, h - 18, c), (h - 14, h, b)):
                d.rectangle([0, y0, BIG, y1], fill=col)
            if kind == "scroll":
                for k in range(2):
                    x = 128 + k * 256
                    f = 1 if k == 0 else -1
                    scroll(d, x, h / 2, 74, -f * np.pi / 2, f, a, 10, b)
                    fleur(d, x + 128, h / 2, 62, c)
                    fleur(d, x + 128 - BIG, h / 2, 62, c)
            elif kind == "anthemion":
                for k in range(4):
                    x = 64 + k * 128
                    for t in range(7):
                        an = -np.pi / 2 + (t - 3) * 0.40
                        leaf(d, x, h * 0.74, an, 118 - abs(t - 3) * 14, 30, a if t % 2 else c)
                    d.ellipse([x - 13, h * 0.74 - 13, x + 13, h * 0.74 + 13], fill=b)
                    d.arc([x + 22, h * 0.52, x + 106, h * 0.86], 0, 180, fill=b, width=8)
            elif kind == "vine":
                pts = [(x, h / 2 + 42 * np.sin(x / BIG * 4 * np.pi)) for x in range(-20, BIG + 21, 8)]
                d.line(pts, fill=b, width=9, joint="curve")
                for k in range(-1, 9):
                    x = k * 64 + 32
                    y = h / 2 + 42 * np.sin(x / BIG * 4 * np.pi)
                    for an in (0.9, -0.9, 2.3):
                        leaf(d, x, y, an, 54, 28, b, ground)
                for k in range(4):
                    x = 64 + k * 128
                    y = h / 2 - 48 * np.sin(x / BIG * 4 * np.pi)
                    for t in range(8):
                        leaf(d, x, y, t * np.pi / 4, 46, 24, a, c)
                    d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=GOLD_HI)
            elif kind == "guilloche":
                for k in range(-1, 5):
                    x = k * 128 + 64
                    d.ellipse([x - 78, h / 2 - 78, x + 78, h / 2 + 78], outline=a, width=15)
                for k in range(5):
                    rosette(d, k * 128, h / 2, 30, 8, c, b)
                    rosette(d, k * 128 + 64, h / 2, 36, 6, b, c)
            else:                                     # a key pattern
                for k in range(4):
                    x = k * 128
                    d.line([(x, 190), (x + 100, 190), (x + 100, 66), (x + 30, 66), (x + 30, 146), (x + 66, 146), (x + 66, 106)], fill=a, width=15)
                    d.line([(x + 100, 190), (x + 128, 190)], fill=a, width=15)
            im.paste(grain(part, 8, 90 + q, 0.7), (0, q * h))
        return im
    return go


def diaper(ground, a, b, step=128, kind="fleur"):
    """A wall covered with a small pattern."""
    def go():
        im, d = canvas(ground)
        n = BIG // step
        for j in range(-1, 2 * n + 1):
            for i in range(-1, n + 1):
                x, y = (i + (0.5 if j % 2 else 0)) * step + step / 4, j * step / 2 + step / 4
                if kind == "fleur":
                    fleur(d, x, y, step * 0.24, a)
                elif kind == "star":
                    rosette(d, x, y, step * 0.20, 8, a, b)
                else:
                    scroll(d, x, y, step * 0.20, 0, 1, a, 4)
                    scroll(d, x, y, step * 0.20, np.pi, 1, a, 4)
                for s in (-1, 1):
                    d.line([(x, y - step / 2), (x + s * step / 2, y)], fill=b, width=3)
                    d.line([(x, y + step / 2), (x + s * step / 2, y)], fill=b, width=3)
        return grain(im, 8, 7, 0.8)
    return go


def marble(base, vein, dark, seed):
    """Painted marble for columns and panels."""
    def go():
        n = noise(seed, 1.5)
        m = noise(seed + 1, 1.9)
        a = np.array(base, float) * (0.74 + 0.5 * m[..., None])
        v = np.abs(np.sin((n * 9 + m * 4) * np.pi))[..., None]
        a = a * np.clip(v * 3.2, 0, 1) + np.array(vein, float) * (1 - np.clip(v * 3.2, 0, 1))
        w = np.abs(np.sin((m * 7 - n * 3) * np.pi))[..., None]
        a = a * np.clip(w * 5, 0, 1) + np.array(dark, float) * (1 - np.clip(w * 5, 0, 1))
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return go


def wainscot():
    """The lower part of the walls in the corridors: panels painted like red marble in a frame of walnut."""
    im = marble((150, 76, 58), (214, 172, 142), (92, 42, 34), 31)()
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, BIG, 40], fill=WALNUT)
    d.rectangle([0, 6, BIG, 14], fill=WALNUT_HI)
    d.rectangle([0, 34, BIG, 42], fill=WALNUT_LOW)
    d.rectangle([0, 420, BIG, BIG], fill=(38, 36, 38))
    d.rectangle([0, 412, BIG, 424], fill=(92, 90, 92))
    for x in (0, 256):
        d.rectangle([x - 18, 40, x + 18, 414], fill=(94, 38, 30))
        d.rectangle([x + 34, 74, x + 222, 380], outline=(74, 28, 22), width=9)
        d.rectangle([x + 44, 84, x + 212, 370], outline=GOLD, width=4)
    d.rectangle([BIG - 18, 40, BIG, 414], fill=(94, 38, 30))
    return im


def checker():
    """Black limestone and white marble, eight inches each."""
    im = Image.new("RGB", (BIG, BIG))
    w = marble((226, 222, 212), (182, 180, 176), (206, 202, 194), 51)()
    b = marble((48, 48, 52), (92, 92, 96), (28, 28, 30), 53)()
    m = Image.new("L", (BIG, BIG))
    d = ImageDraw.Draw(m)
    for j in range(8):
        for i in range(8):
            if (i + j) % 2:
                d.rectangle([i * 64, j * 64, i * 64 + 63, j * 64 + 63], fill=255)
    im.paste(w, (0, 0))
    im.paste(b, (0, 0), m)
    d = ImageDraw.Draw(im)
    for q in range(8):
        d.line([(q * 64, 0), (q * 64, BIG)], fill=(120, 118, 114), width=2)
        d.line([(0, q * 64), (BIG, q * 64)], fill=(120, 118, 114), width=2)
    return im


def ceiling(ground, a, b, c, kind="wreath"):
    """A square of a painted ceiling."""
    def go():
        im, d = canvas(ground)
        for w, col in ((0, a), (14, b), (22, c), (48, a), (54, ground)):
            d.rectangle([w, w, BIG - 1 - w, BIG - 1 - w], fill=col)
        for x, sx in ((92, 1), (420, -1)):
            for y, sy in ((92, 1), (420, -1)):
                scroll(d, x + sx * 14, y + sy * 14, 40, np.arctan2(-sy, -sx), sx * sy, b, 7, c)
        if kind == "sun":
            for q in range(32):
                t = q * np.pi / 16
                d.polygon([polar(256, 256, 60, t - 0.07), polar(256, 256, 176 if q % 2 else 140, t), polar(256, 256, 60, t + 0.07)], fill=GOLD if q % 2 else GOLD_HI)
            d.ellipse([256 - 66, 256 - 66, 256 + 66, 256 + 66], fill=c, outline=GOLD_LOW, width=6)
            rosette(d, 256, 256, 52, 12, GOLD_HI, GOLD_LOW)
        elif kind == "wreath":
            for q in range(28):
                t = q * np.pi / 14
                x, y = polar(256, 256, 112, t)
                leaf(d, x, y, t + np.pi / 2 + 0.5, 46, 20, b)
                leaf(d, x, y, t + np.pi / 2 - 0.5, 40, 18, c)
            rosette(d, 256, 256, 60, 8, a, GOLD_HI, GOLD_LOW)
        else:
            for q in range(8):
                x, y = polar(256, 256, 96, q * np.pi / 4)
                fleur(d, x, y, 52, b if q % 2 else c, q * np.pi / 4 + np.pi / 2)
            rosette(d, 256, 256, 46, 8, a, b)
        return grain(im, 8, 82)
    return go


def seal(k):
    """A pane of the chambers' ceilings: ruby glass with a state's coat of arms etched into it."""
    def go():
        im, d = canvas((222, 206, 190))
        n = noise(70 + k, 1.4)
        d.rectangle([16, 16, 496, 496], fill=RUBY, outline=GOLD_LOW, width=8)
        d.rectangle([44, 44, 468, 468], outline=ETCH, width=5)
        for x in (70, 442):
            for y in (70, 442):
                rosette(d, x, y, 22, 6, ETCH)
        cx, cy = 256, 256
        d.ellipse([cx - 172, cy - 172, cx + 172, cy + 172], fill=(176, 44, 44), outline=ETCH, width=8)
        d.ellipse([cx - 142, cy - 142, cx + 142, cy + 142], outline=ETCH, width=3)
        for q in range(26):
            x, y = polar(cx, cy, 157, q * 2 * np.pi / 26)
            d.regular_polygon((x, y, 8), 5, fill=ETCH)
        if k == 0:
            d.polygon([(cx - 60, cy - 70), (cx + 60, cy - 70), (cx + 60, cy + 20), (cx, cy + 86), (cx - 60, cy + 20)], fill=ETCH)
            d.ellipse([cx - 22, cy - 34, cx + 22, cy + 10], fill=RUBY)
            for s in (-1, 1):
                d.polygon([(cx + s * 70, cy + 80), (cx + s * 84, cy - 60), (cx + s * 112, cy - 40), (cx + s * 118, cy + 80)], fill=ETCH)
        elif k == 1:
            d.polygon([(cx, cy - 60), (cx + 124, cy - 104), (cx + 104, cy + 4), (cx + 34, cy + 30), (cx, cy + 104), (cx - 34, cy + 30), (cx - 104, cy + 4), (cx - 124, cy - 104)], fill=ETCH)
            d.ellipse([cx - 20, cy - 96, cx + 20, cy - 52], fill=ETCH)
            for q in range(4):
                d.line([(cx - 12 + q * 8, cy - 20), (cx - 12 + q * 8, cy + 26)], fill=RUBY, width=3)
        elif k == 2:
            d.rectangle([cx - 100, cy + 30, cx + 100, cy + 38], fill=ETCH)
            d.pieslice([cx - 70, cy - 40, cx + 70, cy + 100], 180, 360, fill=ETCH)
            for q in range(9):
                t = np.pi + q * np.pi / 8
                d.line([polar(cx, cy + 30, 80, t), polar(cx, cy + 30, 122, t)], fill=ETCH, width=7)
            for q in range(4):
                d.line([(cx - 90 + q * 14, cy + 54 + q * 14), (cx + 90 - q * 14, cy + 54 + q * 14)], fill=ETCH, width=5)
        else:
            d.polygon([(cx - 110, cy + 60), (cx - 40, cy - 50), (cx - 6, cy), (cx + 34, cy - 84), (cx + 110, cy + 60)], fill=ETCH)
            d.polygon([(cx - 90, cy + 70), (cx + 90, cy + 70), (cx + 60, cy + 104), (cx - 60, cy + 104)], fill=ETCH)
            d.rectangle([cx - 4, cy - 118, cx + 4, cy - 84], fill=ETCH)
        a = np.asarray(im, float) * (0.86 + 0.28 * n[..., None])
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return go


# ------------------------------------------------------------------ carpets, pictures, signs

def carpet(ground, a, b, c, kind):
    def go():
        im, d = canvas(ground)
        for y in (0, 256, 512):
            for x in (0, 256, 512):
                odd = (x + y) // 256 % 2
                if kind == "medallion":
                    d.regular_polygon((x, y, 118), 8, fill=a if not odd else ground, outline=b, width=6)
                    rosette(d, x, y, 84, 8, b if not odd else c, c if not odd else b)
                    for q in range(4):
                        leaf(d, x, y, q * np.pi / 2 + np.pi / 4, 150, 36, c)
                elif kind == "wreath":
                    for q in range(16):
                        t = q * np.pi / 8
                        px, py = polar(x, y, 78, t)
                        leaf(d, px, py, t + np.pi / 2, 42, 22, b if q % 2 else c)
                    rosette(d, x, y, 40, 6, a, b)
                else:
                    for q in range(4):
                        scroll(d, *polar(x, y, 74, q * np.pi / 2 + np.pi / 4), 46, q * np.pi / 2 + np.pi / 4 + np.pi, 1, b, 7, c)
                    rosette(d, x, y, 46, 8, a, c)
        for y in (128, 384):
            for x in (128, 384):
                rosette(d, x, y, 34, 8, a, b)
        im = grain(im, 16, 17, 0.25)
        return im
    return go


HAIR = [(70, 48, 32), (150, 146, 142), (40, 32, 28), (196, 192, 186), (110, 66, 38), (90, 86, 84)]


def portrait(k):
    """A governor in oils; none of them is anybody."""
    def go():
        r = np.random.default_rng(700 + k)
        ground = [(54, 40, 30), (44, 52, 46), (66, 44, 40), (40, 44, 58), (76, 62, 44)][k % 5]
        y, x = np.mgrid[0:BIG, 0:BIG] / BIG
        glow = np.exp(-(((x - 0.38) / 0.4) ** 2 + ((y - 0.32) / 0.42) ** 2))
        a = np.array(ground, float) * (0.7 + 1.1 * glow[..., None]) + (noise(300 + k, 1.3)[..., None] - 0.5) * 26
        im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        d = ImageDraw.Draw(im)
        skin = [(222, 178, 146), (206, 158, 124), (232, 190, 160), (150, 104, 74)][k % 4 if k != 7 else 3]
        low = tuple(int(c * 0.72) for c in skin)
        hair = HAIR[k % len(HAIR)]
        woman = k in (4, 9)
        coat = [(30, 30, 36), (38, 34, 44), (56, 58, 66), (28, 36, 58), (130, 34, 44), (44, 40, 36), (60, 62, 66), (34, 40, 60), (40, 40, 44), (44, 76, 130)][k % 10]
        cx = 256
        d.polygon([(cx - 210, 512), (cx - 186, 392), (cx - 70, 334), (cx + 70, 334), (cx + 186, 392), (cx + 210, 512)], fill=coat)
        d.polygon([(cx - 46, 330), (cx + 46, 330), (cx, 470)], fill=IVORY)
        for s in (-1, 1):
            d.polygon([(cx + s * 52, 330), (cx + s * 20, 512), (cx + s * 96, 420), (cx + s * 84, 346)], fill=tuple(min(255, int(c * 1.3 + 8)) for c in coat))
        if woman:
            for q in range(9):
                d.ellipse([cx - 52 + q * 12, 346 + 18 * np.sin(q / 8 * np.pi), cx - 42 + q * 12, 356 + 18 * np.sin(q / 8 * np.pi)], fill=(240, 236, 226))
        elif k % 3 == 0:
            d.polygon([(cx, 350), (cx - 40, 332), (cx - 40, 372)], fill=INK)
            d.polygon([(cx, 350), (cx + 40, 332), (cx + 40, 372)], fill=INK)
        else:
            d.polygon([(cx - 14, 344), (cx + 14, 344), (cx + 20, 460), (cx, 480), (cx - 20, 460)], fill=[(140, 30, 36), (40, 60, 110), (110, 84, 40)][k % 3])
        d.rectangle([cx - 40, 270, cx + 40, 340], fill=low)
        if woman:
            d.ellipse([cx - 112, 96, cx + 112, 316], fill=hair)
        w, h = 78 + r.integers(0, 14), 108
        d.ellipse([cx - w, 206 - h, cx + w, 206 + h - 4], fill=skin)
        for s in (-1, 1):
            if not woman:
                d.ellipse([cx + s * w - 13, 186, cx + s * w + 13, 236], fill=low)
        d.polygon([(cx + 8, 120), (cx + w - 2, 170), (cx + w - 8, 250), (cx + 30, 308), (cx + 16, 230)], fill=tuple(int(c * 0.88) for c in skin))
        bald = k in (1, 5) and not woman
        if not bald:
            d.pieslice([cx - w - 8, 84, cx + w + 8, 254], 188, 352, fill=hair)
            d.polygon([(cx - w - 6, 160), (cx - 30, 112), (cx + 50, 122), (cx + w + 6, 160), (cx + w + 2, 108), (cx, 78), (cx - w - 2, 108)], fill=hair)
        else:
            for s in (-1, 1):
                d.ellipse([cx + s * (w - 2) - 15, 150, cx + s * (w - 2) + 15, 210], fill=hair)
        for s in (-1, 1):
            ex = cx + s * 32
            d.ellipse([ex - 15, 188, ex + 15, 206], fill=(236, 230, 222))
            d.ellipse([ex - 8, 188, ex + 8, 206], fill=[(70, 90, 120), (74, 50, 34), (80, 96, 70)][k % 3])
            d.ellipse([ex - 4, 192, ex + 4, 202], fill=INK)
            d.line([(ex - 20, 180 - s * 1), (ex + 18, 176 + s * 1)], fill=hair, width=8 if not woman else 5)
            if k in (3, 6, 8):
                d.ellipse([ex - 25, 176, ex + 25, 218], outline=(60, 56, 50), width=4)
        d.line([(cx, 196), (cx + 9, 238), (cx - 8, 242)], fill=low, width=6, joint="curve")
        d.line([(cx - 24, 268), (cx, 273), (cx + 24, 268)], fill=(170, 70, 62) if woman else (150, 86, 72), width=7, joint="curve")
        beard = k % 5 if not woman else 9
        if beard in (0, 2):
            d.polygon([(cx - w + 2, 220), (cx - w + 14, 300), (cx - 20, 344 + (40 if beard == 0 else 0)), (cx + 20, 344 + (40 if beard == 0 else 0)), (cx + w - 14, 300), (cx + w - 2, 220), (cx + 44, 254), (cx, 250), (cx - 44, 254)], fill=hair)
            d.line([(cx - 20, 270), (cx + 20, 270)], fill=(140, 76, 64), width=6)
        elif beard == 1:
            d.polygon([(cx - 46, 262), (cx, 246), (cx + 46, 262), (cx + 20, 266), (cx, 260), (cx - 20, 266)], fill=hair)
        im = im.filter(ImageFilter.GaussianBlur(1.6))
        im = grain(im, 10, 400 + k, 0.5)
        d = ImageDraw.Draw(im)
        for w, col in ((0, GOLD_LOW), (6, GOLD), (16, GOLD_HI), (22, GOLD), (34, GOLD_LOW), (40, (40, 28, 18))):
            d.rectangle([w, w, BIG - 1 - w, BIG - 1 - w], outline=col, width=8)
        return im
    return go


def wall_arms():
    im, d = canvas(WALNUT)
    im = wood(5)()
    d = ImageDraw.Draw(im)
    d.ellipse([14, 14, 498, 498], fill=(60, 92, 96), outline=GOLD, width=16)
    d.ellipse([34, 34, 478, 478], outline=GOLD_HI, width=4)
    arms(d, 256, 270, 168)
    return im


def wood(seed, col=WALNUT):
    def go():
        n = noise(seed, 1.4, stretch=(6.0, 0.5))
        m = noise(seed + 9, 1.8, stretch=(3.0, 0.6))
        ringy = 0.5 + 0.5 * np.sin((m * 16 + n * 2) * np.pi)
        a = np.array(col, float) * (0.72 + 0.34 * ringy + 0.26 * n)[..., None]
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return go


def panel(kind):
    """Walnut: a panel of a wall, or the leaf of a door that is five meters high."""
    def go():
        im = wood(21)()
        d = ImageDraw.Draw(im)

        def sunk(x0, y0, x1, y1, up=False):
            hi, lo = (WALNUT_HI, WALNUT_LOW) if up else (WALNUT_LOW, WALNUT_HI)
            for w in range(9):
                d.line([(x0 + w, y0 + w), (x1 - w, y0 + w)], fill=hi)
                d.line([(x0 + w, y0 + w), (x0 + w, y1 - w)], fill=hi)
                d.line([(x0 + w, y1 - w), (x1 - w, y1 - w)], fill=lo)
                d.line([(x1 - w, y0 + w), (x1 - w, y1 - w)], fill=lo)
        if kind == "wall":
            d.rectangle([0, 0, BIG, 26], fill=WALNUT_HI)
            d.rectangle([0, 20, BIG, 30], fill=WALNUT_LOW)
            d.rectangle([0, 470, BIG, BIG], fill=WALNUT_LOW)
            for x in (0, 256):
                sunk(x + 26, 56, x + 230, 444)
                sunk(x + 46, 76, x + 210, 424, True)
        else:
            sunk(54, 26, 458, 250)
            sunk(86, 58, 426, 218, True)
            sunk(54, 282, 458, 330)
            sunk(54, 362, 458, 486)
            sunk(86, 392, 426, 456, True)
            d.ellipse([462, 300, 490, 340], fill=GOLD, outline=GOLD_LOW, width=3)
            d.rectangle([466, 286, 486, 366], outline=GOLD_LOW, width=3)
        return im
    return go


def etched():
    """The glass over a door: frosted, a wreath etched into it."""
    im, d = canvas((206, 214, 204))
    im = grain(im, 14, 33, 0.9)
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, 501, 501], outline=(246, 250, 244), width=8)
    for s in (-1, 1):
        scroll(d, 256 + s * 128, 256, 82, np.pi / 2 + s * np.pi / 2, -s, (246, 250, 244), 9, (232, 238, 230))
    rosette(d, 256, 256, 60, 8, (250, 252, 248), (214, 222, 212))
    return im


def board(k):
    """A voting board beside the rostrum: names, and green and red lamps."""
    def go():
        im, d = canvas((22, 22, 26))
        r = np.random.default_rng(900 + k)
        d.rectangle([0, 0, 511, 511], outline=GOLD_LOW, width=10)
        text(d, ["HOUSE BILL 4201   YEAS  57", "HOUSE BILL 4201   NAYS  52", "SENATE BILL 420   YEAS  24"][k], 256, 34, 28, (255, 190, 70), 470)
        names = ["ABBOTT", "BAKER", "BIEDER", "BRADY", "CARVER", "CHUBB", "COLE", "DALE", "DYKSTRA", "EDDY", "ELLIS", "FERRIS", "FOX", "GAGE", "GREEN", "HAAN", "HOLT", "HULL", "IVES", "JANSMA", "KENT", "KOSKI", "LAHTI", "LEE", "MAKI",
                 "MARSH", "MILLS", "NOVAK", "OLDS", "PARIS", "PELTO", "PIKE", "QUINN", "REED", "ROOT", "SAARI", "SHAW", "STROH", "TULIP", "UTLEY", "VANDER", "VOSS", "WARD", "WHITE", "YATES", "ZOOK"]
        for q in range(48):
            c, row = q % 3, q // 3
            x, y = 26 + c * 160, 66 + row * 27
            d.ellipse([x, y + 4, x + 14, y + 18], fill=(70, 230, 90) if r.random() < 0.56 else (240, 60, 50))
            text_left(d, names[(q * 7 + k * 5) % len(names)], x + 24, y + 11, 20, (226, 226, 214))
        return im
    return go


def text_left(d, words, x, y, size, col):
    f = _font(size, True) if _takes_two() else _font(size)
    d.text((x, y), words, font=f, fill=col, anchor="lm")


def clock():
    """The face of the clocks."""
    im, d = canvas(WALNUT_LOW)
    d.ellipse([8, 8, 504, 504], fill=GOLD, outline=GOLD_LOW, width=8)
    d.ellipse([34, 34, 478, 478], fill=(248, 242, 224), outline=INK, width=4)
    for q in range(60):
        a = q * np.pi / 30
        d.line([polar(256, 256, 212, a), polar(256, 256, 196 if q % 5 else 184, a)], fill=INK, width=3 if q % 5 else 7)
    for q, n in enumerate(("XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI")):
        x, y = polar(256, 256, 156, q * np.pi / 6 - np.pi / 2)
        text(d, n, x, y, 40, INK)
    d.line([(256, 256), polar(256, 256, 104, -2.6)], fill=INK, width=15)
    d.line([(256, 256), polar(256, 256, 172, -0.52)], fill=INK, width=9)
    d.ellipse([240, 240, 272, 272], fill=INK)
    return im


def signs(rows):
    """Eight painted signs to a layer, gold on dark wood."""
    def go():
        im = wood(61, (60, 36, 22))()
        d = ImageDraw.Draw(im)
        for q, words in enumerate(rows):
            y = q * 64
            d.rectangle([2, y + 2, 509, y + 61], outline=GOLD, width=3)
            text(d, words, 256, y + 33, 40, GOLD_HI, 480)
        return im
    return go


def books(k):
    """Law reports: rows of the same tan backs with red and black labels."""
    def go():
        im, d = canvas((34, 24, 18))
        r = np.random.default_rng(50 + k)
        for row in range(4):
            y0, y1 = row * 128 + 14, row * 128 + 120
            x = 2
            tan = [(178, 144, 96), (120, 74, 44), (74, 88, 66), (150, 60, 46)][int(r.integers(0, 4)) if k else row % 2]
            while x < 508:
                w = int(r.integers(13, 21)) if k else 17
                if r.random() < 0.04:
                    x += w
                    continue
                if r.random() < (0.10 if k else 0.02):
                    tan = [(178, 144, 96), (120, 74, 44), (74, 88, 66), (150, 60, 46), (60, 66, 96)][int(r.integers(0, 5))]
                h = int(r.integers(0, 8)) if k else 2
                f = r.uniform(0.82, 1.1)
                c = tuple(int(v * f) for v in tan)
                x1 = min(x + w - 2, 510)
                d.rectangle([x, y0 + h, x1, y1], fill=c)
                d.line([(x + 2, y0 + h), (x + 2, y1)], fill=tuple(min(255, int(v * 1.25)) for v in c), width=2)
                d.rectangle([x, y0 + h + 18, x1, y0 + h + 36], fill=(130, 26, 24))
                d.rectangle([x, y0 + h + 42, x1, y0 + h + 54], fill=(26, 22, 22))
                d.line([(x + 3, y0 + h + 26), (x1 - 3, y0 + h + 26)], fill=GOLD, width=3)
                x += w
            d.rectangle([0, y1, BIG, row * 128 + 134], fill=WALNUT)
            d.rectangle([0, y1, BIG, y1 + 3], fill=WALNUT_HI)
        return im
    return go


def exhibit(k):
    """Boards of the exhibition on the ground floor."""
    def go():
        im, d = canvas([(238, 230, 208), (54, 66, 84), (120, 50, 40), (236, 232, 222)][k])
        ink = INK if k in (0, 3) else IVORY
        text(d, ["1879", "THE DOME", "BATTLE FLAGS", "TOURS START HERE"][k], 256, 46, 58, BRICK if k in (0, 3) else GOLD_HI, 460)
        if k == 0:
            sub = "A CAPITOL FOR 1,427,738 DOLLARS"
            box_ = (60, 130, 452, 330)
            d.rectangle(box_, fill=(150, 136, 112))
            d.rectangle([90, 250, 422, 330], fill=(206, 192, 160))
            d.rectangle([190, 210, 322, 330], fill=(216, 204, 172))
            d.pieslice([214, 150, 298, 250], 180, 360, fill=(226, 216, 190))
            d.rectangle([246, 134, 266, 160], fill=(226, 216, 190))
            for q in range(12):
                d.rectangle([98 + q * 27, 268, 108 + q * 27, 316], fill=(92, 82, 66))
        elif k == 1:
            sub = "267 FEET TO THE TIP"
            d.pieslice([146, 130, 366, 390], 180, 360, outline=GOLD_HI, width=6)
            for q in range(1, 8):
                d.arc([146 + q * 14, 130, 366 - q * 14, 390], 180, 360, fill=(150, 160, 176), width=3)
            d.rectangle([130, 260, 382, 330], outline=GOLD_HI, width=5)
            d.rectangle([236, 92, 276, 140], outline=GOLD_HI, width=4)
        elif k == 2:
            sub = "CARRIED 1861 TO 1865"
            f = battle_flag(1)().resize((330, 210))
            im.paste(f, (91, 116))
            d = ImageDraw.Draw(im)
        else:
            sub = "GROUND FLOOR  -  PLEASE STAY TOGETHER"
            d.rectangle([70, 110, 442, 330], outline=INK, width=5)
            d.rectangle([110, 180, 402, 260], outline=INK, width=4)
            d.ellipse([222, 186, 290, 254], fill=TERRA, outline=INK, width=4)
            for x in (150, 362):
                d.line([(x, 110), (x, 330)], fill=INK, width=3)
            d.ellipse([318, 206, 336, 224], fill=(200, 30, 30))
        text(d, sub, 256, 360, 28, ink, 460)
        for q in range(6):
            d.line([(60, 396 + q * 17), (452 - (120 if q == 5 else 0), 396 + q * 17)], fill=tuple(int(c * 0.6 + 60) for c in ink) if k in (1, 2) else (130, 120, 104), width=5)
        d.rectangle([0, 0, 511, 511], outline=GOLD_LOW, width=8)
        return im
    return go


def bronze_seal():
    im = Image.new("L", (BIG, BIG), 60)
    d = ImageDraw.Draw(im)
    d.ellipse([6, 6, 506, 506], fill=120)
    d.ellipse([30, 30, 482, 482], fill=160)
    d.ellipse([92, 92, 420, 420], fill=110)
    for q, c in enumerate("THE GREAT SEAL OF THE STATE OF MICHIGAN * MDCCCXXXV * "):
        a = -np.pi + q * 2 * np.pi / 54
        g = Image.new("L", (70, 70), 0)
        ImageDraw.Draw(g).text((35, 35), c, font=_font(36, True) if _takes_two() else _font(36), fill=255, anchor="mm")
        g = g.rotate(-np.degrees(a) - 90, resample=Image.BICUBIC)
        x, y = polar(256, 256, 194, a)
        im.paste(230, (int(x - 35), int(y - 35)), g)
    c2, d2 = canvas((0, 0, 0))
    arms(d2, 256, 268, 122)
    a = np.asarray(im, float)
    b = np.asarray(c2.convert("L"), float)
    a = np.where(b > 8, 130 + b * 0.5, a)
    im = Image.fromarray(a.astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6))
    return lit(np.asarray(im, float) / 255 * 9, (150, 108, 58), 0.8)


def curtain():
    y, x = np.mgrid[0:BIG, 0:BIG] / BIG
    f = 0.62 + 0.30 * np.sin(x * 2 * np.pi * 8 + 0.6 * np.sin(y * 2 * np.pi)) + 0.12 * np.sin(x * 2 * np.pi * 16 + 1.0)
    im, d = canvas((132, 34, 40))
    for j in range(-1, 5):
        for i in range(-1, 5):
            fleur(d, (i + 0.5 * (j % 2)) * 128 + 32, j * 128 + 60, 40, (176, 78, 60))
    a = np.asarray(im, float) * f[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def ballot():
    """What lies on a legislator's desk: bills, a yardage of amendments, a mug's ring and a mouse pad."""
    im = wood(77, (112, 70, 42))()
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(5)
    for q in range(7):
        x, y, a = r.uniform(90, 420), r.uniform(120, 400), r.uniform(-0.5, 0.5)
        pts = [(-74, -98), (74, -98), (74, 98), (-74, 98)]
        d.polygon([(x + u * np.cos(a) - v * np.sin(a), y + u * np.sin(a) + v * np.cos(a)) for u, v in pts], fill=(244, 240, 228) if q % 3 else (250, 232, 160), outline=(170, 160, 140))
        for k in range(9):
            v = -76 + k * 18
            u1 = 58 if k else 20
            p = [(x + u * np.cos(a) - v * np.sin(a), y + u * np.sin(a) + v * np.cos(a)) for u in (-58, u1)]
            d.line(p, fill=(90, 88, 90), width=4 if k else 8)
    return im


JOBS = (
    [(f"RELIEF_{k + 1}", relief(k)) for k in range(4)]
    + [("STONE_1872", cut_stone([("A.D. 1872", 110), ("A.D. 1878", 110)])), ("STONE_BLAIR", cut_stone([("AUSTIN BLAIR", 92), ("WAR GOVERNOR", 70)])),
       ("FLAG_STATE", flag_state), ("FLAG_USA", flag_usa)]
    + [(f"FLAG_CASE_{k + 1}", battle_flag(k)) for k in range(3)]
    + [("GLASS_TILE", glass_tile), ("STARS", starry)]
    + [(f"MUSE_{k + 1}", muse(k)) for k in range(8)]
    + [("COVE", cove), ("COFFER", coffer),
       # Bands, two to a layer: [ground, ornament, second, third color, kind]
       ("BAND_ROTUNDA", bands((TERRA, GOLD, DEEP, CREAM, "anthemion"), (DEEP, GOLD, TERRA, GOLD_HI, "scroll"))),
       ("BAND_HALL", bands((BUFF, BRICK, TEAL, IVORY, "scroll"), (CREAM, TEAL, TERRA, GOLD, "guilloche"))),
       ("BAND_HOUSE", bands((TEAL, GOLD_HI, TERRA, CREAM, "scroll"), (TERRA, GOLD_HI, DEEP, CREAM, "anthemion"))),
       ("BAND_SENATE", bands((NAVY, SILVER, GOLD, SKY, "scroll"), (SKY, NAVY, SILVER, GOLD, "guilloche"))),
       ("BAND_COURT", bands((CREAM, (178, 40, 38), (74, 104, 58), GOLD, "vine"), (OLIVE, GOLD, BRICK, CREAM, "key"))),
       ("BAND_LIBRARY", bands((OLIVE, GOLD_HI, BRICK, CREAM, "anthemion"), (BRICK, GOLD, OLIVE, CREAM, "guilloche"))),
       ("WALL_HALL", diaper((222, 200, 158), (206, 178, 128), (212, 188, 142), 128, "star")), ("WALL_HOUSE", diaper((172, 100, 74), (188, 124, 88), (164, 92, 68), 128)),
       ("WALL_SENATE", diaper((92, 118, 160), (126, 150, 184), (84, 108, 150), 128)), ("WALL_GOV", diaper((166, 130, 74), (188, 152, 90), (156, 120, 66), 170, "scroll")),
       ("WALL_COURT", diaper((196, 176, 132), (178, 150, 100), (188, 166, 120), 170, "star")),
       ("WAINSCOT", wainscot), ("CHECKER", checker), ("MARBLE_RED", marble((162, 86, 66), (226, 188, 158), (104, 50, 40), 41)), ("MARBLE_GREEN", marble((78, 108, 90), (158, 184, 160), (46, 68, 56), 45)),
       ("CEIL_HALL", ceiling(CREAM, TERRA, GOLD, TEAL, "wreath")), ("CEIL_SUN", ceiling((198, 168, 118), BRICK, GOLD, DEEP, "sun")), ("CEIL_HOUSE", ceiling(TEAL, TERRA, GOLD, CREAM, "wreath")),
       ("CEIL_SENATE", ceiling(BLUE, NAVY, SILVER, GOLD, "fleur")), ("CEIL_COURT", ceiling((214, 192, 146), OLIVE, GOLD, BRICK, "fleur")), ("CEIL_LIBRARY", ceiling((190, 172, 122), BRICK, GOLD, OLIVE, "wreath"))]
    + [(f"SEAL_{k + 1}", seal(k)) for k in range(4)]
    + [("CARPET_HOUSE", carpet((112, 56, 44), (52, 104, 100), (176, 132, 68), (170, 142, 108), "medallion")), ("CARPET_SENATE", carpet((34, 50, 96), (52, 82, 138), (170, 138, 76), (150, 158, 172), "wreath")), ("CARPET_GOV", carpet((96, 34, 34), (150, 60, 48), GOLD, (110, 120, 80), "scroll")),
       ("CARPET_COURT", carpet((66, 78, 58), (138, 66, 50), (178, 152, 108), (112, 118, 74), "wreath"))]
    + [(f"PORTRAIT_{k + 1}", portrait(k)) for k in range(10)]
    + [("ARMS", wall_arms), ("BOARD_1", board(0)), ("BOARD_2", board(1)), ("BOARD_3", board(2)), ("CLOCK", clock),
       ("SIGNS_1", signs(["HOUSE OF REPRESENTATIVES", "SENATE CHAMBER", "SUPREME COURT", "STATE LIBRARY", "GOVERNOR", "EXECUTIVE PARLOR", "SPEAKER OF THE HOUSE", "PRESIDENT OF THE SENATE"])),
       ("SIGNS_2", signs(["VISITORS GALLERY", "TO THE DOME", "INFORMATION", "EXHIBITS", "COMMITTEE ROOM", "SERGEANT AT ARMS", "RESTROOMS", "ELEVATOR"])),
       ("SIGNS_3", signs(["LIEUTENANT GOVERNOR", "CLERK OF THE HOUSE", "SECRETARY OF THE SENATE", "PRESS ROOM", "TOUR GUIDES", "FACILITIES", "CLOAK ROOM", "APPROPRIATIONS"])),
       ("SIGNS_4", signs(["H 141", "H 164", "H 351", "S 106", "S 132", "S 324", "E 120", "H 251"])),
       ("WOOD", wood(5)), ("PANEL", panel("wall")), ("DOOR", panel("door")), ("ETCHED", etched), ("BOOKS_1", books(0)), ("BOOKS_2", books(1))]
    + [(f"EXHIBIT_{k + 1}", exhibit(k)) for k in range(4)]
    + [("BRONZE_SEAL", bronze_seal), ("CURTAIN", curtain), ("PAPERS", ballot),
       ("ASHLAR", blocks((226, 220, 206), 6, 3, 3.2, 0.34, 5, 201)), ("RUSTIC", blocks((222, 216, 202), 4, 2, 13, 0.55, 6, 203)), ("PAINT", paint((238, 236, 230), 205)),
       ("PLASTER", paint((232, 228, 218), 207, 7)), ("SANDPAINT", blocks((222, 212, 190), 5, 3, 3.0, 0.22, 4, 209))]
)

# Pictures that cover walls like a material: the meters one of them is wide, and how rough it is. Their number (from TILED on) goes
# where a surface's number would.
FIRST_TILED = 200
TILED = {"ASHLAR": (2.4, 0.85), "RUSTIC": (2.4, 0.9), "PAINT": (3.0, 0.7), "PLASTER": (3.0, 0.85), "SANDPAINT": (2.4, 0.8), "WALL_HALL": (1.6, 0.85), "WALL_HOUSE": (1.5, 0.85), "WALL_SENATE": (1.5, 0.85), "WALL_GOV": (1.4, 0.85),
         "WALL_COURT": (1.5, 0.85), "CHECKER": (1.6256, 0.3), "MARBLE_RED": (1.6, 0.3), "MARBLE_GREEN": (1.6, 0.3), "CARPET_HOUSE": (2.4, 1.0), "CARPET_SENATE": (2.4, 1.0), "CARPET_GOV": (2.2, 1.0), "CARPET_COURT": (2.2, 1.0),
         "WOOD": (1.2, 0.45), "COFFER": (1.5, 0.8), "GLASS_TILE": (0.41, 0.2), "CURTAIN": (1.0, 1.0), "BOOKS_1": (1.3, 0.8), "BOOKS_2": (1.3, 0.8), "PANEL": (1.4, 0.5), "WAINSCOT": (1.5, 0.35)}


def draw(k):
    im = JOBS[k][1]()
    return np.asarray(im.resize((SIZE, SIZE), Image.LANCZOS), np.uint8)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", type=Path, help="also save a labelled overview")
    ap.add_argument("--only", help="draw just these layers, for the sheet (nothing else is written)")
    a = ap.parse_args()
    only = a.only.split(",") if a.only else None
    todo = [k for k, j in enumerate(JOBS) if not only or j[0] in only]
    assert len(JOBS) <= GRID * ROWS
    with ProcessPoolExecutor(4) as ex:
        out = dict(zip(todo, ex.map(draw, todo)))
    if a.sheet:
        s, cols = SIZE, min(9, len(todo))
        im = Image.new("RGB", (cols * s, -(-len(todo) // cols) * (s + 14)), "white")
        d = ImageDraw.Draw(im)
        for q, k in enumerate(todo):
            im.paste(Image.fromarray(out[k]), (q % cols * s, q // cols * (s + 14)))
            d.text((q % cols * s + 2, q // cols * (s + 14) + s), JOBS[k][0], fill="black")
        im.save(a.sheet, quality=88)
    if only:
        return
    sheet = np.full((ROWS * SIZE, GRID * SIZE, 3), 128, np.uint8)
    for k in todo:
        y, x = k // GRID * SIZE, k % GRID * SIZE
        sheet[y:y + SIZE, x:x + SIZE] = out[k]
    Image.fromarray(sheet).save(ROOT / "textures/capitol.jpg", quality=92, subsampling=0)
    gd = ["class_name CapitolPics", "extends RefCounted", "## Layers of the State Capitol's sheet of paintings. Written by tools/make_capitol_textures.py: don't edit.", ""]
    gd += [f"const {j[0]} := {k}" for k, j in enumerate(JOBS)]
    gd += [f"const COUNT := {len(JOBS)}", "", "## The ones that cover walls and floors by the meter: use these like a surface (Surfaces)."]
    gd += [f"const T_{n} := {FIRST_TILED + k}" for k, n in enumerate(TILED)] + [""]
    names = [j[0] for j in JOBS]
    sh = ["// The Capitol's pictures that cover walls and floors by the meter. Written by tools/make_capitol_textures.py: don't edit.", "// Which picture, how many meters wide, how rough.",
          f"const int FIRST_TILED = {FIRST_TILED};", f"const vec3 TILED[{len(TILED)}] = {{"]
    sh += [f"\tvec3({names.index(n)}.0, {w:.4f}, {r:.2f})" + ("," if k + 1 < len(TILED) else "") + f"   // {n}" for k, (n, (w, r)) in enumerate(TILED.items())]
    (ROOT / "shaders/capitol_pics.gdshaderinc").write_text("\n".join(sh + ["};"]) + "\n")
    (ROOT / "scripts/capitol_pics.gd").write_text("\n".join(gd))
    print(len(JOBS), "layers")


if __name__ == "__main__":
    main()
