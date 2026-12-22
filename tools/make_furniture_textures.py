#!/usr/bin/env python3
"""Draws the furniture textures: woods, paints, metals, weaves, cloth, books, pictures.

Like make_textures.py (whose helpers it uses) everything is generated, so there is nothing to
license. Furniture has its own, smaller set: 256 px per layer. Output:

  game/textures/furniture_color.jpg    an 8 x 9 grid of 256 px layers: colour
  game/textures/furniture_relief.jpg   the same grid: R, G = surface slope, B = how much the tint applies
  game/scripts/skins.gd                layer numbers for GDScript
  game/shaders/skins.gdshaderinc       sizes and roughness for the shader

Wood grain runs along x. Tinted areas are drawn around mid grey: the game shows colour * tint * 2.

  python3 tools/make_furniture_textures.py [--sheet sheet.jpg] [--only name,name]
"""
import argparse
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import make_textures as mt
from make_textures import N, X, Y, courses, grime, lines, spots, step, voronoi

SIZE = 256
GRID, ROWS = 8, 9
ROOT = mt.ROOT


# ------------------------------------------------------------------ wood

def along(t, size, beta, stretch):
    """Noise drawn out along x: the way the grain runs."""
    return t.noise(size, beta, stretch, 1.0)


def veneer(t, figure, pores, shimmer=0.0, rings=9, wander=0.55):
    """Growth rings that wander along the board, short dark pores, maybe a shimmer across."""
    r = Y * rings + wander * along(t, 0.30, 2.2, 5.0) + 0.10 * along(t, 0.05, 1.6, 9.0)
    saw = r % 1.0                                    # soft early wood, then a sharp dark late ring
    t.shade(figure * (0.7 - 2.0 * step(0.45, 0.95, saw) * step(1.0, 0.97, saw)))
    t.shade(figure * 0.45 * along(t, 0.12, 1.4, 12.0))
    p = along(t, 0.012, 0.7, 22.0)
    t.shade(-pores * step(0.8, 2.2, p) + 0.02 * p)
    if shimmer:
        t.shade(shimmer * t.noise(0.10, 1.6, 0.9, 0.22))
    t.h -= step(1.0, 2.2, p) * 0.0002


def maple(t): veneer(t, 0.05, 0.05, 0.05, 6)
def oak(t): veneer(t, 0.11, 0.30, 0, 12)
def walnut(t): veneer(t, 0.15, 0.16, 0.05, 7)
def cherry(t): veneer(t, 0.08, 0.07, 0.03, 8, 0.8)


def mahogany(t):
    veneer(t, 0.04, 0.18, 0.0, 5)
    t.shade(0.10 * np.sin(2 * np.pi * Y * 7 + along(t, 0.3, 2.2, 6.0)))    # ribbon stripe


def pine_knots(t):
    veneer(t, 0.10, 0.04, 0, 9, 0.7)

    def knot(dx, dy):
        d = np.hypot(dx * 0.6, dy)
        r = t.rng.uniform(0.010, 0.020)
        t.c *= 1 - (np.array((0.45, 0.62, 0.75)) * np.exp(-(d / r) ** 2)[..., None])
        t.shade(-0.16 * np.exp(-((d - 1.9 * r) / (0.45 * r)) ** 2))
    spots(t, 5, knot)


def limed(t):
    """Open-grained wood with pale pores, greyed."""
    veneer(t, 0.07, 0.0, 0.03, 10)
    t.shade(0.45 * step(0.7, 1.9, along(t, 0.014, 0.7, 18.0)))


def burl(t):
    a, b = t.noise(0.30, 2.6), t.noise(0.12, 2.4)
    t.shade(0.15 * np.sin(a * 6 + b * 2.0) + 0.05 * np.sin(a * 14 + b * 9) + 0.03 * t.noise(0.01, 0.6))

    def eye(dx, dy):
        d = np.hypot(dx, dy)
        t.shade(-0.35 * np.exp(-(d / 0.006) ** 2) + 0.10 * np.exp(-((d - 0.013) / 0.004) ** 2))
    spots(t, 45, eye)


def chipboard(t):
    ids, d = voronoi(t, 900, ax=0.45, relax=0)
    t.tone(ids, 0.12, 0.04)
    t.shade(-0.16 * step(0.003, 0.0, d))


def old_wood(t):
    """Handed-down wood: dents, scratches, water rings, a finish worn thin."""
    veneer(t, 0.10, 0.18, 0, 9)
    grime(t, 0.05, 0.4)
    t.shade(0.22 * step(1.5, 2.4, along(t, 0.02, 0.8, 30.0)))

    def ring(dx, dy):
        d = np.hypot(dx, dy)
        t.shade(0.16 * np.exp(-((d - 0.042) / 0.0025) ** 2))
    spots(t, 2, ring)


def barn_planks(t):
    n = 6
    ids = (Y * n).astype(int)
    d = lines(("y", t.hm), n)
    veneer(t, 0.14, 0.30, 0, 14)
    t.tone(ids, 0.14, 0.03)
    grime(t, 0.10, 0.3)
    g = step(0.006, 0.002, d)
    t.h -= g * 0.004
    t.shade(-0.6 * g)


def butcher(t):
    rng = t.rng
    ids, d, _, _ = courses(t, 16, t.hm / 16, lambda q: rng.uniform(0.7, 1.4, 3), lambda q: q * 0.37)
    t.shade(0.07 * along(t, 0.02, 0.9, 14.0))
    t.tone(ids, 0.08, 0.02)
    t.shade(-0.22 * step(0.002, 0.0, d))


# ------------------------------------------------------------------ paint and boards

def paint(t): t.shade(t.noise(0.4) * 0.015 + along(t, 0.02, 0.6, 14.0) * 0.012)


def bare(t, mask):
    t.h -= mask * 0.0012
    t.paint(mask, np.array((0.42, 0.30, 0.20)) * (1 + 0.14 * along(t, 0.02, 0.9, 12.0)[..., None]))


def chipped(t):
    paint(t)
    bare(t, step(1.45, 1.62, along(t, 0.10, 1.3, 2.6) + 0.25 * along(t, 0.03, 1.0, 12.0)))
    grime(t, 0.06, 0.4)


def rubbed(t):
    """Chalk paint rubbed back along the grain."""
    paint(t)
    bare(t, 0.75 * step(1.0, 2.6, along(t, 0.05, 1.0, 16.0) + 0.4 * t.noise(0.3)))


def crackle(t):
    paint(t)
    _, d = voronoi(t, 420, relax=1)
    bare(t, 0.55 * step(0.0022, 0.0008, d + t.noise(0.02, 1.2) * 0.0006))


def planks(t):
    """Painted or stained boards standing up."""
    n = 10
    ids = (X * n).astype(int)
    t.shade(0.05 * t.noise(0.03, 0.9, 1.0, 14.0))
    t.tone(ids, 0.03)
    g = step(0.005, 0.002, lines(("x", t.w), n))
    t.h -= g * 0.003
    t.shade(-0.45 * g)


def beadboard(t):
    n = 14
    d = np.abs((X * n) % 1.0 - 0.5) * t.w / n
    bead = np.sqrt(np.clip(1 - (d / 0.007) ** 2, 0, 1))
    t.h += bead * 0.004
    t.shade(-0.38 * step(0.0025, 0.0, np.abs(d - 0.008)) + 0.05 * bead)


def louvers(t):
    v = (Y * 12) % 1.0
    t.h += v * 0.012
    t.shade(-0.5 * step(0.16, 0.0, v) + 0.08 * step(0.7, 0.95, v))
    t.shade(0.03 * along(t, 0.02, 0.8, 14.0))


# ------------------------------------------------------------------ weaves

def weave(t, n, over, bump):
    i, j = (X * n).astype(int), (Y * n).astype(int)
    u, v = (X * n) % 1 - 0.5, (Y * n) % 1 - 0.5
    flat = ((i // over + j // over) % 2) == 0
    across = np.where(flat, v, u)
    run = np.where(flat, (X * n / over) % 1 - 0.5, (Y * n / over) % 1 - 0.5)
    round_ = np.sqrt(np.clip(1 - (across * 2.1) ** 2, 0, 1))
    bow = np.cos(run * np.pi)
    t.h += bump * round_ * (0.4 + 0.6 * bow)
    t.shade(-0.55 * (1 - round_) ** 1.5 - 0.22 * (1 - bow) + 0.06)
    t.tone(np.where(flat, j, n + i), 0.07)


def rattan(t): weave(t, 24, 2, 0.003)


def wicker(t):
    """Thin canes going round upright stakes."""
    n, m = 32, 10
    j, i = (Y * n).astype(int), (X * m).astype(int)
    v, u = (Y * n) % 1 - 0.5, (X * m) % 1 - 0.5
    bow = 0.5 + 0.5 * np.cos((u + 0.5 * ((i + j) % 2)) * 2 * np.pi)
    r = np.sqrt(np.clip(1 - (v * 2.05) ** 2, 0, 1))
    t.h += 0.003 * r * (0.3 + 0.7 * bow)
    t.shade(-0.5 * (1 - r) - 0.34 * (1 - bow) + 0.08)
    t.tone(j, 0.08)


def cane(t):
    n = 16
    u, v = (X * n) % 1 - 0.5, (Y * n) % 1 - 0.5
    hole = step(0.32, 0.22, np.maximum(np.abs(u), np.abs(v)) * 0.5 + (np.abs(u) + np.abs(v)) * 0.42)
    t.shade(t.noise(0.02, 0.8) * 0.05 + 0.10 * np.cos(u * np.pi * 4) * np.cos(v * np.pi * 4))
    t.h -= hole * 0.002
    t.paint(hole, (0.13, 0.10, 0.07))


def bamboo(t):
    n = 12
    v = (Y * n) % 1 - 0.5
    j = (Y * n).astype(int)
    r = np.sqrt(np.clip(1 - (v * 2.05) ** 2, 0, 1))
    x = (X + t.rng.random(n)[j]) % 1
    node = np.minimum((x * 3) % 1, 1 - (x * 3) % 1) * t.w / 3
    t.h += r * 0.008 + step(0.006, 0.0, node) * 0.0015
    t.shade(-0.5 * (1 - r) - 0.30 * step(0.003, 0.0, node) + 0.05 * along(t, 0.02, 0.8, 14.0))
    t.tone(j, 0.07, 0.03)


# ------------------------------------------------------------------ metal, stone, plastic

def brushed(t): t.shade(along(t, 0.008, 0.5, 60.0) * 0.03 + t.noise(0.6, 2.2) * 0.03)
def enamel(t): t.shade(t.noise(0.6, 2.2) * 0.012)
def plastic(t): t.shade(t.noise(0.5) * 0.012)


def steel(t):
    t.shade(t.noise(0.4) * 0.02 + t.noise(0.01, 0.5) * 0.015)
    t.shade(-0.10 * step(1.9, 2.6, t.noise(0.05, 1.0, 1.0, 0.3)))


def hammered(t):
    _, d = voronoi(t, 380, relax=2)
    t.h += np.minimum(d, 0.012) * 0.25
    t.shade(-0.12 * step(0.004, 0.0, d))


def rusty(t):
    """Painted steel with rust coming through."""
    steel(t)
    a = t.noise(0.25, 1.5) + 0.5 * t.noise(0.03, 1.0)
    r = step(1.0, 1.35, a)
    k = 0.9 + 0.25 * t.noise(0.02, 1.0)
    t.paint(r, np.array((0.40, 0.21, 0.11)) * k[..., None])
    t.shade(-0.25 * step(0.75, 1.0, a) * (1 - r))
    t.h += r * t.noise(0.02, 1.0) * 0.0006


def galvanized(t):
    ids, _ = voronoi(t, 260, relax=0)
    t.tone(ids, 0.07)
    grime(t, 0.05)


def ribbed_steel(t):
    """The body of an old garbage can."""
    w = np.cos(X * 2 * np.pi * 10)
    t.h += 0.004 * w
    t.shade(0.10 * w + 0.03 * t.noise(0.3))
    grime(t, 0.10, 0.4)


def tread_plate(t):
    n = 10
    i, j = (X * n).astype(int), (Y * n).astype(int)
    u, v = (X * n) % 1 - 0.5, (Y * n) % 1 - 0.5
    s = np.where((i + j) % 2 == 0, 1, -1)
    a, b = (u + s * v) * 0.707, (u - s * v) * 0.707
    k = step(1.0, 0.75, (a / 0.46) ** 2 + (b / 0.12) ** 2)
    t.h += k * 0.002
    t.shade(0.14 * k - 0.04)


def mesh(t):
    """Wire mesh or punched steel: mostly holes."""
    n = 18
    u, v = np.abs((X * n) % 1 - 0.5), np.abs((Y * n) % 1 - 0.5)
    hole = step(0.42, 0.36, np.maximum(u, v))
    t.paint(hole, (0.05, 0.05, 0.05))
    t.h -= hole * 0.002


def pebbled(t):
    s = t.noise(0.008, 0.8)
    t.h += s * 0.0004
    t.shade(s * 0.02)


def granite(t):
    a, b = t.noise(0.03, 0.9), t.noise(0.018, 0.6)
    t.shade(0.08 * t.noise(0.2, 1.8))
    t.paint(step(0.7, 1.3, a), (0.16, 0.15, 0.15), 0.25)
    t.paint(step(1.1, 1.6, b), (0.80, 0.77, 0.72), 0.25)


def marble(t):
    warp = t.noise(0.5, 2.0)
    v = np.abs(np.sin((X + Y) * 2 * np.pi + warp * 1.9))
    t.shade(-0.36 * np.exp(-v * 9) - 0.12 * np.exp(-np.abs(np.sin((X - Y) * 4 * np.pi + warp * 2.6)) * 12) + 0.04 * warp)


def formica(t):
    """Fifties counter: little boomerangs."""
    def boomerang(dx, dy):
        a = t.rng.random() * 2 * np.pi
        u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        d = np.abs(v - np.abs(u) * 0.55 + 0.004)
        t.shade((-0.30 if t.rng.random() < 0.6 else 0.30) * step(0.0035, 0.002, d) * step(0.020, 0.017, np.abs(u)))
    spots(t, 46, boomerang)


def terrazzo(t):
    ids, d = voronoi(t, 260, relax=0)
    pick = t.rng.random(260)[ids]
    chip = step(0.004, 0.007, d) * (pick < 0.62)
    col = np.array([(0.30, 0.29, 0.28), (0.62, 0.44, 0.34), (0.80, 0.78, 0.74), (0.45, 0.50, 0.48)])[(pick * 97).astype(int) % 4]
    t.paint(chip, col, 0.2)


def tiles(t):
    d = np.minimum(lines(("x", t.w), 5), lines(("y", t.hm), 5))
    t.tone((Y * 5).astype(int) * 5 + (X * 5).astype(int), 0.03)
    j = step(0.003, 0.0015, d)
    t.h -= j * 0.002
    t.paint(j, (0.66, 0.64, 0.60))


# ------------------------------------------------------------------ cloth and leather

def cloth(t, n=70):
    a, b = np.abs(np.sin(X * np.pi * 2 * n)), np.abs(np.sin(Y * np.pi * 2 * n))
    w = np.where(((X * n).astype(int) + (Y * n).astype(int)) % 2 == 0, a, b)
    t.h += w * 0.0006
    t.shade((w - 0.6) * 0.10 + t.noise(0.02) * 0.04)


def tweed(t):
    cloth(t, 40)
    t.shade(0.16 * t.noise(0.008, 0.3))
    t.paint(0.8 * step(2.0, 2.5, t.noise(0.008, 0.4)), (0.80, 0.74, 0.62), 0.3)


def striped(t):
    cloth(t)
    s = (X * 5) % 1
    t.shade(0.28 * (s < 0.30) - 0.20 * ((s > 0.48) & (s < 0.54)) - 0.20 * ((s > 0.76) & (s < 0.82)))


def plaid(t):
    cloth(t)
    for v in (X, Y):
        s = (v * 3) % 1
        t.shade(-0.20 * (s < 0.42) + 0.30 * ((s > 0.66) & (s < 0.70)) - 0.14 * ((s > 0.18) & (s < 0.22)))


def flowers(t):
    cloth(t)

    def flower(dx, dy):
        a, d = np.arctan2(dy, dx) + t.rng.random() * 6, np.hypot(dx, dy)
        r = t.rng.uniform(0.020, 0.034)
        col = [(0.62, 0.25, 0.27), (0.78, 0.55, 0.30), (0.86, 0.80, 0.72), (0.40, 0.36, 0.55)][t.rng.integers(4)]
        for s in (-1, 1):
            u = dx * np.cos(s) + dy * np.sin(s) - r * 1.3
            v = -dx * np.sin(s) + dy * np.cos(s)
            t.paint(step(1.0, 0.8, (u / (r * 0.7)) ** 2 + (v / (r * 0.26)) ** 2), (0.33, 0.42, 0.27))
        t.paint(step(1.0, 0.85, d / (r * (0.72 + 0.28 * np.cos(a * 5)))), col)
        t.paint(step(1.0, 0.7, d / (r * 0.25)), (0.88, 0.72, 0.34))
    spots(t, 20, flower)


def damask(t):
    cloth(t)
    u, v = (X * 2 + ((Y * 2).astype(int) % 2) * 0.5) % 1 - 0.5, (Y * 2) % 1 - 0.5
    a, d = np.arctan2(v, u), np.hypot(u, v * 0.8)
    m = np.sin(d * 34 + 1.6 * np.cos(a * 6)) * step(0.46, 0.36, d)
    t.shade(0.20 * step(0.0, 0.3, m) - 0.05)


def corduroy(t):
    w = np.abs(np.sin(X * np.pi * 42))
    t.h += w * 0.002
    t.shade(0.30 * (w - 0.65) + 0.04 * t.noise(0.03))


def velvet(t):
    t.shade(0.035 * t.noise(0.20, 1.8) + 0.03 * t.noise(0.01, 0.4))


def knit(t):
    n = 26
    u, v = (X * n) % 1, (Y * n + np.abs((X * n) % 1 - 0.5) * 0.9) % 1
    r = np.sin(v * np.pi) * np.sqrt(np.abs(np.sin(u * 2 * np.pi)) + 0.05)
    t.h += r * 0.002
    t.shade(0.42 * (r - 0.55))


def leather(t, worn=0.0):
    _, d = voronoi(t, 1500, relax=0)
    e = step(0.0035, 0.0, d)
    t.h -= e * 0.0007
    t.shade(-0.12 * e + t.noise(0.4) * 0.05)
    if worn:
        t.shade(worn * step(0.6, 1.9, t.noise(0.15, 1.4)))
        crease = np.abs(t.noise(0.2, 1.5, 0.5, 1.4))
        t.shade(-0.28 * step(0.05, 0.0, crease))


def leather_worn(t): leather(t, 0.17)


def tufted(t):
    n = 4
    u, v = (X * n) % 1 - .5, (Y * n) % 1 - .5
    e = np.abs(np.abs(u) + np.abs(v) - 0.5)
    button = np.minimum(np.hypot(u, v), np.hypot(np.abs(u) - .5, np.abs(v) - .5))
    puff = step(0.0, 0.16, np.minimum(e, button + 0.04))
    t.h += puff * 0.014
    t.shade(-0.40 * (1 - puff) + 0.02 * t.noise(0.01))


def quilt(t):
    n = 6
    i, j = (X * n).astype(int), (Y * n).astype(int)
    u, v = (X * n) % 1, (Y * n) % 1
    half = np.where((i + j) % 2 == 0, u > v, u > 1 - v).astype(int)
    pal = np.array([(0.92, 0.90, 0.84), (0.86, 0.80, 0.70), (0.55, 0.55, 0.55), (0.36, 0.36, 0.36), (0.72, 0.72, 0.72)])
    pick = t.rng.integers(0, 5, n * n * 2)[(j * n + i) * 2 + half]
    t.c = pal[pick] * 0.9
    t.m[:] = np.where(pick >= 2, 1.0, 0.0)
    e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    diag = np.where((i + j) % 2 == 0, np.abs(u - v), np.abs(u - 1 + v))
    puff = np.sqrt(np.clip(np.minimum(e, diag * 0.7) * 5, 0, 1))
    t.h += puff * 0.006
    t.shade(-0.28 * (1 - puff) + t.noise(0.01, 0.8) * 0.03)


# ------------------------------------------------------------------ things on shelves, prints. Drawn in their own colours.

def cardboard(t):
    t.shade(along(t, 0.012, 0.6, 8.0) * 0.025 + t.noise(0.3) * 0.03)


def picture(t, draw, tinted=0.0):
    """Paint with PIL on a 512 px canvas."""
    im = Image.new("RGB", (N, N), "white")
    draw(ImageDraw.Draw(im), t.rng)
    t.c = np.asarray(im, float) / 255 * (1 + 0.03 * t.noise(0.02, 0.8))[..., None]
    t.m[:] = tinted


def carton(t):
    """A printed moving box: tape, arrows, a label, a scrawl."""
    cardboard(t)
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    for x in (300, 370):
        d.polygon([(x + 25, 330), (x + 50, 365), (x, 365)], fill=255)
        d.rectangle([x + 16, 365, x + 34, 420], fill=255)
    d.rectangle([292, 430, 430, 438], fill=255)
    t.paint(np.asarray(im, float) / 255 * 0.8, (0.20, 0.16, 0.13))
    t.paint(((X > 0.10) & (X < 0.42) & (Y > 0.62) & (Y < 0.82)).astype(float), (0.88, 0.87, 0.83))
    for k in range(4):
        t.paint(((X > 0.13) & (X < 0.37 - 0.05 * (k % 2)) & (np.abs(Y - 0.66 - k * 0.04) < 0.006)).astype(float), (0.25, 0.25, 0.28))
    t.paint((np.abs(Y - 0.06) < 0.055).astype(float) * 0.9, (0.74, 0.62, 0.42), 0.3)


def books(t, low=0.018, high=0.045, pal=None, bands=True):
    w = t.rng.uniform(low, high, 18 if high > 0.03 else 34)
    ids, d, _, lv = courses(t, 1, t.hm, lambda q: w, lambda q: 0)
    pal = np.array(pal or [(0.45, 0.16, 0.14), (0.16, 0.25, 0.42), (0.20, 0.36, 0.24), (0.62, 0.52, 0.34), (0.30, 0.22, 0.18), (0.70, 0.67, 0.60), (0.16, 0.16, 0.18), (0.55, 0.36, 0.16)])
    t.c = pal[t.rng.integers(0, len(pal), len(w))[ids]]
    t.m[:] = 0
    v = lv / t.hm
    top = t.rng.uniform(0.0, 0.16, len(w))[ids]
    if bands:
        k = t.rng.random(len(w))[ids]
        t.shade(0.7 * (((v > 0.24) & (v < 0.29)) | ((v > 0.76) & (v < 0.79))) * (k < 0.6))
        t.paint(((v > 0.36) & (v < 0.66) & (k > 0.55) & (d > w.min() * 0.25)).astype(float) * 0.7, (0.85, 0.80, 0.66))
    t.shade(-0.6 * step(0.004, 0.0, d))
    t.paint((v < top).astype(float), (0.07, 0.06, 0.05))
    t.h += step(0, 0.006, d) * 0.003


def paperbacks(t):
    books(t, 0.012, 0.028, [(0.85, 0.82, 0.74), (0.80, 0.30, 0.20), (0.92, 0.72, 0.24), (0.20, 0.44, 0.60), (0.14, 0.14, 0.16), (0.36, 0.56, 0.40), (0.60, 0.30, 0.50), (0.90, 0.88, 0.84)])


def cases(t):
    """Records, films and games: thin spines."""
    books(t, 0.008, 0.013, [(0.12, 0.12, 0.14), (0.16, 0.22, 0.44), (0.70, 0.16, 0.14), (0.86, 0.85, 0.82), (0.20, 0.40, 0.30), (0.85, 0.65, 0.22), (0.30, 0.30, 0.34)])


def pantry(t):
    """Boxes, cans and jars on a shelf."""
    w = t.rng.uniform(0.05, 0.13, 10)
    ids, d, lu, lv = courses(t, 1, t.hm, lambda q: w, lambda q: 0)
    pal = np.array([(0.72, 0.20, 0.17), (0.90, 0.72, 0.28), (0.26, 0.42, 0.66), (0.34, 0.55, 0.34), (0.90, 0.89, 0.85), (0.86, 0.50, 0.22), (0.46, 0.30, 0.52), (0.62, 0.62, 0.62)])
    a, b = t.rng.integers(0, 8, 10)[ids], t.rng.integers(0, 8, 10)[ids]
    v = lv / t.hm
    t.c = np.where(((v > 0.45) & (v < 0.78))[..., None], pal[b], pal[a])
    t.m[:] = 0
    t.paint(((v > 0.54) & (v < 0.62) & (d > 0.012)).astype(float), (0.93, 0.92, 0.88))
    t.shade(-0.5 * step(0.007, 0.0, d))
    t.paint((v < t.rng.uniform(0.02, 0.38, 10)[ids]).astype(float), (0.05, 0.05, 0.05))


def folded(t):
    """Folded clothes or towels, piled up."""
    n = 9
    ids, d, _, lv = courses(t, n, t.hm / n, lambda q: [1, 1, 1], lambda q: q * 0.31 * t.w)
    v = lv / (t.hm / n)
    pal = np.array([(0.55, 0.55, 0.55), (0.80, 0.80, 0.78), (0.36, 0.40, 0.48), (0.66, 0.50, 0.42), (0.46, 0.52, 0.44), (0.62, 0.62, 0.66)])
    t.c = pal[t.rng.integers(0, 6, int(ids.max()) + 1)[ids]]
    t.m[:] = 0.5
    t.shade(0.10 * np.sin(v * np.pi) - 0.45 * step(0.12, 0.0, np.minimum(v, 1 - v)) - 0.18 * step(0.05, 0.02, np.abs(v - 0.5)) + 0.04 * t.noise(0.01, 0.6))
    t.shade(-0.35 * step(0.012, 0.0, d))


def landscape(t):
    def go(d, rng):
        for y in range(N):
            k = y / N
            d.line([(0, y), (N, y)], fill=(int(150 + 70 * k), int(180 + 30 * k), int(205 - 25 * k)))
        d.ellipse([350, 70, 410, 130], fill=(250, 238, 200))
        for q, col in enumerate([(120, 138, 150), (92, 116, 104), (74, 98, 66), (110, 112, 62)]):
            a, p = rng.random() * 6, rng.uniform(1.5, 3)
            pts = [(x, 220 + q * 62 + 34 * np.sin(x / N * p * 3 + a) + 12 * np.sin(x / 31 + a)) for x in range(0, N + 8, 8)]
            d.polygon(pts + [(N, N), (0, N)], fill=col)
        for _ in range(26):
            x, y = rng.uniform(0, N), rng.uniform(330, 470)
            h = (y - 260) * 0.35
            d.polygon([(x, y - h), (x - h * 0.3, y), (x + h * 0.3, y)], fill=(40, 62, 44))
    picture(t, go)


def lighthouse(t):
    def go(d, rng):
        d.rectangle([0, 0, N, 300], fill=(146, 190, 214))
        for _ in range(7):
            x, y = rng.uniform(0, N), rng.uniform(20, 150)
            for q in range(4):
                d.ellipse([x + q * 22, y - 9 * (q % 2), x + 46 + q * 22, y + 26], fill=(238, 240, 240))
        d.rectangle([0, 300, N, N], fill=(48, 94, 126))
        for _ in range(60):
            x, y = rng.uniform(0, N), rng.uniform(305, N)
            d.line([(x, y), (x + rng.uniform(15, 60), y)], fill=(130, 172, 190), width=2)
        d.polygon([(200, 420), (N, 330), (N, N), (150, N)], fill=(120, 108, 88))
        for q in range(6):
            a, b = 330 - q * 3.5, 390 + q * 3.5
            d.polygon([(a, 150 + q * 40), (b, 150 + q * 40), (b + 3.5, 190 + q * 40), (a - 3.5, 190 + q * 40)], fill=(196, 52, 44) if q % 2 == 0 else (240, 238, 230))
        d.rectangle([340, 118, 380, 150], fill=(250, 226, 130))
        d.polygon([(332, 118), (388, 118), (360, 88)], fill=(60, 34, 34))
    picture(t, go)


def abstract(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(232, 224, 206))
        pal = [(190, 74, 52), (36, 62, 88), (222, 164, 62), (90, 122, 108), (40, 38, 40), (206, 150, 130)]
        for _ in range(11):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(40, 150)
            col = pal[rng.integers(6)]
            if rng.random() < 0.5:
                d.ellipse([x - r, y - r, x + r, y + r], fill=col)
            else:
                d.pieslice([x - r, y - r, x + r, y + r], 0, 180, fill=col)
        for _ in range(4):
            d.line([(rng.uniform(0, N), 0), (rng.uniform(0, N), N)], fill=(40, 38, 40), width=5)
    picture(t, go)


def portrait(t):
    """A framed family photo: people on a lawn, from far enough away."""
    def go(d, rng):
        d.rectangle([0, 0, N, 250], fill=(176, 196, 204))
        d.rectangle([0, 210, N, N], fill=(108, 134, 78))
        d.rectangle([60, 90, 330, 260], fill=(214, 206, 190))
        d.polygon([(40, 95), (350, 95), (195, 20)], fill=(96, 74, 66))
        for x in (100, 230):
            d.rectangle([x, 130, x + 50, 190], fill=(70, 86, 100))
        for x, h, col in ((150, 230, (60, 76, 120)), (240, 215, (170, 70, 70)), (320, 140, (226, 190, 80)), (390, 120, (80, 130, 120))):
            y = 470
            d.rectangle([x - 26, y - h * 0.45, x + 26, y], fill=(58, 56, 66))
            d.rounded_rectangle([x - 34, y - h * 0.85, x + 34, y - h * 0.40], 12, fill=col)
            r = 24
            d.ellipse([x - r, y - h * 0.85 - 2 * r + 4, x + r, y - h * 0.85 + 4], fill=[(222, 180, 150), (150, 104, 78)][x % 2])
            d.pieslice([x - r - 2, y - h * 0.85 - 2 * r, x + r + 2, y - h * 0.85 + 2], 180, 360, fill=(70, 48, 34))
    picture(t, go)


def kid_drawing(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(246, 244, 236))
        d.line([(0, 420), (N, 424)], fill=(70, 160, 70), width=22)
        d.ellipse([400, 20, 480, 100], outline=(240, 180, 30), width=12)
        d.rectangle([90, 230, 270, 415], outline=(200, 50, 50), width=10)
        d.line([(80, 235), (180, 130), (280, 235)], fill=(60, 80, 200), width=12)
        d.rectangle([155, 320, 205, 415], outline=(120, 80, 40), width=8)
        for x, s in ((340, 1.0), (430, 0.7)):
            y = 414
            d.ellipse([x - 24 * s, y - 150 * s, x + 24 * s, y - 102 * s], outline=(30, 30, 30), width=6)
            d.line([(x, y - 102 * s), (x, y - 45 * s)], fill=(150, 60, 170), width=8)
            for a in (-1, 1):
                d.line([(x, y - 45 * s), (x + a * 22 * s, y)], fill=(30, 30, 30), width=6)
                d.line([(x, y - 88 * s), (x + a * 34 * s, y - 70 * s)], fill=(30, 30, 30), width=6)
    picture(t, go)


def map_print(t):
    """An old map of the two peninsulas, roughly."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(190, 206, 200))
        low = [(300, 470), (160, 468), (150, 400), (128, 330), (150, 262), (190, 205), (220, 180), (262, 190), (300, 230), (296, 292), (330, 288), (356, 330), (340, 400)]
        up = [(24, 150), (90, 120), (130, 72), (160, 92), (150, 122), (240, 112), (300, 142), (330, 158), (240, 164), (180, 172), (130, 190), (90, 176)]
        for p in (low, up):
            d.polygon(p, fill=(226, 208, 164), outline=(96, 74, 50), width=4)
        for _ in range(26):
            p = low if rng.random() < 0.6 else up
            i, j = rng.integers(len(p)), rng.integers(len(p))
            c = np.mean(p, 0)
            a, b = (np.array(p[i]) + c) / 2, (np.array(p[j]) + c) / 2
            d.line([tuple(a), tuple(b)], fill=(150, 96, 70), width=2)
        d.rectangle([10, 10, N - 10, N - 10], outline=(96, 74, 50), width=5)
        d.ellipse([400, 60, 470, 130], outline=(96, 74, 50), width=4)
        d.line([(435, 50), (435, 140)], fill=(96, 74, 50), width=4)
    picture(t, go)


def stovetop(t):
    """Four coils on enamel."""
    t.c[:] = 0.5
    for cx, cy, r in ((0.27, 0.30, 0.17), (0.73, 0.30, 0.13), (0.27, 0.73, 0.13), (0.73, 0.73, 0.17)):
        d = np.hypot(X - cx, Y - cy)
        t.paint(step(r + 0.03, r + 0.02, d), (0.55, 0.55, 0.56))
        t.paint(step(r + 0.012, r + 0.004, d), (0.08, 0.08, 0.08))
        coil = np.abs((d / r * 4) % 1 - 0.5) < 0.27
        t.paint((coil & (d < r) & (d > r * 0.12)).astype(float), (0.20, 0.17, 0.17))


def glass_top(t):
    t.c[:] = (0.07, 0.07, 0.08)
    t.m[:] = 0
    for cx, cy, r in ((0.27, 0.30, 0.17), (0.73, 0.30, 0.12), (0.27, 0.73, 0.12), (0.73, 0.73, 0.17)):
        d = np.hypot(X - cx, Y - cy)
        t.paint(step(0.006, 0.003, np.abs(d - r)), (0.42, 0.42, 0.43))
        t.paint(0.5 * step(0.004, 0.002, np.abs(d - r * 0.6)), (0.30, 0.30, 0.31))


def controls(t):
    """An appliance's panel: dials, buttons, a display. Covers one unit; stretch it over the panel."""
    t.paint(((X > 0.40) & (X < 0.60) & (Y > 0.30) & (Y < 0.62)).astype(float), (0.05, 0.09, 0.08))
    for k in range(4):
        x = 0.435 + k * 0.042
        t.paint(((np.abs(X - x) < 0.012) & (np.abs(Y - 0.46) < 0.09)).astype(float), (0.32, 0.85, 0.60))
    for cx in (0.08, 0.20, 0.80, 0.92):
        d = np.hypot((X - cx) * 5.0, Y - 0.5)
        t.paint(step(0.30, 0.28, d), (0.13, 0.13, 0.14))
        t.paint(step(0.22, 0.20, d), (0.72, 0.72, 0.73))
        t.paint(((np.abs(X - cx) < 0.004) & (Y > 0.30) & (Y < 0.5)).astype(float), (0.10, 0.10, 0.10))
    for k in range(6):
        t.paint(((np.abs(X - 0.29 - 0.035 * (k % 2)) < 0.012) & (np.abs(Y - 0.3 - 0.2 * (k // 2)) < 0.05)).astype(float), (0.80, 0.80, 0.80))


def clock_face(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(236, 230, 212))
        for k in range(60):
            a = k * np.pi / 30
            r = 205 if k % 5 == 0 else 222
            d.line([(256 + r * np.sin(a), 256 - r * np.cos(a)), (256 + 236 * np.sin(a), 256 - 236 * np.cos(a))], fill=(30, 28, 26), width=12 if k % 5 == 0 else 4)
        d.line([(256, 256), (256 - 95, 256 - 85)], fill=(20, 20, 20), width=16)
        d.line([(256, 256), (256 + 60, 256 - 175)], fill=(20, 20, 20), width=10)
        d.ellipse([242, 242, 270, 270], fill=(150, 110, 50))
    picture(t, go)


# name, how, meters covered (x, y), roughness. Prints cover one unit.
SKINS = [
    ("MAPLE", maple, .9, .9, .40), ("OAK", oak, .9, .9, .50), ("WALNUT", walnut, .9, .9, .35), ("CHERRY", cherry, .9, .9, .30),
    ("MAHOGANY", mahogany, .9, .9, .25), ("PINE", pine_knots, .9, .9, .50), ("LIMED", limed, .9, .9, .65), ("BURL", burl, .7, .7, .25),
    ("CHIPBOARD", chipboard, .7, .7, .90), ("OLD_WOOD", old_wood, .9, .9, .75), ("BARN", barn_planks, .9, .9, .90), ("BUTCHER", butcher, .8, .8, .40),
    ("PAINT", paint, 1, 1, .50), ("CHIPPED", chipped, 1, 1, .85), ("RUBBED", rubbed, 1, 1, .85), ("CRACKLE", crackle, .4, .4, .80),
    ("PLANKS", planks, 1, 1, .70), ("BEAD", beadboard, .7, .7, .55), ("LOUVER", louvers, .5, .5, .60),
    ("RATTAN", rattan, .3, .3, .80), ("WICKER", wicker, .4, .4, .85), ("CANE", cane, .24, .24, .70), ("BAMBOO", bamboo, .4, .4, .45),
    ("BRUSHED", brushed, 1, 1, .28), ("STEEL", steel, 1, 1, .35), ("HAMMERED", hammered, .6, .6, .40), ("RUSTY", rusty, 1, 1, .85),
    ("GALVANIZED", galvanized, .8, .8, .40), ("RIBBED", ribbed_steel, .5, .5, .45), ("TREAD", tread_plate, .4, .4, .35), ("MESH", mesh, .25, .25, .50),
    ("ENAMEL", enamel, 1, 1, .15), ("PLASTIC", plastic, 1, 1, .40), ("PEBBLED", pebbled, .3, .3, .65),
    ("GRANITE", granite, .7, .7, .15), ("MARBLE", marble, .9, .9, .12), ("FORMICA", formica, .5, .5, .25), ("TERRAZZO", terrazzo, .6, .6, .20),
    ("TILES", tiles, .5, .5, .20),
    ("CLOTH", cloth, .4, .4, 1), ("TWEED", tweed, .4, .4, 1), ("STRIPED", striped, .5, .5, 1), ("PLAID", plaid, .5, .5, 1),
    ("FLOWERS", flowers, .5, .5, 1), ("DAMASK", damask, .5, .5, .8), ("CORDUROY", corduroy, .25, .25, 1), ("VELVET", velvet, .6, .6, .9),
    ("KNIT", knit, .25, .25, 1), ("LEATHER", leather, .5, .5, .45), ("LEATHER_WORN", leather_worn, .7, .7, .60), ("TUFTED", tufted, .7, .7, .60),
    ("QUILT", quilt, 1.2, 1.2, 1), ("CARDBOARD", cardboard, .5, .5, .90), ("CARTON", carton, 1, 1, .90),
    ("BOOKS", books, .6, .25, .80), ("PAPERBACKS", paperbacks, .6, .2, .80), ("CASES", cases, .4, .2, .50), ("PANTRY", pantry, .8, .28, .50),
    ("FOLDED", folded, .6, .5, 1), ("STOVETOP", stovetop, 1, 1, .30), ("GLASS_TOP", glass_top, 1, 1, .10),
    ("CONTROLS", controls, 1, 1, .40), ("CLOCK", clock_face, 1, 1, .50),
    ("LANDSCAPE", landscape, 1, 1, .50), ("LIGHTHOUSE", lighthouse, 1, 1, .50), ("ABSTRACT", abstract, 1, 1, .60), ("FAMILY", portrait, 1, 1, .30),
    ("DRAWING", kid_drawing, 1, 1, .90), ("MAP", map_print, 1, 1, .80),
]


def small(a, n):
    q = a.shape[0] // n
    return (a.reshape(n, q, n, q, 3).mean((1, 3)) + 0.5).astype(np.uint8)


def draw(job):
    """[colour, relief] at 256 px."""
    c, r = mt.draw(job)
    return small(c.astype(float), SIZE), r


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", type=Path, help="also save a labelled overview")
    ap.add_argument("--only", help="draw just these layers, for the sheet (nothing else is written)")
    a = ap.parse_args()
    jobs = SKINS
    assert len(jobs) < GRID * ROWS
    only = a.only.split(",") if a.only else None
    todo = [j for j in jobs if not only or j[0] in only]
    with ProcessPoolExecutor(4) as ex:
        out = dict(zip([j[0] for j in todo], ex.map(draw, todo)))
    if a.sheet:
        s, cols = SIZE, min(11, len(todo))
        im = Image.new("RGB", (cols * s, -(-len(todo) // cols) * (s + 14)), "white")
        d = ImageDraw.Draw(im)
        light = np.array([-0.45, 0.6, 0.66])
        for k, j in enumerate(todo):
            c, r = out[j[0]]
            nx, ny = r[..., 0] / 127.5 - 1, r[..., 1] / 127.5 - 1
            lit = np.clip(nx * light[0] + ny * light[1] + np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1)) * light[2], 0, 2) / light[2]
            im.paste(Image.fromarray(np.clip(c * lit[..., None], 0, 255).astype(np.uint8)), (k % cols * s, k // cols * (s + 14)))
            d.text((k % cols * s + 2, k // cols * (s + 14) + s), j[0], fill="black")
        im.save(a.sheet, quality=88)
    if only:
        return
    color = np.full((ROWS * SIZE, GRID * SIZE, 3), 128, np.uint8)
    relief = np.full((ROWS * SIZE, GRID * SIZE, 3), 128, np.uint8)
    relief[..., 2] = 255
    for k, j in enumerate(jobs, 1):              # layer 0: plain
        y, x = k // GRID * SIZE, k % GRID * SIZE
        color[y:y + SIZE, x:x + SIZE], relief[y:y + SIZE, x:x + SIZE] = out[j[0]]
    Image.fromarray(color).save(ROOT / "textures/furniture_color.jpg", quality=92, subsampling=0)
    Image.fromarray(relief).save(ROOT / "textures/furniture_relief.jpg", quality=94, subsampling=0)
    gd = ["class_name Skins", "extends RefCounted", "## Layer numbers of the furniture textures. Written by tools/make_furniture_textures.py: don't edit.",
          "## A vertex colour's alpha holds the layer (see of()), its RGB the tint.", ""]
    gd += [f"const {j[0]} := {k}" for k, j in enumerate(jobs, 1)]
    gd += [f"const COUNT := {len(jobs) + 1}", "", "", "## A colour with a furniture texture.", "static func of(skin: int, color: Color) -> Color:", "\treturn Color(color, skin / 255.0)", ""]
    (ROOT / "scripts/skins.gd").write_text("\n".join(gd))
    sh = ["// Furniture textures. Written by tools/make_furniture_textures.py: don't edit.",
          "// Meters covered (x, y) and roughness of each layer.", f"const vec3 SKIN[{len(jobs) + 1}] = {{\n\tvec3(1.0, 1.0, 0.7),"]
    sh += ["\t" + ", ".join(f"vec3({j[2]:.3f}, {j[3]:.3f}, {j[4]:.2f})" for j in jobs[q:q + 5]) + ("," if q + 5 < len(jobs) else "") for q in range(0, len(jobs), 5)]
    sh.append("};")
    (ROOT / "shaders/skins.gdshaderinc").write_text("\n".join(sh) + "\n")
    print(len(jobs), "layers")


if __name__ == "__main__":
    main()
