#!/usr/bin/env python3
"""Draws the game's surface textures: walls, roofs, floors, wallpapers, ceilings, furniture.

Everything is generated here (no downloaded images), so there is nothing to license.
Every texture tiles seamlessly and covers a known size in meters. Output:

  game/textures/surfaces_color.webp   a 12 x 18 grid of 224 px layers (texel.py) in a few flat colours each (lowpoly.py);
                                      alpha = how much the tint applies (mortar, for example, keeps
                                      its own colour whatever the colour of the brick)
  game/scripts/surfaces.gd            layer numbers for GDScript
  game/shaders/surfaces.gdshaderinc   sizes and roughness for the shaders

Tinted areas are drawn around mid grey: the game shows colour * tint * 2.

  python3 tools/make_textures.py [--sheet sheet.jpg] [--only name,name]
"""
import argparse
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

import lowpoly
import texel

N = 512                                        # drawn at this size, then reduced
LAYER = 224                                    # pixels of a layer in the sheet: 2.84 m
GRID, ROWS = 12, 18
ROOT = Path(__file__).resolve().parent.parent / "game"
Y, X = (np.mgrid[0:N, 0:N] + 0.5) / N          # v runs down the image, 0..1


# ------------------------------------------------------------------ helpers

class Tex:
    """One layer being drawn: c = colour, h = height in meters, m = tint mask."""

    def __init__(self, name, w, h):
        self.w, self.hm = w, h                  # meters covered
        self.rng = np.random.default_rng(zlib.crc32(name.encode()))
        self.x, self.y = X * w, Y * h           # meters
        self.c = np.full((N, N, 3), 0.5)
        self.h = np.zeros((N, N))
        self.m = np.ones((N, N))

    def noise(self, size, beta=1.6, ax=1.0, ay=1.0):
        """Seamless noise, mean 0 and deviation 1. `size`: largest blobs in meters;
        ax, ay stretch it."""
        fx = np.fft.fftfreq(N, 1 / N)[None, :] / self.w * ax
        fy = np.fft.fftfreq(N, 1 / N)[:, None] / self.hm * ay
        f = np.hypot(fx, fy)
        f0 = 1.0 / size
        amp = np.where(f > 0, (f0 / np.maximum(f, 1e-9)) ** beta, 0) * (f >= f0 * 0.7)
        s = np.fft.fft2(self.rng.standard_normal((N, N))) * amp
        n = np.fft.ifft2(s).real
        return (n - n.mean()) / (n.std() + 1e-9)

    def shade(self, k):
        self.c *= (1 + k)[..., None] if np.ndim(k) == 2 else 1 + k

    def tone(self, ids, light, hue=0.0):
        """Give every element (brick, plank, tile) its own lightness and slight hue."""
        n = int(ids.max()) + 1
        self.shade((self.rng.normal(0, light, n))[ids])
        if hue:
            t = self.rng.normal(0, hue, n)[ids]
            self.c[..., 0] *= 1 + t
            self.c[..., 2] *= 1 - t

    def paint(self, mask, color, tinted=0.0):
        k = np.clip(mask, 0, 1)[..., None]
        self.c = self.c * (1 - k) + np.array(color, float) * k
        self.m = self.m * (1 - k[..., 0]) + tinted * k[..., 0]


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def courses(t, rows, row_h, widths, shift):
    """Masonry-like layout. widths(r) -> widths of one repeat of row r in meters (scaled to
    fit), shift(r) -> offset. Returns ids, distance to the element's edge (m), local u and v."""
    ids = np.zeros((N, N), int)
    dist = np.zeros((N, N))
    lu, lv = np.zeros((N, N)), np.zeros((N, N))
    rh = np.array(row_h, float) if np.ndim(row_h) else np.full(rows, float(row_h))
    rh *= t.hm / rh.sum()
    tops = np.concatenate([[0], np.cumsum(rh)])
    r = np.clip(np.searchsorted(tops, t.y, side="right") - 1, 0, rows - 1)
    base = 0
    for q in range(rows):
        sel = r == q
        ws = np.array(widths(q), float)
        ws *= t.w / ws.sum()
        e = np.concatenate([[0], np.cumsum(ws)])
        x = (t.x[sel] + shift(q)) % t.w
        k = np.clip(np.searchsorted(e, x, side="right") - 1, 0, len(ws) - 1)
        ids[sel] = base + k
        base += len(ws)
        dx = np.minimum(x - e[k], e[k + 1] - x)
        yy = t.y[sel] - tops[q]
        dy = np.minimum(yy, rh[q] - yy)
        dist[sel] = np.minimum(dx, dy)
        lu[sel] = x - e[k]
        lv[sel] = yy
    return ids, dist, lu, lv


def even(t, size):
    n = max(1, round(t.w / size))
    return lambda q: [1] * n


def voronoi(t, count, ax=1.0, relax=2):
    """Seamless cells. Returns ids, distance to the nearest border (m, roughly)."""
    size = np.array([t.w, t.hm])
    p = t.rng.random((count, 2)) * size
    q = np.column_stack([t.x.ravel(), t.y.ravel()])
    off = np.array([[i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)]) * size
    k = np.array([1.0, ax])
    for it in range(relax + 1):
        tree = cKDTree(((p[None] + off[:, None]).reshape(-1, 2)) * k)
        d, i = tree.query(q * k, k=2)
        if it < relax:
            own = i[:, 0]
            pts = (p[None] + off[:, None]).reshape(-1, 2)[own]
            delta = q - pts
            c = own % count
            nn = np.maximum(np.bincount(c, minlength=count), 1)
            p = (p + np.column_stack([np.bincount(c, delta[:, 0], count) / nn, np.bincount(c, delta[:, 1], count) / nn])) % size
    return (i[:, 0] % count).reshape(N, N), ((d[:, 1] - d[:, 0]) / 2).reshape(N, N)


def wood_grain(t, ids=None, along="x", strength=0.10, knots=0):
    """Fine grain running along x or y; with ids every board gets a different piece of it."""
    a, b = (0.03, 1.0) if along == "x" else (1.0, 0.03)
    g = t.noise(0.05, 1.0, a * 1.2, b) * 0.6 + t.noise(0.012, 0.8, a, b) * 0.4
    rings = t.noise(0.25, 2.2, a * 4, b)
    if ids is not None:
        n = ids.max() + 1
        sx, sy = t.rng.integers(0, N, n)[ids], t.rng.integers(0, N, n)[ids]
        yy, xx = np.mgrid[0:N, 0:N]
        g, rings = g[(yy + sy) % N, (xx + sx) % N], rings[(yy + sy) % N, (xx + sx) % N]
    g = g + 0.8 * np.sin(rings * 7)
    if knots:
        for _ in range(knots):
            cx, cy = t.rng.random() * t.w, t.rng.random() * t.hm
            dx = (t.x - cx + t.w / 2) % t.w - t.w / 2
            dy = (t.y - cy + t.hm / 2) % t.hm - t.hm / 2
            d = np.hypot(dx * (0.6 if along == "x" else 1), dy * (1 if along == "x" else 0.6))
            r = t.rng.uniform(0.008, 0.02)
            t.shade(-0.45 * np.exp(-(d / r) ** 2) - 0.12 * np.exp(-((d - 2 * r) / (0.5 * r)) ** 2))
    t.shade(g * strength * 0.5)
    t.h += g * 0.0002
    return g


def grime(t, k=0.10, size=0.8):
    t.shade(-k * np.clip(t.noise(size, 1.8), 0, 2.5))


MORTAR = (0.60, 0.58, 0.54)


def masonry(t, ids, dist, gap, bump, light, hue=0.02, mortar=MORTAR, rough=0.05, edge=0.004):
    """Fill elements separated by mortar joints."""
    t.tone(ids, light, hue)
    t.shade(t.noise(0.03, 1.0) * rough)
    inside = step(gap * 0.5 - 0.001, gap * 0.5 + edge, dist + t.noise(0.02, 1.2) * edge * 0.25)
    t.h += inside * bump + t.noise(0.02, 1.0) * 0.0004
    t.paint(1 - inside, np.array(mortar) * (1 + 0.06 * t.noise(0.01, 0.6)[..., None]))


# ------------------------------------------------------------------ siding

def lap(t, board, drop=0.012, grain=0.03):
    n = round(t.hm / board)
    v = (Y * n) % 1.0                              # 0 at the top of a board, 1 at its lower edge
    t.h += v * drop
    t.shade(-0.42 * step(0.12, 0.0, v) + 0.05 * step(0.80, 0.97, v))   # shadow under the board above
    wood_grain(t, (Y * n).astype(int), strength=grain)
    seam = (Y * n).astype(int)
    pos = t.rng.random(n)[seam] * t.w
    t.shade(-0.25 * (np.abs((t.x - pos + t.w / 2) % t.w - t.w / 2) < 0.003))


def lap_wide(t): lap(t, 0.2)
def lap_narrow(t): lap(t, 0.1, 0.009)


def lap_dutch(t):
    n = round(t.hm / 0.115)
    v = (Y * n) % 1.0
    cove = step(0.0, 0.28, v)
    t.h += cove * 0.010
    t.shade(-0.30 * (1 - cove) + 0.05 * step(0.28, 0.4, v) * step(0.55, 0.4, v))
    wood_grain(t, (Y * n).astype(int), strength=0.02)


def board_batten(t):
    n = round(t.w / 0.4)
    d = np.abs((X * n) % 1.0 - 0.5) * 0.4
    bat = step(0.032, 0.028, d)
    t.h += bat * 0.018
    t.shade(0.05 * bat - 0.30 * step(0.046, 0.032, d) * (1 - bat))
    wood_grain(t, (X * n).astype(int), "y", 0.05)


def groove_panel(t):
    n = round(t.w / 0.2)
    d = np.abs((X * n) % 1.0 - 0.5) * 0.2
    gr = step(0.008, 0.005, d)
    t.h -= gr * 0.008
    wood_grain(t, (X * n).astype(int), "y", 0.12)
    t.shade(-0.45 * gr)


def shakes(t, course=0.18, lo=0.08, hi=0.2, tone=0.10, curve=False):
    rows = round(t.hm / course)
    per = {q: t.rng.uniform(lo, hi, round(t.w / ((lo + hi) / 2))) for q in range(rows)}
    ids, _, lu, lv = courses(t, rows, course, lambda q: per[q], lambda q: t.rng.random() * 0 + q * 0.37)
    wid = np.concatenate([per[q] * t.w / per[q].sum() for q in range(rows)])[ids]
    dx = np.minimum(lu, wid - lu)
    v = lv / (t.hm / rows)
    low = t.rng.uniform(0, 0.10, ids.max() + 1)[ids]
    t.h += v * 0.014
    t.tone(ids, tone, 0.03)
    wood_grain(t, ids, "y", 0.14)
    t.shade(-0.45 * step(0.004, 0.001, dx) - 0.50 * step(0.10 + low, low, v))


def fish_scale(t):
    n, rows = 10, 12
    best = np.full((N, N), -1.0)
    ids = np.zeros((N, N), int)
    r = 0.5 / n * t.w * 1.02
    rh = t.hm / rows
    for q in range(rows + 2):
        cy = (q + 0.0) * rh
        for k in range(n + 1):
            cx = (k + 0.5 * (q % 2)) * t.w / n
            dx = np.abs((t.x - cx + t.w / 2) % t.w - t.w / 2)
            yy = (t.y - cy + t.hm) % t.hm
            ins = (dx < r) & (yy < rh * 2.0) & ((yy < rh) | (np.hypot(dx, yy - rh) < r))
            order = (t.hm - ((cy) % t.hm)) / t.hm
            up = ins & (order + 1e-6 * k > best)
            depth = np.where(yy < rh, dx - r, np.hypot(dx, yy - rh) - r)
            best = np.where(up, order, best)
            ids = np.where(up, (q % rows) * n + k % n, ids)
            t.h = np.where(up, yy * 0.05 + 0.006 * step(0, -0.008, depth), t.h)
    e = ndimage.gaussian_gradient_magnitude(ids.astype(float), 1, mode="wrap") > 0.02
    t.tone(ids, 0.05, 0.01)
    t.shade(-0.38 * ndimage.gaussian_filter(e.astype(float), 1.2, mode="wrap"))


def logs(t):
    n = round(t.hm / 0.25)
    v = (Y * n) % 1.0
    prof = np.sqrt(np.clip(1 - (2 * v - 1) ** 2, 0, 1))
    t.h += prof * 0.07
    t.tone((Y * n).astype(int), 0.10, 0.03)
    wood_grain(t, (Y * n).astype(int), "x", 0.28, knots=16)
    chink = step(0.42, 0.30, prof)
    t.shade(0.10 * prof - 0.12)
    t.paint(chink, (0.62, 0.58, 0.50))


def barn_board(t):
    n = 10
    w = t.rng.uniform(0.15, 0.25, n)
    ids, dist, lu, _ = courses(t, 1, t.hm, lambda q: w, lambda q: 0)
    wid = (w * t.w / w.sum())[ids]
    dx = np.minimum(lu, wid - lu)
    t.tone(ids, 0.13, 0.03)
    wood_grain(t, ids, "y", 0.34, knots=14)
    wear = step(0.6, 1.6, t.noise(0.5, 1.2, 1, 0.2))
    t.paint(wear * 0.55, (0.46, 0.43, 0.39))
    t.h -= step(0.006, 0.002, dx) * 0.012
    t.shade(-0.65 * step(0.006, 0.002, dx))


def shiplap(t):
    n = round(t.hm / 0.15)
    v = np.abs((Y * n) % 1.0 - 0.5) * 0.15
    gr = step(0.0725, 0.0745, v)
    t.tone((Y * n).astype(int), 0.03)
    wood_grain(t, (Y * n).astype(int), "x", 0.07, knots=8)
    t.h -= gr * 0.006
    t.shade(-0.5 * gr)


# ------------------------------------------------------------------ brick and stone

def brick(t, light=0.10, hue=0.03, rows_h=0.0675, bl=0.21, gap=0.011, **kw):
    rows = round(t.hm / rows_h)
    rows += rows % 2
    ids, d, _, _ = courses(t, rows, rows_h, even(t, bl), lambda q: (q % 2) * t.w / max(1, round(t.w / bl)) / 2)
    masonry(t, ids, d, gap, 0.007, light, hue, **kw)
    return ids


def brick_running(t): brick(t, 0.07, 0.02)


def brick_blend(t):
    ids = brick(t, 0.16, 0.07)
    odd = t.rng.random(ids.max() + 1)[ids]
    t.shade(np.where(t.m > 0.5, np.where(odd < 0.12, -0.35, np.where(odd > 0.9, 0.28, 0.0)), 0))


def brick_old(t):
    brick(t, 0.09, 0.05, gap=0.014, mortar=(0.50, 0.47, 0.42), rough=0.12, edge=0.008)
    t.paint(step(1.0, 2.2, t.noise(0.5, 1.5)) * 0.22, (0.66, 0.62, 0.56))
    grime(t, 0.06, 1.0)


def brick_painted(t):
    brick(t, 0.02, 0.0, mortar=(0.5, 0.5, 0.5), rough=0.02, edge=0.006)
    t.m[:] = 1
    chips = step(2.0, 2.3, t.noise(0.12, 1.2))
    t.paint(chips, (0.50, 0.30, 0.24))


def brick_common(t):
    rows = 30
    ids, d, _, _ = courses(t, rows, 0.0675, lambda q: [1] * (round(t.w / 0.105) if q % 6 == 0 else round(t.w / 0.21)),
                           lambda q: 0.05 if q % 6 == 0 else (q % 2) * 0.105)
    masonry(t, ids, d, 0.011, 0.007, 0.07, 0.03)


def brick_flemish(t):
    ids, d, _, _ = courses(t, 30, 0.0675, lambda q: [2, 1] * round(t.w / 0.32), lambda q: (q % 2) * 0.16)
    masonry(t, ids, d, 0.010, 0.007, 0.09, 0.03)
    wid = np.zeros(ids.max() + 1)
    wid[1::2] = -0.22
    t.shade(np.where(t.m > 0.5, wid[ids], 0))


def brick_stack(t):
    ids, d, _, _ = courses(t, 24, 0.0833, even(t, 0.25), lambda q: 0)
    masonry(t, ids, d, 0.009, 0.006, 0.05, 0.015, mortar=(0.45, 0.44, 0.43))


def brick_roman(t):
    ids, d, _, _ = courses(t, 40, 0.05, even(t, 0.4), lambda q: [0, 0.13, 0.27, 0.2][q % 4])
    masonry(t, ids, d, 0.009, 0.006, 0.07, 0.03)


def brick_whitewash(t):
    brick(t, 0.13, 0.05, gap=0.012, mortar=(0.70, 0.69, 0.66))
    t.paint(step(-0.9, 0.9, t.noise(0.25, 1.1)) * 0.72, (0.80, 0.79, 0.76))


def brick_ironspot(t):
    brick(t, 0.05, 0.02, mortar=(0.42, 0.40, 0.38))
    t.shade(-0.45 * step(1.9, 2.4, t.noise(0.008, 0.4)))


def brick_glazed(t):
    ids, d, _, _ = courses(t, 20, 0.1, even(t, 0.3), lambda q: (q % 2) * 0.15)
    masonry(t, ids, d, 0.008, 0.007, 0.07, 0.03, mortar=(0.68, 0.67, 0.64), rough=0.02)


def fieldstone(t):
    ids, d = voronoi(t, 60)
    t.tone(ids, 0.24, 0.09)
    t.shade(t.noise(0.08, 1.2) * 0.10)
    r = np.clip(d / 0.05, 0, 1)
    t.h += np.sqrt(1 - (1 - r) ** 2) * 0.05
    t.paint(step(0.014, 0.008, d + t.noise(0.03) * 0.002), MORTAR)


def cobble(t):
    ids, d = voronoi(t, 230, relax=4)
    t.tone(ids, 0.26, 0.08)
    r = np.clip(d / 0.03, 0, 1)
    t.h += np.sqrt(1 - (1 - r) ** 2) * 0.03
    t.shade(0.15 * r - 0.08 + t.noise(0.02) * 0.05)
    t.paint(step(0.009, 0.004, d), (0.42, 0.40, 0.37))


def ashlar_large(t):
    ids, d, _, _ = courses(t, 5, 0.4, even(t, 0.8), lambda q: (q % 2) * 0.4)
    t.shade(t.noise(0.4, 1.8, 0.5) * 0.05)
    masonry(t, ids, d, 0.008, 0.006, 0.05, 0.015, mortar=(0.55, 0.53, 0.49), rough=0.04)
    grime(t, 0.03)


def ashlar_random(t):
    hs = t.rng.choice([0.12, 0.2, 0.28], 10)
    per = [t.rng.uniform(0.25, 0.7, 5) for _ in range(10)]
    ids, d, _, _ = courses(t, 10, hs, lambda q: per[q], lambda q: q * 0.29)
    t.h += t.noise(0.08, 1.4) * 0.003
    masonry(t, ids, d, 0.014, 0.014, 0.16, 0.05, rough=0.08, edge=0.010)


def ledgestone(t):
    rows = 36
    hs = t.rng.uniform(0.03, 0.08, rows)
    per = [t.rng.uniform(0.15, 0.5, 6) for _ in range(rows)]
    ids, d, _, _ = courses(t, rows, hs, lambda q: per[q], lambda q: q * 0.41)
    t.tone(ids, 0.22, 0.06)
    out = t.rng.uniform(0, 0.03, ids.max() + 1)[ids]
    t.h += out + t.noise(0.05) * 0.002
    t.shade(t.noise(0.06, 1.1, 0.4) * 0.09 - 0.6 * step(0.005, 0.001, d) + (out - 0.015) * 6)


def sandstone(t):
    ids, d, _, _ = courses(t, 6, [0.3, 0.42, 0.3, 0.36, 0.3, 0.42], lambda q: t.rng.uniform(0.5, 0.9, 4), lambda q: q * 0.33)
    t.h += t.noise(0.12, 1.5) * 0.008
    t.shade(np.sin(t.noise(0.8, 2.2, 0.15) * 3 + t.y * 60) * 0.05)
    masonry(t, ids, d, 0.014, 0.016, 0.09, 0.03, mortar=(0.48, 0.43, 0.39), rough=0.08, edge=0.012)


def granite(t):
    ids, d, _, _ = courses(t, 3, 0.8, even(t, 1.2), lambda q: 0)
    s = t.noise(0.012, 0.4)
    t.shade(0.30 * step(0.8, 1.5, s) - 0.35 * step(0.9, 1.6, -s) + t.noise(0.03) * 0.05)
    t.tone(ids, 0.02)
    t.h -= step(0.004, 0.002, d) * 0.006
    t.shade(-0.5 * step(0.004, 0.002, d))


def limestone_rusticated(t):
    ids, d, _, _ = courses(t, 4, 0.6, even(t, 1.2), lambda q: (q % 2) * 0.6)
    ch = step(0.0, 0.03, d)
    t.h += ch * 0.03
    t.shade(t.noise(0.3, 1.6) * 0.04 - 0.30 * (1 - ch))
    t.tone(ids, 0.03)
    grime(t, 0.04)


# ------------------------------------------------------------------ stucco, concrete, metal, panels

def stucco_smooth(t):
    t.h += t.noise(0.03, 1.2) * 0.0010
    t.shade(t.noise(0.6, 1.8) * 0.03 + t.noise(0.02) * 0.02)


def stucco_rough(t):
    n = t.noise(0.02, 0.7)
    t.h += n * 0.0022
    t.shade(n * 0.06 + t.noise(0.7, 1.8) * 0.03)


def stucco_joints(t):
    stucco_smooth(t)
    d = np.minimum(np.abs((X * 2) % 1 - 0.5) * t.w / 2, np.abs((Y * 2) % 1 - 0.5) * t.hm / 2)
    j = step(0.010, 0.006, d)
    t.h -= j * 0.008
    t.shade(-0.28 * j)


def crackle(t, count, width=0.003):
    _, d = voronoi(t, count, relax=0)
    return step(width, width * 0.3, d + np.abs(t.noise(0.1)) * width * 1.6)


def stucco_cracked(t):
    stucco_rough(t)
    c = crackle(t, 14, 0.006)
    t.shade(-0.45 * c)
    t.h -= c * 0.004
    t.paint(step(1.6, 1.9, t.noise(0.35, 1.4)), (0.52, 0.47, 0.42))
    grime(t, 0.05)


def cmu(t):
    ids, d, _, _ = courses(t, 10, 0.2, even(t, 0.4), lambda q: (q % 2) * 0.2)
    t.shade(t.noise(0.008, 0.5) * 0.05)
    masonry(t, ids, d, 0.010, 0.006, 0.04, 0.01, mortar=(0.55, 0.54, 0.52), rough=0.05)


def cmu_split(t):
    ids, d, _, _ = courses(t, 10, 0.2, even(t, 0.4), lambda q: (q % 2) * 0.2)
    n = t.noise(0.06, 1.2)
    t.h += n * 0.006
    t.shade(n * 0.10)
    masonry(t, ids, d, 0.012, 0.018, 0.06, 0.02, rough=0.09, edge=0.012)


def concrete_panel(t):
    t.shade(t.noise(0.5, 1.7) * 0.05 + t.noise(0.01, 0.5) * 0.02)
    d = np.minimum(np.minimum(t.x, t.w - t.x), np.minimum(t.y, t.hm - t.y))
    j = step(0.012, 0.008, d)
    for cx in (0.25, 0.75):
        for cy in (0.2, 0.8):
            r = np.hypot(t.x - cx * t.w, t.y - cy * t.hm)
            t.h -= step(0.022, 0.018, r) * 0.012
            t.shade(-0.35 * step(0.022, 0.016, r))
    t.h -= j * 0.012
    t.shade(-0.45 * j)
    grime(t, 0.04, 1.2)


def concrete_boards(t):
    n = 16
    t.tone((Y * n).astype(int), 0.05)
    wood_grain(t, (Y * n).astype(int), "x", 0.10)
    d = np.abs((Y * n) % 1.0 - 0.5) * t.hm / n
    t.shade(-0.18 * step(t.hm / n / 2 - 0.004, t.hm / n / 2, d))
    t.h += t.rng.uniform(0, 0.004, n)[(Y * n).astype(int)]


def aggregate(t):
    ids, d = voronoi(t, 2600, relax=1)
    t.tone(ids, 0.15, 0.05)
    t.h += np.clip(d / 0.008, 0, 1) * 0.004
    t.paint(step(0.004, 0.001, d) * 0.8, (0.52, 0.50, 0.46))


def concrete_old(t):
    t.shade(t.noise(0.7, 1.6) * 0.04 + t.noise(0.01, 0.5) * 0.03)
    t.shade(-0.07 * np.clip(t.noise(0.4, 1.3, 1, 0.12), 0, 2))      # streaks running down
    c = crackle(t, 9, 0.004)
    t.shade(-0.45 * c)
    t.h -= c * 0.003


def ribs(t, pitch, depth, shape):
    n = round(t.w / pitch)
    u = (X * n) % 1.0
    p = shape(u)
    t.h += p * depth
    t.shade(0.10 * (p - 0.5))
    return u, n


def corrugated(t):
    ribs(t, 0.076, 0.018, lambda u: 0.5 + 0.5 * np.cos(u * 2 * np.pi))
    seams = np.minimum(t.y, t.hm - t.y)
    t.shade(-0.25 * step(0.006, 0.002, seams) + t.noise(0.5, 1.6, 1, 0.3) * 0.03)


def box_rib(t):
    def f(u):
        return step(0.30, 0.36, u) * step(0.70, 0.64, u)
    u, n = ribs(t, 0.3, 0.03, f)
    small = step(0.02, 0.0, np.abs(u - 0.08)) + step(0.02, 0.0, np.abs(u - 0.92))
    t.h += small * 0.004
    t.shade(-0.18 * (step(0.27, 0.30, u) * step(0.36, 0.33, u) + step(0.64, 0.67, u) * step(0.73, 0.70, u)))
    sc = np.hypot((t.x - 0.15 + 0.15) % 0.3 - 0.15, (t.y + 0.3) % 0.6 - 0.3)
    t.shade(-0.4 * step(0.008, 0.005, sc))


def standing_seam(t):
    n = round(t.w / 0.4)
    d = np.abs((X * n) % 1.0 - 0.5) * t.w / n
    s = step(0.014, 0.008, d)
    t.h += s * 0.03
    t.shade(0.10 * s - 0.28 * step(0.026, 0.014, d) * (1 - s) + t.noise(0.6, 1.8, 1, 0.3) * 0.025)


def metal_panel(t):
    ids, d, _, _ = courses(t, 2, 1.2, even(t, 1.2), lambda q: 0)
    t.tone(ids, 0.03)
    t.shade(t.noise(0.8, 2.0) * 0.02)
    j = step(0.010, 0.006, d)
    t.h -= j * 0.014
    t.shade(-0.6 * j)


def corrugated_rust(t):
    corrugated(t)
    r = step(0.2, 1.3, t.noise(0.6, 1.3, 1, 0.4))
    col = np.stack([0.42 + 0.06 * t.noise(0.03), 0.22 + 0.04 * t.noise(0.03), 0.12 + 0.02 * t.noise(0.03)], -1)
    t.c = t.c * (1 - 0.85 * r[..., None]) + col * (0.85 * r[..., None])
    t.m *= 1 - 0.85 * r


def galvanized(t):
    ids, d = voronoi(t, 700, relax=0)
    t.tone(ids, 0.07)
    p = np.minimum(np.minimum(t.x, t.w - t.x), np.minimum(t.y, t.hm - t.y))
    t.shade(-0.4 * step(0.006, 0.003, p))
    t.h -= step(0.006, 0.003, p) * 0.004


def terracotta(t):
    ids, d, _, _ = courses(t, 8, 0.3, even(t, 1.2), lambda q: 0)
    v = (Y * 24) % 1.0
    t.h += step(0.0, 0.15, v) * 0.004
    masonry(t, ids, d, 0.010, 0.012, 0.06, 0.02, mortar=(0.2, 0.18, 0.17), rough=0.03)


def tile_porcelain(t):
    ids, d, _, _ = courses(t, 10, 0.2, even(t, 0.2), lambda q: 0)
    masonry(t, ids, d, 0.005, 0.003, 0.04, 0.01, mortar=(0.55, 0.55, 0.53), rough=0.01)


def spandrel(t):
    ids, d, _, _ = courses(t, 1, 1.5, even(t, 1.5), lambda q: 0)
    t.shade(0.25 * (1 - Y) - 0.12)
    f = step(0.03, 0.026, d)
    t.h += f * 0.02
    t.paint(f, (0.25, 0.26, 0.28))


# ------------------------------------------------------------------ roofs

def roof_tabs(t, tone=0.10, lo=0.3, hi=0.3, course=0.143):
    rows = round(t.hm / course)
    per = [t.rng.uniform(lo, hi, round(t.w / ((lo + hi) / 2))) for _ in range(rows)]
    ids, _, lu, lv = courses(t, rows, course, lambda q: per[q], lambda q: (q % 2) * 0.15 + (q % 5) * 0.01)
    wid = np.concatenate([p * t.w / p.sum() for p in per])[ids]
    dx = np.minimum(lu, wid - lu)
    v = lv / (t.hm / rows)
    t.tone(ids, tone, 0.03)
    t.shade(t.noise(0.006, 0.3) * 0.10 + t.noise(0.8, 1.8) * 0.05)
    t.h += v * 0.007
    t.shade(-0.45 * step(0.12, 0.02, v) - 0.40 * step(0.005, 0.002, dx))


def shingle_tab(t): roof_tabs(t, 0.07)


def shingle_arch(t): roof_tabs(t, 0.17, 0.12, 0.35)


def shingle_moss(t):
    roof_tabs(t, 0.14, 0.15, 0.32)
    m = step(0.7, 1.5, t.noise(0.5, 1.2))
    t.paint(m * 0.75, (0.27, 0.33, 0.16))
    t.h += m * 0.004


def roof_shake(t): shakes(t, 0.22, 0.09, 0.24, 0.17)


def slate(t):
    rows = 10
    ids, _, lu, lv = courses(t, rows, 0.2, even(t, 0.25), lambda q: (q % 2) * 0.125)
    dx = np.minimum(lu, 0.25 - lu)
    v = lv / 0.2
    t.tone(ids, 0.15, 0.05)
    t.shade(t.noise(0.08, 1.2, 1, 0.5) * 0.06)
    t.h += v * 0.008
    t.shade(-0.5 * step(0.08, 0.01, v) - 0.45 * step(0.004, 0.001, dx))


def clay_tile(t):
    n = 10
    u, v = (X * n) % 1.0, (Y * 6) % 1.0
    p = np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1))
    t.h += p * 0.06 + v * 0.02
    t.tone((X * n).astype(int) + n * (Y * 6).astype(int), 0.12, 0.05)
    t.shade(0.25 * p - 0.20 - 0.4 * step(0.10, 0.0, v))


def membrane(t, seam=1.0, k=0.25):
    t.shade(t.noise(0.8, 1.7) * 0.06 + t.noise(0.02) * 0.02)
    n = round(t.w / seam)
    d = np.abs((X * n) % 1.0 - 0.5) * t.w / n
    t.h += step(0.05, 0.045, d) * 0.003
    t.shade(-k * step(0.004, 0.0, np.abs(d - 0.048)))
    grime(t, 0.05, 1.2)


def membrane_patched(t):
    membrane(t)
    for _ in range(9):
        cx, cy = t.rng.random() * t.w, t.rng.random() * t.hm
        a, b = t.rng.uniform(0.15, 0.5, 2)
        dx = np.abs((t.x - cx + t.w / 2) % t.w - t.w / 2)
        dy = np.abs((t.y - cy + t.hm / 2) % t.hm - t.hm / 2)
        ins = ((dx < a) & (dy < b)).astype(float)
        t.shade(ins * t.rng.uniform(-0.18, 0.18))
        t.h += ins * 0.003


def gravel(t):
    ids, d = voronoi(t, 3800, relax=0)
    t.tone(ids, 0.28, 0.06)
    r = np.clip(d / 0.010, 0, 1)
    t.h += r * 0.012
    t.shade(0.35 * r - 0.25)


# ------------------------------------------------------------------ interior walls

def paint_smooth(t):
    t.h += t.noise(0.01, 0.8) * 0.00025
    t.shade(t.noise(0.9, 1.8) * 0.008)


def orange_peel(t):
    n = ndimage.gaussian_filter(t.noise(0.012, 0.4), 1, mode="wrap")
    n /= n.std()
    t.h += np.clip(n, -0.5, 2) * 0.00016
    t.shade(n * 0.012)


def knockdown(t):
    n = step(0.2, 0.5, t.noise(0.06, 1.2))
    t.h += n * 0.0018
    t.shade(n * 0.03 - 0.015)


def plaster_cracked(t):
    t.h += t.noise(0.15, 1.6) * 0.001
    t.shade(t.noise(0.6, 1.6) * 0.025)
    c = crackle(t, 10, 0.004)
    t.shade(-0.38 * c)
    t.paint(step(2.2, 2.35, t.noise(0.4, 1.5)), (0.62, 0.57, 0.51))     # plaster fallen off


def canvas(draw_fn, ss=2):
    """Draw with PIL on a wrapped canvas; returns a 0..1 mask. draw_fn(draw, S) uses pixels."""
    s = N * ss
    im = Image.new("L", (3 * s, 3 * s), 0)
    d = ImageDraw.Draw(im)
    for i in range(3):
        for j in range(3):
            draw_fn(d, s, i * s, j * s)
    im = im.crop((s, s, 2 * s, 2 * s)).resize((N, N), Image.LANCZOS)
    return np.asarray(im, float) / 255


def motif(t, mask, k=0.22, color=None, tinted=1.0, bump=0.0):
    """A printed pattern: lighter / darker than the paper, or in its own colour."""
    if color is None:
        t.shade(mask * k)
    else:
        t.paint(mask, color, tinted)
    t.h += mask * bump


def paper(t):
    t.shade(t.noise(0.005, 0.4) * 0.012)


def wp_pinstripe(t):
    paper(t)
    motif(t, (np.abs((X * 12) % 1 - 0.5) < 0.05).astype(float), -0.25)


def wp_stripe(t):
    paper(t)
    u = (X * 5) % 1
    motif(t, step(0.24, 0.25, np.abs(u - 0.5)), 0.24)
    motif(t, (np.abs(np.abs(u - 0.5) - 0.21) < 0.012).astype(float), -0.30)


def leaf(d, cx, cy, a, length, width, fill=255):
    c, s = np.cos(a), np.sin(a)
    pts = []
    for k in range(13):
        q = k / 12
        w = np.sin(np.pi * q) ** 0.8 * width
        pts.append((q * length, w))
    pts += [(p, -w) for p, w in reversed(pts)]
    d.polygon([(cx + p * c - w * s, cy + p * s + w * c) for p, w in pts], fill=fill)


def flower(d, cx, cy, r, petals, fill=255):
    for k in range(petals):
        a = 2 * np.pi * k / petals
        x, y, q = cx + np.cos(a) * r * 0.55, cy + np.sin(a) * r * 0.55, r * 0.45
        d.ellipse([x - q, y - q, x + q, y + q], fill=fill)


def wp_damask(t):
    paper(t)

    def f(d, s, ox, oy):
        for i, (cx, cy) in enumerate([(0.25, 0.25), (0.75, 0.75)]):
            x, y = ox + cx * s, oy + cy * s
            for sg in (1, -1):
                for a, l, w in [(1.57, .21, .035), (0.9, .17, .028), (0.35, .13, .024), (1.25, .12, .02), (-1.57, .19, .03), (-0.8, .15, .026), (-0.2, .10, .02)]:
                    leaf(d, x, y, a if sg > 0 else np.pi - a, l * s, w * s)
                d.arc([x + sg * .10 * s - .07 * s, y - .02 * s, x + sg * .10 * s + .07 * s, y + .14 * s], 0, 360, 255, int(.008 * s))
            flower(d, x, y, .055 * s, 8, 0)
            flower(d, x, y, .035 * s, 6)
    motif(t, canvas(f), 0.24, bump=0.0004)


def scatter_flowers(t, n, r, stems, colors):
    paper(t)
    pts = []
    while len(pts) < n:
        p = t.rng.random(2)
        if all(np.hypot(*((p - q + 0.5) % 1 - 0.5)) > 0.8 / np.sqrt(n) for q in pts) or t.rng.random() < 0.02:
            pts.append(p)
    ang = t.rng.random((n, stems)) * 6.28

    def leaves(d, s, ox, oy):
        for p, aa in zip(pts, ang):
            for a in aa:
                leaf(d, ox + p[0] * s, oy + p[1] * s, a, r * 2.1 * s, r * 0.42 * s)
    motif(t, canvas(leaves), color=(0.36, 0.42, 0.30), tinted=0.35)
    for ci, col in enumerate(colors):
        def fl(d, s, ox, oy):
            for k, p in enumerate(pts):
                if k % len(colors) == ci:
                    flower(d, ox + p[0] * s, oy + p[1] * s, r * s, 5 + k % 3)

        def mid(d, s, ox, oy):
            for k, p in enumerate(pts):
                if k % len(colors) == ci:
                    q = r * 0.28 * s
                    d.ellipse([ox + p[0] * s - q, oy + p[1] * s - q, ox + p[0] * s + q, oy + p[1] * s + q], fill=255)
        motif(t, canvas(fl), color=col, tinted=0.2)
        motif(t, canvas(mid), color=(0.72, 0.60, 0.30), tinted=0.0)


def wp_floral_small(t): scatter_flowers(t, 26, 0.03, 2, [(0.66, 0.40, 0.42), (0.74, 0.70, 0.62)])
def wp_floral_large(t): scatter_flowers(t, 7, 0.085, 4, [(0.70, 0.42, 0.44), (0.50, 0.46, 0.62), (0.76, 0.68, 0.54)])


def wp_leaves(t):
    paper(t)

    def f(d, s, ox, oy):
        for k in range(4):
            x = ox + (k + 0.5) / 4 * s
            for q in range(10):
                y = oy + q / 10 * s
                bend = np.sin(q / 10 * 2 * np.pi) * 0.03 * s
                for sg in (1, -1):
                    leaf(d, x + bend, y, -1.57 + sg * 0.75, .11 * s, .02 * s)
            d.line([(x + np.sin(q / 40 * 2 * np.pi) * 0.03 * s, oy + q / 40 * s) for q in range(41)], fill=255, width=int(.006 * s))
    motif(t, canvas(f), -0.26)


def wp_trellis(t):
    paper(t)
    a, b = np.sin((X * 4 + Y * 4) * np.pi), np.sin((X * 4 - Y * 4) * np.pi)
    line = np.minimum(np.abs(a), np.abs(b))
    motif(t, step(0.13, 0.08, line), 0.28)
    motif(t, step(0.35, 0.30, np.hypot(a, b)), 0.28)


def wp_hex(t):
    paper(t)
    ids, d = hexes(6, 7)
    motif(t, step(0.10, 0.07, d), -0.30)
    motif(t, step(0.055, 0.03, np.abs(d - 0.25)), 0.14)


def hexes(nx, ny2):
    """Seamless hexagons: ids and distance to the border (0 at the edge, 0.5 in the middle)."""
    p = [((i + 0.5 * (j % 2)) / nx, j / (2 * ny2)) for j in range(2 * ny2) for i in range(nx)]
    p = np.array(p)
    k = np.array([nx, nx * (2 * ny2) / (2 * ny2) * 1.0])
    k[1] = 2 * ny2 * np.sqrt(3) / 2 
    q = np.column_stack([X.ravel(), Y.ravel()])
    off = np.array([[i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    tree = cKDTree((p[None] + off[:, None]).reshape(-1, 2) * k)
    d, i = tree.query(q * k, k=2)
    return (i[:, 0] % len(p)).reshape(N, N), ((d[:, 1] - d[:, 0]) / 2).reshape(N, N)


def wp_chevron(t):
    paper(t)
    v = (Y * 8 + np.abs((X * 5) % 1 - 0.5) * 1.6) % 1
    motif(t, step(0.0, 0.03, v) * step(0.5, 0.47, v), 0.24)


def wp_deco(t):
    paper(t)
    n = 5
    out = np.zeros((N, N))
    for q in range(2 * n + 2, -1, -1):
        cy = q / (2 * n)
        cx = (np.round(X * n - 0.5 * (q % 2)) + 0.5 * (q % 2)) / n
        d = np.hypot((X - cx) * n, (Y - cy) * n) * 2
        for off in (-1, 0, 1):
            d = np.minimum(d, np.hypot((X - cx) * n, (Y - cy + off) * n) * 2)
        ins = (d < 1) & (((cy - Y) % 1) < 0.5 / n * 1.0001 * 1)
        rings = (np.abs((d * 4) % 1 - 0.5) > 0.38).astype(float)
        out = np.where(ins, rings, out)
    motif(t, ndimage.gaussian_filter(out, 0.6, mode="wrap"), 0.32)


def wp_dots(t):
    paper(t)
    r = np.minimum(np.hypot((X * 10) % 1 - 0.5, (Y * 10) % 1 - 0.5), np.hypot((X * 10 + 0.5) % 1 - 0.5, (Y * 10 + 0.5) % 1 - 0.5))
    motif(t, step(0.16, 0.12, r), 0.30)


def wp_plaid(t):
    paper(t)
    for a in (X, Y):
        u = (a * 4) % 1
        motif(t, (np.abs(u - 0.5) < 0.18).astype(float), -0.12)
        motif(t, (np.abs(u - 0.12) < 0.02).astype(float), 0.24)
        motif(t, (np.abs(u - 0.88) < 0.02).astype(float), -0.22)


def wp_grasscloth(t):
    g = t.noise(0.01, 0.6, 0.04, 1.0)
    t.shade(g * 0.09 + t.noise(0.01, 0.6, 1.0, 0.1) * 0.03)
    t.h += g * 0.0004


def wp_medallion(t):
    paper(t)
    r = np.hypot((X * 3) % 1 - 0.5, (Y * 3) % 1 - 0.5)
    a = np.arctan2((Y * 3) % 1 - 0.5, (X * 3) % 1 - 0.5)
    motif(t, step(0.02, 0.0, r - 0.30 - 0.07 * np.cos(a * 8)) * step(0.0, 0.02, r - 0.24 - 0.05 * np.cos(a * 8)), 0.26)
    motif(t, step(0.02, 0.0, r - 0.13 - 0.05 * np.cos(a * 6)), 0.26)
    r2 = np.hypot((X * 3 + .5) % 1 - 0.5, (Y * 3 + .5) % 1 - 0.5)
    motif(t, step(0.12, 0.10, r2), -0.24)


def wp_birds(t):
    """Branches with leaves, a bit like chinoiserie."""
    paper(t)

    def f(d, s, ox, oy):
        r = np.random.default_rng(5)
        for b in range(3):
            x, y = (0.15 + b * 0.33) * s + ox, oy
            pts = []
            for q in range(25):
                pts.append((x + np.sin(q / 24 * 2 * np.pi + b) * .07 * s - np.sin(b) * .07 * s, y + q / 24 * s))
            d.line(pts, fill=255, width=int(.009 * s))
            for q in range(1, 24):
                leaf(d, *pts[q], r.choice([-0.5, 3.6, 0.4, 2.7]) + r.normal(0, .2), r.uniform(.05, .10) * s, .013 * s)
    motif(t, canvas(f), color=(0.34, 0.40, 0.33), tinted=0.4)


def beadboard(t):
    n = round(t.w / 0.05)
    d = np.abs((X * n) % 1 - 0.5) * t.w / n
    b = step(0.0045, 0.002, d) + step(0.002, 0.0, np.abs(d - 0.009)) * 0.5
    t.h -= b * 0.003
    t.shade(-0.30 * b + t.noise(0.5) * 0.015)


def wood_panel(t):
    n = 9
    w = np.array([.10, .15, .2, .10, .2, .15, .10, .2, .15])
    ids, _, lu, _ = courses(t, 1, t.hm, lambda q: w, lambda q: 0)
    wid = (w * t.w / w.sum())[ids]
    d = np.minimum(lu, wid - lu)
    t.tone(ids, 0.08, 0.02)
    wood_grain(t, ids, "y", 0.24)
    t.h -= step(0.004, 0.002, d) * 0.004
    t.shade(-0.6 * step(0.004, 0.002, d))


def raised_panel(t):
    d = np.minimum(np.minimum(t.x, t.w - t.x), np.minimum(t.y, t.hm - t.y))
    wood_grain(t, None, "y", 0.16)
    t.h += step(0.08, 0.06, d) * 0.016 + step(0.10, 0.15, d) * 0.014
    t.shade(-0.38 * step(0.012, 0.0, np.abs(d - 0.085)) - 0.10 * step(0.02, 0, np.abs(d - 0.12)))


def knotty_pine(t):
    n = 8
    ids = (X * n).astype(int)
    d = np.abs((X * n) % 1 - 0.5) * t.w / n
    t.tone(ids, 0.08, 0.03)
    wood_grain(t, ids, "y", 0.18, knots=26)
    e = step(t.w / n / 2 - 0.006, t.w / n / 2 - 0.002, d)
    t.h -= e * 0.004
    t.shade(-0.45 * e)


def tiles(t, w, h, gap, light=0.03, off=0.0, grout=(0.62, 0.61, 0.58), bump=0.003, hue=0.01):
    ids, d, lu, lv = courses(t, round(t.hm / h), h, even(t, w), lambda q: (q % 2) * off)
    masonry(t, ids, d, gap, bump, light, hue, mortar=grout, rough=0.008, edge=0.003)
    return ids, d, lu, lv


def tile_subway(t): tiles(t, 0.15, 0.075, 0.004, 0.025, 0.075)
def tile_square(t): tiles(t, 0.108, 0.108, 0.004, 0.02)


def tile_mosaic(t):
    ids, *_ = tiles(t, 0.025, 0.025, 0.003, 0.16, hue=0.05)


def tile_two_tone(t):
    ids, d, _, lv = tiles(t, 0.108, 0.108, 0.004, 0.02)
    row = (Y * round(t.hm / 0.108)).astype(int)
    t.paint(((row % 10) == 4) * t.m, (0.20, 0.22, 0.24))


def slatwall(t):
    n = 8
    v = np.abs((Y * n) % 1 - 0.5) * t.hm / n
    s = step(0.009, 0.006, v)
    t.h -= s * 0.012
    t.shade(-0.32 * s + t.noise(0.5) * 0.01)


def acoustic_fabric(t):
    w = np.sin(X * 2 * np.pi * 128) * np.sin(Y * 2 * np.pi * 128)
    t.shade(w * 0.05 + t.noise(0.01) * 0.03)
    d = np.minimum(np.minimum(t.x, t.w - t.x), np.minimum(t.y, t.hm - t.y))
    t.h += step(0.0, 0.03, d) * 0.02
    t.shade(-0.4 * step(0.006, 0.0, d))


# ------------------------------------------------------------------ floors

def planks(t, w, lengths, tone, grain, hue=0.03, knots=0, gap=0.0018):
    rows = round(t.hm / w)
    per = [t.rng.uniform(*lengths, max(1, round(t.w / np.mean(lengths)))) for _ in range(rows)]
    sh = t.rng.random(rows) * t.w
    ids, d, _, _ = courses(t, rows, w, lambda q: per[q], lambda q: sh[q])
    t.tone(ids, tone, hue)
    wood_grain(t, ids, "x", grain, knots)
    j = step(gap, gap * 0.4, d)
    t.h -= j * 0.002
    t.shade(-0.55 * j)


def oak_strip(t): planks(t, 0.06, (0.4, 1.2), 0.05, 0.11)
def wide_plank(t): planks(t, 0.18, (0.9, 2.0), 0.06, 0.14, knots=12, gap=0.003)
def pine_floor(t): planks(t, 0.13, (1.0, 2.0), 0.05, 0.13, knots=34, gap=0.003)
def walnut(t): planks(t, 0.10, (0.6, 1.6), 0.09, 0.17)
def laminate(t): planks(t, 0.19, (1.2, 1.3), 0.04, 0.09, 0.01)


def old_planks(t):
    planks(t, 0.12, (0.8, 2.0), 0.10, 0.22, knots=16, gap=0.005)
    t.paint(step(0.6, 2.0, t.noise(0.6, 1.4)) * 0.4, (0.40, 0.36, 0.31))


def herringbone(t):
    n, k = 8, 4              # k: length / width
    s = N / (n * 2)
    gx, gy = X * n * 2, Y * n * 2
    ids, along = np.zeros((N, N), int), np.zeros((N, N), bool)
    d = np.zeros((N, N))
    ix, iy = np.floor(gx).astype(int), np.floor(gy).astype(int)
    m = (ix - iy) % (2 * k)
    hor = m < k
    x0 = np.where(hor, ix - m, ix)
    y0 = np.where(hor, iy, iy - (2 * k - 1 - m))
    fx, fy = gx - x0, gy - y0
    d = np.where(hor, np.minimum(np.minimum(fx, k - fx), np.minimum(fy, 1 - fy)), np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, k - fy)))
    ids = ((x0 % (2 * n)) * 2 * n + (y0 % (2 * n))) * 2 + hor
    _, ids = np.unique(ids, return_inverse=True)
    ids = ids.reshape(N, N)
    d = d * t.w / (2 * n)
    t.tone(ids, 0.09, 0.03)
    base = t.c.copy()
    wood_grain(t, ids, "x", 0.18)
    a = t.c.copy()
    t.c = base
    wood_grain(t, ids, "y", 0.18)
    t.c = np.where(hor[..., None], a, t.c)
    t.shade(-0.5 * step(0.002, 0.0008, d))
    t.shade(np.where(hor, 0.03, -0.03))


def parquet(t):
    n, k = 6, 5
    cx, cy = (X * n).astype(int), (Y * n).astype(int)
    hor = (cx + cy) % 2 == 0
    u, v = (X * n) % 1, (Y * n) % 1
    s = np.where(hor, v, u) * k
    ids = (cx * n + cy) * k + s.astype(int)
    d = np.minimum(np.abs((s % 1) - 0.5) * -1 + 0.5, np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) * k) * t.w / n / k
    t.tone(ids, 0.10, 0.03)
    base = t.c.copy()
    wood_grain(t, ids, "x", 0.16)
    a = t.c.copy()
    t.c = base
    wood_grain(t, ids, "y", 0.16)
    t.c = np.where(hor[..., None], a, t.c)
    t.shade(-0.45 * step(0.002, 0.0008, d))


def gym_floor(t):
    planks(t, 0.057, (0.6, 1.4), 0.05, 0.07, 0.02, gap=0.001)


def pile(t, k=0.10):
    n = t.noise(0.006, 0.3)
    t.h += n * 0.0018
    t.shade(n * k + t.noise(0.4, 1.4) * 0.03)


def carpet_plush(t): pile(t, 0.09)


def carpet_loop(t):
    w = np.sin(X * 2 * np.pi * 100) * np.sin(Y * 2 * np.pi * 100)
    t.h += w * 0.0015
    t.shade(w * 0.10 + t.noise(0.01, 0.5) * 0.10)


def carpet_berber(t):
    pile(t, 0.06)
    t.paint(step(1.7, 2.2, t.noise(0.012, 0.4)) * 0.7, (0.30, 0.25, 0.20))


def carpet_tiles(t):
    i, j = (X * 4).astype(int), (Y * 4).astype(int)
    pile(t, 0.06)
    a = t.noise(0.02, 0.7, 0.05, 1.0)
    b = t.noise(0.02, 0.7, 1.0, 0.05)
    t.shade(np.where((i + j) % 2 == 0, a, b) * 0.11)
    d = np.minimum(np.abs((X * 4) % 1 - 0.5), np.abs((Y * 4) % 1 - 0.5))
    t.shade(-0.12 * (np.maximum(np.abs((X * 4) % 1 - 0.5), np.abs((Y * 4) % 1 - 0.5)) > 0.495))


def carpet_hotel(t):
    r = np.hypot((X * 2) % 1 - 0.5, (Y * 2) % 1 - 0.5)
    a = np.arctan2((Y * 2) % 1 - 0.5, (X * 2) % 1 - 0.5)
    t.paint((np.abs(r - 0.32 - 0.05 * np.cos(a * 8)) < 0.035).astype(float), (0.70, 0.58, 0.34), 0.0)
    t.paint((r < 0.14 + 0.05 * np.cos(a * 6)).astype(float), (0.22, 0.24, 0.34), 0.0)
    r2 = np.abs((X * 2) % 1 - 0.5) + np.abs((Y * 2) % 1 - 0.5)
    t.paint((r2 > 0.90).astype(float), (0.70, 0.58, 0.34), 0.0)
    pile(t, 0.09)


def carpet_geo(t):
    v = (X * 4 + np.abs((Y * 4) % 1 - 0.5) * 2) % 1
    t.shade(np.where(v < 0.33, -0.22, np.where(v < 0.5, 0.25, 0.0)))
    pile(t, 0.08)


def carpet_arcade(t):
    r = np.random.default_rng(3)
    for k in range(26):
        cx, cy, q = r.random() , r.random(), r.uniform(0.02, 0.06)
        dx, dy = (X - cx + .5) % 1 - .5, (Y - cy + .5) % 1 - .5
        col = [(0.80, 0.25, 0.45), (0.20, 0.65, 0.70), (0.85, 0.70, 0.20), (0.45, 0.30, 0.75)][k % 4]
        dd = np.hypot(dx, dy)
        shape = (np.abs(dd - q) < 0.008) if k % 3 == 0 else ((np.abs(dx) + np.abs(dy) < q * 0.7) if k % 3 == 1 else ((np.abs(dy - 0.012 * np.sin(dx * 120)) < 0.006) & (np.abs(dx) < q * 1.4)))
        t.paint(shape.astype(float), col, 0.0)
    pile(t, 0.10)


def floor_tile_large(t):
    t.shade(t.noise(0.3, 1.6) * 0.03)
    tiles(t, 0.45, 0.45, 0.005, 0.035, bump=0.002)


def floor_tile_hex(t):
    ids, d = hexes(20, 23)
    t.tone(ids, 0.04)
    spot = t.rng.random(ids.max() + 1)[ids]
    t.paint((spot < 0.035).astype(float), (0.20, 0.20, 0.22))
    t.h += step(0.05, 0.10, d) * 0.0015
    t.paint(step(0.09, 0.05, d), (0.45, 0.44, 0.42))


def floor_checker(t):
    i, j = (X * 6).astype(int), (Y * 6).astype(int)
    t.shade(0.35)
    t.paint(((i + j) % 2).astype(float), (0.10, 0.10, 0.11))
    t.c *= (1 + 0.03 * t.noise(0.08, 1.2, 0.4))[..., None]
    e = np.maximum(np.abs((X * 6) % 1 - 0.5), np.abs((Y * 6) % 1 - 0.5)) > 0.493
    t.shade(-0.25 * e)


def floor_terracotta(t):
    t.shade(t.noise(0.12, 1.4) * 0.07)
    tiles(t, 0.3, 0.3, 0.012, 0.09, hue=0.05, grout=(0.55, 0.50, 0.44), bump=0.004)


def floor_slate(t):
    n = t.noise(0.2, 1.4)
    t.h += np.round(n * 2) * 0.0008
    t.shade(n * 0.05)
    hs = [0.3, 0.45, 0.3, 0.45, 0.5]
    ids, d, _, _ = courses(t, 5, hs, lambda q: t.rng.choice([0.3, 0.45, 0.6], 5), lambda q: q * 0.31)
    masonry(t, ids, d, 0.010, 0.003, 0.08, 0.03, mortar=(0.40, 0.39, 0.37), rough=0.03)


def marble(t):
    v = np.abs(np.sin(t.noise(0.9, 1.9) * 2.4 + (X + Y) * 2 * np.pi))
    t.shade(0.10 - 0.34 * step(0.10, 0.0, v) + t.noise(0.4, 1.8) * 0.02)
    ids, d, _, _ = courses(t, 3, 0.6, even(t, 0.6), lambda q: 0)
    t.tone(ids, 0.02)
    t.shade(-0.35 * step(0.002, 0.0008, d))


def terrazzo(t):
    ids, d = voronoi(t, 1700, relax=0)
    r = t.rng.random(ids.max() + 1)[ids]
    chip = step(0.006, 0.008, d + (r - 0.5) * 0.010)
    for lo, hi, col in [(0, .16, (0.22, 0.21, 0.21)), (.16, .34, (0.78, 0.74, 0.68)), (.34, .46, (0.56, 0.34, 0.27))]:
        t.paint(chip * ((r >= lo) & (r < hi)), col, 0.25)


def vct(t):
    tiles(t, 0.305, 0.305, 0.0012, 0.03, grout=(0.35, 0.35, 0.34), bump=0.0004)
    s = t.noise(0.012, 0.6)
    t.shade(0.16 * step(1.3, 1.9, s) - 0.16 * step(1.3, 1.9, -s))


def linoleum(t):
    i, j = (X * 8).astype(int), (Y * 8).astype(int)
    u, v = (X * 8) % 1 - .5, (Y * 8) % 1 - .5
    t.shade(np.where((i + j) % 2 == 0, 0.10, -0.10))
    t.shade(-0.28 * (np.abs(np.abs(u) + np.abs(v) - 0.32) < 0.04))
    t.shade(t.noise(0.02) * 0.02)


def concrete_sealed(t):
    t.shade(t.noise(0.9, 1.8) * 0.018 + t.noise(0.01, 0.5) * 0.02)
    d = np.minimum(np.minimum(t.x, t.w - t.x), np.minimum(t.y, t.hm - t.y))
    t.shade(-0.40 * step(0.005, 0.003, d))


def concrete_cracked(t):
    t.shade(t.noise(0.8, 1.6) * 0.03 + t.noise(0.01, 0.5) * 0.03)
    c = crackle(t, 8, 0.006)
    t.h -= c * 0.004
    t.shade(-0.55 * c - 0.35 * step(1.4, 2.2, t.noise(0.5, 1.7)))        # oil stains


def rubber(t):
    s = t.noise(0.007, 0.3)
    t.shade(-0.3)
    t.paint(step(1.9, 2.2, s), (0.55, 0.57, 0.60), 0.0)
    t.h += s * 0.0004


def epoxy(t):
    ids, d = voronoi(t, 5200, relax=0)
    r = t.rng.random(ids.max() + 1)[ids]
    t.shade(np.where(r < 0.2, -0.45, np.where(r > 0.75, 0.45, 0)))


def dirt_floor(t):
    n = t.noise(0.3, 1.4)
    t.h += n * 0.006
    t.shade(n * 0.10 + t.noise(0.02) * 0.08)

    def f(d, s, ox, oy):
        r = np.random.default_rng(9)
        for _ in range(420):
            x, y, a, l = r.random() * s, r.random() * s, r.random() * 6.28, r.uniform(.02, .06) * s
            d.line([(ox + x, oy + y), (ox + x + np.cos(a) * l, oy + y + np.sin(a) * l)], fill=255, width=3)
    t.paint(canvas(f) * 0.8, (0.70, 0.58, 0.32))


def diamond_plate(t):
    n = 24
    i, j = (X * n).astype(int), (Y * n).astype(int)
    u, v = (X * n) % 1 - .5, (Y * n) % 1 - .5
    a = np.where((i + j) % 2 == 0, 1, -1)
    p, q = (u + a * v) * 0.707, (u - a * v) * 0.707
    m = step(1.0, 0.7, (p / 0.42) ** 2 + (q / 0.12) ** 2)
    t.h += m * 0.003
    t.shade(0.22 * m - 0.05 + t.noise(0.1) * 0.02)


# ------------------------------------------------------------------ ceilings

def drop_grid(t, w, h, pattern):
    ids, d, _, _ = courses(t, round(t.hm / h), h, even(t, w), lambda q: 0)
    pattern(t)
    t.tone(ids, 0.015)
    t.h += step(0.014, 0.012, d) * 0.006
    t.paint(step(0.013, 0.011, d), (0.90, 0.90, 0.89))
    t.shade(-0.28 * step(0.003, 0.0, np.abs(d - 0.015)))


def holes(t):
    s = t.noise(0.012, 0.4)
    t.shade(-0.30 * step(1.6, 2.0, s))
    t.h -= step(1.5, 2.0, s) * 0.002


def ceiling_2x4(t): drop_grid(t, 1.2, 0.6, holes)
def ceiling_2x2(t): drop_grid(t, 0.6, 0.6, lambda q: q.shade(q.noise(0.01, 0.4) * 0.035))


def popcorn(t):
    n = np.clip(t.noise(0.012, 0.3), -0.3, 3)
    t.h += n * 0.003
    t.shade(n * 0.05)


def tin_ceiling(t):
    n = 4
    u, v = (X * n) % 1 - .5, (Y * n) % 1 - .5
    e = np.maximum(np.abs(u), np.abs(v))
    r, a = np.hypot(u, v), np.arctan2(v, u)
    p = step(0.02, 0.0, np.abs(e - 0.46)) + step(0.03, 0.0, np.abs(e - 0.38)) + step(0.03, 0.0, np.abs(r - 0.25 - 0.05 * np.cos(a * 8))) + step(0.10, 0.04, r)
    t.h += p * 0.006
    t.shade(p * 0.10 - 0.04)


def ceiling_boards(t):
    n = 12
    ids = (Y * n).astype(int)
    t.tone(ids, 0.06, 0.02)
    wood_grain(t, ids, "x", 0.15)
    d = np.abs((Y * n) % 1 - 0.5) * t.hm / n
    t.shade(-0.5 * step(t.hm / n / 2 - 0.006, t.hm / n / 2 - 0.002, d))


def metal_deck(t):
    u, n = ribs(t, 0.2, 0.05, lambda u: step(0.15, 0.25, u) * step(0.85, 0.75, u))
    t.shade(-0.25 * (1 - step(0.15, 0.25, u) * step(0.85, 0.75, u)))


# ------------------------------------------------------------------ furniture

def f_wood(t): wood_grain(t, None, "x", 0.14)
def f_wood_dark(t): wood_grain(t, None, "x", 0.20, knots=2)
def f_painted(t): t.shade(t.noise(0.4) * 0.015 + t.noise(0.01, 0.6, 0.05, 1) * 0.012)


def f_fabric(t):
    a, b = np.sin(X * 2 * np.pi * 90), np.sin(Y * 2 * np.pi * 90)
    w = np.where(((X * 90).astype(int) + (Y * 90).astype(int)) % 2 == 0, np.abs(a), np.abs(b))
    t.h += w * 0.0008
    t.shade((w - 0.6) * 0.16 + t.noise(0.01) * 0.05)


def f_fabric_stripe(t):
    f_fabric(t)
    t.shade(np.where((X * 8) % 1 < 0.35, 0.22, 0))


def f_leather(t):
    _, d = voronoi(t, 2600, relax=0)
    e = step(0.003, 0.0, d)
    t.h -= e * 0.0008
    t.shade(-0.14 * e + t.noise(0.4) * 0.06)


def f_metal(t):
    t.shade(t.noise(0.01, 0.5, 0.02, 1.0) * 0.04 + t.noise(0.5) * 0.008)


def f_cardboard(t):
    t.shade(t.noise(0.006, 0.4, 0.2, 1) * 0.03 + t.noise(0.3) * 0.03)
    t.paint((np.abs(Y - 0.5) < 0.06).astype(float), (0.78, 0.66, 0.46), 0.3)
    t.shade(-0.2 * (np.minimum(X, 1 - X) < 0.012))


def f_plastic(t): t.shade(t.noise(0.5) * 0.01)


def f_countertop(t):
    s = t.noise(0.015, 0.6)
    t.shade(0.30 * step(0.9, 1.6, s) - 0.32 * step(0.9, 1.7, -s))


def f_books(t):
    rows = 1
    w = t.rng.uniform(0.02, 0.05, 28)
    ids, d, lu, lv = courses(t, rows, t.hm, lambda q: w, lambda q: 0)
    pal = np.array([(0.45, 0.16, 0.14), (0.16, 0.25, 0.42), (0.20, 0.36, 0.24), (0.62, 0.52, 0.34), (0.30, 0.22, 0.18), (0.70, 0.67, 0.60), (0.16, 0.16, 0.18), (0.55, 0.36, 0.16)])
    t.c = pal[t.rng.integers(0, len(pal), 28)[ids]]
    t.m[:] = 0
    band = ((lv > t.hm * 0.18) & (lv < t.hm * 0.24)) | ((lv > t.hm * 0.75) & (lv < t.hm * 0.79))
    t.shade(0.6 * band - 0.6 * step(0.004, 0.0, d))
    t.h += step(0, 0.006, d) * 0.004


def f_products(t):
    """Boxes and cans on a shelf."""
    per = {q: t.rng.uniform(0.07, 0.16, 9) for q in range(3)}
    ids, d, lu, lv = courses(t, 3, 0.3, lambda q: per[q], lambda q: 0)
    pal = np.array([(0.72, 0.28, 0.25), (0.86, 0.72, 0.34), (0.32, 0.46, 0.68), (0.36, 0.55, 0.38), (0.90, 0.89, 0.85), (0.82, 0.53, 0.28), (0.52, 0.36, 0.58)])
    n = ids.max() + 1
    a, b = t.rng.integers(0, 7, n)[ids], t.rng.integers(0, 7, n)[ids]
    top = t.rng.uniform(0.02, 0.12, n)[ids]
    lab = (lv > 0.12) & (lv < 0.22)
    t.c = np.where(lab[..., None], pal[b], pal[a])
    t.m[:] = 0
    t.shade(-0.5 * step(0.006, 0.001, d))
    t.paint((lv < top).astype(float), (0.10, 0.10, 0.11))
    t.paint((lv > 0.285).astype(float), (0.80, 0.80, 0.78))


def f_tufted(t):
    n = 5
    u, v = (X * n) % 1 - .5, (Y * n) % 1 - .5
    r = np.minimum(np.hypot(u, v), 0.7 - np.minimum(np.hypot(np.abs(u) - .5, np.abs(v) - .5), 0.7))
    cr = np.minimum(np.abs(np.abs(u) - np.abs(v)), 0.1)
    t.h += step(0, 0.1, cr) * 0.012
    t.shade(-0.35 * step(0.05, 0.0, cr) + t.noise(0.01) * 0.03)


# ------------------------------------------------------------------ more walls: aged, patterned, modern

def spots(t, n, draw_one):
    """Call draw_one(dx, dy) for n random places; dx, dy are meters from it, wrapped."""
    for _ in range(n):
        cx, cy = t.rng.random() * t.w, t.rng.random() * t.hm
        draw_one((t.x - cx + t.w / 2) % t.w - t.w / 2, (t.y - cy + t.hm / 2) % t.hm - t.hm / 2)


def lines(size, n):
    """Distance in meters to the nearest of n evenly spaced joints. size: "x" or "y" extent."""
    axis, extent = size
    v = X if axis == "x" else Y
    return (0.5 - np.abs((v * n) % 1.0 - 0.5)) * extent / n


def lap_peeling(t):
    lap(t, 0.125, 0.010, 0.05)
    v = (Y * round(t.hm / 0.125)) % 1.0
    bare = step(0.75, 0.95, t.noise(0.22, 1.1, 0.35, 1.0) + 0.5 * v)
    t.h -= bare * 0.0008
    t.paint(bare, np.array((0.47, 0.41, 0.35)) * (1 + 0.16 * t.noise(0.03, 1.0, 0.1, 1.0)[..., None]))
    grime(t, 0.05)


def lap_cedar(t):
    n = round(t.hm / 0.125)
    lap(t, 0.125, 0.012, 0.0)
    ids = (Y * n).astype(int) * 3 + (((X + 0.31 * (Y * n).astype(int)) % 1.0) * 3).astype(int)
    t.tone(ids, 0.09, 0.03)
    wood_grain(t, ids, "x", 0.22, knots=10)


def lap_aluminum(t):
    n = round(t.hm / 0.25)
    v = (Y * n) % 1.0
    t.h += v * 0.014
    t.shade(-0.50 * step(0.07, 0.0, v) + 0.06 * step(0.92, 0.99, v) + t.noise(0.7, 2.0, 0.3, 1.0) * 0.02)
    row = (Y * n).astype(int)
    pos = t.rng.random(n)[row] * t.w
    t.shade(-0.30 * (np.abs((t.x - pos + t.w / 2) % t.w - t.w / 2) < 0.004))
    dent = step(1.9, 3.0, t.noise(0.10, 1.6))
    t.h -= dent * 0.003


def lap_beaded(t):
    lap(t, 0.15, 0.010, 0.02)
    v = (Y * round(t.hm / 0.15)) % 1.0
    bead = np.exp(-((v - 0.86) / 0.035) ** 2)
    t.h += bead * 0.004
    t.shade(0.06 * bead - 0.28 * np.exp(-((v - 0.78) / 0.02) ** 2))


def shakes_stagger(t):
    rows = 10
    per = {q: t.rng.uniform(0.07, 0.22, 14) for q in range(rows)}
    ids, _, lu, lv = courses(t, rows, 0.2, lambda q: per[q], lambda q: q * 0.41)
    wid = np.concatenate([per[q] * t.w / per[q].sum() for q in range(rows)])[ids]
    dx = np.minimum(lu, wid - lu)
    v = lv / (t.hm / rows)
    low = t.rng.uniform(0.0, 0.34, ids.max() + 1)[ids]            # ends hang at different heights
    t.h += v * 0.014 + step(low - 0.02, low + 0.02, v) * 0.004
    t.tone(ids, 0.13, 0.04)
    wood_grain(t, ids, "y", 0.20)
    t.shade(-0.45 * step(0.004, 0.001, dx) - 0.50 * step(0.06, 0.0, np.abs(v - low)))


def wavy_shingle(t):
    rows, n = 8, 5                                               # cement shingles of the 1940s
    row = (Y * rows).astype(int)
    u = (X * n + 0.5 * (row % 2)) % 1.0
    ids = row * n + (np.floor(X * n + 0.5 * (row % 2)).astype(int) % n)
    v = (Y * rows) % 1.0 + 0.045 * np.sin(u * 2 * np.pi * 3)
    t.tone(ids, 0.035, 0.01)
    t.shade(t.noise(0.012, 0.9, 1.0, 0.06) * 0.07)
    t.h += np.clip(v, 0, 1) * 0.008
    t.shade(-0.48 * step(0.10, 0.02, v) - 0.40 * step(0.012, 0.004, np.minimum(u, 1 - u)))
    grime(t, 0.04)


def hewn_logs(t):
    n = 6
    v = (Y * n) % 1.0
    row = (Y * n).astype(int)
    face = step(0.0, 0.05, v) * step(0.74, 0.69, v + 0.02 * t.noise(0.3, 1.6, 0.4, 1.0))
    t.h += face * 0.03 + t.noise(0.12, 1.2, 0.3, 1.0) * 0.003
    t.tone(row, 0.09, 0.03)
    wood_grain(t, row, "x", 0.32, knots=9)
    axe = np.abs((X * 23 + 0.35 * np.sin(Y * 40) + 0.37 * row) % 1.0 - 0.5)
    t.shade(-0.10 * step(0.06, 0.0, axe))
    t.paint(1 - face, np.array((0.70, 0.67, 0.60)) * (1 + 0.05 * t.noise(0.03)[..., None]))
    t.shade(-0.40 * np.exp(-(((v - 0.73) / 0.03) ** 2)))


def wood_slats(t):
    n = 28
    d = lines(("y", t.hm), n)
    row = (Y * n).astype(int)
    ids = row * 2 + ((X + 0.37 * row) % 1.0 > 0.5)
    t.tone(ids, 0.10, 0.04)
    wood_grain(t, ids, "x", 0.16)
    slat = step(0.006, 0.010, d)
    t.h += slat * 0.02
    t.paint(1 - slat, (0.08, 0.075, 0.07))


def cedar_boards(t):
    n = 14
    ids = (X * n).astype(int)
    t.tone(ids, 0.13, 0.05)
    wood_grain(t, ids, "y", 0.30, knots=16)
    d = lines(("x", t.w), n)
    t.h -= step(0.007, 0.002, d) * 0.008
    t.shade(-0.55 * step(0.007, 0.002, d) - 0.10 * step(0.6, 0.0, 1 - Y) * step(0.5, 1.5, t.noise(0.5, 1.2, 1, 0.2)))


def half_timber(t):
    stucco_rough(t)
    t.c[:] = t.c * 1.0
    wood = np.minimum(lines(("x", t.w), 3), lines(("y", t.hm), 1))
    slope = np.abs((X * 3) % 1.0 * t.w / 3 - ((Y * 1.0) % 1.0) * t.hm * (t.w / 3) / t.hm) * 0.8
    wood = np.where((X * 3).astype(int) == 1, np.minimum(wood, slope), wood)
    beam = step(0.085, 0.078, wood + 0.004 * t.noise(0.3, 1.5))
    dark = np.array((0.24, 0.17, 0.12)) * (1 + 0.20 * t.noise(0.05, 1.1, 0.25, 0.25)[..., None])
    t.shade(-0.25 * step(0.098, 0.084, wood) * (1 - beam))
    t.paint(beam, dark)
    t.h += beam * 0.022


def insulbrick(t):
    """Asphalt siding pressed to look like brick: old Detroit houses."""
    ids, d, _, _ = courses(t, 20, 0.1, even(t, 0.25), lambda q: (q % 2) * 0.125)
    t.tone(ids, 0.13, 0.06)
    t.shade(t.noise(0.006, 0.3) * 0.16)
    t.paint(step(0.009, 0.006, d) * 0.85, (0.16, 0.15, 0.14))
    sheet = np.minimum(lines(("y", t.hm), 5), 1.0)
    t.shade(-0.30 * step(0.006, 0.002, sheet))
    worn = step(1.5, 2.1, t.noise(0.3, 1.3))
    t.paint(worn * 0.7, (0.30, 0.28, 0.26))


def brick_english(t):
    ids, d, _, _ = courses(t, 24, 0.0675, lambda q: [1] * (16 if q % 2 else 8), lambda q: 0.0525 if q % 2 else 0.0)
    masonry(t, ids, d, 0.010, 0.007, 0.10, 0.04)


def brick_tumbled(t):
    rows = 22
    per = [t.rng.uniform(0.17, 0.24, 8) for _ in range(rows)]
    ids, d, _, _ = courses(t, rows, 0.0736, lambda q: per[q], lambda q: q * 0.113)
    d = d + 0.004 * t.noise(0.05, 1.4) - 0.002
    masonry(t, ids, d, 0.014, 0.010, 0.20, 0.09, mortar=(0.66, 0.63, 0.57), rough=0.12, edge=0.012)


def brick_soot(t):
    brick(t, 0.10, 0.04, gap=0.012, mortar=(0.30, 0.28, 0.26), rough=0.10)
    soot = step(-0.8, 1.6, t.noise(0.8, 1.5, 1, 0.4))
    t.shade(-0.42 * soot)


def brick_lime(t):
    brick(t, 0.09, 0.04, gap=0.012, mortar=(0.70, 0.68, 0.63))
    salt = step(0.5, 1.9, t.noise(0.5, 1.4, 1.0, 0.35)) * (0.6 + 0.4 * step(-1, 1, t.noise(0.02, 0.8)))
    t.paint(salt * 0.62, (0.80, 0.78, 0.74))


def brick_herringbone(t):
    herringbone(t)
    t.c[:] = 0.5
    t.m[:] = 1
    n, k = 8, 4
    gx, gy = X * n * 2, Y * n * 2
    ix, iy = np.floor(gx).astype(int), np.floor(gy).astype(int)
    m = (ix - iy) % (2 * k)
    hor = m < k
    x0, y0 = np.where(hor, ix - m, ix), np.where(hor, iy, iy - (2 * k - 1 - m))
    fx, fy = gx - x0, gy - y0
    d = np.where(hor, np.minimum(np.minimum(fx, k - fx), np.minimum(fy, 1 - fy)), np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, k - fy)))
    _, ids = np.unique(((x0 % (2 * n)) * 2 * n + (y0 % (2 * n))) * 2 + hor, return_inverse=True)
    t.h[:] = 0
    masonry(t, ids.reshape(N, N), d * t.w / (2 * n), 0.010, 0.006, 0.10, 0.04)


def brick_norman(t):
    ids, d, _, _ = courses(t, 32, 0.0625, even(t, 0.33), lambda q: (q % 3) * 0.11)
    masonry(t, ids, d, 0.012, 0.012, 0.08, 0.03, mortar=(0.36, 0.34, 0.32), edge=0.005)


def brick_banded(t):
    """Courses of pale brick every so often, as on Victorian shops and schools."""
    ids, d, _, _ = courses(t, 24, 0.0675, even(t, 0.21), lambda q: (q % 2) * 0.105)
    masonry(t, ids, d, 0.011, 0.007, 0.07, 0.02)
    row = (Y * 24).astype(int)
    pale = np.isin(row % 12, (4, 5)) | (np.isin(row % 12, (3, 6)) & (((X * 8 + 0.5 * (row % 2)).astype(int)) % 2 == 0))
    t.paint(np.where(pale & (t.m > 0.5), 0.85, 0.0), (0.74, 0.68, 0.55), 0.15)


def brick_peeling(t):
    brick(t, 0.03, 0.0, mortar=(0.5, 0.5, 0.5), rough=0.03, edge=0.006)
    t.m[:] = 1
    off = step(0.25, 0.45, t.noise(0.45, 1.2))
    ids, d, _, _ = courses(t, 24, 0.0675, even(t, 0.21), lambda q: (q % 2) * 0.105)
    red = np.array((0.47, 0.27, 0.21)) * (1 + t.rng.normal(0, 0.12, ids.max() + 1)[ids])[..., None]
    red = np.where((d < 0.006)[..., None], np.array(MORTAR), red)
    t.paint(off, red)
    t.h -= off * 0.0015


def flagstone(t):
    ids, d = voronoi(t, 34, relax=1)
    t.tone(ids, 0.15, 0.06)
    t.shade(t.noise(0.25, 1.5) * 0.06 + t.noise(0.02, 0.8) * 0.03)
    edge = d + t.noise(0.06, 1.3) * 0.004
    t.h += step(0.008, 0.020, edge) * 0.012 + t.noise(0.2, 1.6) * 0.002
    t.paint(step(0.017, 0.011, edge), MORTAR)


def cobble_rows(t):
    """Fist-sized lake stones laid in rows with a raised joint between them."""
    rows, n = 14, 15
    row = (Y * rows).astype(int)
    u = (X * n + 0.5 * (row % 2)) % 1.0 - 0.5
    ids = row * n + (np.floor(X * n + 0.5 * (row % 2)).astype(int) % n)
    v = (Y * rows) % 1.0 - 0.5
    k = rows * n
    wide, high = t.rng.uniform(0.40, 0.50, k)[ids], t.rng.uniform(0.32, 0.44, k)[ids]
    u, v = u + t.rng.uniform(-0.05, 0.05, k)[ids], v + t.rng.uniform(-0.05, 0.05, k)[ids]
    r = (np.abs(u / wide) ** 2.6 + np.abs(v / high) ** 2.6) ** (1 / 2.6) + 0.05 * t.noise(0.08, 1.4)
    up = np.clip(1 - r ** 3, 0, 1) ** 0.6
    t.tone(ids, 0.22, 0.09)
    t.shade(0.14 * up - 0.06 + t.noise(0.03) * 0.05)
    t.h += up * 0.018
    t.paint(step(0.92, 1.04, r), np.array((0.66, 0.63, 0.57)) * (1 + 0.12 * step(0.40, 0.48, np.abs(v)))[..., None])


def travertine(t):
    ids, d, _, _ = courses(t, 4, 0.6, even(t, 1.2), lambda q: (q % 2) * 0.6)
    bed = t.noise(0.5, 1.8, 0.12, 1.0)
    t.shade(0.07 * np.sin(bed * 4) + 0.03 * bed)
    pits = step(1.7, 2.3, t.noise(0.02, 0.8, 0.35, 1.0)) * step(0.0, 1.0, np.sin(bed * 4))
    t.shade(-0.38 * pits)
    t.h -= pits * 0.003 + step(0.004, 0.002, d) * 0.004
    t.tone(ids, 0.03, 0.01)
    t.shade(-0.40 * step(0.004, 0.002, d))


def marble_slab(t):
    v = np.abs(np.sin(t.noise(1.4, 2.0) * 2.2 + (X + 2 * Y) * 2 * np.pi))
    t.shade(0.08 - 0.26 * step(0.14, 0.0, v) + t.noise(0.5, 1.8) * 0.03)
    ids, d, _, _ = courses(t, 2, 1.2, even(t, 1.2), lambda q: 0)
    t.tone(ids, 0.02)
    t.h -= step(0.005, 0.002, d) * 0.006
    t.shade(-0.50 * step(0.005, 0.002, d))


def boulders(t):
    """Split Michigan fieldstone: big, many-coloured, with a wide pale joint."""
    ids, d = voronoi(t, 30, relax=2)
    n = ids.max() + 1
    kinds = np.array([(0.52, 0.50, 0.48), (0.60, 0.46, 0.40), (0.40, 0.40, 0.42), (0.62, 0.56, 0.46), (0.48, 0.42, 0.38), (0.66, 0.62, 0.58)])
    t.c = kinds[t.rng.integers(0, len(kinds), n)][ids] * (1 + 0.10 * t.noise(0.03, 0.8) + 0.08 * t.noise(0.25, 1.5))[..., None]
    t.m[:] = 0.35
    e = d + t.noise(0.08, 1.4) * 0.006
    t.h += np.sqrt(np.clip(1 - (1 - np.clip((e - 0.012) / 0.06, 0, 1)) ** 2, 0, 1)) * 0.035
    t.paint(step(0.022, 0.014, e), (0.68, 0.66, 0.61))


def stucco_swirl(t):
    """Trowel strokes in arcs."""
    best = np.zeros((N, N))

    def arc(dx, dy):
        r = np.hypot(dx, dy)
        ins = step(0.24, 0.20, r)
        ridge = 0.5 + 0.5 * np.cos(r * 2 * np.pi / 0.030)
        best[:] = np.where(ins > 0.5, ridge, best)
    spots(t, 90, arc)
    t.h += best * 0.0020
    t.shade((best - 0.5) * 0.09 + t.noise(0.6, 1.8) * 0.03)


def stucco_stained(t):
    stucco_smooth(t)
    run = np.clip(t.noise(0.35, 1.3, 1.0, 0.08), 0, 2.5)
    t.shade(-0.11 * run - 0.05 * np.clip(t.noise(0.9, 1.8), 0, 2))
    c = crackle(t, 7, 0.004)
    t.shade(-0.35 * c)


def pebble_dash(t):
    ids, d = voronoi(t, 4200, relax=0)
    t.tone(ids, 0.20, 0.05)
    r = np.clip(d / 0.007, 0, 1)
    t.h += r * 0.005
    t.shade(0.20 * r - 0.14 + t.noise(0.6, 1.7) * 0.03)


def cmu_painted(t):
    ids, d, _, _ = courses(t, 10, 0.2, even(t, 0.4), lambda q: (q % 2) * 0.2)
    t.shade(t.noise(0.010, 0.6) * 0.03)
    j = step(0.010, 0.003, d)
    t.h -= j * 0.004
    t.shade(-0.20 * j)
    t.paint(step(2.0, 2.2, t.noise(0.15, 1.2)), (0.52, 0.51, 0.49))
    grime(t, 0.03)


def block_smooth(t):
    """The painted block of every school corridor: many coats of gloss paint, so the pores are nearly filled."""
    ids, d, _, _ = courses(t, 10, 0.2, even(t, 0.4), lambda q: (q % 2) * 0.2)
    t.tone(ids, 0.022, 0.006)
    n = t.noise(0.012, 0.8)
    t.h += n * 0.00022
    t.shade(n * 0.010 + t.noise(0.5, 1.6) * 0.018)
    j = step(0.011, 0.002, d)
    t.h -= j * 0.0035
    t.shade(-0.15 * j)
    pore = step(1.9, 2.5, t.noise(0.016, 0.9)) * (1 - j)
    t.h -= pore * 0.0008
    t.shade(-0.06 * pore)


def cmu_fluted(t):
    ids, d, _, _ = courses(t, 10, 0.2, even(t, 0.4), lambda q: 0)
    u = (X * t.w / 0.1) % 1.0
    p = step(0.08, 0.20, u) * step(0.92, 0.80, u)
    n = t.noise(0.03, 1.0)
    t.h += p * (0.03 + 0.004 * n)
    t.shade(0.12 * p - 0.10 + p * n * 0.10)
    t.tone(ids, 0.05, 0.01)
    t.shade(-0.30 * step(0.006, 0.002, lines(("y", t.hm), 10)))


def cmu_stack(t):
    ids, d, _, _ = courses(t, 10, 0.2, even(t, 0.4), lambda q: 0)
    t.shade(t.noise(0.008, 0.5) * 0.05)
    masonry(t, ids, d, 0.010, 0.006, 0.06, 0.02, mortar=(0.50, 0.49, 0.47), rough=0.05)


def concrete_ribbed(t):
    u, n = ribs(t, 0.125, 0.04, lambda u: step(0.10, 0.30, u) * step(0.90, 0.70, u))
    broken = t.noise(0.05, 1.0)
    p = step(0.10, 0.30, u) * step(0.90, 0.70, u)
    t.h += p * broken * 0.004
    t.shade(0.12 * p - 0.12 + p * broken * 0.09)
    t.shade(-0.08 * np.clip(t.noise(0.5, 1.4, 1, 0.12), 0, 2))


def fiber_cement(t):
    ids, d, _, _ = courses(t, 3, 1.0, even(t, 1.5), lambda q: (q % 2) * 0.75)
    t.tone(ids, 0.055)
    t.shade(t.noise(0.01, 0.8, 0.2, 1.0) * 0.02 + t.noise(0.9, 1.8) * 0.02)
    j = step(0.008, 0.005, d)
    t.h -= j * 0.012
    t.shade(-0.70 * j)
    rivet = np.hypot((t.x + 0.05) % 0.375 - 0.05, (t.y + 0.05) % 0.5 - 0.05)
    t.shade(-0.30 * step(0.009, 0.006, rivet))
    t.h += step(0.009, 0.006, rivet) * 0.002


def corten(t):
    ids, d, _, _ = courses(t, 2, 1.2, even(t, 0.8), lambda q: 0)
    a, b, g = t.noise(0.5, 1.5, 1.0, 0.35), t.noise(0.06, 1.1), t.noise(0.012, 0.6)
    k = np.clip(0.5 + 0.22 * a + 0.13 * b, 0, 1)[..., None]
    t.c = (np.array((0.27, 0.17, 0.13)) * (1 - k) + np.array((0.50, 0.31, 0.21)) * k) * (1 + 0.07 * g)[..., None]
    t.m[:] = 0.0
    t.tone(ids, 0.05, 0.01)
    t.h += g * 0.0003 - step(0.006, 0.003, d) * 0.010
    t.shade(-0.65 * step(0.006, 0.003, d))


def wood_cladding(t):
    """Wood-look panels between thin dark joints."""
    n = 12
    row = (Y * n).astype(int)
    ids = row * 2 + ((X + (row % 2) * 0.5) % 1.0 > 0.5)
    t.tone(ids, 0.15, 0.06)
    wood_grain(t, ids, "x", 0.24, knots=8)
    d = np.minimum(lines(("y", t.hm), n), np.abs(((X + (row % 2) * 0.5) % 0.5) - 0.0) * t.w)
    t.h -= step(0.006, 0.003, d) * 0.006
    t.shade(-0.65 * step(0.006, 0.003, d))


def metal_diamond(t):
    n = 8
    a, b = (X + Y) * n, (X - Y) * n
    ids = (np.floor(a).astype(int) % n) * n + np.floor(b).astype(int) % n
    u, v = a % 1.0, b % 1.0
    t.tone(ids, 0.08, 0.01)
    fold = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    t.h += (u - v) * 0.004 + step(0.03, 0.07, fold) * 0.003
    t.shade(-0.38 * step(0.045, 0.02, fold) + 0.10 * (u - v) + t.noise(0.5, 1.8) * 0.03)


def glass_block(t):
    ids, d, lu, lv = courses(t, 8, 0.2, even(t, 0.2), lambda q: 0)
    t.tone(ids, 0.05)
    r = np.hypot(lu - 0.1, lv - 0.1)
    wave = 0.5 + 0.5 * np.cos(lu * 2 * np.pi / 0.033 + 2.5 * np.sin(lv * 26))
    t.shade(0.10 * wave - 0.10 + 0.22 * step(0.05, 0.02, np.abs(d - 0.022)) - 1.2 * np.clip(r - 0.06, 0, 1))
    t.h += step(0.004, 0.03, d) * 0.012
    t.paint(step(0.008, 0.005, d), (0.80, 0.80, 0.77))


# ------------------------------------------------------------------ more roofs

def shingle_blend(t):
    roof_tabs(t, 0.12, 0.12, 0.33)
    row = (Y * 14).astype(int)
    pick = (np.floor(X * 11 + row * 0.43).astype(int) % 11) + row * 11
    r = t.rng.random(pick.max() + 1)[pick]
    t.c *= np.array([(1.16, 1.04, 0.92), (0.78, 0.80, 0.84), (1.04, 0.93, 0.87), (1.0, 1.0, 1.0)])[np.clip((r * 4).astype(int), 0, 3)]


def shingle_worn(t):
    roof_tabs(t, 0.15, 0.28, 0.32)
    bald = step(0.6, 1.5, t.noise(0.4, 1.3))
    t.paint(bald * 0.5, (0.30, 0.29, 0.28))
    row, col = (Y * 14).astype(int), (X * 8).astype(int)
    gone = t.rng.random((14, 8))[row, col] < 0.05
    t.paint(gone.astype(float), np.array((0.20, 0.18, 0.17)) * (1 + 0.08 * t.noise(0.02))[..., None])
    t.h -= gone * 0.006
    t.shade(-0.08 * np.clip(t.noise(0.6, 1.4, 1, 0.15), 0, 2))


def slate_mixed(t):
    rows = 10
    ids, _, lu, lv = courses(t, rows, 0.2, even(t, 0.25), lambda q: (q % 2) * 0.125)
    dx, v = np.minimum(lu, 0.25 - lu), lv / 0.2
    kinds = np.array([(0.96, 1.0, 1.05), (1.05, 0.97, 1.01), (0.96, 1.04, 0.98), (0.80, 0.82, 0.85), (1.09, 1.01, 0.94)])
    t.c *= kinds[t.rng.integers(0, 5, ids.max() + 1)][ids]
    t.tone(ids, 0.10)
    t.shade(t.noise(0.08, 1.2, 1, 0.5) * 0.06)
    t.h += v * 0.008
    t.shade(-0.5 * step(0.08, 0.01, v) - 0.45 * step(0.004, 0.001, dx))


def roof_rib(t):
    n = 9
    u = (X * n) % 1.0
    rib = step(0.10, 0.05, np.abs(u - 0.5))
    small = step(0.035, 0.015, np.abs((X * n * 3) % 1.0 - 0.5)) * (1 - rib)
    t.h += rib * 0.022 + small * 0.004
    t.shade(0.10 * rib - 0.30 * step(0.17, 0.09, np.abs(u - 0.5)) * (1 - rib) + t.noise(0.7, 1.8, 1, 0.25) * 0.035)
    screw = np.hypot((u - 0.5) * t.w / n, (t.y + 0.25) % 0.5 - 0.25)
    t.shade(-0.45 * step(0.009, 0.006, screw))


def roof_copper(t):
    standing_seam(t)
    k = np.clip(0.88 + 0.16 * t.noise(0.6, 1.4, 1, 0.3) + 0.05 * t.noise(0.05), 0, 1)[..., None]
    lum = t.c.mean(-1, keepdims=True) * 2
    t.c = (np.array((0.36, 0.24, 0.17)) * (1 - k) + np.array((0.42, 0.62, 0.54)) * k) * lum
    t.m[:] = 0.0


def roof_stained(t):
    membrane(t, 1.5, 0.3)
    pond = t.noise(1.8, 2.0)
    t.shade(-0.20 * step(0.5, 1.1, pond) - 0.18 * step(0.10, 0.0, np.abs(pond - 0.8)))
    t.paint(step(1.6, 2.4, t.noise(0.3, 1.3)) * 0.4, (0.28, 0.30, 0.20))


# ------------------------------------------------------------------ more rooms

def wp_scallop(t):
    paper(t)
    n = 6
    out = np.zeros((N, N))
    for q in range(2 * n + 2):
        cy = q / (2 * n)
        cx = (np.round(X * n - 0.5 * (q % 2)) + 0.5 * (q % 2)) / n
        for off in (-1, 0):
            d = np.hypot((X - cx) * n, (Y - cy - off) * n) * 2
            ins = (d < 1) & (Y - cy - off <= 0)
            out = np.where(ins, step(0.86, 0.90, d) + step(0.10, 0.06, np.abs(d - 0.62)) * 0.6, out)
    motif(t, np.clip(out, 0, 1), 0.34)


def wp_diamonds(t):
    paper(t)
    a, b = (X * 5 + Y * 4) % 1.0, (X * 5 - Y * 4) % 1.0
    d = np.minimum(np.minimum(a, 1 - a), np.minimum(b, 1 - b))
    t.shade(np.where((np.floor(X * 5 + Y * 4) + np.floor(X * 5 - Y * 4)) % 2 == 0, -0.12, 0.06))
    motif(t, step(0.05, 0.03, d), 0.30)
    motif(t, step(0.30, 0.33, d), -0.22)


def wp_ferns(t):
    paper(t)

    def fern(d, s, ox, oy):
        rng = np.random.default_rng(4)
        for k in range(7):
            x, y, a = ox + rng.random() * s, oy + rng.random() * s, -np.pi / 2 + rng.uniform(-0.5, 0.5)
            for q in range(9):
                px, py = x + np.cos(a) * s * 0.035 * q, y + np.sin(a) * s * 0.035 * q
                size = s * 0.10 * (1 - q / 10)
                leaf(d, px, py, a + 1.0, size, size * 0.16)
                leaf(d, px, py, a - 1.0, size, size * 0.16)
    motif(t, canvas(fern), -0.26)


def chevron_floor(t):
    n, rows = 4, 12
    u = X * n
    side = u % 1.0
    v = (Y * rows + np.abs(side - 0.5) * 3) % rows
    ids = (np.floor(v).astype(int) * 2 + (side > 0.5)) + 2 * rows * np.floor(u).astype(int)
    t.tone(ids, 0.10, 0.03)
    wood_grain(t, ids, "x", 0.16)
    d = np.minimum(np.minimum(v % 1.0, 1 - v % 1.0) * t.hm / rows * 0.8, np.minimum(np.abs(side - 0.5), np.minimum(side, 1 - side)) * t.w / n)
    t.shade(-0.50 * step(0.0025, 0.001, d))


def brick_floor(t):
    ids, d, _, _ = courses(t, 16, 0.1, even(t, 0.2), lambda q: (q % 2) * 0.1)
    masonry(t, ids, d, 0.006, 0.003, 0.13, 0.05, mortar=(0.42, 0.39, 0.35), rough=0.08)
    grime(t, 0.08, 0.6)


def cement_tile(t):
    """Patterned tiles: a star over each group of four."""
    n = 6
    u, v = np.abs((X * n) % 1.0 - 0.5), np.abs((Y * n) % 1.0 - 0.5)
    r, a = np.hypot(u, v), np.arctan2(v, u)
    star = r < 0.24 + 0.10 * np.cos(a * 4)
    ring = np.abs(r - 0.42) < 0.045
    corner = np.hypot(0.5 - u, 0.5 - v) < 0.17
    t.shade(0.25)
    t.paint(star.astype(float), (0.26, 0.33, 0.40))
    t.paint(ring.astype(float), (0.55, 0.36, 0.26))
    t.paint(corner.astype(float), (0.26, 0.33, 0.40))
    d = np.minimum(lines(("x", t.w), 2 * n), lines(("y", t.hm), 2 * n))
    t.shade(t.noise(0.3, 1.5) * 0.04 - 0.35 * step(0.002, 0.001, d))


def carpet_persian(t):
    u, v = (X * 2) % 1 - 0.5, (Y * 2) % 1 - 0.5
    r, a = np.hypot(u, v), np.arctan2(v, u)
    navy, gold, cream = (0.16, 0.18, 0.28), (0.66, 0.52, 0.30), (0.76, 0.70, 0.58)
    edge = np.maximum(np.abs(u), np.abs(v))
    t.paint((edge > 0.40).astype(float), navy)
    t.paint((np.abs(edge - 0.39) < 0.012).astype(float), gold)
    t.paint(((edge > 0.42) & (((u + v) * 14) % 1 < 0.35)).astype(float), gold)
    t.paint((r < 0.27 + 0.03 * np.cos(a * 8)).astype(float), navy)
    t.paint((r < 0.20 + 0.03 * np.cos(a * 8 + np.pi)).astype(float), cream)
    t.paint((r < 0.13 + 0.03 * np.cos(a * 8)).astype(float), (0.48, 0.18, 0.15))
    t.paint(((edge < 0.38) & (r > 0.32) & ((np.sin(u * 60) * np.sin(v * 60)) > 0.45)).astype(float), gold)
    pile(t, 0.09)


def coffered(t):
    d = np.minimum(lines(("x", t.w), 2), lines(("y", t.hm), 2))
    beam = step(0.10, 0.095, d)
    wood_grain(t, None, "x", 0.10)
    t.h += beam * 0.05 + step(0.13, 0.10, d) * 0.02
    t.shade(0.06 * beam - 0.38 * step(0.16, 0.10, d) * (1 - beam) - 0.06 * (1 - beam))


# ------------------------------------------------------------------ apartment buildings: shabby, ordinary, fancy

def blob(t, size, share, beta=1.4, edge=0.10, ax=1.0, ay=1.0):
    """Irregular patches that cover about `share` of the texture, 0 to 1."""
    n = t.noise(size, beta, ax, ay)
    at = np.quantile(n, 1 - share)
    return step(at - edge, at + edge, n)


def brick_patched(t):
    """Brick somebody mended with what was at hand: pale new bricks, smeared mortar, a crack down the joints."""
    ids = brick(t, 0.09, 0.04, gap=0.013, mortar=(0.50, 0.47, 0.42), rough=0.05, edge=0.006)
    cx, cy = t.x - t.w * 0.68, t.y - t.hm * 0.30
    new = (np.abs(cx) < 0.36) & (np.abs(cy) < 0.27)
    new = (np.bincount(ids.ravel(), new.ravel(), ids.max() + 1) / np.bincount(ids.ravel()) > 0.5)[ids]
    t.paint((new & (t.m > 0.5)).astype(float), (0.74, 0.62, 0.50), 0.0)
    smear = blob(t, 0.5, 0.10) * (1 - new)
    t.paint(smear * 0.85, (0.62, 0.60, 0.56))
    n = 18
    row = (Y * n).astype(int)
    x = 0.20 + 0.02 * np.array([0, 1, 2, 3, 4, 5, 5, 4, 5, 6, 7, 7, 0, 0, 0, 0, 0, 0])[row]
    d = np.minimum(np.abs(X - x) * t.w, np.where((X > x - 0.02) & (X < x + 0.02), np.minimum((Y * n) % 1, 1 - (Y * n) % 1) * t.hm / n, 1))
    t.paint(step(0.014, 0.008, d) * (row < 12), (0.14, 0.12, 0.11))


def siding_broken(t):
    """Vinyl siding with pieces torn off down to the tar paper and the boards."""
    lap(t, 0.2, grain=0.0)
    n = round(t.hm / 0.2)
    row = (Y * n).astype(int)
    for r, x0, x1 in ((3, 0.10, 0.37), (4, 0.17, 0.29), (15, 0.56, 0.74)):
        u = X + 0.012 * np.sin(Y * n * 2 * np.pi * 1.5 + r)
        k = (row == r % n) & (u > x0) & (u < x1)
        t.paint(k.astype(float), (0.20, 0.19, 0.19), 0.0)
        t.paint((k & (r % 3 == 2) & (np.abs(u - (x0 + x1) / 2) < 0.12)).astype(float), (0.58, 0.44, 0.29), 0.0)
        t.paint((k & (((Y * n) % 1) < 0.14)).astype(float), (0.10, 0.10, 0.10), 0.0)
    crack = step(0.006, 0.003, np.abs((X - 0.78) * t.w + 0.03 * np.sin(Y * n * 9))) * np.isin(row, (9, 10))
    t.paint(crack, (0.22, 0.21, 0.20))


def concrete_spalled(t):
    """Painted concrete that fell off over the rusty bars, with rust running down."""
    t.shade(t.noise(1.2, 1.8) * 0.02)
    off = blob(t, 1.0, 0.07, 1.9, 0.05)
    rim = ndimage.maximum_filter(off, 13, mode="wrap") - off
    t.paint(off, (0.42, 0.39, 0.35))
    t.shade(-0.22 * rim)
    bars = np.minimum(lines(("x", t.w), 9), 1)
    t.paint(step(0.014, 0.010, bars) * (off > 0.5), (0.46, 0.22, 0.11))
    run = np.zeros((N, N))
    for k in range(1, 90, 3):
        run = np.maximum(run, np.roll(off * (step(0.030, 0.020, bars)), k, 0) * (1 - k / 90))
    t.paint(step(0.2, 0.5, run) * (off < 0.5) * 0.8, (0.56, 0.35, 0.21))


def wall_stained(t):
    """A painted wall under a leaking roof: brown rings, a hole somebody filled and never painted."""
    n = t.noise(1.2, 2.2)
    a, b = np.quantile(n, 0.87), np.quantile(n, 0.90)
    t.paint((n > a) * 0.75, (0.58, 0.49, 0.35), 0.35)
    t.paint((n > b) * 0.9, (0.66, 0.59, 0.46), 0.4)
    for x, y, w, h in ((0.24, 0.66, 0.30, 0.20), (0.70, 0.86, 0.16, 0.13)):
        k = (np.abs(t.x - x * t.w) < w / 2 + 0.01 * np.sin(t.y * 40)) & (np.abs(t.y - y * t.hm) < h / 2 + 0.01 * np.sin(t.x * 46))
        t.paint(k.astype(float), (0.80, 0.79, 0.75), 0.0)


def wp_peeling(t):
    """Striped paper that hangs in rags, with older paper and plaster behind it."""
    n = 14
    t.shade(np.where((X * n) % 1 < 0.42, -0.17, 0.04))
    for k in range(7):
        for q in range(5):
            r = np.hypot((X * 7 - k - 0.21), (Y * 5 - q - 0.5 * (k % 2) + 0.5) % 5 - 0.5)
            t.paint((r < 0.13).astype(float), (0.62, 0.44, 0.38), 0.3)
    off = blob(t, 0.9, 0.13, 1.9, 0.03, 1.5, 0.7)
    under = np.roll(ndimage.minimum_filter(off, 21, mode="wrap"), 5, 0)
    curl = np.roll(off, 7, 0) * (1 - off)
    t.paint(off, (0.70, 0.62, 0.47), 0.0)
    t.paint(under, (0.80, 0.77, 0.71), 0.0)
    t.paint(curl, (0.88, 0.85, 0.78), 0.0)


def carpet_worn(t):
    """Trodden flat along the middle, with spills nobody cleaned."""
    path = step(0.10, 0.04, np.abs(X - 0.5 + 0.05 * np.sin(Y * 2 * np.pi)) - 0.16)
    t.shade(0.17 * path)
    for size, share, dark in ((0.5, 0.07, -0.34), (0.25, 0.04, -0.20)):
        t.shade(dark * blob(t, size, share, 1.8, 0.03))
    t.paint(blob(t, 0.18, 0.008, 1.8, 0.02), (0.15, 0.13, 0.12))


def lino_torn(t):
    """Sheet flooring printed like tiles, torn down to the glue and the boards."""
    i, j = (X * 9).astype(int), (Y * 9).astype(int)
    u, v = (X * 9) % 1 - .5, (Y * 9) % 1 - .5
    t.shade(np.where((i + j) % 2 == 0, 0.10, -0.12))
    t.paint((np.hypot(u, v) < 0.17).astype(float), (0.46, 0.33, 0.24), 0.3)
    off = blob(t, 0.9, 0.09, 1.9, 0.03)
    t.paint(off, (0.32, 0.26, 0.20), 0.0)
    d = lines(("x", t.w), 12)
    boards = ndimage.minimum_filter(off, 25, mode="wrap")
    t.paint(boards, (0.55, 0.42, 0.28), 0.0)
    t.paint(boards * step(0.006, 0.003, d), (0.20, 0.15, 0.11), 0.0)


def vct_broken(t):
    """Hall tiles in two colours with cracked and missing ones."""
    ids, d, _, _ = courses(t, 6, 0.305, even(t, 0.305), lambda q: 0)
    i, j = (X * 6).astype(int), (Y * 6).astype(int)
    t.shade(np.where((i + j) % 2 == 0, 0.10, -0.13))
    r = t.rng.random(36)[ids]
    t.paint(np.isin(ids, (8, 9, 27)).astype(float), (0.27, 0.24, 0.21), 0.0)
    c = crackle(t, 22, 0.005) * ((r < 0.45) & ~np.isin(ids, (8, 9, 27)))
    t.shade(-0.45 * c - 0.38 * step(0.004, 0.002, d))


def brick_soldier(t):
    """Two colours of brick with a course standing on end, as builders did in the seventies."""
    rows = 24
    ids, d, _, _ = courses(t, rows, 0.0675, even(t, 0.21), lambda q: (q % 2) * t.w / 8 / 2)
    row = (Y * rows).astype(int)
    band = (row >= 9) & (row <= 11)
    n = 24
    dx = np.minimum((X * n) % 1, 1 - (X * n) % 1) * t.w / n
    yb = (Y * rows - 9) / 3
    dy = np.minimum(yb, 1 - yb) * 3 * t.hm / rows
    ids = np.where(band, ids.max() + 1 + (X * n).astype(int), ids)
    d = np.where(band, np.minimum(dx, np.abs(dy)), d)
    masonry(t, ids, d, 0.011, 0.007, 0.07, 0.02)
    t.shade(np.where(band & (t.m > 0.5), -0.24, 0))


def vinyl_shake(t):
    """Vinyl made to look like cedar: straight rows, every piece the same width but one."""
    rows = 10
    ids, _, lu, lv = courses(t, rows, 0.2, lambda q: [1, 1.5, 0.8, 1.2, 1, 0.7, 1.4, 1.1, 0.9, 1.3, 1.1, 0.8, 1.4, 1, 1.2, 0.7, 1.3, 0.9], lambda q: q * 0.77)
    v = lv / (t.hm / rows)
    t.tone(ids, 0.035, 0.0)
    e = ndimage.gaussian_gradient_magnitude(ids.astype(float), 0.5, mode="wrap") > 0.05
    t.shade(-0.34 * step(0.13, 0.03, v) - 0.10 * (e & (v > 0.13)))


def stone_veneer(t):
    """Cast stone as it is glued to the foot of a new building: few sizes, deep dry joints."""
    rows = 14
    hs = np.array([1, 2, 1, 1, 2, 1, 2, 1, 1, 2, 1, 1, 2, 1], float)
    w = [[3, 5, 2, 4], [4, 3, 6], [2, 5, 3, 4], [6, 3, 4], [3, 4, 4, 2]]
    ids, d, _, _ = courses(t, rows, hs, lambda q: w[q % 5], lambda q: q * 0.53)
    t.tone(ids, 0.17, 0.05)
    t.paint(step(0.009, 0.005, d), (0.20, 0.19, 0.18))


def wainscot(t):
    """Boxes of moulding on a painted wall, for halls."""
    u, v = np.abs((X * 2) % 1 - 0.5) * t.w / 2, np.abs(Y - 0.5) * t.hm
    q = np.maximum(u - t.w / 4, v - t.hm / 2)
    for a, k in ((-0.085, -0.26), (-0.098, 0.13), (-0.111, -0.17)):
        t.shade(k * (np.abs(q - a) < 0.0075))
    t.shade(0.045 * (q > -0.08))


def carpet_fleck(t):
    """The beige cut pile of rented rooms: flecks of two other browns."""
    ids, _ = voronoi(t, 900, relax=0)
    r = t.rng.random(ids.max() + 1)[ids]
    t.shade(np.where(r < 0.13, -0.24, np.where(r > 0.88, 0.17, 0)))


def carpet_hall(t):
    """A patterned hall carpet: small diamonds in a net."""
    u, v = np.abs((X * 5) % 1 - 0.5), np.abs((Y * 5) % 1 - 0.5)
    net = np.abs(u + v - 0.5) < 0.055
    t.paint(net.astype(float), (0.64, 0.54, 0.36), 0.0)
    t.shade(-0.26 * (u + v < 0.18))
    t.paint((np.maximum(u, v) > 0.455) * 1.0, (0.64, 0.54, 0.36), 0.0)


def plank_vinyl(t):
    """Gray vinyl planks, as every renovated flat has them."""
    planks(t, 0.15, (0.9, 1.3), 0.10, 0.07, 0.015, gap=0.004)


def lino_mosaic(t):
    """Sheet flooring for kitchens: octagons with small dark squares between them."""
    u, v = np.abs((X * 8) % 1 - 0.5), np.abs((Y * 8) % 1 - 0.5)
    dot = u + v > 0.80
    t.paint(dot.astype(float), (0.33, 0.36, 0.38), 0.25)
    line = (np.maximum(u, v) > 0.47) & ~dot | (np.abs(u + v - 0.79) < 0.035)
    t.shade(-0.24 * line)
    i, j = (X * 8).astype(int), (Y * 8).astype(int)
    t.shade(0.06 * (((i * 3 + j * 5) % 7) < 2))


def panel_mix(t):
    """Big boards of three shades with open joints between them, the look of every new "luxury" building."""
    ids, d, _, _ = courses(t, 4, [0.6, 0.9, 0.45, 0.85], lambda q: [[2, 1], [1, 2.2], [1.4, 1.4], [0.8, 2]][q], lambda q: [0, 0.9, 0.3, 1.7][q])
    shade = np.array([0.14, -0.05, -0.20, 0.10, 0.02, -0.12, 0.16, -0.03])
    t.shade(shade[ids % 8])
    t.paint(step(0.016, 0.010, d), (0.13, 0.13, 0.14))


def brick_long(t):
    """Long thin bricks, dark joints, no two rows alike."""
    rows = 36
    per = [t.rng.uniform(0.36, 0.60, 5) for _ in range(rows)]
    ids, d, _, _ = courses(t, rows, 0.055, lambda q: per[q], lambda q: t.rng.random() * 0 + q * 0.317)
    masonry(t, ids, d, 0.010, 0.006, 0.15, 0.03, mortar=(0.20, 0.19, 0.18), rough=0.0)


def metal_fins(t):
    """Folded metal in ribs of three widths."""
    e = np.cumsum([0, 3, 1, 2, 1, 3, 2, 1, 1, 2, 1, 3, 1, 2, 1])
    e = e / e[-1]
    k = np.clip(np.searchsorted(e, X, side="right") - 1, 0, len(e) - 2)
    out = k % 2 == 0
    d = np.minimum(X - e[k], e[k + 1] - X) * t.w
    t.shade(np.where(out, 0.10, -0.24))
    t.shade(-0.40 * (step(0.012, 0.006, d) * ~out) + 0.14 * (step(0.012, 0.006, d) * out))


def slat_wall(t):
    """Narrow oak battens on black felt, floor to ceiling."""
    n = 26
    x = (X * n) % 1
    ids = (X * n).astype(int)
    t.tone(ids, 0.07, 0.03)
    t.shade(0.12 * step(0.22, 0.14, x))
    t.paint(step(0.60, 0.63, x), (0.09, 0.085, 0.08))


def wp_botanic(t):
    """Large pale leaves over a dark wall."""
    def f(d, s, ox, oy):
        rng = np.random.default_rng(5)
        for k in range(9):
            x, y = ox + (k % 3 + 0.2 + rng.random() * 0.6) / 3 * s, oy + (k // 3 + 0.2 + rng.random() * 0.6) / 3 * s
            a = rng.random() * 6.28
            for q in range(5):
                leaf(d, x, y, a + (q - 2) * 0.42, s * (0.21 - 0.02 * abs(q - 2)), s * 0.034)
    m = canvas(f)
    t.shade(-0.10)
    motif(t, m, 0.55)

    def g(d, s, ox, oy):
        rng = np.random.default_rng(8)
        for k in range(10):
            x, y, a = ox + rng.random() * s, oy + rng.random() * s, rng.random() * 6.28
            for q in range(3):
                leaf(d, x, y, a + (q - 1) * 0.55, s * 0.11, s * 0.017)
    t.paint(canvas(g) * (1 - m), (0.70, 0.56, 0.32), 0.0)


def tile_marble(t):
    """Marble in long tiles with gray veins, thin joints."""
    ids, d, _, _ = courses(t, 4, 0.45, even(t, 0.9), lambda q: (q % 2) * 0.45)
    s = t.rng.uniform(-3, 3, ids.max() + 1)[ids]
    vein = np.abs(np.sin(np.pi * (2 * X + Y) + t.noise(0.9, 1.8) * 0.8 + s))
    t.tone(ids, 0.025)
    t.shade(-0.24 * step(0.06, 0.03, vein) - 0.09 * step(0.20, 0.14, vein))
    t.paint(step(0.0035, 0.002, d), (0.52, 0.50, 0.47))


def oak_pale(t):
    """Very wide pale planks with a dark edge."""
    planks(t, 0.24, (1.6, 2.6), 0.085, 0.05, 0.02, knots=5, gap=0.005)


def carpet_waves(t):
    """Broad waves in three shades, for the halls of new buildings."""
    v = (Y * 4 + 0.35 * np.sin(X * 2 * np.pi) + 0.16 * np.sin(X * 4 * np.pi + 1)) % 1
    t.shade(np.where(v < 0.36, -0.27, np.where(v < 0.62, 0.0, 0.16)))
    t.paint((np.abs(v - 0.64) < 0.03).astype(float), (0.72, 0.60, 0.38), 0.0)


# ------------------------------------------------------------------ the pool

# name, function, width and height in meters, roughness
GROUPS = [
    ("SIDING", [
        ("LAP_WIDE", lap_wide, 2, 2, .75), ("LAP_NARROW", lap_narrow, 2, 2, .75), ("LAP_DUTCH", lap_dutch, 2, 1.84, .7),
        ("BOARD_BATTEN", board_batten, 2, 2, .8), ("GROOVE_PANEL", groove_panel, 2, 2, .85), ("SHAKES", shakes, 2, 1.98, .9),
        ("FISH_SCALE", fish_scale, 1.5, 1.5, .8), ("LOGS", logs, 2, 2, .85), ("BARN_BOARD", barn_board, 2, 2, .92), ("SHIPLAP", shiplap, 2, 1.95, .75),
        ("LAP_PEELING", lap_peeling, 2.5, 2.5, .9), ("LAP_CEDAR", lap_cedar, 2.5, 2.5, .8), ("LAP_ALUMINUM", lap_aluminum, 2, 2, .5), ("LAP_BEADED", lap_beaded, 1.8, 1.8, .75),
        ("SHAKES_STAGGER", shakes_stagger, 2, 2, .9), ("WAVY_SHINGLE", wavy_shingle, 1.5, 1.8, .85), ("HEWN_LOGS", hewn_logs, 2.4, 2.1, .9),
        ("WOOD_SLATS", wood_slats, 2, 1.96, .7), ("CEDAR_BOARDS", cedar_boards, 2, 2.4, .8), ("HALF_TIMBER", half_timber, 2.7, 1.6, .92),
        ("INSULBRICK", insulbrick, 2, 2, .95)]),
    ("MASONRY", [
        ("BRICK", brick_running, 1.68, 1.62, .9), ("BRICK_BLEND", brick_blend, 1.68, 1.62, .9), ("BRICK_OLD", brick_old, 1.68, 1.62, .95),
        ("BRICK_PAINTED", brick_painted, 1.68, 1.62, .8), ("BRICK_COMMON", brick_common, 1.68, 2.025, .9), ("BRICK_FLEMISH", brick_flemish, 1.92, 2.025, .9),
        ("BRICK_STACK", brick_stack, 2, 2, .85), ("BRICK_ROMAN", brick_roman, 2, 2, .85), ("BRICK_WHITEWASH", brick_whitewash, 1.68, 1.62, .9),
        ("BRICK_IRONSPOT", brick_ironspot, 1.68, 1.62, .7), ("BRICK_GLAZED", brick_glazed, 1.8, 2, .35),
        ("FIELDSTONE", fieldstone, 2.4, 2.4, .92), ("COBBLE", cobble, 2, 2, .85), ("ASHLAR", ashlar_large, 2.4, 2, .85),
        ("ASHLAR_RANDOM", ashlar_random, 2.4, 2.2, .92), ("LEDGESTONE", ledgestone, 2, 2, .92), ("SANDSTONE", sandstone, 2.8, 2.1, .92),
        ("GRANITE", granite, 2.4, 2.4, .3), ("RUSTICATED", limestone_rusticated, 2.4, 2.4, .85),
        ("BRICK_ENGLISH", brick_english, 1.68, 1.62, .9), ("BRICK_TUMBLED", brick_tumbled, 1.68, 1.62, .95), ("BRICK_SOOT", brick_soot, 1.68, 1.62, .95),
        ("BRICK_LIME", brick_lime, 1.68, 1.62, .95), ("BRICK_HERRINGBONE", brick_herringbone, 1.2, 1.2, .9), ("BRICK_NORMAN", brick_norman, 1.98, 2, .85),
        ("BRICK_BANDED", brick_banded, 1.68, 1.62, .9), ("BRICK_PEELING", brick_peeling, 1.68, 1.62, .9), ("FLAGSTONE", flagstone, 2.4, 2.4, .9),
        ("COBBLE_ROWS", cobble_rows, 2.1, 1.82, .85), ("TRAVERTINE", travertine, 2.4, 2.4, .6), ("MARBLE_SLAB", marble_slab, 2.4, 2.4, .25),
        ("BOULDERS", boulders, 2.6, 2.6, .92)]),
    ("PANEL", [
        ("STUCCO", stucco_smooth, 2, 2, .92), ("STUCCO_ROUGH", stucco_rough, 2, 2, .95), ("STUCCO_JOINTS", stucco_joints, 3, 3, .92),
        ("STUCCO_CRACKED", stucco_cracked, 2.5, 2.5, .95), ("CMU", cmu, 2, 2, .95), ("CMU_SPLIT", cmu_split, 2, 2, .95),
        ("CONCRETE_PANEL", concrete_panel, 2.4, 2.4, .9), ("CONCRETE_BOARDS", concrete_boards, 2, 2, .9), ("AGGREGATE", aggregate, 1.2, 1.2, .9),
        ("CONCRETE_OLD", concrete_old, 3, 3, .95), ("CORRUGATED", corrugated, 1.52, 2, .5), ("BOX_RIB", box_rib, 1.5, 1.8, .5),
        ("STANDING_SEAM", standing_seam, 2, 2, .45), ("METAL_PANEL", metal_panel, 2.4, 2.4, .4), ("CORRUGATED_RUST", corrugated_rust, 1.52, 2, .85),
        ("GALVANIZED", galvanized, 1.2, 2.4, .4), ("TERRACOTTA", terracotta, 2.4, 2.4, .7), ("PORCELAIN", tile_porcelain, 2, 2, .3),
        ("SPANDREL", spandrel, 1.5, 1.5, .2), ("STUCCO_SWIRL", stucco_swirl, 2, 2, .92), ("STUCCO_STAINED", stucco_stained, 3, 3, .95),
        ("PEBBLE_DASH", pebble_dash, 1.2, 1.2, .95), ("CMU_PAINTED", cmu_painted, 2, 2, .8), ("CMU_FLUTED", cmu_fluted, 2, 2, .95), ("CMU_STACK", cmu_stack, 2, 2, .95),
        ("CONCRETE_RIBBED", concrete_ribbed, 2, 2, .95), ("FIBER_CEMENT", fiber_cement, 3, 3, .75), ("CORTEN", corten, 2.4, 2.4, .85), ("WOOD_CLADDING", wood_cladding, 2.4, 1.8, .6),
        ("METAL_DIAMOND", metal_diamond, 2, 2, .45), ("GLASS_BLOCK", glass_block, 1.6, 1.6, .15)]),
    ("ROOF", [
        ("SHINGLE_TAB", shingle_tab, 2.4, 2.002, .95), ("SHINGLE_ARCH", shingle_arch, 2.4, 2.002, .95), ("SHINGLE_MOSS", shingle_moss, 2.4, 2.002, .97),
        ("ROOF_SHAKE", roof_shake, 2, 1.98, .95), ("ROOF_SEAM", standing_seam, 2, 2, .45), ("ROOF_CORRUGATED", corrugated, 1.52, 2, .55),
        ("ROOF_RUST", corrugated_rust, 1.52, 2, .85), ("SLATE", slate, 2, 2, .7), ("CLAY_TILE", clay_tile, 2, 2, .8),
        ("EPDM", membrane, 3, 3, .9), ("TPO", membrane, 4, 4, .7), ("BITUMEN", membrane_patched, 4, 4, .95), ("GRAVEL", gravel, 1.2, 1.2, .97),
        ("SHINGLE_BLEND", shingle_blend, 2.4, 2.002, .95), ("SHINGLE_WORN", shingle_worn, 2.4, 2.002, .97), ("SLATE_MIXED", slate_mixed, 2, 2, .7),
        ("ROOF_RIB", roof_rib, 2.7, 2, .5), ("ROOF_COPPER", roof_copper, 2, 2, .7), ("ROOF_STAINED", roof_stained, 4.5, 4.5, .9)]),
    ("INSIDE", [
        ("PAINT", paint_smooth, 2, 2, .9), ("ORANGE_PEEL", orange_peel, 1, 1, .85), ("KNOCKDOWN", knockdown, 1.5, 1.5, .9), ("PLASTER_CRACKED", plaster_cracked, 2.5, 2.5, .95),
        ("WP_PINSTRIPE", wp_pinstripe, .6, .6, .9), ("WP_STRIPE", wp_stripe, .9, .9, .85), ("WP_DAMASK", wp_damask, .7, .7, .8), ("WP_FLORAL", wp_floral_small, .7, .7, .9),
        ("WP_ROSES", wp_floral_large, .9, .9, .9), ("WP_LEAVES", wp_leaves, .8, .8, .9), ("WP_TRELLIS", wp_trellis, .8, .8, .85), ("WP_HEX", wp_hex, .7, .7, .85),
        ("WP_CHEVRON", wp_chevron, .7, .7, .9), ("WP_DECO", wp_deco, .7, .7, .7), ("WP_DOTS", wp_dots, .6, .6, .9), ("WP_PLAID", wp_plaid, .8, .8, .9),
        ("WP_GRASSCLOTH", wp_grasscloth, 1, 1, .95), ("WP_MEDALLION", wp_medallion, .8, .8, .85), ("WP_BRANCHES", wp_birds, 1.2, 1.2, .9),
        ("BEADBOARD", beadboard, 1, 1, .6), ("WOOD_PANEL", wood_panel, 1.35, 2, .5), ("RAISED_PANEL", raised_panel, .7, .9, .45), ("KNOTTY_PINE", knotty_pine, 1.2, 2, .55),
        ("TILE_SUBWAY", tile_subway, .9, .9, .2), ("TILE_SQUARE", tile_square, 1.08, 1.08, .25), ("TILE_MOSAIC", tile_mosaic, .6, .6, .3), ("TILE_BAND", tile_two_tone, 1.08, 1.08, .25),
        ("SLATWALL", slatwall, 1.2, 1.2, .6), ("ACOUSTIC", acoustic_fabric, 1.2, 1.2, .97),
        ("WP_SCALLOP", wp_scallop, .8, .8, .85), ("WP_DIAMONDS", wp_diamonds, .8, 1, .85), ("WP_FERNS", wp_ferns, 1, 1, .9)]),
    ("FLOOR", [
        ("OAK", oak_strip, 1.8, 1.8, .45), ("WIDE_PLANK", wide_plank, 2.7, 2.7, .5), ("PINE_FLOOR", pine_floor, 2.6, 2.6, .5), ("WALNUT", walnut, 2, 2, .4),
        ("LAMINATE", laminate, 2.5, 2.47, .45), ("OLD_PLANKS", old_planks, 2.4, 2.4, .85), ("HERRINGBONE", herringbone, 1.6, 1.6, .45), ("PARQUET", parquet, 1.8, 1.8, .45),
        ("GYM_FLOOR", gym_floor, 2, 1.995, .3), ("CARPET", carpet_plush, 1.5, 1.5, 1), ("CARPET_LOOP", carpet_loop, 1, 1, 1), ("CARPET_BERBER", carpet_berber, 1, 1, 1),
        ("CARPET_TILES", carpet_tiles, 2, 2, 1), ("CARPET_HOTEL", carpet_hotel, 1.6, 1.6, 1), ("CARPET_GEO", carpet_geo, 1, 1, 1), ("CARPET_ARCADE", carpet_arcade, 1.6, 1.6, 1),
        ("TILE_LARGE", floor_tile_large, 1.8, 1.8, .4), ("TILE_HEX", floor_tile_hex, 1, 1, .4), ("CHECKER", floor_checker, 1.83, 1.83, .4), ("TERRACOTTA_FLOOR", floor_terracotta, 1.8, 1.8, .75),
        ("SLATE_FLOOR", floor_slate, 2, 2, .7), ("MARBLE", marble, 1.8, 1.8, .2), ("TERRAZZO", terrazzo, 1.2, 1.2, .3), ("VCT", vct, 1.83, 1.83, .45),
        ("LINOLEUM", linoleum, 1.2, 1.2, .5), ("CONCRETE_FLOOR", concrete_sealed, 3, 3, .6), ("CONCRETE_CRACKED", concrete_cracked, 4, 4, .9), ("RUBBER", rubber, 1, 1, .9),
        ("EPOXY", epoxy, 1.5, 1.5, .3), ("DIRT_FLOOR", dirt_floor, 2, 2, 1), ("DIAMOND_PLATE", diamond_plate, 1, 1, .4),
        ("CHEVRON_FLOOR", chevron_floor, 2, 1.2, .45), ("BRICK_FLOOR", brick_floor, 1.6, 1.6, .85), ("CEMENT_TILE", cement_tile, 1.2, 1.2, .5), ("CARPET_PERSIAN", carpet_persian, 2.4, 2.4, 1)]),
    ("CEILING", [
        ("CEILING_2X4", ceiling_2x4, 2.4, 2.4, .95), ("CEILING_2X2", ceiling_2x2, 1.2, 1.2, .95), ("POPCORN", popcorn, 1, 1, 1), ("TIN", tin_ceiling, 1.2, 1.2, .5),
        ("CEILING_BOARDS", ceiling_boards, 2, 1.44, .7), ("METAL_DECK", metal_deck, 1.6, 1.6, .6), ("COFFERED", coffered, 2.4, 2.4, .7)]),
    ("GOODS", [
        ("F_WOOD", f_wood, 1, 1, .5), ("F_WOOD_DARK", f_wood_dark, 1, 1, .4), ("F_PAINTED", f_painted, 1, 1, .5), ("F_FABRIC", f_fabric, .5, .5, 1), ("F_STRIPE", f_fabric_stripe, .8, .8, 1),
        ("F_LEATHER", f_leather, .6, .6, .45), ("F_METAL", f_metal, 1, 1, .3), ("F_CARDBOARD", f_cardboard, .5, .5, .9), ("F_PLASTIC", f_plastic, 1, 1, .4), ("F_COUNTER", f_countertop, .8, .8, .25),
        ("F_BOOKS", f_books, 1, .32, .8), ("F_PRODUCTS", f_products, 1, .9, .5), ("F_TUFTED", f_tufted, .8, .8, .6)]),
    # Those of single kinds of buildings: new ones at the end, so that no number changes.
    ("SCHOOL", [("BLOCK_SMOOTH", block_smooth, 2, 2, .45)]),
    # Apartments: eight for each level (see apartments.gd), three for the outside and five for the inside.
    ("SHABBY", [
        ("BRICK_PATCHED", brick_patched, 4.095, 4.05, .95), ("SIDING_BROKEN", siding_broken, 4.4, 4.4, .8), ("CONCRETE_SPALLED", concrete_spalled, 2.8, 2.8, .95),
        ("WALL_STAINED", wall_stained, 2.8, 2.8, .95), ("WP_PEELING", wp_peeling, 2.4, 2.4, .95), ("CARPET_WORN", carpet_worn, 2.8, 2.8, 1),
        ("LINO_TORN", lino_torn, 2.7, 2.7, .7), ("VCT_BROKEN", vct_broken, 1.83, 1.83, .6)]),
    ("ORDINARY", [
        ("BRICK_SOLDIER", brick_soldier, 1.68, 1.62, .9), ("VINYL_SHAKE", vinyl_shake, 2, 2, .7), ("STONE_VENEER", stone_veneer, 2, 2, .92),
        ("WAINSCOT", wainscot, 1.6, 1.0, .6), ("CARPET_FLECK", carpet_fleck, 1, 1, 1), ("CARPET_HALL", carpet_hall, 1.5, 1.5, 1),
        ("PLANK_VINYL", plank_vinyl, 2.4, 2.4, .5), ("LINO_MOSAIC", lino_mosaic, 1.2, 1.2, .45)]),
    ("FANCY", [
        ("PANEL_MIX", panel_mix, 2.8, 2.8, .6), ("BRICK_LONG", brick_long, 2.2, 1.98, .8), ("METAL_FINS", metal_fins, 1.6, 1.6, .4),
        ("SLAT_WALL", slat_wall, 1.3, 1.3, .6), ("WP_BOTANIC", wp_botanic, 1.6, 1.6, .85), ("TILE_MARBLE", tile_marble, 1.8, 1.8, .2),
        ("OAK_PALE", oak_pale, 2.64, 2.64, .45), ("CARPET_WAVES", carpet_waves, 1.6, 1.6, 1)]),
]


# How much of a texture may be edges before it counts as grit and becomes one plain colour (lowpoly.py). Never: what is
# laid or nailed piece by piece. Always: what only has stains.
BUSY = {j[0]: 9 for g, js in GROUPS for j in js if g == "MASONRY"}
BUSY |= dict.fromkeys("FISH_SCALE WOOD_SLATS TILE_HEX TILE_MOSAIC CEMENT_TILE BLOCK_SMOOTH".split(), 9)
BUSY |= {j[0]: 9 for g, js in GROUPS for j in js if g in ("SHABBY", "ORDINARY", "FANCY")}
BUSY |= dict.fromkeys("""STUCCO STUCCO_ROUGH STUCCO_CRACKED STUCCO_SWIRL STUCCO_STAINED PEBBLE_DASH AGGREGATE CONCRETE_OLD GALVANIZED ASHLAR
    EPDM TPO GRAVEL ROOF_STAINED CARPET CARPET_LOOP CARPET_BERBER CONCRETE_FLOOR CONCRETE_CRACKED DIRT_FLOOR MARBLE PLASTER_CRACKED
    PAINT ORANGE_PEEL KNOCKDOWN POPCORN CARPET_TILES BITUMEN F_PAINTED F_FABRIC F_PLASTIC F_METAL F_LEATHER F_COUNTER""".split(), -1)
# These were made of bumps only: their light and shadow is drawn in instead.
EMBOSSED = set("""BRICK_STACK CMU_FLUTED CONCRETE_RIBBED ROOF_CORRUGATED CORRUGATED ROOF_COPPER CORRUGATED_RUST ROOF_RUST BEADBOARD WOOD_PANEL TIN
    DIAMOND_PLATE VCT WP_SCALLOP WP_DIAMONDS WP_PLAID WP_PINSTRIPE RUBBER""".split())
BUSY |= dict.fromkeys(EMBOSSED, 9)
# Only the joints of these count, not the clouds in between.
JOINTS = set("CONCRETE_PANEL TILE_LARGE STUCCO_JOINTS METAL_PANEL MARBLE_SLAB GRANITE RUSTICATED ROOF_COPPER BEADBOARD".split())

# Bricks, stones and shingles differ less from each other than in life: from afar that is only noise.
LAID = {j[0] for g, js in GROUPS for j in js if g in ("MASONRY", "ROOF")} | {"SHAKES", "SHAKES_STAGGER", "INSULBRICK", "BRICK_FLOOR", "BLOCK_SMOOTH", "BRICK_PATCHED", "BRICK_SOLDIER", "BRICK_LONG", "STONE_VENEER"}


def draw(job):
    name, fn, w, h, _ = job
    t = Tex(name, w, h)
    fn(t)
    c = np.clip(t.c, 0.02, 1)
    # Bring the tinted part to mid grey, so a tint comes out as the colour it says.
    k = t.m > 0.5
    if k.any():
        lum = c[k].mean()
        c = np.where(t.m[..., None] > 0.02, c * (1 + (0.5 / lum - 1) * t.m[..., None]), c)
    px, py = w / N, h / N
    gx = (np.roll(t.h, -1, 1) - np.roll(t.h, 1, 1)) / (2 * px)
    gy = (np.roll(t.h, -1, 0) - np.roll(t.h, 1, 0)) / (2 * py)
    ln = np.sqrt(gx ** 2 + gy ** 2 + 1)
    # x to the right, y up the wall
    rel = np.stack([0.5 - 0.5 * gx / ln, 0.5 + 0.5 * gy / ln, t.m], -1)
    return (np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8), (np.clip(rel, 0, 1) * 255 + 0.5).astype(np.uint8)


def covers(meters):
    """What one repeat covers in the game, after rounding to whole pixels."""
    p = texel.pixels(meters, LAYER)
    return max(meters, LAYER / texel.PER_METER) if p == LAYER else p / texel.PER_METER


def draw_layer(job):
    """Red, green, blue and how much the tint applies, in flat colours (lowpoly.py), laid out over a whole layer."""
    w, h = (texel.pixels(m, LAYER) for m in job[2:4])
    color, relief = draw(job)
    # Drawn at twice the size and then reduced: smooth edges.
    if job[0] == "WOOD_PANEL":        # boards, no grain
        color, relief = (ndimage.gaussian_filter(q, (40, 2, 0), mode="wrap") for q in (color, relief))
    if job[0] in EMBOSSED:
        light = (relief[..., 1].astype(np.float32) - relief[..., 0]) / 255
        color = np.clip(color * (1 + np.clip(light * 0.8, -.16, .12))[..., None], 0, 255).astype(np.uint8)
    if job[0] in JOINTS:
        clouds = np.dstack([ndimage.median_filter(color[::8, ::8, k], 9, mode="wrap") for k in range(3)]).astype(np.float32)
        clouds = ndimage.zoom(ndimage.gaussian_filter(clouds, (2, 2, 0), mode="wrap"), (8, 8, 1), order=1, mode="grid-wrap", grid_mode=True)
        rest = ndimage.gaussian_filter(color - clouds, (1.5, 1.5, 0), mode="wrap")
        rest *= np.abs(rest.mean(-1, keepdims=True)) > (18 if job[0] in ("CONCRETE_PANEL", "ROOF_COPPER") else 9)
        color = np.clip(clouds.mean((0, 1)) + rest, 0, 255).astype(np.uint8)
    color = texel.reduce(lowpoly.flat(texel.reduce(color, w * 2, h * 2), 3 if job[0] in JOINTS else 5, calm=0.6 if job[0] in LAID else 0.92, busy=BUSY.get(job[0], 0.34)), w, h)
    tint = texel.reduce(relief, w, h)[..., 2:]
    return texel.fill(np.concatenate([color, tint], -1), LAYER)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", type=Path, help="also save a labelled overview")
    ap.add_argument("--only", help="draw just these layers, for the sheet (nothing else is written)")
    a = ap.parse_args()
    jobs = [j for _, g in GROUPS for j in g]
    assert len(jobs) < GRID * ROWS
    only = a.only.split(",") if a.only else None
    todo = [j for j in jobs if not only or j[0] in only]
    with ProcessPoolExecutor(4) as ex:
        out = dict(zip([j[0] for j in todo], ex.map(draw_layer, todo)))
    if a.sheet:
        s, cols = 256, min(12, len(todo))
        im = Image.new("RGB", (cols * s, -(-len(todo) // cols) * (s + 14)), "white")
        d = ImageDraw.Draw(im)
        for k, j in enumerate(todo):
            tile = Image.fromarray(out[j[0]][..., :3]).resize((s, s), Image.LANCZOS)
            im.paste(tile, (k % cols * s, k // cols * (s + 14)))
            d.text((k % cols * s + 2, k // cols * (s + 14) + s), j[0], fill="black")
        im.save(a.sheet, quality=88)
    if only:
        return
    color = np.zeros((ROWS * LAYER, GRID * LAYER, 4), np.uint8)
    for k, j in enumerate(jobs, 1):              # layer 0: plain (no pattern)
        y, x = k // GRID * LAYER, k % GRID * LAYER
        color[y:y + LAYER, x:x + LAYER] = out[j[0]]
    color[:LAYER, :LAYER] = (128, 128, 128, 255)
    (ROOT / "textures").mkdir(exist_ok=True)
    Image.fromarray(color).save(ROOT / "textures/surfaces_color.webp", lossless=True, exact=True, method=4)
    gd = ["class_name Surfaces", "extends RefCounted", "## Layer numbers of the surface textures. Written by tools/make_textures.py: don't edit.",
          "## A vertex colour's alpha holds the layer (see tint()), its RGB the tint.", ""]
    sh = ["// Surface textures. Written by tools/make_textures.py: don't edit."]
    k = 1
    for g, js in GROUPS:
        gd.append(f"const {g}_FIRST := {k}")
        gd.append(f"const {g}_LAST := {k + len(js) - 1}")
        sh.append(f"const int {g}_FIRST = {k};\nconst int {g}_LAST = {k + len(js) - 1};")
        for j in js:
            gd.append(f"const {j[0]} := {k}")
            sh.append(f"const int S_{j[0]} = {k};")
            k += 1
    gd += ["", "", "## A colour with a surface texture.", "static func tint(layer: int, color: Color) -> Color:", "\treturn Color(color, layer / 255.0)", ""]
    sh.append("// Meters a whole layer covers.")
    sh.append(f"const float SURFACE_LAYER = {LAYER / texel.PER_METER:.6f};")
    sh.append("// Meters after which each layer repeats (x, y), and its roughness.")
    sh.append(f"const vec3 SURFACE[{len(jobs) + 1}] = {{\n\tvec3(1.0, 1.0, 0.7),")
    sh += ["\t" + ", ".join(f"vec3({covers(j[2]):.6f}, {covers(j[3]):.6f}, {j[4]:.2f})" for j in jobs[q:q + 5]) + ("," if q + 5 < len(jobs) else "") for q in range(0, len(jobs), 5)]
    sh.append("};")
    (ROOT / "scripts/surfaces.gd").write_text("\n".join(gd))
    (ROOT / "shaders/surfaces.gdshaderinc").write_text("\n".join(sh) + "\n")
    print(len(jobs), "layers")


if __name__ == "__main__":
    main()
