#!/usr/bin/env python3
"""Draws the mascots of the schools' teams out of flat shapes, so that each school can have its own in its own colors.

  python3 tools/school_mascots.py [--sheet mascots.png]

Writes game/data/school_mascots.json (school_maker.gd puts them on gym walls, floors and signs):
  {"shapes": {name: [[tone, x, y, x, y, ...], ...]},      from the back to the front, x and y from -1 to 1, y up; tone 0: first
                                                          color, 1: second, 2: white, 3: black, 4: first color, darker, 5: lighter
   "teams": {word in a team's name: name of a shape}}     the first that is in it"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "game"
P, S, W, K, D, L = range(6)


def ell(x, y, rx, ry=None, n=16, turn=0.0, a0=0.0, a1=360.0):
    ry = rx if ry is None else ry
    t = math.radians(turn)
    out = []
    whole = a1 - a0 >= 360.0
    for q in range(n if whole else n + 1):
        a = math.radians(a0 + (a1 - a0) * q / n)
        u, v = rx * math.cos(a), ry * math.sin(a)
        out.append((x + u * math.cos(t) - v * math.sin(t), y + u * math.sin(t) + v * math.cos(t)))
    return out


def pts(s):
    v = [float(a) for a in s.replace(",", " ").split()]
    return list(zip(v[::2], v[1::2]))


def flip(p):
    return [(100 - x, y) for x, y in p]


def both(tone, s):
    p = pts(s) if isinstance(s, str) else s
    return [(tone, p), (tone, flip(p))]


def sym(tone, s):
    """The right half of something, from its top to its bottom on the middle line."""
    p = pts(s)
    return [(tone, p + [q for q in reversed(flip(p)) if abs(q[0] - 50) > 0.01])]


def star(x, y, r, inner=0.40, n=5, turn=90.0):
    return [(x + (r if q % 2 == 0 else r * inner) * math.cos(math.radians(turn + 180.0 * q / n)), y + (r if q % 2 == 0 else r * inner) * math.sin(math.radians(turn + 180.0 * q / n))) for q in range(2 * n)]


def cat():
    return [*both(P, "60 80, 84 96, 90 62, 74 54"), *both(S, "68 78, 80 87, 83 66, 76 62"),
            *sym(P, "50 84, 66 82, 82 68, 88 48, 80 30, 66 14, 56 8, 50 7"),
            *both(D, "60 80, 70 77, 62 62, 57 66"), *both(D, "87 52, 72 48, 73 43, 86 42"), *both(D, "84 37, 70 38, 71 33, 80 30"),
            *both(W, "56 51, 76 62, 74 50, 62 46"), *both(K, ell(66.5, 53, 3.2, 5.0, 8)),
            *both(W, ell(60, 27, 13, 11, 14)), (S, pts("41 42, 59 42, 53 33, 47 33")), *sym(K, "50 26, 56 23, 66 24, 61 15, 50 11"),
            *both(W, "58 24, 63 24, 60 16"), *sym(W, "50 15.5, 55 15, 53 12.5, 50 12"), *both(D, "56 51, 76 62, 77 66, 55 56")]


def eagle():
    return [(P, pts("8 6, 20 30, 14 34, 22 46, 16 54, 24 60, 20 70, 32 80, 48 88, 64 86, 74 78, 78 66, 74 52, 62 44, 60 30, 66 16, 54 22, 46 8, 38 20, 28 4, 24 16")),
            (W, pts("26 58, 22 70, 34 80, 48 87, 64 85, 73 77, 77 66, 73 53, 60 46, 52 40, 46 46, 40 38, 36 48, 28 44, 30 54")),
            (S, pts("66 74, 80 74, 92 66, 97 54, 95 42, 88 50, 78 53, 68 52, 62 60")), (D, pts("64 57, 80 56, 90 51, 88 50, 78 53, 68 52")),
            (K, pts("70 65, 74 67, 78 65, 74 63")), (K, pts("46 72, 64 66, 66 71, 60 74")), (S, ell(58, 68.5, 3.6, 3.0, 9)), (K, ell(58.6, 68.5, 1.6, 1.6, 7)),
            (D, pts("28 52, 40 60, 30 60")), (D, pts("32 70, 44 74, 36 78"))]


def dog():
    return [*both(P, "66 78, 92 90, 96 62, 80 56"), *both(D, "74 77, 88 83, 90 66, 82 62"),
            *sym(P, "50 82, 68 82, 82 70, 86 50, 90 32, 80 18, 64 10, 50 9"),
            *sym(W, "50 80, 55 62, 62 44, 78 40, 82 28, 74 18, 60 12, 50 11"), *both(D, "56 60, 60 70, 78 66, 80 58, 70 62"),
            *both(W, "60 52, 76 60, 75 50, 64 47"), *both(K, ell(69, 53.5, 3.4, 4.2, 8)), *both(K, "59 53, 77 62, 77 65, 58 57"),
            *sym(K, "50 46, 60 45, 60 38, 54 34, 50 33"), *sym(K, "50 34, 51.5 28, 66 30, 76 24, 66 25, 60 18, 50 17"),
            *both(W, "62 27, 68 26, 66 35"), *sym(S, "50 25, 57 24, 57 19, 50 18")]


def wolf():
    return [*both(P, "58 78, 76 98, 88 66, 74 58"), *both(S, "68 80, 76 89, 81 68, 75 64"),
            *sym(P, "50 82, 64 80, 80 66, 94 44, 82 42, 86 30, 74 30, 72 18, 62 18, 50 6"),
            *sym(W, "50 60, 56 48, 70 42, 78 34, 70 32, 68 22, 60 20, 50 8"), *sym(D, "50 80, 56 78, 54 60, 50 56"),
            *both(W, "58 50, 76 60, 72 50, 62 47"), *both(K, ell(67.5, 52.6, 2.8, 4, 8)), *both(D, "57 51, 77 61, 77 66, 55 57"),
            *sym(K, "50 34, 58 33, 56 26, 50 23"), *sym(K, "50 24, 51.2 20, 60 20, 54 13, 50 12"), *both(W, "54 20, 58 20, 56 15")]


def horse():
    return [(D, pts("52 94, 34 90, 20 76, 10 56, 8 34, 14 10, 30 6, 40 30, 46 60, 60 82")),
            (P, pts("56 98, 60 84, 72 78, 82 60, 92 40, 90 28, 82 22, 72 26, 62 38, 54 40, 60 22, 64 4, 24 4, 26 30, 34 54, 42 74, 48 84")),
            (S, pts("52 92, 42 92, 24 78, 14 58, 24 66, 18 44, 28 54, 24 34, 34 46, 40 66, 48 80")), (W, pts("74 70, 80 60, 88 42, 84 40, 72 58")),
            (W, ell(66, 66, 4.2, 3.4, 9)), (K, ell(67, 66, 2.4, 2.6, 8)), (K, pts("60 70, 71 71, 71 73.5, 62 73")), (K, ell(85, 33, 2.6, 2.0, 8)), (K, pts("72 27, 83 26, 84 24, 73 24")), (D, pts("58 90, 60 84, 64 82, 62 92"))]


def knight():
    return [(S, pts("50 78, 40 96, 24 98, 10 88, 6 70, 16 78, 26 76, 38 70")), (P, pts("26 74, 34 82, 50 86, 66 82, 76 72, 80 54, 78 30, 66 14, 50 6, 34 14, 22 30, 20 54")),
            (D, pts("50 86, 66 82, 76 72, 80 54, 78 30, 66 14, 50 6")), (K, pts("26 56, 48 52, 48 46, 26 49")), (K, pts("74 56, 52 52, 52 46, 74 49")),
            (S, pts("46 84, 54 84, 53 8, 47 8")), (S, pts("22 61, 48 57, 48 54, 22 58")), (S, pts("78 61, 52 57, 52 54, 78 58")),
            *[(K, ell(x, y, 1.9, 1.9, 7)) for x in (34, 41, 59, 66) for y in (36, 29, 22)]]


def spartan():
    return [(S, pts("20 34, 8 40, 6 60, 14 80, 32 94, 54 98, 74 92, 86 80, 72 80, 54 82, 38 74, 30 58, 28 40")),
            (P, pts("30 40, 32 60, 42 74, 58 80, 74 76, 84 62, 86 46, 76 46, 80 40, 78 30, 70 32, 68 12, 50 4, 32 8, 34 22")),
            (D, pts("30 40, 34 22, 32 8, 44 5, 48 24, 46 48, 58 60, 74 58, 72 66, 54 68, 40 60")), (K, pts("56 52, 80 52, 76 44, 66 42, 58 45")), (K, pts("66 42, 70 32, 68 12, 62 9, 62 34")),
            (W, pts("62 50, 74 50, 70 46, 64 46")), (S, pts("30 42, 28 50, 34 60, 42 60, 38 50")), (S, ell(47, 40, 3, 3, 8))]


def viking():
    return [*both(W, "70 70, 84 74, 94 86, 96 98, 88 90, 76 86, 66 82"), *both(S, "66 82, 72 84, 75 71, 70 69"),
            *sym(P, "50 92, 64 86, 74 74, 76 58, 50 56"), *sym(S, "50 64, 78 64, 78 56, 50 56"), *sym(S, "50 92, 54 92, 54 40, 50 38"),
            (4, pts("0 0")) if False else (W, pts("24 56, 76 56, 74 44, 26 44")), *both(K, "57 54, 71 54, 69 47, 60 47"),
            *sym(S, "50 42, 56 42, 60 36, 76 46, 78 30, 70 14, 58 14, 50 2"), *sym(D, "50 34, 58 32, 66 26, 56 26, 50 24"), *[(D, pts(s)) for s in ("36 22, 40 22, 42 8", "64 22, 60 22, 58 8", "48 20, 52 20, 50 6")]]


def songbird():
    return [(P, pts("34 74, 26 98, 44 90, 58 86, 70 74, 72 60, 66 46, 62 30, 48 14, 30 8, 16 12, 8 2, 4 18, 14 34, 20 52, 26 66")),
            (D, pts("14 34, 30 30, 46 34, 40 22, 24 16, 14 20")), (D, pts("20 48, 36 42, 50 46, 44 36, 26 34, 18 38")), (K, pts("56 72, 72 70, 72 58, 64 54, 56 60")),
            (S, pts("68 70, 90 62, 70 56")), (D, pts("69 63, 90 62, 70 60.5")), (W, ell(60, 69, 3.6, 3.6, 10)), (K, ell(61, 69, 2, 2, 8)), (W, pts("62 50, 58 30, 46 18, 50 34, 56 48"))]


def comet():
    return [(S, pts("4 6, 40 74, 74 40, 30 18, 52 34, 20 8, 44 46")), (P, pts("10 24, 46 82, 82 46, 24 10, 52 42")), (W, pts("26 34, 52 76, 76 52, 34 26, 56 52")),
            (P, ell(70, 70, 25, 25, 20)), (L, ell(66, 74, 17, 17, 16)), (D, ell(78, 62, 5, 4, 9)), (D, ell(66, 58, 3.4, 3, 8)), (D, ell(82, 76, 3.4, 3, 8)), (W, star(24, 82, 9)), (W, star(88, 22, 7)), (S, star(12, 62, 5))]


def bolt():
    return [(K, pts("60 100, 12 46, 40 46, 26 0, 90 60, 58 60, 84 100")), (P, pts("61 95, 20 49, 47 49, 34 11, 80 56, 52 56, 76 95")), (S, pts("63 91, 30 53, 54 53, 44 26, 70 52, 47 52, 69 91"))]


def bee():
    return [(L, ell(32, 72, 30, 13, 16, 24)), (L, ell(40, 82, 28, 11, 16, 48)), (W, ell(33, 71, 24, 9, 14, 24)), (W, ell(41, 80, 22, 7.5, 14, 48)),
            (K, pts("30 14, 16 2, 24 24")), (S, ell(44, 38, 28, 18, 18, 42)), (K, pts("26 40, 34 46, 48 24, 42 18")), (K, pts("38 52, 46 57, 60 36, 53 28")), (P, pts("50 58, 56 60, 66 48, 64 42")),
            (P, ell(70, 66, 17, 16, 16)), (W, pts("66 70, 82 76, 82 66, 72 62")), (K, ell(77, 69.5, 3.2, 4, 8)), (K, pts("63 71, 84 79, 84 83, 63 76")),
            (K, pts("72 80, 80 98, 83 97, 76 80")), (K, pts("62 80, 60 98, 57 98, 58 80")), (K, pts("70 56, 84 58, 80 53")), (K, pts("52 30, 70 24, 74 8, 78 9, 74 28, 56 36")), (W, pts("74 57, 77 57.5, 76 54"))]


def ram():
    out = [*sym(P, "50 80, 62 78, 68 60, 64 34, 58 14, 50 10"), *sym(W, "50 34, 58 32, 57 16, 50 12"), *both(W, "56 54, 67 60, 66 52, 58 49"), *both(K, ell(62.5, 54, 2.2, 3, 7)), *both(D, "55 55, 68 62, 68 65, 55 60"),
           *sym(K, "50 25, 55 25, 53 20, 50 18")]
    horn = []
    for q in range(23):
        a = math.radians(140 - 21 * q)
        r = 25 - q * 0.92
        horn.append((76 + r * math.cos(a), 56 + r * math.sin(a) * 1.1))
    inner = []
    for q in range(23):
        a = math.radians(140 - 21 * q)
        r = 25 - q * 0.92 - max(13.5 - q * 0.55, 1.0)
        inner.append((76 + r * math.cos(a), 56 + r * math.sin(a) * 1.1))
    band = []
    for q in range(22):                       # in pieces: it winds
        band += both(S if q % 4 != 3 else D, [horn[q], horn[q + 1], inner[q + 1], inner[q]])
    return [*sym(S, "50 86, 58 88, 66 80, 62 68, 50 70"), *band, *out]


def bear():
    return [*both(P, ell(76, 80, 13, 13, 12)), *both(S, ell(77, 80, 7.5, 7.5, 10)), *sym(P, "50 90, 68 86, 84 70, 88 48, 78 26, 62 12, 50 10"),
            *sym(L, "50 50, 60 48, 70 36, 68 22, 58 14, 50 13"), *sym(K, "50 46, 60 45, 58 36, 50 32"), *both(W, "58 57, 73 63, 71 55, 62 53"), *both(K, ell(67, 57.5, 2.7, 3.4, 8)),
            *both(D, "57 58, 74 65, 74 69, 56 64"), *sym(K, "50 33, 51.3 27, 64 26, 60 19, 50 17"), *both(W, "56 26, 61 26, 59 20")]


def anchor():
    return [(P, ell(50, 50, 48, 48, 28)), (W, ell(50, 50, 42, 42, 26)), (P, ell(50, 78, 9, 9, 14)), (W, ell(50, 78, 4.4, 4.4, 10)), (P, pts("46 70, 54 70, 54 16, 46 16")), (P, pts("30 65, 70 65, 70 58, 30 58")),
            *both(P, "50 24, 50 14, 66 18, 78 30, 82 28, 84 46, 68 38, 72 35, 64 27"), (S, pts("22 48, 34 52, 50 47, 66 52, 78 48, 78 44, 66 47, 50 42, 34 47, 22 43"))]


def pirate():
    return [*both(D, "50 26, 92 2, 96 8, 56 36"), *both(S, "88 0, 98 10, 94 14, 84 4"), *sym(W, "50 74, 68 72, 78 58, 76 42, 66 34, 64 22, 50 20"), *both(K, ell(62, 49, 7.5, 7, 11, -10)), *sym(K, "50 40, 54 34, 50 33"),
            (K, pts("34 60, 64 57, 72 53, 72 42, 56 40, 52 48, 48 52")), *[(K, pts(f"{x} 29, {x + 1.4} 29, {x + 1.4} 21, {x} 21")) for x in (40, 45, 50, 55, 59)],
            *sym(P, "50 96, 66 92, 84 72, 90 58, 70 66, 50 68"), *sym(S, "50 73, 70 71, 88 62, 90 58, 70 66, 50 68"), (W, star(50, 82, 7))]


def devil():
    return [*both(S, "62 78, 72 84, 78 98, 86 84, 80 70, 70 66"), *sym(P, "50 82, 66 80, 80 66, 82 44, 72 26, 60 14, 50 2"), *both(W, "57 50, 76 60, 73 49, 62 45"), *both(K, ell(67, 52, 3, 4.2, 8)), *both(K, "55 51, 78 63, 80 69, 54 58"),
            *sym(D, "50 46, 55 40, 50 37"), *sym(K, "50 32, 66 36, 60 24, 50 20"), *sym(W, "50 30, 62 33, 59 28, 50 26"), *sym(K, "50 16, 55 14, 50 2")]


def flame():
    return [(P, pts("50 2, 26 8, 12 26, 14 46, 24 60, 26 48, 34 56, 32 76, 44 98, 48 80, 58 70, 62 84, 74 70, 72 58, 80 62, 88 42, 84 22, 72 8")),
            (S, pts("50 6, 32 12, 22 28, 26 42, 32 38, 40 48, 40 66, 50 78, 52 62, 62 54, 66 62, 72 46, 78 34, 74 18, 64 9")), (W, pts("50 8, 38 14, 34 26, 42 34, 46 46, 54 40, 60 42, 64 28, 62 14"))]


def shamrock():
    out = [(D, pts("48 50, 53 50, 58 20, 68 4, 60 2, 52 18"))]
    for a in (90, 210, 330):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        at = lambda along, across: (50 + along * c - across * s, 52 + along * s + across * c)  # noqa: E731
        heart = [(0, 0), (12, -14), (24, -20), (35, -19), (42, -12), (42, -5), (36, 0), (42, 5), (42, 12), (35, 19), (24, 20), (12, 14)]
        out += [(P, [at(*h) for h in heart]), (L, [at(8, -1.3), at(33, 0), at(8, 1.3)])]
    return out


def patriot():
    return [(P, star(50, 50, 50, 0.42)), (W, star(50, 50, 43, 0.42)), (S, star(50, 50, 36, 0.42)), (P, star(50, 50, 20, 0.42))]


def axes():
    one = [(S, pts("22 4, 28 0, 74 82, 68 86")), (P, pts("58 78, 74 98, 92 92, 98 74, 84 60, 80 72, 70 68")), (W, pts("78 97, 92 92, 98 74, 93 73, 88 88, 77 93"))]
    return [*[(t, flip(p)) for t, p in one], *one, (P, ell(50, 44, 9, 9, 14)), (W, star(50, 44, 7))]


def maple():
    return [*sym(P, "50 98, 58 82, 68 88, 64 66, 80 78, 82 68, 96 70, 88 54, 94 48, 72 34, 76 26, 54 30, 52 4, 50 4"), *sym(S, "50 86, 56 72, 60 74, 57 54, 74 66, 78 58, 84 58, 78 50, 66 40, 62 37, 51 38, 50 38")]


def antlers():
    return [*both(S, "57 58, 64 60, 78 66, 86 80, 88 98, 80 86, 78 96, 74 82, 70 98, 66 78, 56 66"), *both(P, "62 56, 80 60, 72 48, 62 48"), *sym(P, "50 64, 60 62, 64 50, 60 30, 58 14, 50 8"), *sym(W, "50 26, 57 24, 57 14, 50 9"),
            *sym(K, "50 20, 55 20, 53 14, 50 13"), *both(K, ell(58.5, 47, 2.4, 3, 8)), *both(D, "55 60, 60 58, 62 50, 57 53")]


def crown():
    return [(P, pts("8 74, 26 46, 36 82, 50 50, 64 82, 74 46, 92 74, 84 22, 16 22")), (S, pts("16 22, 84 22, 83 12, 17 12")), *[(S, ell(x, y, 5, 5, 10)) for x, y in ((8, 77), (36, 85), (64, 85), (92, 77), (50, 53))],
            *[(W, pts(f"{x} 36, {x + 5} 30, {x} 24, {x - 5} 30")) for x in (30, 50, 70)]]


def owl():
    return [*both(P, "56 84, 82 98, 80 70"), *sym(P, "50 84, 70 84, 84 66, 82 34, 66 10, 50 4"), *both(W, ell(65, 62, 16, 16, 16)), *both(S, ell(64, 62, 10, 10, 14)), *both(K, ell(63, 62, 5, 5, 10)), *sym(S, "50 58, 56 54, 50 40"),
            *sym(L, "50 38, 64 38, 66 24, 58 12, 50 8"), *[(D, pts(f"{x} {y}, {x + 7} {y}, {x + 3.5} {y - 6}")) for x, y in ((38, 34), (46.5, 34), (55, 34), (42, 25), (51, 25), (46.5, 16))]]


SHAPES = {f.__name__: f for f in (cat, eagle, dog, wolf, horse, knight, spartan, viking, songbird, comet, bolt, bee, ram, bear, anchor, pirate, devil, flame, shamrock, patriot, axes, maple, antlers, crown, owl)}
TEAMS = {
    "eagle": "Eagle Hawk Falcon Kestrel Raven Griff Gryph Thunderbird Crane Aviator Pilot Snowbird", "bear": "Bearcat Bear Grizzl Beaver Gremlin Muskrat", "cat": "Panther Wildcat Cougar Tiger Bobcat Lion Jaguar Puma Bengal Saber Sabre Lynx Cobra Gator",
    "wolf": "Wolverine Wolf Wolves Huskies Coyote", "dog": "Bulldog Terrier Greyhound", "horse": "Mustang Bronc Colt Charger Stallion Mule Cowboy Zebra Gazelle Raider Rough Rayder Dreadnaught", "knight": "Knight Crusader Lancer Cavalier Squire Swords Guardian Defender Legend",
    "spartan": "Trojan Spartan Titan Gladiator Warrior Soldier Vulcan Magi Sentinel", "viking": "Viking Norse North Nordic Marauder Vandal Saxon", "songbird": "Cardinal Jay Oriole Redwing Chix Robin Dux", "comet": "Comet Rocket Jets Cosmos Martian Speed Venture",
    "bolt": "Hurricane Bolt Lightning Storm Bluestreak Electr", "bee": "Hornet Jacket Bees", "ram": "Rams Bison Aggies", "anchor": "Laker Sailor Mariner Navigator Clipper Captain Tars Portager Shorian Islander Marlin Shark River Lakes Ramblers", "pirate": "Pirate Buccaneer Corsair",
    "devil": "Devil", "flame": "Phoenix Blazer", "shamrock": "Shamrock Irish", "patriot": "Patriot Ranger Star Pioneer Highlander Minute Mountie Mounties", "axes": "Lumber Logger Rail Miner Nimrod Hatchet Mountaineer Copper Hematite Tractor Iron Doughboy Technician",
    "maple": "Maple", "antlers": "Buck Stag Elk Deer", "crown": "Royal King Monarch Duke Saint Emerald Pharaoh", "owl": "Owl"}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", type=Path, help="also draw them all")
    a = ap.parse_args()
    out = {n: [[t, *(round(c / 50.0 - 1.0, 3) for q in p for c in q)] for t, p in f() if len(p) > 2] for n, f in SHAPES.items()}
    teams = {w: n for n, words in TEAMS.items() for w in words.split()}
    (ROOT / "data/school_mascots.json").write_text(json.dumps({"shapes": out, "teams": teams}, separators=(",", ":")) + "\n")
    print(len(out), "mascots,", sum(len(p) for s in out.values() for p in s) // 2, "points")
    if a.sheet:
        from PIL import Image, ImageDraw
        cols, n = 7, 230
        im = Image.new("RGB", (cols * n, -(-len(out) // cols) * n), (226, 224, 216))
        d = ImageDraw.Draw(im)
        sets = [((20, 50, 110), (240, 190, 40)), ((150, 20, 30), (240, 240, 240)), ((20, 90, 50), (245, 200, 50)), ((90, 30, 110), (200, 200, 205)), ((235, 110, 20), (30, 30, 35))]
        for k, (name, s) in enumerate(out.items()):
            p, q = sets[k % len(sets)]
            tone = [p, q, (250, 250, 248), (24, 24, 28), tuple(int(c * 0.68) for c in p), tuple(int(c + (255 - c) * 0.35) for c in p)]
            x, y = k % cols * n + n // 2, k // cols * n + n // 2
            for t, *v in s:
                d.polygon([(x + v[i] * n * 0.46, y - v[i + 1] * n * 0.46) for i in range(0, len(v), 2)], fill=tone[t])
            d.text((x - n // 2 + 4, y + n // 2 - 14), name, fill="black")
        im.save(a.sheet)


if __name__ == "__main__":
    main()
