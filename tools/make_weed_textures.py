#!/usr/bin/env python3
"""Draws the prints of the weed shops, 420 Blaze It and Pothead Express: logos, names, menus, posters,
jars of buds, packages, screens, leaves.

They have a sheet of their own, because the furniture's (make_furniture_textures.py, whose helpers
this uses) is full: a vertex colour's alpha can count to 254 only. An alpha of 255 means this sheet,
and then the red says which layer and the green how bright. All drawn here, so nothing to license.

  game/textures/weed_color.jpg       a grid of 256 px layers
  game/scripts/weed_skins.gd         layer numbers for GDScript
  game/shaders/weed_skins.gdshaderinc    how much each layer glows and how rough it is

  python3 tools/make_weed_textures.py [--sheet sheet.jpg] [--only NAME,NAME]
"""
import argparse
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import make_furniture_textures as mf
from make_furniture_textures import BRIGHT, N, SIZE, SOBER, _font, _goods, _shade, fat, picture
from make_textures import Tex

GRID, ROWS = 8, 10
ROOT = mf.ROOT

INK, PAPER, CREAM = (22, 18, 24), (250, 246, 234), (250, 238, 206)
FIRE, FLAME, SPARK = (226, 52, 22), (250, 128, 22), (255, 214, 60)          # 420 Blaze It
NIGHT, PLUM = (28, 16, 40), (92, 40, 130)
LEAF, DEEP, LIME = (62, 160, 58), (18, 76, 44), (176, 222, 80)              # Pothead Express
GOLD, CLAY, CLAY_LOW = (246, 190, 52), (204, 104, 58), (160, 74, 40)


# ------------------------------------------------------------------ drawings

def turn(x, y, a):
    return x * np.cos(a) - y * np.sin(a), x * np.sin(a) + y * np.cos(a)


def finger(d, cx, cy, a, long, wide, fill, edge=None, saw=7):
    """One finger of a leaf: a blade with teeth, pointing along a (0 = up)."""
    left, right = [], []
    for q in range(saw + 1):
        for out, s in ((0.86, q / saw), (1.12, (q + 0.55) / saw)):
            if s > 1:
                continue
            w = wide * out * np.sin(np.pi * min(1, s) ** 0.72) ** 0.9
            left.append((-w, -long * s))
            right.append((w, -long * s))
    pts = [turn(x, y, a) for x, y in left + right[::-1]]
    pts = [(cx + x, cy + y) for x, y in pts]
    d.polygon(pts, fill=fill, outline=edge, width=2 if edge else 1)


def leaf(d, cx, cy, r, fill=LEAF, vein=None, edge=None, stem=True):
    """The leaf: seven fingers."""
    if edge:
        for a, s in ((0, 1.0), (0.72, 0.86), (1.42, 0.62), (2.1, 0.34)):
            for e in (-1, 1):
                finger(d, cx, cy + r * 0.05, a * e, r * s + r * 0.10, r * 0.13 * (0.55 + 0.45 * s) + r * 0.06, edge)
    if stem:
        d.line([(cx, cy), (cx + r * 0.03, cy + r * 0.48)], fill=edge or fill, width=max(2, round(r * 0.07)))
    for a, s in ((2.1, 0.34), (1.42, 0.62), (0.72, 0.86), (0, 1.0)):
        for e in (-1, 1):
            finger(d, cx, cy, a * e, r * s, r * 0.13 * (0.55 + 0.45 * s), fill)
            if vein:
                x, y = turn(0, -r * s * 0.86, a * e)
                d.line([(cx, cy), (cx + x, cy + y)], fill=vein, width=max(1, round(r * 0.018)))


def flame(d, cx, cy, r, cols=(FIRE, FLAME, SPARK)):
    """Tongues of fire, standing on cy."""
    for k, col in enumerate(cols):
        s = r * (1 - 0.24 * k)
        pts = []
        for q in range(0, 61):
            u = q / 60
            x = (u * 2 - 1) * s * 0.78
            lick = 0.52 + 0.30 * np.sin(u * 15.7 - 1.2) + 0.34 * np.exp(-((u - 0.5) / 0.20) ** 2)
            y = s * 1.38 * np.sin(np.pi * u) ** 0.55 * lick
            pts.append((cx + x + s * 0.09 * np.sin(u * 21), cy - y))
        d.polygon(pts + [(cx + s * 0.62, cy + s * 0.20), (cx, cy + s * 0.30), (cx - s * 0.62, cy + s * 0.20)], fill=col)


def blazer(d, cx, cy, r, line=INK):
    """The face of 420 Blaze It: a leaf on fire, in sunglasses, much at ease."""
    flame(d, cx, cy + r * 0.52, r * 1.02)
    leaf(d, cx, cy + r * 0.34, r * 1.02, LEAF, (120, 206, 92), line)
    d.ellipse([cx - r * 0.44, cy - r * 0.26, cx + r * 0.44, cy + r * 0.52], fill=(84, 184, 70), outline=line, width=max(2, round(r * 0.04)))
    w = max(3, round(r * 0.05))
    d.line([(cx - r * 0.50, cy - r * 0.05), (cx + r * 0.50, cy - r * 0.05)], fill=line, width=w)
    for e in (-1, 1):
        x = cx + e * r * 0.22
        d.polygon([(x - r * 0.20, cy - r * 0.10), (x + r * 0.20, cy - r * 0.10), (x + r * 0.15, cy + r * 0.13), (x - r * 0.15, cy + r * 0.13)], fill=line)
        d.line([(x - r * 0.12, cy + r * 0.05), (x - r * 0.02, cy - r * 0.05)], fill=(190, 196, 216), width=max(2, w // 2))
    d.arc([cx - r * 0.24, cy + r * 0.02, cx + r * 0.24, cy + r * 0.38], 15, 165, fill=line, width=w)
    # What the smoke comes from.
    d.line([(cx + r * 0.12, cy + r * 0.34), (cx + r * 0.56, cy + r * 0.24)], fill=PAPER, width=max(4, round(r * 0.09)))
    d.ellipse([cx + r * 0.52, cy + r * 0.17, cx + r * 0.65, cy + r * 0.30], fill=FLAME)


def pothead(d, cx, cy, r, line=INK, wheels=False):
    """The man of Pothead Express: a flower pot with red eyes, and what grows out of his head."""
    w = max(2, round(r * 0.045))
    for a, s, col in ((-0.95, 0.80, DEEP), (0.95, 0.80, DEEP), (-0.45, 0.98, LEAF), (0.45, 0.98, LEAF), (0.0, 1.10, (96, 190, 70))):
        x, y = turn(0, -r * 0.42 * s, a)
        leaf(d, cx + x, cy - r * 0.30 + y, r * 0.52 * s, col, LIME if s > 0.9 else None, None, False)
    d.polygon([(cx - r * 0.72, cy - r * 0.10), (cx + r * 0.72, cy - r * 0.10), (cx + r * 0.50, cy + r * 0.92), (cx - r * 0.50, cy + r * 0.92)], fill=CLAY, outline=line, width=w)
    d.polygon([(cx + r * 0.44, cy - r * 0.08), (cx + r * 0.69, cy - r * 0.08), (cx + r * 0.48, cy + r * 0.89), (cx + r * 0.30, cy + r * 0.89)], fill=CLAY_LOW)
    d.rounded_rectangle([cx - r * 0.84, cy - r * 0.34, cx + r * 0.84, cy - r * 0.06], r * 0.06, fill=(220, 122, 72), outline=line, width=w)
    for e in (-1, 1):
        x = cx + e * r * 0.27
        d.ellipse([x - r * 0.21, cy + r * 0.04, x + r * 0.21, cy + r * 0.42], fill=(255, 236, 230), outline=line, width=w)
        d.ellipse([x - r * 0.08, cy + r * 0.20, x + r * 0.08, cy + r * 0.36], fill=line)
        for q in (-0.13, 0.12):
            d.line([(x + r * q, cy + r * 0.27), (x + r * q * 1.4, cy + r * 0.33)], fill=(214, 40, 34), width=max(1, w // 2))
        d.chord([x - r * 0.22, cy + r * 0.03, x + r * 0.22, cy + r * 0.43], 180, 360, fill=(224, 130, 80), outline=line, width=w)     # lids at half mast
    d.chord([cx - r * 0.34, cy + r * 0.36, cx + r * 0.34, cy + r * 0.80], 8, 172, fill=(110, 26, 24), outline=line, width=w)
    d.rectangle([cx - r * 0.09, cy + r * 0.60, cx + r * 0.05, cy + r * 0.68], fill=PAPER)
    if wheels:
        for e in (-1, 1):
            x = cx + e * r * 0.34
            d.ellipse([x - r * 0.20, cy + r * 0.80, x + r * 0.20, cy + r * 1.20], fill=line)
            d.ellipse([x - r * 0.08, cy + r * 0.92, x + r * 0.08, cy + r * 1.08], fill=GOLD)
        for q, s in enumerate((0.9, 1.2, 0.7)):
            y = cy + r * (0.16 + 0.24 * q)
            d.line([(cx - r * 0.86, y), (cx - r * (0.86 + 0.5 * s), y)], fill=GOLD, width=max(3, round(r * 0.07)))


def train(d, cx, cy, w, col=DEEP):
    """The express itself, off to the right."""
    h = w * 0.5
    for q, (x, y, r) in enumerate(((0.26, 0.86, 0.10), (0.14, 1.06, 0.14), (-0.06, 1.20, 0.18), (-0.30, 1.26, 0.20))):
        d.ellipse([cx + w * (x - r), cy - h * y - w * r * 0.8, cx + w * (x + r), cy - h * y + w * r * 0.8], fill=(206, 226, 190))
    d.rectangle([cx + w * 0.22, cy - h * 0.72, cx + w * 0.31, cy - h * 0.30], fill=INK)
    d.polygon([(cx + w * 0.18, cy - h * 0.86), (cx + w * 0.35, cy - h * 0.86), (cx + w * 0.31, cy - h * 0.70), (cx + w * 0.22, cy - h * 0.70)], fill=GOLD)
    d.rounded_rectangle([cx - w * 0.14, cy - h * 0.40, cx + w * 0.42, cy + h * 0.24], h * 0.2, fill=col)
    for x in (0.02, 0.20, 0.36):
        d.rectangle([cx + w * x, cy - h * 0.40, cx + w * x + w * 0.025, cy + h * 0.24], fill=GOLD)
    d.rectangle([cx - w * 0.46, cy - h * 0.72, cx - w * 0.12, cy + h * 0.24], fill=col)
    d.rectangle([cx - w * 0.50, cy - h * 0.84, cx - w * 0.08, cy - h * 0.70], fill=GOLD)
    d.rectangle([cx - w * 0.38, cy - h * 0.58, cx - w * 0.18, cy - h * 0.22], fill=(250, 232, 170))
    d.polygon([(cx + w * 0.40, cy + h * 0.10), (cx + w * 0.56, cy + h * 0.50), (cx + w * 0.38, cy + h * 0.50)], fill=GOLD)
    d.rectangle([cx - w * 0.48, cy + h * 0.22, cx + w * 0.42, cy + h * 0.32], fill=INK)
    for x, r in ((-0.36, 0.115), (-0.12, 0.115), (0.10, 0.08), (0.28, 0.08)):
        y = cy + h * 0.54 - w * r
        d.ellipse([cx + w * (x - r), y - w * r, cx + w * (x + r), y + w * r], fill=INK, outline=GOLD, width=max(2, round(w * 0.018)))
        d.ellipse([cx + w * (x - r * 0.3), y - w * r * 0.3, cx + w * (x + r * 0.3), y + w * r * 0.3], fill=GOLD)
    d.line([(cx - w * 0.36, cy + h * 0.33), (cx + w * 0.12, cy + h * 0.33)], fill=(200, 60, 40), width=max(3, round(w * 0.03)))


BUDS = [(96, 142, 60), (122, 160, 66), (74, 118, 56), (140, 120, 150), (104, 92, 134), (150, 166, 84)]


def bud(d, cx, cy, r, rng, col=None):
    """A nugget, close up."""
    col = col or BUDS[int(rng.integers(len(BUDS)))]
    d.ellipse([cx - r * 0.86, cy - r, cx + r * 0.86, cy + r], fill=_shade(col, 0.55))
    for _ in range(26):
        a, s = rng.uniform(0, 2 * np.pi), r * rng.uniform(0, 0.78)
        x, y = cx + s * 0.9 * np.cos(a), cy + s * np.sin(a)
        e = r * rng.uniform(0.14, 0.30)
        k = rng.uniform(0.72, 1.25) * (1.12 - 0.35 * (y - cy) / r)
        d.ellipse([x - e, y - e * 0.8, x + e, y + e * 0.8], fill=_shade(col, k))
    for _ in range(9):
        a, s = rng.uniform(0, 2 * np.pi), r * rng.uniform(0, 0.8)
        x, y = cx + s * np.cos(a), cy + s * np.sin(a)
        d.arc([x - r * 0.16, y - r * 0.12, x + r * 0.16, y + r * 0.12], rng.uniform(0, 200), rng.uniform(220, 360), fill=(216, 126, 46), width=max(1, round(r * 0.06)))
    for _ in range(12):
        a, s = rng.uniform(0, 2 * np.pi), r * rng.uniform(0, 0.8)
        x, y = cx + s * np.cos(a), cy + s * np.sin(a)
        d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=(236, 240, 220))


def joint(d, cx, cy, w, a=-0.5, lit=True):
    c, s = np.cos(a), np.sin(a)
    p = lambda x, y: (cx + x * c - y * s, cy + x * s + y * c)
    d.polygon([p(-w * 0.5, -w * 0.03), p(w * 0.5, -w * 0.075), p(w * 0.5, w * 0.075), p(-w * 0.5, w * 0.03)], fill=PAPER, outline=(170, 160, 140))
    d.polygon([p(-w * 0.5, -w * 0.03), p(-w * 0.32, -w * 0.045), p(-w * 0.32, w * 0.045), p(-w * 0.5, w * 0.03)], fill=(222, 176, 104))
    if lit:
        x, y = p(w * 0.5, 0)
        d.ellipse([x - w * 0.08, y - w * 0.08, x + w * 0.08, y + w * 0.08], fill=FLAME)
        d.ellipse([x - w * 0.04, y - w * 0.04, x + w * 0.04, y + w * 0.04], fill=SPARK)
        for q in range(3):
            d.arc([x - w * 0.1 + q * w * 0.05, y - w * (0.36 + q * 0.18), x + w * 0.08 + q * w * 0.05, y - w * (0.14 + q * 0.18)], 90 if q % 2 else 270, 270 if q % 2 else 90, fill=(214, 214, 220), width=max(2, round(w * 0.035)))


def gummy(d, cx, cy, w):
    for q, col in enumerate(((222, 44, 60), (250, 186, 34), (60, 170, 72), (142, 60, 180))):
        x, y, r = cx + w * (0.24 if q % 2 else -0.24), cy + w * (0.20 if q > 1 else -0.22), w * 0.17
        leaf(d, x, y + r * 0.5, r * 1.5, col, _shade(col, 1.3), None, False)


def brownie(d, cx, cy, w):
    d.polygon([(cx - w * 0.44, cy - w * 0.10), (cx + w * 0.06, cy - w * 0.32), (cx + w * 0.46, cy - w * 0.12), (cx - w * 0.04, cy + w * 0.12)], fill=(120, 70, 40))
    d.polygon([(cx - w * 0.44, cy - w * 0.10), (cx - w * 0.04, cy + w * 0.12), (cx - w * 0.04, cy + w * 0.36), (cx - w * 0.44, cy + w * 0.14)], fill=(82, 44, 26))
    d.polygon([(cx - w * 0.04, cy + w * 0.12), (cx + w * 0.46, cy - w * 0.12), (cx + w * 0.46, cy + w * 0.12), (cx - w * 0.04, cy + w * 0.36)], fill=(62, 32, 20))
    leaf(d, cx, cy - w * 0.02, w * 0.17, LEAF, None, None, False)


def vape(d, cx, cy, w):
    for q, col in enumerate(((40, 40, 46), (240, 236, 226), (176, 60, 200))):
        x = cx + (q - 1) * w * 0.28
        d.rounded_rectangle([x - w * 0.07, cy - w * 0.10, x + w * 0.07, cy + w * 0.42], w * 0.04, fill=col, outline=INK, width=2)
        d.rectangle([x - w * 0.05, cy - w * 0.30, x + w * 0.05, cy - w * 0.10], fill=(230, 170, 50))
        d.rounded_rectangle([x - w * 0.035, cy - w * 0.42, x + w * 0.035, cy - w * 0.28], 3, fill=(210, 212, 216))
        d.ellipse([x - w * 0.02, cy + w * 0.30, x + w * 0.02, cy + w * 0.34], fill=(120, 230, 120))


def jar(d, cx, cy, w, rng=None, col=None):
    rng = rng or np.random.default_rng(int(cx * 7 + cy))
    h = w * 1.1
    d.rounded_rectangle([cx - w * 0.5, cy - h * 0.34, cx + w * 0.5, cy + h * 0.5], w * 0.12, fill=(196, 212, 212))
    for q in range(6):
        bud(d, cx + (q % 3 - 1) * w * 0.28, cy + h * (0.32 - 0.30 * (q // 3)), w * 0.19, rng, col)
    d.rectangle([cx - w * 0.44, cy - h * 0.48, cx + w * 0.44, cy - h * 0.32], fill=(40, 40, 44))
    d.line([(cx - w * 0.38, cy - h * 0.24), (cx - w * 0.38, cy + h * 0.38)], fill=(238, 246, 246), width=max(2, round(w * 0.04)))


def soda(d, cx, cy, w, col=LEAF):
    d.rounded_rectangle([cx - w * 0.28, cy - w * 0.46, cx + w * 0.28, cy + w * 0.46], w * 0.07, fill=col, outline=INK, width=2)
    d.rectangle([cx - w * 0.24, cy - w * 0.50, cx + w * 0.24, cy - w * 0.42], fill=(206, 208, 212))
    leaf(d, cx, cy + w * 0.10, w * 0.24, PAPER, None, None, False)


# ------------------------------------------------------------------ signs

def rays(d, cx, cy, a, b, n=12, r=720):
    d.rectangle([0, 0, N, N], fill=a)
    for q in range(n):
        a0, a1 = q * 2 * np.pi / n, (q + 0.5) * 2 * np.pi / n
        d.polygon([(cx, cy), (cx + r * np.cos(a0), cy + r * np.sin(a0)), (cx + r * np.cos(a1), cy + r * np.sin(a1))], fill=b)


def fade(d, w, h, top, low):
    for y in range(h):
        k = y / h
        d.line([(0, y), (w, y)], fill=tuple(int(a + (b - a) * k) for a, b in zip(top, low)))


def fit(d, x, y, text, px, wide, *more, **kw):
    while _font(px).getlength(text) * 1.12 > wide:
        px -= 2
    fat(d, x, y, text, px, *more, **kw)


def letters(im, text, px, x, y, wide, top, low, edge, thick, gap=0.0):
    """A word in fading colours with a dark rim, letter by letter; x, y: its middle."""
    f = _font(px)
    k = max(1, round(px * thick))
    step_ = 2 * k + px * gap
    while f.getlength(text) + step_ * (len(text) - 1) > wide:
        px -= 4
        f, k = _font(px), max(1, round(px * thick))
        step_ = 2 * k + px * gap
    mask, rim = Image.new("L", im.size, 0), Image.new("L", im.size, 0)
    m, r = ImageDraw.Draw(mask), ImageDraw.Draw(rim)
    at = x - (f.getlength(text) + step_ * (len(text) - 1)) / 2
    base = y + f.getbbox("H", anchor="ls")[1] / -2
    for ch in text:
        m.text((at, base), ch, font=f, fill=255, anchor="ls", stroke_width=k, stroke_fill=255)
        r.text((at, base), ch, font=f, fill=255, anchor="ls", stroke_width=k + max(4, round(px * 0.055)), stroke_fill=255)
        at += f.getlength(ch) + step_
    im.paste(edge, (0, 0), rim)
    ramp = Image.new("RGB", (1, 256))
    h = f.getbbox("H", anchor="ls")[1]
    for q in range(256):
        u = np.clip((q / 255 * im.size[1] - (base + h)) / -h, 0, 1)
        ramp.putpixel((0, q), tuple(int(a + (b - a) * u) for a, b in zip(top, low)))
    im.paste(ramp.resize(im.size), (0, 0), mask)


def name_420():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    fade(d, 5 * N, N, (20, 12, 30), (58, 18, 60))
    for q in range(15):
        flame(d, 80 + q * 172, N + 26, 150 + 46 * np.sin(q * 2.4), ((120, 26, 26), (188, 54, 20), (232, 104, 24)))
    blazer(d, 238, 262, 196)
    letters(im, "420", 330, 780, N * 0.50, 640, (255, 236, 120), (250, 116, 20), INK, 0.055)
    letters(im, "BLAZE IT", 260, 1770, N * 0.50, 1360, (255, 250, 236), (255, 206, 70), INK, 0.05)
    return im


def name_px():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    fade(d, 5 * N, N, (26, 104, 56), (12, 58, 36))
    d.rectangle([0, 18, 5 * N, 34], fill=GOLD)
    d.rectangle([0, N - 34, 5 * N, N - 18], fill=GOLD)
    for q, (y, a, b) in enumerate(((120, 380, 620), (210, 420, 560), (400, 390, 600))):
        d.line([(a, y), (b, y)], fill=(60, 140, 70), width=16)
    pothead(d, 226, 250, 176)
    letters(im, "POTHEAD", 230, 1040, N * 0.50, 960, (255, 252, 236), (238, 232, 190), INK, 0.05)
    letters(im, "EXPRESS", 230, 2030, N * 0.50, 960, (255, 230, 120), (240, 168, 30), INK, 0.05)
    return im


def third(make, k):
    def draw_(t):
        w = 5 * N / 3
        im = make().crop((round(k * w), 0, round((k + 1) * w), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(im, float) / 255
        t.m[:] = 0
    return draw_


def image(make):
    """A layer from a function that gives a picture of N x N."""
    def draw_(t):
        t.c = np.asarray(make(t.rng).convert("RGB"), float) / 255
        t.m[:] = 0
    return draw_


def bz_face(d, rng):
    rays(d, 256, 300, (52, 22, 70), (70, 30, 92))
    d.rounded_rectangle([10, 10, N - 10, N - 10], 40, outline=FLAME, width=12)
    blazer(d, 256, 262, 196)


def px_face(d, rng):
    rays(d, 256, 300, DEEP, (26, 98, 56))
    d.rounded_rectangle([10, 10, N - 10, N - 10], 40, outline=GOLD, width=12)
    pothead(d, 262, 268, 178, INK, True)


def bz_stack(rng):
    im = Image.new("RGB", (N, N))
    d = ImageDraw.Draw(im)
    fade(d, N, N, (20, 12, 30), (70, 20, 66))
    for q in range(4):
        flame(d, 64 + q * 128, N + 20, 118 + 22 * (q % 2), ((150, 30, 24), (214, 66, 20), (250, 130, 30)))
    letters(im, "420", 236, 256, 158, 450, (255, 236, 120), (250, 116, 20), INK, 0.055)
    letters(im, "BLAZE IT", 130, 256, 354, 460, (255, 250, 236), (255, 214, 90), INK, 0.05)
    return im


def px_stack(rng):
    im = Image.new("RGB", (N, N))
    d = ImageDraw.Draw(im)
    fade(d, N, N, (28, 110, 60), (12, 56, 34))
    d.rectangle([0, 14, N, 24], fill=GOLD)
    d.rectangle([0, N - 24, N, N - 14], fill=GOLD)
    train(d, 250, 172, 240, (40, 140, 70))
    letters(im, "POTHEAD", 120, 256, 320, 462, (255, 252, 236), (238, 232, 190), INK, 0.05)
    letters(im, "EXPRESS", 120, 256, 428, 462, (255, 230, 120), (240, 168, 30), INK, 0.05)
    return im


def menu(title, items, ground, bar, ink, price):
    """A screen over the counter."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ground)
        d.rectangle([0, 0, N, 78], fill=bar)
        fit(d, N / 2, 41, title, 56, 480, ink)
        for k, (name, much, cost, art) in enumerate(items):
            y = 132 + k * 86
            d.rounded_rectangle([12, y - 38, N - 12, y + 38], 12, fill=_shade(ground, 1.7))
            art(d, 58, y, 62)
            fit(d, 108, y - 12, name, 34, 250, PAPER, anchor="lm")
            d.text((110, y + 21), much, font=_font(23), fill=(190, 190, 196), anchor="lm")
            fit(d, N - 28, y, cost, 44, 130, price, anchor="rm")
    return lambda t: picture(t, go)


def nug(d, x, y, w):
    bud(d, x, y, w * 0.5, np.random.default_rng(int(y)))


def roll(d, x, y, w):
    joint(d, x, y + w * 0.14, w * 0.9)


BZ = ((30, 18, 42), FIRE, SPARK, FLAME)
PX = ((14, 48, 32), GOLD, DEEP, LIME)
bz_menu_a = menu("FLOWER POWER", [("COUGH SYRUP", "indica 24%", "$25", nug), ("COUCH GLUE", "stays on it 28%", "$35", nug), ("GRANDMA'S RUG", "sativa 19%", "$20", nug), ("BURNT TOAST", "hybrid 22%", "$30", nug), ("4:20 AM", "all of it 31%", "$42.0", nug)], *BZ)
bz_menu_b = menu("MUNCH TIME", [("HOT GUMMIES", "10 x 10 mg", "$12", gummy), ("LAVA BROWNIE", "eat half. HALF!", "$9", brownie), ("BLAZE SODA", "tastes green", "$7", soda), ("SMOKE RINGS", "onion, 20 mg", "$8", gummy), ("REGRET BAR", "chocolate, 100 mg", "$15", brownie)], *BZ)
bz_menu_c = menu("LIGHT IT UP", [("THE STUBBY", "0.5 g pre-roll", "$4.20", roll), ("THE LOG", "2 g, bring friends", "$16", roll), ("DRAGON PEN", "vape 1 g", "$28", vape), ("5 PACK", "gone by noon", "$20", roll), ("LIGHTER", "you lost yours", "$2", vape)], *BZ)
px_menu_a = menu("NOW BOARDING", [("LOCO MOTIVE", "track 1  26%", "$30", nug), ("CHOO CHOO KUSH", "track 2  22%", "$25", nug), ("LAST STOP", "track 3  33%", "$40", nug), ("SLOW TRAIN", "delayed 18%", "$18", nug), ("WHICH TRACK?", "hybrid 24%", "$28", nug)], *PX)
px_menu_b = menu("DINING CAR", [("POT PIE", "it is a pie", "$11", brownie), ("POT ROAST GUM", "why? 10 mg", "$9", gummy), ("POT STICKERS", "they stick 50 mg", "$14", gummy), ("COFFEE POT", "wakes. or not", "$6", soda), ("POT OF GOLD", "honey 100 mg", "$22", brownie)], *PX)
px_menu_c = menu("EXPRESS LANE", [("ONE WAY", "1 g pre-roll", "$6", roll), ("ROUND TRIP", "2 pre-rolls", "$11", roll), ("FIRST CLASS", "live resin 1 g", "$45", vape), ("COAL CAR", "10 pre-rolls", "$50", roll), ("PEN PAL", "vape 0.5 g", "$19", vape)], *PX)


def board(lines_, red):
    """Black letters slid into rails on a lit white board."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(246, 244, 232))
        for k, line in enumerate(lines_):
            y = 66 + k * 128
            d.rectangle([0, y + 52, N, y + 58], fill=(196, 194, 184))
            size = min(92, int(92 * 460 / _font(92).getlength(line)))
            for q, ch in enumerate(line):
                x = N / 2 + _font(size).getlength(line[:q]) - _font(size).getlength(line) / 2
                d.text((x, y + 44 + rng.uniform(-3, 3)), ch, font=_font(size), fill=(24, 22, 22) if k != 1 else red, anchor="ls")
    return lambda t: picture(t, go)


bz_board = board(("1/8 FOR $20", "ITS 4:20 AGAIN", "NOW HIRNG", "WE FORGOT WHY"), (200, 50, 24))
px_board = board(("ALL ABOARD", "2 FOR 1 WED", "HIGH SPEED", "LOW PRICES"), (30, 120, 60))


def poster(a, b, top, art, low, ink=CREAM):
    def go(d, rng):
        rays(d, 256, 270, a, b, 12)
        art(d)
        fit(d, N / 2, 64, top, 88, 470, ink, edge=INK)
        fit(d, N / 2, 454, low, 66, 470, ink, edge=INK)
    return lambda t: picture(t, go)


def clock(d, cx, cy, r):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=PAPER, outline=INK, width=round(r * 0.09))
    for q in range(12):
        x, y = np.sin(q * np.pi / 6), -np.cos(q * np.pi / 6)
        d.line([(cx + x * r * 0.76, cy + y * r * 0.76), (cx + x * r * 0.87, cy + y * r * 0.87)], fill=INK, width=round(r * 0.06))
    leaf(d, cx, cy + r * 0.20, r * 0.5, (150, 210, 130), None, None, False)
    for a, s, w in ((2 * np.pi * (4 + 20 / 60) / 12, 0.48, 0.10), (2 * np.pi * 20 / 60, 0.70, 0.07)):
        d.line([(cx, cy), (cx + np.sin(a) * r * s, cy - np.cos(a) * r * s)], fill=FIRE, width=round(r * w))


bz_poster_a = poster((240, 120, 30), (250, 150, 40), "IT'S TIME", lambda d: clock(d, 256, 262, 140), "SOMEWHERE")
bz_poster_b = poster((80, 36, 120), (100, 50, 144), "BLAZE IT", lambda d: blazer(d, 256, 262, 138), "RESPONSIBLY-ISH")
bz_poster_c = poster((30, 130, 150), (40, 150, 170), "HUNGRY?", lambda d: (mf.burger(d, 190, 250, 190, 3), gummy(d, 380, 280, 150)), "THAT'S NORMAL")
px_poster_a = poster((40, 140, 70), (54, 160, 84), "ALL ABOARD!", lambda d: train(d, 256, 300, 330), "DESTINATION: SOFA")
px_poster_b = poster((236, 180, 50), (246, 198, 80), "USE YOUR HEAD", lambda d: pothead(d, 256, 262, 128), "WATER DAILY")
px_poster_c = poster((60, 100, 170), (74, 118, 190), "NO RUSH", lambda d: (joint(d, 256, 290, 300, -0.35), leaf(d, 150, 210, 60, LIME)), "EXPRESS SERVICE")


def glow(draw_, ground=(18, 14, 24)):
    """Glass tubes with gas in them, on black."""
    def make(rng):
        im = Image.new("RGB", (N, N), 0)
        draw_(ImageDraw.Draw(im))
        a = np.asarray(im, float)
        halo = np.asarray(im.resize((128, 128)).filter(ImageFilter.GaussianBlur(5)).resize((N, N), Image.BICUBIC), float)
        core = np.asarray(im.filter(ImageFilter.MinFilter(5)), float)
        return Image.fromarray(np.clip(np.array(ground) + a * 0.9 + halo * 0.9 + core * 0.5, 0, 255).astype(np.uint8))
    return image(make)


def tube(d, text, y, px, col, w=7, wide=470):
    while _font(px).getlength(text) > wide:
        px -= 4
    d.text((256, y), text, font=_font(px), fill=(0, 0, 0), anchor="mm", stroke_width=w, stroke_fill=col)


def leaf_tube(d, cx, cy, r, col, back=(0, 0, 0)):
    leaf(d, cx, cy, r, col, None, None, True)
    leaf(d, cx, cy - r * 0.02, r * 0.86, back, None, None, False)


def bz_neon(d):
    leaf_tube(d, 256, 200, 180, (60, 230, 90))
    tube(d, "420", 330, 190, (255, 120, 30), 9)
    tube(d, "BLAZE IT", 456, 90, (255, 60, 130), 6)


def px_neon(d):
    leaf_tube(d, 256, 190, 170, (80, 240, 110))
    tube(d, "OPEN", 330, 170, (255, 200, 50), 8)
    tube(d, "ALL ABOARD", 456, 70, (70, 200, 255), 5)


def mural(cols, art):
    """A wall painting that repeats sideways."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=cols[0])
        for q, col in enumerate(cols[1:]):
            y = 250 + q * 62
            pts = [(x, y + 44 * np.sin((x / N + q * 0.21) * 2 * np.pi)) for x in range(0, N + 8, 8)]
            d.polygon(pts + [(N, N), (0, N)], fill=col)
        art(d)
    return lambda t: picture(t, go)


bz_mural = mural(((250, 176, 60), (240, 126, 34), (216, 64, 34), (140, 36, 90), (70, 26, 92)), lambda d: (blazer(d, 140, 210, 110), leaf(d, 390, 190, 84, (90, 40, 110)), leaf(d, 330, 440, 60, (250, 150, 50)), leaf(d, 90, 430, 46, (250, 190, 60))))
px_mural = mural(((236, 232, 204), (170, 206, 110), (96, 170, 80), (40, 124, 66), DEEP), lambda d: (train(d, 200, 250, 270, (190, 70, 46)), pothead(d, 420, 170, 66), leaf(d, 90, 440, 52, LIME), leaf(d, 360, 430, 60, (70, 150, 70))))


def sack(ground, band, ink, words, art):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ground)
        d.rectangle([0, 0, N, 40], fill=band)
        art(d)
        for k, w in enumerate(words):
            fit(d, 256, 370 + k * 84, w, 76, 460, ink)
    return lambda t: picture(t, go)


bz_bag = sack((36, 24, 48), FLAME, SPARK, ("420", "BLAZE IT"), lambda d: blazer(d, 256, 196, 120))
px_bag = sack((198, 160, 110), DEEP, DEEP, ("POTHEAD", "EXPRESS"), lambda d: pothead(d, 256, 200, 112))


def doors_21(ground, ink, name):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ground)
        d.rounded_rectangle([12, 12, N - 12, N - 12], 26, outline=ink, width=8)
        d.ellipse([156, 44, 356, 244], fill=(200, 30, 28))
        fat(d, 256, 148, "21+", 104, PAPER)
        for k, line in enumerate(("ID CHECKED", "EVEN YOURS, GRANDPA", "OPEN 9 - 9, ISH", name)):
            fit(d, 256, 300 + k * 56, line, 48 if k == 0 else 34, 440, ink)
    return lambda t: picture(t, go)


bz_hours = doors_21((30, 18, 42), SPARK, "420 BLAZE IT")
px_hours = doors_21(DEEP, CREAM, "POTHEAD EXPRESS")


def px_window(d, rng):
    d.rectangle([0, 0, N, N], fill=DEEP)
    fat(d, N / 2, 100, "EXPRESS", 116, GOLD)
    fat(d, N / 2, 226, "WINDOW", 116, CREAM)
    d.polygon([(60, 382), (330, 382), (330, 336), (456, 414), (330, 492), (330, 446), (60, 446)], fill=GOLD)


def bz_window(d, rng):
    d.rectangle([0, 0, N, N], fill=(44, 20, 58))
    fat(d, N / 2, 100, "DRIVE", 132, SPARK)
    fat(d, N / 2, 226, "THRU", 132, FLAME)
    d.polygon([(60, 382), (330, 382), (330, 336), (456, 414), (330, 492), (330, 446), (60, 446)], fill=SPARK)


def rows(words, ground, ink):
    return mf._rows(words, ground, ink)


# ------------------------------------------------------------------ goods

def jars(rows_, cols, label):
    """Shelves of big jars, close together."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(44, 38, 40))
        h, w = N / rows_, N / 4
        for r in range(rows_):
            for c in range(4):
                x, y1 = c * w, (r + 1) * h - 8
                col = cols[int(rng.integers(len(cols)))]
                d.rounded_rectangle([x + 6, y1 - h * 0.76, x + w - 6, y1], 12, fill=(172, 190, 190))
                for q in range(9):
                    bud(d, x + w * (0.24 + 0.26 * (q % 3)) + rng.uniform(-4, 4), y1 - h * (0.12 + 0.19 * (q // 3)), w * 0.17, rng, col)
                d.rounded_rectangle([x + 4, y1 - h * 0.90, x + w - 4, y1 - h * 0.74], 6, fill=(34, 34, 38))
                d.rectangle([x + w * 0.18, y1 - h * 0.44, x + w * 0.82, y1 - h * 0.16], fill=label)
                leaf(d, x + w * 0.5, y1 - h * 0.25, h * 0.11, DEEP, None, None, False)
                d.line([(x + 14, y1 - h * 0.68), (x + 14, y1 - 12)], fill=(240, 248, 248), width=4)
            d.rectangle([0, (r + 1) * h - 8, N, (r + 1) * h], fill=(120, 92, 62))
    return lambda t: picture(t, go)


def buds(t):
    """Nothing but buds: what is in a jar, a bag, a tray."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(48, 62, 34))
        col = BUDS[0]
        for _ in range(130):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(34, 52)
            c = BUDS[int(rng.integers(3))]
            state = rng.integers(1 << 30)
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    if -60 < x + ox < N + 60 and -60 < y + oy < N + 60:
                        bud(d, x + ox, y + oy, r, np.random.default_rng(state), c)
    picture(t, go)


def leaves(t):
    """Foliage. Repeats."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(20, 48, 24))
        for k in range(120):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(60, 104)
            q = k / 120
            c = tuple(int(v * (0.55 + 0.6 * q) * rng.uniform(0.9, 1.1)) for v in (66, 142, 58))
            a = rng.uniform(-0.9, 0.9)
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    if -110 < x + ox < N + 110 and -110 < y + oy < N + 110:
                        for f, s in ((1.42, 0.62), (0.72, 0.86), (0, 1.0)):
                            for e in (-1, 1):
                                finger(d, x + ox, y + oy, a + f * e, r * s, r * 0.13, c, _shade(c, 0.7), 5)
    picture(t, go)


def cola(t):
    """The flower at the top of a plant: buds, orange hairs, small leaves. Repeats."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(60, 92, 44))
        for _ in range(190):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(16, 34)
            c = tuple(int(v * rng.uniform(0.8, 1.2)) for v in (134, 168, 86))
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    d.ellipse([x + ox - r, y + oy - r * 0.7, x + ox + r, y + oy + r * 0.7], fill=c, outline=_shade(c, 0.7), width=2)
        for _ in range(170):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(8, 20)
            d.arc([x - r, y - r, x + r, y + r], rng.uniform(0, 180), rng.uniform(200, 330), fill=(220, 128, 50), width=4)
        for _ in range(300):
            x, y = rng.uniform(0, N), rng.uniform(0, N)
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(236, 240, 222))
    picture(t, go)


def drying(t):
    """Branches hung up to dry, upside down, a whole rack of them."""
    def go(d, rng):
        fade(d, N, N, (46, 40, 36), (26, 24, 22))
        for q in range(26):
            x, y0 = rng.uniform(0, N), rng.choice([10, 26, 42])
            long = rng.uniform(260, 470)
            c = tuple(int(v * rng.uniform(0.6, 1.1)) for v in (112, 128, 72))
            d.line([(x, 0), (x + rng.uniform(-8, 8), y0 + long)], fill=(110, 92, 60), width=5)
            for k in range(26):
                y = y0 + 40 + k / 26 * (long - 40)
                r = 34 * np.sin(np.pi * (0.15 + 0.80 * k / 26)) + 5
                a = x + rng.uniform(-14, 14)
                d.ellipse([a - r * 0.7, y - r * 0.5, a + r * 0.7, y + r * 0.7], fill=_shade(c, rng.uniform(0.7, 1.25)))
        d.rectangle([0, 0, N, 12], fill=(150, 152, 156))
    picture(t, go)


def soil(t):
    t.c[:] = np.array((0.20, 0.14, 0.10))
    t.shade(0.25 * t.noise(0.05, 1.0) + 0.12 * t.noise(0.01, 0.5))
    k = mf.step(1.7, 2.2, t.noise(0.012, 0.6))
    t.paint(k, (0.86, 0.85, 0.82))
    t.m[:] = 0


STRAIN = [(120, 60, 150), (60, 150, 70), (240, 130, 40), (40, 130, 170), (210, 60, 90), (236, 190, 60)]
gd_flower = _goods(["bag"], ["KUSHY", "OG-ISH", "HAZEY", "DANK", "SKUNKO", "STICKY"], (250, 330), (0.62, 0.84), STRAIN + [(34, 34, 40)])
gd_edible = _goods(["bag", "box", "bag"], ["GUMMIEZ", "WHOAH", "CHOKLIT", "POTTZ", "MUNCHO", "10 MG"], (210, 290), (0.55, 0.80), BRIGHT)
gd_preroll = _goods(["box", "blister"], ["ROLLED", "5 PACK", "CONES", "STUBS", "DOOBZ"], (170, 240), (0.60, 0.90), STRAIN)
gd_vape = _goods(["blister", "box"], ["CARTZ", "SMOOTHISH", "PUFFO", "CLOUD 8", "510"], (150, 200), (0.70, 0.92), STRAIN + [(236, 236, 232), (30, 30, 36)])
gd_wax = _goods(["jar"], ["WAX", "SHATTER", "ROSIN", "BADDER", "DABZ"], (170, 220), (0.36, 0.48), [(226, 160, 40), (244, 200, 90), (196, 120, 30)])
gd_drink = _goods(["can", "bottle"], ["HI SELTZER", "GREEN TEE", "KOLA-MA", "SIPPY", "FIZZ-10"], (140, 180), (0.80, 0.94), BRIGHT)
gd_gear = _goods(["blister", "box", "tool"], ["GRINDR", "PAPERZ", "TIPS", "LIGHTR", "ROARR", "TRAYZ"], (190, 270), (0.60, 0.92), SOBER + [(200, 60, 40), (60, 150, 70)])
gd_feed = _goods(["jug", "bottle", "bag"], ["BUD BLOOM", "ROOTZ", "PH DOWN", "BIG GROW", "CAL-MAG"], (240, 330), (0.70, 0.95), [(60, 150, 70), (240, 130, 40), (60, 100, 180), (150, 60, 150)])


def shirts(t):
    """Folded shirts in cubbies."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(92, 70, 48))
        for r in range(3):
            for c in range(2):
                x, y1 = c * 256 + 10, (r + 1) * 171 - 10
                d.rectangle([x, y1 - 150, x + 236, y1], fill=(46, 36, 30))
                for q in range(int(rng.integers(3, 6))):
                    col = [(30, 30, 34), (230, 226, 214), DEEP, PLUM, FLAME, (120, 124, 130)][int(rng.integers(6))]
                    d.rounded_rectangle([x + 8, y1 - 24 * (q + 1), x + 228, y1 - 24 * q - 2], 9, fill=col, outline=_shade(col, 0.6), width=2)
                    if q % 2 == 0:
                        leaf(d, x + 118, y1 - 24 * q - 8, 10, LEAF if sum(col) > 300 else LIME, None, None, False)
    picture(t, go)


def till(d, rng):
    d.rectangle([0, 0, N, N], fill=(20, 28, 26))
    d.text((18, 30), "BUDTENDER 4", font=_font(34), fill=LIME, anchor="lm")
    for r in range(5):
        for c in range(4):
            x, y = 12 + c * 82, 60 + r * 86
            d.rounded_rectangle([x, y, x + 74, y + 78], 8, fill=[(38, 90, 54), (90, 50, 120), (180, 90, 30), (40, 80, 120)][(r + c * 3) % 4])
            leaf(d, x + 37, y + 48, 24, (150, 210, 120), None, None, False)
    d.rectangle([346, 60, 500, 420], fill=(244, 244, 238))
    for q in range(8):
        d.rectangle([358, 78 + q * 36, 420 + int(rng.integers(0, 40)), 88 + q * 36], fill=(70, 70, 74))
        d.rectangle([466, 78 + q * 36, 490, 88 + q * 36], fill=(70, 70, 74))
    d.rounded_rectangle([346, 432, 500, 500], 10, fill=(60, 170, 80))
    d.text((423, 466), "$42.00", font=_font(42), fill=(255, 255, 255), anchor="mm")


def kiosk(ground, bar, ink, word, face):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ground)
        d.rectangle([0, 0, N, 84], fill=bar)
        fit(d, N / 2, 44, word, 56, 480, ink)
        for k, (art, w, name) in enumerate(((nug, 70, "FLOWER"), (gummy, 90, "EDIBLES"), (vape, 80, "VAPES"), (roll, 90, "ROLLS"), (soda, 74, "DRINKS"), (brownie, 90, "BAKED"))):
            x, y = 90 + k % 3 * 166, 172 + k // 3 * 150
            d.rounded_rectangle([x - 74, y - 68, x + 74, y + 68], 14, fill=PAPER)
            art(d, x, y - 14, w)
            fit(d, x, y + 50, name, 26, 130, INK)
        d.rounded_rectangle([130, 414, 480, 494], 18, fill=bar)
        fit(d, 305, 456, "WHAT WAS I...", 40, 330, ink)
        face(d, 66, 446, 46)
    return lambda t: picture(t, go)


bz_kiosk = kiosk((40, 26, 54), FLAME, INK, "ORDER, DUDE", blazer)
px_kiosk = kiosk((24, 74, 48), GOLD, DEEP, "TICKETS PLEASE", pothead)


def atm(d, rng):
    d.rectangle([0, 0, N, N], fill=(24, 60, 120))
    fit(d, 256, 60, "CASH ONLY", 72, 470, SPARK)
    fit(d, 256, 128, "(BANKS ARE SHY)", 40, 440, PAPER)
    for k, line in enumerate(("$20", "$40", "$42.0", "ALL OF IT")):
        d.rounded_rectangle([40 + k % 2 * 226, 180 + k // 2 * 120, 246 + k % 2 * 226, 276 + k // 2 * 120], 12, fill=(60, 110, 190))
        fit(d, 143 + k % 2 * 226, 230 + k // 2 * 120, line, 48, 180, PAPER)
    d.text((256, 460), "FEE $4.20", font=_font(40), fill=PAPER, anchor="mm")


def license_(d, rng):
    d.rectangle([0, 0, N, N], fill=(70, 46, 28))
    d.rectangle([22, 22, N - 22, N - 22], fill=(246, 240, 220), outline=(180, 150, 80), width=8)
    fit(d, 256, 92, "OFFICIAL-ISH", 56, 420, (60, 50, 40))
    fit(d, 256, 150, "LICENSE TO CHILL", 44, 420, (40, 110, 60))
    mf._words(d, rng, 70, 440, 200, 9, (120, 112, 98), 7)
    d.ellipse([70, 366, 170, 466], fill=GOLD, outline=(170, 120, 30), width=6)
    leaf(d, 120, 436, 40, DEEP, None, None, False)
    d.line([(250, 440), (440, 440)], fill=(60, 50, 40), width=4)
    d.arc([270, 390, 340, 440], 150, 400, fill=(30, 40, 120), width=5)
    d.arc([320, 396, 420, 444], 120, 380, fill=(30, 40, 120), width=5)


def scale_top(d, rng):
    d.rectangle([0, 0, N, N], fill=(40, 42, 46))
    d.rounded_rectangle([40, 30, N - 40, 380], 30, fill=(196, 198, 202))
    for q in range(5):
        bud(d, 170 + q % 3 * 86, 160 + q // 3 * 92, 46, rng)
    d.rectangle([130, 404, 382, 488], fill=(150, 200, 140))
    d.text((256, 447), "3.50 g", font=_font(64), fill=(20, 40, 20), anchor="mm")


def tray(d, rng):
    """A rolling tray as somebody left it."""
    d.rectangle([0, 0, N, N], fill=PLUM)
    leaf(d, 256, 300, 210, (120, 66, 160))
    for _ in range(420):
        a, r = rng.uniform(0, 2 * np.pi), abs(rng.normal(0, 60))
        x, y = 170 + r * np.cos(a), 330 + r * 0.7 * np.sin(a)
        d.ellipse([x - 4, y - 3, x + 4, y + 3], fill=BUDS[int(rng.integers(3))])
    joint(d, 350, 170, 190, 0.4, False)
    joint(d, 330, 240, 190, 0.2, False)
    d.rectangle([60, 70, 200, 150], fill=PAPER, outline=(170, 160, 140), width=3)
    d.ellipse([360, 340, 460, 440], fill=(60, 62, 66), outline=(150, 152, 156), width=8)
    leaf(d, 410, 410, 34, (160, 164, 168), None, None, False)


def buds_top(cols):
    """Open jars seen from above."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(30, 28, 32))
        for r in range(3):
            for c in range(3):
                x, y = 86 + c * 170, 86 + r * 170
                d.ellipse([x - 76, y - 76, x + 76, y + 76], fill=(190, 206, 206))
                d.ellipse([x - 66, y - 66, x + 66, y + 66], fill=(40, 52, 30))
                col = cols[int(rng.integers(len(cols)))]
                for _ in range(9):
                    a, s = rng.uniform(0, 2 * np.pi), rng.uniform(0, 40)
                    bud(d, x + s * np.cos(a), y + s * np.sin(a), 25, rng, col)
    return lambda t: picture(t, go)


def cards(d, rng):
    """The little cards that go with the jars. Four side by side."""
    d.rectangle([0, 0, N, N], fill=(60, 60, 64))
    for q, (name, kind) in enumerate((("COUGH SYRUP", "28%"), ("WET SOCK", "22%"), ("DAD'S VAN", "19%"), ("NAP TIME", "31%"))):
        x = q * 128 + 6
        d.rectangle([x, 8, x + 116, N - 8], fill=PAPER)
        d.rectangle([x, 8, x + 116, 120], fill=STRAIN[q])
        fit(d, x + 58, 64, kind, 44, 108, PAPER)
        for k, w in enumerate(name.split()):
            fit(d, x + 58, 170 + k * 44, w, 38, 108, INK)
        leaf(d, x + 58, 372, 62, LEAF, None, None, False)
        fit(d, x + 58, 460, "$%d" % (20 + q * 5), 52, 108, (190, 40, 30))


def badge(d, rng):
    d.rectangle([0, 0, N, N], fill=(238, 238, 232))
    d.rectangle([0, 0, N, 110], fill=(200, 40, 34))
    fit(d, 256, 58, "RESTRICTED", 76, 480, PAPER)
    for k, line in enumerate(("PLANTS SLEEPING", "NO TOUCHING", "NO TASTING", "KEVIN, THIS", "MEANS YOU")):
        fit(d, 256, 160 + k * 70, line, 56, 460, INK if k < 3 else (200, 40, 34))


def plain(col):
    def draw_(t):
        t.c[:] = np.array(col) / 255
    return draw_


p = lambda fn: (lambda t: picture(t, fn))
# name, how to draw it, how much it glows outdoors and indoors, roughness
JOBS = [
    ("BZ_FACE", p(bz_face), .42, .55, .3), ("BZ_NAME_A", third(name_420, 0), .5, .6, .3), ("BZ_NAME_B", third(name_420, 1), .5, .6, .3), ("BZ_NAME_C", third(name_420, 2), .5, .6, .3),
    ("BZ_STACK", image(bz_stack), .5, .6, .3), ("BZ_MENU_A", bz_menu_a, .3, .8, .2), ("BZ_MENU_B", bz_menu_b, .3, .8, .2), ("BZ_MENU_C", bz_menu_c, .3, .8, .2),
    ("BZ_BOARD", bz_board, .42, .6, .3), ("BZ_POSTER_A", bz_poster_a, .06, 0, .35), ("BZ_POSTER_B", bz_poster_b, .06, 0, .35), ("BZ_POSTER_C", bz_poster_c, .06, 0, .35),
    ("BZ_NEON", glow(bz_neon), .8, 1, .2), ("BZ_MURAL", bz_mural, 0, 0, .7), ("BZ_BAG", bz_bag, 0, 0, .7), ("BZ_HOURS", bz_hours, .1, 0, .3),
    ("BZ_WINDOW", p(bz_window), .42, .5, .3), ("BZ_KIOSK", bz_kiosk, .3, .9, .2),
    ("PX_FACE", p(px_face), .42, .55, .3), ("PX_NAME_A", third(name_px, 0), .5, .6, .3), ("PX_NAME_B", third(name_px, 1), .5, .6, .3), ("PX_NAME_C", third(name_px, 2), .5, .6, .3),
    ("PX_STACK", image(px_stack), .5, .6, .3), ("PX_MENU_A", px_menu_a, .3, .8, .2), ("PX_MENU_B", px_menu_b, .3, .8, .2), ("PX_MENU_C", px_menu_c, .3, .8, .2),
    ("PX_BOARD", px_board, .42, .6, .3), ("PX_POSTER_A", px_poster_a, .06, 0, .35), ("PX_POSTER_B", px_poster_b, .06, 0, .35), ("PX_POSTER_C", px_poster_c, .06, 0, .35),
    ("PX_NEON", glow(px_neon), .8, 1, .2), ("PX_MURAL", px_mural, 0, 0, .7), ("PX_BAG", px_bag, 0, 0, .7), ("PX_HOURS", px_hours, .1, 0, .3),
    ("PX_WINDOW", p(px_window), .42, .5, .3), ("PX_KIOSK", px_kiosk, .3, .9, .2),
    ("BZ_DEPT_A", rows(["FLOWER", "EDIBLES", "PRE-ROLLS", "VAPES"], NIGHT, SPARK), .2, .4, .4), ("BZ_DEPT_B", rows(["DABS & WAX", "DRINKS", "GEAR", "CHECK IN"], NIGHT, SPARK), .2, .4, .4),
    ("BZ_DEPT_C", rows(["PICKUP", "PAY HERE", "LOUNGE", "MERCH"], NIGHT, SPARK), .2, .4, .4),
    ("PX_DEPT_A", rows(["FLOWER", "EDIBLES", "PRE-ROLLS", "VAPES"], DEEP, CREAM), .2, .4, .4), ("PX_DEPT_B", rows(["DABS & WAX", "DRINKS", "GEAR", "CHECK IN"], DEEP, CREAM), .2, .4, .4),
    ("PX_DEPT_C", rows(["PICKUP", "PAY HERE", "WAITING ROOM", "MERCH"], DEEP, CREAM), .2, .4, .4),
    ("STAFF", rows(["EMPLOYEES ONLY", "VAULT", "GROW ROOM", "RESTROOM"], (236, 234, 226), INK), 0, 0, .4), ("KEEP_OUT", p(badge), 0, 0, .4),
    ("JARS_A", jars(2, BUDS, PAPER), 0, 0, .2), ("JARS_B", jars(3, BUDS[:3], (240, 196, 80)), 0, 0, .2), ("JARS_TOP", buds_top(BUDS), 0, 0, .25), ("BUDS", buds, 0, 0, .9),
    ("LEAVES", leaves, 0, 0, .8), ("COLA", cola, 0, 0, .9), ("DRYING", drying, 0, 0, .95), ("SOIL", soil, 0, 0, 1),
    ("G_FLOWER", gd_flower, 0, 0, .35), ("G_EDIBLE", gd_edible, 0, 0, .35), ("G_PREROLL", gd_preroll, 0, 0, .35), ("G_VAPE", gd_vape, 0, 0, .3),
    ("G_WAX", gd_wax, 0, 0, .3), ("G_DRINK", gd_drink, 0, 0, .25), ("G_GEAR", gd_gear, 0, 0, .4), ("G_FEED", gd_feed, 0, 0, .4),
    ("SHIRTS", shirts, 0, 0, .95), ("TILL", p(till), .2, .9, .2), ("ATM", p(atm), .4, .9, .2), ("LICENSE", p(license_), 0, 0, .3),
    ("SCALE", p(scale_top), 0, 0, .3), ("TRAY", p(tray), 0, 0, .4), ("CARDS", p(cards), 0, 0, .4),
    ("GLOW_PINK", plain((255, 120, 240)), .8, 1, .3), ("GLOW_GREEN", plain((120, 255, 130)), .8, 1, .3), ("GLOW_FIRE", plain((255, 150, 50)), .8, 1, .3),
]


def draw(k):
    name, fn = JOBS[k][:2]
    t = Tex(name, 1.0, 1.0)
    fn(t)
    return mf.small(np.clip(t.c, 0, 1) * 255, SIZE)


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
    Image.fromarray(sheet).save(ROOT / "textures/weed_color.jpg", quality=92, subsampling=0)
    gd = ["class_name WeedSkins", "extends RefCounted", "## Layers of the weed shops' own sheet of prints. Written by tools/make_weed_textures.py: don't edit.", ""]
    gd += [f"const {j[0]} := {k}" for k, j in enumerate(JOBS)]
    gd += [f"const COUNT := {len(JOBS)}", "", "",
           "## A colour that shows this print. An alpha of 1 stands for this sheet; the furniture's own layers",
           "## (Skins) all have less. The quarter keeps the number through the rounding to 8 bits.",
           "static func of(layer: int, bright := 1.0) -> Color:", "\treturn Color((layer + 0.25) / 255.0, bright, 0.0, 1.0)", ""]
    (ROOT / "scripts/weed_skins.gd").write_text("\n".join(gd))
    sh = ["// The weed shops' prints. Written by tools/make_weed_textures.py: don't edit.", "// Glow outdoors, glow indoors, roughness of each layer.",
          "// Their numbers in the shaders start here, far from those of the furniture's own textures.",
          "const int WEED_SHEET = 1000;",
          f"const vec3 WEED[{len(JOBS)}] = {{"]
    sh += ["\t" + ", ".join(f"vec3({j[2]:.2f}, {j[3]:.2f}, {j[4]:.2f})" for j in JOBS[q:q + 6]) + ("," if q + 6 < len(JOBS) else "") for q in range(0, len(JOBS), 6)]
    (ROOT / "shaders/weed_skins.gdshaderinc").write_text("\n".join(sh + ["};"]) + "\n")
    print(len(JOBS), "layers")


if __name__ == "__main__":
    main()
