#!/usr/bin/env python3
"""Draws the game's ground textures: grass, forest floor, fields, sand, rock, mud, asphalt ...

In the look of the game (lowpoly.py) nothing here is grain or noise: every blade, leaf and stone is a small flat shape
with a light and a dark side, a few times larger than life, on ground of one or two plain colours. All tile seamlessly.

  game/textures/ground.jpg            6 x 9 grid of 512 px layers, at most 48 pixels per foot
  game/scripts/ground_layers.gd       layer numbers and colours for GDScript
  game/shaders/ground_layers.gdshaderinc  the same for the shaders

  python3 tools/make_ground.py [--sheet sheet.jpg] [--only name,name]
"""
import argparse
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import Delaunay

ROOT = Path(__file__).resolve().parent.parent / "game"
N = 512
COLS, ROWS = 6, 9
SIZE = 4                                     # meters that a layer covers; 1000 is a multiple, so tiles of the map meet without a seam
WIDE = {"ORCHARD": 8}                        # the only ones that cover more
UP = 3                                       # drawn at three times the size, then reduced
CALM = 0.80                                  # large lit areas look stronger than the same colour in small
SUN = np.array([-0.6, -0.8])                 # where the light comes from in the picture


class Ground:
    """A square of ground, `size` meters wide. Everything drawn over one edge comes in again at the other."""

    def __init__(self, name, size, color):
        self.size, self.k = size, N * UP / size
        self.rng = np.random.default_rng(zlib.crc32(name.encode()))
        self.im = Image.new("RGB", (N * UP, N * UP), rgb(color))
        self.d = ImageDraw.Draw(self.im)

    def shape(self, p, color):
        """A polygon (meters) of one colour."""
        lo, hi = p.min(0), p.max(0)
        for ox in (-self.size, 0, self.size):
            for oy in (-self.size, 0, self.size):
                if hi[0] + ox > 0 and lo[0] + ox < self.size and hi[1] + oy > 0 and lo[1] + oy < self.size:
                    self.d.polygon([((x + ox) * self.k, (y + oy) * self.k) for x, y in p], fill=rgb(color))

    def spots(self, count, where=None):
        """Places all over it, about as far from each other. where: function of (x, y) that says how likely."""
        n = max(1, round(count ** 0.5))
        p = (np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1).reshape(-1, 2) + self.rng.uniform(0.02, 0.98, (n * n, 2))) * self.size / n
        self.rng.shuffle(p)
        return p if where is None else p[[self.rng.random() < where(*q) for q in p]]

    def patches(self, share, across, seed=0):
        """-> function for spots(): 1 in clumps about `across` meters wide that cover `share` of the ground, else 0."""
        rng = np.random.default_rng(seed + 7)
        m = max(2, round(self.size / across))
        g = rng.random((m, m))

        def at(x, y):
            u, v = x / self.size * m, y / self.size * m
            i, j = int(u), int(v)
            f, h = u - i, v - j
            q = (g[j % m, i % m] * (1 - f) + g[j % m, (i + 1) % m] * f) * (1 - h) + (g[(j + 1) % m, i % m] * (1 - f) + g[(j + 1) % m, (i + 1) % m] * f) * h
            return float(q > 1 - share * 0.6 - 0.2)
        return at

    # -------------------------------------------------------------- what lies and grows on it

    def facets(self, colors, across, light=0.05):
        """The ground itself: triangles that are turned a little to or from the light."""
        p = self.spots((self.size / across) ** 2)
        all_p = np.concatenate([p + (ox * self.size, oy * self.size) for ox in (-1, 0, 1) for oy in (-1, 0, 1)])
        own = {}
        for t in Delaunay(all_p).simplices:
            q = all_p[t]
            m = q.mean(0)
            if not (-across < m[0] < self.size + across and -across < m[1] < self.size + across):
                continue
            key = tuple(np.round((m % self.size) * 1000).astype(int) // 3)
            if key not in own:
                own[key] = np.array(colors[self.rng.integers(len(colors))]) * (1 + self.rng.uniform(-light, light))
            if (0 <= m[0] < self.size and 0 <= m[1] < self.size):
                self.shape(q, own[key])

    def tufts(self, count, length, width, colors, blades=(3, 6), where=None, lean=None, fan=0.65):
        """Grass: blades that spread from one root, each half light and half dark."""
        for q in self.spots(count, where):
            way = self.rng.uniform(0, 2 * np.pi) if lean is None else lean + self.rng.normal(0, 0.25)
            c = np.array(colors[self.rng.integers(len(colors))]) * self.rng.uniform(0.93, 1.07)
            n = self.rng.integers(*blades)
            for a in np.linspace(-fan, fan, n) if n > 1 else [0.0]:
                a += way + self.rng.normal(0, 0.12)
                self.blade(q, a, self.rng.uniform(*length) * (1 - 0.25 * abs(a - way) / max(fan, 0.1)), width, c)

    def blade(self, q, a, long, width, c):
        d, s = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        lit = 1.0 + 0.14 * np.sign(s @ SUN)
        mid = q + d * long * 0.35
        self.shape(np.array([q, mid + s * width / 2, q + d * long]), c * lit)
        self.shape(np.array([q, mid - s * width / 2, q + d * long]), c * (2 - lit))

    def leaves(self, count, size, colors, where=None, wide=0.55):
        """Fallen leaves: pointed at both ends, folded along the middle, with a shadow."""
        for q in self.spots(count, where):
            a, r = self.rng.uniform(0, 2 * np.pi), self.rng.uniform(*size)
            d, s = np.array([np.cos(a), np.sin(a)]) * r, np.array([-np.sin(a), np.cos(a)]) * r * wide
            c = np.array(colors[self.rng.integers(len(colors))]) * self.rng.uniform(0.92, 1.08)
            lit = 1.0 + 0.12 * np.sign(s @ SUN)
            half = lambda k: np.array([q - d, q - d * 0.35 + s * k, q + d * 0.35 + s * k * 0.85, q + d])
            self.shade(np.concatenate([half(1), half(-1)[::-1]]), r * 0.22)
            self.shape(half(1), c * lit)
            self.shape(half(-1), c * (2 - lit))

    def shade(self, p, far, dark=0.72):
        """The shadow of a shape on what is drawn so far."""
        p = p - SUN * far
        q = np.round(p[len(p) // 2] % self.size * self.k).astype(int) % (N * UP)
        self.shape(p, np.array(self.im.getpixel((int(q[0]), int(q[1])))) / 255 * dark)

    def stones(self, count, size, colors, where=None):
        """Stones with a lit top and a dark side."""
        for q in self.spots(count, where):
            n, r = self.rng.integers(5, 8), self.rng.uniform(*size)
            a = np.sort(np.arange(n) + self.rng.uniform(-0.25, 0.25, n)) * 2 * np.pi / n + self.rng.uniform(0, 7)
            p = np.stack([np.cos(a), np.sin(a) * self.rng.uniform(0.65, 1.0)], 1) * r * self.rng.uniform(0.85, 1.1, (n, 1))
            c = np.array(colors[self.rng.integers(len(colors))]) * self.rng.uniform(0.92, 1.08)
            self.shade(q + p, r * 0.25)
            top = p * 0.55 + SUN * r * 0.12
            for i in range(n):
                j = (i + 1) % n
                out = p[i] + p[j]
                self.shape(q + np.array([p[i], p[j], top[j], top[i]]), c * (0.94 + 0.13 * (out @ SUN) / np.linalg.norm(out)))
            self.shape(q + top, c * 1.06)

    def flowers(self, count, size, colors, where=None):
        for q in self.spots(count, where):
            r = self.rng.uniform(*size)
            a = np.arange(5) * 2 * np.pi / 5 + self.rng.uniform(0, 7)
            c = np.array(colors[self.rng.integers(len(colors))])
            self.shade(q + np.stack([np.cos(a), np.sin(a)], 1) * r, r * 0.3)
            for i in range(5):
                b = np.array([a[i] - 0.5, a[i], a[i] + 0.5])
                self.shape(q + np.concatenate([[[0, 0]], np.stack([np.cos(b), np.sin(b)], 1) * r * np.array([[0.7], [1.0], [0.7]])]), c * (0.95 + 0.08 * (i % 2)))
            self.shape(q + np.stack([np.cos(a), np.sin(a)], 1) * r * 0.28, (0.80, 0.62, 0.20))

    def sticks(self, count, length, width, colors, where=None, way=None):
        """Twigs, straw and needles."""
        for q in self.spots(count, where):
            a = self.rng.uniform(0, 2 * np.pi) if way is None else way + self.rng.normal(0, 0.2)
            d = np.array([np.cos(a), np.sin(a)]) * self.rng.uniform(*length) / 2
            s = np.array([-d[1], d[0]]) / np.linalg.norm(d) * width / 2
            self.shape(np.array([q - d - s, q + d - s * 0.5, q + d + s * 0.5, q - d + s]), np.array(colors[self.rng.integers(len(colors))]) * self.rng.uniform(0.92, 1.08))

    def ferns(self, count, length, colors, where=None):
        for q in self.spots(count, where):
            c = np.array(colors[self.rng.integers(len(colors))])
            for a in np.arange(5) * 2 * np.pi / 5 + self.rng.uniform(0, 7):
                long = self.rng.uniform(*length)
                d, s = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
                lit = 1.0 + 0.13 * np.sign(s @ SUN)
                for t in np.linspace(0.15, 0.9, 7):
                    w = long * 0.30 * (1.05 - t)
                    root = q + d * long * t
                    for k in (1, -1):
                        self.shape(np.array([root - d * long * 0.05, root + s * k * w + d * long * 0.07, root + d * long * 0.06]), c * (lit if k > 0 else 2 - lit))

    def cracks(self, count, steps, stride, width, color):
        for q in self.spots(count):
            a = self.rng.uniform(0, 2 * np.pi)
            for i in range(steps):
                b = a + self.rng.normal(0, 0.6)
                e = q + np.array([np.cos(b), np.sin(b)]) * stride * self.rng.uniform(0.6, 1.3)
                s = np.array([q[1] - e[1], e[0] - q[0]]) / np.linalg.norm(e - q) * width / 2 * (1 - i / steps * 0.6)
                self.shape(np.array([q - s, e - s * 0.8, e + s * 0.8, q + s]), color)
                q = e

    def rows(self, period, share, color, wave=0.0, step=0.25, at=0.0):
        """Stripes from top to bottom, with an uneven edge. The first begins `at` meters from the left."""
        n, m = round(self.size / period), round(self.size / step)
        for i in range(n):
            l, r = self.rng.uniform(-wave, wave, m), self.rng.uniform(-wave, wave, m)
            for j in range(m):
                x, h = at + i * period, (j + 1) % m
                self.shape(np.array([[x + l[j], j * step], [x + period * share + r[j], j * step], [x + period * share + r[h], (j + 1) * step], [x + l[h], (j + 1) * step]]), color)


def rgb(c):
    return tuple(int(v) for v in np.clip(np.asarray(c) * 255 + 0.5, 0, 255))


# ------------------------------------------------------------------ colours

GREEN = [(0.34, 0.47, 0.17), (0.38, 0.52, 0.19), (0.31, 0.43, 0.16), (0.43, 0.55, 0.22)]
STRAW = [(0.64, 0.57, 0.33), (0.57, 0.51, 0.29), (0.70, 0.62, 0.38)]
LITTER = [(0.52, 0.36, 0.20), (0.60, 0.43, 0.24), (0.43, 0.29, 0.17), (0.66, 0.49, 0.29), (0.54, 0.31, 0.17)]
PEBBLES = [(0.55, 0.53, 0.50), (0.64, 0.59, 0.52), (0.46, 0.45, 0.45), (0.57, 0.46, 0.38), (0.70, 0.67, 0.61)]
EARTH = [(0.45, 0.34, 0.23), (0.48, 0.37, 0.25)]


# ------------------------------------------------------------------ grass

def meadow(g):
    g.facets([(0.33, 0.41, 0.16), (0.35, 0.43, 0.17)], 0.5)
    g.tufts(900, (0.12, 0.24), 0.030, GREEN)
    g.tufts(240, (0.14, 0.26), 0.028, STRAW + [(0.50, 0.55, 0.25)])


def coarse_grass(g):
    g.facets([(0.29, 0.33, 0.15), (0.32, 0.35, 0.16)], 0.5)
    g.tufts(420, (0.20, 0.36), 0.036, [(0.38, 0.45, 0.19), (0.44, 0.48, 0.23), (0.33, 0.41, 0.16)], (5, 9), fan=2.2)
    g.tufts(110, (0.22, 0.36), 0.032, STRAW, (4, 7), fan=2.0)


def lawn(g):
    g.facets([(0.33, 0.47, 0.16), (0.35, 0.49, 0.17)], 0.6, 0.035)
    g.tufts(1100, (0.06, 0.11), 0.022, [(0.37, 0.52, 0.18), (0.40, 0.55, 0.20), (0.31, 0.45, 0.15)], (2, 5))


def lawn_wild(g):
    g.facets([(0.32, 0.44, 0.15), (0.35, 0.46, 0.17)], 0.5, 0.05)
    g.tufts(1000, (0.07, 0.14), 0.024, GREEN, (3, 5))
    g.leaves(260, (0.022, 0.034), [(0.33, 0.50, 0.21), (0.38, 0.56, 0.24)], g.patches(0.4, 1.0), 0.8)
    g.flowers(34, (0.028, 0.038), [(0.95, 0.80, 0.18), (0.95, 0.80, 0.18), (0.93, 0.92, 0.86)])


def turf(g):
    g.facets([(0.33, 0.51, 0.17)], 0.7, 0.02)
    g.rows(2.0, 0.5, (0.36, 0.55, 0.19))
    g.tufts(500, (0.05, 0.08), 0.020, [(0.38, 0.57, 0.20), (0.31, 0.48, 0.16)], (2, 4))


def flowers(g):
    meadow(g)
    g.flowers(110, (0.035, 0.055), [(0.93, 0.92, 0.87), (0.95, 0.79, 0.20), (0.62, 0.42, 0.72), (0.88, 0.48, 0.56)], g.patches(0.6, 1.0))


def dry_grass(g):
    g.facets([(0.48, 0.42, 0.24), (0.51, 0.45, 0.26)], 0.5)
    g.tufts(850, (0.12, 0.24), 0.028, STRAW)
    g.tufts(140, (0.10, 0.20), 0.028, [(0.44, 0.48, 0.22)])


def yard(g):
    g.facets([(0.34, 0.43, 0.17), (0.37, 0.44, 0.18), (0.43, 0.37, 0.22)], 0.5, 0.05)
    g.tufts(720, (0.06, 0.13), 0.024, GREEN, (3, 5), g.patches(0.8, 0.8))
    g.stones(50, (0.015, 0.035), PEBBLES)


# ------------------------------------------------------------------ woods

def leaf_litter(g):
    g.facets([(0.42, 0.29, 0.17), (0.46, 0.32, 0.19)], 0.5)
    g.leaves(1000, (0.045, 0.080), LITTER)
    g.sticks(24, (0.2, 0.5), 0.020, [(0.34, 0.25, 0.17)])


def yellow_leaves(g):
    g.facets([(0.45, 0.32, 0.17), (0.49, 0.35, 0.18)], 0.5)
    g.leaves(950, (0.040, 0.070), LITTER[:2] + [(0.78, 0.60, 0.20), (0.83, 0.66, 0.25), (0.70, 0.52, 0.18)], wide=0.7)


def needles(g):
    g.facets([(0.39, 0.26, 0.15), (0.43, 0.29, 0.17)], 0.45)
    g.sticks(1500, (0.09, 0.17), 0.012, [(0.52, 0.35, 0.19), (0.58, 0.40, 0.22), (0.33, 0.22, 0.13)])
    g.leaves(34, (0.04, 0.06), [(0.40, 0.28, 0.18)], wide=0.75)                  # cones


def ferns(g):
    leaf_litter(g)
    g.ferns(75, (0.26, 0.46), [(0.34, 0.50, 0.19), (0.39, 0.55, 0.22), (0.29, 0.44, 0.17)])


def scrub(g):
    g.facets([(0.41, 0.36, 0.20), (0.38, 0.38, 0.19)], 0.5)
    g.leaves(300, (0.035, 0.060), LITTER)
    g.tufts(420, (0.12, 0.24), 0.030, GREEN + STRAW[:2])


def heath(g):
    g.facets([(0.53, 0.47, 0.31), (0.57, 0.51, 0.34)], 0.5)
    g.tufts(420, (0.12, 0.26), 0.026, STRAW + [(0.47, 0.50, 0.26)], (4, 7), fan=1.8)
    g.leaves(260, (0.030, 0.050), [(0.36, 0.44, 0.22), (0.50, 0.30, 0.24)], g.patches(0.5, 0.9), 0.7)


def moss(g):
    g.facets([(0.30, 0.38, 0.13), (0.34, 0.43, 0.15), (0.27, 0.34, 0.12)], 0.22, 0.05)
    g.tufts(420, (0.04, 0.08), 0.030, [(0.40, 0.50, 0.18), (0.36, 0.46, 0.16)], (4, 7), fan=2.6)
    g.leaves(90, (0.035, 0.055), LITTER)


def marsh(g):
    g.facets([(0.26, 0.27, 0.15), (0.29, 0.31, 0.15), (0.22, 0.26, 0.18)], 0.45)
    g.tufts(520, (0.20, 0.38), 0.034, [(0.35, 0.44, 0.17), (0.41, 0.48, 0.20), (0.50, 0.47, 0.25)], (3, 6), fan=0.8)


# More kinds of forest floor and wild meadow, so that a walk never crosses the same ground for long.

DUFF = [(0.36, 0.25, 0.15), (0.40, 0.28, 0.17)]
MOSSY = [(0.40, 0.50, 0.18), (0.36, 0.46, 0.16), (0.44, 0.54, 0.22)]


def cushions(g, count, size, where=None):
    """Moss in soft round cushions."""
    for q in g.spots(count, where):
        r, c = g.rng.uniform(*size), np.array(MOSSY[g.rng.integers(3)]) * g.rng.uniform(0.80, 0.95)
        a = np.arange(9) * 2 * np.pi / 9 + g.rng.uniform(0, 7)
        p = np.stack([np.cos(a), np.sin(a)], 1) * r * g.rng.uniform(0.75, 1.1, (9, 1))
        g.shade(q + p, r * 0.12)
        g.shape(q + p, c)
        g.shape(q + p * 0.66 + SUN * r * 0.14, c * 1.12)
        g.shape(q + p * 0.32 + SUN * r * 0.24, c * 1.22)


def mossy_leaves(g):
    leaf_litter(g)
    on = g.patches(0.55, 1.0)
    cushions(g, 170, (0.09, 0.22), on)
    g.leaves(200, (0.040, 0.070), LITTER)
    g.ferns(9, (0.18, 0.30), [(0.36, 0.52, 0.20)], on)


def spring_floor(g):
    """Under maples: big heart shaped leaves and the white flowers of trillium between the old leaves."""
    leaf_litter(g)
    on = g.patches(0.75, 1.1)
    for q in g.spots(150, on):
        c, a, r = np.array([(0.33, 0.50, 0.20), (0.38, 0.55, 0.23)][g.rng.integers(2)]), g.rng.uniform(0, 7), g.rng.uniform(0.09, 0.15)
        for k in range(3):
            d = np.array([np.cos(a + k * 2.094), np.sin(a + k * 2.094)])
            s = np.array([-d[1], d[0]])
            lit = 1.0 + 0.12 * np.sign(s @ SUN)
            half = lambda e: np.array([q, q + d * r * 0.5 + s * e * r * 0.42, q + d * r * 1.15])
            g.shade(np.concatenate([half(1), half(-1)[::-1]]), r * 0.16)
            g.shape(half(1), c * lit)
            g.shape(half(-1), c * (2 - lit))
        if g.rng.random() < 0.45:
            for k in range(3):
                b = a + 1.05 + k * 2.094 + np.array([-0.55, 0, 0.55])
                g.shape(q + np.concatenate([[[0, 0]], np.stack([np.cos(b), np.sin(b)], 1) * r * np.array([[0.42], [0.62], [0.42]])]), np.array((0.95, 0.94, 0.90)) * (1 - 0.05 * k))
            g.shape(q + np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]]) * r * 0.08, (0.85, 0.70, 0.25))


def sedge_floor(g):
    """Dry oak woods: thin sedge over oak leaves."""
    g.facets([(0.42, 0.31, 0.18), (0.45, 0.34, 0.20)], 0.5)
    g.leaves(620, (0.045, 0.080), LITTER)
    g.tufts(230, (0.14, 0.26), 0.022, [(0.45, 0.54, 0.24), (0.51, 0.57, 0.28), (0.40, 0.50, 0.20)], (6, 11), g.patches(0.75, 0.9), fan=2.6)


def pine_grass(g):
    needles(g)
    on = g.patches(0.6, 1.0)
    g.tufts(210, (0.12, 0.24), 0.024, STRAW + [(0.45, 0.51, 0.23), (0.40, 0.47, 0.20)], (5, 9), on, fan=2.0)
    g.leaves(230, (0.028, 0.044), [(0.31, 0.44, 0.19), (0.36, 0.49, 0.22), (0.47, 0.27, 0.20)], g.patches(0.45, 0.8, 3), 0.75)


def lichen(g):
    """Jack pines on sand: pale cushions of reindeer lichen, bearberry and needles."""
    g.facets([(0.60, 0.52, 0.38), (0.56, 0.47, 0.34)], 0.5, 0.04)
    g.sticks(520, (0.08, 0.15), 0.012, [(0.52, 0.36, 0.21), (0.43, 0.30, 0.18)])
    for q in g.spots(190, g.patches(0.7, 0.9)):
        r, c = g.rng.uniform(0.06, 0.15), np.array([(0.72, 0.75, 0.62), (0.66, 0.70, 0.57), (0.78, 0.79, 0.68)][g.rng.integers(3)])
        a = np.arange(10) * 2 * np.pi / 10 + g.rng.uniform(0, 7)
        p = np.stack([np.cos(a), np.sin(a)], 1) * r * np.where(np.arange(10) % 2, 1.0, 0.88)[:, None]
        g.shade(q + p, r * 0.16)
        g.shape(q + p, c * 0.90)
        g.shape(q + p * 0.62 + SUN * r * 0.12, c)
    g.leaves(320, (0.026, 0.040), [(0.33, 0.44, 0.20), (0.38, 0.49, 0.23), (0.55, 0.27, 0.18)], g.patches(0.4, 0.8, 5), 0.7)


def windfall(g):
    """Where a storm went through: twigs, bark and pieces of rotten wood on dark duff."""
    g.facets(DUFF, 0.45)
    g.leaves(420, (0.040, 0.072), LITTER)
    for q in g.spots(26):
        a, long, w = g.rng.uniform(0, 7), g.rng.uniform(0.15, 0.45), g.rng.uniform(0.035, 0.075)
        d, s = np.array([np.cos(a), np.sin(a)]) * long, np.array([-np.sin(a), np.cos(a)]) * w
        c = np.array([(0.47, 0.36, 0.25), (0.55, 0.42, 0.29), (0.40, 0.31, 0.23)][g.rng.integers(3)])
        p = np.array([q - d + s * 0.7, q + d * 0.9 + s, q + d * 1.05, q + d * 0.85 - s, q - d * 1.02 - s * 0.8])
        g.shade(p, 0.03)
        g.shape(p, c)
        g.shape(np.array([q - d + s * 0.7, q + d * 0.9 + s, q + d * 1.0 + s * 0.2, q - d + s * 0.1]), c * (1.0 + 0.16 * np.sign(s @ SUN)))
    g.sticks(150, (0.15, 0.55), 0.018, [(0.33, 0.24, 0.17), (0.46, 0.36, 0.26), (0.28, 0.21, 0.15)])
    cushions(g, 40, (0.05, 0.12), g.patches(0.4, 1.0))


def bracken(g):
    """Bracken that has turned: green, yellow and brown fronds in one."""
    g.facets([(0.42, 0.33, 0.19), (0.39, 0.34, 0.18)], 0.5)
    g.leaves(380, (0.040, 0.070), LITTER)
    g.ferns(105, (0.24, 0.42), [(0.44, 0.54, 0.22), (0.60, 0.55, 0.25), (0.62, 0.45, 0.22), (0.38, 0.49, 0.19)])


def black_muck(g):
    """Cedar and ash swamps: black wet soil, puddles, moss and old leaves."""
    g.facets([(0.24, 0.20, 0.15), (0.21, 0.18, 0.13), (0.27, 0.22, 0.15)], 0.4, 0.06)
    for q in g.spots(20):                                                                      # puddles that show the sky
        a = np.arange(9) * 2 * np.pi / 9
        p = np.stack([np.cos(a) * g.rng.uniform(1.0, 1.8), np.sin(a)], 1) * g.rng.uniform(0.10, 0.24) * g.rng.uniform(0.8, 1.15, (9, 1))
        g.shape(q + p * 1.12, (0.17, 0.15, 0.11))
        g.shape(q + p, (0.30, 0.34, 0.34))
        g.shape(q + p * 0.55 + SUN * 0.03, (0.38, 0.43, 0.44))
    cushions(g, 120, (0.08, 0.20), g.patches(0.6, 1.0))
    g.leaves(260, (0.036, 0.064), [np.array(c) * 0.78 for c in LITTER])
    g.tufts(50, (0.14, 0.28), 0.028, GREEN[:3], (4, 7), fan=1.4)


# ------------------------------------------------------------------ wild meadows

def goldenrod(g):
    coarse_grass(g)
    on = g.patches(0.75, 1.1)
    for q in g.spots(210, on):                                                                 # plumes that lean over
        a = g.rng.uniform(0, 7)
        d, s = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        c = np.array([(0.88, 0.70, 0.18), (0.92, 0.77, 0.26), (0.80, 0.62, 0.17)][g.rng.integers(3)])
        for t in np.linspace(0, 1, 6):
            r = 0.055 * (1.15 - t)
            p = q + d * 0.15 * t
            g.shape(np.array([p - s * r, p + d * 0.05, p + s * r, p - d * 0.012]), c * (0.86 + 0.24 * t))


def clover_field(g):
    lawn_wild(g)
    for q in g.spots(760, g.patches(0.8, 1.0)):
        c, a, r = np.array([(0.33, 0.50, 0.22), (0.38, 0.56, 0.26), (0.29, 0.45, 0.19)][g.rng.integers(3)]), g.rng.uniform(0, 7), g.rng.uniform(0.030, 0.046)
        for k in range(3):
            o = q + np.array([np.cos(a + k * 2.094), np.sin(a + k * 2.094)]) * r * 0.75
            b = np.arange(6) * 2 * np.pi / 6
            g.shape(o + np.stack([np.cos(b), np.sin(b)], 1) * r * 0.72, c * (1.10 - 0.09 * k))
    g.flowers(80, (0.022, 0.034), [(0.92, 0.88, 0.88), (0.80, 0.50, 0.66), (0.90, 0.80, 0.84)], g.patches(0.7, 0.9, 4))


def tussocks(g):
    """Old field: big tussocks of last year's grass with bare spots between."""
    g.facets([(0.45, 0.38, 0.23), (0.41, 0.36, 0.20)], 0.45)
    for q in g.spots(64):
        c = np.array((STRAW + [(0.52, 0.55, 0.28), (0.45, 0.50, 0.23)])[g.rng.integers(5)])
        n = g.rng.integers(18, 28)
        for a in np.linspace(0, 2 * np.pi, n, endpoint=False):
            g.blade(q + g.rng.normal(0, 0.02, 2), a + g.rng.normal(0, 0.15), g.rng.uniform(0.18, 0.36), 0.030, c * g.rng.uniform(0.86, 1.10))
    g.stones(26, (0.015, 0.035), PEBBLES)


# ------------------------------------------------------------------ bare ground

def sand(g):
    g.facets([(0.80, 0.72, 0.55), (0.82, 0.74, 0.57)], 0.55, 0.025)
    for q in g.spots(110):                                                                     # ripples
        long, high = g.rng.uniform(0.25, 0.6), g.rng.uniform(0.025, 0.045)
        g.shape(q + np.array([[-long, 0.04], [-long * 0.3, -high * 0.4], [long * 0.3, -high * 0.5], [long, 0.02], [long * 0.3, high * 0.5], [-long * 0.3, high * 0.6]]),
                [(0.775, 0.695, 0.53), (0.835, 0.76, 0.59)][g.rng.integers(2)])
    g.stones(40, (0.015, 0.035), PEBBLES)


def dune(g):
    sand(g)
    g.tufts(60, (0.18, 0.34), 0.024, [(0.55, 0.57, 0.31), (0.66, 0.62, 0.38)], (4, 7), g.patches(0.45, 1.0), fan=1.6)


def shingle(g):
    g.facets([(0.42, 0.38, 0.33)], 0.4)
    g.stones(1300, (0.05, 0.085), PEBBLES)


def riverbed(g):
    g.facets([(0.42, 0.36, 0.25), (0.39, 0.34, 0.24)], 0.45)
    g.stones(420, (0.04, 0.10), [np.array(c) * (0.85, 0.84, 0.76) for c in PEBBLES], g.patches(0.75, 0.8))


def rock(g):
    g.facets([(0.48, 0.46, 0.43), (0.52, 0.50, 0.46), (0.45, 0.43, 0.41)], 0.7, 0.07)
    g.cracks(9, 5, 0.25, 0.022, (0.33, 0.31, 0.29))
    g.leaves(60, (0.04, 0.10), [(0.37, 0.42, 0.21), (0.57, 0.58, 0.46)], g.patches(0.4, 1.0), 0.8)


def dirt(g):
    g.facets(EARTH + [(0.43, 0.32, 0.21)], 0.4, 0.05)
    g.stones(130, (0.014, 0.040), PEBBLES + [(0.40, 0.31, 0.22)] * 3)
    g.tufts(24, (0.08, 0.15), 0.024, GREEN[:2] + STRAW[:1])


def gravel(g):
    g.facets([(0.46, 0.42, 0.37)], 0.4)
    g.stones(2300, (0.028, 0.055), [(0.55, 0.51, 0.46), (0.51, 0.47, 0.42), (0.60, 0.56, 0.50), (0.48, 0.45, 0.41)])


def mud(g):
    g.facets([(0.31, 0.24, 0.15), (0.28, 0.21, 0.14), (0.34, 0.26, 0.17)], 0.35, 0.06)
    g.stones(70, (0.015, 0.045), [(0.42, 0.37, 0.30), (0.36, 0.31, 0.25)])
    g.tufts(30, (0.10, 0.20), 0.024, GREEN[:3])


def chips(g):
    g.facets([(0.42, 0.29, 0.17)], 0.3)
    g.leaves(2200, (0.035, 0.060), [(0.64, 0.46, 0.28), (0.56, 0.38, 0.22), (0.70, 0.53, 0.35), (0.49, 0.33, 0.19)], wide=0.38)


# ------------------------------------------------------------------ fields: rows run up and down
# The plants around the player (ground_cover.gd) stand in the middle of these rows, at (n + 0.5) times the period.

FIELDS = {"TILLED", "CORN", "SOY", "WHEAT", "STUBBLE", "HAY", "ALFALFA", "BEANS", "BEETS", "POTATOES", "VINES", "OATS", "BERRIES", "ORCHARD"}
LEAVES = [(0.27, 0.45, 0.16), (0.32, 0.50, 0.19), (0.24, 0.40, 0.14)]
SHADY = {"light": (0.33, 0.27, 0.16), "dark": (0.26, 0.21, 0.13)}          # the soil under crops that nearly close


def furrows(g, period=0.8, share=0.45, light=(0.44, 0.33, 0.21), dark=(0.35, 0.25, 0.16)):
    g.d.rectangle((0, 0, N * UP, N * UP), fill=rgb(light))
    g.rows(period, share, dark, min(0.05, period * 0.08), at=-period * share / 2)
    g.stones(260, (0.025, 0.055), [light, np.array(light) * 1.1, dark])


def tilled(g):
    furrows(g)


def plants(g, period, along, draw, off=0.02):
    n = round(g.size / along)
    for i in range(round(g.size / period)):
        for j in range(n):
            draw(np.array([(i + 0.5) * period + g.rng.normal(0, off), (j + g.rng.uniform(0.3, 0.7)) * g.size / n]))


def bush(g, q, count, spread, length, width, colors):
    """A low plant from above: leaves that point every way, the upper ones lighter."""
    for i in range(count):
        c = np.array(colors[g.rng.integers(len(colors))]) * (0.84 + 0.30 * i / count)
        g.blade(q + g.rng.normal(0, spread, 2), g.rng.uniform(0, 7), g.rng.uniform(*length), width, c)


def corn(g):
    furrows(g)

    def one(q):
        c = np.array(GREEN[g.rng.integers(4)]) * (0.95, 1.05, 0.95)
        for a in np.arange(6) * 2 * np.pi / 6 + g.rng.uniform(0, 7):
            g.blade(q, a, g.rng.uniform(0.26, 0.42), 0.07, c)
    plants(g, 0.8, 0.25, one)


def soy(g):
    furrows(g, 0.5, **SHADY)
    plants(g, 0.5, 0.16, lambda q: bush(g, q, 18, 0.095, (0.11, 0.19), 0.090, LEAVES))


def wheat(g):
    g.facets([(0.62, 0.50, 0.24), (0.66, 0.54, 0.27)], 0.5, 0.04)
    g.tufts(1100, (0.14, 0.24), 0.028, [(0.76, 0.63, 0.32), (0.82, 0.69, 0.37), (0.69, 0.56, 0.27)], (2, 5), lean=np.pi / 2, fan=0.5)


def stubble(g):
    g.facets([(0.52, 0.42, 0.25), (0.55, 0.45, 0.27)], 0.5, 0.04)
    for i in range(20):
        for y in np.arange(0, g.size, 0.10):
            g.blade(np.array([(i + 0.5) * 0.2 + g.rng.normal(0, 0.012), y]), g.rng.uniform(0, 7), g.rng.uniform(0.05, 0.09), 0.024, np.array(STRAW[g.rng.integers(3)]))
    g.sticks(220, (0.10, 0.24), 0.016, STRAW)


def hay(g):
    g.facets([(0.35, 0.43, 0.17), (0.38, 0.46, 0.18)], 1.0, 0.04)
    g.rows(4.0, 0.20, (0.50, 0.50, 0.25), 0.12, 0.5, at=1.6)
    g.tufts(700, (0.09, 0.17), 0.030, GREEN[:3] + [(0.46, 0.50, 0.22)])


def alfalfa(g):
    """Knee-high, in bloom, sown close."""
    g.facets([(0.24, 0.36, 0.14), (0.27, 0.39, 0.16)], 0.5)
    g.tufts(1500, (0.07, 0.13), 0.034, [(0.30, 0.47, 0.19), (0.35, 0.52, 0.22), (0.27, 0.42, 0.17)], (4, 7), fan=2.6)
    g.flowers(260, (0.022, 0.034), [(0.55, 0.40, 0.70), (0.47, 0.35, 0.64), (0.64, 0.51, 0.76)], g.patches(0.75, 0.8))


def pasture(g):
    """Grass bitten short, with the tufts that the animals leave round their droppings."""
    g.facets([(0.35, 0.44, 0.17), (0.38, 0.46, 0.19), (0.41, 0.45, 0.21)], 0.5, 0.04)
    g.tufts(620, (0.05, 0.09), 0.022, GREEN + STRAW[:1], (2, 5))
    for q in g.spots(20):
        for a in g.rng.uniform(0, 7, 26):
            g.blade(q + g.rng.normal(0, 0.09, 2), a, g.rng.uniform(0.14, 0.25), 0.030, np.array([(0.31, 0.46, 0.17), (0.35, 0.50, 0.19), (0.27, 0.41, 0.15)][g.rng.integers(3)]))
    g.flowers(36, (0.020, 0.030), [(0.95, 0.80, 0.18), (0.93, 0.92, 0.86)])


def beans(g):
    """Dry beans: lighter than soybeans, turning yellow in places, with soil between the rows."""
    furrows(g, 0.8, **SHADY)
    yellow = g.patches(0.4, 1.2)
    plants(g, 0.8, 0.16, lambda q: bush(g, q, 19, 0.12, (0.12, 0.20), 0.095,
           [(0.58, 0.58, 0.24), (0.50, 0.57, 0.23)] if yellow(*(q % g.size)) else [(0.42, 0.54, 0.20), (0.47, 0.58, 0.23), (0.37, 0.48, 0.18)]))


def beets(g):
    """Sugar beets: rosettes of long leaves that nearly close the rows."""
    furrows(g, 4 / 7, **SHADY)

    def one(q):
        c = np.array([(0.24, 0.42, 0.15), (0.28, 0.47, 0.17), (0.21, 0.37, 0.14)][g.rng.integers(3)])
        for k in range(10):
            a, long = k * 2.4 + g.rng.normal(0, 0.2), g.rng.uniform(0.22, 0.31) * (1 - 0.045 * k)
            d, s = np.array([np.cos(a), np.sin(a)]) * long, np.array([-np.sin(a), np.cos(a)]) * long * 0.22
            lit = 1.0 + 0.13 * np.sign(s @ SUN)
            own = c * (0.82 + 0.045 * k)
            for side in (1, -1):
                g.shape(np.array([q + d * 0.2, q + d * 0.55 + side * s, q + d * 0.9 + side * s * 0.8, q + d]), own * (lit if side > 0 else 2 - lit))
            g.shape(np.array([q - s * 0.10, q + d * 0.85, q + s * 0.10]), own * 1.45)
    plants(g, 4 / 7, 0.21, one, 0.012)


def potatoes(g):
    """Bushy plants on ridges, in flower."""
    furrows(g, 1.0, 0.30, **SHADY)
    plants(g, 1.0, 0.20, lambda q: bush(g, q, 26, 0.16, (0.12, 0.20), 0.095, [(0.27, 0.42, 0.17), (0.32, 0.48, 0.20), (0.24, 0.37, 0.15)]))
    g.flowers(110, (0.026, 0.038), [(0.93, 0.92, 0.90), (0.80, 0.71, 0.89)], lambda x, y: float(abs(x % 1.0 - 0.5) < 0.24))


def vines(g):
    """Cucumbers, squash and pumpkins: broad leaves on vines that creep over the soil."""
    furrows(g, 2.0, 0.22)
    near = lambda x, y: float(abs(x % 2.0 - 1.0) < 0.72 + 0.14 * np.sin(y * np.pi) + 0.1 * np.sin(y * 2.5 * np.pi))
    g.sticks(130, (0.4, 0.9), 0.022, [(0.40, 0.48, 0.22), (0.46, 0.53, 0.27)], near)
    for q in g.spots(620, near):
        c = np.array([(0.29, 0.45, 0.17), (0.34, 0.51, 0.20), (0.25, 0.39, 0.15), (0.39, 0.55, 0.24)][g.rng.integers(4)])
        a, r = np.arange(6) * 2 * np.pi / 6 + g.rng.uniform(0, 7), g.rng.uniform(0.09, 0.15)
        p = np.stack([np.cos(a), np.sin(a)], 1) * r * g.rng.uniform(0.8, 1.1, (6, 1))
        g.shade(q + p, r * 0.3)
        for k in range(6):                                                                   # each leaf a flat funnel
            out = p[k] + p[(k + 1) % 6]
            g.shape(np.array([q, q + p[k], q + p[(k + 1) % 6]]), c * (1.0 + 0.13 * (out @ SUN) / np.linalg.norm(out)))
    g.flowers(16, (0.05, 0.075), [(0.95, 0.72, 0.17), (0.96, 0.79, 0.25)], near)


def oats(g):
    """Grain that is still turning: pale green and straw."""
    g.facets([(0.53, 0.53, 0.28), (0.57, 0.56, 0.30)], 0.5, 0.04)
    g.tufts(1100, (0.14, 0.24), 0.028, [(0.68, 0.66, 0.38), (0.60, 0.62, 0.33), (0.75, 0.71, 0.45), (0.52, 0.57, 0.29)], (2, 5), lean=np.pi / 2, fan=0.5)


def alley(g, period, bed, mulch):
    """Mown grass with a strip under each row where nothing else may grow, and the tracks of the tractor."""
    g.facets([(0.33, 0.45, 0.16), (0.36, 0.47, 0.18)], 0.6, 0.035)
    wheel = [period * k for k in (0.23, 0.77)]
    for x in wheel:
        g.rows(period, 0.42 / period, (0.31, 0.41, 0.16), 0.06, 0.5, at=x - 0.21)
    g.tufts(round(65 * g.size ** 2), (0.06, 0.12), 0.024, GREEN, (3, 5))
    g.rows(period, bed * 2 / period, mulch, 0.10, 0.5, at=period / 2 - bed)
    on = lambda x, y: float(abs(x % period - period / 2) < bed - 0.05)
    g.leaves(round(90 * g.size ** 2), (0.030, 0.055), [np.array(mulch) * k for k in (1.3, 1.12, 0.84)], on, 0.45)
    g.tufts(round(3 * g.size ** 2), (0.08, 0.14), 0.024, GREEN, where=on)


def berries(g):
    alley(g, 4.0, 0.62, (0.42, 0.29, 0.18))


def orchard(g):
    alley(g, 8.0, 0.95, (0.45, 0.37, 0.24))


# ------------------------------------------------------------------ paved

def asphalt(g):
    g.facets([(0.35, 0.35, 0.355)], 1.3, 0.012)
    g.stones(100, (0.012, 0.024), [(0.43, 0.43, 0.43), (0.29, 0.29, 0.30)])
    g.cracks(3, 6, 0.20, 0.016, (0.28, 0.28, 0.285))


def paving(g):
    s = 1.0
    for i in range(4):
        for j in range(4):
            c = np.array((0.53, 0.525, 0.50)) * g.rng.uniform(0.965, 1.035)
            q = np.array([i, j]) * s
            g.shape(q + np.array([[0, 0], [s, 0], [s, s], [0, s]]), np.array((0.39, 0.385, 0.37)))
            g.shape(q + np.array([[0.015, 0.015], [s - 0.015, 0.015], [s - 0.015, s - 0.015], [0.015, s - 0.015]]), c)
    g.stones(40, (0.010, 0.020), [(0.45, 0.44, 0.42)])
    g.cracks(2, 4, 0.2, 0.014, (0.41, 0.40, 0.38))


# name, function
LAYERS = [
    ("MEADOW", meadow), ("COARSE_GRASS", coarse_grass), ("LAWN", lawn), ("LAWN_WILD", lawn_wild), ("TURF", turf), ("FLOWERS", flowers),
    ("DRY_GRASS", dry_grass), ("YARD", yard), ("LEAVES", leaf_litter), ("YELLOW_LEAVES", yellow_leaves), ("NEEDLES", needles), ("FERNS", ferns),
    ("SCRUB", scrub), ("HEATH", heath), ("MOSS", moss), ("MARSH", marsh), ("SAND", sand), ("DUNE", dune),
    ("SHINGLE", shingle), ("RIVERBED", riverbed), ("ROCK", rock), ("DIRT", dirt), ("GRAVEL", gravel), ("MUD", mud),
    ("CHIPS", chips), ("TILLED", tilled), ("CORN", corn), ("SOY", soy), ("WHEAT", wheat), ("STUBBLE", stubble),
    ("HAY", hay), ("ASPHALT", asphalt), ("PAVING", paving), ("ALFALFA", alfalfa), ("PASTURE", pasture), ("BEANS", beans),
    ("BEETS", beets), ("POTATOES", potatoes), ("VINES", vines), ("OATS", oats), ("BERRIES", berries), ("ORCHARD", orchard),
    ("MOSSY_LEAVES", mossy_leaves), ("SPRING_FLOOR", spring_floor), ("SEDGE_FLOOR", sedge_floor), ("PINE_GRASS", pine_grass), ("LICHEN", lichen), ("WINDFALL", windfall),
    ("BRACKEN", bracken), ("BLACK_MUCK", black_muck), ("GOLDENROD", goldenrod), ("CLOVER", clover_field), ("TUSSOCKS", tussocks),
]


def draw(job):
    name, fn = job
    g = Ground(name, WIDE.get(name, SIZE), (0.4, 0.4, 0.4))
    fn(g)
    c = np.asarray(g.im.resize((N, N), Image.BOX)).astype(float)
    grey = c @ [0.3, 0.59, 0.11]
    return np.clip(grey[..., None] + (c - grey[..., None]) * CALM + 0.5, 0, 255).astype(np.uint8)


def runs(numbers):
    """[2, 3, 4, 7] -> [(2, 4), (7, 7)]"""
    out = []
    for k in numbers:
        if out and out[-1][1] == k - 1:
            out[-1] = (out[-1][0], k)
        else:
            out.append((k, k))
    return out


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
            d.text((k % cols * s + 2, k // cols * (s + 14) + s), j[0], fill="black")
        im.save(a.sheet, quality=88)
    if only:
        return
    assert len(LAYERS) <= COLS * ROWS
    sheet = np.zeros((ROWS * N, COLS * N, 3), np.uint8)
    for k, j in enumerate(LAYERS):
        y, x = divmod(k, COLS)
        sheet[y * N:(y + 1) * N, x * N:(x + 1) * N] = out[j[0]]
    # JPEG: its 8 px blocks keep neighbouring layers from bleeding into each other.
    Image.fromarray(sheet).save(ROOT / "textures/ground.jpg", quality=92, subsampling=0)
    light = {n: (c / 255.0 @ [0.3, 0.59, 0.11]).mean() for n, c in out.items()}
    gd = ["class_name GroundLayers", "extends RefCounted", "## Layers of the ground textures. Written by tools/make_ground.py: don't edit.", ""]
    gd += [f"const {j[0]} := {k}" for k, j in enumerate(LAYERS)]
    gd += ["", "## What each looks like from afar (sRGB).", "const COLORS := ["]
    gd += ["\tColor({:.3f}, {:.3f}, {:.3f}),".format(*out[j[0]].reshape(-1, 3).mean(0) / 255) for j in LAYERS] + ["]"]
    (ROOT / "scripts/ground_layers.gd").write_text("\n".join(gd) + "\n")
    sh = ["// Ground textures. Written by tools/make_ground.py: don't edit."]
    sh += [f"const int G_{j[0]} = {k};" for k, j in enumerate(LAYERS)]
    sh += ["// Meters after which they repeat, and how light each is on the whole.", f"const float GROUND_SIZE = {float(SIZE)};"]
    sh += [f"const float L_{j[0]} = {light[j[0]]:.3f};" for j in LAYERS]
    own = "".join(f"layer == G_{name} ? {float(size)} : " for name, size in WIDE.items())
    rows = " || ".join(f"layer == {a}" if a == b else f"layer >= {a} && layer <= {b}" for a, b in runs(k for k, j in enumerate(LAYERS) if j[0] in FIELDS))
    sh += ["", "float ground_size(int layer) {", f"\treturn {own}GROUND_SIZE;", "}", "", "// Its rows follow the fields (FarmData.across()).", "bool in_rows(int layer) {", f"\treturn {rows};", "}"]
    (ROOT / "shaders/ground_layers.gdshaderinc").write_text("\n".join(sh) + "\n")
    print(len(LAYERS), "layers")


if __name__ == "__main__":
    main()
