#!/usr/bin/env python3
"""Draws the furniture textures: woods, paints, metals, weaves, cloth, books, pictures, office things,
and the signs, goods and food of McFatface, All-Mart, Weijer, Speedball, Clown Bitch, Taco Shell and
Burger Queen, and of the hospitals (hospital_prints.py), the police and prisons (justice_prints.py), the schools (school_prints.py),
the fire stations (fire_prints.py), of vegetables and fruit (food_prints.py) and the airports (airport_prints.py).

Like make_textures.py (whose helpers it uses) everything is generated, so there is nothing to license.
(Only Burger Queen's lettering is somebody's: Lobster, SIL Open Font License, in tools/fonts.) Furniture
has its own, smaller set: 256 px per layer. Output:

  game/textures/furniture_color.webp   a 9 x 57 grid of 256 px layers in flat colours (lowpoly.py); alpha = how much the tint applies
  game/scripts/skins.gd                layer numbers for GDScript
  game/shaders/skins.gdshaderinc       sizes and roughness for the shader

Wood grain runs along x. Tinted areas are drawn around mid grey: the game shows colour * tint * 2.

  python3 tools/make_furniture_textures.py [--sheet sheet.jpg] [--only name,name]
"""
import argparse
from concurrent.futures import ProcessPoolExecutor
from functools import partial
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFont

import farm_prints
import food_prints
import hospital_prints
import justice_prints
import airport_prints
import fire_prints
import lowpoly
import school_prints
import make_textures as mt
from make_textures import N, X, Y, courses, grime, lines, spots, step, voronoi

SIZE = 256
GRID, ROWS = 9, 57
PAGE2 = 256                  # the first layer of SKINS2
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


# ------------------------------------------------------------------ offices: cloth and metal

def panel_cloth(t):
    """The heathered cloth of cubicle walls."""
    cloth(t, 60)
    t.shade(0.10 * t.noise(0.006, 0.3) + 0.03 * t.noise(0.02, 0.8))


def panel_weave(t):
    """The same, woven in little squares."""
    n = 24
    u, v = (X * n) % 1, (Y * n) % 1
    over = ((X * n).astype(int) + (Y * n).astype(int)) % 2 == 0
    r = np.where(over, np.sin(u * np.pi * 4), np.sin(v * np.pi * 4)) * 0.5 + 0.5
    edge = step(0.0, 0.14, np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)))
    t.h += r * edge * 0.0006
    t.shade(0.10 * over - 0.05 + 0.12 * (r - 0.5) - 0.18 * (1 - edge) + 0.06 * t.noise(0.006, 0.3))


def confetti(t):
    """What offices and waiting rooms sat on around 1992."""
    cloth(t, 60)
    for q in range(46):
        col = [(0.16, 0.42, 0.44), (0.58, 0.30, 0.42), (0.80, 0.66, 0.36), (0.80, 0.78, 0.74), (0.24, 0.24, 0.40)][q % 5]
        a, long, thin = t.rng.random() * np.pi, t.rng.uniform(0.012, 0.030), t.rng.uniform(0.003, 0.007)

        def fleck(dx, dy):
            u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
            if q % 3 == 0:
                v = v - 0.006 * np.sin(u * 260)
            t.paint(((np.abs(u) < long) & (np.abs(v) < thin)).astype(float) * 0.85, col)
        spots(t, 1, fleck)


def herringbone(t):
    n = 8
    u, v = (X * n) % 1, Y * 40
    s = (v + np.where(u < 0.5, u, 1 - u) * 6) % 1
    t.shade(0.34 * step(0.35, 0.5, s) * step(1.0, 0.85, s) - 0.14 + 0.06 * t.noise(0.006, 0.4))
    t.h += s * 0.0003


def chair_mesh(t):
    """The see-through net of a task chair, over the dark behind it."""
    n = 20
    u, v = (X * n + 0.5 * ((Y * n).astype(int) % 2)) % 1 - 0.5, (Y * n) % 1 - 0.5
    hole = step(0.40, 0.30, np.hypot(u, v * 0.85))
    t.paint(hole, (0.05, 0.05, 0.05), 0.35)
    t.h -= hole * 0.0010


def perforated(t):
    steel(t)
    n = 16
    u, v = (X * n + 0.5 * ((Y * n).astype(int) % 2)) % 1 - 0.5, (Y * n) % 1 - 0.5
    hole = step(0.27, 0.20, np.hypot(u, v))
    t.paint(hole, (0.05, 0.05, 0.05), 0.2)
    t.h -= hole * 0.0014


def slats(t):
    """Upright strips of wood with dark gaps: the fronts of reception desks."""
    n = 12
    veneer(t, 0.02, 0.05, 0, 3)
    t.shade(0.09 * t.noise(0.10, 1.4, 0.12, 6.0))
    ids = (X * n).astype(int)
    t.tone(ids, 0.05, 0.01)
    gap = step(0.008, 0.005, lines(("x", t.w), n))
    t.shade(-0.72 * gap)
    t.h -= gap * 0.008


def linoleum(t):
    """The tops of old steel desks."""
    t.shade(0.03 * t.noise(0.06, 1.6, 2.0, 1.0) + 0.02 * t.noise(0.01, 0.6) + 0.03 * step(1.6, 2.4, t.noise(0.12, 1.4)))


def cork(t):
    ids, d = voronoi(t, 2600, relax=0)
    t.tone(ids, 0.16, 0.03)
    t.shade(-0.18 * step(0.0025, 0.0, d))
    t.paint(0.5 * step(1.7, 2.3, t.noise(0.012, 0.5)), (0.25, 0.15, 0.08), 0.5)


def paper_edges(t):
    """The side of a pile of paper."""
    y = (Y * 46).astype(int)
    t.shade(0.16 * (t.rng.random(46)[y] - 0.6) - 0.10 * ((Y * 46) % 1 < 0.25) + 0.02 * t.noise(0.02))


# ------------------------------------------------------------------ offices: things on shelves, boards, machines

def _font(size):
    return ImageFont.load_default(size)


def _words(d, rng, x0, x1, y, size, col, lines_=1, gap=1.7, ragged=0.35):
    """Lines of writing too small to read."""
    for q in range(lines_):
        x, end = x0, x1 - (x1 - x0) * ragged * rng.random()
        while x < end:
            w = size * rng.uniform(1.0, 4.2)
            d.rectangle([x, y, min(x + w, end), y + size * 0.62], fill=col)
            x += w + size * 0.55
        y += size * gap
    return y


def _scrawl(d, rng, x0, x1, y, size, col, width=3):
    """A line of handwriting."""
    x = x0
    while x < x1:
        w = size * rng.uniform(1.2, 3.2)
        pts = [(x + w * q / 9, y + size * 0.5 * np.sin(q * 2.2 + rng.random()) * rng.uniform(0.4, 1.0)) for q in range(10)]
        d.line(pts, fill=col, width=width, joint="curve")
        x += w + size * 0.6


MARKERS = [(30, 50, 140), (190, 40, 40), (30, 120, 60), (40, 40, 44)]


def whiteboard(t):
    """Boxes and arrows, a list, half wiped away."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(238, 240, 241))
        for _ in range(8):
            x, y = rng.uniform(0, N), rng.uniform(0, N)
            d.ellipse([x - 90, y - 26, x + 90, y + 26], fill=(230, 233, 238))
        d.text((28, 18), "Q4 PLAN", font=_font(44), fill=MARKERS[0])
        d.line([(26, 72), (230, 70)], fill=MARKERS[0], width=5)
        for q in range(6):
            y = 108 + q * 38
            d.rectangle([32, y - 9, 50, y + 9], outline=MARKERS[3], width=3)
            if q < 3:
                d.line([(34, y), (41, y + 8), (54, y - 14)], fill=MARKERS[2], width=4)
            _scrawl(d, rng, 66, rng.uniform(170, 240), y, 14, MARKERS[3 if q % 3 else 1])
        at = [(300, 60), (420, 60), (360, 170), (300, 280), (430, 280)]
        for a, b in ((0, 2), (1, 2), (2, 3), (2, 4)):
            d.line([(at[a][0] + 34, at[a][1] + 46), (at[b][0] + 34, at[b][1])], fill=MARKERS[1], width=4)
        for n, (x, y) in enumerate(at):
            d.rounded_rectangle([x, y, x + 72, y + 46], 8, outline=MARKERS[n % 3], width=4, fill=(238, 240, 241))
            _scrawl(d, rng, x + 10, x + 58, y + 23, 10, MARKERS[n % 3])
        d.line([(300, 370), (300, 480), (480, 480)], fill=MARKERS[3], width=4)
        d.line([(304, 468), (345, 440), (385, 452), (430, 400), (474, 378)], fill=MARKERS[2], width=5)
        d.text((40, 370), "ship 10/15 !!", font=_font(34), fill=MARKERS[1])
        d.ellipse([20, 358, 270, 424], outline=MARKERS[1], width=4)
        _scrawl(d, rng, 40, 220, 458, 14, MARKERS[0])
    picture(t, go)


def sticky_board(t):
    """A board full of sticky notes in columns."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(240, 241, 241))
        pal = [(250, 226, 96), (246, 150, 170), (140, 206, 230), (170, 220, 130), (248, 180, 90)]
        for c, head in enumerate(("TO DO", "DOING", "DONE")):
            x0 = 14 + c * 168
            d.text((x0 + 18, 10), head, font=_font(30), fill=MARKERS[3])
            if c:
                d.line([(x0 - 6, 10), (x0 - 6, N - 14)], fill=MARKERS[0], width=4)
            for q in range((8, 5, 7)[c]):
                x, y = x0 + (q % 2) * 78 + rng.uniform(-4, 4), 58 + q // 2 * 88 + rng.uniform(-7, 7)
                d.rectangle([x + 3, y + 4, x + 72, y + 74], fill=(206, 206, 204))
                d.rectangle([x, y, x + 69, y + 69], fill=pal[rng.integers(5)])
                for k in range(3):
                    _scrawl(d, rng, x + 8, x + rng.uniform(36, 58), y + 16 + k * 18, 8, (70, 66, 60), 2)
        _scrawl(d, rng, 370, 490, 480, 14, MARKERS[1])
    picture(t, go)


def chalkboard(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(44, 74, 60))
        for _ in range(26):
            x, y, w = rng.uniform(-60, N), rng.uniform(0, N), rng.uniform(60, 240)
            d.line([(x, y), (x + w, y + rng.uniform(-30, 30))], fill=(54, 86, 71), width=int(rng.uniform(12, 34)))
        chalk = (218, 222, 212)
        d.text((40, 30), "AGENDA", font=_font(48), fill=chalk)
        d.line([(38, 90), (240, 86)], fill=chalk, width=4)
        for q in range(5):
            d.text((44, 116 + q * 56), str(q + 1) + ".", font=_font(32), fill=chalk)
            _scrawl(d, rng, 90, rng.uniform(200, 290), 136 + q * 56, 16, chalk)
        d.ellipse([340, 120, 470, 250], outline=(230, 200, 110), width=5)
        d.line([(405, 185), (405, 120)], fill=(230, 200, 110), width=5)
        d.line([(405, 185), (460, 220)], fill=(230, 200, 110), width=5)
        for q in range(5):
            d.rectangle([330 + q * 32, 440 - q * 24, 352 + q * 32, 462], outline=chalk, width=4)
    picture(t, go)


def pinboard(t):
    """Cork with notices, photos and a schedule pinned to it."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(186, 142, 96))
        for _ in range(2600):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(1, 4)
            k = rng.uniform(-26, 20)
            d.ellipse([x - r, y - r, x + r, y + r], fill=(int(186 + k), int(142 + k), int(96 + k)))
        sheets = [(24, 26, 150, 190), (196, 18, 130, 100), (352, 30, 132, 176), (190, 140, 140, 180), (30, 244, 124, 92), (30, 356, 150, 130), (350, 232, 136, 104), (206, 346, 116, 140), (356, 360, 124, 126)]
        pal = [(244, 243, 238), (250, 240, 170), (244, 243, 238), (240, 246, 250), (244, 190, 180), (200, 226, 200), (244, 243, 238), (250, 214, 160), (244, 243, 238)]
        for n, (x, y, w, h) in enumerate(sheets):
            x, y = x + rng.uniform(-7, 7), y + rng.uniform(-7, 7)
            d.rectangle([x + 4, y + 5, x + w + 4, y + h + 5], fill=(142, 104, 68))
            d.rectangle([x, y, x + w, y + h], fill=pal[n])
            if n == 3:
                for r in range(7):
                    for c in range(5):
                        d.rectangle([x + 8 + c * 25, y + 34 + r * 20, x + 31 + c * 25, y + 52 + r * 20], outline=(120, 130, 150), fill=(214, 226, 240) if (r + c) % 3 else (250, 200, 130))
                _words(d, rng, x + 12, x + w - 12, y + 12, 14, (50, 60, 90), 1, ragged=0.1)
            elif n in (1, 6):
                d.rectangle([x + 7, y + 7, x + w - 7, y + h - 22], fill=(120, 160, 190))
                d.polygon([(x + 7, y + h - 22), (x + w * 0.4, y + h * 0.4), (x + w - 7, y + h - 22)], fill=(88, 116, 80))
            else:
                yy = _words(d, rng, x + 12, x + w - 12, y + 14, 15, [(170, 40, 40), (40, 60, 130), (40, 40, 44)][n % 3], 1, ragged=0.2)
                _words(d, rng, x + 12, x + w - 12, yy + 6, 7, (110, 110, 114), int((h - 50) / 13), 1.8)
            c = [(200, 30, 30), (30, 80, 180), (240, 200, 40), (30, 140, 70)][n % 4]
            d.ellipse([x + w / 2 - 6, y + 1, x + w / 2 + 6, y + 13], fill=c)
    picture(t, go)


def binders(t):
    """Ring binders side by side: a label and a finger hole on each."""
    n = 13
    w = t.rng.choice([0.045, 0.06, 0.075], n)
    ids, d, lu, lv = courses(t, 1, t.hm, lambda q: w, lambda q: 0)
    pal = np.array([(0.12, 0.12, 0.14), (0.12, 0.12, 0.14), (0.16, 0.24, 0.46), (0.86, 0.86, 0.84), (0.60, 0.13, 0.13), (0.86, 0.86, 0.84), (0.20, 0.38, 0.28), (0.40, 0.42, 0.45)])
    pick = t.rng.integers(0, len(pal), n)[ids]
    t.c = pal[pick]
    t.m[:] = 0
    v = lv / t.hm
    t.paint(((v > 0.16) & (v < 0.50) & (d > 0.007)).astype(float), (0.93, 0.92, 0.88))
    marks = (Y * 40).astype(int)
    t.paint(((v > 0.20) & (v < 0.46) & (d > 0.014) & (marks % 2 == 0) & (t.rng.random((n, 41))[ids, marks] > 0.3)).astype(float) * 0.8, (0.22, 0.22, 0.28))
    mid = (np.cumsum(w) - w / 2) * t.w / w.sum()
    r = np.hypot(t.x - mid[ids], (v - 0.76) * t.hm)
    t.paint(step(0.0145, 0.0125, r), (0.55, 0.56, 0.57))
    t.paint(step(0.0110, 0.0095, r), (0.04, 0.04, 0.04))
    t.shade(-0.55 * step(0.004, 0.0, d))
    t.h += step(0, 0.006, d) * 0.003


def folders(t):
    """Folders on open shelves, with coloured tabs, as in a records room."""
    n = 92
    i = (X * n).astype(int)
    u = (X * n) % 1
    pal = np.array([(0.86, 0.78, 0.58), (0.84, 0.75, 0.54), (0.88, 0.81, 0.64), (0.80, 0.72, 0.52), (0.62, 0.70, 0.60)])
    t.c = pal[t.rng.integers(0, 5, n)[i]]
    t.m[:] = 0
    t.shade(-0.35 * step(0.16, 0.0, np.minimum(u, 1 - u)) + 0.02 * t.noise(0.02))
    tabs = np.array([(0.80, 0.18, 0.16), (0.92, 0.62, 0.14), (0.20, 0.46, 0.72), (0.24, 0.56, 0.34), (0.52, 0.28, 0.60), (0.92, 0.84, 0.30), (0.90, 0.90, 0.88)])
    for k, y in enumerate((0.34, 0.46, 0.58)):
        # The same colour for a run of folders: they are filed in order.
        run = np.repeat(t.rng.integers(0, 7, n), 3 + k * 2)[:n] if k < 2 else t.rng.integers(0, 7, n)
        t.paint((np.abs(Y - y) < 0.05).astype(float) * (t.rng.random(n)[i] < 0.9), tabs[run[i]].reshape(N, N, 3), 0.0)
    t.shade(-0.4 * step(0.16, 0.0, np.minimum(u, 1 - u)))
    top = t.rng.uniform(0.02, 0.10, n)[i]
    t.paint((Y < top).astype(float), (0.06, 0.05, 0.05))


def archive_box(t):
    """The end of a white cardboard file box: a hand hole, a printed form, a scrawl."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(224, 221, 212))
        d.rounded_rectangle([176, 70, 336, 122], 26, fill=(40, 36, 32))
        for y in (190, 240, 290):
            d.rectangle([60, y, 120, y + 12], fill=(60, 84, 130))
            d.line([(130, y + 16), (450, y + 16)], fill=(60, 84, 130), width=3)
        _scrawl(d, rng, 146, 380, 190, 22, (40, 40, 46), 6)
        _scrawl(d, rng, 146, 300, 242, 20, (40, 40, 46), 6)
        d.text((150, 262), "1997-99", font=_font(34), fill=(40, 40, 46))
        d.rectangle([60, 350, 450, 440], outline=(60, 84, 130), width=4)
        d.text((84, 364), "RECORDS", font=_font(64), fill=(60, 84, 130))
    picture(t, go)


def servers(t):
    """The front of a full equipment rack: 14 units, about 0.6 m of it."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(22, 22, 24))
        y, u = 0, N / 14
        for k, units in enumerate((1, 1, 2, 2, 1, 2, 1, 2, 1, 1)):
            h = units * u
            shade = [(38, 39, 42), (52, 54, 58), (30, 31, 34), (70, 72, 76)][rng.integers(4)]
            d.rectangle([26, y + 2, N - 26, y + h - 2], fill=shade)
            for x in (12, N - 13):
                d.ellipse([x - 4, y + h / 2 - 4, x + 4, y + h / 2 + 4], fill=(110, 110, 112))
            if units == 2:
                for q in range(8):
                    d.rectangle([110 + q * 45, y + 9, 150 + q * 45, y + h - 9], fill=(20, 20, 22), outline=(86, 88, 92))
                    d.rectangle([140 + q * 45, y + 14, 146 + q * 45, y + 20], fill=(60, 220, 110) if rng.random() < 0.8 else (240, 150, 40))
            elif k % 2:
                for q in range(24):
                    d.rectangle([80 + q * 16, y + 8, 91 + q * 16, y + h - 12], fill=(10, 10, 12), outline=(90, 92, 96))
                    if rng.random() < 0.6:
                        d.rectangle([82 + q * 16, y + h - 9, 87 + q * 16, y + h - 6], fill=(70, 210, 100))
            else:
                for q in range(60):
                    d.line([(130 + q * 5.4, y + 9), (130 + q * 5.4, y + h - 9)], fill=(14, 14, 16), width=3)
                d.rectangle([60, y + 12, 68, y + 20], fill=(70, 140, 240))
            d.rectangle([40, y + 10, 52, y + h - 10], fill=(12, 12, 14))
            y += h
    picture(t, go)


def patch_panel(t):
    """Switches and patch panels with their bundles of cable."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(26, 26, 28))
        for k in range(6):
            y = k * 85
            d.rectangle([20, y + 4, N - 20, y + 38], fill=(46, 48, 52) if k % 2 else (190, 192, 194))
            for q in range(24):
                d.rectangle([44 + q * 18, y + 12, 57 + q * 18, y + 28], fill=(12, 12, 14))
        pal = [(40, 90, 190), (40, 90, 190), (220, 190, 60), (190, 60, 50), (120, 122, 126), (60, 150, 90)]
        for _ in range(64):
            k, q = rng.integers(6), rng.integers(24)
            x, y = 50 + q * 18, k * 85 + 22
            side = 8 + rng.random() * 14 if q < 12 else N - 8 - rng.random() * 14
            col = pal[rng.integers(6)]
            pts = [(x, y), (x, y + 24 + rng.random() * 14), ((x + side) / 2, y + 40 + rng.random() * 14), (side, y + 56), (side, y + 140)]
            d.line(pts, fill=col, width=5, joint="curve")
    picture(t, go)


def snacks(t):
    """Behind the glass of a vending machine: bags, bars and candy on their coils."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(20, 21, 24))
        pal = [(206, 50, 40), (240, 180, 40), (50, 100, 190), (60, 150, 80), (230, 120, 40), (130, 60, 140), (235, 232, 222), (120, 70, 40), (40, 160, 180)]
        for r in range(6):
            y1 = 78 + r * 85
            d.rectangle([0, y1 - 74, N, y1], fill=(34, 36, 41))
            n = 5 if r < 3 else 9
            w = N / n
            for q in range(n):
                a, b = pal[rng.integers(9)], pal[rng.integers(9)]
                x = q * w
                top = y1 - (66 if r < 3 else 44 + rng.uniform(-6, 6))
                if rng.random() < 0.10:
                    continue                      # sold out
                d.rounded_rectangle([x + 7, top, x + w - 7, y1 - 6], 6 if r < 3 else 3, fill=a)
                d.ellipse([x + 13, top + 14, x + w - 13, y1 - 22], fill=b)
                d.rectangle([x + 9, top + 2, x + w - 9, top + 7], fill=tuple(int(v * 0.75) for v in a))
                d.rectangle([x + w * 0.3, (top + y1) / 2 - 7, x + w * 0.7, (top + y1) / 2 - 1], fill=(245, 244, 238))
            d.rectangle([0, y1 - 4, N, y1 + 6], fill=(150, 152, 156))
            for q in range(n):
                d.rectangle([q * w + w / 2 - 12, y1 - 3, q * w + w / 2 + 12, y1 + 5], fill=(240, 236, 200))
    picture(t, go)


def cold_drinks(t):
    """The lit front of a drinks machine, of no brand in particular."""
    def go(d, rng):
        for y in range(N):
            k = y / N
            d.line([(0, y), (N, y)], fill=(int(24 + 20 * k), int(70 + 80 * k), int(150 + 60 * k)))
        for a, b, col in ((250, 40, (230, 240, 248)), (300, 46, (120, 190, 230)), (350, 52, (230, 240, 248))):
            pts = [(x, a + b * np.sin(x / N * 6.3)) for x in range(0, N + 8, 8)]
            d.line(pts, fill=col, width=20, joint="curve")
        d.text((60, 30), "ICE", font=_font(120), fill=(245, 248, 250))
        d.text((210, 128), "COLD", font=_font(100), fill=(250, 220, 90))
        for _ in range(46):
            x, y, r = rng.uniform(0, N), rng.uniform(380, N), rng.uniform(3, 12)
            d.ellipse([x - r, y - r, x + r, y + r], outline=(200, 226, 240), width=2)
    picture(t, go)


def copier_panel(t):
    """The controls of a copier: a touch screen, number keys, a green button."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(70, 74, 80))
        d.rounded_rectangle([30, 60, 300, 450], 16, fill=(16, 20, 26))
        d.rectangle([46, 80, 284, 430], fill=(60, 92, 130))
        for q in range(6):
            x, y = 60 + q % 2 * 112, 100 + q // 2 * 108
            d.rounded_rectangle([x, y, x + 98, y + 90], 8, fill=(190, 206, 222))
            d.rectangle([x + 30, y + 18, x + 68, y + 62], fill=(90, 110, 140))
        for q in range(12):
            x, y = 330 + q % 3 * 52, 70 + q // 3 * 72
            d.rounded_rectangle([x, y, x + 40, y + 52], 8, fill=(206, 208, 210))
        d.ellipse([400, 374, 476, 450], fill=(50, 170, 80))
        d.ellipse([330, 384, 386, 440], fill=(200, 70, 50))
    picture(t, go)


def keyboard(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(70, 70, 70))
        for r in range(6):
            x, y = 8, 8 + r * 84
            widths = [1] * 21 if r != 4 else [1.3, 1.3, 1.3, 6.2, 1.3, 1.3, 1.3] + [1] * 7
            k = (N - 16) / sum(widths)
            for w in widths:
                d.rounded_rectangle([x + 2, y + 5, x + w * k - 2, y + 74], 5, fill=(150, 150, 150))
                d.rounded_rectangle([x + 4, y + 9, x + w * k - 4, y + 62], 4, fill=(176, 176, 176))
                x += w * k
    picture(t, go, 1.0)


def certificate(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(244, 238, 218))
        for k, w in ((14, 6), (30, 3), (40, 10)):
            d.rectangle([k, k, N - k, N - k], outline=(150, 120, 60), width=w)
        d.text((104, 74), "CERTIFICATE", font=_font(50), fill=(50, 50, 80))
        _words(d, rng, 150, 370, 150, 12, (120, 116, 110), 1, ragged=0.0)
        _scrawl(d, rng, 120, 390, 214, 34, (40, 40, 60), 5)
        d.line([(110, 250), (400, 250)], fill=(120, 116, 110), width=2)
        _words(d, rng, 100, 412, 282, 11, (120, 116, 110), 3, ragged=0.15)
        d.ellipse([222, 366, 292, 436], fill=(196, 156, 50))
        d.ellipse([234, 378, 280, 424], fill=(222, 186, 84))
        d.polygon([(236, 428), (226, 478), (246, 464), (257, 436)], fill=(170, 44, 40))
        d.polygon([(278, 428), (288, 478), (268, 464), (257, 436)], fill=(170, 44, 40))
        for x in (84, 320):
            _scrawl(d, rng, x, x + 90, 408, 16, (40, 40, 60), 3)
            d.line([(x, 430), (x + 110, 430)], fill=(120, 116, 110), width=2)
    picture(t, go)


def charts(t):
    """A sales poster: bars, a rising line, a pie."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(246, 247, 248))
        d.rectangle([0, 0, N, 70], fill=(36, 62, 104))
        d.text((24, 12), "SALES BY REGION", font=_font(42), fill=(246, 247, 248))
        pal = [(48, 104, 168), (222, 130, 46), (90, 150, 90), (170, 60, 60)]
        d.line([(44, 100), (44, 300), (300, 300)], fill=(90, 90, 96), width=4)
        for q in range(8):
            h = 50 + q * 16 + rng.uniform(-24, 24)
            d.rectangle([58 + q * 30, 298 - h, 80 + q * 30, 298], fill=pal[q % 2])
        a = 0
        for k, part in enumerate((130, 95, 80, 55)):
            d.pieslice([336, 110, 486, 260], a, a + part, fill=pal[k])
            a += part
        d.line([(40, 340), (40, 486), (486, 486)], fill=(90, 90, 96), width=4)
        d.line([(44 + q * 48, 470 - q * 11 - rng.uniform(0, 26)) for q in range(10)], fill=pal[3], width=7, joint="curve")
        _words(d, rng, 330, 490, 284, 10, (120, 120, 126), 2)
    picture(t, go)


def calendar(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(248, 247, 242))
        for y in range(236):
            k = y / 236
            d.line([(0, y), (N, y)], fill=(int(120 + 90 * k), int(160 + 40 * k), int(200 - 30 * k)))
        d.polygon([(0, 236), (0, 150), (90, 100), (190, 170), (300, 70), (420, 160), (N, 120), (N, 236)], fill=(82, 100, 96))
        d.rectangle([0, 206, N, 236], fill=(92, 126, 150))
        d.rectangle([0, 236, N, 280], fill=(170, 44, 40))
        d.text((170, 238), "OCTOBER", font=_font(36), fill=(248, 247, 242))
        for q in range(35):
            x, y = 8 + q % 7 * 71, 288 + q // 7 * 44
            d.rectangle([x, y, x + 69, y + 42], outline=(170, 170, 172), width=2)
            if 2 <= q < 33:
                d.text((x + 6, y + 3), str(q - 1), font=_font(20), fill=(180, 40, 40) if q % 7 == 0 else (60, 60, 64))
            if 2 <= q < 16 and rng.random() < 0.9:
                d.line([(x + 6, y + 38), (x + 62, y + 4)], fill=(40, 40, 60), width=3)
    picture(t, go)


def blueprint(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(38, 72, 128))
        for q in range(0, N, 32):
            d.line([(q, 0), (q, N)], fill=(52, 88, 146))
            d.line([(0, q), (N, q)], fill=(52, 88, 146))
        w = (222, 232, 244)
        d.rectangle([60, 70, 400, 330], outline=w, width=7)
        for a in ([(60, 190), (210, 190)], [(210, 70), (210, 250)], [(300, 200), (400, 200)], [(300, 200), (300, 330)]):
            d.line(a, fill=w, width=6)
        d.arc([210, 250, 290, 330], 180, 270, fill=w, width=3)
        for x in range(80, 200, 20):
            d.line([(x, 260), (x, 326)], fill=w, width=2)
        for a in ([(60, 40), (400, 40)], [(440, 70), (440, 330)]):
            d.line(a, fill=w, width=2)
        d.rectangle([300, 380, 490, 490], outline=w, width=3)
        _words(d, rng, 312, 478, 394, 11, w, 5)
        _words(d, rng, 60, 260, 392, 10, w, 5)
    picture(t, go)


def papers(t):
    """A desk pad with papers left lying on it, seen from above."""
    def go(d, rng):
        im = d._image
        d.rectangle([0, 0, N, N], fill=(48, 50, 50))
        d.rectangle([0, 0, 34, N], fill=(34, 34, 36))
        d.rectangle([N - 34, 0, N, N], fill=(34, 34, 36))
        for q in range(7):
            sheet = Image.new("RGBA", (210, 272), (0, 0, 0, 0))
            e = ImageDraw.Draw(sheet)
            e.rectangle([5, 6, 209, 271], fill=(0, 0, 0, 70))
            e.rectangle([0, 0, 203, 264], fill=(244, 243, 239, 255) if q % 4 else (250, 238, 160, 255))
            _words(e, rng, 18, 184, 20, 12, (70, 72, 90, 255), 1, ragged=0.5)
            if q % 3 == 1:
                for k in range(7):
                    e.rectangle([20 + k * 23, 200 - k * 15, 36 + k * 23, 236], fill=(70, 110, 170, 255))
                _words(e, rng, 18, 184, 48, 7, (130, 130, 136, 255), 4)
            else:
                _words(e, rng, 18, 184, 48, 7, (130, 130, 136, 255), 15)
            turn = sheet.rotate(rng.uniform(-28, 28), expand=True, resample=Image.BICUBIC)
            im.paste(turn, (int(-20 + (q * 0.38 % 1) * 300), int(-10 + (q * 0.62 % 1) * 230)), turn)
    picture(t, go)


def mail(t):
    """Envelopes and slips lying in a pigeonhole, seen from the front."""
    y = (Y * 14).astype(int)
    pal = np.array([(0.93, 0.92, 0.88), (0.90, 0.90, 0.90), (0.80, 0.66, 0.44), (0.93, 0.92, 0.88), (0.70, 0.80, 0.88), (0.94, 0.86, 0.60)])
    t.c = pal[t.rng.integers(0, 6, 14)[y]]
    t.m[:] = 0
    end = t.rng.uniform(0.70, 1.0, 14)[y]
    t.shade(-0.30 * ((Y * 14) % 1 < 0.22) + 0.02 * t.noise(0.02))
    t.paint((X > end).astype(float), (0.10, 0.09, 0.08))


def magazines(t):
    """Covers in a rack."""
    def go(d, rng):
        pal = [(196, 50, 44), (240, 200, 60), (40, 90, 150), (60, 140, 110), (236, 234, 226), (120, 60, 120), (230, 130, 50), (40, 40, 46)]
        n = 4
        for q in range(n):
            x0, x1 = q * N / n + 5, (q + 1) * N / n - 5
            a, b = pal[(q * 3 + 1) % 8], pal[(q * 5 + 2) % 8]
            d.rectangle([x0 - 5, 0, x1 + 5, N], fill=(30, 28, 26))
            d.rectangle([x0, 30, x1, N], fill=a)
            d.rectangle([x0 + 8, 44, x1 - 8, 112], fill=(246, 244, 238) if q % 2 else b)
            c = (x0 + x1) / 2
            d.ellipse([c - 34, 170, c + 34, 270], fill=(222, 180, 150) if q % 2 else (150, 104, 78))
            d.pieslice([c - 42, 156, c + 42, 270], 180, 360, fill=(60, 42, 32))
            d.rectangle([c - 48, 270, c + 48, 420], fill=b)
            _words(d, rng, x0 + 10, x1 - 10, 436, 14, (246, 244, 238), 3)
    picture(t, go)


def notice(t):
    """The posters every employer has to hang up."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(244, 243, 238))
        for x, col, head in ((0, (30, 74, 140), "YOUR RIGHTS"), (256, (176, 44, 40), "SAFETY")):
            d.rectangle([x + 4, 4, x + 252, 60], fill=col)
            d.text((x + 16, 14), head, font=_font(34), fill=(246, 246, 242))
            _words(d, rng, x + 14, x + 242, 76, 8, (90, 90, 96), 13, 1.8, 0.2)
        d.rectangle([4, 276, 252, 326], fill=(236, 190, 60))
        d.text((18, 284), "NOTICE", font=_font(36), fill=(40, 40, 44))
        _words(d, rng, 14, 242, 340, 8, (90, 90, 96), 11, 1.8, 0.2)
        d.rectangle([260, 276, 508, 506], fill=(46, 128, 84))
        d.rectangle([362, 300, 406, 432], fill=(246, 246, 242))
        d.rectangle([318, 344, 450, 388], fill=(246, 246, 242))
        _words(d, rng, 276, 492, 452, 12, (246, 246, 242), 2)
    picture(t, go)


def teamwork(t):
    """A framed print that is meant to inspire."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(12, 12, 14))
        for y in range(40, 350):
            k = (y - 40) / 310
            d.line([(60, y), (452, y)], fill=(int(250 - 110 * k), int(170 - 30 * k), int(90 + 60 * k)))
        d.ellipse([220, 180, 292, 252], fill=(255, 236, 180))
        d.polygon([(60, 350), (60, 280), (150, 220), (220, 290), (320, 190), (452, 300), (452, 350)], fill=(50, 42, 60))
        for q in range(4):
            x = 260 + q * 17
            d.line([(x, 240 - q * 14), (x, 222 - q * 14)], fill=(14, 12, 18), width=6)
            d.ellipse([x - 4, 212 - q * 14, x + 4, 221 - q * 14], fill=(14, 12, 18))
        d.text((110, 380), "TEAMWORK", font=_font(56), fill=(236, 232, 222))
        _words(d, rng, 130, 390, 456, 9, (150, 148, 140), 1, ragged=0.0)
    picture(t, go)


# ------------------------------------------------------------------ McFatface restaurants

RED, YELLOW, CREAM, DARK = (200, 28, 30), (252, 196, 32), (255, 246, 222), (38, 26, 24)
BUN, PATTY, CHEESE, SALAD = (222, 150, 70), (96, 54, 34), (252, 190, 50), (110, 170, 60)


def fat(d, x, y, text, px, fill, wide=0.0, anchor="mm", edge=None):
    """Overpass, fattened up."""
    k = max(1, round(px * (0.045 + wide)))
    if edge:
        d.text((x, y), text, font=_font(px), fill=edge, anchor=anchor, stroke_width=k + max(3, round(px * 0.05)), stroke_fill=edge)
    d.text((x, y), text, font=_font(px), fill=fill, anchor=anchor, stroke_width=k, stroke_fill=fill)


def fat_face(d, cx, cy, r, line=DARK):
    """The man himself: round, rosy, and with more than one chin."""
    skin, low = (255, 206, 60), (238, 170, 40)
    w = max(2, round(r * 0.045))
    for k, (wide, y) in enumerate(((0.92, 0.80), (0.98, 0.58), (1.02, 0.34))):          # chins
        d.ellipse([cx - r * wide, cy + r * (y - 0.50), cx + r * wide, cy + r * (y + 0.38)], fill=low if k < 2 else skin, outline=line, width=w)
    d.ellipse([cx - r * 0.92, cy - r * 0.98, cx + r * 0.92, cy + r * 0.66], fill=skin, outline=line, width=w)
    d.ellipse([cx - r * 0.99, cy - r * 0.10, cx + r * 0.99, cy + r * 0.62], fill=skin)
    d.arc([cx - r * 1.02, cy - r * 0.16, cx + r * 1.02, cy + r * 0.70], -14, 194, fill=line, width=w)
    for e in (-1, 1):
        d.ellipse([cx + e * r * 0.62 - r * 0.21, cy + r * 0.02, cx + e * r * 0.62 + r * 0.21, cy + r * 0.40], fill=(250, 132, 84))      # cheeks
        d.ellipse([cx + e * r * 0.30 - r * 0.11, cy - r * 0.36, cx + e * r * 0.30 + r * 0.11, cy - r * 0.06], fill=line)
        d.ellipse([cx + e * r * 0.30 - r * 0.03, cy - r * 0.32, cx + e * r * 0.30 + r * 0.05, cy - r * 0.22], fill=(255, 255, 255))
        d.arc([cx + e * r * 0.32 - r * 0.18, cy - r * 0.56, cx + e * r * 0.32 + r * 0.18, cy - r * 0.30], 200, 340, fill=line, width=w)
    d.ellipse([cx - r * 0.12, cy - r * 0.08, cx + r * 0.12, cy + r * 0.13], fill=low, outline=line, width=max(1, w // 2))
    d.chord([cx - r * 0.42, cy - r * 0.10, cx + r * 0.42, cy + r * 0.50], 12, 168, fill=(150, 20, 24), outline=line, width=w)
    d.chord([cx - r * 0.20, cy + r * 0.26, cx + r * 0.20, cy + r * 0.52], 200, 340, fill=(240, 120, 110))
    # A paper hat, much too small.
    d.polygon([(cx - r * 0.44, cy - r * 0.84), (cx + r * 0.44, cy - r * 0.84), (cx + r * 0.36, cy - r * 1.16), (cx, cy - r * 1.30), (cx - r * 0.36, cy - r * 1.16)], fill=(250, 250, 246), outline=line)
    d.rectangle([cx - r * 0.44, cy - r * 0.95, cx + r * 0.44, cy - r * 0.83], fill=RED, outline=line)


def burger(d, cx, cy, w, layers=2, cheese=True):
    h = w * 0.13
    y = cy + h * (layers + 1.2)
    d.rounded_rectangle([cx - w / 2, y - h, cx + w / 2, y], h * 0.5, fill=BUN)
    for k in range(layers):
        y -= h
        d.rounded_rectangle([cx - w * 0.53, y - h * 0.95, cx + w * 0.53, y], h * 0.45, fill=PATTY)
        if cheese:
            d.polygon([(cx - w * 0.52, y - h), (cx + w * 0.52, y - h), (cx + w * 0.30, y - h * 0.35), (cx + w * 0.1, y - h), (cx - w * 0.2, y - h * 0.3)], fill=CHEESE)
        y -= h * 0.2
    d.rounded_rectangle([cx - w * 0.55, y - h * 1.25, cx + w * 0.55, y - h * 0.75], h * 0.2, fill=SALAD)
    d.chord([cx - w / 2, y - h * 4.6, cx + w / 2, y + h * 2.2], 180, 360, fill=BUN)
    for q in range(9):
        d.ellipse([cx + w * 0.085 * (q - 4) - 2, y - h * (3.0 - abs(q - 4) * 0.3) - (q % 2) * h * 0.5, cx + w * 0.085 * (q - 4) + 3, y - h * (2.7 - abs(q - 4) * 0.3) - (q % 2) * h * 0.5], fill=(255, 232, 180))


def fries(d, cx, cy, w):
    for q in range(9):
        x = cx + (q - 4) * w * 0.10
        d.polygon([(x - w * 0.045, cy), (x + w * 0.045, cy), (x + w * 0.045 + (q - 4) * w * 0.03, cy - w * (0.62 + 0.13 * ((q * 5) % 3))), (x - w * 0.045 + (q - 4) * w * 0.03, cy - w * (0.62 + 0.13 * ((q * 5) % 3)))], fill=(250, 206, 90), outline=(214, 150, 50))
    d.polygon([(cx - w * 0.50, cy - w * 0.20), (cx + w * 0.50, cy - w * 0.20), (cx + w * 0.38, cy + w * 0.55), (cx - w * 0.38, cy + w * 0.55)], fill=RED)
    d.chord([cx - w * 0.50, cy - w * 0.46, cx + w * 0.50, cy + w * 0.04], 0, 180, fill=(120, 14, 16))
    fat_face(d, cx, cy + w * 0.26, w * 0.15)


def cup(d, cx, cy, w, col=RED):
    d.polygon([(cx - w * 0.5, cy - w * 0.8), (cx + w * 0.5, cy - w * 0.8), (cx + w * 0.36, cy + w * 0.8), (cx - w * 0.36, cy + w * 0.8)], fill=col)
    d.rounded_rectangle([cx - w * 0.56, cy - w * 0.94, cx + w * 0.56, cy - w * 0.78], 4, fill=(244, 244, 240))
    d.line([(cx + w * 0.1, cy - w * 0.9), (cx + w * 0.24, cy - w * 1.6)], fill=(250, 250, 246), width=max(3, round(w * 0.1)))
    fat_face(d, cx, cy + w * 0.02, w * 0.27)


def nuggets(d, cx, cy, w):
    for x, y in ((-0.3, 0.16), (0.05, 0.22), (0.36, 0.14), (-0.14, -0.10), (0.2, -0.10)):
        d.ellipse([cx + w * x - w * 0.19, cy + w * y - w * 0.14, cx + w * x + w * 0.19, cy + w * y + w * 0.14], fill=(214, 146, 58), outline=(160, 98, 34), width=3)


def shake(d, cx, cy, w):
    cup(d, cx, cy, w, (244, 150, 170))


def pie(d, cx, cy, w):
    d.rounded_rectangle([cx - w * 0.5, cy - w * 0.22, cx + w * 0.5, cy + w * 0.22], w * 0.08, fill=(206, 140, 66), outline=(150, 94, 40), width=3)
    for q in range(4):
        d.line([(cx - w * 0.3 + q * w * 0.2, cy - w * 0.1), (cx - w * 0.38 + q * w * 0.2, cy + w * 0.12)], fill=(140, 40, 30), width=4)


def muffin(d, cx, cy, w):
    burger(d, cx, cy, w, 1)
    d.ellipse([cx - w * 0.5, cy - w * 0.02, cx + w * 0.5, cy + w * 0.14], fill=(250, 246, 230))
    d.ellipse([cx - w * 0.1, cy - w * 0.02, cx + w * 0.12, cy + w * 0.1], fill=(252, 190, 50))


def red_plate(d):
    for y in range(N):
        k = abs(y / N - 0.4)
        d.line([(0, y), (N, y)], fill=(int(214 - 60 * k), int(34 - 20 * k), int(34 - 20 * k)))


def mf_face(t):
    def go(d, rng):
        red_plate(d)
        d.rounded_rectangle([12, 12, N - 12, N - 12], 40, outline=YELLOW, width=12)
        fat_face(d, N / 2, N * 0.53, N * 0.33)
    picture(t, go)


def _name(half):
    """Half of the name: the sign is five times as wide as high."""
    def draw_(t):
        big = Image.new("RGB", (5 * N, N))
        d = ImageDraw.Draw(big)
        for y in range(N):
            k = abs(y / N - 0.4)
            d.line([(0, y), (5 * N, y)], fill=(int(214 - 60 * k), int(34 - 20 * k), int(34 - 20 * k)))
        word, f = "McFatface", _font(360)
        for fill, k in (((110, 10, 14), 34), (YELLOW, 15)):       # letter by letter, with room for their fat
            x = 2.5 * N - (f.getlength(word) + 34 * (len(word) - 1)) / 2
            for ch in word:
                d.text((x, N * 0.76), ch, font=f, fill=fill, anchor="ls", stroke_width=k, stroke_fill=fill)
                x += f.getlength(ch) + 34
        big = big.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(big, float) / 255
        t.m[:] = 0
    return draw_


mf_name_a, mf_name_b = _name(0), _name(1)


def _menu(title, items, ground=DARK):
    """A lit board over the counter: pictures, names, prices."""
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=ground)
            d.rectangle([0, 0, N, 84], fill=RED)
            fat(d, N / 2, 44, title, 54, YELLOW)
            for k, (name, price, art, *more) in enumerate(items):
                x, y = 128 + k % 2 * 256, 176 + k // 2 * 212
                d.rounded_rectangle([x - 118, y - 82, x + 118, y + 118], 14, fill=CREAM)
                art(d, x, y - 4, *(more or [104]))
                fat(d, x, y + 72, name, 25, DARK)
                fat(d, x, y + 100, price, 25, RED)
        picture(t, go)
    return draw_


mf_menu_a = _menu("FAT BURGERS", [("BIG FAT", "$5.49", lambda d, x, y, w: burger(d, x, y, w, 3)), ("DOUBLE CHIN", "$4.29", burger), ("QUARTER TON", "$6.19", lambda d, x, y, w: burger(d, x, y - 4, w * 1.15, 2)), ("McCHEEKY", "$2.49", lambda d, x, y, w: burger(d, x, y, w, 1))])
mf_menu_b = _menu("CHUBBY MEALS", [("CHIN NUGGETS", "$4.99", nuggets), ("FAT FRIES", "$2.99", fries, 84), ("FISH LIPS", "$4.79", lambda d, x, y, w: burger(d, x, y, w, 1, False)), ("WIDE WRAP", "$3.59", pie)])
mf_menu_c = _menu("BREAKFAST", [("McMUFFTOP", "$3.89", muffin), ("HASH BROW", "$1.79", pie), ("JOWL CAKES", "$4.59", nuggets), ("FAT COFFEE", "$1.99", cup, 62)], (60, 34, 22))
mf_menu_d = _menu("GULPS & SWEETS", [("BIG GULLET", "$1.99", cup, 62), ("FAT SHAKE", "$3.29", shake, 62), ("CHERRY CHEEK", "$1.59", pie), ("FAT FLURRY", "$3.99", lambda d, x, y, w: cup(d, x, y, w, (90, 150, 210)), 62)])


def mf_kiosk(t):
    """The screen to order at."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(248, 246, 240))
        d.rectangle([0, 0, N, 92], fill=RED)
        fat(d, N / 2, 48, "ORDER HERE", 60, YELLOW)
        for k, (art, w) in enumerate(((burger, 90), (fries, 70), (cup, 48), (nuggets, 100), (muffin, 90), (shake, 48))):
            x, y = 90 + k % 3 * 166, 190 + k // 3 * 150
            d.rounded_rectangle([x - 74, y - 68, x + 74, y + 68], 14, fill=(255, 255, 255), outline=(214, 208, 196), width=4)
            art(d, x, y, w)
        d.rounded_rectangle([40, 424, 300, 494], 18, fill=YELLOW)
        fat(d, 170, 460, "FEED ME", 40, DARK)
        d.rounded_rectangle([320, 424, 472, 494], 18, fill=(210, 206, 198))
        fat(d, 396, 460, "NOPE", 36, DARK)
    picture(t, go)


def mf_drive(t):
    """The menu beside the drive-through lane."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=DARK)
        d.rectangle([0, 0, N, 76], fill=RED)
        fat(d, N / 2, 40, "DRIVE THRU", 56, YELLOW)
        for c in range(3):
            x = 88 + c * 168
            d.rounded_rectangle([x - 78, 90, x + 78, N - 12], 10, fill=CREAM)
            for r, (art, w) in enumerate((((burger, 100), (nuggets, 90)), ((fries, 80), (muffin, 90)), ((cup, 50), (shake, 50)))[c]):
                art(d, x, 160 + r * 210, w)
                for q in range(4):
                    y = 222 + r * 210 + q * 16
                    d.rectangle([x - 66, y, x + 10 + rng.integers(0, 24), y + 7], fill=(90, 70, 62))
                    d.rectangle([x + 42, y, x + 66, y + 7], fill=RED)
    picture(t, go)


def mf_thru(t):
    def go(d, rng):
        red_plate(d)
        fat(d, N / 2, 120, "DRIVE", 140, YELLOW)
        fat(d, N / 2, 262, "THRU", 140, YELLOW)
        d.polygon([(60, 392), (330, 392), (330, 346), (456, 424), (330, 502), (330, 456), (60, 456)], fill=CREAM)
    picture(t, go)


def mf_board(t):
    """Black letters slid into rails on a lit white board."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(246, 244, 232))
        for k, line in enumerate(("2 CHINS FOR $5", "NOW HIRING", "FAT FACES", "OPEN 24 HOURS")):
            y = 66 + k * 128
            d.rectangle([0, y + 52, N, y + 58], fill=(196, 194, 184))
            size = min(92, int(92 * 460 / _font(92).getlength(line)))
            for q, ch in enumerate(line):
                x = N / 2 + _font(size).getlength(line[:q]) - _font(size).getlength(line) / 2
                d.text((x, y + 44 + rng.uniform(-3, 3)), ch, font=_font(size), fill=(24, 22, 22) if k != 1 else (184, 26, 28), anchor="ls")
    picture(t, go)


def _poster(ground, top, art, low):
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=ground)
            for q in range(24):
                a0, a1 = q * np.pi / 12, (q + 0.5) * np.pi / 12
                d.polygon([(256, 280), (256 + 520 * np.cos(a0), 280 + 520 * np.sin(a0)), (256 + 520 * np.cos(a1), 280 + 520 * np.sin(a1))], fill=tuple(int(v * 0.88) for v in ground))
            art(d)
            fat(d, N / 2, 66, top, min(84, int(84 * 430 / _font(84).getlength(top))), CREAM, edge=DARK)
            fat(d, N / 2, 456, low, min(66, int(66 * 430 / _font(66).getlength(low))), CREAM, edge=DARK)
        picture(t, go)
    return draw_


mf_poster_a = _poster(YELLOW, "THE BIG FAT", lambda d: burger(d, 256, 280, 290, 4), "BITE BIGGER")
mf_poster_b = _poster(RED, "CHIN UP!", lambda d: fat_face(d, 256, 262, 130), "HAVE ANOTHER")
mf_poster_c = _poster((70, 140, 200), "SHAKE IT", lambda d: (shake(d, 170, 280, 110), cup(d, 350, 290, 100)), "ALL OF IT")


def mf_fry(t):
    """A fryer from above: two vats of oil with baskets."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(168, 170, 172))
        for x in (24, 268):
            d.rounded_rectangle([x, 40, x + 220, 480], 14, fill=(70, 56, 36))
            d.rounded_rectangle([x + 10, 50, x + 210, 470], 10, fill=(164, 112, 34))
            for q in range(70):
                a, b = x + 20 + rng.uniform(0, 180), 60 + rng.uniform(0, 390)
                e = rng.uniform(2, 7)
                d.ellipse([a - e, b - e, a + e, b + e], outline=(220, 170, 80), width=2)
            for w in (0, 104):
                for q in range(9):
                    d.line([(x + 14 + w, 80 + q * 42), (x + 104 + w, 80 + q * 42)], fill=(206, 208, 208), width=3)
                for q in range(5):
                    d.line([(x + 14 + w + q * 22, 80), (x + 14 + w + q * 22, 420)], fill=(206, 208, 208), width=3)
                if rng.random() < 0.7:
                    for q in range(40):
                        a, b, s = x + 20 + w + rng.uniform(0, 64), 90 + rng.uniform(0, 300), rng.uniform(-14, 14)
                        d.line([(a, b), (a + 18, b + s)], fill=(248, 204, 92), width=7)
    picture(t, go)


def mf_grill(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(66, 62, 60))
        for _ in range(60):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(10, 50)
            d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=tuple(int(v) for v in np.array((60, 54, 50)) + rng.uniform(-10, 10)))
        for r in range(4):
            for c in range(4):
                if rng.random() < 0.75:
                    x, y = 74 + c * 120, 74 + r * 120
                    d.ellipse([x - 42, y - 42, x + 42, y + 42], fill=(110, 62, 40) if rng.random() < 0.6 else (170, 80, 66), outline=(50, 26, 18), width=5)
        d.rectangle([0, 0, N, 14], fill=(150, 152, 154))
    picture(t, go)


def mf_burgers(t):
    """The heated bins: wrapped burgers and boxes on their shelves."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(58, 44, 34))
        for r in range(4):
            y1 = 122 + r * 128
            d.rectangle([0, y1 - 118, N, y1], fill=(96, 66, 40))
            d.rectangle([0, y1 - 118, N, y1 - 108], fill=(255, 176, 90))
            n = 5 if r % 2 == 0 else 4
            w = N / n
            col = (YELLOW, CREAM, RED, (120, 176, 90), (90, 150, 210))[int(rng.integers(5))]
            for q in range(n):
                if rng.random() < 0.18:
                    continue
                x = q * w
                if r % 2 == 0:
                    d.ellipse([x + 8, y1 - 70, x + w - 8, y1 - 6], fill=col, outline=DARK, width=3)
                    d.line([(x + w * 0.35, y1 - 64), (x + w * 0.5, y1 - 40), (x + w * 0.65, y1 - 64)], fill=DARK, width=3)
                else:
                    d.polygon([(x + 8, y1 - 40), (x + 20, y1 - 80), (x + w - 20, y1 - 80), (x + w - 8, y1 - 40), (x + w - 14, y1 - 6), (x + 14, y1 - 6)], fill=col, outline=DARK)
                    d.line([(x + 8, y1 - 40), (x + w - 8, y1 - 40)], fill=DARK, width=3)
            d.rectangle([0, y1, N, y1 + 10], fill=(176, 178, 180))
    picture(t, go)


def mf_fountain(t):
    """Eight kinds of pop, each with its lever."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(176, 178, 180))
        d.rectangle([0, 0, N, 150], fill=RED)
        fat(d, N / 2, 78, "BIG GULLET", 78, YELLOW)
        d.rectangle([14, 330, N - 14, 452], fill=(26, 26, 28))
        names = ("COLA", "DIET", "ROOT", "LIME", "GRAPE", "ORANGE", "RED POP", "WATER")
        cols = ((120, 24, 24), (60, 60, 64), (92, 54, 30), (70, 150, 60), (110, 60, 140), (232, 124, 34), (214, 40, 60), (90, 160, 214))
        for q in range(8):
            x = 40 + q * 62
            d.rounded_rectangle([x - 27, 170, x + 27, 292], 8, fill=cols[q])
            size = min(20, int(20 * 46 / _font(20).getlength(names[q])))
            d.text((x, 230), names[q], font=_font(size), fill=(255, 255, 250), anchor="mm")
            d.rectangle([x - 7, 292, x + 7, 340], fill=(40, 40, 42))
            d.polygon([(x - 12, 340), (x + 12, 340), (x + 8, 390), (x - 8, 390)], fill=(214, 214, 210))
        d.rectangle([14, 452, N - 14, 500], fill=(120, 122, 124))
        for q in range(30):
            d.line([(20 + q * 16, 456), (20 + q * 16, 496)], fill=(60, 60, 62), width=4)
    picture(t, go)


def mf_till(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(24, 30, 40))
        for r in range(6):
            for c in range(6):
                if c < 4:
                    col = (RED, (230, 150, 40), (70, 140, 80), (60, 110, 180), (240, 236, 226))[int(rng.integers(5))]
                    d.rounded_rectangle([10 + c * 82, 60 + r * 74, 84 + c * 82, 126 + r * 74], 8, fill=col)
        d.rectangle([346, 60, 500, 420], fill=(244, 244, 238))
        for q in range(8):
            d.rectangle([358, 78 + q * 36, 420 + int(rng.integers(0, 40)), 88 + q * 36], fill=(70, 70, 74))
            d.rectangle([466, 78 + q * 36, 490, 88 + q * 36], fill=(70, 70, 74))
        d.rounded_rectangle([346, 432, 500, 500], 10, fill=(60, 170, 80))
        d.text((423, 466), "PAY", font=_font(48), fill=(255, 255, 255), anchor="mm")
        d.text((20, 30), "McFatface", font=_font(34), fill=YELLOW, anchor="lm")
    picture(t, go)


def mf_tray(t):
    """A tray from above, with its paper, and what is left of a meal."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(112, 50, 34))
        d.rectangle([26, 30, N - 26, N - 30], fill=CREAM)
        fat_face(d, 256, 264, 74)
        d.ellipse([60, 60, 220, 220], fill=BUN, outline=(170, 104, 40), width=6)
        for q in range(26):
            a, r = rng.uniform(0, 6.3), rng.uniform(0, 62)
            d.ellipse([140 + r * np.cos(a) - 3, 140 + r * np.sin(a) - 3, 140 + r * np.cos(a) + 4, 140 + r * np.sin(a) + 3], fill=(255, 236, 190))
        d.ellipse([350, 60, 460, 170], fill=(244, 244, 240), outline=(180, 180, 176), width=8)
        d.ellipse([396, 106, 414, 124], fill=(60, 60, 60))
        d.polygon([(300, 330), (460, 300), (480, 450), (330, 470)], fill=RED)
        for q in range(24):
            a, b = 250 + rng.uniform(0, 160), 300 + rng.uniform(0, 130)
            d.line([(a, b), (a + rng.uniform(-60, 10), b + rng.uniform(-30, 30))], fill=(250, 206, 90), width=11)
        d.rounded_rectangle([60, 360, 130, 420], 8, fill=(180, 24, 26))
    picture(t, go)


def mf_thanks(t):
    """The flap of a waste bin."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(116, 60, 38))
        d.rounded_rectangle([30, 60, N - 30, N - 60], 30, fill=(140, 76, 48), outline=(70, 32, 20), width=8)
        fat(d, N / 2, 216, "THANK YOU", 74, YELLOW)
        fat(d, N / 2, 312, "COME BACK FATTER", 40, CREAM)
    picture(t, go)


def mf_mural(t):
    """The wall of the dining room: bold shapes, and faces among them. Repeats."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(244, 232, 204))
        for q, col in enumerate((RED, YELLOW, (232, 120, 40), (150, 30, 34))):
            y = 300 + q * 54
            pts = [(x, y + 40 * np.sin((x / N + q * 0.18) * 2 * np.pi)) for x in range(0, N + 8, 8)]
            d.polygon(pts + [(N, N), (0, N)], fill=col)
        fat_face(d, 130, 180, 84)
        burger(d, 372, 160, 170, 2)
    picture(t, go)


def mf_cups(t):
    """A shelf's worth of paper cups, lids and fry boxes."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(60, 48, 40))
        x = 4
        while x < N - 20:
            w = int(rng.integers(44, 70))
            col = (RED, CREAM, YELLOW, (240, 240, 236))[int(rng.integers(4))]
            step_ = int(rng.integers(9, 20))
            for y in range(int(rng.integers(10, 200)), N, step_):
                d.rounded_rectangle([x, y, x + w, y + step_ + 14], 5, fill=col, outline=tuple(int(v * 0.6) for v in col), width=2)
            x += w + 5
    picture(t, go)


def mf_boxes(t):
    """A carton from the supplier."""
    cardboard(t)
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    fat(d, N / 2, 150, "McFatface", 84, 255)
    d.text((N / 2, 236), "FROZEN PATTIES", font=_font(40), fill=255, anchor="mm")
    d.rectangle([60, 280, N - 60, 288], fill=255)
    d.text((N / 2, 330), "400 CT  KEEP FAT", font=_font(36), fill=255, anchor="mm")
    t.paint(np.asarray(im, float) / 255 * 0.85, (0.62, 0.10, 0.10))
    t.paint((np.abs(Y - 0.06) < 0.055).astype(float) * 0.9, (0.74, 0.62, 0.42), 0.3)


def mf_balls(t):
    """A pool of plastic balls."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(70, 40, 50))
        cols = [(226, 40, 40), (250, 200, 40), (50, 120, 220), (60, 180, 80), (240, 130, 40), (170, 70, 180)]
        for _ in range(420):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), 27
            col = cols[int(rng.integers(6))]
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    a, b = x + ox, y + oy
                    if -r < a < N + r and -r < b < N + r:
                        d.ellipse([a - r, b - r, a + r, b + r], fill=col, outline=tuple(int(v * 0.6) for v in col), width=3)
                        d.ellipse([a - r * 0.5, b - r * 0.6, a, b - r * 0.1], fill=tuple(min(255, int(v * 0.5 + 128)) for v in col))
    picture(t, go)


# ------------------------------------------------------------------ All-Mart

BLUE, NAVY, SUN, PAPER = (24, 92, 186), (14, 46, 104), (255, 190, 36), (250, 250, 246)
STRIP = 4 * N                # goods are drawn 4 : 1 and squeezed into the square


def cart_face(d, cx, cy, r, line=NAVY):
    """Cartsy: a shopping cart that is very glad to see you."""
    w = max(3, round(r * 0.07))
    d.line([(cx + r * 0.80, cy - r * 0.62), (cx + r * 1.12, cy - r * 0.86)], fill=line, width=w * 2)
    d.polygon([(cx - r * 1.02, cy - r * 0.62), (cx + r * 0.86, cy - r * 0.62), (cx + r * 0.62, cy + r * 0.42), (cx - r * 0.78, cy + r * 0.42)], fill=SUN, outline=line)
    d.line([(cx - r * 1.02, cy - r * 0.62), (cx + r * 0.86, cy - r * 0.62), (cx + r * 0.62, cy + r * 0.42), (cx - r * 0.78, cy + r * 0.42), (cx - r * 1.02, cy - r * 0.62)], fill=line, width=w, joint="curve")
    for e in (-1, 1):
        x = cx - r * 0.06 + e * r * 0.34
        d.ellipse([x - r * 0.20, cy - r * 0.48, x + r * 0.20, cy - r * 0.04], fill=PAPER, outline=line, width=w // 2 + 1)
        d.ellipse([x - r * 0.09, cy - r * 0.32, x + r * 0.09, cy - r * 0.10], fill=line)
    d.chord([cx - r * 0.50, cy - r * 0.42, cx + r * 0.38, cy + r * 0.34], 14, 166, fill=PAPER, outline=line, width=w // 2 + 1)
    for q in range(1, 5):
        x = cx - r * 0.42 + q * r * 0.145
        d.line([(x, cy + r * 0.04), (x, cy + r * 0.27)], fill=line, width=max(1, w // 3))
    d.line([(cx - r * 0.62, cy + r * 0.62), (cx + r * 0.66, cy + r * 0.62)], fill=line, width=w)
    for x in (cx - r * 0.46, cx + r * 0.46):
        d.ellipse([x - r * 0.18, cy + r * 0.62, x + r * 0.18, cy + r * 0.98], fill=line)
        d.ellipse([x - r * 0.07, cy + r * 0.73, x + r * 0.07, cy + r * 0.87], fill=PAPER)


def am_cart(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=BLUE)
        for q in range(16):
            a0, a1 = q * np.pi / 8, (q + 0.5) * np.pi / 8
            d.polygon([(256, 256), (256 + 400 * np.cos(a0), 256 + 400 * np.sin(a0)), (256 + 400 * np.cos(a1), 256 + 400 * np.sin(a1))], fill=(34, 106, 204))
        cart_face(d, 246, 258, 186)
    picture(t, go)


def _all_mart(half):
    """Half of the name, five times as wide as high."""
    def draw_(t):
        big = Image.new("RGB", (5 * N, N), BLUE)
        d = ImageDraw.Draw(big)
        word, f = "All-Mart", _font(400)
        x = 2.5 * N - (f.getlength(word) + 26 * (len(word) - 1)) / 2
        for ch in word:
            col = SUN if ch == "-" else PAPER
            d.text((x, N * 0.79), ch, font=f, fill=col, anchor="ls", stroke_width=11, stroke_fill=col)
            x += f.getlength(ch) + 26
        big = big.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(big, float) / 255
        t.m[:] = 0
    return draw_


am_name_a, am_name_b = _all_mart(0), _all_mart(1)


def _rows(words, ground, ink, n=4):
    """Signs of one line each, 4 : 1, one over the other (the game takes the one it needs)."""
    def draw_(t):
        big = Image.new("RGB", (N * 2, N * 2), ground)
        d = ImageDraw.Draw(big)
        h = 2 * N / n
        for k, word in enumerate(words):
            px = 190
            while _font(px).getlength(word) * 1.12 > 2 * N * 0.90 or px > h * 0.70:
                px -= 6
            fat(d, N, h * (k + 0.5), word, px, ink)
        t.c = np.asarray(big.resize((N, N), Image.LANCZOS), float) / 255
        t.m[:] = 0
    return draw_


am_out_a = _rows(["Grocery", "Home", "Pharmacy", "Pickup"], BLUE, PAPER)
am_out_b = _rows(["Garden Center", "Tires & Lube", "Supercenter", "Enter"], BLUE, PAPER)
am_dept_a = _rows(["GROCERY", "PRODUCE", "BAKERY", "DELI"], NAVY, PAPER)
am_dept_b = _rows(["DAIRY", "MEAT", "FROZEN", "SNACKS"], NAVY, PAPER)
am_dept_c = _rows(["PHARMACY", "BEAUTY", "CLOTHING", "SHOES"], NAVY, PAPER)
am_dept_d = _rows(["ELECTRONICS", "TOYS", "SPORTS", "HARDWARE"], NAVY, PAPER)
am_dept_e = _rows(["AUTO", "HOME", "GARDEN", "PETS"], NAVY, PAPER)
am_dept_f = _rows(["BABY", "CLEANING", "CHECKOUT", "CUSTOMER SERVICE"], NAVY, PAPER)
am_dept_g = _rows(["RESTROOMS", "EMPLOYEES ONLY", "SELF CHECKOUT", "OFFICE & BOOKS"], NAVY, PAPER)


def am_digits(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=BLUE)
        for k in range(10):
            fat(d, 64 + k % 4 * 128, 64 + k // 4 * 128, str(k), 104, PAPER)
    picture(t, go)


def _deal(lines, art=None, ground=SUN, ink=NAVY):
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=ground)
            d.rectangle([10, 10, N - 10, N - 10], outline=ink, width=8)
            for k, (word, px) in enumerate(lines):
                while _font(px).getlength(word) * 1.1 > N - 60:
                    px -= 4
                fat(d, N / 2, (110 if art else 150) + k * 104, word, px, ink)
            if art:
                art(d)
        picture(t, go)
    return draw_


am_deal_a = _deal([("FALLBACK", 96), ("$ 9.97", 130), ("was $9.98", 60)])
am_deal_b = _deal([("ALL OF IT", 92), ("ALWAYS", 96)], lambda d: cart_face(d, 250, 390, 92))
am_deal_c = _deal([("PAY LESS.", 84), ("EXPECT", 84), ("LESS.", 84)], None, BLUE, PAPER)
am_deal_d = _deal([("2 FOR $5", 100), ("1 for $2", 80)], lambda d: cart_face(d, 250, 390, 92), (214, 40, 36), PAPER)


def am_price(t):
    """The strip of price tags along a shelf's edge."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(206, 208, 208))
        for q in range(4):
            x = q * 128 + 14
            y = SUN if q in (1,) else PAPER
            d.rectangle([x, 60, x + 92, N - 60], fill=y, outline=(120, 120, 120), width=3)
            d.rectangle([x + 10, 120, x + 50, 330], fill=(30, 30, 34))
            d.rectangle([x + 60, 130, x + 82, 240], fill=(30, 30, 34))
            for k in range(6):
                d.line([(x + 14 + k * 12, 350), (x + 14 + k * 12, 420)], fill=(60, 60, 64), width=3 + k % 3)
    picture(t, go)


BRIGHT = [(222, 44, 40), (250, 186, 34), (32, 104, 196), (60, 160, 72), (240, 122, 36), (142, 60, 160), (28, 160, 176), (236, 92, 150)]
SOBER = [(48, 84, 130), (150, 48, 44), (84, 112, 70), (196, 152, 70), (70, 66, 90), (180, 176, 164)]


def _shade(c, k):
    return tuple(int(min(255, max(0, v * k))) for v in c)


def _pack(d, kind, x, w, h, col, word, rng, base=N):
    """One package standing on the shelf: x its left side, w wide, h high (pixels)."""
    y = base - h
    dark, lite = _shade(col, 0.62), tuple(int(v * 0.35 + 165) for v in col)
    ink = PAPER if sum(col) < 440 else (40, 34, 40)
    band = (y + h * 0.18, y + h * 0.48)
    if kind == "box":
        d.rectangle([x, y, x + w, base], fill=col, outline=dark, width=4)
        d.ellipse([x + w * 0.16, y + h * 0.52, x + w * 0.84, y + h * 0.92], fill=lite)
        d.ellipse([x + w * 0.32, y + h * 0.60, x + w * 0.68, y + h * 0.84], fill=_shade(col, 0.8))
    elif kind == "can":
        for k in range(2):
            y0 = base - h * (k + 1) / 2
            d.rectangle([x, y0, x + w, y0 + h / 2 - 3], fill=col)
            d.rectangle([x, y0, x + w, y0 + 12], fill=(196, 198, 200))
            d.rectangle([x, y0 + h / 2 - 14, x + w, y0 + h / 2 - 3], fill=(150, 152, 156))
            d.ellipse([x + w * 0.22, y0 + h * 0.27, x + w * 0.78, y0 + h * 0.43], fill=lite)
            d.rectangle([x, y0, x + w * 0.10, y0 + h / 2], fill=dark)
            d.rectangle([x + w * 0.90, y0, x + w, y0 + h / 2], fill=dark)
        band = (base - h * 0.94, base - h * 0.76)
    elif kind == "bottle":
        glass = _shade(col, 0.7)
        d.polygon([(x, base), (x, y + h * 0.42), (x + w * 0.34, y + h * 0.12), (x + w * 0.34, y + 14), (x + w * 0.66, y + 14), (x + w * 0.66, y + h * 0.12), (x + w, y + h * 0.42), (x + w, base)], fill=glass)
        d.rectangle([x + w * 0.30, y, x + w * 0.70, y + h * 0.09], fill=lite)
        d.rectangle([x, y + h * 0.48, x + w, y + h * 0.80], fill=col)
        d.rectangle([x + w * 0.10, y + h * 0.36, x + w * 0.20, base - 12], fill=_shade(glass, 1.5))
        band = (y + h * 0.50, y + h * 0.78)
    elif kind == "bag":
        d.polygon([(x + 6, y), (x + w - 6, y), (x + w, y + h * 0.10), (x + w - 5, y + h * 0.5), (x + w, base - 8), (x, base - 8), (x + 5, y + h * 0.5), (x, y + h * 0.10)], fill=col, outline=dark)
        for q in range(9):
            d.line([(x + 6 + q * (w - 12) / 8, y), (x + 6 + q * (w - 12) / 8, y + h * 0.06)], fill=dark, width=3)
        d.ellipse([x + w * 0.14, y + h * 0.52, x + w * 0.86, y + h * 0.90], fill=lite)
        d.line([(x + w * 0.12, y + h * 0.12), (x + w * 0.18, base - 30)], fill=lite, width=6)
    elif kind == "jar":
        d.rounded_rectangle([x, y + h * 0.16, x + w, base], 18, fill=_shade(col, 0.85))
        d.rectangle([x + w * 0.08, y, x + w * 0.92, y + h * 0.17], fill=lite)
        d.rectangle([x, y + h * 0.36, x + w, y + h * 0.80], fill=PAPER)
        ink, band = dark, (y + h * 0.40, y + h * 0.64)
        d.rectangle([x, y + h * 0.70, x + w, y + h * 0.76], fill=col)
    elif kind == "spray":
        d.rounded_rectangle([x, y + h * 0.34, x + w, base], 16, fill=col)
        d.polygon([(x + w * 0.38, y + h * 0.34), (x + w * 0.38, y + h * 0.12), (x + w * 0.05, y + h * 0.12), (x + w * 0.05, y), (x + w * 0.80, y), (x + w * 0.66, y + h * 0.34)], fill=lite)
        band = (y + h * 0.48, y + h * 0.68)
        d.ellipse([x + w * 0.2, y + h * 0.72, x + w * 0.8, y + h * 0.92], fill=lite)
    elif kind == "roll":
        for k in range(3):
            y0 = y + h * k / 3
            d.rounded_rectangle([x, y0, x + w, y0 + h / 3 - 2], 12, fill=(246, 246, 242), outline=(198, 202, 206), width=4)
        d.rectangle([x, y + h * 0.30, x + w, y + h * 0.66], fill=col)
        band = (y + h * 0.34, y + h * 0.60)
    elif kind == "jug":
        d.rounded_rectangle([x, y + h * 0.26, x + w, base], 24, fill=(244, 246, 246), outline=(196, 202, 208), width=4)
        d.polygon([(x + w * 0.1, y + h * 0.3), (x + w * 0.34, y + h * 0.08), (x + w * 0.66, y + h * 0.08), (x + w * 0.9, y + h * 0.3)], fill=(236, 240, 242))
        d.rectangle([x + w * 0.32, y, x + w * 0.68, y + h * 0.10], fill=col)
        d.rectangle([x + w * 0.06, y + h * 0.46, x + w * 0.94, y + h * 0.78], fill=col)
        band = (y + h * 0.48, y + h * 0.74)
    elif kind == "tray":
        for k in range(3):
            y0 = base - h * (k + 1) / 3
            d.rounded_rectangle([x, y0 + 4, x + w, y0 + h / 3 - 4], 14, fill=(236, 232, 224))
            d.rounded_rectangle([x + 10, y0 + 10, x + w - 10, y0 + h / 3 - 20], 14, fill=_shade(col, 0.9 + 0.15 * (k % 2)))
            for _ in range(5):
                a, b = rng.uniform(x + 20, x + w - 40), rng.uniform(y0 + 16, y0 + h / 3 - 34)
                d.line([(a, b), (a + 30, b + 10)], fill=lite, width=5)
            d.rectangle([x + w * 0.60, y0 + 16, x + w * 0.90, y0 + h / 6], fill=PAPER)
        return
    elif kind == "blister":
        d.rectangle([x, y, x + w, base - 10], fill=col, outline=dark, width=4)
        d.rounded_rectangle([x + w * 0.12, y + h * 0.36, x + w * 0.88, y + h * 0.90], 16, fill=(214, 226, 232), outline=(150, 170, 180), width=4)
        thing = BRIGHT[int(rng.integers(8))]
        d.ellipse([x + w * 0.34, y + h * 0.42, x + w * 0.66, y + h * 0.62], fill=thing)
        d.rectangle([x + w * 0.30, y + h * 0.60, x + w * 0.70, y + h * 0.82], fill=_shade(thing, 0.7))
        band = (y + h * 0.08, y + h * 0.30)
    elif kind == "tool":
        d.rectangle([x, y, x + w, base - 10], fill=(60, 62, 66))
        d.rectangle([x, y, x + w, y + h * 0.24], fill=col)
        a = x + w * rng.uniform(0.35, 0.65)
        d.rounded_rectangle([a - w * 0.10, y + h * 0.52, a + w * 0.10, y + h * 0.94], 10, fill=col)
        d.rectangle([a - w * 0.05, y + h * 0.30, a + w * 0.05, y + h * 0.54], fill=(206, 208, 212))
        d.rectangle([a - w * 0.18, y + h * 0.29, a + w * 0.18, y + h * 0.37], fill=(206, 208, 212))
        band = (y + h * 0.05, y + h * 0.20)
    elif kind == "case":
        d.rectangle([x, y, x + w, base], fill=(24, 26, 32), outline=(80, 84, 92), width=3)
        d.rectangle([x + 6, y + h * 0.12, x + w - 6, base - 8], fill=col)
        d.polygon([(x + 8, base - 10), (x + w * 0.5, y + h * 0.40), (x + w - 8, base - 10)], fill=dark)
        d.ellipse([x + w * 0.55, y + h * 0.36, x + w * 0.85, y + h * 0.50], fill=lite)
        band = (y + h * 0.14, y + h * 0.34)
    px = int((band[1] - band[0]) * 0.80)
    while px > 14 and _font(px).getlength(word) * 1.1 > w * 0.90:
        px -= 3
    if px > 14:
        fat(d, x + w / 2, (band[0] + band[1]) / 2, word, px, ink)


def _goods(kinds, words, wide, high=(0.80, 0.97), cols=BRIGHT, back=(48, 50, 54)):
    """A shelf's worth of one thing: a few brands, several of each side by side. wide: pixels of 2048."""
    def draw_(t):
        big = Image.new("RGB", (STRIP, N), back)
        d = ImageDraw.Draw(big)
        x, last = 4.0, -1
        while x < STRIP - 20:
            k = int(rng_pick(t.rng, len(cols), last))
            last = k
            w, h = t.rng.uniform(*wide), N * t.rng.uniform(*high)
            kind, word = kinds[int(t.rng.integers(len(kinds)))], words[int(t.rng.integers(len(words)))]
            for _ in range(int(t.rng.integers(2, 4)) if w < 300 else 1):
                if x + w > STRIP - 2:
                    w = STRIP - 4 - x
                    if w < wide[0] * 0.6:
                        x = STRIP
                        break
                _pack(d, kind, x, w - 5, h, cols[k], word, t.rng)
                x += w + 3
        t.c = np.asarray(big.resize((N, N), Image.LANCZOS), float) / 255
        t.m[:] = 0
    return draw_


def rng_pick(rng, n, last):
    k = int(rng.integers(n))
    return k if k != last else (k + 1) % n


g_cereal = _goods(["box"], ["CRUNCHOS", "SOGGIES", "BLOATIES", "OAT DUST", "FROOT ISH", "KORN"], (250, 330))
g_cans = _goods(["can"], ["BEANS", "PEAS", "CORN", "SOUP", "CHILI", "SPAMMO"], (125, 150), (0.76, 0.86), BRIGHT + SOBER)
g_soda = _goods(["bottle"], ["KOLA", "DR. PIPPA", "FIZZ", "GLUG", "MT. DO", "ROOT"], (165, 190), (0.92, 0.98))
g_chips = _goods(["bag"], ["LAZY'S", "DORITOES", "CHEEZ AIR", "PUFFZ", "SALT", "CRISPO"], (280, 370))
g_candy = _goods(["bag", "box"], ["GUMMI", "CHOKKO", "SOUR", "NUTZ", "TAFFY", "MINT"], (150, 210), (0.55, 0.75))
g_bread = _goods(["bag"], ["WONDURR", "WHEAT", "BUNS", "RYE", "TOASTY"], (330, 440), (0.55, 0.66), [(240, 220, 180), (214, 160, 90), (236, 236, 230), (196, 130, 70), (90, 140, 200)])
g_jars = _goods(["jar"], ["SALSA", "PRAGU", "PICKLES", "JELLY", "PNUT", "MAYO"], (140, 175), (0.60, 0.80), [(186, 40, 30), (200, 80, 36), (90, 130, 60), (110, 40, 90), (180, 120, 60), (230, 226, 206)])
g_pasta = _goods(["box", "bag"], ["PASTA", "RICE", "MAC&GLUE", "NOODLZ", "HELPER"], (170, 260), (0.60, 0.80), [(30, 90, 170), (220, 60, 40), (240, 190, 60), (70, 140, 80), (236, 226, 200)])
g_water = _goods(["bottle"], ["WATER", "H2OH", "SPRING", "TAP"], (110, 125), (0.78, 0.84), [(150, 200, 230), (120, 180, 220), (170, 214, 236)], (190, 206, 216))
g_coffee = _goods(["jar", "bag"], ["FOLGRS", "MUD", "DECAF", "BEANZ", "TEA"], (190, 270), (0.62, 0.84), [(150, 40, 30), (60, 38, 28), (30, 110, 70), (200, 150, 60), (110, 70, 44)])
g_pets = _goods(["bag"], ["KIBBLE", "MEOWZ", "GOOD BOY", "PURR", "BARKO"], (420, 560), (0.90, 0.98))
g_clean = _goods(["spray", "bottle"], ["BLEECH", "SHYNE", "GRIME-X", "TYDE", "MR. SPIC"], (150, 230), (0.80, 0.96), [(40, 130, 210), (240, 130, 40), (70, 180, 90), (246, 214, 60), (160, 80, 190), (236, 240, 240)])
g_paper = _goods(["roll"], ["BOUNTI", "SHARMIN", "SOFTISH", "2 PLY", "WIPE"], (250, 420), (0.92, 0.98), [(40, 120, 200), (70, 170, 90), (220, 70, 120), (130, 90, 190)], (90, 94, 100))
g_baby = _goods(["bag", "jar"], ["HUGGEEZ", "PAMPURR", "WIPES", "MUSH"], (260, 420), (0.70, 0.96), [(120, 200, 220), (250, 170, 190), (160, 210, 130), (250, 214, 110), (170, 150, 220)])
g_shampoo = _goods(["bottle", "spray"], ["SUDS", "PERTY", "DUV", "LATHER", "SILKISH"], (95, 135), (0.62, 0.86), [(90, 170, 210), (230, 120, 160), (130, 190, 110), (240, 236, 226), (150, 90, 170), (236, 170, 80)])
g_meds = _goods(["box", "jar"], ["TYLENOPE", "COFF", "ACHE", "ANTACID", "ZZZ", "VITA-C"], (110, 170), (0.44, 0.60), [(210, 40, 40), (240, 240, 236), (30, 110, 180), (60, 160, 120), (246, 200, 60), (130, 70, 150)])
g_makeup = _goods(["case", "blister"], ["LIPS", "LASH", "GLOW", "BLUSH", "NAILS"], (95, 140), (0.50, 0.70), [(30, 28, 34), (214, 60, 110), (240, 190, 180), (160, 40, 70), (210, 170, 110)])
g_toys = _goods(["blister", "box"], ["ZAP MAN", "BARBARA", "HOT WHLZ", "LEGGO", "ROBO", "SLIME"], (230, 380), (0.80, 0.97))
g_games = _goods(["case"], ["DOOMISH", "KART", "GOLF 27", "ZOMBIEZ", "FARM SIM", "CRAFT"], (150, 165), (0.66, 0.70), [(40, 90, 190), (60, 160, 60), (200, 40, 40), (110, 60, 160), (230, 150, 40)])
g_gadgets = _goods(["case", "blister"], ["USB", "BUDZ", "CHARGR", "HDMI", "SPEAKR", "MOUSE"], (170, 260), (0.60, 0.85), [(40, 44, 54), (30, 80, 150), (230, 230, 230), (90, 94, 104), (200, 60, 40)])
g_tools = _goods(["tool"], ["HAMMR", "DRILL", "GRIP", "STANLY", "TAPE"], (170, 260), (0.84, 0.97), [(240, 180, 30), (210, 50, 40), (40, 100, 180), (40, 140, 110), (240, 120, 30)])
g_paint = _goods(["can"], ["PAINT", "PRIMER", "GLIDDY", "STAIN", "MATTE"], (250, 280), (0.94, 0.98), [(230, 230, 226), (70, 130, 190), (200, 70, 60), (90, 150, 90), (240, 190, 80)])
g_oil = _goods(["jug", "bottle"], ["5W-30", "PENZOLE", "COOLNT", "WASHR", "DE-ICE"], (170, 250), (0.72, 0.95), [(240, 200, 40), (200, 40, 36), (40, 130, 200), (50, 160, 90), (30, 34, 40)])
g_kitchen = _goods(["box"], ["TOASTR", "BLENDO", "POTS", "MIXIT", "KETTLE", "AIR FRYR"], (380, 560), (0.84, 0.97), SOBER + [(236, 236, 232), (30, 34, 40)])
g_milk = _goods(["jug"], ["MILK", "2%", "SKIM", "WHOLE", "MOO"], (220, 240), (0.94, 0.98), [(200, 40, 40), (40, 110, 200), (230, 130, 170), (90, 170, 90)], (210, 220, 226))
g_dairy = _goods(["jar", "box"], ["YOGRT", "BUTTR", "CHEEZE", "EGGS", "CREAM"], (110, 230), (0.40, 0.62), [(246, 226, 120), (90, 170, 220), (236, 120, 140), (250, 250, 246), (120, 180, 90)], (208, 218, 224))
g_meat = _goods(["tray"], ["BEEF"], (300, 380), (0.92, 0.98), [(186, 40, 44), (206, 96, 86), (228, 150, 130), (150, 34, 40)], (214, 222, 226))
g_deli = _goods(["bag", "tray"], ["HAM", "BOLONY", "TURKY", "DOGS", "BACUN"], (230, 330), (0.60, 0.80), [(220, 130, 130), (196, 60, 50), (240, 200, 160), (240, 190, 50)], (214, 222, 226))
g_frozen = _goods(["box"], ["PIZZAH", "TV DINR", "WAFFLZ", "PEAS", "ICE CRM", "NUGZ"], (300, 420), (0.60, 0.92), BRIGHT, (196, 214, 226))
g_garden = _goods(["bag", "spray", "box"], ["GRO", "SEEDZ", "WEED-B-GON", "BUG OFF", "DIRT"], (220, 380), (0.74, 0.96), [(60, 140, 60), (230, 190, 50), (150, 90, 50), (210, 60, 40), (110, 170, 70)])
g_shoes = _goods(["box"], ["9", "10", "7 1/2", "11", "6"], (310, 340), (0.42, 0.46), [(196, 150, 100), (240, 236, 230), (60, 64, 72), (210, 60, 50), (60, 110, 180)])
g_sports = _goods(["blister", "tool", "box"], ["HOOP", "BAIT", "YOGA", "CAMP", "AMMO-ISH"], (220, 400), (0.70, 0.96), [(230, 110, 40), (50, 120, 70), (40, 90, 160), (180, 40, 40), (90, 90, 60)])
g_school = _goods(["box", "blister", "case"], ["PENZ", "GLUE", "CRAYOLO", "PAPER", "TAPE"], (130, 260), (0.50, 0.85))


def _heap(cols, r, squash=1.0, leaf=0.0):
    """Fruit and vegetables, seen from above and in front."""
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=_shade(cols[0], 0.35))
            for _ in range(int(1500 * (30 / r) ** 2)):
                x, y = rng.uniform(0, N), rng.uniform(0, N)
                c = _shade(cols[int(rng.integers(len(cols)))], rng.uniform(0.82, 1.1))
                a = rng.uniform(0, np.pi)
                for ox in (-N, 0, N):
                    for oy in (-N, 0, N):
                        p, q = x + ox, y + oy
                        if not (-r < p < N + r and -r < q < N + r):
                            continue
                        if leaf:
                            pts = [(p + r * k * np.cos(a + b), q + r * k * np.sin(a + b)) for b, k in ((0, 1.2), (0.7, 0.7), (1.5, 0.5), (3.1, 1), (4.6, 0.5), (5.5, 0.7))]
                            d.polygon(pts, fill=c, outline=_shade(c, 0.6))
                            d.line([pts[0], pts[3]], fill=_shade(c, 1.35), width=3)
                        else:
                            d.ellipse([p - r, q - r * squash, p + r, q + r * squash], fill=c, outline=_shade(c, 0.6), width=2)
                            d.ellipse([p - r * 0.5, q - r * squash * 0.6, p - r * 0.1, q - r * squash * 0.2], fill=_shade(c, 1.35))
        picture(t, go)
    return draw_


p_apples = _heap([(196, 36, 34), (206, 60, 40), (170, 26, 32), (214, 140, 60)], 27)
p_oranges = _heap([(242, 142, 30), (248, 160, 44), (232, 126, 24)], 27)
p_lemons = _heap([(246, 214, 60), (240, 224, 90), (150, 190, 60)], 24, 0.8)
p_potatoes = _heap([(176, 132, 84), (160, 116, 72), (190, 150, 104)], 30, 0.75)
p_greens = _heap([(70, 140, 52), (96, 166, 66), (48, 112, 44), (130, 184, 90)], 46, 1.0, 1.0)
p_bananas = _heap([(246, 212, 66), (236, 200, 56), (250, 224, 100)], 44, 0.28)


def am_clothes(t):
    """Clothes on a rail, seen from the side: a row of sleeves."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(40, 40, 46))
        x = 0
        while x < N:
            w = int(rng.integers(13, 26))
            c = (BRIGHT + SOBER + [(236, 236, 232), (40, 44, 60), (120, 124, 130)])[int(rng.integers(17))]
            y = int(rng.integers(0, 14))
            low = N - int(rng.integers(0, 90))
            d.polygon([(x, y + 26), (x + w * 0.5, y), (x + w, y + 26), (x + w, low), (x, low)], fill=c)
            d.line([(x + w - 2, y + 26), (x + w - 2, low)], fill=_shade(c, 0.55), width=5)
            if rng.random() < 0.3:
                for q in range(60, low, 44):
                    d.rectangle([x, q, x + w, q + 16], fill=_shade(c, 1.4))
            x += w
    picture(t, go)


def am_tv(t):
    """What every television in the shop shows."""
    def go(d, rng):
        for y in range(N):
            k = y / N
            d.line([(0, y), (N, y)], fill=(int(250 - 130 * k), int(130 - 20 * k), int(70 + 100 * k)))
        d.ellipse([180, 150, 330, 300], fill=(255, 236, 170))
        d.polygon([(0, 330), (110, 210), (200, 300), (330, 190), (N, 340), (N, N), (0, N)], fill=(70, 50, 100))
        d.rectangle([0, 390, N, N], fill=(36, 60, 120))
        for q in range(24):
            y = 396 + q * 5
            d.line([(256 - 60 + q * 3, y), (256 + 60 - q * 2, y)], fill=(250, 190, 120), width=2)
        fat(d, 256, 60, "8K-ISH", 56, PAPER)
    picture(t, go)


def am_tire(t):
    """Treads."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(34, 34, 36))
        for x in (100, 230, 282, 412):
            d.rectangle([x - 8, 0, x + 8, N], fill=(14, 14, 15))
        for y in range(0, N, 32):
            for x, s in ((0, 1), (110, -1), (290, 1), (420, -1)):
                d.line([(x, y), (x + 90, y + 16 * s)], fill=(14, 14, 15), width=8)
    picture(t, go)


def am_till(t):
    """A till's screen, All-Mart style."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(236, 240, 246))
        d.rectangle([0, 0, N, 80], fill=BLUE)
        fat(d, 256, 42, "All-Mart", 54, PAPER)
        for q in range(6):
            y = 120 + q * 44
            _words(d, rng, 30, 330, y, 12, (60, 66, 80), 1)
            d.rectangle([400, y - 8, 480, y + 8], fill=(60, 66, 80))
        d.rounded_rectangle([30, 400, 482, 490], 16, fill=(60, 170, 80))
        fat(d, 256, 446, "PAY NOW", 54, PAPER)
    picture(t, go)


def am_lamp(t):
    """A strip light, lit (the shaders make it glow)."""
    t.c[:] = 1.0
    t.m[:] = 0


def am_carton(t):
    """Brown boxes for the stock room."""
    cardboard(t)
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    fat(d, N / 2, 170, "All-Mart", 104, 255)
    d.text((N / 2, 262), "STUFF, ASSORTED", font=_font(42), fill=255, anchor="mm")
    d.rectangle([60, 300, N - 60, 308], fill=255)
    d.text((N / 2, 350), "THIS SIDE UP-ISH", font=_font(36), fill=255, anchor="mm")
    t.paint(np.asarray(im, float) / 255 * 0.85, (0.10, 0.24, 0.52))
    t.paint((np.abs(Y - 0.06) < 0.055).astype(float) * 0.9, (0.74, 0.62, 0.42), 0.3)


# ------------------------------------------------------------------- Weijer

WINE, PINE_, CREAM_, BUTTER = (158, 24, 34), (26, 74, 50), (252, 244, 226), (244, 214, 150)


def pony_face(d, cx, cy, r, line=(58, 30, 24)):
    """Wandy, the pony by the door. She has been there since 1974 and would like to go home."""
    coat, mane, nose = (206, 144, 86), (92, 50, 32), (240, 206, 168)
    w = max(3, round(r * 0.06))
    for e in (-1, 1):                                                     # ears, one of them has given up
        tip = (cx + e * r * 0.62, cy - r * (1.06 if e < 0 else 0.60))
        d.polygon([(cx + e * r * 0.16, cy - r * 0.62), tip, (cx + e * r * 0.52, cy - r * 0.36)], fill=coat, outline=line, width=w)
    d.polygon([(cx - r * 0.54, cy - r * 0.46), (cx - r * 0.30, cy - r * 0.72), (cx + r * 0.30, cy - r * 0.72), (cx + r * 0.54, cy - r * 0.46),
               (cx + r * 0.42, cy + r * 0.40), (cx - r * 0.42, cy + r * 0.40)], fill=coat, outline=line, width=w)
    d.ellipse([cx - r * 0.56, cy + r * 0.12, cx + r * 0.56, cy + r * 0.98], fill=nose, outline=line, width=w)
    d.polygon([(cx - r * 0.34, cy - r * 0.92), (cx + r * 0.30, cy - r * 0.98), (cx + r * 0.36, cy - r * 0.46), (cx + r * 0.14, cy - r * 0.60),
               (cx + r * 0.08, cy - r * 0.22), (cx - r * 0.08, cy - r * 0.56), (cx - r * 0.26, cy - r * 0.34)], fill=mane, outline=line)
    for e in (-1, 1):
        x, y = cx + e * r * 0.32, cy - r * 0.12
        d.ellipse([x - r * 0.17, y - r * 0.17, x + r * 0.17, y + r * 0.17], fill=(255, 255, 250), outline=line, width=max(2, w // 2))
        d.ellipse([x - r * 0.08, y - r * 0.02, x + r * 0.08, y + r * 0.14], fill=line)
        d.chord([x - r * 0.19, y - r * 0.19, x + r * 0.19, y + r * 0.19], 180, 360, fill=mane if e < 0 else coat, outline=line, width=max(2, w // 2))      # half asleep
        d.ellipse([cx + e * r * 0.20 - r * 0.06, cy + r * 0.34, cx + e * r * 0.20 + r * 0.06, cy + r * 0.48], fill=line)
    d.line([(cx - r * 0.26, cy + r * 0.70), (cx + r * 0.10, cy + r * 0.70), (cx + r * 0.26, cy + r * 0.76)], fill=line, width=w)


def wj_pony(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=WINE)
        d.ellipse([34, 34, N - 34, N - 34], fill=CREAM_)
        d.ellipse([52, 52, N - 52, N - 52], outline=PINE_, width=10)
        pony_face(d, 256, 262, 172)
    picture(t, go)


def _weijer(half):
    """Half of the name, five times as wide as high: slanted, with a tail under it."""
    def draw_(t):
        big = Image.new("L", (5 * N, N), 0)
        d = ImageDraw.Draw(big)
        word, f = "Weijer", _font(390)
        x = 2.5 * N - (f.getlength(word) + 34 * (len(word) - 1)) / 2 + 20
        for ch in word:
            d.text((x, N * 0.70), ch, font=f, fill=255, anchor="ls", stroke_width=13, stroke_fill=255)
            x += f.getlength(ch) + 34
        d.polygon([(420, 440), (1500, 440), (2180, 452), (1500, 470), (420, 476)], fill=255)
        big = big.transform(big.size, Image.AFFINE, (1, 0.20, -0.14 * N, 0, 1, 0), Image.BILINEAR)
        im = Image.new("RGB", big.size, WINE)
        im.paste(CREAM_, mask=big)
        ImageDraw.Draw(im).rectangle([0, N - 14, 5 * N, N], fill=PINE_)
        im = im.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(im, float) / 255
        t.m[:] = 0
    return draw_


wj_name_a, wj_name_b = _weijer(0), _weijer(1)
wj_out_a = _rows(["Fresh", "General", "Pharmacy", "Pickup-ish"], WINE, CREAM_)
wj_out_b = _rows(["Garden", "Bottle Return", "Why not?", "Enter"], PINE_, CREAM_)
# In the order of WeijerFloor.SIGNS.
wj_dept_a = _rows(["FRESH MARKET", "BAKERY", "DELI & CHEESE", "BULK CANDY"], PINE_, CREAM_)
wj_dept_b = _rows(["MEAT & FISH", "DAIRY", "FROZEN", "WINE & BEER"], WINE, CREAM_)
wj_dept_c = _rows(["PANTRY", "SNACKS & POP", "COFFEE", "BREAKFAST"], PINE_, CREAM_)
wj_dept_d = _rows(["PHARMACY", "BEAUTY", "CLOTHING", "SHOES"], WINE, CREAM_)
wj_dept_e = _rows(["PETS & FISH TANKS", "HOME", "TOYS & BIKES", "ELECTRONICS"], PINE_, CREAM_)
wj_dept_f = _rows(["OUTDOORS", "HARDWARE", "GARDEN", "BABY"], PINE_, CREAM_)
wj_dept_g = _rows(["CHECKOUT", "SELF CHECKOUT", "SERVICE DESK", "CLEANING"], WINE, CREAM_)
wj_dept_h = _rows(["BOTTLE RETURN", "EMPLOYEES ONLY", "RESTROOMS", "PARTY & BOOKS"], WINE, CREAM_)


def wj_digits(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=PINE_)
        for k in range(10):
            fat(d, 64 + k % 4 * 128, 64 + k // 4 * 128, str(k), 104, CREAM_)
    picture(t, go)


wj_deal_a = _deal([("11 FOR $10", 90), ("BUY 11 OR", 72), ("PAY MORE", 72)], None, BUTTER, WINE)
wj_deal_b = _deal([("PONY RIDES", 76), ("1 CENT", 104)], lambda d: pony_face(d, 256, 398, 84), CREAM_, WINE)
wj_deal_c = _deal([("HIGH", 104), ("STANDARDS,", 72), ("PRICES TOO", 72)], None, PINE_, CREAM_)
wj_deal_d = _deal([("WHY BUY?", 92), ("WHY NOT?", 92)], lambda d: pony_face(d, 256, 398, 84), WINE, CREAM_)


def wj_till(t):
    """A till's screen, Weijer style."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(250, 246, 236))
        d.rectangle([0, 0, N, 84], fill=WINE)
        fat(d, 256, 44, "Weijer", 60, CREAM_)
        for q in range(5):
            y = 124 + q * 40
            _words(d, rng, 30, 330, y, 12, (70, 56, 50), 1)
            d.rectangle([400, y - 8, 480, y + 8], fill=(70, 56, 50))
        fat(d, 256, 350, "YOU SAVED $0.00", 44, WINE)
        d.rounded_rectangle([30, 400, 482, 490], 16, fill=PINE_)
        fat(d, 256, 446, "WHY NOT PAY?", 50, CREAM_)
    picture(t, go)


def wj_carton(t):
    """Brown boxes for the stock room."""
    cardboard(t)
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    fat(d, N / 2, 170, "Weijer", 118, 255)
    d.text((N / 2, 266), "HANDLE WITH SHRUGS", font=_font(38), fill=255, anchor="mm")
    d.rectangle([60, 300, N - 60, 308], fill=255)
    d.text((N / 2, 350), "1 OF POSSIBLY 12", font=_font(36), fill=255, anchor="mm")
    t.paint(np.asarray(im, float) / 255 * 0.85, (0.50, 0.08, 0.10))
    t.paint((np.abs(Y - 0.06) < 0.055).astype(float) * 0.9, (0.74, 0.62, 0.42), 0.3)


def wj_bottles(t):
    """The front of a machine that takes empty bottles back."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=PINE_)
        d.rectangle([0, 0, N, 96], fill=CREAM_)
        fat(d, 256, 50, "10 CENTS", 74, PINE_)
        d.ellipse([116, 116, 396, 396], fill=(190, 194, 196), outline=(120, 124, 128), width=10)
        d.ellipse([150, 150, 362, 362], fill=(20, 22, 24))
        d.ellipse([190, 190, 322, 322], outline=(60, 200, 90), width=8)
        d.rounded_rectangle([40, 418, 330, 494], 10, fill=(30, 50, 44))
        fat(d, 185, 456, "STICKY? YES", 40, (120, 240, 150))
        d.rounded_rectangle([356, 418, 476, 494], 10, fill=(196, 46, 40))
        fat(d, 416, 456, "CASH", 38, CREAM_)
    picture(t, go)


def wj_fish(t):
    """A tank full of goldfish."""
    def go(d, rng):
        for y in range(N):
            k = y / N
            d.line([(0, y), (N, y)], fill=(int(60 - 34 * k), int(160 - 70 * k), int(206 - 60 * k)))
        for x in range(-10, N, 7):
            h = 26 + 12 * np.sin(x * 0.03) + rng.uniform(0, 10)
            d.ellipse([x, N - h, x + 20, N + 14], fill=_shade(BRIGHT[int(rng.integers(8))], rng.uniform(0.7, 1.1)))
        for _ in range(9):
            x, h = rng.uniform(10, N - 10), rng.uniform(120, 320)
            pts = [(x + 14 * np.sin(q * 0.9 + x), N - 20 - h * q / 8) for q in range(9)]
            d.line(pts, fill=(40, int(rng.uniform(110, 170)), 60), width=9)
        for _ in range(17):
            x, y, r, e = rng.uniform(30, N - 30), rng.uniform(40, 420), rng.uniform(13, 27), 1 if rng.random() < 0.5 else -1
            c = [(250, 130, 30), (250, 170, 50), (244, 240, 230), (240, 90, 40)][int(rng.integers(4))]
            d.polygon([(x - e * r, y), (x - e * r * 1.9, y - r * 0.6), (x - e * r * 1.9, y + r * 0.6)], fill=_shade(c, 0.85))
            d.ellipse([x - r * 1.25, y - r * 0.62, x + r * 1.25, y + r * 0.62], fill=c)
            d.ellipse([x + e * r * 0.75 - 3, y - 6, x + e * r * 0.75 + 3, y], fill=(20, 20, 24))
        for _ in range(40):
            x, y, r = rng.uniform(0, N), rng.uniform(0, 460), rng.uniform(2, 5)
            d.ellipse([x - r, y - r, x + r, y + r], outline=(200, 230, 240), width=1)
    picture(t, go)


def wj_coffee(t):
    """The board over the coffee counter."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(44, 32, 28))
        fat(d, 256, 60, "CUP OF WHY", 66, BUTTER)
        for q, (what, cost) in enumerate((("SMALL", "$4"), ("ALSO SMALL", "$5"), ("WARM MILK", "$6"), ("BURNT", "$3"), ("BEANS, LOOSE", "$2"))):
            y = 150 + q * 66
            d.text((40, y), what, font=_font(42), fill=CREAM_, anchor="lm")
            d.text((N - 40, y), cost, font=_font(42), fill=BUTTER, anchor="rm")
        d.text((256, 480), "ask for lids", font=_font(28), fill=(190, 170, 150), anchor="mm")
    picture(t, go)


def wj_bulk(t):
    """Clear bins of candy, 4 by 2."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(206, 204, 198))
        for a in range(4):
            for b in range(2):
                x, y = a * 128 + 6, b * 256 + 8
                cols = [BRIGHT[int(k)] for k in rng.integers(0, 8, 3)] if rng.random() < 0.7 else [(92, 54, 34), (120, 74, 46), (226, 206, 176)]
                d.rectangle([x, y, x + 116, y + 196], fill=(222, 226, 226))
                for _ in range(260):
                    p, q = rng.uniform(x + 8, x + 108), rng.uniform(y + 40, y + 188)
                    c = _shade(cols[int(rng.integers(3))], rng.uniform(0.8, 1.1))
                    d.ellipse([p - 9, q - 8, p + 9, q + 8], fill=c, outline=_shade(c, 0.6))
                d.rectangle([x, y + 196, x + 116, y + 236], fill=CREAM_, outline=WINE, width=3)
                _words(d, rng, x + 10, x + 100, y + 208, 12, WINE, 1)
    picture(t, go)


g_wine = _goods(["bottle"], ["MERLOH", "PINOH", "CHATOH", "RED", "BOXY"], (130, 150), (0.92, 0.98), [(236, 226, 200), (120, 24, 40), (220, 200, 150), (60, 70, 50), (200, 170, 180), (40, 34, 40)], (56, 38, 30))
g_beer = _goods(["box", "can"], ["BUDD ISH", "BELL'Z", "LITE-ER", "OBERUN", "PABZT", "STOUT"], (300, 380), (0.66, 0.92), [(190, 40, 40), (30, 80, 160), (236, 190, 80), (240, 240, 236), (40, 90, 60), (230, 120, 40)], (30, 34, 40))


# ------------------------------------------------------------------- Speedball

FLAME, TAR, FOAM, LEMON = (236, 92, 22), (34, 34, 40), (250, 248, 240), (252, 204, 48)


def ball_face(d, cx, cy, r, line=(24, 22, 26)):
    """Rollo, a ball going much too fast. He can't stop and has stopped trying."""
    w = max(3, round(r * 0.06))
    for q, (dy, long) in enumerate(((-0.62, 1.25), (-0.22, 1.75), (0.20, 1.55), (0.60, 1.15))):       # what he leaves behind
        y, h = cy + dy * r, r * 0.13
        d.polygon([(cx - r * long, y), (cx - r * 0.5, y - h), (cx - r * 0.5, y + h)], fill=LEMON if q % 2 else FOAM)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=FLAME, outline=line, width=w)
    d.chord([cx - r * 0.93, cy - r * 0.93, cx + r * 0.93, cy + r * 0.93], 200, 268, fill=(250, 140, 70))
    d.arc([cx - r * 1.5, cy - r * 0.9, cx - r * 0.1, cy + r * 0.9], -62, 62, fill=line, width=max(2, w // 2))
    # Goggles, pushed out of place by the wind.
    d.line([(cx - r * 0.96, cy - r * 0.30), (cx + r * 0.95, cy - r * 0.16)], fill=line, width=round(r * 0.16))
    for x, y, k in ((cx + r * 0.10, cy - r * 0.24, 0.34), (cx + r * 0.66, cy - r * 0.16, 0.27)):
        d.ellipse([x - r * k, y - r * k, x + r * k, y + r * k], fill=FOAM, outline=line, width=round(w * 1.4))
        d.ellipse([x + r * 0.02, y - r * 0.08, x + r * 0.16, y + r * 0.08], fill=line)
    # Cheeks in the wind.
    d.chord([cx - r * 0.12, cy + r * 0.12, cx + r * 0.78, cy + r * 0.74], -8, 188, fill=line)
    d.chord([cx + r * 0.06, cy + r * 0.40, cx + r * 0.60, cy + r * 0.72], 0, 180, fill=(224, 80, 90))
    for q in range(5):
        x = cx - r * 0.04 + q * r * 0.15
        d.rectangle([x, cy + r * 0.40, x + r * 0.13, cy + r * 0.50], fill=FOAM)


def _checks(d, y0, n=16, rows=2, a=TAR, b=FOAM):
    k = N / n
    for r in range(rows):
        for q in range(n):
            d.rectangle([q * k, y0 + r * k, (q + 1) * k, y0 + (r + 1) * k], fill=a if (q + r) % 2 else b)


def sb_ball(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=TAR)
        d.ellipse([20, 20, N - 20, N - 20], outline=LEMON, width=10)
        ball_face(d, 286, 256, 150)
    picture(t, go)


def _speedball(half):
    """Half of the name, five times as wide as high: leaning forward, with streaks through it."""
    def draw_(t):
        big = Image.new("L", (5 * N, N), 0)
        d = ImageDraw.Draw(big)
        word, f = "SPEEDBALL", _font(330)
        x = 2.5 * N - (f.getlength(word) + 22 * (len(word) - 1)) / 2 + 40
        for ch in word:
            d.text((x, N * 0.74), ch, font=f, fill=255, anchor="ls", stroke_width=13, stroke_fill=255)
            x += f.getlength(ch) + 22
        big = big.transform(big.size, Image.AFFINE, (1, 0.28, -0.15 * N, 0, 1, 0), Image.BILINEAR)
        d = ImageDraw.Draw(big)
        for y, long in ((200, 0.50), (268, 0.34), (330, 0.60)):                      # torn by the wind on the left
            d.polygon([(0, y - 5), (0, y + 7), (5 * N * long, y + 1)], fill=0)
        im = Image.new("RGB", big.size, FLAME)
        im.paste(FOAM, mask=big)
        d = ImageDraw.Draw(im)
        for r in range(2):
            for q in range(5 * N // 24 + 1):
                d.rectangle([q * 24, N - 48 + r * 24, q * 24 + 23, N - 25 + r * 24], fill=TAR if (q + r) % 2 else FOAM)
        im = im.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(im, float) / 255
        t.m[:] = 0
    return draw_


sb_name_a, sb_name_b = _speedball(0), _speedball(1)
sb_out = _rows(["Gas, Mostly", "Open 24/6", "Ice, Somehow", "Air $3"], TAR, LEMON)


def sb_price(t):
    """Glowing figures for the price sign, 4 by 4: 0 to 9, 9/10, a dash, then the names of the kinds."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(16, 16, 18))
        for k in range(10):
            fat(d, 64 + k % 4 * 128, 64 + k // 4 * 128, str(k), 124, (255, 96, 30))
        d.text((320, 292), "9", font=_font(52), fill=(255, 96, 30), anchor="mm")
        d.line([(292, 318), (348, 318)], fill=(255, 96, 30), width=6)
        d.text((320, 348), "10", font=_font(48), fill=(255, 96, 30), anchor="mm")
        d.rectangle([412, 308, 484, 332], fill=(255, 96, 30))
        for k, w in enumerate(("OK", "MEH", "WOW", "DSL")):
            fat(d, 64 + k * 128, 448, w, 52, FOAM)
    picture(t, go)


sb_dept_a = _rows(["COFFEE", "COLD DRINKS", "SNACKS", "HOT-ISH FOOD"], FLAME, FOAM)
sb_dept_b = _rows(["BEER CAVE", "PAY HERE", "RESTROOM (1)", "EMPLOYEES ONLY"], TAR, LEMON)


def sb_pump(t):
    """The upper face of a fuel pump."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(206, 208, 208))
        d.rounded_rectangle([40, 24, 472, 208], 14, fill=(26, 30, 34))
        for q, (a, b) in enumerate((("THIS SALE $", "0.00"), ("GALLONS", "0.000"))):
            d.text((58, 72 + q * 88), a, font=_font(30), fill=(180, 190, 180), anchor="lm")
            d.text((456, 72 + q * 88), b, font=_font(76), fill=(130, 240, 150), anchor="rm")
        for q, (no, name, col) in enumerate((("87", "OK", (40, 90, 170)), ("89", "MEH", (60, 130, 70)), ("93", "WOW", (196, 40, 36)))):
            x = 40 + q * 148
            d.rounded_rectangle([x, 228, x + 136, 372], 12, fill=LEMON, outline=TAR, width=4)
            fat(d, x + 68, 280, no, 76, TAR)
            d.rectangle([x + 10, 328, x + 126, 364], fill=col)
            d.text((x + 68, 346), name, font=_font(30), fill=FOAM, anchor="mm")
        d.rounded_rectangle([40, 392, 200, 492], 8, fill=(40, 44, 48))
        d.rectangle([64, 432, 176, 442], fill=(10, 10, 12))
        d.text((120, 470), "CARD?", font=_font(26), fill=LEMON, anchor="mm")
        for a in range(4):
            for b in range(3):
                d.rounded_rectangle([222 + a * 34, 394 + b * 34, 250 + a * 34, 422 + b * 34], 5, fill=(70, 74, 78))
        d.rectangle([370, 394, 472, 492], fill=FOAM, outline=TAR, width=3)
        _words(d, rng, 380, 462, 408, 11, (90, 90, 90), 4)
    picture(t, go)


def sb_pumptop(t):
    """What you read while it fills up."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=FLAME)
        fat(d, 256, 60, "STILL", 92, FOAM)
        fat(d, 256, 150, "FILLING?", 92, FOAM)
        ball_face(d, 290, 316, 92)
        d.rectangle([0, 424, N, N], fill=TAR)
        fat(d, 256, 468, "2 DOGS, 1 REGRET $3", 42, LEMON)
    picture(t, go)


sb_deal_a = _deal([("2 DOGS", 104), ("1 REGRET", 80), ("$3", 110)], None, LEMON, TAR)
sb_deal_b = _deal([("CARDBOARD", 78), ("PIZZA $2", 88)], lambda d: ball_face(d, 286, 396, 82), FLAME, FOAM)
sb_deal_c = _deal([("SLOW DOWN", 78), ("AND BUY", 84), ("SOMETHING", 78)], None, TAR, LEMON)
sb_deal_d = _deal([("64 OZ", 116), ("IS SMALL", 88)], lambda d: ball_face(d, 286, 396, 82), FOAM, FLAME)


def sb_slush(t):
    """Four windows with frozen drinks going round and round."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(44, 46, 52))
        for q, (col, name) in enumerate((((220, 40, 60), "RED"), ((40, 120, 230), "BLUE"), ((150, 220, 40), "OUCH"), ((240, 130, 30), "HEAT"))):
            x = q * 128
            d.rounded_rectangle([x + 8, 96, x + 120, 372], 14, fill=_shade(col, 0.72))
            for k in range(70):
                px, py, r = rng.uniform(x + 18, x + 110), rng.uniform(108, 362), rng.uniform(4, 13)
                d.ellipse([px - r, py - r * 0.6, px + r, py + r * 0.6], fill=_shade(col, rng.uniform(0.85, 1.3)))
            d.line([(x + 22, 130 + 14 * q), (x + 106, 330 - 10 * q)], fill=FOAM, width=8)
            d.rectangle([x + 8, 384, x + 120, 440], fill=FOAM)
            fat(d, x + 64, 412, name, 34, _shade(col, 0.8))
            d.rectangle([x + 48, 448, x + 80, 500], fill=(20, 20, 22))
        d.rectangle([0, 0, N, 84], fill=FLAME)
        fat(d, 256, 42, "BRAIN FREEZE", 58, FOAM)
    picture(t, go)


def sb_roller(t):
    """Hot dogs on their rollers, from above. Some have been there a while."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(90, 92, 94))
        for q in range(8):
            y = q * 64
            d.rectangle([0, y, N, y + 30], fill=(176, 180, 182))
            d.rectangle([0, y + 6, N, y + 12], fill=(226, 230, 232))
            if q in (3, 6):
                continue
            x = rng.uniform(4, 30)
            while x < N - 100:
                long = rng.uniform(120, 150)
                c = [(176, 74, 46), (150, 58, 38), (92, 44, 32), (196, 104, 60)][int(rng.integers(4))]
                d.rounded_rectangle([x, y + 28, x + long, y + 62], 17, fill=c)
                d.line([(x + 14, y + 37), (x + long - 14, y + 37)], fill=_shade(c, 1.35), width=5)
                for k in range(4):
                    d.line([(x + 22 + k * 30, y + 34), (x + 34 + k * 30, y + 56)], fill=_shade(c, 0.6), width=3)
                x += long + rng.uniform(8, 40)
    picture(t, go)


def sb_hotcase(t):
    """A warm glass case: pizza, pretzels, things in paper."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(94, 54, 26))
        for q in range(3):
            y = q * 170 + 6
            d.rectangle([0, y, N, y + 158], fill=(206, 130, 60))
            d.rectangle([0, y + 140, N, y + 158], fill=(150, 154, 156))
            for k in range(3):
                cx = 86 + k * 170
                if q == 0:
                    d.polygon([(cx - 66, y + 134), (cx + 66, y + 134), (cx, y + 36)], fill=(238, 184, 80), outline=(160, 90, 40))
                    for _ in range(5):
                        a, b = cx + rng.uniform(-30, 30), y + rng.uniform(86, 124)
                        d.ellipse([a - 10, b - 8, a + 10, b + 8], fill=(178, 40, 30))
                elif q == 1:
                    for o in (-26, 26):
                        d.ellipse([cx + o - 34, y + 50, cx + o + 34, y + 112], outline=(140, 76, 34), width=17)
                    d.arc([cx - 50, y + 70, cx + 50, y + 142], 10, 170, fill=(140, 76, 34), width=17)
                else:
                    c = [(236, 232, 220), FLAME, LEMON][k]
                    d.rounded_rectangle([cx - 60, y + 72, cx + 60, y + 138], 16, fill=c, outline=_shade(c, 0.6), width=3)
                    d.text((cx, y + 106), ("MEAT", "EGG?", "BUN")[k], font=_font(34), fill=TAR, anchor="mm")
    picture(t, go)


def sb_scratch(t):
    """Scratch tickets behind plastic, 4 by 4."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(40, 42, 48))
        names = ("LOSE BIG", "NOPE", "$5 = $1", "ALMOST", "TRY 2", "MI LOTTO-ISH", "SO CLOSE", "BROKE 7S")
        for q in range(16):
            x, y = q % 4 * 128 + 6, q // 4 * 128 + 6
            c = BRIGHT[int(rng.integers(8))]
            d.rectangle([x, y, x + 116, y + 116], fill=c)
            d.rectangle([x + 8, y + 54, x + 108, y + 106], fill=(196, 198, 200))
            for k in range(3):
                d.ellipse([x + 14 + k * 32, y + 64, x + 40 + k * 32, y + 90], fill=(150, 152, 156))
            word = names[int(rng.integers(8))]
            px = 34
            while _font(px).getlength(word) > 104:
                px -= 2
            d.text((x + 58, y + 28), word, font=_font(px), fill=FOAM, anchor="mm", stroke_width=2, stroke_fill=TAR)
    picture(t, go)


def sb_smokes(t):
    """The wall behind the counter: small boxes in rows."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(38, 38, 42))
        for r in range(6):
            y = r * 85
            c, x = (200, 40, 40), 3
            while x < N - 20:
                if rng.random() < 0.35:
                    c = [(200, 40, 40), (240, 240, 236), (40, 90, 60), (40, 70, 140), (206, 170, 90), (30, 30, 34), (90, 160, 170)][int(rng.integers(7))]
                if rng.random() > 0.05:
                    d.rectangle([x, y + 8, x + 36, y + 66], fill=c, outline=_shade(c, 0.6), width=2)
                    d.rectangle([x + 4, y + 14, x + 32, y + 28], fill=FOAM if sum(c) < 500 else (190, 40, 40))
                    d.rectangle([x + 10, y + 40, x + 26, y + 52], fill=_shade(c, 1.4) if sum(c) < 500 else (120, 120, 120))
                x += 40
            d.rectangle([0, y + 68, N, y + 84], fill=(206, 208, 208))
            for q in range(9):
                d.rectangle([q * 58 + 6, y + 70, q * 58 + 44, y + 82], fill=LEMON if q % 3 == 0 else FOAM)
    picture(t, go)


def sb_till(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(246, 244, 238))
        d.rectangle([0, 0, N, 84], fill=FLAME)
        fat(d, 256, 44, "SPEEDBALL", 58, FOAM)
        for q in range(8):
            x, y = 26 + q % 4 * 118, 104 + q // 4 * 92
            d.rounded_rectangle([x, y, x + 106, y + 80], 10, fill=[LEMON, (120, 180, 230), (150, 210, 130), (236, 150, 150)][(q * 3 + q // 4) % 4])
            d.text((x + 53, y + 40), ("PUMP 1", "PUMP 2", "PUMP ?", "DOG", "SLUSH", "SMOKES", "LOTTO", "MAP")[q], font=_font(25), fill=TAR, anchor="mm")
        fat(d, 256, 330, "TOTAL $41.97", 58, TAR)
        d.rounded_rectangle([30, 390, 482, 490], 16, fill=TAR)
        fat(d, 256, 440, "ROUND UP? YES/YES", 40, LEMON)
    picture(t, go)


def sb_coffee(t):
    """The board over the coffee."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=TAR)
        d.rectangle([0, 0, N, 104], fill=FLAME)
        fat(d, 256, 54, "HOT BEAN WATER", 54, FOAM)
        for q, (what, col) in enumerate((("DARK", (90, 50, 30)), ("DARKER", (60, 32, 20)), ("FROM MONDAY", (40, 26, 20)), ("HAZELNOT", (170, 116, 66)), ("DECAF (WHY)", (150, 80, 40)))):
            y = 150 + q * 70
            d.ellipse([36, y - 24, 84, y + 24], fill=col, outline=FOAM, width=5)
            d.text((108, y), what, font=_font(42), fill=FOAM, anchor="lm")
        _checks(d, 480, 32, 2)
    picture(t, go)


g_energy = _goods(["can", "can", "bottle"], ["ZAPP", "JITTER", "AWAKE", "NO NAP", "VOLT", "HUMM"], (100, 122), (0.80, 0.94), [(30, 30, 34), (40, 200, 90), (40, 110, 220), (230, 50, 60), (240, 220, 60), (200, 204, 206)], (26, 28, 32))
g_jerky = _goods(["bag"], ["JERKY", "CHEW", "BEEF?", "NUTS", "SEEDS", "SALT"], (170, 220), (0.80, 0.95), [(130, 40, 30), (60, 40, 30), (200, 120, 40), (40, 70, 50), (170, 30, 30), (220, 190, 120)], (60, 52, 46))


def sb_air(t):
    """The front of the machine that sells air."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=LEMON)
        fat(d, 256, 78, "AIR", 128, TAR)
        d.rectangle([0, 150, N, 206], fill=TAR)
        fat(d, 256, 178, "USED TO BE FREE", 42, FOAM)
        d.rounded_rectangle([60, 236, 280, 360], 12, fill=(30, 34, 38))
        fat(d, 170, 298, "$3.00", 60, (255, 96, 30))
        d.rectangle([330, 236, 440, 300], fill=(180, 184, 186), outline=TAR, width=4)
        d.rectangle([378, 248, 392, 288], fill=TAR)
        d.ellipse([350, 320, 420, 390], fill=(206, 40, 36), outline=TAR, width=5)
        for q in range(9):
            d.rectangle([60, 400 + q * 11, 452, 404 + q * 11], fill=(150, 120, 30))
    picture(t, go)


def sb_carton(t):
    """Brown boxes for the back room."""
    cardboard(t)
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    fat(d, N / 2, 170, "SPEEDBALL", 84, 255)
    d.text((N / 2, 256), "THROW WITH CARE", font=_font(44), fill=255, anchor="mm")
    d.rectangle([60, 300, N - 60, 308], fill=255)
    d.text((N / 2, 350), "BEST BEFORE OPENING", font=_font(34), fill=255, anchor="mm")
    t.paint(np.asarray(im, float) / 255 * 0.85, (0.62, 0.22, 0.06))
    t.paint((np.abs(Y - 0.06) < 0.055).astype(float) * 0.9, (0.74, 0.62, 0.42), 0.3)


# ------------------------------------------------------------------ Clown Bitch

PINK, TEAL, PLUM, CHALK = (232, 44, 122), (24, 160, 160), (58, 22, 62), (255, 244, 232)
WIG, BLUSH = (28, 178, 172), (250, 150, 180)


def clown_face(d, cx, cy, r, line=PLUM):
    """She has heard your order. She has thoughts about it."""
    w = max(2, round(r * 0.05))

    def dot(x, y, a, b=None, **k):
        b = b or a
        d.ellipse([cx + r * (x - a), cy + r * (y - b), cx + r * (x + a), cy + r * (y + b)], **k)
    for k in range(9):                                  # a ruff
        x = (k - 4) * 0.24
        dot(x, 1.02 - 0.05 * abs(k - 4), 0.17, 0.20, fill=CHALK if k % 2 else PINK, outline=line, width=w)
    for e in (-1, 1):                                   # her wig: two storms of curls
        for x, y, a in ((0.98, 0.34, 0.24), (1.16, 0.02, 0.30), (1.06, -0.36, 0.30), (0.78, -0.62, 0.26)):
            dot(e * x, y, a, fill=WIG, outline=line, width=w)
        for x, y, a in ((0.95, 0.10, 0.26), (0.90, -0.28, 0.28)):
            dot(e * x, y, a, fill=WIG)
        for x, y in ((1.14, 0.02), (1.04, -0.36)):
            d.arc([cx + r * (e * x - 0.15), cy + r * (y - 0.15), cx + r * (e * x + 0.15), cy + r * (y + 0.15)], 20, 270, fill=line, width=max(1, w // 2))
    dot(0, 0.02, 0.86, 0.92, fill=CHALK, outline=line, width=w)
    for e in (-1, 1):
        x = cx + e * r * 0.34
        d.polygon([(x - r * 0.15, cy - r * 0.18), (x, cy - r * 0.62), (x + r * 0.15, cy - r * 0.18), (x, cy + r * 0.24)], fill=TEAL if e < 0 else PINK)
        dot(e * 0.34, -0.14, 0.17, 0.13, fill=(255, 255, 255), outline=line, width=w)
        d.chord([x - r * 0.17, cy - r * 0.27, x + r * 0.17, cy - r * 0.01], 180, 360, fill=PLUM if e < 0 else (120, 30, 90))       # lids at half mast
        dot(e * 0.34 + 0.05, -0.09, 0.06, 0.065, fill=line)
        for q in (-1, 0, 1):
            d.line([(x + q * r * 0.12, cy - r * 0.24), (x + q * r * 0.17 + e * r * 0.03, cy - r * 0.35)], fill=line, width=w)
        dot(e * 0.60, 0.24, 0.13, 0.11, fill=BLUSH)
    # One eyebrow has left.
    d.line([(cx - r * 0.58, cy - r * 0.40), (cx - r * 0.18, cy - r * 0.36)], fill=line, width=w * 2)
    d.arc([cx + r * 0.10, cy - r * 0.80, cx + r * 0.64, cy - r * 0.34], 190, 335, fill=line, width=w * 2)
    d.chord([cx - r * 0.50, cy - r * 0.10, cx + r * 0.56, cy + r * 0.74], 8, 168, fill=PINK, outline=line, width=w)
    d.chord([cx - r * 0.36, cy + r * 0.06, cx + r * 0.42, cy + r * 0.62], 10, 166, fill=(255, 255, 255), outline=line, width=max(1, w // 2))
    d.line([(cx + r * 0.46, cy + r * 0.38), (cx + r * 0.60, cy + r * 0.22)], fill=line, width=w)
    dot(0.0, 0.12, 0.17, fill=(226, 30, 44), outline=line, width=w)
    dot(-0.05, 0.06, 0.045, fill=(255, 210, 210))
    dot(-0.36, 0.52, 0.03, fill=line)                   # a beauty mark
    # A hat for a much smaller clown, with a flower.
    d.polygon([(cx - r * 0.12, cy - r * 0.86), (cx + r * 0.52, cy - r * 0.76), (cx + r * 0.34, cy - r * 1.42)], fill=PLUM, outline=line)
    for q in (0.3, 0.62):
        d.line([(cx + r * (-0.12 + 0.46 * q), cy - r * (0.86 + 0.56 * q)), (cx + r * (0.52 - 0.18 * q), cy - r * (0.76 + 0.66 * q))], fill=PINK, width=w)
    dot(0.34, -1.44, 0.10, fill=CHALK, outline=line, width=w)


def _tent(d, cx, cy, a, b, n=12, far=900):
    """Rays of a circus tent."""
    for q in range(n * 2):
        a0, a1 = q * np.pi / n, (q + 1) * np.pi / n
        d.polygon([(cx, cy), (cx + far * np.cos(a0), cy + far * np.sin(a0)), (cx + far * np.cos(a1), cy + far * np.sin(a1))], fill=a if q % 2 else b)


def _scallops(d, y, w, col, r=None):
    for x in range(0, N, w):
        d.ellipse([x, y - (r or w // 2), x + w, y + (r or w // 2)], fill=col)


def _bounce(d, x, y, text, px, fill, edge=PLUM, up=0.06, gap=0.05):
    """Letters that don't stand still."""
    f = _font(px)
    k = max(2, round(px * 0.05))
    g = px * gap
    spots = []
    a = x - (sum(f.getlength(c) + g for c in text) - g) / 2
    for q, ch in enumerate(text):
        spots.append((a, y + px * up * (1 if q % 2 else -1), ch))
        a += f.getlength(ch) + g
    for a, b, ch in spots:
        d.text((a, b), ch, font=f, fill=edge, anchor="lm", stroke_width=k * 2 + 2, stroke_fill=edge)
    for q, (a, b, ch) in enumerate(spots):
        c = fill[q % len(fill)] if isinstance(fill, list) else fill
        d.text((a, b), ch, font=f, fill=c, anchor="lm", stroke_width=k, stroke_fill=c)


def cb_face(t):
    def go(d, rng):
        _tent(d, N / 2, N * 0.56, PINK, (246, 92, 152))
        d.ellipse([34, 40, N - 34, N - 28], fill=(255, 208, 92), outline=PLUM, width=12)
        clown_face(d, N / 2, N * 0.56, N * 0.265)
    picture(t, go)


def _clown_bitch(half):
    def draw_(t):
        big = Image.new("RGB", (5 * N, N), PINK)
        d = ImageDraw.Draw(big)
        for x in range(0, 5 * N, 160):                  # like the side of a tent
            d.rectangle([x, 0, x + 79, N], fill=(240, 74, 142))
        d.rectangle([0, 0, 5 * N, 26], fill=TEAL)
        d.rectangle([0, N - 26, 5 * N, N], fill=TEAL)
        for x in range(24, 5 * N, 64):                  # bulbs
            for y in (13, N - 13):
                d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(255, 236, 170))
        _bounce(d, 2.5 * N, N * 0.51, "Clown Bitch", 372, [CHALK, (255, 214, 90)], up=0.035)
        big = big.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(big, float) / 255
        t.m[:] = 0
    return draw_


cb_name_a, cb_name_b = _clown_bitch(0), _clown_bitch(1)


def square_burger(d, cx, cy, w, layers=2):
    """The corners stick out. They mean to."""
    h = w * 0.13
    y = cy + h * (layers + 1.2)
    d.rounded_rectangle([cx - w * 0.44, y - h, cx + w * 0.44, y], h * 0.4, fill=BUN)
    for k in range(layers):
        y -= h
        d.rectangle([cx - w * 0.58, y - h, cx + w * 0.58, y], fill=PATTY, outline=(60, 32, 20), width=2)
        d.polygon([(cx - w * 0.50, y - h), (cx + w * 0.50, y - h), (cx + w * 0.34, y - h * 0.2)], fill=CHEESE)
        y -= h * 0.2
    d.rounded_rectangle([cx - w * 0.52, y - h * 1.2, cx + w * 0.52, y - h * 0.7], h * 0.2, fill=SALAD)
    d.rectangle([cx - w * 0.40, y - h * 1.6, cx + w * 0.40, y - h * 1.2], fill=(214, 60, 48))
    d.chord([cx - w * 0.44, y - h * 4.8, cx + w * 0.44, y + h * 1.6], 180, 360, fill=BUN)
    d.ellipse([cx - h * 0.55, y - h * 5.5, cx + h * 0.55, y - h * 4.4], fill=(226, 30, 44))


def cb_fries(d, cx, cy, w):
    fries(d, cx, cy, w)
    d.polygon([(cx - w * 0.50, cy - w * 0.20), (cx + w * 0.50, cy - w * 0.20), (cx + w * 0.38, cy + w * 0.55), (cx - w * 0.38, cy + w * 0.55)], fill=TEAL)
    for k in range(3):
        x = cx + (k - 1) * w * 0.28
        d.polygon([(x - w * 0.06, cy - w * 0.20), (x + w * 0.06, cy - w * 0.20), (x + w * 0.045, cy + w * 0.55), (x - w * 0.045, cy + w * 0.55)], fill=CHALK)


def cb_cup(d, cx, cy, w, col=PINK):
    cup(d, cx, cy, w, col)
    d.polygon([(cx - w * 0.48, cy - w * 0.7), (cx + w * 0.48, cy - w * 0.7), (cx + w * 0.36, cy + w * 0.78), (cx - w * 0.36, cy + w * 0.78)], fill=col)
    clown_face(d, cx, cy + w * 0.08, w * 0.26)


def frostbitch(d, cx, cy, w):
    """Too thick for a straw, too thin for a plate."""
    d.polygon([(cx - w * 0.5, cy - w * 0.5), (cx + w * 0.5, cy - w * 0.5), (cx + w * 0.36, cy + w * 0.8), (cx - w * 0.36, cy + w * 0.8)], fill=TEAL)
    for k, a in enumerate((0.52, 0.40, 0.24)):
        d.ellipse([cx - w * a, cy - w * (0.78 + k * 0.24), cx + w * a, cy - w * (0.36 + k * 0.24)], fill=(120, 74, 50), outline=(88, 50, 32), width=2)
    d.ellipse([cx - w * 0.10, cy - w * 1.42, cx + w * 0.10, cy - w * 1.22], fill=(226, 30, 44))
    d.line([(cx + w * 0.16, cy - w * 0.9), (cx + w * 0.44, cy - w * 1.5)], fill=CHALK, width=max(3, round(w * 0.1)))


def chili(d, cx, cy, w):
    d.chord([cx - w * 0.5, cy - w * 0.5, cx + w * 0.5, cy + w * 0.5], 0, 180, fill=PINK)
    d.ellipse([cx - w * 0.5, cy - w * 0.16, cx + w * 0.5, cy + w * 0.16], fill=(132, 36, 22), outline=CHALK, width=max(2, round(w * 0.04)))
    for x, y in ((-0.25, 0.0), (0.05, 0.05), (0.27, -0.02), (-0.05, -0.07)):
        d.ellipse([cx + w * (x - 0.06), cy + w * (y - 0.03), cx + w * (x + 0.06), cy + w * (y + 0.04)], fill=(88, 20, 16))


def potato(d, cx, cy, w):
    d.ellipse([cx - w * 0.5, cy - w * 0.28, cx + w * 0.5, cy + w * 0.34], fill=(158, 106, 60), outline=(106, 66, 36), width=3)
    d.ellipse([cx - w * 0.32, cy - w * 0.26, cx + w * 0.32, cy + w * 0.04], fill=(252, 228, 150))
    d.ellipse([cx - w * 0.15, cy - w * 0.32, cx + w * 0.15, cy - w * 0.06], fill=(255, 255, 250))
    for q in range(6):
        d.rectangle([cx + w * (q - 3) * 0.05, cy - w * (0.24 - 0.03 * (q % 3)), cx + w * (q - 3) * 0.05 + 4, cy - w * (0.24 - 0.03 * (q % 3)) + 4], fill=(70, 150, 60))


def salad(d, cx, cy, w):
    d.chord([cx - w * 0.5, cy - w * 0.4, cx + w * 0.5, cy + w * 0.5], 0, 180, fill=(236, 240, 240), outline=(170, 180, 184), width=3)
    for q in range(9):
        a = cx + w * (q - 4) * 0.10
        d.ellipse([a - w * 0.12, cy - w * (0.20 + 0.06 * (q % 2)), a + w * 0.12, cy + w * 0.06], fill=(96, 164, 58) if q % 2 else (132, 194, 82))
    for x in (-0.24, 0.05, 0.28):
        d.ellipse([cx + w * (x - 0.06), cy - w * 0.16, cx + w * (x + 0.06), cy - w * 0.04], fill=(216, 48, 44))


def _cb_menu(title, items):
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=PLUM)
            for x in range(0, N, 64):
                d.rectangle([x, 0, x + 31, 74], fill=PINK)
                d.rectangle([x + 32, 0, x + 63, 74], fill=(246, 100, 158))
            _scallops(d, 74, 32, PINK)
            _bounce(d, N / 2, 44, title, min(52, int(52 * 430 / _font(52).getlength(title))), CHALK, up=0.03)
            for k, (name, price, art, w) in enumerate(items):
                x, y = 128 + k % 2 * 256, 182 + k // 2 * 210
                d.rounded_rectangle([x - 118, y - 80, x + 118, y + 116], 30, fill=CHALK, outline=TEAL, width=6)
                art(d, x, y - 6, w)
                size = min(25, int(25 * 196 / _font(25).getlength(name)))
                fat(d, x, y + 68, name, size, PLUM)
                fat(d, x, y + 96, price, 25, PINK)
        picture(t, go)
    return draw_


cb_menu_a = _cb_menu("SQUARE MEALS", [("THE BIG TOP", "$6.29", lambda d, x, y, w: square_burger(d, x, y + 6, w, 3), 96), ("CUT CORNERS", "$4.49", square_burger, 104), ("HONKER", "$5.39", square_burger, 118),
                                      ("SMALL FEET", "$2.19", lambda d, x, y, w: square_burger(d, x, y, w, 1), 100)])
cb_menu_b = _cb_menu("NOT BURGERS", [("CHILI-ISH", "$3.29", chili, 118), ("SPUD, NAKED", "$2.79", potato, 120), ("SAD SALAD", "$5.99", salad, 122), ("NUGS & SHRUGS", "$4.19", nuggets, 104)])
cb_menu_c = _cb_menu("WITH ATTITUDE", [("FINE, FRIES", "$2.49", cb_fries, 80), ("COMBO, WHATEVER", "$8.99", lambda d, x, y, w: (square_burger(d, x - 34, y, w), cb_cup(d, x + 62, y + 8, 46)), 92),
                                       ("KID'S TANTRUM", "$4.99", lambda d, x, y, w: (cb_fries(d, x - 46, y + 6, 56), nuggets(d, x + 44, y + 10, 80)), 0), ("BREAKFAST? NO", "$0.00", lambda d, x, y, w: clown_face(d, x, y + 6, w), 50)])
cb_menu_d = _cb_menu("COLD STUFF", [("FROSTBITCH", "$1.99", frostbitch, 62), ("LARGE TEARS", "$1.79", cb_cup, 58), ("PIE (FACE)", "$2.29", pie, 110), ("LEMON-SOUR", "$2.09", lambda d, x, y, w: cb_cup(d, x, y, w, (244, 204, 70)), 58)])


def cb_drive(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=PLUM)
        d.rectangle([0, 0, N, 76], fill=PINK)
        _bounce(d, N / 2, 40, "SPEAK UP, HONEY", 46, CHALK, up=0.03)
        for c in range(3):
            x = 88 + c * 168
            d.rounded_rectangle([x - 78, 90, x + 78, N - 12], 22, fill=CHALK, outline=TEAL, width=5)
            for r, (art, w) in enumerate((((square_burger, 88), (chili, 96)), ((cb_fries, 74), (nuggets, 90)), ((frostbitch, 48), (potato, 100)))[c]):
                art(d, x, 164 + r * 210, w)
                for q in range(4):
                    y = 224 + r * 210 + q * 16
                    d.rectangle([x - 64, y, x + 8 + rng.integers(0, 24), y + 7], fill=(98, 66, 100))
                    d.rectangle([x + 40, y, x + 64, y + 7], fill=PINK)
    picture(t, go)


def cb_thru(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=TEAL)
        d.rounded_rectangle([14, 14, N - 14, N - 14], 40, outline=CHALK, width=10)
        _bounce(d, N / 2, 118, "DRIVE", 132, CHALK)
        _bounce(d, N / 2, 254, "THRU", 132, (255, 214, 90))
        # A hand that has pointed this out before.
        d.rounded_rectangle([90, 366, 250, 470], 26, fill=CHALK, outline=PLUM, width=8)
        d.rounded_rectangle([226, 372, 430, 414], 20, fill=CHALK, outline=PLUM, width=8)
        d.rectangle([222, 380, 240, 406], fill=CHALK)
        d.rectangle([60, 360, 104, 476], fill=PINK, outline=PLUM, width=8)
    picture(t, go)


def cb_board(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(250, 244, 236))
        for k, line in enumerate(("FROSTBITCH $1.99", "NOW HIRING", "HONK IF HUNGRY", "OPEN. SADLY.")):
            y = 66 + k * 128
            d.rectangle([0, y + 52, N, y + 58], fill=(204, 196, 190))
            size = min(88, int(88 * 460 / _font(88).getlength(line)))
            for q, ch in enumerate(line):
                x = N / 2 + _font(size).getlength(line[:q]) - _font(size).getlength(line) / 2
                d.text((x, y + 44 + rng.uniform(-3, 3)), ch, font=_font(size), fill=PLUM if k % 2 == 0 else (206, 26, 98), anchor="ls")
    picture(t, go)


def cb_kiosk(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(252, 246, 240))
        d.rectangle([0, 0, N, 84], fill=PINK)
        _scallops(d, 84, 64, PINK, 18)
        _bounce(d, N / 2, 46, "WELL? ORDER.", 54, CHALK, up=0.03)
        for k, (art, w) in enumerate(((square_burger, 86), (cb_fries, 66), (frostbitch, 44), (chili, 96), (potato, 100), (salad, 100))):
            x, y = 90 + k % 3 * 166, 190 + k // 3 * 150
            d.rounded_rectangle([x - 74, y - 68, x + 74, y + 68], 22, fill=(255, 255, 255), outline=TEAL, width=5)
            art(d, x, y + (10 if art is frostbitch else 0), w)
        d.rounded_rectangle([30, 424, 260, 494], 34, fill=TEAL)
        fat(d, 145, 460, "FINE", 42, CHALK)
        d.rounded_rectangle([280, 424, 482, 494], 34, fill=(214, 200, 214))
        fat(d, 381, 460, "I'LL CRY", 34, PLUM)
    picture(t, go)


def _cb_poster(a, b, top, art, low):
    def draw_(t):
        def go(d, rng):
            _tent(d, 256, 280, a, b, 10)
            art(d)
            _bounce(d, N / 2, 62, top, min(74, int(74 * 400 / _font(74).getlength(top))), CHALK, up=0.03)
            _bounce(d, N / 2, 456, low, min(58, int(58 * 400 / _font(58).getlength(low))), (255, 214, 90), up=0.03)
        picture(t, go)
    return draw_


cb_poster_a = _cb_poster(TEAL, (52, 180, 176), "WE CUT CORNERS", lambda d: square_burger(d, 256, 270, 250, 3), "THEN SERVE THEM")
cb_poster_b = _cb_poster(PINK, (246, 92, 152), "SMILE.", lambda d: clown_face(d, 256, 280, 112), "OR DON'T.")
cb_poster_c = _cb_poster((92, 44, 108), (112, 58, 130), "FROSTBITCH", lambda d: frostbitch(d, 256, 300, 150), "COLD, LIKE HER")


def cb_fountain(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(176, 178, 180))
        d.rectangle([0, 0, N, 150], fill=PINK)
        for x in range(0, N, 64):
            d.rectangle([x, 0, x + 31, 150], fill=(246, 92, 152))
        _bounce(d, N / 2, 76, "HELP YOURSELF", 58, CHALK, up=0.03)
        d.rectangle([14, 330, N - 14, 452], fill=(26, 26, 28))
        names = ("COLA", "DIET", "TEARS", "LIME", "GRAPE", "HONK", "BEET", "FLAT")
        cols = ((120, 24, 24), (60, 60, 64), (90, 160, 214), (70, 150, 60), (110, 60, 140), (232, 124, 34), (190, 30, 90), (150, 140, 120))
        for q in range(8):
            x = 40 + q * 62
            d.ellipse([x - 28, 176, x + 28, 286], fill=cols[q], outline=CHALK, width=3)
            size = min(20, int(20 * 44 / _font(20).getlength(names[q])))
            d.text((x, 230), names[q], font=_font(size), fill=(255, 255, 250), anchor="mm")
            d.rectangle([x - 7, 290, x + 7, 340], fill=(40, 40, 42))
            d.polygon([(x - 12, 340), (x + 12, 340), (x + 8, 390), (x - 8, 390)], fill=(214, 214, 210))
        d.rectangle([14, 452, N - 14, 500], fill=(120, 122, 124))
        for q in range(30):
            d.line([(20 + q * 16, 456), (20 + q * 16, 496)], fill=(60, 60, 62), width=4)
    picture(t, go)


def cb_till(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(44, 22, 50))
        for r in range(6):
            for c in range(4):
                col = (PINK, TEAL, (230, 170, 50), (112, 58, 130), (240, 232, 226))[int(rng.integers(5))]
                d.rounded_rectangle([10 + c * 82, 60 + r * 74, 84 + c * 82, 126 + r * 74], 20, fill=col)
        d.rectangle([346, 60, 500, 420], fill=(248, 244, 238))
        for q in range(8):
            d.rectangle([358, 78 + q * 36, 420 + int(rng.integers(0, 40)), 88 + q * 36], fill=(80, 60, 84))
            d.rectangle([466, 78 + q * 36, 490, 88 + q * 36], fill=(80, 60, 84))
        d.rounded_rectangle([346, 432, 500, 500], 30, fill=TEAL)
        d.text((423, 466), "SIGH", font=_font(44), fill=(255, 255, 255), anchor="mm")
        d.text((20, 30), "Clown Bitch", font=_font(34), fill=(255, 170, 200), anchor="lm")
    picture(t, go)


def cb_tray(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(30, 104, 108))
        d.rectangle([26, 30, N - 26, N - 30], fill=CHALK)
        for q in range(16):
            for r in range(15):
                if (q + r) % 2 == 0:
                    d.rectangle([28 + q * 28.5, 32 + r * 30, 56 + q * 28.5, 61 + r * 30], fill=(252, 206, 222))
        clown_face(d, 270, 270, 66)
        d.rectangle([62, 62, 216, 216], fill=PATTY, outline=(60, 32, 20), width=5)
        d.ellipse([72, 72, 206, 206], fill=BUN, outline=(170, 104, 40), width=6)
        d.ellipse([350, 60, 460, 170], fill=(120, 74, 50), outline=TEAL, width=12)
        d.polygon([(310, 340), (460, 310), (480, 450), (340, 470)], fill=TEAL)
        for q in range(22):
            a, b = 260 + rng.uniform(0, 160), 310 + rng.uniform(0, 130)
            d.line([(a, b), (a + rng.uniform(-60, 10), b + rng.uniform(-30, 30))], fill=(250, 206, 90), width=11)
        d.rounded_rectangle([60, 360, 130, 420], 8, fill=PINK)
    picture(t, go)


def cb_thanks(t):
    """The flap of a waste bin is her mouth."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=CHALK)
        d.ellipse([16, 80, N - 16, N - 40], fill=PINK, outline=PLUM, width=12)
        d.ellipse([66, 134, N - 66, N - 96], fill=(34, 14, 36), outline=PLUM, width=8)
        for k in range(8):
            x = 104 + k * 38
            d.rounded_rectangle([x, 150 + abs(k - 3.5) * 9, x + 34, 196 + abs(k - 3.5) * 9], 8, fill=(255, 255, 250), outline=PLUM, width=3)
        d.ellipse([170, 320, 342, 430], fill=(230, 90, 110))
        fat(d, N / 2, 38, "FEED HER", 56, PLUM)
    picture(t, go)


def cb_mural(t):
    """The wall of the dining room: a big top by night. Repeats sideways."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(74, 34, 88))
        for _ in range(60):
            x, y = rng.uniform(0, N), rng.uniform(0, 260)
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 230, 170))
        d.rectangle([0, 430, N, N], fill=TEAL)
        for q, (x, h) in enumerate(((128, 210), (384, 150))):
            top = 430 - h - 60
            for k in range(8):
                a, b = x - 116 + k * 29, x - 87 + k * 29
                m = x + (k - 4) * 6
                d.polygon([(m, top), (m + 6, top), (b, 330), (b, 440), (a, 440), (a, 330)], fill=(PINK if q == 0 else (246, 190, 70)) if k % 2 else CHALK)
            d.polygon([(x, top - 44), (x + 40, top - 32), (x, top - 20)], fill=(255, 214, 90))
            d.line([(x, top - 44), (x, top)], fill=CHALK, width=4)
        clown_face(d, 256, 420, 62)
        for x in range(0, N, 32):
            d.polygon([(x, 0), (x + 32, 0), (x + 16, 44)], fill=(PINK, CHALK, (255, 214, 90), TEAL)[x // 32 % 4])
        d.line([(0, 2), (N, 2)], fill=PLUM, width=6)
    picture(t, go)


def cb_cups(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(52, 34, 54))
        x = 4
        while x < N - 20:
            w = int(rng.integers(44, 70))
            col = (PINK, CHALK, TEAL, (255, 214, 90))[int(rng.integers(4))]
            step_ = int(rng.integers(9, 20))
            for y in range(int(rng.integers(10, 200)), N, step_):
                d.rounded_rectangle([x, y, x + w, y + step_ + 14], 5, fill=col, outline=tuple(int(v * 0.6) for v in col), width=2)
            x += w + 5
    picture(t, go)


def cb_boxes(t):
    cardboard(t)
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    fat(d, N / 2, 150, "CLOWN BITCH", 66, 255)
    d.text((N / 2, 236), "PATTIES, SQUARE", font=_font(42), fill=255, anchor="mm")
    d.rectangle([60, 280, N - 60, 288], fill=255)
    d.text((N / 2, 330), "FRESH-ISH  300 CT", font=_font(36), fill=255, anchor="mm")
    t.paint(np.asarray(im, float) / 255 * 0.85, (0.62, 0.08, 0.32))
    t.paint((np.abs(Y - 0.06) < 0.055).astype(float) * 0.9, (0.74, 0.62, 0.42), 0.3)
    t.c = np.clip(t.c * 2 * (t.m[..., None] * np.array((0.80, 0.66, 0.48)) + (1 - t.m[..., None]) * 0.5), 0, 1)         # (layers of the second page take no tint)
    t.m[:] = 0


def cb_grill(t):
    """Square patties in rows, to waste no griddle."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(66, 62, 60))
        for _ in range(60):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(10, 50)
            d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=tuple(int(v) for v in np.array((60, 54, 50)) + rng.uniform(-10, 10)))
        for r in range(5):
            for c in range(5):
                if rng.random() < 0.8:
                    x, y = 60 + c * 98 + rng.uniform(-3, 3), 66 + r * 96 + rng.uniform(-3, 3)
                    raw = rng.random() < 0.35
                    d.rectangle([x - 40, y - 38, x + 40, y + 38], fill=(178, 84, 72) if raw else (108, 62, 40), outline=(50, 26, 18), width=4)
                    for a, b in ((-18, -16), (18, -16), (0, 0), (-18, 16), (18, 16)):
                        d.ellipse([x + a - 4, y + b - 4, x + a + 4, y + b + 4], fill=(70, 36, 26))
        d.rectangle([0, 0, N, 14], fill=(150, 152, 154))
    picture(t, go)


def cb_burgers(t):
    """The heated bins: square packets, all of them judging you."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(58, 34, 44))
        for r in range(4):
            y1 = 122 + r * 128
            d.rectangle([0, y1 - 118, N, y1], fill=(104, 62, 58))
            d.rectangle([0, y1 - 118, N, y1 - 108], fill=(255, 176, 120))
            col = (PINK, CHALK, TEAL, (255, 214, 90))[r]
            for q in range(5):
                if rng.random() < 0.18:
                    continue
                x = q * N / 5
                d.rounded_rectangle([x + 9, y1 - 76, x + 94, y1 - 4], 8, fill=col, outline=PLUM, width=3)
                clown_face(d, x + 51, y1 - 38, 17)
            d.rectangle([0, y1, N, y1 + 10], fill=(176, 178, 180))
    picture(t, go)


def cb_stripes(t):
    """Canvas of a circus tent: four stripes to the meter."""
    def go(d, rng):
        for q in range(4):
            d.rectangle([q * 128, 0, q * 128 + 63, N], fill=(222, 48, 116))
            d.rectangle([q * 128 + 64, 0, q * 128 + 127, N], fill=(246, 236, 222))
    picture(t, go)


def cb_diamond(t):
    """Harlequin."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(246, 236, 222))
        for r in range(-1, 3):
            for c in range(-1, 5):
                x, y = c * 128 + 64, r * 256 + 128
                d.polygon([(x - 64, y), (x, y - 128), (x + 64, y), (x, y + 128)], fill=(30, 150, 150) if c % 2 else (222, 48, 116))
        for r in range(3):
            for c in range(5):
                d.ellipse([c * 128 - 7, r * 256 - 7, c * 128 + 7, r * 256 + 7], fill=(250, 206, 90))
    picture(t, go)


def cb_salad(t):
    """The salad bar from above: pans in ice, some of them forgotten."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(214, 226, 232))
        for _ in range(300):
            x, y = rng.uniform(0, N), rng.uniform(0, N)
            d.rectangle([x, y, x + 9, y + 9], fill=(236, 244, 248), outline=(190, 208, 216))
        what = [((96, 164, 58), (150, 204, 90)), ((214, 44, 40), (240, 96, 80)), ((236, 132, 40), (250, 170, 80)), ((250, 226, 130), (255, 244, 190)), ((130, 70, 130), (190, 130, 180)),
                ((92, 120, 52), (140, 150, 70)), ((250, 250, 240), (230, 226, 200)), ((196, 130, 70), (226, 176, 110))]
        for k in range(8):
            x, y = 12 + k % 4 * 125, 16 + k // 4 * 248
            d.rounded_rectangle([x, y, x + 113, y + 232], 12, fill=(150, 154, 158))
            d.rounded_rectangle([x + 7, y + 7, x + 106, y + 225], 9, fill=what[k][0])
            for _ in range(90):
                a, b, s = x + rng.uniform(16, 96), y + rng.uniform(16, 214), rng.uniform(4, 10)
                d.ellipse([a - s, b - s * 0.6, a + s, b + s * 0.6], fill=what[k][int(rng.integers(2))], outline=tuple(int(v * 0.75) for v in what[k][0]))
            d.line([(x + 60, y + 150), (x + 92, y + 40)], fill=(60, 60, 64), width=7)
    picture(t, go)


def cb_potato(t):
    """Potatoes in foil, behind the glass of their oven."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(40, 24, 18))
        for r in range(4):
            y1 = 118 + r * 128
            d.rectangle([0, y1 - 112, N, y1], fill=(94, 48, 22))
            d.rectangle([0, y1 - 112, N, y1 - 104], fill=(255, 150, 60))
            for q in range(5):
                x = q * 102 + rng.uniform(2, 8)
                d.ellipse([x, y1 - 62, x + 94, y1 - 2], fill=(188, 178, 168), outline=(96, 84, 76), width=3)
                for _ in range(7):
                    a, b = x + rng.uniform(16, 78), y1 - rng.uniform(14, 50)
                    d.line([(a, b), (a + rng.uniform(-16, 16), b + rng.uniform(-8, 8))], fill=(232, 226, 216), width=3)
            d.rectangle([0, y1, N, y1 + 8], fill=(150, 146, 142))
    picture(t, go)


def cb_wigs(t):
    """Wigs on their stands, a shelf of them."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(70, 44, 74))
        cols = [(226, 40, 60), WIG, (246, 132, 40), PINK, (250, 206, 60), (110, 70, 190), (120, 200, 70), (60, 110, 210)]
        for r in range(2):
            y1 = 236 + r * 256
            for c in range(4):
                x, col = 64 + c * 128, cols[r * 4 + c]
                d.rectangle([x - 10, y1 - 60, x + 10, y1], fill=(200, 180, 160))
                d.ellipse([x - 34, y1 - 150, x + 34, y1 - 50], fill=(240, 224, 206))
                for q in range(26):
                    a = np.pi * (0.92 + 1.16 * rng.random())
                    e, s = rng.uniform(30, 50), rng.uniform(12, 20)
                    p, o = x + e * np.cos(a), y1 - 112 + e * 1.1 * np.sin(a)
                    d.ellipse([p - s, o - s, p + s, o + s], fill=col, outline=tuple(int(v * 0.65) for v in col), width=3)
            d.rectangle([0, y1, N, y1 + 18], fill=(146, 100, 66))
    picture(t, go)


def cb_costumes(t):
    """What hangs on the rail: ruffles, dots, trousers for three."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(54, 34, 58))
        cols = [PINK, TEAL, (250, 206, 60), (110, 70, 190), CHALK, (226, 40, 60), (246, 132, 40)]
        for k in range(7):
            x, a = k * 74 - 4, cols[k]
            b = cols[(k + 3) % 7]
            d.polygon([(x + 28, 10), (x + 52, 10), (x + 80, 60), (x + 84, 430 + 20 * (k % 3)), (x, 430 + 20 * (k % 3)), (x + 2, 60)], fill=a, outline=PLUM)
            if k % 3 == 0:
                for q in range(16):
                    p, o = x + 18 + (q % 3) * 24, 84 + q * 22
                    d.ellipse([p - 9, o - 9, p + 9, o + 9], fill=b)
            elif k % 3 == 1:
                for q in range(4):
                    d.rectangle([x + 6 + q * 20, 64, x + 14 + q * 20, 428], fill=b)
            else:
                d.rectangle([x + 38, 60, x + 80, 428], fill=b)
            for q in range(5):
                d.ellipse([x + q * 16, 40, x + 20 + q * 16, 66], fill=CHALK, outline=PLUM, width=2)
            for q in range(3):
                d.ellipse([x + 32, 110 + q * 80, x + 50, 128 + q * 80], fill=(226, 30, 44) if k != 5 else CHALK, outline=PLUM, width=2)
        d.rectangle([0, 0, N, 10], fill=(180, 182, 184))
    picture(t, go)


def cb_mouth(t):
    """Her whole face, for a wall to put things into."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=TEAL)
        for _ in range(70):
            x, y = rng.uniform(0, N), rng.uniform(0, 170)
            d.ellipse([x - 34, y - 34, x + 34, y + 34], fill=WIG, outline=(16, 120, 118), width=4)
        d.ellipse([40, 60, N - 40, N + 150], fill=CHALK, outline=PLUM, width=10)
        for e in (-1, 1):
            x = 256 + e * 96
            d.polygon([(x - 46, 200), (x, 90), (x + 46, 200), (x, 300)], fill=PINK if e > 0 else (112, 58, 130))
            d.ellipse([x - 50, 166, x + 50, 238], fill=(255, 255, 255), outline=PLUM, width=8)
            d.chord([x - 50, 160, x + 50, 240], 180, 360, fill=PLUM)
            d.ellipse([x - 4, 200, x + 30, 234], fill=PLUM)
            d.ellipse([x - 40 + e * 70, 330, x + 40 + e * 70, 396], fill=BLUSH)
        d.line([(100, 140), (210, 156)], fill=PLUM, width=16)
        d.arc([286, 60, 430, 180], 190, 340, fill=PLUM, width=16)
        d.ellipse([204, 256, 308, 360], fill=(226, 30, 44), outline=PLUM, width=8)
        d.arc([120, 300, 392, 470], 15, 165, fill=PINK, width=34)
    picture(t, go)


def cb_popcorn(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(196, 130, 40))
        for _ in range(520):
            x, y, s = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(12, 20)
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    if -30 < x + ox < N + 30 and -30 < y + oy < N + 30:
                        for q in range(3):
                            a = x + ox + s * 0.6 * np.cos(q * 2.1 + x)
                            b = y + oy + s * 0.6 * np.sin(q * 2.1 + x)
                            d.ellipse([a - s * 0.7, b - s * 0.7, a + s * 0.7, b + s * 0.7], fill=(255, 240 - q * 12, 200 - q * 24), outline=(224, 180, 100))
    picture(t, go)


def cb_cutout(t):
    """A painted body without a head: put yours there. Everybody does."""
    def go(d, rng):
        _tent(d, 256, 190, (52, 180, 176), TEAL, 10)
        d.polygon([(170, 250), (342, 250), (420, 440), (400, N), (112, N), (92, 440)], fill=PINK, outline=PLUM)
        for _ in range(26):
            x, y = rng.uniform(130, 382), rng.uniform(300, 500)
            d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=(255, 214, 90))
        for k in range(9):
            x = 148 + k * 27
            d.ellipse([x - 24, 226, x + 24, 280], fill=CHALK, outline=PLUM, width=4)
        for x, y in ((130, 120), (112, 180), (140, 66), (382, 120), (400, 180), (372, 66)):
            d.ellipse([x - 42, y - 42, x + 42, y + 42], fill=WIG, outline=PLUM, width=5)
        d.ellipse([168, 50, 344, 246], fill=(20, 12, 22), outline=PLUM, width=10)
        d.polygon([(200, 60), (312, 60), (256, -20)], fill=PLUM)
        _bounce(d, N / 2, 470, "IT'S YOU", 62, CHALK, up=0.03)
    picture(t, go)


# name, how, meters covered (x, y), roughness. Prints cover one unit.
# ------------------------------------------------------------------ mechanics: Vulvalean and The Family Steal Mechanic

DEEP_BLUE, ORANGE, WHITE_ = (18, 40, 84), (240, 122, 28), (250, 250, 246)
TEAL, IVORY, MUSTARD, MASK = (14, 98, 102), (252, 242, 216), (238, 178, 48), (26, 26, 30)


def oil_drop(d, cx, cy, r, line=(12, 24, 52)):
    """Val: a drop of oil that leans on whatever there is, with a wrench. She has never been in a hurry."""
    w = max(3, round(r * 0.06))
    lean = 0.30
    pts = []
    for q in range(61):                                  # a drop, its tip to the right
        a = np.pi * (-1.5 + 2 * q / 60)
        x, y = np.cos(a), np.sin(a)
        if y < 0:
            x *= (1 + y) ** 0.55
            y *= 1.62
        pts.append((cx + r * (0.80 * x - lean * (y - 0.4)), cy + r * (0.80 * y + 0.20)))
    d.polygon(pts, fill=ORANGE)
    d.line(pts + pts[:2], fill=line, width=w, joint="curve")
    d.arc([cx - r * 0.66, cy - r * 0.30, cx + r * 0.50, cy + r * 0.84], 110, 190, fill=(255, 196, 130), width=w * 2)
    for e in (-1, 1):
        x, y = cx + r * 0.10 + e * r * 0.24, cy - r * 0.02
        d.ellipse([x - r * 0.17, y - r * 0.22, x + r * 0.17, y + r * 0.18], fill=WHITE_, outline=line, width=max(2, w // 2))
        d.ellipse([x - r * 0.02, y - r * 0.08, x + r * 0.13, y + r * 0.12], fill=line)
        d.chord([x - r * 0.19, y - r * 0.24, x + r * 0.19, y + r * 0.20], 180, 350 if e < 0 else 380, fill=(214, 96, 16), outline=line, width=max(2, w // 2))
    d.arc([cx - r * 0.30, cy + r * 0.02, cx + r * 0.44, cy + r * 0.58], 25, 140, fill=line, width=w)
    # The wrench she leans on.
    a = (cx + r * 0.92, cy + r * 0.98)
    b = (cx + r * 1.02, cy - r * 0.40)
    d.line([a, b], fill=line, width=round(r * 0.25))
    d.line([a, b], fill=(206, 212, 220), width=round(r * 0.15))
    for (x, y), s in ((a, 1), (b, -1)):
        d.ellipse([x - r * 0.23, y - r * 0.23, x + r * 0.23, y + r * 0.23], fill=(206, 212, 220), outline=line, width=max(2, w // 2))
        d.polygon([(x - r * 0.09, y), (x + r * 0.09, y), (x + r * 0.11, y + s * r * 0.30), (x - r * 0.11, y + s * r * 0.30)], fill=line)
    d.line([(cx + r * 0.62, cy + r * 0.34), (cx + r * 0.98, cy + r * 0.24)], fill=line, width=round(r * 0.15))
    d.line([(cx + r * 0.62, cy + r * 0.34), (cx + r * 0.96, cy + r * 0.24)], fill=ORANGE, width=round(r * 0.08))


def bandit(d, cx, cy, r, skin, hair, kind, line=(40, 26, 22)):
    """One of the family, in a mask, all smiles."""
    w = max(2, round(r * 0.07))
    if kind == "mom":
        d.ellipse([cx - r * 1.16, cy - r * 1.22, cx + r * 1.16, cy + r * 0.86], fill=hair, outline=line, width=w)
    d.ellipse([cx - r * 0.92, cy - r, cx + r * 0.92, cy + r], fill=skin, outline=line, width=w)
    if kind == "dad":
        d.chord([cx - r * 0.98, cy - r * 1.10, cx + r * 0.98, cy + r * 0.60], 188, 352, fill=TEAL, outline=line, width=w)      # his work cap
        d.polygon([(cx - r * 0.98, cy - r * 0.40), (cx + r * 1.34, cy - r * 0.40), (cx + r * 1.24, cy - r * 0.24), (cx - r * 0.94, cy - r * 0.26)], fill=MUSTARD, outline=line)
    elif kind == "mom":
        d.chord([cx - r * 0.94, cy - r * 1.04, cx + r * 0.94, cy + r * 0.40], 190, 350, fill=hair, outline=line, width=w)
    elif kind == "kid":
        for q in range(5):
            x = cx - r * 0.56 + q * r * 0.28
            d.polygon([(x - r * 0.20, cy - r * 0.74), (x + r * 0.20, cy - r * 0.74), (x + r * 0.10, cy - r * 1.30)], fill=hair, outline=line)
    else:                                                # the baby: one curl
        d.arc([cx - r * 0.20, cy - r * 1.40, cx + r * 0.24, cy - r * 0.92], 90, 400, fill=hair, width=w * 2)
    d.rounded_rectangle([cx - r * 0.96, cy - r * 0.26, cx + r * 0.96, cy + r * 0.20], round(r * 0.18), fill=MASK)
    for e in (-1, 1):
        x = cx + e * r * 0.38
        d.ellipse([x - r * 0.22, cy - r * 0.17, x + r * 0.22, cy + r * 0.13], fill=(255, 255, 250))
        d.ellipse([x - r * 0.08 + r * 0.07, cy - r * 0.10, x + r * 0.08 + r * 0.07, cy + r * 0.09], fill=line)
    if kind == "dad":
        d.chord([cx - r * 0.50, cy + r * 0.22, cx + r * 0.50, cy + r * 0.62], 180, 360, fill=hair)
    d.chord([cx - r * 0.46, cy + r * 0.04, cx + r * 0.46, cy + r * 0.80], 20, 160, fill=(255, 255, 250), outline=line, width=w)
    if kind == "baby":
        d.ellipse([cx - r * 0.24, cy + r * 0.40, cx + r * 0.24, cy + r * 0.80], fill=MUSTARD, outline=line, width=w)


def family(d, cx, cy, r):
    """Dad, Mom, the kid, the baby. And somebody's hubcap."""
    skin = (240, 194, 156)
    bandit(d, cx - r * 0.46, cy - r * 0.24, r * 0.42, skin, (74, 48, 34), "dad")
    bandit(d, cx + r * 0.46, cy - r * 0.20, r * 0.39, (246, 206, 172), (166, 74, 38), "mom")
    bandit(d, cx - r * 0.34, cy + r * 0.56, r * 0.31, (246, 206, 172), (196, 132, 58), "kid")
    bandit(d, cx + r * 0.28, cy + r * 0.62, r * 0.25, (250, 214, 184), (110, 66, 40), "baby")
    x, y, h = cx + r * 0.80, cy + r * 0.48, r * 0.22
    d.ellipse([x - h, y - h, x + h, y + h], fill=(204, 208, 214), outline=(40, 40, 46), width=max(2, round(r * 0.02)))
    for q in range(6):
        a = q * np.pi / 3
        d.line([(x, y), (x + h * 0.8 * np.cos(a), y + h * 0.8 * np.sin(a))], fill=(90, 94, 102), width=max(2, round(r * 0.03)))


def vv_drop(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=DEEP_BLUE)
        d.ellipse([26, 26, N - 26, N - 26], fill=WHITE_)
        d.ellipse([46, 46, N - 46, N - 46], outline=ORANGE, width=12)
        oil_drop(d, 238, 262, 158)
    picture(t, go)


def fs_family(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=TEAL)
        d.rounded_rectangle([20, 20, N - 20, N - 20], 60, fill=IVORY)
        d.rounded_rectangle([36, 36, N - 36, N - 36], 46, outline=MUSTARD, width=10)
        family(d, 256, 262, 212)
    picture(t, go)


def _vulvalean(half):
    """Half of the name, five times as wide as high. It leans."""
    def draw_(t):
        big = Image.new("L", (5 * N, N), 0)
        d = ImageDraw.Draw(big)
        word, f = "Vulvalean", _font(372)
        x = 2.5 * N - (f.getlength(word) + 24 * (len(word) - 1)) / 2
        for ch in word:
            d.text((x, N * 0.73), ch, font=f, fill=255, anchor="ls", stroke_width=12, stroke_fill=255)
            x += f.getlength(ch) + 24
        big = big.transform(big.size, Image.AFFINE, (1, 0.24, -0.12 * N, 0, 1, 0), Image.BILINEAR)
        im = Image.new("RGB", big.size, DEEP_BLUE)
        im.paste(WHITE_, mask=big)
        ImageDraw.Draw(im).polygon([(150, N - 74), (5 * N - 110, N - 74), (5 * N - 122, N - 42), (138, N - 42)], fill=ORANGE)
        im = im.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(im, float) / 255
        t.m[:] = 0
    return draw_


def _family_steal(half):
    def draw_(t):
        im = Image.new("RGB", (5 * N, N), TEAL)
        d = ImageDraw.Draw(im)
        d.rectangle([0, 0, 5 * N, 16], fill=MUSTARD)
        d.rectangle([0, N - 16, 5 * N, N], fill=MUSTARD)
        fat(d, 2.5 * N, 178, "THE FAMILY STEAL", 236, IVORY, 0.02, edge=MASK)
        fat(d, 2.5 * N, 396, "M E C H A N I C", 142, MUSTARD, 0.02)
        for e in (-1, 1):
            d.rectangle([2.5 * N + e * 860 - 190, 384, 2.5 * N + e * 860 + 190, 402], fill=MUSTARD)
        im = im.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(im, float) / 255
        t.m[:] = 0
    return draw_


vv_name_a, vv_name_b = _vulvalean(0), _vulvalean(1)
fs_name_a, fs_name_b = _family_steal(0), _family_steal(1)
# In the order of the shops' types.
vv_out = _rows(["AUTO REPAIR", "COLLISION & PAINT", "QUICK LEAN LUBE", "TIRES & BRAKES"], ORANGE, DEEP_BLUE)
fs_out = _rows(["HONEST-ISH REPAIR", "BODY SHOP", "OIL CHANGE*", "NEW-ISH TIRES"], MUSTARD, MASK)


def _prices(name, ground, ink, bar, items, low):
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=ground)
            d.rectangle([0, 0, N, 86], fill=bar)
            fat(d, 256, 45, name, int(min(54, 54 * 440 / _font(54).getlength(name))), ground)
            for q, (what, much) in enumerate(items):
                y = 124 + q * 51
                d.text((26, y), what, font=_font(30), fill=ink, anchor="lm", stroke_width=1, stroke_fill=ink)
                d.text((486, y), much, font=_font(32), fill=bar, anchor="rm", stroke_width=1, stroke_fill=bar)
                d.line([(26, y + 24), (486, y + 24)], fill=tuple(int(a * 0.8 + b * 0.2) for a, b in zip(ground, ink)), width=2)
            d.text((256, 488), low, font=_font(21), fill=ink, anchor="mm")
        picture(t, go)
    return draw_


vv_prices = _prices("LEAN PRICES", WHITE_, DEEP_BLUE, ORANGE, [("LEAN OIL", "$39"), ("LEANER OIL", "$59"), ("LEANEST OIL", "$89"), ("BRAKES, LEFT", "$120"), ("BRAKES, RIGHT", "$140"),
                                                               ("TIRES TURNED", "$20"), ("WINTER AIR", "$5")], "Lean. Clean. Slightly greasy.")
fs_prices = _prices("FAMILY DEALS", IVORY, MASK, TEAL, [("OIL CHANGE*", "$9.99"), ("*WITH OIL", "$219"), ("BLINKER FLUID", "$89"), ("MUFFLER BEARING", "$240"), ("LOOKING AT IT", "$95"),
                                                       ("LOOKING AWAY", "$45"), ("YOUR OLD PARTS", "$60")], "Your wallet is family to us.")


def vv_posters(t):
    """Four to a sheet: Vulvalean's on top, the Family's below."""
    im = Image.new("RGB", (2 * N, 2 * N))
    d = ImageDraw.Draw(im)
    def sheet(x, y, ground, ink, top, low, art):
        d.rectangle([x, y, x + N, y + N], fill=ground)
        art(x, y)
        for word, h in ((top, 58), (low, 456)):
            fat(d, x + 256, y + h, word, int(min(72, 72 * 440 / _font(72).getlength(word))), ink)
    sheet(0, 0, DEEP_BLUE, WHITE_, "LEAN ON US", "WE LEAN BACK", lambda x, y: oil_drop(d, x + 236, y + 262, 128))
    def jug(x, y):
        d.rounded_rectangle([x + 150, y + 130, x + 350, y + 400], 26, fill=DEEP_BLUE)
        d.rectangle([x + 270, y + 100, x + 320, y + 140], fill=DEEP_BLUE)
        d.rounded_rectangle([x + 190, y + 150, x + 240, y + 210], 16, fill=ORANGE)
        fat(d, x + 250, y + 290, "5W-LEAN", 44, WHITE_)
    sheet(N, 0, ORANGE, DEEP_BLUE, "0% FAT OIL", "NOW WITH LESS OIL", jug)
    sheet(0, N, IVORY, TEAL, "LIKE FAMILY", "WE TAKE CARE OF IT", lambda x, y: family(d, x + 256, y + 266, 138))
    def car(x, y):
        d.rounded_rectangle([x + 70, y + 230, x + 442, y + 320], 30, fill=MUSTARD)
        d.polygon([(x + 150, y + 236), (x + 200, y + 160), (x + 320, y + 160), (x + 380, y + 236)], fill=MUSTARD)
        d.polygon([(x + 172, y + 230), (x + 210, y + 174), (x + 256, y + 174), (x + 256, y + 230)], fill=(200, 226, 230))
        d.polygon([(x + 268, y + 230), (x + 268, y + 174), (x + 312, y + 174), (x + 350, y + 230)], fill=(200, 226, 230))
        for q, a in ((160, 0), (360, 1)):                # three of its wheels are gone, and so is the fourth
            d.rectangle([x + q - 34, y + 318, x + q + 34, y + 350], fill=(150, 80, 60))
            d.rectangle([x + q - 34, y + 352, x + q + 34, y + 384], fill=(150, 80, 60))
    sheet(N, N, TEAL, IVORY, "WHERE ARE", "YOUR WHEELS?", car)
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    t.m[:] = 0


def vv_bits(t):
    """Small prints, four to a sheet: a wheel, two license plates, a tester's screen, and four lines for doors."""
    im = Image.new("RGB", (2 * N, 2 * N), (24, 24, 26))
    d = ImageDraw.Draw(im)
    d.ellipse([6, 6, N - 6, N - 6], fill=(150, 154, 160))
    d.ellipse([26, 26, N - 26, N - 26], fill=(196, 200, 206))
    for q in range(5):
        a = q * 2 * np.pi / 5 + 0.3
        for s, c in ((0.30, (40, 42, 46)),):
            p = [(256 + 214 * np.cos(a + s * e), 256 + 214 * np.sin(a + s * e)) for e in (-1, -0.5, 0, 0.5, 1)]
            d.polygon([(256 + 82 * np.cos(a), 256 + 82 * np.sin(a))] + p, fill=c)
    d.ellipse([196, 196, 316, 316], fill=(176, 180, 188), outline=(110, 114, 120), width=6)
    for q in range(5):
        a = q * 2 * np.pi / 5 + 0.93
        d.ellipse([256 + 44 * np.cos(a) - 9, 256 + 44 * np.sin(a) - 9, 256 + 44 * np.cos(a) + 9, 256 + 44 * np.sin(a) + 9], fill=(60, 62, 68))
    for q, (word, ground, ink) in enumerate((("LEAN 1", (244, 246, 250), (24, 50, 120)), ("STOLN 2", (250, 232, 170), (30, 30, 34)))):
        y = q * 256
        d.rectangle([N, y, 2 * N, y + 256], fill=(180, 184, 190))
        d.rounded_rectangle([N + 8, y + 8, 2 * N - 8, y + 248], 18, fill=ground, outline=ink, width=5)
        fat(d, N + 256, y + 146, word, 118, ink)
        d.text((N + 256, y + 44), "MITTEN STATE", font=_font(36), fill=ink, anchor="mm")
    d.rectangle([0, N, N, 2 * N], fill=(12, 26, 44))
    d.rectangle([0, N, N, N + 70], fill=(30, 90, 170))
    fat(d, 256, N + 36, "DIAGNOSIS", 46, (240, 244, 250))
    for q, (word, bad) in enumerate((("ENGINE", 1), ("BRAKES", 1), ("WALLET", 0), ("OWNER", 1))):
        y = N + 128 + q * 62
        d.text((30, y), word, font=_font(38), fill=(190, 214, 236), anchor="lm")
        d.rounded_rectangle([330, y - 22, 482, y + 22], 10, fill=(210, 50, 40) if bad else (60, 180, 80))
        fat(d, 406, y, "BAD" if bad else "OK", 30, (250, 250, 250))
    pts = [(20 + q * 12, N + 440 + 34 * np.sin(q * 0.8) * (1 if q % 9 else 2)) for q in range(40)]
    d.line(pts, fill=(90, 230, 120), width=6, joint="curve")
    for q, word in enumerate(("NO CUSTOMERS IN BAY", "OFFICE", "RESTROOM", "PLEASE WAIT. MORE.")):
        y = N + q * 128
        d.rectangle([N, y, 2 * N, y + 128], fill=(200, 40, 34) if q == 0 else (246, 246, 242))
        ink = (250, 250, 248) if q == 0 else (30, 30, 34)
        fat(d, N + 256, y + 64, word, int(min(92, 92 * 476 / _font(92).getlength(word))), ink)
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    t.m[:] = 0


def vv_wrenches(t):
    """Tools on a white board, each in its painted outline. One is missing, as always."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(214, 212, 204))
        for y in range(16, N, 32):
            for x in range(16, N, 32):
                d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(120, 118, 112))
        steel, dark = (170, 176, 184), (70, 74, 82)
        for q in range(9):                                # wrenches, from large to small
            x, h = 34 + q * 34, 212 - q * 15
            y0, y1 = 24, 24 + h
            gone = q == 5
            for wide, col in ((7, (190, 60, 40)), (0, steel)):
                if gone and wide == 0:
                    continue
                r = 15 - q * 0.8 + wide * 0.6
                d.line([(x, y0 + 14), (x, y1 - 14)], fill=col, width=int(11 - q * 0.5 + wide))
                for y in (y0 + r, y1 - r):
                    d.ellipse([x - r, y - r, x + r, y + r], fill=col)
                if wide == 0:
                    d.polygon([(x - 5, y0 - 2), (x + 5, y0 - 2), (x + 5, y0 + 16), (x - 5, y0 + 16)], fill=(214, 212, 204))
                    d.ellipse([x - 5, y1 - r - 5, x + 5, y1 - r + 5], fill=(214, 212, 204))
        for q, col in enumerate(((210, 40, 36), (240, 180, 30), (30, 90, 170), (40, 140, 80), (30, 30, 34))):     # screwdrivers
            x = 350 + q * 32
            d.rounded_rectangle([x - 11, 26, x + 11, 108], 9, fill=col)
            d.rectangle([x - 3, 108, x + 3, 214 - q * 12], fill=steel)
        for q in range(4):                                # pliers
            x, y = 48 + q * 66, 268
            col = ((210, 40, 36), (30, 90, 170), (30, 30, 34), (240, 180, 30))[q]
            d.line([(x - 4, y + 60), (x - 18, y + 170)], fill=col, width=13)
            d.line([(x + 4, y + 60), (x + 18, y + 170)], fill=col, width=13)
            d.polygon([(x - 15, y + 66), (x + 15, y + 66), (x + 7, y), (x - 7, y)], fill=steel, outline=dark)
            d.ellipse([x - 8, y + 48, x + 8, y + 64], fill=dark)
        d.rounded_rectangle([300, 262, 494, 292], 14, fill=steel, outline=dark, width=2)                      # ratchet
        d.ellipse([458, 250, 506, 304], fill=steel, outline=dark, width=3)
        d.rounded_rectangle([300, 262, 372, 292], 14, fill=(30, 30, 34))
        d.line([(320, 344), (486, 344)], fill=(130, 84, 50), width=15)                                         # hammers
        d.rounded_rectangle([302, 318, 340, 372], 8, fill=dark)
        d.line([(320, 410), (486, 410)], fill=(130, 84, 50), width=15)
        d.rounded_rectangle([302, 382, 340, 438], 14, fill=(30, 30, 32))
        for q in range(12):                               # sockets on a rail
            x, r = 34 + q * 40, 17 - q * 0.8
            d.ellipse([x - r, 478 - r, x + r, 478 + r], fill=steel, outline=dark, width=3)
            d.ellipse([x - r * 0.5, 478 - r * 0.5, x + r * 0.5, 478 + r * 0.5], fill=(30, 30, 34))
    picture(t, go)


def vv_engine(t):
    """Under the hood, from above: the front of the car is at the bottom."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(34, 34, 37))
        d.rectangle([40, 440, 472, 492], fill=(16, 16, 18))                                                   # the radiator
        for x in range(48, 470, 9):
            d.line([(x, 446), (x, 486)], fill=(74, 78, 84), width=2)
        for x in (150, 362):
            d.ellipse([x - 58, 396, x + 58, 452], fill=(22, 22, 24), outline=(64, 64, 68), width=4)
        d.rounded_rectangle([132, 120, 372, 380], 18, fill=(96, 100, 106), outline=(24, 24, 26), width=5)     # the engine
        d.rounded_rectangle([160, 146, 344, 300], 14, fill=(44, 46, 52), outline=(130, 134, 142), width=4)
        fat(d, 252, 222, "V6-ISH", 44, (200, 204, 210))
        for q in range(6):
            x = 172 + q * 32
            d.line([(x, 300), (x + 6, 372)], fill=(176, 40, 32), width=8)
        d.rounded_rectangle([390, 150, 486, 262], 8, fill=(30, 30, 32), outline=(90, 90, 96), width=4)        # battery
        d.ellipse([402, 162, 424, 184], fill=(210, 40, 36))
        d.ellipse([452, 162, 474, 184], fill=(120, 124, 130))
        d.line([(412, 172), (380, 110), (300, 96)], fill=(190, 36, 32), width=8, joint="curve")
        d.rounded_rectangle([24, 130, 112, 236], 12, fill=(222, 218, 200), outline=(90, 90, 80), width=3)     # washer fluid
        d.ellipse([50, 146, 86, 182], fill=(40, 100, 190))
        d.rounded_rectangle([20, 280, 116, 396], 30, fill=(28, 28, 30), outline=(84, 84, 90), width=4)        # air filter
        d.line([(116, 336), (150, 330), (170, 300)], fill=(20, 20, 22), width=30, joint="curve")
        d.rounded_rectangle([402, 296, 484, 384], 24, fill=(206, 210, 214), outline=(90, 90, 96), width=3)    # coolant
        d.ellipse([424, 306, 462, 344], fill=(30, 30, 32))
        d.line([(40, 60), (472, 60)], fill=(70, 72, 78), width=20)                                            # a brace across
        for q in range(26):
            x, y, r = rng.uniform(20, 492), rng.uniform(20, 492), rng.uniform(8, 30)
            d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], outline=(26, 24, 22), width=2)
    picture(t, go)


# ------------------------------------------------------------------ Taco Shell

LIME, CORN, CHILI, MASA, CHAR = (128, 178, 40), (246, 188, 70), (164, 40, 24), (252, 238, 204), (48, 28, 20)
SHELL, TOAST, LETTUCE, MEAT, TAPE = (242, 182, 78), (206, 134, 44), (120, 176, 62), (112, 64, 36), (176, 180, 182)


def _strip(d, x, y, a, length, wide, fill, outline=None, width=1):
    """A straight piece of tape, its middle at (x, y), turned by a degrees."""
    c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
    d.polygon([(x + c * u * length / 2 - s * v * wide / 2, y + s * u * length / 2 + c * v * wide / 2) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))],
              fill=fill, outline=outline, width=width)


def taco(d, cx, cy, r, face=True, line=CHAR, flat=0.0):
    """The mascot: a hard shell that has been dropped, patched and served. face: False for what is on the menu."""
    w = max(2, round(r * 0.045))
    fy = cy + r * 0.62                                  # where the shell is folded

    def dot(x, y, a, b=None, **k):
        b = b or a
        d.ellipse([cx + r * (x - a), cy + r * (y - b), cx + r * (x + a), cy + r * (y + b)], **k)

    def rim(a, k=1.0):
        return cx + r * 1.04 * k * np.cos(a), fy - r * 1.16 * k * np.sin(a)
    rng = np.random.default_rng(5)
    for k in range(17):                                 # what is in it, more or less
        a = np.pi * (0.06 + 0.88 * k / 16)
        x, y = rim(a, 0.98 + 0.05 * (k % 2))
        s = r * (0.15 + 0.03 * (k % 3))
        d.ellipse([x - s, y - s, x + s, y + s], fill=(LETTUCE, MEAT, (150, 200, 84))[k % 3], outline=line, width=max(1, w // 2))
    for k in range(6):
        x, y = rim(np.pi * (0.16 + 0.68 * k / 5), 1.09)
        if k % 2:
            d.rectangle([x - r * 0.07, y - r * 0.05, x + r * 0.07, y + r * 0.08], fill=(214, 56, 40), outline=line, width=max(1, w // 2))
        else:
            d.line([(x - r * 0.10, y - r * 0.04), (x + r * 0.10, y + r * 0.07)], fill=(255, 212, 70), width=max(3, w * 2))
    edge = []
    for k in range(45):
        a = np.pi * k / 44
        t = a / np.pi
        bite = 0.24 * np.exp(-((t - 0.24) / 0.055) ** 2) + (0.035 if 0.16 < t < 0.32 and k % 2 else 0)      # somebody has tried it
        edge.append(rim(a, 1.0 - bite - (0.05 if abs(t - 0.66) < 0.012 else 0)))
    d.polygon(edge + [(cx - r * 1.04, fy + r * 0.05), (cx - r * 0.96, fy + r * 0.11), (cx + r * 0.96, fy + r * 0.11), (cx + r * 1.04, fy + r * 0.05)], fill=SHELL, outline=line, width=w)
    d.line([(cx - r * 0.94, fy + r * 0.03), (cx + r * 0.94, fy + r * 0.03)], fill=TOAST, width=w)
    for x, y, a in ((-0.76, 0.40, 0.06), (0.80, 0.36, 0.05), (0.66, 0.02, 0.07), (-0.52, -0.16, 0.05), (0.05, -0.36, 0.06), (0.30, 0.52, 0.04), (-0.30, 0.55, 0.05)):
        dot(x, y, a, a * 0.75, fill=TOAST)
    # The crack, and what is being done about it.
    d.line([(cx + r * x, cy + r * y) for x, y in ((-0.44, -0.40), (-0.36, -0.26), (-0.48, -0.17), (-0.40, -0.02))], fill=line, width=w, joint="curve")
    if r > 40 or not face:
        _strip(d, cx - r * 0.42, cy - r * 0.27, 24, r * 0.40, r * 0.13, (238, 196, 160), line, max(1, w // 2))
        _strip(d, cx - r * 0.42, cy - r * 0.27, 24, r * 0.13, r * 0.12, (222, 164, 124))
    if not face:
        return
    for x, a, lid, look in ((-0.24, 0.21, 0.30, 0.05), (0.30, 0.16, 0.62, -0.05)):          # one eye is done for the day
        dot(x, 0.06, a, a * 1.05, fill=(255, 255, 246), outline=line, width=w)
        dot(x + look, 0.10, a * 0.40, fill=line)
        d.chord([cx + r * (x - a), cy + r * (0.06 - a * 1.05), cx + r * (x + a), cy + r * (0.06 + a * 1.05)], 180 + 60 * (lid < 0.5), 360 - 60 * (lid < 0.5), fill=TOAST, outline=line, width=w)
        d.arc([cx + r * (x - a), cy + r * (0.12 - a), cx + r * (x + a), cy + r * (0.18 + a)], 25, 155, fill=TOAST, width=w)
    d.chord([cx - r * 0.42, cy + r * 0.14, cx + r * 0.44, cy + r * 0.60], 4, 176, fill=(110, 22, 20), outline=line, width=w)
    for x in (-0.24, -0.08, 0.20):                      # there were more
        d.rectangle([cx + r * x, cy + r * 0.38, cx + r * (x + 0.13), cy + r * 0.47], fill=(255, 246, 206), outline=line, width=max(1, w // 2))
    d.polygon([(cx + r * 0.36, cy + r * 0.42), (cx + r * 0.46, cy + r * 0.42), (cx + r * 0.43, cy + r * 0.66), (cx + r * 0.39, cy + r * 0.66)], fill=(206, 60, 24))
    d.polygon([(cx + r * 0.72, cy - r * 0.20), (cx + r * 0.79, cy - r * 0.02), (cx + r * 0.65, cy - r * 0.02)], fill=(150, 206, 236))
    dot(0.72, 0.0, 0.07, fill=(150, 206, 236))


def _plain_taco(d, cx, cy, w):
    taco(d, cx, cy, w * 0.46, False)


def _soft_taco(d, cx, cy, w):
    for k in range(9):
        x = cx + w * 0.10 * (k - 4)
        d.ellipse([x - w * 0.10, cy - w * (0.36 - 0.022 * (k - 4) ** 2), x + w * 0.10, cy], fill=(LETTUCE, MEAT, (214, 56, 40))[k % 3])
    d.chord([cx - w * 0.5, cy - w * 0.28, cx + w * 0.5, cy + w * 0.72], 180, 360, fill=(244, 226, 184), outline=(176, 140, 90), width=3)
    d.chord([cx - w * 0.44, cy + w * 0.12, cx + w * 0.44, cy + w * 0.32], 0, 180, fill=(228, 200, 150))
    for x, y in ((-0.2, 0.05), (0.14, -0.08), (0.26, 0.12), (-0.02, 0.12)):
        d.ellipse([cx + w * (x - 0.05), cy + w * (y - 0.03), cx + w * (x + 0.05), cy + w * (y + 0.03)], fill=(196, 150, 96))


def _flat_taco(d, cx, cy, w):
    """It fell."""
    d.ellipse([cx - w * 0.54, cy - w * 0.16, cx + w * 0.54, cy + w * 0.34], fill=SHELL, outline=TOAST, width=4)
    for k in range(14):
        a = k * 2.4
        x, y = cx + w * 0.034 * k * np.cos(a) * 0.8, cy + w * (0.06 + 0.012 * k * np.sin(a))
        d.ellipse([x - w * 0.09, y - w * 0.06, x + w * 0.09, y + w * 0.06], fill=(MEAT, LETTUCE, (214, 56, 40), (255, 212, 70))[k % 4])


def _tube(d, cx, cy, w):
    d.rounded_rectangle([cx - w * 0.52, cy - w * 0.14, cx + w * 0.40, cy + w * 0.20], w * 0.14, fill=(242, 220, 172), outline=(176, 140, 90), width=3)
    d.ellipse([cx + w * 0.26, cy - w * 0.15, cx + w * 0.52, cy + w * 0.21], fill=(126, 74, 44), outline=(176, 140, 90), width=3)
    d.rounded_rectangle([cx - w * 0.56, cy - w * 0.17, cx - w * 0.06, cy + w * 0.23], w * 0.10, fill=(196, 200, 204))
    for q in range(5):
        d.line([(cx - w * (0.50 - q * 0.09), cy - w * 0.13), (cx - w * (0.54 - q * 0.10), cy + w * 0.18)], fill=(232, 236, 238), width=3)


def _envelope(d, cx, cy, w):
    d.polygon([(cx - w * 0.5, cy + w * 0.26), (cx + w * 0.5, cy + w * 0.26), (cx, cy - w * 0.36)], fill=(242, 214, 158), outline=(176, 130, 76), width=3)
    d.polygon([(cx - w * 0.5, cy + w * 0.26), (cx + w * 0.5, cy + w * 0.26), (cx + w * 0.42, cy + w * 0.15), (cx - w * 0.42, cy + w * 0.15)], fill=(255, 196, 50))
    for x in (-0.3, 0.02, 0.26):
        d.polygon([(cx + w * (x - 0.05), cy + w * 0.25), (cx + w * (x + 0.05), cy + w * 0.25), (cx + w * x, cy + w * 0.40)], fill=(255, 196, 50))
    for q in range(3):
        d.line([(cx - w * (0.20 - q * 0.10), cy + w * (0.08 - q * 0.12)), (cx + w * (0.24 - q * 0.10), cy + w * (0.02 - q * 0.10))], fill=(196, 140, 76), width=4)


def _meat_cup(d, cx, cy, w):
    for k in range(11):
        x, y = cx + w * 0.075 * (k - 5), cy - w * (0.20 + 0.10 * np.sin(k * 0.6))
        d.ellipse([x - w * 0.12, y - w * 0.10, x + w * 0.12, y + w * 0.12], fill=MEAT if k % 2 else (136, 82, 48), outline=(74, 40, 24), width=2)
    d.polygon([(cx - w * 0.46, cy - w * 0.14), (cx + w * 0.46, cy - w * 0.14), (cx + w * 0.34, cy + w * 0.42), (cx - w * 0.34, cy + w * 0.42)], fill=MASA, outline=CHAR, width=2)
    fat(d, cx, cy + w * 0.14, "MEAT?", max(10, round(w * 0.22)), CHILI)


def _nachos(d, cx, cy, w):
    for k in range(13):
        x, y, a = cx + w * 0.42 * np.sin(k * 1.9), cy + w * (0.10 - 0.030 * k * (1 - abs(np.sin(k * 1.9)) * 0.6)), k * 1.3
        d.polygon([(x + w * 0.17 * np.cos(a + q * 2.09), y + w * 0.14 * np.sin(a + q * 2.09)) for q in range(3)], fill=SHELL, outline=TOAST, width=2)
    d.ellipse([cx - w * 0.26, cy - w * 0.22, cx + w * 0.22, cy + w * 0.02], fill=(255, 190, 40))
    for x in (-0.18, 0.0, 0.14):
        d.rounded_rectangle([cx + w * (x - 0.04), cy - w * 0.10, cx + w * (x + 0.04), cy + w * 0.18], w * 0.04, fill=(255, 190, 40))
    d.polygon([(cx - w * 0.54, cy + w * 0.12), (cx + w * 0.54, cy + w * 0.12), (cx + w * 0.42, cy + w * 0.36), (cx - w * 0.42, cy + w * 0.36)], fill=CHILI)


def _party_box(d, cx, cy, w):
    for k in range(4):
        taco(d, cx + w * 0.23 * (k - 1.5), cy - w * 0.08, w * 0.20, False)
    d.rectangle([cx - w * 0.54, cy, cx + w * 0.54, cy + w * 0.36], fill=LIME, outline=CHAR, width=3)
    fat(d, cx, cy + w * 0.18, "x12", max(12, round(w * 0.24)), MASA)


def _ts_cup(d, cx, cy, w, col=LIME):
    cup(d, cx, cy, w, col)
    d.polygon([(cx - w * 0.48, cy - w * 0.7), (cx + w * 0.48, cy - w * 0.7), (cx + w * 0.36, cy + w * 0.78), (cx - w * 0.36, cy + w * 0.78)], fill=col)
    taco(d, cx, cy + w * 0.02, w * 0.28)


def _crumbs(d, cx, cy, w):
    for k in range(26):
        x, y = cx + w * 0.40 * np.sin(k * 2.7), cy - w * 0.10 + w * 0.16 * np.sin(k * 1.7) * (k % 3)
        s = w * (0.03 + 0.012 * (k % 4))
        d.polygon([(x - s, y), (x, y - s), (x + s * 1.3, y + s * 0.4)], fill=(SHELL, TOAST, (250, 206, 120))[k % 3])
    d.polygon([(cx - w * 0.46, cy + w * 0.04), (cx + w * 0.46, cy + w * 0.04), (cx + w * 0.36, cy + w * 0.42), (cx - w * 0.36, cy + w * 0.42)], fill=MASA, outline=CHAR, width=2)
    fat(d, cx, cy + w * 0.23, "CRUMBS", max(9, round(w * 0.16)), CHILI)


def _packet(d, x, y, a, s, col, word=None):
    """A packet of sauce."""
    _strip(d, x, y, a, s * 1.6, s, col, tuple(int(v * 0.55) for v in col), max(1, round(s * 0.06)))
    _strip(d, x, y, a, s * 0.7, s * 0.36, MASA)


def _worn(d, rng, n=9, col=(150, 96, 40)):
    """Rust runs down from the top edge."""
    for _ in range(n):
        x, h, w = rng.uniform(0, N), rng.uniform(16, 70), rng.uniform(3, 9)
        d.polygon([(x - w, 0), (x + w, 0), (x + 1, h), (x - 1, h)], fill=col)


def ts_face(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=LIME)
        for q in range(24):
            a0, a1 = q * np.pi / 12, (q + 0.5) * np.pi / 12
            d.polygon([(256, 290), (256 + 520 * np.cos(a0), 290 + 520 * np.sin(a0)), (256 + 520 * np.cos(a1), 290 + 520 * np.sin(a1))], fill=(146, 196, 56))
        d.ellipse([30, 30, N - 30, N - 30], fill=CHILI, outline=MASA, width=12)
        taco(d, N / 2, N * 0.53, N * 0.315)
    picture(t, go)


def _taco_shell(half):
    """The lamp of the second letter has gone, and the last one is on its way down."""
    def draw_(t):
        big = Image.new("RGB", (5 * N, N), CHILI)
        d = ImageDraw.Draw(big)
        rng = np.random.default_rng(11)
        d.rectangle([22, 22, 5 * N - 22, N - 22], outline=CORN, width=14)
        for _ in range(26):
            x, h, w = rng.uniform(0, 5 * N), rng.uniform(30, 150), rng.uniform(4, 12)
            d.polygon([(x - w, 0), (x + w, 0), (x + 1, h), (x - 1, h)], fill=(120, 40, 16))
        word, f = "Taco Shell", _font(390)
        x = 2.5 * N - (f.getlength(word) + 26 * (len(word) - 1)) / 2
        for q, ch in enumerate(word):
            wide = round(f.getlength(ch) + 120)
            im = Image.new("L", (wide, N + 200), 0)
            ImageDraw.Draw(im).text((60, 100 + N * 0.76), ch, font=f, fill=255, anchor="ls", stroke_width=16)
            fat_ = Image.new("L", im.size, 0)
            ImageDraw.Draw(fat_).text((60, 100 + N * 0.76), ch, font=f, fill=255, anchor="ls", stroke_width=36)
            turn, down = (-13, 34) if q == 9 else (0, 0)
            im, fat_ = (v.rotate(turn, Image.BICUBIC, center=(60, 200)) for v in (im, fat_))
            col = (178, 120, 74) if q == 1 else (CORN if q < 4 else MASA)
            big.paste((66, 14, 8), (round(x) - 60, down - 100), fat_)
            big.paste(col, (round(x) - 60, down - 100), im)
            x += f.getlength(ch) + 26
        _strip(d, 4.70 * N, 0.24 * N, -38, 250, 62, TAPE)
        _strip(d, 0.16 * N, 0.90 * N, 6, 330, 60, TAPE)
        big = big.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(big, float) / 255
        t.m[:] = 0
    return draw_


ts_name_a, ts_name_b = _taco_shell(0), _taco_shell(1)


def _ts_menu(title, items, crossed=-1):
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=(64, 40, 28))
            d.rectangle([0, 0, N, 82], fill=LIME)
            fat(d, N / 2, 42, title, min(54, int(54 * 440 / _font(54).getlength(title))), MASA, edge=CHAR)
            for k, (name, price, art, w) in enumerate(items):
                x, y = 128 + k % 2 * 256, 178 + k // 2 * 212
                d.rectangle([x - 119, y - 84, x + 119, y + 118], fill=(MASA, (246, 226, 178))[(k + k // 2) % 2])
                art(d, x, y - 6, w)
                size = min(26, int(26 * 200 / _font(26).getlength(name)))
                fat(d, x, y + 70, name, size, CHAR)
                fat(d, x, y + 98, price, 26, CHILI)
                if k == crossed:                        # not today
                    _strip(d, x, y + 6, -12, 236, 48, (252, 250, 236), (150, 146, 130), 2)
                    d.text((x, y + 6), "all gone", font=_font(34), fill=(40, 50, 130), anchor="mm")
        picture(t, go)
    return draw_


ts_menu_a = _ts_menu("TACOS, SORT OF", [("CRACKED TACO", "$0.79", _plain_taco, 128), ("SOGGY TACO", "$0.89", _soft_taco, 128), ("TACO, DROPPED", "$1.09", _flat_taco, 122), ("TWO BAD ONES", "$1.50",
                    lambda d, x, y, w: (_plain_taco(d, x - 40, y - 8, w), _plain_taco(d, x + 42, y + 8, w)), 100)])
ts_menu_b = _ts_menu("WRAPPED STUFF", [("BEAN TUBE", "$0.99", _tube, 130), ("CHEESE ENVELOPE", "$1.79", _envelope, 124), ("LONGER TUBE", "$2.19", _tube, 172), ("REGRET, LARGE", "$2.99", _soft_taco, 160)], 1)
ts_menu_c = _ts_menu("BAD IDEAS", [("NACHO PROBLEM", "$1.99", _nachos, 124), ("MEAT, LOOSE", "$0.69", _meat_cup, 116), ("BOX OF SHAME", "$8.88", _party_box, 138), ("FLOOR CRUMBS", "$0.25", _crumbs, 116)])
ts_menu_d = _ts_menu("WET THINGS", [("BROWN SODA", "$0.99", lambda d, x, y, w: _ts_cup(d, x, y, w, (112, 62, 34)), 60), ("GREEN SODA", "$0.99", _ts_cup, 60), ("WARM WATER", "$0.49", lambda d, x, y, w: _ts_cup(d, x, y, w, (150, 196, 214)), 60),
                                    ("HOT SAUCE, CUP", "$0.10", lambda d, x, y, w: _ts_cup(d, x, y, w, CHILI), 60)], 2)


def ts_drive(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(64, 40, 28))
        d.rectangle([0, 0, N, 78], fill=LIME)
        fat(d, N / 2, 40, "MUMBLE HERE", 54, MASA, edge=CHAR)
        for c in range(3):
            x = 88 + c * 168
            d.rectangle([x - 79, 90, x + 79, N - 12], fill=MASA)
            for r, (art, w) in enumerate((((_plain_taco, 110), (_tube, 116)), ((_soft_taco, 110), (_nachos, 104)), ((_ts_cup, 50), (_envelope, 104)))[c]):
                art(d, x, 160 + r * 210, w)
                for q in range(4):
                    y = 224 + r * 210 + q * 16
                    d.rectangle([x - 66, y, x + 6 + rng.integers(0, 24), y + 7], fill=(110, 80, 60))
                    d.rectangle([x + 40, y, x + 66, y + 7], fill=CHILI)
        _strip(d, 256, 300, -16, 330, 74, (252, 250, 236), (150, 146, 130), 3)
        d.text((256, 300), "menu is a lie", font=_font(48), fill=(40, 50, 130), anchor="mm")
    picture(t, go)


def ts_thru(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=LIME)
        d.rectangle([14, 14, N - 14, N - 14], outline=MASA, width=10)
        fat(d, N / 2, 112, "DRIVE", 128, MASA, edge=CHAR)
        fat(d, N / 2, 246, "THRU", 128, CORN, edge=CHAR)
        d.polygon([(60, 392), (320, 380), (314, 334), (456, 408), (330, 496), (326, 446), (64, 456)], fill=MASA, outline=CHAR, width=6)
        d.ellipse([350, 180, 410, 240], fill=(60, 40, 30))      # somebody's bumper
        for a in range(9):
            d.line([(380, 210), (380 + 62 * np.cos(a * 0.7), 210 + 62 * np.sin(a * 0.7))], fill=(60, 40, 30), width=5)
        _worn(d, rng, 7, (96, 120, 30))
    picture(t, go)


def ts_board(t):
    """Letters to change. They have run out of some."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(248, 242, 222))
        for k, line in enumerate(("TAC0S 79c EACH", "2 F0R $1.60", "N0W HIRING. PLS", "WE PASSED! (D+)")):
            y = 66 + k * 128
            d.rectangle([0, y + 52, N, y + 58], fill=(200, 192, 172))
            size = min(88, int(88 * 460 / _font(88).getlength(line)))
            for q, ch in enumerate(line):
                x = N / 2 + _font(size).getlength(line[:q]) - _font(size).getlength(line) / 2
                odd = rng.random() < 0.16
                d.text((x, y + 44 + rng.uniform(-6, 6)), ch, font=_font(size), fill=CHILI if (k == 1) != odd else CHAR, anchor="ls")
        d.rectangle([396, 256, N, 384], fill=(226, 216, 190))   # a pane that yellowed differently
        fat(d, 452, 322, "PLS", 40, CHILI)
    picture(t, go)


def ts_kiosk(t):
    """The screen to order at. It has been touched too hard."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(40, 88, 196))
        d.text((44, 66), ":(", font=_font(120), fill=(250, 250, 250), anchor="lm")
        for k, line in enumerate(("YOUR TACO RAN INTO", "A PROBLEM AND NEEDS", "TO BE REHEATED.")):
            d.text((44, 178 + k * 46), line, font=_font(38), fill=(250, 250, 250), anchor="lm")
        d.text((44, 340), "34% complete", font=_font(34), fill=(200, 216, 250), anchor="lm")
        d.text((44, 392), "ERROR: SHELL_NOT_FOUND", font=_font(29), fill=(200, 216, 250), anchor="lm")
        taco(d, 440, 452, 42)
        for a in (0.2, 1.1, 1.9, 2.6, 3.7, 4.6, 5.6):
            x, y = 372, 96
            for q in range(5):
                x2, y2 = x + 56 * np.cos(a + rng.uniform(-0.5, 0.5)), y + 56 * np.sin(a + rng.uniform(-0.5, 0.5))
                d.line([(x, y), (x2, y2)], fill=(226, 236, 250), width=4 if q < 2 else 2)
                x, y = x2, y2
    picture(t, go)


ts_poster_a = _poster(LIME, "99% TACO", lambda d: taco(d, 256, 276, 140, False), "DON'T ASK")
ts_poster_b = _poster(CHILI, "CRUNCH!", lambda d: taco(d, 256, 270, 132), "THAT WAS A TOOTH")
ts_poster_c = _poster((222, 150, 40), "SAUCE", lambda d: (_packet(d, 180, 290, -24, 120, CHILI), _packet(d, 330, 270, 18, 120, LIME)), "HIDES THE TASTE")


def ts_fountain(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(166, 164, 156))
        d.rectangle([0, 0, N, 150], fill=LIME)
        fat(d, N / 2, 76, "REFILLS: NO", 66, MASA, edge=CHAR)
        d.rectangle([14, 330, N - 14, 452], fill=(30, 26, 24))
        names = ("BROWN", "GREEN", "DIET?", "LIME", "ORANGE", "STEAM", "WATER", "OUT")
        cols = ((112, 62, 34), (92, 150, 40), (90, 90, 90), (150, 190, 60), (230, 130, 30), (170, 176, 180), (110, 160, 200), (70, 60, 56))
        for q in range(8):
            x = 40 + q * 62
            d.rectangle([x - 27, 178, x + 27, 284], fill=cols[q], outline=MASA, width=3)
            size = min(20, int(20 * 46 / _font(20).getlength(names[q])))
            d.text((x, 230), names[q], font=_font(size), fill=(255, 255, 250), anchor="mm")
            d.rectangle([x - 7, 290, x + 7, 340], fill=(40, 40, 42))
            if q not in (2, 5):                             # two have come off
                d.polygon([(x - 12, 340), (x + 12, 340), (x + 8, 390), (x - 8, 390)], fill=(214, 210, 196))
        for q in (2, 7):
            x = 40 + q * 62
            _strip(d, x, 232, 60, 150, 26, TAPE)
            _strip(d, x, 232, -60, 150, 26, TAPE)
        d.rectangle([14, 452, N - 14, 500], fill=(110, 104, 92))
        for q in range(12):
            x, y = rng.uniform(30, 480), rng.uniform(456, 492)
            d.ellipse([x - 20, y - 7, x + 20, y + 7], fill=((112, 62, 34), (92, 130, 40), (150, 90, 30))[q % 3])
    picture(t, go)


def ts_till(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(30, 40, 24))
        for r in range(6):
            for c in range(4):
                col = (LIME, CORN, CHILI, (226, 216, 190), (120, 84, 60))[int(rng.integers(5))]
                d.rectangle([10 + c * 82, 60 + r * 74, 84 + c * 82, 126 + r * 74], fill=col if (r * 4 + c) % 7 else (54, 60, 50))
        d.rectangle([346, 60, 500, 420], fill=(236, 240, 220))
        for q in range(8):
            d.rectangle([358, 78 + q * 36, 420 + int(rng.integers(0, 40)), 88 + q * 36], fill=(70, 80, 60))
            d.rectangle([466, 78 + q * 36, 490, 88 + q * 36], fill=(70, 80, 60))
        d.rectangle([346, 432, 500, 500], fill=CHILI)
        d.text((423, 466), "VOID", font=_font(48), fill=(255, 255, 255), anchor="mm")
        d.text((20, 30), "Taco Shell", font=_font(36), fill=CORN, anchor="lm")
    picture(t, go)


def ts_tray(t):
    """What is left of lunch on its paper."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(96, 60, 38))
        d.rectangle([24, 26, N - 24, N - 26], fill=MASA)
        for q in range(7):
            for r in range(6):
                taco(d, 66 + q * 64 + 20 * (r % 2), 74 + r * 74, 19, False)
        for x, y, a in ((150, 190, 74), (370, 330, 90), (240, 400, 50)):        # grease
            d.ellipse([x - a, y - a * 0.8, x + a, y + a * 0.8], fill=(236, 204, 140))
        fat(d, 262, 78, "FOOD-LIKE!", 58, LIME, edge=CHAR)
        taco(d, 170, 240, 88, False)
        _tube(d, 352, 356, 200)
        for q in range(60):
            x, y, s = rng.uniform(60, 450), rng.uniform(140, 460), rng.uniform(4, 11)
            d.polygon([(x - s, y), (x, y - s), (x + s, y + s * 0.6)], fill=(SHELL, TOAST, LETTUCE, MEAT)[q % 4])
        for x, y, a, c in ((400, 170, 20, CHILI), (346, 216, -34, LIME), (110, 400, 60, (222, 120, 30))):
            _packet(d, x, y, a, 44, c)
    picture(t, go)


def ts_thanks(t):
    """The flap of a waste bin."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(112, 156, 40))
        fat(d, N / 2, 82, "THANKS FOR", 72, MASA, edge=CHAR)
        fat(d, N / 2, 166, "RISKING IT", 78, CORN, edge=CHAR)
        taco(d, N / 2, 346, 118)
        for q in range(5):
            x, h = 60 + q * 104 + rng.uniform(-20, 20), rng.uniform(50, 150)
            d.polygon([(x - 10, N), (x - 4, N - h), (x + 6, N - h), (x + 12, N)], fill=(120, 60, 24))
    picture(t, go)


def ts_mural(t):
    """The wall of the dining room: tacos roam the desert at sunset. Painted by a nephew. Repeats sideways."""
    def go(d, rng):
        for y in range(N):
            k = min(1.0, y / 330)
            d.line([(0, y), (N, y)], fill=(int(120 + 130 * k), int(60 + 110 * k), int(90 - 30 * k)))
        d.ellipse([176, 150, 336, 310], fill=(255, 224, 120))
        for x, w, h in ((40, 150, 110), (250, 190, 70), (430, 130, 130)):
            for s in (-N, 0, N):
                d.polygon([(x + s - w * 0.6, 340), (x + s - w * 0.36, 340 - h), (x + s + w * 0.36, 340 - h), (x + s + w * 0.6, 340)], fill=(160, 64, 40))
        d.rectangle([0, 330, N, N], fill=(224, 160, 84))
        for x, y, h in ((86, 430, 170), (300, 400, 120), (470, 440, 190)):
            for a, b, c, e in ((-0.09, -1.0, 0.09, 0.0), (-0.34, -0.72, -0.20, -0.36), (-0.30, -0.44, 0.0, -0.32), (0.20, -0.84, 0.34, -0.48), (0.0, -0.58, 0.30, -0.46)):
                d.rounded_rectangle([x + a * h, y + b * h, x + c * h, y + e * h], h * 0.06, fill=(70, 120, 50))
        for x, y, r in ((190, 440, 56), (390, 470, 40), (20, 480, 34)):
            for s in (0, N):
                d.line([(x + s - r * 0.4, y + r * 0.6), (x + s - r * 0.5, y + r * 1.15)], fill=CHAR, width=7)
                d.line([(x + s + r * 0.4, y + r * 0.6), (x + s + r * 0.6, y + r * 1.1)], fill=CHAR, width=7)
                taco(d, x + s, y, r)
        for x, y, w in ((110, 60, 80), (380, 30, 60)):       # the roof leaks
            for q in range(3):
                d.ellipse([x - w + q * 12, y - w * 0.4 + q * 6, x + w - q * 12, y + w * 0.4 - q * 6], outline=(140, 84, 50), width=5)
    picture(t, go)


def ts_cups(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(58, 44, 34))
        x = 4
        while x < N - 20:
            w = int(rng.integers(44, 70))
            col = (LIME, MASA, CORN, CHILI)[int(rng.integers(4))]
            step_ = int(rng.integers(9, 20))
            for y in range(int(rng.integers(10, 260)), N, step_):
                o = rng.uniform(-4, 4)
                d.rectangle([x + o, y, x + w + o, y + step_ + 14], fill=col, outline=tuple(int(v * 0.6) for v in col), width=2)
            x += w + 5
    picture(t, go)


def ts_boxes(t):
    cardboard(t)
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    fat(d, N / 2, 140, "TACO MEAT*", 78, 255)
    d.text((N / 2, 226), "40 LB   GRADE D-ISH", font=_font(42), fill=255, anchor="mm")
    d.rectangle([50, 262, N - 50, 270], fill=255)
    d.text((N / 2, 316), "KEEP COLD, IDEALLY", font=_font(42), fill=255, anchor="mm")
    d.text((N / 2, 384), "* contains taco", font=_font(30), fill=255, anchor="mm")
    t.paint(np.asarray(im, float) / 255 * 0.85, (0.46, 0.12, 0.05))
    t.paint((np.abs(Y - 0.06) < 0.055).astype(float) * 0.9, (0.70, 0.58, 0.40), 0.3)
    t.paint(step(0.16, 0.10, np.hypot(X - 0.80, (Y - 0.14) * 1.3)) * 0.45, (0.42, 0.24, 0.12), 0.3)         # it leaked
    t.c = np.clip(t.c * 2 * (t.m[..., None] * np.array((0.78, 0.64, 0.46)) + (1 - t.m[..., None]) * 0.5), 0, 1)         # (layers of the second page take no tint)
    t.m[:] = 0


def _crumble(d, rng, n, x0, x1, y0, y1, big=13):
    """Ground something."""
    for _ in range(n):
        x, y, s = rng.uniform(x0, x1), rng.uniform(y0, y1), rng.uniform(big * 0.4, big)
        c = np.array(((112, 64, 36), (136, 82, 48), (92, 50, 28), (156, 98, 60))[int(rng.integers(4))]) + rng.uniform(-8, 8)
        d.ellipse([x - s, y - s * 0.7, x + s, y + s * 0.7], fill=tuple(int(v) for v in c), outline=tuple(int(v * 0.6) for v in c), width=2)


def ts_grill(t):
    """The griddle: a drift of meat, or something that has met meat."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(58, 52, 48))
        for _ in range(70):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(10, 56)
            d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=tuple(int(v) for v in np.array((52, 44, 38)) + rng.uniform(-10, 12)))
        for cx, cy, r, n in ((150, 190, 118, 420), (370, 300, 124, 460), (160, 410, 70, 160)):
            for _ in range(n):
                a, e = rng.uniform(0, 2 * np.pi), r * np.sqrt(rng.random())
                _crumble(d, rng, 1, cx + e * np.cos(a), cx + e * np.cos(a) + 1, cy + e * np.sin(a) * 0.8, cy + e * np.sin(a) * 0.8 + 1)
        for q in range(3):                              # tortillas, warming
            d.ellipse([330 + q * 26, 60 + q * 14, 430 + q * 26, 150 + q * 14], fill=(240, 220, 176), outline=(180, 140, 90), width=3)
        d.rectangle([0, 0, N, 12], fill=(140, 136, 128))
    picture(t, go)


def ts_tacos(t):
    """The heated shelves: tacos in their papers since this morning. A morning."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(46, 28, 18))
        for r in range(4):
            y1 = 122 + r * 128
            d.rectangle([0, y1 - 118, N, y1], fill=(110, 62, 30))
            d.rectangle([0, y1 - 118, N, y1 - 108], fill=(255, 170, 80))
            for q in range(5):
                if rng.random() < 0.20:
                    continue
                x = q * N / 5 + 51
                if (q + r) % 3 == 0:
                    taco(d, x, y1 - 34, 38, False)
                    continue
                col = (LIME, MASA, CORN, CHILI)[r]
                d.polygon([(x - 44, y1 - 4), (x - 36, y1 - 58), (x, y1 - 76), (x + 36, y1 - 58), (x + 44, y1 - 4)], fill=col, outline=CHAR, width=3)
                d.line([(x - 30, y1 - 52), (x + 6, y1 - 20)], fill=tuple(int(v * 0.7) for v in col), width=3)
                taco(d, x, y1 - 32, 15)
            d.rectangle([0, y1, N, y1 + 10], fill=(150, 146, 138))
    picture(t, go)


def ts_shells(t):
    """Empty shells, nested in rows as they come. Every row has a casualty."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(104, 62, 28))
        for r in range(4):
            y = 116 + r * 128
            for q in range(22):
                x = 4 + q * 24
                k = rng.uniform(0.92, 1.04)
                if rng.random() < 0.08:
                    d.polygon([(x - 14, y), (x + 4, y - 40), (x + 18, y - 22), (x + 22, y)], fill=TOAST, outline=(140, 84, 30), width=2)
                    continue
                d.chord([x - 30, y - 100 * k, x + 34, y + 96 * k], 180, 360, fill=tuple(int(v * rng.uniform(0.90, 1.03)) for v in (240, 184, 84)), outline=(170, 104, 36), width=3)
            d.rectangle([0, y - 3, N, y + 12], fill=(150, 146, 138))
    picture(t, go)


def ts_meat(t):
    """Seasoned ground meat*, wall to wall."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(80, 42, 24))
        _crumble(d, rng, 2600, -10, N + 10, -10, N + 10, 15)
        for _ in range(40):
            x, y = rng.uniform(0, N), rng.uniform(0, N)
            d.ellipse([x - 12, y - 7, x + 12, y + 7], fill=(196, 110, 36))
    picture(t, go)


def ts_beans(t):
    """Beans, refried, re-refried."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(132, 84, 58))
        for _ in range(260):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(20, 70)
            c = tuple(int(v) for v in np.array((136, 88, 60)) + rng.uniform(-12, 14))
            d.arc([x - r, y - r * 0.6, x + r, y + r * 0.6], int(rng.uniform(0, 360)), int(rng.uniform(360, 560)), fill=c, width=int(rng.integers(6, 16)))
        for _ in range(120):
            x, y = rng.uniform(0, N), rng.uniform(0, N)
            d.ellipse([x - 13, y - 8, x + 13, y + 8], fill=(104, 58, 40), outline=(82, 44, 30), width=2)
    picture(t, go)


def ts_packets(t):
    """Sauce packets, a sea of them."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(90, 30, 18))
        cols = (CHILI, (222, 110, 30), LIME, (196, 40, 30), CORN)
        for _ in range(420):
            _packet(d, rng.uniform(-10, N + 10), rng.uniform(-10, N + 10), rng.uniform(0, 180), rng.uniform(38, 46), cols[int(rng.integers(5))])
    picture(t, go)


def ts_tile(t):
    """Painted wall tiles, 8 to the meter. The replacements are from another shop."""
    def go(d, rng):
        s = 64
        for r in range(8):
            for c in range(8):
                x, y, u = c * s, r * s, rng.random()
                if u < 0.07:
                    d.rectangle([x, y, x + s, y + s], fill=(190, 184, 170) if u < 0.045 else (128, 116, 102))       # beige, or gone
                else:
                    kind = (r + c) % 2
                    a, b = ((MASA, LIME), (CORN, CHILI))[kind]
                    d.rectangle([x, y, x + s, y + s], fill=a)
                    if kind:
                        for q in range(4):
                            d.pieslice([x + (q % 2) * s - 26, y + (q // 2) * s - 26, x + (q % 2) * s + 26, y + (q // 2) * s + 26], 0, 360, fill=b)
                        d.polygon([(x + 32, y + 18), (x + 46, y + 32), (x + 32, y + 46), (x + 18, y + 32)], fill=b)
                    else:
                        d.ellipse([x + 10, y + 10, x + 54, y + 54], fill=b)
                        d.ellipse([x + 20, y + 20, x + 44, y + 44], fill=a)
                        d.ellipse([x + 27, y + 27, x + 37, y + 37], fill=CHILI)
                    if u > 0.93:
                        d.line([(x + 6, y + 10), (x + 30, y + 30), (x + 26, y + 58)], fill=(90, 70, 54), width=3)
                d.rectangle([x, y, x + s, y + s], outline=(120, 100, 80), width=3)
    picture(t, go)


def ts_serape(t):
    """Stripes for awnings and seats. They have seen sun, and other things."""
    def go(d, rng):
        cols = [CHILI, CORN, MASA, LIME, (214, 104, 34), MASA, (92, 128, 40), CHILI, (246, 214, 130), (120, 70, 40)]
        widths = [70, 30, 14, 64, 36, 12, 48, 24, 40, 174]
        x = 0
        for c, w in zip(cols, widths):
            c = tuple(int(v * 0.86 + 30) for v in c)
            d.rectangle([x, 0, x + w, N], fill=c)
            x += w
        x = 338                                         # the last band, finer
        for q in range(9):
            d.rectangle([x + q * 20, 0, x + q * 20 + 9, N], fill=((206, 80, 40), (240, 220, 170), (120, 150, 60))[q % 3])
    picture(t, go)
    grime(t, 0.12, 0.6)
    t.m[:] = 0


def ts_patch(t):
    """Corrugated iron: sheets from three roofs, screwed over each other."""
    def go(d, rng):
        for (x0, x1, y0, y1), c in (((0, 200, 0, 300), (150, 156, 156)), ((200, 512, 0, 230), (132, 158, 76)), ((0, 260, 300, 512), (196, 132, 62)), ((260, 512, 230, 512), (146, 92, 60)), ((130, 330, 180, 360), (172, 176, 172))):
            for x in range(x0, x1, 4):
                k = 0.86 + 0.16 * np.sin(x * 2 * np.pi / 32)
                d.rectangle([x, y0, x + 3, y1], fill=tuple(int(v * k) for v in c))
            for q in range(5):                          # rust from the screws
                x, y = rng.uniform(x0 + 8, x1 - 8), y0 + 12
                h = rng.uniform(20, 90)
                d.polygon([(x - 5, y), (x + 5, y), (x + 1, min(y + h, y1)), (x - 1, min(y + h, y1))], fill=(142, 78, 42))
                d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(80, 74, 68))
            d.line([(x0, y1), (x1, y1)], fill=(74, 62, 54), width=4)
            d.line([(x1 - 2, y0), (x1 - 2, y1)], fill=(84, 72, 62), width=3)
    picture(t, go)


def ts_grade(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(70, 46, 30))
        d.rectangle([22, 22, N - 22, N - 22], fill=(250, 246, 230))
        d.rectangle([38, 38, N - 38, N - 38], outline=(40, 70, 130), width=6)
        fat(d, N / 2, 82, "HEALTH INSPECTION", 40, (40, 70, 130))
        fat(d, N / 2 - 16, 262, "D+", 236, CHILI)
        _strip(d, 340, 372, -14, 250, 74, (250, 246, 230), (40, 130, 60), 7)
        fat(d, 340, 372, "PASSED?", 52, (40, 130, 60))
        for q in range(3):
            d.rectangle([64, 400 + q * 22, 200 + q * 14, 407 + q * 22], fill=(120, 116, 104))
        d.ellipse([70, 120, 150, 190], outline=(200, 150, 90), width=7)         # a cup stood here
    picture(t, go)


def ts_notes(t):
    """Notes from the management, four to a sheet: out of order, cash only, days since the incident, stop licking it."""
    im = Image.new("RGB", (2 * N, 2 * N))
    d = ImageDraw.Draw(im)
    ink = (34, 42, 120)
    for k, (ground, col, lines_) in enumerate((((252, 250, 238), (190, 30, 24), (("OUT OF", 118), ("ORDER", 128), ("since 2009", 58))), ((255, 236, 120), ink, (("CASH", 150), ("ONLY", 150), ("exact change", 60))),
                                               ((LIME), CHAR, (("0", 250), ("DAYS SINCE", 72), ("THE INCIDENT", 68))), ((252, 250, 238), ink, (("PLEASE", 112), ("DON'T LICK", 80), ("THE COUNTER", 72))))):
        x, y = k % 2 * N, k // 2 * N
        d.rectangle([x, y, x + N, y + N], fill=ground)
        high = sum(s for _, s in lines_) + 26 * (len(lines_) - 1)
        yy = y + (N - high) / 2
        for word, s in lines_:
            fat(d, x + N / 2, yy + s / 2, word, int(min(s, s * 440 / _font(s).getlength(word))), col)
            yy += s + 26
        _strip(d, x + 40, y + 34, -40, 150, 44, TAPE)
        _strip(d, x + N - 40, y + 34, 40, 150, 44, TAPE)
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    t.m[:] = 0


def ts_cans(t):
    """Tins of beans and barrels of cheese, a shelf of them. Repeats sideways."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(50, 38, 30))
        for q in range(4):
            x = q * 128
            col, word, low = ((LIME, "BEANS", "refried x3"), (CORN, "CHEEZ", "pumpable"), (CHILI, "SAUCE", "hot, legally"), (MASA, "BEANS?", "no label"))[q]
            d.rectangle([x + 6, 60, x + 122, N], fill=(170, 172, 172))
            d.rectangle([x + 6, 110, x + 122, N - 40], fill=col)
            d.ellipse([x + 6, 36, x + 122, 84], fill=(200, 202, 202), outline=(120, 120, 120), width=4)
            ink = MASA if q in (0, 2) else CHILI
            fat(d, x + 64, 190, word, int(min(40, 40 * 100 / _font(40).getlength(word))), ink)
            d.text((x + 64, 240), low, font=_font(int(min(24, 24 * 104 / _font(24).getlength(low)))), fill=ink, anchor="mm")
            taco(d, x + 64, 350, 40)
            d.polygon([(x + 90, 420), (x + 122, 400), (x + 122, 470)], fill=(140, 142, 142))        # a dent
    picture(t, go)


# ------------------------------------------------------------------ Burger Queen

ROYAL, GILT, ROUGE, SATIN, NIGHT = (92, 28, 112), (240, 190, 76), (206, 20, 52), (255, 240, 226), (40, 14, 46)
BLUSH, WINE, LOCKS, TAN = (244, 164, 184), (122, 16, 48), (126, 36, 24), (232, 176, 134)


def _script(size):
    """Lobster, for a lady who signs everything."""
    return ImageFont.truetype(str(Path(__file__).parent / "fonts/Lobster-Regular.ttf"), size)


def swash(d, x, y, text, px, fill, edge=None, wide=460, anchor="mm"):
    """Lobster, no wider than it may be."""
    px = min(px, int(px * wide / _script(px).getlength(text)))
    f = _script(px)
    if edge:
        d.text((x, y), text, font=f, fill=edge, anchor=anchor, stroke_width=max(2, round(px * 0.08)), stroke_fill=edge)
    d.text((x, y), text, font=f, fill=fill, anchor=anchor)


def crown(d, cx, cy, w, line=NIGHT, gem=ROUGE):
    """A crown w wide, its lower edge at cy."""
    h, e = w * 0.62, max(1, round(w * 0.030))
    pts = [(-0.50, 0.0), (-0.60, -0.62), (-0.34, -0.36), (-0.27, -0.86), (-0.09, -0.42), (0.0, -1.0), (0.09, -0.42), (0.27, -0.86), (0.34, -0.36), (0.60, -0.62), (0.50, 0.0)]
    d.polygon([(cx + w * x, cy + h * y) for x, y in pts], fill=GILT, outline=line, width=e)
    d.polygon([(cx + w * x * 0.92, cy + h * (y * 0.86 - 0.04)) for x, y in ((-0.50, 0.0), (-0.56, -0.56), (-0.33, -0.30), (-0.27, -0.70), (-0.20, 0.0))], fill=(255, 222, 130))
    d.rectangle([cx - w * 0.51, cy - h * 0.24, cx + w * 0.51, cy], fill=(214, 150, 44), outline=line, width=e)
    for x, y in ((-0.60, -0.66), (-0.27, -0.90), (0.0, -1.05), (0.27, -0.90), (0.60, -0.66)):
        s = w * 0.055
        d.ellipse([cx + w * x - s, cy + h * y - s, cx + w * x + s, cy + h * y + s], fill=SATIN, outline=line, width=max(1, e // 2))
    for q, x in enumerate((-0.36, -0.18, 0.0, 0.18, 0.36)):
        s = w * (0.050 if q % 2 else 0.068)
        d.ellipse([cx + w * x - s, cy - h * 0.12 - s, cx + w * x + s, cy - h * 0.12 + s], fill=(92, 40, 160) if q % 2 else gem, outline=line, width=max(1, e // 2))


def lips(d, cx, cy, w, col=ROUGE, part=0.0, line=None, full=1.0, smile=0.0):
    """A mouth w wide. part: how far open. full: how thick. smile: how far its corners go up, one more than the other."""
    t = np.linspace(-1, 1, 33)
    up = smile * t ** 2 * (1 + 0.35 * t)
    top = -0.24 * (1 - np.abs(t) ** 1.7) + 0.085 * np.exp(-(t / 0.13) ** 2) - 0.05 * np.exp(-((np.abs(t) - 0.26) / 0.16) ** 2)
    low = 0.34 * (1 - np.abs(t) ** 2.1) ** 0.9 * full
    top = top * full
    mid = 0.035 * np.cos(t * np.pi * 1.5) * (1 - t ** 2)
    top, low, mid = top - up, low - up, mid - up
    x = cx + w * 0.5 * t
    for a, b, c in ((top, mid - part * 0.5 * (1 - t ** 2), col), (mid + part * 0.5 * (1 - t ** 2), low + part * (1 - t ** 2), tuple(min(255, int(v * 1.12 + 10)) for v in col))):
        d.polygon([*zip(x, cy + w * 0.5 * a), *zip(x[::-1], cy + w * 0.5 * b[::-1])], fill=c, outline=line)
    if part:
        d.polygon([*zip(x, cy + w * 0.5 * (mid - part * 0.5 * (1 - t ** 2))), *zip(x[::-1], cy + w * 0.5 * (mid + part * 0.5 * (1 - t ** 2))[::-1])], fill=(70, 8, 24))
        d.polygon([*zip(x[6:27], cy + w * 0.5 * (mid - part * 0.5 * (1 - t ** 2))[6:27]), *zip(x[6:27][::-1], cy + w * 0.5 * (mid - part * 0.18 * (1 - t ** 2))[6:27][::-1])], fill=SATIN)
    d.ellipse([cx - w * 0.16, cy + w * (0.075 + part * 0.32), cx + w * 0.04, cy + w * (0.105 + part * 0.32)], fill=(255, 190, 200))


def _ermine(d, box_, n, s, rng=None):
    """Tails of black on white fur, staggered."""
    x0, y0, x1, y1 = box_
    for q in range(n):
        for r in range(max(1, int((y1 - y0) / (s * 4)))):
            x, y = x0 + (x1 - x0) * (q + 0.3 + 0.5 * (r % 2)) / n, y0 + s * (1.0 + 4 * r)
            d.polygon([(x - s * 0.5, y), (x + s * 0.5, y), (x + s * 0.22, y + s * 2.0), (x, y + s * 2.6), (x - s * 0.22, y + s * 2.0)], fill=(30, 22, 30))


def _smooth(p, n=6):
    """A soft curve through some points."""
    p = [np.array(q, float) for q in (p[0], *p, p[-1])]
    out = [(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)) for a, b, c, e in zip(p, p[1:], p[2:], p[3:]) for t in np.arange(n) / n]
    return [tuple(q) for q in (*out, p[-1])]


def _features(d, cx, cy, r, line=NIGHT, wink=True, shades=False):
    """What is painted on that face: rouge, lashes, lips."""
    w = max(1, round(r * 0.030))

    def at(x, y):
        return cx + r * x, cy + r * y

    def dot(x, y, a, b=None, **k):
        d.ellipse([*at(x - a, y - (b or a)), *at(x + a, y + (b or a))], **k)

    for s in (-1, 1):
        d.polygon([at(s * 0.26, 0.34), at(s * 0.60, 0.10), at(s * 0.60, 0.26), at(s * 0.40, 0.42)], fill=(228, 134, 108))
    # Eyes that have seen the menu.
    for s in (-1, 1):
        shut = wink and s > 0
        g = 1.22        # how big they are
        ex, ey = s * 0.31, -0.04
        d.line(_smooth([at(ex - s * 0.17, ey - 0.27), at(ex + s * 0.06, ey - (0.42 if s < 0 else 0.36)), at(ex + s * 0.29, ey - 0.26)]), fill=(84, 26, 18), width=max(2, round(r * 0.050)), joint="curve")
        if shades:
            continue
        up = _smooth([(-0.19, 0.03), (-0.10, -0.10), (0.02, -0.14), (0.13, -0.09), (0.21, -0.02)])
        if not shut:
            d.polygon([at(ex + s * x * 1.12 * g, ey + y * 1.75 * g) for x, y in up] + [at(ex + s * 0.24, ey), at(ex - s * 0.23, ey + 0.02)], fill=(170, 84, 170))
            d.polygon([at(ex + s * x * g, ey + y * g) for x, y in up] + _smooth([at(ex + s * 0.24, ey), at(ex + s * 0.12, ey + 0.11), at(ex - s * 0.08, ey + 0.13), at(ex - s * 0.22, ey + 0.05)]), fill=(255, 255, 250))
            dot(ex + 0.02, ey - 0.02, 0.115, fill=(66, 124, 70))
            dot(ex + 0.02, ey - 0.02, 0.060, fill=line)
            dot(ex + 0.055, ey - 0.065, 0.032, fill=(255, 255, 255))
            d.line([at(ex + s * x * g, ey + y * g) for x, y in up] + [at(ex + s * 0.40, ey - 0.17)], fill=line, width=max(2, round(r * 0.055)), joint="curve")
            tips = [((-0.02, -0.14), (-0.05, -0.27)), ((0.07, -0.12), (0.09, -0.28)), ((0.14, -0.08), (0.21, -0.23))]
        else:
            low = _smooth([(-0.19, -0.04), (-0.08, 0.04), (0.04, 0.05), (0.15, 0.00), (0.31, -0.15)])
            d.polygon([at(ex + s * x * g, ey + y * g) for x, y in low[:19]] + _smooth([at(ex + s * 0.20, ey - 0.16), at(ex, ey - 0.23), at(ex - s * 0.20, ey - 0.13)]), fill=(170, 84, 170))
            d.line([at(ex + s * x * g, ey + y * g) for x, y in low], fill=line, width=max(2, round(r * 0.055)), joint="curve")
            tips = [((0.05, 0.05), (0.13, 0.12)), ((0.12, 0.02), (0.23, 0.07)), ((0.18, -0.02), (0.31, 0.00))]
        for (x0, y0), (x1, y1) in tips:
            d.line([at(ex + s * x0 * g, ey + y0 * g), at(ex + s * x1 * g, ey + y1 * g)], fill=line, width=max(1, round(r * 0.034)))
    if shades:
        for s in (-1, 1):
            d.polygon([at(s * x, y) for x, y in ((0.05, -0.20), (0.62, -0.30), (0.60, 0.04), (0.40, 0.18), (0.16, 0.12))], fill=(26, 16, 28), outline=GILT, width=max(1, w * 2))
            d.line([at(s * 0.20 - 0.04, -0.10), at(s * 0.20 + 0.10, 0.04)], fill=(150, 130, 160), width=max(1, w * 2))
        d.line([at(-0.08, -0.17), at(0.08, -0.17)], fill=GILT, width=max(2, w * 2))
    d.line([at(0.06, 0.20), at(0.07, 0.27), at(-0.03, 0.29)], fill=(186, 122, 86), width=max(1, round(w * 1.4)), joint="curve")
    lips(d, *at(0.0, 0.56), r * 0.62, full=1.40, smile=0.30)
    dot(0.38, 0.40, 0.030, fill=(70, 30, 20))


def queen(d, cx, cy, r, line=NIGHT, wink=True, shades=False, bust=True, gown=ROYAL):
    """Her Majesty: lashes, lips and pearls, with her hair up in a bun. A sesame one."""
    w = max(1, round(r * 0.030))

    def at(x, y):
        return cx + r * x, cy + r * y

    def dot(x, y, a, b=None, **k):
        d.ellipse([*at(x - a, y - (b or a)), *at(x + a, y + (b or a))], **k)

    # Waves down over her shoulders.
    curls = [(e * x, y, a, b) for e in (-1, 1) for x, y, a, b in ((0.52, -0.72, 0.36, 0.36), (0.76, -0.38, 0.36, 0.44), (0.88, 0.08, 0.32, 0.42), (0.98, 0.50, 0.34, 0.38), (0.90, 0.92, 0.34, 0.36), (1.06, 1.24, 0.32, 0.30))]
    for x, y, a, b in curls:
        dot(x, y, a + 0.025, b + 0.025, fill=line)
    for x, y, a, b in curls:
        dot(x, y, a, b, fill=LOCKS)
    q = np.linspace(0, 1, 26)
    for s in (-1, 1):
        for k, c in enumerate(((182, 76, 44), (92, 22, 18), (206, 100, 58), (92, 22, 18), (182, 76, 44))):
            x = s * (0.62 + 0.105 * k + 0.24 * q + 0.10 * np.sin(q * 9.0 + 0.4))
            d.line([at(u, v) for u, v in zip(x, -0.72 + 0.10 * k + (2.0 - 0.10 * k) * q)], fill=c, width=max(1, round(r * 0.036)), joint="curve")
    if bust:
        # Neck, a gown up to the throat, fur.
        d.polygon([at(-0.24, 0.70), at(0.24, 0.70), at(0.28, 1.20), at(-0.28, 1.20)], fill=(204, 146, 106))
        d.polygon([at(-0.31, 1.04), at(0.31, 1.04), at(0.98, 1.40), at(1.25, 2.3), at(-1.25, 2.3), at(-0.98, 1.40)], fill=gown, outline=line, width=w)
        d.polygon([at(-0.31, 1.00), at(0.31, 1.00), at(0.34, 1.13), at(-0.34, 1.13)], fill=GILT, outline=line, width=w)
        for s in (-1, 1):
            for k in range(6):
                t = k / 5
                x, y = s * (0.46 + 0.72 * t), 1.20 + 0.92 * t ** 1.4
                dot(x, y, 0.25, fill=(250, 246, 240), outline=line, width=w)
            for k in range(7):
                t = k / 6
                dot(s * (0.46 + 0.72 * t), 1.20 + 0.92 * t ** 1.4, 0.215, fill=(250, 246, 240))
            for k in range(6):
                t = k / 5
                x, y = s * (0.46 + 0.72 * t + 0.07 * (k % 2)), 1.14 + 0.92 * t ** 1.4 + 0.12 * (k % 2)
                d.polygon([at(x - 0.035, y), at(x + 0.035, y), at(x + 0.01, y + 0.13), at(x - 0.01, y + 0.13)], fill=(30, 22, 30))
        for k in range(9):                              # pearls
            t = (k - 4) / 4
            dot(0.42 * t, 1.42 - 0.24 * t * t, 0.062, fill=(255, 252, 240), outline=line, width=max(1, w // 2))
        dot(0.0, 1.54, 0.10, 0.13, fill=ROUGE, outline=GILT, width=max(1, w))
    # The bun.
    d.chord([*at(-0.66, -1.80), *at(0.66, -0.52)], 180, 360, fill=BUN, outline=line, width=w)
    d.chord([*at(-0.50, -1.72), *at(0.20, -0.72)], 190, 300, fill=(238, 176, 98))
    for x, y in ((-0.40, -1.34), (-0.20, -1.56), (0.04, -1.46), (0.08, -1.70), (0.28, -1.58), (0.42, -1.34), (-0.12, -1.34), (0.22, -1.34)):
        d.polygon([at(x - 0.045, y + 0.02), at(x, y - 0.03), at(x + 0.045, y + 0.02), at(x, y + 0.045)], fill=(255, 238, 196))
    for k in range(9):
        dot(-0.64 + 0.16 * k, -1.14, 0.12, 0.09, fill=SALAD if k % 2 else (142, 196, 84), outline=line, width=max(1, w // 2))
    # Her face.
    a = np.linspace(0, 2 * np.pi, 49)
    sn, cs = np.sin(a), np.cos(a)
    d.polygon([at(0.70 * c * (1 - 0.40 * max(0, s) ** 2.0), 0.98 * s) for c, s in zip(cs, sn)], fill=TAN, outline=line, width=w)
    # Hair parted at one side.
    d.polygon([at(x, y) for x, y in ((-0.76, 0.02), (-0.80, -0.50), (-0.56, -0.98), (0.0, -1.14), (0.56, -0.98), (0.80, -0.50), (0.76, 0.02), (0.62, -0.34), (0.40, -0.62), (0.12, -0.74), (-0.10, -0.60), (-0.42, -0.42), (-0.62, -0.20))], fill=LOCKS, outline=line, width=w)
    d.line([at(0.12, -0.78), at(-0.20, -0.66), at(-0.50, -0.50), at(-0.68, -0.22)], fill=(182, 76, 44), width=w * 2, joint="curve")
    d.line([at(0.20, -0.80), at(0.48, -0.64), at(0.68, -0.36)], fill=(182, 76, 44), width=w * 2, joint="curve")
    _features(d, cx, cy, r, line, wink, shades)
    for s in (-1, 1):
        dot(s * 0.74, 0.36, 0.062, fill=GILT, outline=line, width=max(1, w // 2))
        d.polygon([at(s * 0.74, 0.42), at(s * 0.74 + 0.09, 0.62), at(s * 0.74, 0.74), at(s * 0.74 - 0.09, 0.62)], fill=ROUGE, outline=line)
    crown(d, cx, cy - r * 0.86, r * 0.92, line)


def bq_mask(t):
    """Her face, to be put on a head."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=TAN)
        _features(d, N / 2, N / 2, N / 2)
    picture(t, go)


def lady(d, cx, foot, h, gown=ROYAL, arm=1):
    """All of her, in a gown down to the floor and a cape. h: how tall."""
    def at(x, y):
        return cx + h * x * arm, foot - h * y
    d.polygon([at(-0.10, 0.70), at(0.12, 0.70), at(0.30, 0.0), at(-0.40, 0.0)], fill=WINE)
    d.line([at(-0.10, 0.70), at(-0.41, 0.005), at(0.30, 0.005)], fill=(250, 246, 240), width=max(3, round(h * 0.035)))
    d.polygon([at(x, y) for x, y in ((-0.085, 0.72), (0.085, 0.72), (0.075, 0.60), (0.050, 0.52), (0.085, 0.40), (0.13, 0.18), (0.22, 0.0), (-0.24, 0.0), (-0.13, 0.18), (-0.085, 0.40), (-0.050, 0.52), (-0.075, 0.60))], fill=gown, outline=NIGHT, width=max(1, round(h * 0.006)))
    d.line([at(-0.055, 0.525), at(0.055, 0.525)], fill=GILT, width=max(2, round(h * 0.018)))
    for k in range(4):
        d.line([at(-0.03 + 0.02 * k, 0.50), at(-0.14 + 0.09 * k, 0.01)], fill=tuple(int(v * 0.72) for v in gown), width=max(1, round(h * 0.007)))
    # One hand on her hip, the other with the scepter.
    d.line([at(-0.075, 0.70), at(-0.165, 0.60), at(-0.055, 0.52)], fill=SATIN, width=max(2, round(h * 0.032)), joint="curve")
    d.line([at(0.075, 0.70), at(0.15, 0.60), at(0.20, 0.72)], fill=SATIN, width=max(2, round(h * 0.032)), joint="curve")
    d.line([at(0.20, 0.42), at(0.20, 0.92)], fill=GILT, width=max(2, round(h * 0.014)))
    x, y = at(0.20, 0.95)
    burger(d, x, y - h * 0.02, h * 0.10, 1)
    queen(d, *at(0.0, 0.84), h * 0.074, bust=False)
    for k in range(5):
        x, y = at(-0.06 + 0.03 * k, 0.725)
        d.ellipse([x - h * 0.022, y - h * 0.022, x + h * 0.022, y + h * 0.022], fill=(250, 246, 240))


# What is on the menu.

def _majesty(d, cx, cy, w):
    burger(d, cx, cy + w * 0.10, w * 0.86, 2)
    crown(d, cx, cy - w * 0.30, w * 0.42)


def _tower_burger(d, cx, cy, w):
    burger(d, cx, cy + w * 0.06, w * 0.62, 4)
    crown(d, cx, cy - w * 0.45, w * 0.30)


def _page_burger(d, cx, cy, w):
    burger(d, cx, cy + w * 0.16, w * 0.38, 1, False)
    d.ellipse([cx - w * 0.5, cy + w * 0.26, cx + w * 0.5, cy + w * 0.40], fill=SATIN, outline=GILT, width=4)


def _bq_chicken(d, cx, cy, w):
    burger(d, cx, cy + w * 0.12, w * 0.80, 1, False)
    d.rounded_rectangle([cx - w * 0.48, cy + w * 0.06, cx + w * 0.48, cy + w * 0.20], w * 0.05, fill=(214, 146, 58), outline=(160, 98, 34), width=3)
    d.polygon([(cx - w * 0.1, cy - w * 0.12), (cx + w * 0.28, cy - w * 0.62), (cx + w * 0.36, cy - w * 0.50), (cx + w * 0.02, cy - w * 0.08)], fill=(190, 60, 120))      # a feather


def _ring(d, cx, cy, w, tilt=0.42):
    for k, c in enumerate(((160, 98, 34), (222, 158, 70), (240, 186, 96))):
        a = w * (0.50 - 0.035 * k)
        d.ellipse([cx - a, cy - a * tilt, cx + a, cy + a * tilt], outline=c, width=max(3, round(w * (0.16 - 0.045 * k))))


def _crown_rings(d, cx, cy, w):
    for x, y, s in ((-0.24, 0.22, 0.62), (0.26, 0.24, 0.60), (0.0, 0.06, 0.66), (-0.16, -0.12, 0.54), (0.16, -0.22, 0.48)):
        _ring(d, cx + w * x, cy + w * y, w * s)


def _bq_fries(d, cx, cy, w):
    for q in range(9):
        x = cx + (q - 4) * w * 0.10
        d.polygon([(x - w * 0.040, cy), (x + w * 0.040, cy), (x + w * 0.04 + (q - 4) * w * 0.03, cy - w * (0.62 + 0.13 * ((q * 5) % 3))), (x - w * 0.04 + (q - 4) * w * 0.03, cy - w * (0.62 + 0.13 * ((q * 5) % 3)))], fill=(250, 206, 90), outline=(214, 150, 50))
    d.polygon([(cx - w * 0.50, cy - w * 0.20), (cx + w * 0.50, cy - w * 0.20), (cx + w * 0.38, cy + w * 0.55), (cx - w * 0.38, cy + w * 0.55)], fill=ROYAL, outline=GILT, width=max(2, round(w * 0.03)))
    crown(d, cx, cy + w * 0.34, w * 0.44)


def _gold_nuggets(d, cx, cy, w):
    nuggets(d, cx, cy, w)
    for x, y in ((-0.34, -0.20), (0.34, -0.22), (0.0, -0.34)):
        for a in range(4):
            c, s = np.cos(a * np.pi / 4), np.sin(a * np.pi / 4)
            k = w * (0.10 if a % 2 == 0 else 0.05)
            d.line([(cx + w * x - k * c, cy + w * y - k * s), (cx + w * x + k * c, cy + w * y + k * s)], fill=GILT, width=4)


def _bq_cup(d, cx, cy, w, col=ROYAL):
    cup(d, cx, cy, w, col)
    d.polygon([(cx - w * 0.48, cy - w * 0.7), (cx + w * 0.48, cy - w * 0.7), (cx + w * 0.36, cy + w * 0.78), (cx - w * 0.36, cy + w * 0.78)], fill=col)
    crown(d, cx, cy + w * 0.14, w * 0.62)
    lips(d, cx, cy + w * 0.42, w * 0.36)


def _coupe(d, cx, cy, w, col=BLUSH):
    """A shake in a glass with a stem."""
    d.line([(cx, cy + w * 0.1), (cx, cy + w * 0.62)], fill=(214, 210, 220), width=max(4, round(w * 0.07)))
    d.ellipse([cx - w * 0.30, cy + w * 0.56, cx + w * 0.30, cy + w * 0.70], fill=(214, 210, 220))
    d.chord([cx - w * 0.52, cy - w * 0.66, cx + w * 0.52, cy + w * 0.28], 0, 180, fill=col, outline=(236, 232, 240), width=4)
    for k, a in enumerate((0.44, 0.32, 0.18)):
        d.ellipse([cx - w * a, cy - w * (0.44 + k * 0.17), cx + w * a, cy - w * (0.12 + k * 0.17)], fill=SATIN, outline=BLUSH, width=2)
    d.ellipse([cx - w * 0.09, cy - w * 0.92, cx + w * 0.09, cy - w * 0.74], fill=ROUGE)


def _lip_pie(d, cx, cy, w):
    lips(d, cx, cy, w, (206, 140, 66), 0.36, (150, 94, 40))
    lips(d, cx, cy + w * 0.02, w * 0.70, ROUGE, 0.10)


def _velvet(d, cx, cy, w):
    for k in range(3):
        y = cy + w * (0.30 - 0.20 * k)
        d.rectangle([cx - w * 0.40, y - w * 0.14, cx + w * 0.40, y], fill=(150, 20, 36))
        d.rectangle([cx - w * 0.40, y - w * 0.20, cx + w * 0.40, y - w * 0.14], fill=SATIN)
    d.ellipse([cx - w * 0.52, cy + w * 0.26, cx + w * 0.52, cy + w * 0.40], fill=(230, 224, 232), outline=GILT, width=4)
    crown(d, cx, cy - w * 0.28, w * 0.30)


def _teacup(d, cx, cy, w):
    d.ellipse([cx + w * 0.30, cy - w * 0.20, cx + w * 0.60, cy + w * 0.14], outline=GILT, width=max(4, round(w * 0.07)))
    d.chord([cx - w * 0.44, cy - w * 0.60, cx + w * 0.44, cy + w * 0.36], 0, 180, fill=SATIN, outline=GILT, width=4)
    d.ellipse([cx - w * 0.44, cy - w * 0.20, cx + w * 0.44, cy - w * 0.02], fill=(150, 84, 30), outline=GILT, width=4)
    d.ellipse([cx - w * 0.62, cy + w * 0.30, cx + w * 0.70, cy + w * 0.52], fill=SATIN, outline=GILT, width=4)
    d.ellipse([cx - w * 0.70, cy + w * 0.36, cx - w * 0.16, cy + w * 0.56], fill=(150, 84, 30))          # it has been spilled


def _ice(d, cx, cy, w):
    _bq_cup(d, cx, cy, w, (120, 190, 226))


def bq_face(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ROYAL)
        for q in range(24):
            a0, a1 = q * np.pi / 12, (q + 0.5) * np.pi / 12
            d.polygon([(256, 256), (256 + 520 * np.cos(a0), 256 + 520 * np.sin(a0)), (256 + 520 * np.cos(a1), 256 + 520 * np.sin(a1))], fill=(112, 40, 134))
        d.ellipse([24, 24, N - 24, N - 24], fill=(236, 148, 172), outline=GILT, width=16)
        im = Image.new("RGBA", (N, N), 0)
        queen(ImageDraw.Draw(im), N / 2, N * 0.60, N * 0.205)
        m = Image.new("L", (N, N), 0)
        k = ImageDraw.Draw(m)
        k.ellipse([40, 40, N - 40, N - 40], fill=255)
        k.rectangle([60, 0, N - 60, N // 2], fill=255)
        d._image.paste(im, (0, 0), ImageChops.multiply(m, im.getchannel("A")))
        for q in range(28):                             # bulbs
            a = q * np.pi / 14
            if -2.3 < (a if a < np.pi else a - 2 * np.pi) < -0.84:
                continue
            x, y = 256 + 224 * np.cos(a), 256 + 224 * np.sin(a)
            d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(255, 250, 220))
    picture(t, go)


def _burger_queen(half):
    """Gold on velvet, a crown for the dot she thinks the Q deserves."""
    def draw_(t):
        big = Image.new("RGB", (5 * N, N), ROYAL)
        d = ImageDraw.Draw(big)
        for y in range(N):
            k = 1 - 0.5 * abs(y / N - 0.42)
            d.line([(0, y), (5 * N, y)], fill=tuple(int(v * k) for v in (104, 30, 126)))
        d.rounded_rectangle([20, 20, 5 * N - 20, N - 20], 70, outline=GILT, width=14)
        for x in range(70, 5 * N - 50, 78):
            for y in (27, N - 27):
                d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=(255, 250, 214))
        f = _script(436)
        a, b = f.getlength("Burger"), f.getlength("Queen")
        x = 2.5 * N - (a + b + 120) / 2
        for word, x0 in (("Burger", x), ("Queen", x + a + 120)):
            d.text((x0, N * 0.72), word, font=f, fill=NIGHT, anchor="ls", stroke_width=30, stroke_fill=NIGHT)
            d.text((x0, N * 0.72), word, font=f, fill=GILT if word == "Burger" else (255, 176, 196), anchor="ls", stroke_width=6, stroke_fill=GILT if word == "Burger" else (255, 176, 196))
        crown(d, x + a + 120 + f.getlength("Q") + f.getlength("u") * 0.45, N * 0.385, 136)
        big = big.crop((round(half * 2.5 * N), 0, round((half + 1) * 2.5 * N), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(big, float) / 255
        t.m[:] = 0
    return draw_


bq_name_a, bq_name_b = _burger_queen(0), _burger_queen(1)


def _bq_menu(title, items):
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=NIGHT)
            d.rectangle([0, 0, N, 82], fill=ROYAL)
            d.line([(0, 82), (N, 82)], fill=GILT, width=5)
            swash(d, N / 2, 42, title, 66, GILT, wide=450)
            for k, (name, price, art, w) in enumerate(items):
                x, y = 128 + k % 2 * 256, 178 + k // 2 * 212
                d.rounded_rectangle([x - 119, y - 84, x + 119, y + 118], 18, fill=(SATIN, (252, 222, 224))[(k + k // 2) % 2], outline=GILT, width=4)
                art(d, x, y - 8, w)
                fat(d, x, y + 70, name, min(26, int(26 * 200 / _font(26).getlength(name))), WINE)
                fat(d, x, y + 98, price, 26, ROYAL)
        picture(t, go)
    return draw_


bq_menu_a = _bq_menu("Royal Burgers", [("HER MAJESTY", "$5.99", _majesty, 128), ("THE BIG DIVA", "$7.49", _tower_burger, 140), ("PAGE BOY (TINY)", "$1.29", _page_burger, 130), ("CHICKEN IN HEELS", "$4.99", _bq_chicken, 122)])
bq_menu_b = _bq_menu("On the Side, Darling", [("CROWN RINGS", "$2.49", _crown_rings, 132), ("SLIM FRIES", "$1.99", _bq_fries, 92), ("24K NUGGETS", "$3.99", _gold_nuggets, 128), ("HOT LIPS PIE", "$1.79", _lip_pie, 150)])
bq_menu_c = _bq_menu("Sweet Talk", [("RED VELVET", "$2.99", _velvet, 118), ("KISS SHAKE", "$3.29", _coupe, 92), ("DARK & RICH SHAKE", "$3.29", lambda d, x, y, w: _coupe(d, x, y, w, (96, 50, 34)), 92), ("THE BILL (YOURS)", "$99.99",
                    lambda d, x, y, w: (d.rectangle([x - 44, y - 62, x + 44, y + 46], fill=(255, 255, 250), outline=(180, 170, 180), width=3), [d.rectangle([x - 34, y - 48 + q * 16, x + 10 + 6 * (q % 3), y - 42 + q * 16], fill=(120, 110, 130)) for q in range(5)],
                                        lips(d, x + 14, y + 28, 50)), 1)])
bq_menu_d = _bq_menu("Drinks Are on You", [("DIVA COLA", "$1.49", _bq_cup, 62), ("ICE QUEEN", "$1.49", _ice, 62), ("PINK FIZZ", "$1.99", lambda d, x, y, w: _bq_cup(d, x, y, w, (236, 120, 160)), 62), ("TEA, SPILLED", "$0.99", _teacup, 108)])


def bq_drive(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=NIGHT)
        d.rectangle([0, 0, N, 78], fill=ROYAL)
        swash(d, N / 2, 40, "Speak up, darling", 62, GILT)
        for c in range(3):
            x = 88 + c * 168
            d.rounded_rectangle([x - 79, 90, x + 79, N - 12], 14, fill=SATIN, outline=GILT, width=3)
            for r, (art, w) in enumerate((((_majesty, 104), (_crown_rings, 106)), ((_tower_burger, 116), (_coupe, 74)), ((_bq_fries, 74), (_bq_cup, 50)))[c]):
                art(d, x, 158 + r * 210, w)
                for q in range(4):
                    y = 226 + r * 210 + q * 16
                    d.rectangle([x - 66, y, x + 6 + rng.integers(0, 24), y + 7], fill=(110, 70, 110))
                    d.rectangle([x + 40, y, x + 66, y + 7], fill=ROUGE)
    picture(t, go)


def bq_thru(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ROYAL)
        d.rounded_rectangle([14, 14, N - 14, N - 14], 40, outline=GILT, width=10)
        swash(d, N / 2, 116, "Drive Thru,", 118, SATIN, NIGHT, 430)
        swash(d, N / 2, 232, "Darling", 128, BLUSH, NIGHT, 400)
        # A hand in a long glove shows the way.
        d.polygon([(40, 366), (270, 356), (276, 452), (40, 462)], fill=SATIN, outline=NIGHT, width=6)
        d.rectangle([40, 360, 78, 464], fill=GILT, outline=NIGHT, width=5)
        d.rounded_rectangle([250, 346, 360, 460], 34, fill=SATIN, outline=NIGHT, width=6)
        d.rounded_rectangle([330, 356, 476, 392], 18, fill=SATIN, outline=NIGHT, width=6)
        d.rectangle([306, 362, 346, 386], fill=SATIN)
        for q in range(2):
            d.arc([290, 392 + q * 24, 352, 426 + q * 24], -80, 80, fill=NIGHT, width=5)
        d.ellipse([352, 340, 384, 372], fill=ROUGE, outline=GILT, width=5)
    picture(t, go)


def bq_board(t):
    """Letters to change, on a lit marquee."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(252, 246, 232))
        for k, line in enumerate(("TONIGHT: HER", "2 MAJESTIES $9", "CURTSY AT TILL", "NO KINGS.")):
            y = 66 + k * 128
            d.rectangle([0, y + 52, N, y + 58], fill=(214, 200, 190))
            size = min(92, int(92 * 470 / _font(92).getlength(line)))
            for q, ch in enumerate(line):
                x = N / 2 + _font(size).getlength(line[:q]) - _font(size).getlength(line) / 2
                d.text((x, y + 44 + rng.uniform(-3, 3)), ch, font=_font(size), fill=ROUGE if k in (0, 3) else NIGHT, anchor="ls")
    picture(t, go)


def bq_kiosk(t):
    def go(d, rng):
        for y in range(N):
            k = y / N
            d.line([(0, y), (N, y)], fill=(int(120 - 60 * k), int(40 - 24 * k), int(140 - 60 * k)))
        swash(d, N / 2, 54, "Who dares to order?", 62, GILT, wide=450)
        queen(d, 256, 236, 78)
        d.rectangle([0, 392, N, N], fill=NIGHT)
        for k, (word, c) in enumerate((("I KNEEL", ROUGE), ("I BOW", GILT))):
            d.rounded_rectangle([24 + k * 240, 412, 248 + k * 240, 488], 24, fill=c, outline=SATIN, width=5)
            fat(d, 136 + k * 240, 450, word, 40, SATIN if k == 0 else NIGHT)
    picture(t, go)


def _bq_poster(ground, top, art, low):
    def draw_(t):
        def go(d, rng):
            d.rectangle([0, 0, N, N], fill=ground)
            for q in range(24):
                a0, a1 = q * np.pi / 12, (q + 0.5) * np.pi / 12
                d.polygon([(256, 280), (256 + 520 * np.cos(a0), 280 + 520 * np.sin(a0)), (256 + 520 * np.cos(a1), 280 + 520 * np.sin(a1))], fill=tuple(int(v * 0.88) for v in ground))
            art(d)
            swash(d, N / 2, 68, top, 104, SATIN, NIGHT, 440)
            swash(d, N / 2, 452, low, 78, GILT, NIGHT, 450)
            d.rectangle([10, 10, N - 11, N - 11], outline=GILT, width=8)
        picture(t, go)
    return draw_


bq_poster_a = _bq_poster((204, 96, 134), "I don't flip burgers", lambda d: queen(d, 256, 262, 78, shades=True), "They flip for me")
bq_poster_b = _bq_poster(WINE, "Rich. Hot. Layered.", lambda d: (burger(d, 256, 280, 230, 3), crown(d, 256, 178, 96)), "And so is the burger")
bq_poster_c = _bq_poster(ROYAL, "Kiss the cook?", lambda d: lips(d, 256, 256, 290, ROUGE, 0.30), "Ask the cook first")


def bq_glass(t):
    """A window of stained glass: a burger, adored."""
    def go(d, rng):
        lead = (30, 22, 34)
        cols = [(92, 40, 150), (146, 40, 120), (200, 60, 110), (60, 70, 170), (120, 50, 160)]
        for q in range(24):
            for r, (a, b) in enumerate(((0, 150), (150, 260), (260, 420))):
                a0, a1 = q * np.pi / 12, (q + 1) * np.pi / 12
                d.polygon([(256 + a * np.cos(a0), 270 + a * np.sin(a0)), (256 + b * np.cos(a0), 270 + b * np.sin(a0)), (256 + b * np.cos(a1), 270 + b * np.sin(a1)), (256 + a * np.cos(a1), 270 + a * np.sin(a1))],
                          fill=((255, 214, 110), (255, 170, 80))[q % 2] if r == 0 else cols[(q * 2 + r) % 5], outline=lead, width=5)
        burger(d, 256, 290, 220, 3)
        crown(d, 256, 190, 100, lead)
        d.rectangle([4, 4, N - 5, N - 5], outline=GILT, width=16)
        for x, y in ((56, 56), (N - 56, 56), (56, N - 56), (N - 56, N - 56)):
            d.ellipse([x - 34, y - 34, x + 34, y + 34], fill=ROUGE, outline=lead, width=6)
            d.ellipse([x - 16, y - 20, x + 2, y - 4], fill=(250, 130, 150))
    picture(t, go)


def bq_lipsticks(t):
    """The front of a machine that sells ketchup by the lipstick."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(70, 20, 60))
        for r in range(4):
            y = 118 + r * 128
            d.rectangle([0, y - 112, N, y], fill=(250, 206, 214) if r % 2 else (255, 226, 214))
            for q in range(8):
                x = 34 + q * 63
                c = ((200, 20, 40), (240, 180, 50), (120, 20, 40), (226, 90, 60), (90, 30, 110), (240, 120, 150), (90, 140, 50), (250, 236, 210))[(q + r * 3) % 8]
                d.polygon([(x - 11, y - 52), (x - 11, y - 74), (x + 11, y - 94), (x + 11, y - 52)], fill=c, outline=NIGHT, width=2)
                d.rectangle([x - 14, y - 56, x + 14, y - 40], fill=(255, 226, 140), outline=NIGHT, width=2)
                d.rectangle([x - 18, y - 42, x + 18, y - 4], fill=GILT, outline=NIGHT, width=2)
                d.rectangle([x - 12, y - 38, x - 6, y - 8], fill=(255, 234, 170))
            d.rectangle([0, y, N, y + 16], fill=NIGHT)
            for q in range(8):
                d.rectangle([22 + q * 63, y + 3, 46 + q * 63, y + 13], fill=SATIN)
    picture(t, go)


def bq_fountain(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(214, 170, 90))
        d.rectangle([0, 0, N, 150], fill=ROYAL)
        swash(d, N / 2, 76, "Refill my glass, love", 78, SATIN, NIGHT)
        d.rectangle([14, 330, N - 14, 452], fill=(40, 26, 40))
        names = ("DIVA", "FIZZ", "ICE", "ROSE", "GOLD", "TEA", "TEARS", "WATER")
        cols = ((92, 28, 60), (236, 120, 160), (120, 190, 226), (206, 60, 90), (240, 190, 76), (150, 84, 30), (110, 130, 200), (90, 160, 190))
        for q in range(8):
            x = 40 + q * 62
            d.rounded_rectangle([x - 27, 170, x + 27, 286], 24, fill=cols[q], outline=SATIN, width=3)
            fat(d, x, 236, names[q], min(20, int(20 * 44 / _font(20).getlength(names[q]))), SATIN)
            crown(d, x, 212, 28)
            d.rectangle([x - 7, 290, x + 7, 340], fill=GILT)
            d.polygon([(x - 12, 340), (x + 12, 340), (x + 8, 390), (x - 8, 390)], fill=(250, 220, 150))
        d.rectangle([14, 452, N - 14, 500], fill=(120, 92, 60))
        for q in range(24):
            d.line([(24 + q * 20, 456), (24 + q * 20, 496)], fill=(70, 50, 40), width=6)
    picture(t, go)


def bq_till(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(44, 18, 52))
        swash(d, 18, 32, "Burger Queen", 50, GILT, wide=300, anchor="lm")
        arts = [_majesty, _tower_burger, _crown_rings, _bq_fries, _coupe, _bq_cup, _lip_pie, _velvet, _teacup, _bq_chicken, _page_burger, _gold_nuggets]
        for q, art in enumerate(arts):
            x, y = 58 + q % 3 * 108, 118 + q // 3 * 104
            d.rounded_rectangle([x - 50, y - 48, x + 50, y + 48], 12, fill=(SATIN, (250, 214, 222), (240, 224, 250))[(q + q // 3) % 3])
            art(d, x, y, 70 if q not in (3, 4, 5) else 44)
        d.rectangle([346, 60, 500, 420], fill=(255, 250, 244))
        for q in range(8):
            d.rectangle([358, 78 + q * 36, 420 + int(rng.integers(0, 40)), 88 + q * 36], fill=(110, 80, 110))
            d.rectangle([466, 78 + q * 36, 490, 88 + q * 36], fill=(110, 80, 110))
        d.rounded_rectangle([346, 432, 500, 500], 12, fill=ROUGE)
        fat(d, 423, 466, "PAY HER", 32, SATIN)
    picture(t, go)


def _kiss(d, x, y, w, a=0, col=ROUGE):
    """The mark of a mouth on paper."""
    im = Image.new("RGBA", (int(w * 1.5), int(w * 1.5)), 0)
    k = ImageDraw.Draw(im)
    lips(k, w * 0.75, w * 0.72, w, col, 0.10)
    c = d._image
    im = im.rotate(a, Image.BICUBIC)
    c.paste(im, (int(x - w * 0.75), int(y - w * 0.75)), im)


def bq_tray(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=SATIN)
        for q in range(7):
            for r in range(6):
                crown(d, 44 + q * 74 + 34 * (r % 2), 130 + r * 78, 34, (222, 180, 140), (240, 170, 180))
        d.rectangle([0, 0, N, 84], fill=ROYAL)
        swash(d, N / 2, 42, "You're welcome", 74, GILT)
        for x, y, w, a in ((120, 200, 90, 20), (400, 180, 80, -24), (270, 330, 130, 8), (90, 420, 70, -14), (430, 430, 84, 30)):
            _kiss(d, x, y, w, a)
        d.rectangle([4, 4, N - 5, N - 5], outline=GILT, width=8)
    picture(t, go)


def bq_thanks(t):
    """The flap of a waste bin."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ROYAL)
        swash(d, N / 2, 84, "You are", 104, SATIN, NIGHT)
        swash(d, N / 2, 184, "dismissed", 122, GILT, NIGHT)
        queen(d, N / 2, 388, 76, bust=False)
        d.rounded_rectangle([12, 12, N - 12, N - 12], 30, outline=GILT, width=8)
    picture(t, go)


def _castle(d, x, y, h, col, roof):
    for a, w, k in ((-0.42, 0.22, 0.72), (0.42, 0.22, 0.80), (0.0, 0.34, 1.0)):
        d.rectangle([x + h * (a - w / 2), y - h * k * 0.62, x + h * (a + w / 2), y], fill=col)
        d.polygon([(x + h * (a - w * 0.62), y - h * k * 0.62), (x + h * (a + w * 0.62), y - h * k * 0.62), (x + h * a, y - h * k)], fill=roof)
        d.rounded_rectangle([x + h * (a - 0.03), y - h * k * 0.48, x + h * (a + 0.03), y - h * k * 0.34], h * 0.03, fill=(255, 220, 130))
    d.rectangle([x - h * 0.42, y - h * 0.28, x + h * 0.42, y], fill=tuple(int(v * 0.92) for v in col))


def bq_mural(t):
    """Her realm, by the court painter. Repeats sideways."""
    def go(d, rng):
        for y in range(N):
            k = min(1.0, y / 340)
            d.line([(0, y), (N, y)], fill=(int(96 + 150 * k), int(50 + 110 * k), int(130 + 40 * k)))
        for q in range(34):
            x, y = rng.uniform(0, N), rng.uniform(0, 190)
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 246, 220))
        for x, w, h in ((60, 300, 90), (300, 340, 70), (480, 300, 84)):
            for s in (-N, 0, N):
                d.ellipse([x + s - w / 2, 330 - h, x + s + w / 2, 330 + h], fill=(120, 70, 120))
        _castle(d, 122, 330, 190, (236, 214, 220), ROYAL)
        d.rectangle([0, 326, N, N], fill=(110, 140, 70))
        d.polygon([(330, N), (420, N), (150, 330), (120, 330)], fill=(206, 20, 52))
        for x in (0, N):                                # curtains hold the ends together
            for q in range(5):
                a = 40 - q * 9
                d.polygon([(x - a, 0), (x + a, 0), (x + a * 0.8, N), (x - a * 0.8, N)], fill=(WINE, (160, 26, 60))[q % 2])
        lady(d, 368, 486, 330)
        for x, w in ((110, 60), (196, 50), (262, 40)):     # the court, bowing
            d.line([(x - w * 0.2, 470), (x - w * 0.24, 494)], fill=NIGHT, width=6)
            d.line([(x + w * 0.2, 470), (x + w * 0.24, 494)], fill=NIGHT, width=6)
            burger(d, x, 446, w, 1)
        d.line([(0, 6), (N, 6)], fill=GILT, width=12)
        d.line([(0, N - 6), (N, N - 6)], fill=GILT, width=12)
    picture(t, go)


def bq_cups(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(50, 26, 50))
        x = 4
        while x < N - 20:
            w = int(rng.integers(46, 70))
            col = (ROYAL, SATIN, ROUGE, BLUSH)[int(rng.integers(4))]
            step_ = int(rng.integers(10, 18))
            for y in range(int(rng.integers(10, 220)), N, step_):
                d.rectangle([x, y, x + w, y + step_ + 14], fill=col, outline=GILT, width=3)
            x += w + 5
    picture(t, go)


def bq_boxes(t):
    """A hat box, or a box of patties that thinks it is one."""
    def go(d, rng):
        for q in range(8):
            d.rectangle([q * 64, 0, q * 64 + 32, N], fill=(250, 214, 222))
            d.rectangle([q * 64 + 32, 0, q * 64 + 64, N], fill=SATIN)
        d.rectangle([0, 0, N, 92], fill=ROYAL)
        d.rectangle([0, 84, N, 96], fill=GILT)
        d.ellipse([86, 130, 426, 420], fill=SATIN, outline=GILT, width=10)
        crown(d, 256, 232, 110)
        swash(d, 256, 282, "Royal Patties", 60, WINE, wide=290)
        d.text((256, 340), "DO NOT TOUCH", font=_font(30), fill=ROYAL, anchor="mm")
        d.text((256, 374), "HER 40 LB", font=_font(26), fill=ROYAL, anchor="mm")
        d.rectangle([236, 0, 276, 130], fill=ROUGE)          # a ribbon
        for s in (-1, 1):
            d.polygon([(256, 60), (256 + s * 96, 14), (256 + s * 96, 106)], fill=ROUGE, outline=WINE, width=5)
        d.ellipse([238, 42, 274, 78], fill=(230, 60, 90), outline=WINE, width=4)
    picture(t, go)


def bq_grill(t):
    """Bars over the fire, patties, and the mark of the house on every one."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(70, 22, 12))
        for _ in range(150):
            x, y, s = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(10, 46)
            d.polygon([(x - s * 0.4, y + s * 0.5), (x, y - s), (x + s * 0.4, y + s * 0.5)], fill=((255, 150, 40), (255, 200, 80), (230, 70, 24))[int(rng.integers(3))])
        for q in range(17):
            d.rectangle([0, 8 + q * 31, N, 20 + q * 31], fill=(52, 48, 50))
            d.rectangle([0, 8 + q * 31, N, 11 + q * 31], fill=(110, 104, 106))
        for r in range(3):
            for q in range(3):
                x, y = 90 + q * 166, 90 + r * 166
                d.ellipse([x - 70, y - 66, x + 70, y + 70], fill=(60, 32, 20))
                d.ellipse([x - 68, y - 68, x + 68, y + 64], fill=(124, 70, 42))
                for k in range(26):
                    a, e = rng.uniform(0, 6.3), 60 * np.sqrt(rng.random())
                    d.ellipse([x + e * np.cos(a) - 5, y + e * np.sin(a) - 4, x + e * np.cos(a) + 5, y + e * np.sin(a) + 4], fill=(104, 56, 34) if k % 2 else (142, 84, 52))
                crown(d, x, y + 22, 74, (50, 26, 16), (50, 26, 16))
    picture(t, go)


def bq_burgers(t):
    """The warm shelves: burgers in gold paper, dressed for dinner."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(50, 22, 40))
        for r in range(4):
            y1 = 122 + r * 128
            d.rectangle([0, y1 - 118, N, y1], fill=(130, 60, 40))
            d.rectangle([0, y1 - 118, N, y1 - 108], fill=(255, 190, 110))
            for q in range(5):
                if rng.random() < 0.10:
                    continue
                x = q * N / 5 + 51
                if (q + r) % 3 == 0:
                    burger(d, x, y1 - 36, 78, 1)
                    crown(d, x, y1 - 64, 34)
                    continue
                col = (GILT, ROYAL, BLUSH, ROUGE)[(q + r) % 4]
                d.rounded_rectangle([x - 42, y1 - 58, x + 42, y1 - 4], 22, fill=col, outline=NIGHT, width=3)
                d.polygon([(x - 18, y1 - 58), (x + 18, y1 - 58), (x + 28, y1 - 80), (x, y1 - 66), (x - 28, y1 - 80)], fill=col, outline=NIGHT, width=3)
                crown(d, x, y1 - 18, 40)
            d.rectangle([0, y1, N, y1 + 10], fill=GILT)
    picture(t, go)


def bq_ermine(t):
    """The fur kings wear. She had it first."""
    im = Image.new("RGB", (N, N), (246, 242, 236))
    d = ImageDraw.Draw(im)
    for r in range(4):
        for q in range(4):
            x, y = 64 + q * 128 + 64 * (r % 2), 22 + r * 128
            for s in (0, -N):
                d.polygon([(x + s - 12, y + 6), (x + s, y - 6), (x + s + 12, y + 6), (x + s + 9, y + 52), (x + s, y + 74), (x + s - 9, y + 52)], fill=(34, 26, 34))
    t.c = np.asarray(im, float) / 255
    t.m[:] = 0
    fur = t.noise(0.012, 0.8, 5.0)
    t.h += fur * 0.0007
    t.shade(fur * 0.025 + t.noise(0.10) * 0.03)


def bq_portraits(t):
    """Four frames' worth: herself, herself in shades, her lunch, and the ex."""
    im = Image.new("RGB", (2 * N, 2 * N))
    d = ImageDraw.Draw(im)
    for k, ground in enumerate(((124, 60, 84), (60, 90, 110), (70, 56, 44), (92, 92, 70))):
        x, y = k % 2 * N, k // 2 * N
        part = Image.new("RGB", (N, N), ground)
        p = ImageDraw.Draw(part)
        for q in range(10):
            a = 250 - q * 24
            p.ellipse([256 - a, 256 - a, 256 + a, 256 + a], fill=tuple(int(v * (1 + 0.05 * q)) for v in ground))
        if k < 2:
            queen(p, 256, 292, 124, wink=k == 0, shades=k == 1, gown=WINE if k == 0 else (30, 40, 70))
        elif k == 2:
            burger(p, 256, 300, 300, 3)
            crown(p, 256, 160, 130)
            p.rounded_rectangle([60, 420, 452, 470], 10, fill=WINE)
            swash(p, 256, 444, "Lunch, 1st of Her Name", 40, GILT, wide=370)
        else:
            # A burger with a moustache. They don't talk about him.
            burger(p, 256, 300, 290, 1)
            crown(p, 300, 176, 80)
            for s in (-1, 1):
                p.ellipse([256 + s * 60 - 14, 204, 256 + s * 60 + 14, 236], fill=NIGHT)
                p.chord([256 + (0 if s > 0 else -90), 236, 256 + (90 if s > 0 else 0), 292], 180, 360, fill=(70, 40, 24))
            p.line([(70, 90), (440, 430)], fill=ROUGE, width=30)
            p.line([(440, 90), (70, 430)], fill=ROUGE, width=30)
            swash(p, 256, 464, "The Ex", 74, ROUGE, SATIN)
        im.paste(part, (x, y))
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    t.m[:] = 0


def bq_mags(t):
    """What the court reads: four covers."""
    im = Image.new("RGB", (2 * N, 2 * N))
    d = ImageDraw.Draw(im)
    for k, (ground, name, low) in enumerate((((236, 120, 160), "VAGUE", "Is it a look or is it ketchup?"), (GILT, "Patty Fair", "Exclusive: who fried what"), ((120, 190, 226), "BUNS", "Hair special: 40 ways to toast"), (ROYAL, "Royal Tea", "Spilled again!"))):
        x, y = k % 2 * N, k // 2 * N
        part = Image.new("RGB", (N, N), ground)
        p = ImageDraw.Draw(part)
        if k == 0:
            queen(p, 256, 312, 104, shades=True)
        elif k == 1:
            _tower_burger(p, 256, 300, 330)
        elif k == 2:
            queen(p, 256, 340, 120)
        else:
            _teacup(p, 250, 290, 250)
        fat(p, 256, 62, name, min(110, int(110 * 420 / _font(110).getlength(name))), SATIN, edge=NIGHT)
        p.rectangle([0, 440, N, N], fill=NIGHT)
        p.text((256, 474), low, font=_font(min(34, int(34 * 470 / _font(34).getlength(low)))), fill=SATIN, anchor="mm")
        im.paste(part, (x, y))
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    t.m[:] = 0


def bq_gowns(t):
    """Her second best: gowns on a rail. Repeats sideways."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(34, 14, 34))
        cols = [WINE, ROYAL, (214, 60, 90), GILT, (30, 90, 90), SATIN, (60, 30, 90), BLUSH, (24, 24, 34), (180, 40, 120)]
        for q in range(16):
            x = q * 32 + 16
            c = cols[(q * 7) % 10]
            for s in (0, -N):
                d.polygon([(x + s - 12, 26), (x + s + 12, 26), (x + s + 14, 130), (x + s + 28, N), (x + s - 28, N), (x + s - 14, 130)], fill=c, outline=tuple(int(v * 0.5) for v in c), width=2)
                for k in range(3):
                    d.line([(x + s - 6 + 6 * k, 140), (x + s - 16 + 16 * k, N)], fill=tuple(int(v * 0.74) for v in c), width=3)
                d.line([(x + s - 13, 124), (x + s + 13, 124)], fill=GILT if c != GILT else WINE, width=8)
            if q % 3 == 0:
                for _ in range(60):                         # sequins
                    a, b = x + rng.uniform(-12, 12), rng.uniform(34, 480)
                    d.ellipse([a - 2, b - 2, a + 2, b + 2], fill=(255, 250, 230))
        d.rectangle([0, 6, N, 20], fill=GILT)
    picture(t, go)


def bq_rings(t):
    """Onion rings, heaped. She wears them, too."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(120, 66, 24))
        for _ in range(120):
            x, y, w = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(80, 130)
            for sx in (-N, 0, N):
                for sy in (-N, 0, N):
                    if -90 < x + sx < N + 90 and -90 < y + sy < N + 90:
                        _ring(d, x + sx, y + sy, w, rng.uniform(0.5, 0.95))
    picture(t, go)


def bq_kisses(t):
    """Paper she has signed. In her way."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(255, 236, 230))
        for q in range(16):
            x, y = 64 + q % 4 * 128 + 64 * (q // 4 % 2), 64 + q // 4 * 128
            c = (ROUGE, (226, 70, 110), WINE)[q % 3]
            a = int(rng.integers(-34, 35))
            for s in (0, -N):
                _kiss(d, x + s, y, 86, a, c)
    picture(t, go)


def bq_rules(t):
    """Four small signs from the palace."""
    im = Image.new("RGB", (2 * N, 2 * N))
    d = ImageDraw.Draw(im)
    for k, (ground, col, lines_) in enumerate(((ROYAL, GILT, (("Kneel here", 104), ("(wet floor)", 60))), (SATIN, WINE, (("Employee", 96), ("of the month:", 70), ("Her. Again.", 96))),
                                               (WINE, SATIN, (("No photos.", 100), ("All right,", 74), ("one.", 104))), (NIGHT, BLUSH, (("Fashionably", 88), ("late?", 104), ("So are the fries.", 66))))):
        x, y = k % 2 * N, k // 2 * N
        d.rectangle([x, y, x + N, y + N], fill=ground)
        d.rounded_rectangle([x + 22, y + 22, x + N - 22, y + N - 22], 44, outline=GILT if k != 1 else ROYAL, width=12)
        crown(d, x + 256, y + 130, 96)
        high = sum(s for _, s in lines_) + 14 * (len(lines_) - 1)
        yy = y + 166 + (300 - high) / 2
        for word, s in lines_:
            swash(d, x + N / 2, yy + s / 2, word, s, col, wide=410)
            yy += s + 14
    t.c = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    t.m[:] = 0


def bq_curtain(t):
    """Red velvet in folds. Repeats both ways."""
    fold = 0.5 + 0.5 * np.sin(2 * np.pi * (X * 5 + 0.04 * np.sin(2 * np.pi * Y)))
    k = 0.28 + 0.80 * fold ** 1.3
    t.c = np.clip(np.stack([0.62 * k, 0.045 * k, 0.13 * k], -1) + (0.10 * np.clip(fold - 0.8, 0, 1) * 5)[..., None] * np.array((1.0, 0.45, 0.5)), 0, 1)
    t.h += fold * 0.02
    t.m[:] = 0


def bq_crowns(t):
    """Gold crowns on purple: her wallpaper, her carpet, her flags."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(112, 42, 138))
        for q in range(4):
            for r in range(4):
                x, y = 64 + q * 128, 64 + r * 128
                if (q + r) % 2:
                    crown(d, x, y + 24, 74, (78, 24, 96), (206, 40, 90))
                else:
                    for a in range(4):
                        c, s = np.cos(a * np.pi / 2), np.sin(a * np.pi / 2)
                        d.ellipse([x + 17 * c - 11, y + 17 * s - 11, x + 17 * c + 11, y + 17 * s + 11], fill=(206, 156, 66))
                    d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(226, 186, 100))
        for q in range(-8, 9):
            d.line([(q * 128, 0), (q * 128 + N, N)], fill=(110, 44, 128), width=4)
            d.line([(q * 128 + N, 0), (q * 128, N)], fill=(110, 44, 128), width=4)
    picture(t, go)


def bq_jewels(t):
    """What the safe is for."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(66, 18, 46))
        for _ in range(26):                             # chains
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(40, 110)
            for a in np.arange(0, 2 * np.pi, 11 / r):
                px, py = x + r * np.cos(a), y + r * 0.7 * np.sin(a)
                d.ellipse([px - 5, py - 5, px + 5, py + 5], fill=GILT if r < 74 else (255, 250, 236), outline=(140, 96, 40))
        for _ in range(70):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(12, 28)
            c = ((206, 20, 52), (40, 130, 80), (50, 80, 190), (150, 60, 180), (240, 250, 255), (240, 190, 76))[int(rng.integers(6))]
            n = 8
            ring = [(x + r * np.cos(k * 2 * np.pi / n + 0.4), y + r * np.sin(k * 2 * np.pi / n + 0.4)) for k in range(n)]
            d.polygon(ring, fill=c, outline=tuple(int(v * 0.5) for v in c), width=2)
            d.polygon([(x + (p - x) * 0.55, y + (q - y) * 0.55) for p, q in ring], fill=tuple(min(255, int(v * 1.2 + 40)) for v in c))
        for q in range(4):
            crown(d, 80 + q * 120, 130 + 90 * (q % 3), 100)
    picture(t, go)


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
    ("PANEL_CLOTH", panel_cloth, .4, .4, 1), ("PANEL_WEAVE", panel_weave, .3, .3, 1), ("CONFETTI", confetti, .5, .5, 1), ("HERRINGBONE", herringbone, .2, .2, 1),
    ("CHAIR_MESH", chair_mesh, .14, .14, .70), ("PERFORATED", perforated, .25, .25, .45), ("SLATS", slats, .6, .6, .50), ("LINOLEUM", linoleum, 1, 1, .45),
    ("CORK", cork, .5, .5, .95), ("PAPER_EDGES", paper_edges, .3, .2, .90), ("BINDERS", binders, .8, .32, .50), ("FOLDERS", folders, .8, .27, .85),
    ("ARCHIVE_BOX", archive_box, 1, 1, .90), ("SERVERS", servers, .5, .62, .40), ("PATCH_PANEL", patch_panel, .5, .5, .60),
    ("MAIL", mail, .3, .10, .85), ("MAGAZINES", magazines, .9, .30, .35), ("SNACKS", snacks, 1, 1, .12), ("COLD_DRINKS", cold_drinks, 1, 1, .15),
    ("COPIER_PANEL", copier_panel, 1, 1, .30), ("KEYBOARD", keyboard, 1, 1, .50), ("WHITEBOARD", whiteboard, 1, 1, .15), ("STICKY_BOARD", sticky_board, 1, 1, .20),
    ("CHALKBOARD", chalkboard, 1, 1, .85), ("PINBOARD", pinboard, 1, 1, .95), ("CERTIFICATE", certificate, 1, 1, .35), ("CHARTS", charts, 1, 1, .60),
    ("CALENDAR", calendar, 1, 1, .60), ("BLUEPRINT", blueprint, 1, 1, .85), ("PAPERS", papers, 1, 1, .90), ("NOTICE", notice, 1, 1, .50), ("TEAMWORK", teamwork, 1, 1, .25),
    ("MF_FACE", mf_face, 1, 1, .30), ("MF_NAME_A", mf_name_a, 1, 1, .30), ("MF_NAME_B", mf_name_b, 1, 1, .30),
    ("MF_MENU_A", mf_menu_a, 1, 1, .20), ("MF_MENU_B", mf_menu_b, 1, 1, .20), ("MF_MENU_C", mf_menu_c, 1, 1, .20), ("MF_MENU_D", mf_menu_d, 1, 1, .20),
    ("MF_KIOSK", mf_kiosk, 1, 1, .12), ("MF_DRIVE", mf_drive, 1, 1, .20), ("MF_THRU", mf_thru, 1, 1, .30), ("MF_BOARD", mf_board, 1, 1, .30),
    ("MF_POSTER_A", mf_poster_a, 1, 1, .35), ("MF_POSTER_B", mf_poster_b, 1, 1, .35), ("MF_POSTER_C", mf_poster_c, 1, 1, .35),
    ("MF_FRY", mf_fry, 1, 1, .20), ("MF_GRILL", mf_grill, 1, 1, .35), ("MF_BURGERS", mf_burgers, 1, 1, .40), ("MF_FOUNTAIN", mf_fountain, 1, 1, .30),
    ("MF_TILL", mf_till, 1, 1, .15), ("MF_TRAY", mf_tray, 1, 1, .60), ("MF_THANKS", mf_thanks, 1, 1, .50), ("MF_MURAL", mf_mural, 2.4, 2.4, .60),
    ("MF_CUPS", mf_cups, .8, .4, .60), ("MF_BOXES", mf_boxes, 1, 1, .90), ("MF_BALLS", mf_balls, 1.2, 1.2, .35),
    ("AM_NAME_A", am_name_a, 1, 1, .30), ("AM_NAME_B", am_name_b, 1, 1, .30), ("AM_CART", am_cart, 1, 1, .30), ("AM_OUT_A", am_out_a, 1, 1, .30),
    ("AM_OUT_B", am_out_b, 1, 1, .30), ("AM_DEPT_A", am_dept_a, 1, 1, .45), ("AM_DEPT_B", am_dept_b, 1, 1, .45), ("AM_DEPT_C", am_dept_c, 1, 1, .45),
    ("AM_DEPT_D", am_dept_d, 1, 1, .45), ("AM_DEPT_E", am_dept_e, 1, 1, .45), ("AM_DEPT_F", am_dept_f, 1, 1, .45), ("AM_DEPT_G", am_dept_g, 1, 1, .45),
    ("AM_DIGITS", am_digits, 1, 1, .45), ("AM_DEAL_A", am_deal_a, 1, 1, .45), ("AM_DEAL_B", am_deal_b, 1, 1, .45), ("AM_DEAL_C", am_deal_c, 1, 1, .45),
    ("AM_DEAL_D", am_deal_d, 1, 1, .45), ("AM_PRICE", am_price, .6, .05, .45), ("G_CEREAL", g_cereal, 1.2, .3, .45), ("G_CANS", g_cans, 1.2, .3, .45),
    ("G_SODA", g_soda, 1.2, .3, .45), ("G_CHIPS", g_chips, 1.2, .3, .45), ("G_CANDY", g_candy, 1.2, .3, .45), ("G_BREAD", g_bread, 1.2, .3, .45),
    ("G_JARS", g_jars, 1.2, .3, .45), ("G_PASTA", g_pasta, 1.2, .3, .45), ("G_WATER", g_water, 1.2, .3, .45), ("G_COFFEE", g_coffee, 1.2, .3, .45),
    ("G_PETS", g_pets, 1.2, .3, .45), ("G_CLEAN", g_clean, 1.2, .3, .45), ("G_PAPER", g_paper, 1.2, .3, .45), ("G_BABY", g_baby, 1.2, .3, .45),
    ("G_SHAMPOO", g_shampoo, 1.2, .3, .45), ("G_MEDS", g_meds, 1.2, .3, .45), ("G_MAKEUP", g_makeup, 1.2, .3, .45), ("G_TOYS", g_toys, 1.2, .3, .45),
    ("G_GAMES", g_games, 1.2, .3, .45), ("G_GADGETS", g_gadgets, 1.2, .3, .45), ("G_TOOLS", g_tools, 1.2, .3, .45), ("G_PAINT", g_paint, 1.2, .3, .45),
    ("G_OIL", g_oil, 1.2, .3, .45), ("G_KITCHEN", g_kitchen, 1.2, .3, .45), ("G_MILK", g_milk, 1.2, .3, .45), ("G_DAIRY", g_dairy, 1.2, .3, .45),
    ("G_MEAT", g_meat, 1.2, .3, .45), ("G_DELI", g_deli, 1.2, .3, .45), ("G_FROZEN", g_frozen, 1.2, .3, .45), ("G_GARDEN", g_garden, 1.2, .3, .45),
    ("G_SHOES", g_shoes, 1.2, .3, .45), ("G_SPORTS", g_sports, 1.2, .3, .45), ("G_SCHOOL", g_school, 1.2, .3, .45), ("P_APPLES", p_apples, .9, .9, .50),
    ("P_ORANGES", p_oranges, .9, .9, .50), ("P_LEMONS", p_lemons, .9, .9, .50), ("P_POTATOES", p_potatoes, .9, .9, .50), ("P_GREENS", p_greens, .9, .9, .50),
    ("P_BANANAS", p_bananas, .9, .9, .50), ("AM_CLOTHES", am_clothes, 1.0, .95, .95), ("AM_TV", am_tv, 1, 1, .10), ("AM_TIRE", am_tire, .25, .25, .90),
    ("AM_TILL", am_till, 1, 1, .15), ("AM_CARTON", am_carton, 1, 1, .90),
    ("AM_LAMP", am_lamp, 1, 1, .50),
    # From here on Weijer: its signs first, they glow (mcfatface.gdshader).
    ("WJ_NAME_A", wj_name_a, 1, 1, .30), ("WJ_NAME_B", wj_name_b, 1, 1, .30), ("WJ_PONY", wj_pony, 1, 1, .30), ("WJ_OUT_A", wj_out_a, 1, 1, .30), ("WJ_OUT_B", wj_out_b, 1, 1, .30),
    ("WJ_DEPT_A", wj_dept_a, 1, 1, .45), ("WJ_DEPT_B", wj_dept_b, 1, 1, .45), ("WJ_DEPT_C", wj_dept_c, 1, 1, .45), ("WJ_DEPT_D", wj_dept_d, 1, 1, .45),
    ("WJ_DEPT_E", wj_dept_e, 1, 1, .45), ("WJ_DEPT_F", wj_dept_f, 1, 1, .45), ("WJ_DEPT_G", wj_dept_g, 1, 1, .45), ("WJ_DEPT_H", wj_dept_h, 1, 1, .45),
    ("WJ_DIGITS", wj_digits, 1, 1, .45), ("WJ_DEAL_A", wj_deal_a, 1, 1, .45), ("WJ_DEAL_B", wj_deal_b, 1, 1, .45), ("WJ_DEAL_C", wj_deal_c, 1, 1, .45),
    ("WJ_DEAL_D", wj_deal_d, 1, 1, .45), ("WJ_TILL", wj_till, 1, 1, .15), ("WJ_CARTON", wj_carton, 1, 1, .90), ("WJ_BOTTLES", wj_bottles, 1, 1, .25),
    ("WJ_FISH", wj_fish, .9, .6, .10), ("WJ_COFFEE", wj_coffee, 1, 1, .40), ("WJ_BULK", wj_bulk, 1.2, .8, .15), ("G_WINE", g_wine, 1.2, .3, .35), ("G_BEER", g_beer, 1.2, .3, .45),
    # Speedball, again with the signs that glow first.
    ("SB_NAME_A", sb_name_a, 1, 1, .30), ("SB_NAME_B", sb_name_b, 1, 1, .30), ("SB_BALL", sb_ball, 1, 1, .30), ("SB_OUT", sb_out, 1, 1, .30), ("SB_PRICE", sb_price, 1, 1, .30),
    ("SB_DEPT_A", sb_dept_a, 1, 1, .45), ("SB_DEPT_B", sb_dept_b, 1, 1, .45), ("SB_PUMP", sb_pump, 1, 1, .30), ("SB_PUMPTOP", sb_pumptop, 1, 1, .30),
    ("SB_DEAL_A", sb_deal_a, 1, 1, .45), ("SB_DEAL_B", sb_deal_b, 1, 1, .45), ("SB_DEAL_C", sb_deal_c, 1, 1, .45), ("SB_DEAL_D", sb_deal_d, 1, 1, .45),
    ("SB_SLUSH", sb_slush, 1, 1, .20), ("SB_ROLLER", sb_roller, .6, .6, .25), ("SB_HOTCASE", sb_hotcase, 1, 1, .20), ("SB_SCRATCH", sb_scratch, .8, .8, .30),
    ("SB_SMOKES", sb_smokes, 1, 1, .40), ("SB_TILL", sb_till, 1, 1, .15), ("SB_COFFEE", sb_coffee, 1, 1, .40), ("G_ENERGY", g_energy, 1.2, .3, .35), ("G_JERKY", g_jerky, 1.2, .3, .45),
    ("SB_AIR", sb_air, 1, 1, .35), ("SB_CARTON", sb_carton, 1, 1, .90),
    # The mechanics. The first eight are signs that glow (mcfatface.gdshader).
    ("VV_NAME_A", vv_name_a, 1, 1, .30), ("VV_NAME_B", vv_name_b, 1, 1, .30), ("VV_DROP", vv_drop, 1, 1, .30), ("VV_OUT", vv_out, 1, 1, .30),
    ("FS_NAME_A", fs_name_a, 1, 1, .30), ("FS_NAME_B", fs_name_b, 1, 1, .30), ("FS_FAMILY", fs_family, 1, 1, .30), ("FS_OUT", fs_out, 1, 1, .30),
    ("VV_PRICES", vv_prices, 1, 1, .45), ("FS_PRICES", fs_prices, 1, 1, .45), ("VV_POSTERS", vv_posters, 1, 1, .45),
    ("VV_BITS", vv_bits, 1, 1, .35), ("VV_WRENCHES", vv_wrenches, 1, 1, .50), ("VV_ENGINE", vv_engine, 1, 1, .50),
]

# The second page. A vertex colour's alpha counts to 255 only, so these are marked by their tint as well (skins.gd).
# They can't be tinted. Clown Bitch: first what glows.
SKINS2 = [
    ("CB_FACE", cb_face, 1, 1, .30), ("CB_NAME_A", cb_name_a, 1, 1, .30), ("CB_NAME_B", cb_name_b, 1, 1, .30),
    ("CB_MENU_A", cb_menu_a, 1, 1, .20), ("CB_MENU_B", cb_menu_b, 1, 1, .20), ("CB_MENU_C", cb_menu_c, 1, 1, .20), ("CB_MENU_D", cb_menu_d, 1, 1, .20),
    ("CB_DRIVE", cb_drive, 1, 1, .20), ("CB_THRU", cb_thru, 1, 1, .30), ("CB_BOARD", cb_board, 1, 1, .30), ("CB_KIOSK", cb_kiosk, 1, 1, .12),
    ("CB_POSTER_A", cb_poster_a, 1, 1, .35), ("CB_POSTER_B", cb_poster_b, 1, 1, .35), ("CB_POSTER_C", cb_poster_c, 1, 1, .35), ("CB_FOUNTAIN", cb_fountain, 1, 1, .30),
    ("CB_TILL", cb_till, 1, 1, .15), ("CB_TRAY", cb_tray, 1, 1, .60), ("CB_THANKS", cb_thanks, 1, 1, .50), ("CB_MURAL", cb_mural, 2.4, 2.4, .60), ("CB_CUPS", cb_cups, .8, .4, .60),
    ("CB_BOXES", cb_boxes, 1, 1, .90), ("CB_GRILL", cb_grill, 1, 1, .35), ("CB_BURGERS", cb_burgers, 1, 1, .40), ("CB_STRIPES", cb_stripes, 1.2, 1.2, .80),
    ("CB_DIAMOND", cb_diamond, .8, .8, .50), ("CB_SALAD", cb_salad, 1, 1, .35), ("CB_POTATO", cb_potato, 1, 1, .30), ("CB_WIGS", cb_wigs, 1, 1, .90),
    ("CB_COSTUMES", cb_costumes, 1.1, 1.0, .95), ("CB_MOUTH", cb_mouth, 1, 1, .50), ("CB_POPCORN", cb_popcorn, .4, .4, .80), ("CB_CUTOUT", cb_cutout, 1, 1, .50),
    # Taco Shell, the first ten glow.
    ("TS_FACE", ts_face, 1, 1, .30), ("TS_NAME_A", ts_name_a, 1, 1, .30), ("TS_NAME_B", ts_name_b, 1, 1, .30),
    ("TS_MENU_A", ts_menu_a, 1, 1, .20), ("TS_MENU_B", ts_menu_b, 1, 1, .20), ("TS_MENU_C", ts_menu_c, 1, 1, .20), ("TS_MENU_D", ts_menu_d, 1, 1, .20),
    ("TS_DRIVE", ts_drive, 1, 1, .20), ("TS_THRU", ts_thru, 1, 1, .30), ("TS_BOARD", ts_board, 1, 1, .30), ("TS_KIOSK", ts_kiosk, 1, 1, .12),
    ("TS_POSTER_A", ts_poster_a, 1, 1, .35), ("TS_POSTER_B", ts_poster_b, 1, 1, .35), ("TS_POSTER_C", ts_poster_c, 1, 1, .35), ("TS_FOUNTAIN", ts_fountain, 1, 1, .30),
    ("TS_TILL", ts_till, 1, 1, .15), ("TS_TRAY", ts_tray, 1, 1, .60), ("TS_THANKS", ts_thanks, 1, 1, .50), ("TS_MURAL", ts_mural, 2.4, 2.4, .60), ("TS_CUPS", ts_cups, .8, .4, .60),
    ("TS_BOXES", ts_boxes, 1, 1, .90), ("TS_GRILL", ts_grill, 1, 1, .35), ("TS_TACOS", ts_tacos, 1, 1, .40), ("TS_SHELLS", ts_shells, 1, 1, .60),
    ("TS_MEAT", ts_meat, .5, .5, .40), ("TS_BEANS", ts_beans, .5, .5, .35), ("TS_PACKETS", ts_packets, .5, .5, .30), ("TS_TILE", ts_tile, 1, 1, .20),
    ("TS_SERAPE", ts_serape, 1.2, 1.2, .90), ("TS_PATCH", ts_patch, 1.6, 1.6, .60), ("TS_GRADE", ts_grade, 1, 1, .35), ("TS_NOTES", ts_notes, 1, 1, .85),
    ("TS_CANS", ts_cans, .8, .8, .40),
    # Burger Queen, up to the fountain they glow.
    ("BQ_FACE", bq_face, 1, 1, .30), ("BQ_NAME_A", bq_name_a, 1, 1, .30), ("BQ_NAME_B", bq_name_b, 1, 1, .30),
    ("BQ_MENU_A", bq_menu_a, 1, 1, .20), ("BQ_MENU_B", bq_menu_b, 1, 1, .20), ("BQ_MENU_C", bq_menu_c, 1, 1, .20), ("BQ_MENU_D", bq_menu_d, 1, 1, .20),
    ("BQ_DRIVE", bq_drive, 1, 1, .20), ("BQ_THRU", bq_thru, 1, 1, .30), ("BQ_BOARD", bq_board, 1, 1, .30), ("BQ_GLASS", bq_glass, 1, 1, .15), ("BQ_LIPSTICKS", bq_lipsticks, 1, 1, .20),
    ("BQ_KIOSK", bq_kiosk, 1, 1, .12), ("BQ_FOUNTAIN", bq_fountain, 1, 1, .30), ("BQ_TILL", bq_till, 1, 1, .15),
    ("BQ_POSTER_A", bq_poster_a, 1, 1, .35), ("BQ_POSTER_B", bq_poster_b, 1, 1, .35), ("BQ_POSTER_C", bq_poster_c, 1, 1, .35),
    ("BQ_TRAY", bq_tray, 1, 1, .60), ("BQ_THANKS", bq_thanks, 1, 1, .50), ("BQ_MURAL", bq_mural, 2.4, 2.4, .60), ("BQ_CUPS", bq_cups, .8, .4, .60), ("BQ_BOXES", bq_boxes, 1, 1, .70),
    ("BQ_GRILL", bq_grill, 1, 1, .35), ("BQ_BURGERS", bq_burgers, 1, 1, .40), ("BQ_ERMINE", bq_ermine, .5, .5, .95), ("BQ_PORTRAITS", bq_portraits, 1, 1, .45), ("BQ_MAGS", bq_mags, 1, 1, .25),
    ("BQ_GOWNS", bq_gowns, 1.1, 1.0, .80), ("BQ_RINGS", bq_rings, .5, .5, .50), ("BQ_KISSES", bq_kisses, .6, .6, .80), ("BQ_RULES", bq_rules, 1, 1, .50),
    ("BQ_CURTAIN", bq_curtain, 1.2, 1.2, .90), ("BQ_CROWNS", bq_crowns, .8, .8, .80), ("BQ_JEWELS", bq_jewels, .5, .5, .20), ("BQ_MASK", bq_mask, 1, 1, .45),
    # Hospitals, up to the stained glass they glow.
    *((name, partial(picture, draw=go), w, h, rough) for name, go, w, h, rough in hospital_prints.PRINTS),
    # Police stations, jails and prisons, the first six glow.
    *((name, partial(picture, draw=go), w, h, rough) for name, go, w, h, rough in justice_prints.PRINTS),
    # Barns and farmyards.
    *farm_prints.SKINS,
    # Schools, the first three glow.
    *((name, partial(picture, draw=go), w, h, rough) for name, go, w, h, rough in school_prints.PRINTS),
    # Fire stations, the first two glow.
    *((name, partial(picture, draw=go), w, h, rough) for name, go, w, h, rough in fire_prints.PRINTS),
    # Vegetables and fruit, with the P_ ones of the first page.
    *((name, partial(picture, draw=go), w, h, rough) for name, go, w, h, rough in food_prints.PRINTS),
    # Airports, the first five glow.
    *((name, partial(picture, draw=go), w, h, rough) for name, go, w, h, rough in airport_prints.PRINTS),
]


DRAWN = {j[0] for j in justice_prints.PRINTS + fire_prints.PRINTS + airport_prints.PRINTS}


def small(a, n):
    q = a.shape[0] // n
    return (a.reshape(n, q, n, q, 3).mean((1, 3)) + 0.5).astype(np.uint8)


def draw(name):
    """Red, green, blue and how much the tint applies, of a layer at 256 px."""
    c, r = mt.draw(next(j for j in SKINS + SKINS2 if j[0] == name))
    c = small(c.astype(float), SIZE)
    # Drawn in flat colours already: lettering this small would be torn.
    if name in DRAWN:
        return np.dstack([c, small(r.astype(float), SIZE)[..., 2]])
    # Plain materials take the tint and become few flat colours; prints keep enough of them to be read.
    plain = r[..., 2].mean() > 200 and name not in farm_prints.PRINTS
    c = lowpoly.flat(c, 4, 1.0, 0.9) if plain else lowpoly.flat(c, 14, 0.25, 1.0, 9)
    return np.dstack([c, small(r.astype(float), SIZE)[..., 2]])


# Layers that the shaders ask for by name.
NAMED = ("VV_NAME_A", "FS_OUT", "VV_BITS", "TS_FACE", "TS_BOARD", "TS_KIOSK", "TS_TILL", "TS_TACOS",
         "BQ_FACE", "BQ_GLASS", "BQ_FOUNTAIN", "BQ_LIPSTICKS", "BQ_KIOSK", "BQ_TILL", "BQ_BURGERS",
         "HP_VITALS", "HP_GLASS", "PD_CCTV", "PD_SIM", "SC_SLIDE", "SC_SCREENS", "FD_TURNOUT", "FD_SCOPE", "AP_DEPART", "AP_PANEL")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", type=Path, help="also save a labelled overview")
    ap.add_argument("--only", help="draw just these layers, for the sheet (nothing else is written)")
    a = ap.parse_args()
    jobs = dict(enumerate(SKINS, 1)) | dict(enumerate(SKINS2, PAGE2))        # layer -> what (0: plain)
    assert len(SKINS) < PAGE2 and max(jobs) < GRID * ROWS
    only = a.only.split(",") if a.only else None
    todo = [j for j in jobs.values() if not only or j[0] in only]
    with ProcessPoolExecutor(4) as ex:
        out = dict(zip([j[0] for j in todo], ex.map(draw, [j[0] for j in todo])))
    if a.sheet:
        s, cols = SIZE, min(11, len(todo))
        im = Image.new("RGB", (cols * s, -(-len(todo) // cols) * (s + 14)), "white")
        d = ImageDraw.Draw(im)
        for k, j in enumerate(todo):
            im.paste(Image.fromarray(out[j[0]][..., :3]), (k % cols * s, k // cols * (s + 14)))
            d.text((k % cols * s + 2, k // cols * (s + 14) + s), j[0], fill="black")
        im.save(a.sheet, quality=88)
    if only:
        return
    color = np.full((ROWS * SIZE, GRID * SIZE, 4), 128, np.uint8)
    color[..., 3] = 255
    for k, j in jobs.items():
        y, x = k // GRID * SIZE, k % GRID * SIZE
        color[y:y + SIZE, x:x + SIZE] = out[j[0]]
    Image.fromarray(color).save(ROOT / "textures/furniture_color.webp", quality=92, exact=True, alpha_quality=100, method=4)
    gd = ["class_name Skins", "extends RefCounted", "## Layer numbers of the furniture textures. Written by tools/make_furniture_textures.py: don't edit.",
          "## A vertex colour's alpha holds the layer (see of()), its RGB the tint.", ""]
    gd += [f"const {j[0]} := {k}" for k, j in jobs.items()]
    gd += [f"const COUNT := {max(jobs) + 1}", f"const PAGE2 := {PAGE2}               ## from here on: alpha counts from 0 again, and the tint is SECOND", "const SECOND := Color(1.0, 0.0, 1.0)", "",
           "", "## A colour with a furniture texture.", "static func of(skin: int, color: Color) -> Color:", "\treturn Color(color, skin / 255.0) if skin < PAGE2 else Color(SECOND, (skin - PAGE2) / 255.0)", ""]
    (ROOT / "scripts/skins.gd").write_text("\n".join(gd))
    sizes = [f"vec3({j[2]:.3f}, {j[3]:.3f}, {j[4]:.2f})" if j else "vec3(1.0, 1.0, 0.7)" for j in (jobs.get(k) for k in range(max(jobs) + 1))]
    sh = ["// Furniture textures. Written by tools/make_furniture_textures.py: don't edit.",
          "// Meters covered (x, y) and roughness of each layer.", f"const vec3 SKIN[{len(sizes)}] = {{"]
    sh += ["\t" + ", ".join(sizes[q:q + 5]) + ("," if q + 5 < len(sizes) else "") for q in range(0, len(sizes), 5)]
    sh.append("};")
    sh += ["", "// The texture of a vertex colour. Those of the second page are marked by a tint nothing else has.", "int layer_of(vec4 color) {",
           f"\treturn int(color.a * 255.0 + 0.5) + (color.r > 0.99 && color.g < 0.01 && color.b > 0.99 ? {PAGE2} : 0);", "}"]
    sh += ["", "// Layers the shaders ask for by name."] + [f"const int {j[0]} = {k};" for k, j in jobs.items() if j[0] in NAMED]
    (ROOT / "shaders/skins.gdshaderinc").write_text("\n".join(sh) + "\n")
    print(len(jobs), "layers")


if __name__ == "__main__":
    main()
