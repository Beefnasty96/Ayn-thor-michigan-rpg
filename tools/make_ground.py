#!/usr/bin/env python3
"""Draws the game's ground textures: grass, forest floor, fields, sand, rock, mud, asphalt ...

Like make_textures.py, everything is generated (nothing downloaded) and tiles seamlessly. Output:

  game/textures/ground.jpg            6 x 7 grid of 512 px layers, at most 48 pixels per foot (texel.py)
  game/scripts/ground_layers.gd       layer numbers, sizes and lightness for GDScript
  game/shaders/ground_layers.gdshaderinc  layer numbers for the shaders

  python3 tools/make_ground.py [--sheet sheet.jpg] [--only name,name]
"""
import argparse
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

import texel
from make_textures import N, ROOT, Tex, step, voronoi

COLS, ROWS = 6, 7
UP = 2                                       # strokes are drawn at twice the size, then reduced


# ------------------------------------------------------------------ helpers

def base(t, color, light=0.10, size=0.6, hue=0.018):
    """Plain ground: soft patches and fine grain around a colour."""
    a, b, g = t.noise(size, 1.6), t.noise(size * 1.7, 1.8), t.noise(0.03, 0.8)
    t.c = np.array(color)[None, None] * (1 + light * a + light * 0.8 * g)[..., None]
    t.c[..., 0] *= 1 + hue * b
    t.c[..., 2] *= 1 - hue * b
    t.h = a * 0.01 + g * 0.002


def strokes(t, count, length, width, colors, spread=np.pi, way=0.0, bend=0.5, where=None, taper=True, dark=0.55):
    """Blades, needles, twigs: `count` bent strokes. Later ones lie on top and are lighter.
    length, width: (low, high) in meters. where: keep only strokes starting where this is > 0."""
    s = N * UP
    im = Image.fromarray((np.clip(t.c, 0, 1) * 255).astype(np.uint8)).resize((s, s), Image.BILINEAR)
    d = ImageDraw.Draw(im)
    k = s / t.w
    rng = t.rng
    p = rng.random((count, 2)) * s
    if where is not None:
        i = (p / UP).astype(int) % N
        p = p[where[i[:, 1], i[:, 0]] > 0]
        count = len(p)
    ang = way + rng.uniform(-spread, spread, count)
    ln = rng.uniform(*length, count) * k
    wd = np.maximum(rng.uniform(*width, count) * k, 1.0)
    cv = rng.normal(0, bend, count)
    pal = np.array(colors, float)
    col = pal[rng.integers(0, len(pal), count)] * rng.normal(1.0, 0.10, (count, 1))
    col *= np.linspace(dark, 1.12, count)[:, None]
    col = (np.clip(col, 0, 1) * 255).astype(int)
    for q in range(count):
        x, y = p[q]
        a, L, w = ang[q], ln[q], wd[q]
        m = (x + np.cos(a) * L * 0.5, y + np.sin(a) * L * 0.5)
        a2 = a + cv[q]
        e = (m[0] + np.cos(a2) * L * 0.5, m[1] + np.sin(a2) * L * 0.5)
        c = tuple(col[q])
        nx, ny = -np.sin(a) * w / 2, np.cos(a) * w / 2
        lo_x, hi_x = min(x, e[0], m[0]) - w, max(x, e[0], m[0]) + w
        lo_y, hi_y = min(y, e[1], m[1]) - w, max(y, e[1], m[1]) + w
        for ox in ([0, s] if lo_x < 0 else [0, -s] if hi_x > s else [0]):
            for oy in ([0, s] if lo_y < 0 else [0, -s] if hi_y > s else [0]):
                if taper:
                    d.polygon([(x + nx + ox, y + ny + oy), (m[0] + nx * .8 + ox, m[1] + ny * .8 + oy), (e[0] + ox, e[1] + oy),
                               (m[0] - nx * .8 + ox, m[1] - ny * .8 + oy), (x - nx + ox, y - ny + oy)], fill=c)
                else:
                    d.line([(x + ox, y + oy), (m[0] + ox, m[1] + oy), (e[0] + ox, e[1] + oy)], fill=c, width=int(w + 0.5))
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255


def leaves(t, count, size, colors, long=1.6, shadow=0.35, where=None, dark=0.7):
    """Fallen leaves, petals, chips: small ellipses with a midrib and a shadow."""
    s = N * UP
    im = Image.fromarray((np.clip(t.c, 0, 1) * 255).astype(np.uint8)).resize((s, s), Image.BILINEAR)
    d = ImageDraw.Draw(im, "RGBA")
    k = s / t.w
    rng = t.rng
    pal = np.array(colors, float)
    u = np.linspace(0, 2 * np.pi, 9)[:-1]
    for q in range(count):
        x, y = rng.random(2) * s
        if where is not None and where[int(y / UP) % N, int(x / UP) % N] <= 0:
            continue
        r = rng.uniform(*size) * k / 2
        a = rng.uniform(0, 2 * np.pi)
        ex, ey = np.cos(u) * r * long, np.sin(u) * r
        px, py = ex * np.cos(a) - ey * np.sin(a), ex * np.sin(a) + ey * np.cos(a)
        c = pal[rng.integers(len(pal))] * rng.normal(1, 0.10) * (dark + (1.1 - dark) * q / count)
        c = tuple((np.clip(c, 0, 1) * 255).astype(int))
        for ox in ([0, s] if x < r * 2 else [0, -s] if x > s - r * 2 else [0]):
            for oy in ([0, s] if y < r * 2 else [0, -s] if y > s - r * 2 else [0]):
                if shadow:
                    d.polygon(list(zip(px + x + ox + r * 0.25, py + y + oy + r * 0.35)), fill=(0, 0, 0, int(255 * shadow)))
                d.polygon(list(zip(px + x + ox, py + y + oy)), fill=c)
                d.line([(x + ox - np.cos(a) * r * long, y + oy - np.sin(a) * r * long), (x + ox + np.cos(a) * r * long, y + oy + np.sin(a) * r * long)],
                       fill=tuple(int(v * 0.75) for v in c), width=1)
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255


def stones(t, count, colors, gap=0.12, light=0.10, cover=None, dark=(0.16, 0.13, 0.10)):
    """Rounded stones, fitted together, shaded from the light and dark in between."""
    ids, d = voronoi(t, count, relax=1)
    r = np.sqrt(t.w * t.hm / count) / 2
    pal = np.array(colors, float)
    n = count
    col = pal[t.rng.integers(0, len(pal), n)] * t.rng.normal(1, light, (n, 1))
    inside = step(gap * r * 0.6, gap * r * 1.6, d + t.noise(0.03, 1.2) * r * 0.05)
    if cover is not None:
        inside = inside * (t.rng.random(n) < cover)[ids]
    dome = np.sqrt(np.clip(np.minimum(d / r, 1), 0, 1))
    gy, gx = np.gradient(ndimage.gaussian_filter(dome, 1.5, mode="wrap"))
    lit = 1 + np.clip((-gx * 0.6 - gy * 0.8) * -6, -0.35, 0.30)
    c = col[ids] * (0.62 + 0.42 * dome)[..., None] * lit[..., None] * (1 + 0.06 * t.noise(0.02, 0.8))[..., None]
    under = t.c * (1 - 0.35 * step(gap * r * 2.5, 0, d) * (1 if cover is None else 0))[..., None] if cover is not None else np.array(dark) * np.ones_like(t.c)
    t.c = under * (1 - inside[..., None]) + c * inside[..., None]
    return inside


def patches(t, size, lo, hi, beta=1.6):
    return step(lo, hi, t.noise(size, beta))


def mix(t, k, color):
    t.c = t.c * (1 - k[..., None]) + (np.array(color) * np.ones_like(t.c)) * k[..., None]


GREEN = [(0.33, 0.45, 0.17), (0.38, 0.50, 0.20), (0.29, 0.41, 0.15), (0.43, 0.52, 0.24)]
STRAW = [(0.62, 0.56, 0.33), (0.55, 0.50, 0.29), (0.68, 0.61, 0.38)]
LITTER = [(0.45, 0.33, 0.21), (0.52, 0.39, 0.25), (0.37, 0.27, 0.18), (0.57, 0.45, 0.30), (0.46, 0.30, 0.18), (0.44, 0.37, 0.28)]


# ------------------------------------------------------------------ grass

def meadow(t):
    base(t, (0.24, 0.27, 0.12), 0.2)
    strokes(t, 9000, (0.10, 0.26), (0.006, 0.012), GREEN + STRAW[:2] + [(0.47, 0.50, 0.24)], dark=0.45)


def coarse_grass(t):
    """Tussocks of sedge and reed grass."""
    base(t, (0.24, 0.25, 0.12), 0.2)
    ids, d = voronoi(t, 42)
    strokes(t, 9000, (0.14, 0.34), (0.006, 0.013), [(0.40, 0.46, 0.21), (0.46, 0.49, 0.25), (0.34, 0.41, 0.17), (0.56, 0.52, 0.31)], where=d - 0.03, dark=0.45)
    t.shade(-0.25 * step(0.07, 0.0, d))


def lawn(t):
    base(t, (0.23, 0.32, 0.11), 0.12)
    strokes(t, 26000, (0.03, 0.07), (0.004, 0.008), GREEN, dark=0.6)


def lawn_wild(t):
    base(t, (0.23, 0.31, 0.11), 0.15)
    strokes(t, 20000, (0.03, 0.09), (0.004, 0.009), GREEN + [(0.48, 0.52, 0.25)], dark=0.55)
    clover = t.noise(0.5, 1.6) - 0.7
    leaves(t, 5000, (0.014, 0.024), [(0.30, 0.46, 0.20), (0.35, 0.52, 0.23)], 1.1, 0.25, clover)
    leaves(t, 60, (0.022, 0.034), [(0.92, 0.78, 0.16), (0.90, 0.88, 0.80)], 1.0, 0.3)


def turf(t):
    base(t, (0.27, 0.40, 0.14), 0.05)
    strokes(t, 42000, (0.03, 0.06), (0.007, 0.012), [(0.33, 0.49, 0.18), (0.36, 0.53, 0.20), (0.31, 0.46, 0.17)], 0.5, np.pi / 2, dark=0.75)
    t.shade(0.055 * np.sign(np.sin(2 * np.pi * X4(t, 2.0))))


def X4(t, period):
    return t.x / period


def flowers(t):
    meadow(t)
    leaves(t, 260, (0.02, 0.04), [(0.93, 0.92, 0.86), (0.90, 0.74, 0.18), (0.62, 0.45, 0.72), (0.88, 0.86, 0.80), (0.80, 0.50, 0.20)], 1.1, 0.3, t.noise(0.8, 1.6) + 0.4)


def dry_grass(t):
    base(t, (0.42, 0.35, 0.23), 0.14)
    strokes(t, 7500, (0.08, 0.24), (0.005, 0.010), STRAW + [(0.47, 0.44, 0.24), (0.42, 0.45, 0.22)], dark=0.5, where=t.noise(0.35, 1.2) + 0.7)


def yard(t):
    base(t, (0.36, 0.30, 0.20), 0.14, 0.9)
    bare = t.noise(1.1, 1.7)
    strokes(t, 34000, (0.04, 0.10), (0.006, 0.011), GREEN + STRAW[:1], where=bare + 0.75, dark=0.6)
    leaves(t, 500, (0.02, 0.05), LITTER, 1.4, 0.3)


# ------------------------------------------------------------------ woods

def leaf_litter(t):
    base(t, (0.22, 0.16, 0.10), 0.2)
    leaves(t, 6500, (0.035, 0.075), LITTER, 1.5, 0.45, dark=0.55)
    strokes(t, 45, (0.10, 0.5), (0.006, 0.016), [(0.33, 0.26, 0.19), (0.42, 0.36, 0.29)], bend=0.25, taper=False, dark=0.8)
    strokes(t, 700, (0.04, 0.12), (0.005, 0.010), GREEN, where=t.noise(0.4, 1.4) - 1.3)


def needles(t):
    base(t, (0.27, 0.18, 0.11), 0.18)
    strokes(t, 20000, (0.05, 0.10), (0.002, 0.004), [(0.50, 0.34, 0.20), (0.44, 0.28, 0.16), (0.56, 0.41, 0.26), (0.38, 0.25, 0.15)], bend=0.2, dark=0.55)
    moss = t.noise(0.6, 1.5)
    strokes(t, 5000, (0.012, 0.03), (0.006, 0.012), [(0.32, 0.42, 0.16), (0.27, 0.37, 0.14)], where=moss - 1.1)
    strokes(t, 60, (0.08, 0.45), (0.005, 0.014), [(0.36, 0.29, 0.22), (0.30, 0.24, 0.18)], bend=0.25, taper=False, dark=0.8)
    leaves(t, 45, (0.035, 0.05), [(0.36, 0.24, 0.15)], 1.7, 0.45)      # cones


def yellow_leaves(t):
    leaf_litter(t)
    leaves(t, 1100, (0.03, 0.06), [(0.72, 0.58, 0.22), (0.66, 0.50, 0.20), (0.62, 0.36, 0.16), (0.58, 0.55, 0.26)], 1.3, 0.4)


def ferns(t):
    leaf_litter(t)
    s = N * UP
    im = Image.fromarray((np.clip(t.c, 0, 1) * 255).astype(np.uint8)).resize((s, s), Image.BILINEAR)
    d = ImageDraw.Draw(im)
    k = s / t.w
    for q in range(46):
        x, y = t.rng.random(2) * s
        for f in range(t.rng.integers(5, 9)):                         # fronds of one plant
            a = f * 2 * np.pi / 7 + t.rng.normal(0, 0.25)
            L = t.rng.uniform(0.18, 0.36) * k
            g = np.array([(0.30, 0.44, 0.16), (0.36, 0.50, 0.20), (0.27, 0.39, 0.15)][t.rng.integers(3)]) * t.rng.normal(0.95 + 0.004 * q, 0.06)
            c = tuple((np.clip(g, 0, 1) * 255).astype(int))
            for v in np.linspace(0.08, 1, 15):
                bx, by = x + np.cos(a) * L * v, y + np.sin(a) * L * v
                w = L * 0.24 * np.sin(np.pi * min(v * 0.85 + 0.15, 1))
                for side in (-1, 1):
                    b = a + side * 1.15
                    pts = [(bx, by), (bx + np.cos(b) * w * .5 + np.cos(a) * w * .16, by + np.sin(b) * w * .5 + np.sin(a) * w * .16), (bx + np.cos(b) * w, by + np.sin(b) * w)]
                    for ox in (0, s, -s):
                        for oy in (0, s, -s):
                            if -L < bx + ox < s + L and -L < by + oy < s + L:
                                d.line([(px + ox, py + oy) for px, py in pts], fill=c, width=max(2, int(0.011 * k)))
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255


def scrub(t):
    dry_grass(t)
    leaves(t, 6000, (0.015, 0.035), [(0.33, 0.40, 0.18), (0.28, 0.35, 0.16), (0.40, 0.42, 0.22), (0.45, 0.33, 0.20)], 1.5, 0.4, t.noise(0.6, 1.5) - 0.1, dark=0.55)


def heath(t):
    """The jack pine barrens: sand, pale lichen, bearberry and wiry grass."""
    base(t, (0.55, 0.47, 0.33), 0.10, 0.7)
    leaves(t, 7000, (0.012, 0.03), [(0.62, 0.65, 0.55), (0.55, 0.59, 0.48), (0.68, 0.69, 0.60)], 1.1, 0.35, t.noise(0.4, 1.4) - 0.3, dark=0.65)
    leaves(t, 7000, (0.014, 0.026), [(0.26, 0.34, 0.15), (0.33, 0.38, 0.18), (0.42, 0.28, 0.17)], 1.5, 0.4, t.noise(0.5, 1.4) - 0.4, dark=0.6)
    strokes(t, 3000, (0.08, 0.2), (0.004, 0.008), STRAW + GREEN[:1], where=t.noise(0.4, 1.3) - 0.3)


def moss(t):
    base(t, (0.22, 0.29, 0.11), 0.22, 0.4)
    ids, d = voronoi(t, 130)
    t.shade(0.35 * step(0, 0.07, d) - 0.18)
    strokes(t, 26000, (0.010, 0.025), (0.005, 0.009), [(0.36, 0.47, 0.17), (0.42, 0.52, 0.20), (0.30, 0.41, 0.15), (0.48, 0.42, 0.20)], dark=0.6)
    leaves(t, 180, (0.02, 0.05), LITTER, 1.5, 0.35)


def marsh(t):
    base(t, (0.20, 0.17, 0.11), 0.2, 0.5)
    pool = patches(t, 0.8, 0.7, 1.0)
    mix(t, pool, (0.10, 0.12, 0.10))
    strokes(t, 6500, (0.12, 0.34), (0.006, 0.013), [(0.34, 0.43, 0.18), (0.43, 0.47, 0.22), (0.55, 0.50, 0.29), (0.30, 0.38, 0.16)], where=0.9 - t.noise(0.5, 1.4) - pool * 9, dark=0.45)


# ------------------------------------------------------------------ bare ground

def sand(t):
    base(t, (0.76, 0.69, 0.55), 0.03, 1.2, 0.008)
    r = np.sin(2 * np.pi * (t.y / 0.143 * (t.hm / 0.143).__round__() * 0.143 / t.hm) + 1.6 * t.noise(1.4, 2.0))
    t.shade(0.055 * r + 0.03 * t.noise(0.012, 0.5))
    leaves(t, 260, (0.008, 0.022), [(0.55, 0.50, 0.44), (0.68, 0.60, 0.50), (0.42, 0.40, 0.38), (0.80, 0.76, 0.70)], 1.2, 0.35)
    strokes(t, 14, (0.06, 0.3), (0.005, 0.012), [(0.55, 0.48, 0.38)], bend=0.3, taper=False, dark=0.9)


def dune(t):
    sand(t)
    strokes(t, 1500, (0.12, 0.36), (0.004, 0.008), [(0.52, 0.55, 0.32), (0.62, 0.60, 0.38), (0.45, 0.50, 0.28)], where=t.noise(0.9, 1.6) - 0.9, dark=0.7)


PEBBLES = [(0.52, 0.50, 0.47), (0.62, 0.57, 0.50), (0.42, 0.41, 0.41), (0.55, 0.43, 0.36), (0.70, 0.67, 0.61), (0.47, 0.42, 0.34), (0.36, 0.37, 0.39)]


def shingle(t):
    stones(t, 900, PEBBLES, 0.10, 0.14)


def riverbed(t):
    base(t, (0.40, 0.34, 0.24), 0.12, 0.7)
    stones(t, 260, [(np.array(c) * (0.80, 0.80, 0.70)) for c in PEBBLES], 0.10, 0.14, cover=0.62)
    mix(t, patches(t, 0.8, 0.4, 1.8) * 0.45, (0.24, 0.27, 0.14))


def rock(t):
    base(t, (0.47, 0.45, 0.42), 0.09, 1.6, 0.012)
    t.shade(0.10 * t.noise(1.2, 1.8, 0.25, 1.6))                       # beds
    for count, w, k in ((26, 0.016, 0.62), (90, 0.007, 0.35)):
        _, d = voronoi(t, count, 0.5, 0)
        t.shade(-k * step(w, w * 0.25, d + t.noise(0.2, 1.5) * w * 0.5))
    mix(t, patches(t, 0.35, 1.2, 2.2) * 0.55, (0.55, 0.56, 0.44))      # lichen
    mix(t, patches(t, 0.5, 1.3, 2.4) * 0.6, (0.28, 0.33, 0.16))        # moss


def dirt(t):
    base(t, (0.43, 0.34, 0.24), 0.10, 0.9)
    t.shade(0.06 * t.noise(0.015, 0.6))
    leaves(t, 900, (0.006, 0.022), PEBBLES, 1.25, 0.35)
    strokes(t, 700, (0.03, 0.09), (0.004, 0.008), GREEN + STRAW, where=t.noise(0.5, 1.4) - 1.2)


def gravel(t):
    base(t, (0.46, 0.42, 0.36), 0.10, 0.6)
    stones(t, 3600, [(0.58, 0.55, 0.50), (0.50, 0.47, 0.43), (0.66, 0.62, 0.56), (0.44, 0.42, 0.40), (0.60, 0.53, 0.44)], 0.12, 0.14, cover=0.88)
    t.shade(0.07 * t.noise(0.7, 1.6))


def mud(t):
    base(t, (0.27, 0.21, 0.14), 0.13, 0.6)
    h = t.noise(0.18, 1.7)
    gy, gx = np.gradient(ndimage.gaussian_filter(h, 2, mode="wrap"))
    t.shade(np.clip((gx + gy) * 1.8, -0.25, 0.25))
    leaves(t, 320, (0.008, 0.04), [(0.42, 0.38, 0.32), (0.34, 0.31, 0.27), (0.50, 0.45, 0.38)], 1.25, 0.4)
    strokes(t, 700, (0.06, 0.16), (0.005, 0.010), [(0.34, 0.42, 0.18), (0.45, 0.42, 0.24)], where=t.noise(0.5, 1.4) - 1.0)
    strokes(t, 14, (0.1, 0.4), (0.007, 0.016), [(0.38, 0.32, 0.25)], bend=0.25, taper=False)


def chips(t):
    base(t, (0.32, 0.22, 0.13), 0.2)
    leaves(t, 5200, (0.018, 0.034), [(0.62, 0.45, 0.28), (0.54, 0.37, 0.22), (0.70, 0.54, 0.36), (0.47, 0.32, 0.19)], 2.3, 0.45, dark=0.55)


# ------------------------------------------------------------------ fields: rows run up and down

def rows_of(t, period):
    """Distance from the middle of the nearest row, in periods (0 .. 0.5)."""
    n = round(t.w / period)
    return np.abs((X * n) % 1.0 - 0.5), n


X = (np.arange(N) + 0.5)[None, :] / N * np.ones((N, 1))


def soil(t, period, depth=0.16):
    base(t, (0.36, 0.27, 0.18), 0.12, 0.8)
    d, _ = rows_of(t, period)
    t.shade(depth * np.cos(2 * np.pi * d) + 0.10 * t.noise(0.04, 1.0))
    leaves(t, 1500, (0.012, 0.05), [(0.42, 0.32, 0.22), (0.32, 0.24, 0.16), (0.47, 0.37, 0.26)], 1.2, 0.35)


def tilled(t):
    soil(t, 0.5, 0.22)
    strokes(t, 500, (0.03, 0.12), (0.004, 0.008), STRAW)


def corn(t):
    soil(t, 0.8, 0.10)
    d, n = rows_of(t, 0.8)
    on = 0.19 - d + 0.05 * t.noise(0.2, 1.0)
    strokes(t, 60000, (0.16, 0.40), (0.018, 0.034), [(0.30, 0.44, 0.15), (0.36, 0.51, 0.19), (0.25, 0.38, 0.13), (0.42, 0.55, 0.22)], where=on, bend=0.4, dark=0.4)


def soy(t):
    soil(t, 0.5, 0.10)
    d, n = rows_of(t, 0.5)
    leaves(t, 26000, (0.035, 0.06), [(0.31, 0.45, 0.16), (0.37, 0.51, 0.20), (0.27, 0.39, 0.14)], 1.25, 0.4, 0.39 - d + 0.06 * t.noise(0.2, 1.0), dark=0.45)


def stubble(t):
    base(t, (0.50, 0.41, 0.26), 0.12, 0.8)
    d, n = rows_of(t, 0.25)
    strokes(t, 9000, (0.06, 0.18), (0.004, 0.009), STRAW + [(0.74, 0.66, 0.42)], dark=0.6)
    strokes(t, 14000, (0.02, 0.05), (0.006, 0.010), [(0.72, 0.64, 0.41), (0.62, 0.53, 0.32)], where=0.12 - d, dark=0.6)


def wheat(t):
    base(t, (0.52, 0.42, 0.22), 0.12)
    strokes(t, 30000, (0.08, 0.2), (0.006, 0.012), [(0.78, 0.66, 0.36), (0.70, 0.58, 0.30), (0.84, 0.73, 0.44), (0.62, 0.52, 0.28)], 0.9, np.pi / 2, dark=0.5)
    d, _ = rows_of(t, 0.2)
    t.shade(-0.16 * step(0.35, 0.5, d))


def hay(t):
    base(t, (0.27, 0.32, 0.13), 0.12)
    strokes(t, 24000, (0.05, 0.13), (0.006, 0.012), GREEN + [(0.50, 0.52, 0.26)], 0.7, np.pi / 2, dark=0.55)
    d, _ = rows_of(t, 4.0)
    strokes(t, 7000, (0.08, 0.2), (0.005, 0.010), STRAW, 0.6, np.pi / 2, where=0.14 - d + 0.05 * t.noise(0.4, 1.2), dark=0.7)


def alfalfa(t):
    """Knee-high alfalfa in bloom, sown close."""
    base(t, (0.17, 0.25, 0.10), 0.14)
    leaves(t, 30000, (0.018, 0.034), [(0.25, 0.42, 0.17), (0.31, 0.48, 0.20), (0.21, 0.36, 0.15), (0.37, 0.52, 0.25)], 1.7, 0.35, dark=0.45)
    leaves(t, 1500, (0.016, 0.030), [(0.50, 0.38, 0.68), (0.42, 0.32, 0.62), (0.60, 0.50, 0.74)], 1.2, 0.2, t.noise(0.7, 1.5) + 0.1)
    d, _ = rows_of(t, 0.2)
    t.shade(-0.07 * step(0.3, 0.5, d))


def pasture(t):
    """Grass bitten short, with the tufts that the animals leave round their droppings."""
    base(t, (0.27, 0.31, 0.13), 0.14, 0.7)
    strokes(t, 22000, (0.03, 0.07), (0.005, 0.009), GREEN + [(0.50, 0.52, 0.27)], dark=0.55)
    ids, d = voronoi(t, 26, 0.6, 0)
    tuft = d - 0.17 + 0.04 * t.noise(0.2, 1.2)
    strokes(t, 9000, (0.10, 0.20), (0.006, 0.011), [(0.27, 0.40, 0.15), (0.32, 0.45, 0.18), (0.23, 0.35, 0.13)], where=tuft, dark=0.5)
    leaves(t, 240, (0.014, 0.024), [(0.92, 0.80, 0.20), (0.90, 0.90, 0.84)], 1.0, 0.3, t.noise(0.8, 1.6) - 0.3)


def beans(t):
    """Dry beans: lighter than soybeans, turning yellow in places, with soil between the rows."""
    soil(t, 0.8, 0.12)
    d, _ = rows_of(t, 0.8)
    leaves(t, 26000, (0.030, 0.052), [(0.42, 0.52, 0.20), (0.48, 0.57, 0.24), (0.36, 0.46, 0.18), (0.62, 0.60, 0.26)], 1.3, 0.4, 0.37 - d + 0.06 * t.noise(0.2, 1.0), dark=0.45)


def beets(t):
    """Sugar beets: rosettes of long glossy leaves that nearly close the rows."""
    soil(t, 4 / 7, 0.10)
    d, n = rows_of(t, 4 / 7)
    s = N * UP
    im = Image.fromarray((np.clip(t.c, 0, 1) * 255).astype(np.uint8)).resize((s, s), Image.BILINEAR)
    dr = ImageDraw.Draw(im)
    k = s / t.w
    col = np.array([(0.17, 0.33, 0.12), (0.21, 0.39, 0.14), (0.26, 0.44, 0.17), (0.14, 0.28, 0.10)])
    for row in range(n):
        for q in range(20):
            x = (row + 0.5) / n * s + t.rng.normal(0, 0.012) * k
            y = (q + t.rng.uniform(-0.15, 0.15)) / 20 * s
            for f in range(11):
                a = f * 2.4 + t.rng.normal(0, 0.2)
                L, w = t.rng.uniform(0.22, 0.32) * k * (1 - 0.035 * f), 0.058 * k
                c = np.clip(col[t.rng.integers(4)] * (0.62 + 0.055 * f) * t.rng.normal(1, 0.07), 0, 1)
                ax, ay = np.cos(a), np.sin(a)
                leaf = [(x, y)] + [(x + ax * L * v - ay * w * b, y + ay * L * v + ax * w * b)
                                   for v, b in ((0.45, 0.55), (0.75, 0.8), (1.0, 0.25), (1.0, -0.25), (0.75, -0.8), (0.45, -0.55))]
                rib = [(x, y), (x + ax * L * 0.9, y + ay * L * 0.9)]
                for ox in (0, s, -s):
                    for oy in (0, s, -s):
                        if -L < x + ox < s + L and -L < y + oy < s + L:
                            dr.polygon([(px + ox, py + oy) for px, py in leaf], fill=tuple((c * 255).astype(int)))
                            dr.line([(px + ox, py + oy) for px, py in rib], fill=tuple((np.clip(c * 1.35 + 0.05, 0, 1) * 255).astype(int)), width=3)
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255


def potatoes(t):
    """Bushy plants on ridges, in flower."""
    soil(t, 1.0, 0.20)
    d, _ = rows_of(t, 1.0)
    on = 0.37 - d + 0.08 * t.noise(0.25, 1.0)
    leaves(t, 26000, (0.030, 0.055), [(0.24, 0.37, 0.15), (0.29, 0.43, 0.18), (0.20, 0.32, 0.13), (0.34, 0.47, 0.22)], 1.5, 0.4, on, dark=0.45)
    leaves(t, 700, (0.022, 0.034), [(0.92, 0.91, 0.90), (0.80, 0.72, 0.90)], 1.0, 0.3, on - 0.12)


def vines(t):
    """Cucumbers, squash and pumpkins: broad leaves on vines that creep over the soil."""
    soil(t, 2.0, 0.05)
    d, _ = rows_of(t, 2.0)
    on = 0.42 - d + 0.10 * t.noise(0.5, 1.2)
    strokes(t, 500, (0.3, 0.8), (0.010, 0.016), [(0.36, 0.44, 0.20), (0.42, 0.48, 0.25)], where=on + 0.06, bend=0.5, taper=False, dark=0.7)
    leaves(t, 5200, (0.09, 0.17), [(0.27, 0.42, 0.16), (0.32, 0.48, 0.19), (0.23, 0.36, 0.14), (0.38, 0.52, 0.24)], 1.05, 0.45, on, dark=0.45)
    leaves(t, 90, (0.05, 0.08), [(0.94, 0.72, 0.16), (0.96, 0.80, 0.26)], 1.1, 0.3, on)


def oats(t):
    """Grain that is still turning: pale green and straw."""
    base(t, (0.40, 0.40, 0.21), 0.12)
    strokes(t, 30000, (0.08, 0.2), (0.006, 0.012), [(0.66, 0.65, 0.38), (0.58, 0.61, 0.33), (0.74, 0.70, 0.45), (0.50, 0.56, 0.29)], 0.9, np.pi / 2, dark=0.5)
    d, _ = rows_of(t, 0.2)
    t.shade(-0.14 * step(0.35, 0.5, d))


def alley(t, period, bed, mulch):
    """Mown grass with a strip under each row where nothing else may grow."""
    base(t, (0.23, 0.31, 0.11), 0.14)
    strokes(t, 30000, (0.03, 0.08), (0.006, 0.011), GREEN + [(0.48, 0.52, 0.25)], dark=0.55)
    d, _ = rows_of(t, period)
    d = d * period + 0.12 * t.noise(0.5, 1.4)
    t.shade(-0.10 * step(0.22, 0.10, np.abs(d - 0.27 * period)))        # where the tractor runs
    m = step(bed + 0.07, bed - 0.07, d)
    keep = t.c.copy()
    base(t, mulch, 0.13, 0.6)
    leaves(t, 5000, (0.015, 0.045), [tuple(np.array(mulch) * q) for q in (1.25, 0.8, 1.5, 1.05)], 1.9, 0.4, dark=0.6)
    strokes(t, 900, (0.04, 0.12), (0.005, 0.010), GREEN, where=t.noise(0.4, 1.4) - 1.0)
    t.c = keep * (1 - m[..., None]) + t.c * m[..., None]


def berries(t):
    alley(t, 4.0, 0.62, (0.34, 0.24, 0.15))


def orchard(t):
    alley(t, 8.0, 0.95, (0.37, 0.31, 0.20))
    leaves(t, 260, (0.05, 0.08), [(0.56, 0.24, 0.14), (0.62, 0.50, 0.20)], 1.0, 0.4, 0.17 - rows_of(t, 8.0)[0])


# ------------------------------------------------------------------ paved

def asphalt(t):
    base(t, (0.33, 0.33, 0.33), 0.035, 1.6, 0.004)
    t.shade(0.13 * t.noise(0.014, 0.4))
    for q in range(2):
        f = t.noise(2.2, 1.9)                     # cracks wander along the zero line of a noise
        slope = np.hypot(np.roll(f, 1, 0) - f, np.roll(f, 1, 1) - f) + 1e-4
        crack = step(1.6, 0.5, np.abs(f) / slope) * step(0.1, 0.5, t.noise(1.5, 1.8) - 0.2)
        t.shade(-0.24 * crack)
    mix(t, patches(t, 0.6, 1.7, 2.3) * 0.35, (0.17, 0.17, 0.17))       # oil stains


def paving(t):
    base(t, (0.50, 0.495, 0.475), 0.05, 1.8, 0.012)
    u, v = (t.x / 1.25) % 1, (t.y / 1.25) % 1
    d = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) * 1.25
    slab = (t.x // 1.25).astype(int) + 4 * (t.y // 1.25).astype(int)
    t.tone(slab, 0.035)
    t.shade(0.05 * t.noise(0.015, 0.5) - 0.45 * step(0.010, 0.004, d))
    mix(t, patches(t, 0.5, 1.6, 2.4) * 0.3, (0.40, 0.38, 0.35))


# name, function, meters covered (1000 is a multiple of 5 times it, so tiles of the map meet
# without a seam)
LAYERS = [
    ("MEADOW", meadow, 2.5), ("COARSE_GRASS", coarse_grass, 2.5), ("LAWN", lawn, 2), ("LAWN_WILD", lawn_wild, 2.5), ("TURF", turf, 4),
    ("FLOWERS", flowers, 2.5), ("DRY_GRASS", dry_grass, 2.5), ("YARD", yard, 4), ("LEAVES", leaf_litter, 2.5), ("YELLOW_LEAVES", yellow_leaves, 2.5),
    ("NEEDLES", needles, 2.5), ("FERNS", ferns, 2.5), ("SCRUB", scrub, 2.5), ("HEATH", heath, 2.5), ("MOSS", moss, 2), ("MARSH", marsh, 2.5),
    ("SAND", sand, 2.5), ("DUNE", dune, 4), ("SHINGLE", shingle, 2), ("RIVERBED", riverbed, 2.5), ("ROCK", rock, 5), ("DIRT", dirt, 2.5),
    ("GRAVEL", gravel, 2), ("MUD", mud, 2.5), ("CHIPS", chips, 1.25), ("TILLED", tilled, 4), ("CORN", corn, 4), ("SOY", soy, 4),
    ("WHEAT", wheat, 4), ("STUBBLE", stubble, 4), ("HAY", hay, 8), ("ASPHALT", asphalt, 5), ("PAVING", paving, 5),
    ("ALFALFA", alfalfa, 4), ("PASTURE", pasture, 4), ("BEANS", beans, 4), ("BEETS", beets, 4), ("POTATOES", potatoes, 4), ("VINES", vines, 4),
    ("OATS", oats, 4), ("BERRIES", berries, 4), ("ORCHARD", orchard, 8),
]
ROWS_RUN = {"TURF", "PAVING"}                # patterns with a direction
# Fields: their rows follow the survey (GroundPaint), which leans a little against the map's grid. Their repeats divide 8 m.
FIELD_ROWS = {"TILLED", "CORN", "SOY", "WHEAT", "STUBBLE", "HAY", "ALFALFA", "BEANS", "BEETS", "POTATOES", "VINES", "OATS", "BERRIES", "ORCHARD"}


def draw(job):
    name, fn, size = job
    t = Tex("ground " + name, size, size)
    fn(t)
    p = pixels(size)
    a = np.pad(texel.reduce((np.clip(t.c, 0.01, 1) * 255 + 0.5).astype(np.uint8), p, p), ((4, 4), (4, 4), (0, 0)), mode="wrap")
    return np.asarray(Image.fromarray(a).filter(ImageFilter.UnsharpMask(1.0, 60, 0)))[4:-4, 4:-4]


def pixels(size):
    """Pixels of one repeat. Not in round steps as elsewhere: here the length has to be just so, for the map's tiles to meet."""
    return min(int(size * texel.PER_METER), N)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", type=Path, help="also save a labelled overview")
    ap.add_argument("--only", help="draw just these layers, for the sheet (nothing else is written)")
    a = ap.parse_args()
    only = a.only.split(",") if a.only else None
    todo = [j for j in LAYERS if not only or j[0] in only]
    with ProcessPoolExecutor(4) as ex:
        out = dict(zip([j[0] for j in todo], ex.map(draw, todo)))
    if a.sheet:
        s, cols = 384, min(COLS, len(todo))
        im = Image.new("RGB", (cols * s, -(-len(todo) // cols) * (s + 14)), "white")
        d = ImageDraw.Draw(im)
        for k, j in enumerate(todo):
            im.paste(Image.fromarray(out[j[0]]).resize((s, s), Image.LANCZOS), (k % cols * s, k // cols * (s + 14)))
            d.text((k % cols * s + 2, k // cols * (s + 14) + s), f"{j[0]}  {j[2]} m", fill="black")
        im.save(a.sheet, quality=88)
    if only:
        return
    assert len(LAYERS) <= COLS * ROWS
    sheet = np.zeros((ROWS * N, COLS * N, 3), np.uint8)
    for k, j in enumerate(LAYERS):
        y, x = divmod(k, COLS)
        sheet[y * N:(y + 1) * N, x * N:(x + 1) * N] = texel.fill(out[j[0]], N)
    # JPEG: its 8 px blocks keep neighbouring layers from bleeding into each other.
    Image.fromarray(sheet).save(ROOT / "textures/ground.jpg", quality=90, subsampling=0)
    gd = ["class_name GroundLayers", "extends RefCounted", "## Layers of the ground textures. Written by tools/make_ground.py: don't edit.", ""]
    gd += [f"const {j[0]} := {k}" for k, j in enumerate(LAYERS)]
    gd += ["", "## Per layer: meters after which it repeats, mean lightness, 1 if its pattern has a direction, 2 if these are the rows of a field, the share of the layer that a repeat takes.", "const INFO := ["]
    gd += [f"\t[{j[2]}, {(out[j[0]] / 255.0 @ [0.3, 0.59, 0.11]).mean():.3f}, {2 if j[0] in FIELD_ROWS else int(j[0] in ROWS_RUN)}, {pixels(j[2]) / N:.6f}]," for j in LAYERS] + ["]"]
    (ROOT / "scripts/ground_layers.gd").write_text("\n".join(gd) + "\n")
    sh = ["// Ground textures. Written by tools/make_ground.py: don't edit."]
    sh += [f"const int G_{j[0]} = {k};" for k, j in enumerate(LAYERS)]
    sh += ["// Meters after which each repeats, and the share of its layer that this takes (ground_tex.gdshaderinc)."]
    sh += [f"const vec2 M_{j[0]} = vec2({float(j[2])}, {pixels(j[2]) / N:.6f});" for j in LAYERS]
    (ROOT / "shaders/ground_layers.gdshaderinc").write_text("\n".join(sh) + "\n")
    print(len(LAYERS), "layers")


if __name__ == "__main__":
    main()
