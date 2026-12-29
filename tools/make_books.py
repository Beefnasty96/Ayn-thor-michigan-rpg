#!/usr/bin/env python3
"""Makes everything there is to read: books, picture books, magazines and comics, each with a cover of its own.

The lists are tools/books/*.txt, the pictures on the covers tools/books/motifs.py. Writes
  game/data/books.json    title, author, what it is about, how much joy and fun it gives
  game/data/covers.bin    the covers as one sees them while reading, .webp after .webp ("at" in books.json says where)
and gives make_weed_textures.py the small covers (48 pixels per foot, tools/texel.py) for books that lie about in the world:
run that afterwards.

  python3 tools/make_books.py [--sheet DIR] [--only thriller,comic]     DIR: pictures of all covers to look at
"""
import argparse
import io
import json
import math
import random
import re
import sys
import unicodedata
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import pyproj
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent / "books"))
import motifs as mo
from make_mall_signs import font
from motifs import BLACK, INK, WHITE, YELLOW, Pen, eyes, lit, mix, star_pts

ROOT = Path(__file__).resolve().parent.parent
LISTS = Path(__file__).parent / "books"
W, H = 320, 480                      # of a cover on the screen
UP = 2                               # drawn so many times larger
CELL = (28, 40)                      # of one on the world's sheet, and how many are on a layer of 256 pixels
ACROSS, DOWN = 9, 6
# Width and height in meters: the same as "look" in ItemKinds.
SIZES = {"book": (0.15, 0.22), "paperback": (0.11, 0.17), "picture_book": (0.22, 0.26), "magazine": (0.21, 0.28), "comic": (0.168, 0.258), "newspaper": (0.28, 0.21), "manual": (0.18, 0.24)}
SERIF = "serif"
COLORS = {"red": (198, 46, 42), "blue": (44, 96, 176), "green": (62, 134, 70), "teal": (32, 128, 136), "purple": (106, 64, 148), "orange": (226, 118, 36), "yellow": (240, 190, 50), "brown": (130, 88, 54)}
PLACE = pyproj.Transformer.from_crs(4326, 3078, always_xy=True).transform      # where a newspaper is printed, in the kilometers of the game
NOT_ALIVE = {"door", "skull", "bomb"}


def slug(text):
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower().replace("'", "")
    return re.sub(r"[^a-z0-9]+", "_", text).strip("_")


def catalog():
    out = []
    for name in ("books", "kids", "magazines", "comics", "newspapers", "skills"):
        kind, series = "", None
        for n, line in enumerate((LISTS / f"{name}.txt").read_text().splitlines(), 1):
            if not line.strip() or line.startswith("#"):
                continue
            if line.startswith("@"):
                kind = line[1:].strip()
                continue
            if line.startswith("="):
                p = [s.strip() for s in line[1:].split("|")]
                assert len(p) == (7 if kind == "newspaper" else 6), (name, n, line)
                series = p
                continue
            p = [s.strip() for s in line.split("|")]
            if kind == "comic":
                assert len(p) == 6, (name, n, line)
                s = series
                b = {"n": p[1], "by": s[1], "f": kind, "g": s[2], "joy": int(p[2]), "fun": int(p[3]), "p": 32, "x": p[4], "m": s[3], "s": s[0], "no": int(p[0]), "hue": s[4], "m2": p[5], "id": f"{slug(s[0])}_{p[0]}"}
            elif kind == "newspaper":
                assert len(p) == 9, (name, n, line)
                s = series
                more = [q.split(": ", 1) for q in p[6:8]]
                b = {"n": p[1], "by": s[0], "f": kind, "g": "news", "joy": int(p[2]), "fun": int(p[3]), "p": 8, "x": p[5], "m": p[4], "day": p[0], "town": s[1], "w": [round(v / 1000) for v in PLACE(float(s[2]), float(s[3]))],
                     "more": more, "ad": p[8], "motto": s[4], "face": s[5], "price": s[6], "id": f"{slug(s[0])}_{slug(p[0])}"}
            elif kind == "manual":
                assert len(p) == 9, (name, n, line)
                b = {"n": p[2], "by": p[3], "f": kind, "g": "skill", "joy": int(p[4]), "fun": int(p[5]), "p": int(p[6]), "x": p[8], "m": p[7], "skill": p[0], "vol": int(p[1]), "id": f"skill_{slug(p[2])}"}
            else:
                assert len(p) == 8, (name, n, line)
                b = {"n": p[0], "by": p[1], "f": kind, "g": p[2], "joy": int(p[3]), "fun": int(p[4]), "p": int(p[5]), "x": p[7], "m": p[6], "id": slug(p[0])}
            assert all(callable(getattr(mo, b[k], None)) for k in ("m", "m2") if k in b), (name, n, line)
            assert -15 <= b["joy"] <= 30 and -12 <= b["fun"] <= 46, (name, n, line)
            out.append(b)
    ids = [b["id"] for b in out]
    assert len(set(ids)) == len(ids), sorted(i for i in ids if ids.count(i) > 1)
    return out


# ------------------------------------------------------------------ letters

def wrap(text, face, size, wide):
    f = font(face, size)
    lines, line = [], ""
    for w in text.split():
        t = (line + " " + w).strip()
        if line and f.getlength(t) > wide:
            lines.append(line)
            line = w
        else:
            line = t
    return lines + [line]


def words(d, box, text, face, ink, edge=None, most=90, lines=6, align="m", shadow=None, gap=1.14, thick=0.07):
    """Text as large as it goes into x, y, w, h (of the finished cover). align: m in the middle, t at the top, b at the bottom."""
    x, y, w, h = (v * UP for v in box)
    size = int(most * UP)
    while size > 8:
        got = wrap(text, face, size, w)
        f = font(face, size)
        boxes = [f.getbbox(s, anchor="ls") for s in got]
        top, low = max(-b[1] for b in boxes), max(b[3] for b in boxes)
        step = (top + low) * gap
        tall = top + low + step * (len(got) - 1)
        if len(got) <= lines and tall <= h and max(b[2] - b[0] for b in boxes) <= w:
            break
        size = int(size * 0.94)
    at = y + {"m": (h - tall) / 2, "t": 0, "b": h - tall}[align] + top
    q = max(1, round(size * thick)) if edge is not None else 0
    for s, b in zip(got, boxes):
        p = (x + (w - (b[2] - b[0])) / 2 - b[0], at)
        if shadow is not None:
            d.text((p[0] + size * 0.07, p[1] + size * 0.07), s, font=f, fill=shadow, anchor="ls", stroke_width=q, stroke_fill=shadow)
        d.text(p, s, font=f, fill=ink, anchor="ls", stroke_width=q, stroke_fill=edge)
        at += step
    return tall / UP


def rect(d, x0, y0, x1, y1, c, line=None, wide=0):
    d.rectangle([x0 * UP, y0 * UP, x1 * UP - 1, y1 * UP - 1], fill=c, outline=line, width=wide * UP)


def poly(d, pts, c):
    d.polygon([(x * UP, y * UP) for x, y in pts], fill=c)


def oval(d, x, y, rx, ry, c):
    d.ellipse([(x - rx) * UP, (y - ry) * UP, (x + rx) * UP, (y + ry) * UP], fill=c)


def pen(d, x, y, r, **more):
    return Pen(d, x * UP, y * UP, r * UP, **more)


# ------------------------------------------------------------------ grounds

def facets(d, r, a, b, y0=0, y1=H, n=5, noise=0.09):
    """A ground of flat triangles from color a above to b below."""
    m = max(2, round(n * (y1 - y0) / W))
    pts = [[(W * i / n + (r.uniform(-0.3, 0.3) * W / n if 0 < i < n else 0), y0 + (y1 - y0) * j / m + (r.uniform(-0.3, 0.3) * (y1 - y0) / m if 0 < j < m else 0)) for i in range(n + 1)] for j in range(m + 1)]
    for j in range(m):
        for i in range(n):
            q = (pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i])
            for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3])) if (i + j) % 2 else ((q[0], q[1], q[3]), (q[1], q[2], q[3])):
                k = (sum(p[1] for p in t) / 3 - y0) / (y1 - y0)
                poly(d, t, lit(mix(a, b, k), 1 + r.uniform(-noise, noise)))


def rays(d, x, y, a, b, n=16, turn=0.0):
    rect(d, 0, 0, W, H, a)
    for k in range(n):
        t = turn + math.tau * k / n
        poly(d, [(x, y), (x + 800 * math.cos(t), y + 800 * math.sin(t)), (x + 800 * math.cos(t + math.pi / n), y + 800 * math.sin(t + math.pi / n))], b)


def dots(d, r, c, y0, y1, up=True):
    """The dots of cheap printing, larger to one side."""
    for j in range(int((y1 - y0) / 9)):
        for i in range(-1, int(W / 9) + 1):
            k = j / ((y1 - y0) / 9)
            q = 4.2 * (1 - k if up else k)
            if q > 0.6:
                oval(d, i * 9 + (4.5 if j % 2 else 0), y0 + j * 9, q, q, c)


def stars(d, r, n, y1=H, c=WHITE):
    for _ in range(n):
        q = r.choice((0.8, 1.1, 1.6))
        oval(d, r.uniform(0, W), r.uniform(0, y1), q, q, c)


def hills(d, r, y, c, n=3, high=46):
    for k in range(n):
        q = lit(c, 1.25 - 0.25 * k)
        pts = [(0, H)]
        x = 0
        while x <= W + 40:
            pts.append((x, y + k * high * 0.8 + r.uniform(-high, high) * 0.5))
            x += r.uniform(40, 90)
        poly(d, pts + [(W, H)], q)


def pines(d, r, y, c, n=9):
    for _ in range(n):
        x, s = r.uniform(-5, W + 5), r.uniform(18, 46)
        for k in range(3):
            poly(d, [(x, y - s * 1.5 + k * s * 0.4), (x + s * (0.22 + k * 0.10), y - s * 0.9 + k * s * 0.45), (x - s * (0.22 + k * 0.10), y - s * 0.9 + k * s * 0.45)], c)


def frame(d, m, c, wide=2):
    d.rectangle([m * UP, m * UP, (W - m) * UP, (H - m) * UP], outline=c, width=wide * UP)


def spine(d, c):
    """The fold along the left side."""
    rect(d, 0, 0, 7, H, lit(c, 0.72))
    rect(d, 7, 0, 9, H, lit(c, 1.18))


def picture(d, b, x, y, s, c=None, face=None, shadow=True, **more):
    fn = getattr(mo, b["m"])
    if shadow:
        fn(pen(d, x + s * 0.07, y + s * 0.09, s, tint=more.pop("dark", (0, 0, 0)), **more), None)
    fn(pen(d, x, y, s, **more), c)
    if face and b["m"] in ("mitten", "pickle", "cheese", "bread", "wrench", "snow", "planet", "door", "corn", "wave", "fist", "cherry", "book", "house", "car", "truck", "tree", "moon", "sun", "tractor", "ship", "lighthouse", "burger", "hat", "bomb", "umbrella", "heart", "fire", "star"):
        at = {"wrench": (-0.55, 0.50), "bomb": (-0.05, 0.12), "door": (0, 0.05), "car": (0, -0.18), "truck": (0.42, -0.02), "wave": (-0.45, 0.35), "corn": (0, -0.3), "ship": (0, 0.25), "fist": (0, 0.0), "cheese": (-0.1, 0.22), "umbrella": (0, -0.35), "house": (0, 0.0), "bread": (0, 0.10),
              "mitten": (-0.05, -0.28), "tractor": (0.3, 0.05), "lighthouse": (0, -0.02), "burger": (0, -0.35), "hat": (0, -0.22), "cherry": (-0.44, 0.42), "heart": (0, -0.1), "tree": (0, 0.1), "fire": (0, 0.35)}.get(b["m"], (0, -0.05))
        size = {"wrench": 0.55, "car": 0.62, "truck": 0.5, "ship": 0.6, "cherry": 0.6, "lighthouse": 0.5, "corn": 0.7, "tractor": 0.6, "house": 0.7}.get(b["m"], 1.0)
        p = pen(d, x + at[0] * s, y + at[1] * s, s * size, **{k: v for k, v in more.items() if k != "turn"})
        eyes(p, mood=face)


# ------------------------------------------------------------------ books

def pick(r, *all_):
    return all_[r.randrange(len(all_))]


def c_thriller(d, b, r):
    a, k = pick(r, ((24, 26, 38), (150, 30, 32)), ((16, 30, 44), (30, 90, 120)), ((30, 24, 30), (206, 96, 34)), ((18, 32, 30), (66, 116, 82)), ((38, 34, 30), (190, 160, 90)))
    facets(d, r, a, k, n=4, noise=0.14)
    top = r.random() < 0.5
    hot = pick(r, (236, 64, 52), (246, 196, 60), WHITE, (120, 214, 226))
    if top:
        words(d, (18, 14, W - 36, 26), b["by"].upper(), "cond", hot, most=24, lines=1)
        words(d, (16, 48, W - 32, 170), b["n"].upper(), "cond", WHITE, most=74, lines=5, align="t", shadow=(0, 0, 0))
        picture(d, b, W / 2 + r.uniform(-20, 20), 330, 104, turn=r.uniform(-0.3, 0.3))
    else:
        picture(d, b, W / 2 + r.uniform(-20, 20), 140, 104, turn=r.uniform(-0.3, 0.3))
        words(d, (16, 262, W - 32, 160), b["n"].upper(), "cond", WHITE, most=74, lines=5, shadow=(0, 0, 0))
        words(d, (18, 436, W - 36, 28), b["by"].upper(), "cond", hot, most=26, lines=1)


def c_romance(d, b, r):
    a, k = pick(r, ((250, 206, 176), (216, 98, 116)), ((244, 214, 226), (150, 92, 156)), ((254, 226, 170), (228, 124, 90)), ((190, 220, 236), (120, 110, 176)), ((252, 214, 206), (178, 44, 72)))
    facets(d, r, a, k, n=5, noise=0.05)
    oval(d, W / 2, 292, 92, 92, lit(a, 1.12))
    hills(d, r, 356, lit(k, 0.72), 3, 34)
    for s in (-1, 1):
        # Two people close to each other, seen against the sky.
        p = pen(d, W / 2 + s * 24, 318, 56, tint=lit(k, 0.34))
        p.oval(s * -0.10, -0.62, 0.24, 0.29, INK)
        p.poly([(-0.36, 0.95), (-0.32, -0.16), (0, -0.40), (0.32, -0.16), (0.36, 0.95)], INK)
        if s < 0:
            p.poly([(-0.32, -0.75), (-0.05, -0.92), (0.10, -0.6), (-0.30, 0.02), (-0.44, -0.2)], INK)
    face = pick(r, "hand2", "script", "brush")
    face = {"hand2": "script"}.get(face, face)
    words(d, (18, 34, W - 36, 150), b["n"], face, WHITE, edge=lit(k, 0.5), most=54, lines=4, thick=0.05)
    picture(d, b, W - 52, 424, 30, turn=0.15)
    words(d, (18, 440, W - 112, 26), b["by"], SERIF, WHITE, most=22, lines=1)


def c_horror(d, b, r):
    a, k = pick(r, ((10, 12, 20), (52, 70, 60)), ((14, 8, 16), (92, 22, 30)), ((8, 14, 26), (44, 60, 96)), ((20, 14, 10), (110, 62, 24)))
    facets(d, r, a, k, n=5, noise=0.18)
    glow = lit(k, 1.9)
    for q in range(5):
        oval(d, W / 2, 300, 132 - q * 18, 132 - q * 18, mix(k, glow, q / 5))
    picture(d, b, W / 2, 304, 92, turn=r.uniform(-0.12, 0.12))
    pines(d, r, H + 6, (6, 8, 10), 12)
    words(d, (14, 22, W - 28, 150), b["n"], "horror", pick(r, (222, 40, 34), (232, 226, 200), (170, 214, 90)), edge=BLACK, most=72, lines=4, thick=0.04)
    words(d, (20, 440, W - 40, 26), b["by"].upper(), "cond", WHITE, most=24, lines=1)


def c_scifi(d, b, r):
    a, k = pick(r, ((14, 14, 42), (96, 40, 120)), ((8, 24, 44), (20, 110, 128)), ((34, 12, 34), (204, 74, 54)), ((10, 12, 26), (44, 60, 130)))
    facets(d, r, a, k, n=4, noise=0.10)
    stars(d, r, 90, 380)
    x, y = r.uniform(30, W - 30), r.uniform(180, 250)
    oval(d, x, y, 66, 66, lit(k, 1.35))
    oval(d, x + 9, y + 9, 57, 57, lit(k, 1.15))
    poly(d, [(0, H), (0, 416), (90, 396), (180, 424), (W, 392), (W, H)], lit(a, 0.6))
    picture(d, b, W / 2, 306, 92, turn=r.uniform(-0.25, 0.25))
    words(d, (14, 20, W - 28, 128), b["n"].upper(), pick(r, "tech", "italic"), pick(r, (255, 224, 96), (150, 240, 246), WHITE, (255, 150, 90)), edge=BLACK, most=50, lines=4, thick=0.06)
    words(d, (20, 442, W - 40, 22), b["by"].upper(), "tech", WHITE, most=18, lines=1)


def c_fantasy(d, b, r):
    a, k = pick(r, ((44, 66, 74), (20, 32, 46)), ((92, 40, 40), (36, 18, 26)), ((50, 74, 46), (22, 34, 26)), ((82, 62, 104), (30, 24, 50)))
    facets(d, r, a, k, n=5)
    gold = (226, 186, 94)
    hills(d, r, 356, lit(k, 0.9), 2, 60)
    frame(d, 9, gold, 2)
    frame(d, 15, gold, 1)
    for x in (12, W - 12):
        for y in (12, H - 12):
            poly(d, [(x - 9, y), (x, y - 9), (x + 9, y), (x, y + 9)], gold)
    oval(d, W / 2, 284, 98, 98, gold)
    oval(d, W / 2, 284, 93, 93, lit(a, 1.35))
    picture(d, b, W / 2, 284, 74)
    words(d, (28, 30, W - 56, 140), b["n"], "didone", gold, edge=lit(k, 0.5), most=52, lines=5, thick=0.05)
    words(d, (28, 420, W - 56, 28), b["by"], SERIF, WHITE, most=23, lines=1)


def c_western(d, b, r):
    a, k = pick(r, ((250, 206, 120), (214, 92, 44)), ((244, 184, 110), (140, 60, 60)), ((252, 226, 160), (196, 120, 60)))
    facets(d, r, k, a, y1=330, n=5, noise=0.05)
    oval(d, W * r.uniform(0.3, 0.7), 268, 54, 54, (255, 236, 170))
    for x, w, h in ((-10, 110, 76), (190, 90, 110), (100, 60, 44)):
        poly(d, [(x, 334), (x + 12, 334 - h), (x + w - 12, 334 - h), (x + w, 334)], (150, 66, 44))
        poly(d, [(x + w * 0.6, 334), (x + w * 0.62, 334 - h), (x + w - 12, 334 - h), (x + w, 334)], (118, 50, 38))
    facets(d, r, (206, 142, 80), (150, 92, 52), y0=330, n=5, noise=0.07)
    picture(d, b, W / 2, 344, 78, turn=r.uniform(-0.15, 0.15))
    words(d, (16, 22, W - 32, 132), b["n"].upper(), "west", (96, 34, 24), edge=(255, 238, 196), most=56, lines=4, thick=0.06)
    words(d, (20, 440, W - 40, 26), b["by"], "west", (255, 238, 196), most=22, lines=1)


def c_comedy(d, b, r):
    a, k = pick(r, ((255, 208, 60), (232, 66, 52)), ((92, 196, 214), (250, 240, 220)), ((250, 134, 96), (255, 238, 150)), ((150, 208, 96), (40, 92, 78)), ((246, 170, 196), (110, 52, 120)), ((250, 244, 230), (226, 74, 60)))
    if r.random() < 0.5:
        rays(d, W / 2, 312, a, lit(a, 1.08), 14, r.random())
    else:
        rect(d, 0, 0, W, H, a)
        oval(d, W / 2, 318, 132, 132, lit(a, 1.12))
    picture(d, b, W / 2, 312, 104, face="funny", turn=r.uniform(-0.12, 0.12))
    ink = k if mo_dist(a, k) > 170 else INK
    words(d, (16, 22, W - 32, 160), b["n"], pick(r, "brush", "slab", "heavy", "round"), ink, most=56, lines=5)
    words(d, (20, 442, W - 40, 24), b["by"], "round", ink, most=20, lines=1)


def mo_dist(a, b):
    return sum(abs(x - y) for x, y in zip(a, b))


def c_classic(d, b, r):
    c = pick(r, (96, 34, 36), (34, 62, 50), (36, 48, 84), (70, 48, 34), (62, 44, 72))
    rect(d, 0, 0, W, H, c)
    gold = (222, 186, 104)
    for y in range(-1, 13):
        for x in range(-1, 9):
            q = (x * 42 + (21 if y % 2 else 0), y * 42)
            poly(d, [(q[0], q[1] - 9), (q[0] + 6, q[1]), (q[0], q[1] + 9), (q[0] - 6, q[1])], lit(c, 1.16))
    spine(d, c)
    d.rectangle([22 * UP, 18 * UP, (W - 14) * UP, (H - 18) * UP], outline=gold, width=2 * UP)
    rect(d, 46, 60, W - 38, 232, lit(c, 0.72), gold, 2)
    words(d, (56, 68, W - 104, 118), b["n"], "didone", gold, most=40, lines=5)
    words(d, (56, 192, W - 104, 30), b["by"], SERIF, gold, most=19, lines=2)
    oval(d, W / 2 + 4, 342, 80, 80, gold)
    oval(d, W / 2 + 4, 342, 76, 76, lit(c, 0.72))
    picture(d, b, W / 2 + 4, 342, 54)


def c_sad(d, b, r):
    a, k = pick(r, ((196, 206, 214), (112, 126, 142)), ((206, 200, 196), (122, 110, 116)), ((176, 194, 200), (74, 96, 112)))
    facets(d, r, a, k, n=5, noise=0.035)
    hills(d, r, 372, lit(k, 0.82), 2, 22)
    picture(d, b, W * r.uniform(0.32, 0.68), 352, 40, dark=lit(k, 0.7))
    for _ in range(60):
        x, y = r.uniform(0, W), r.uniform(150, H)
        d.line([x * UP, y * UP, (x - 2) * UP, (y + 11) * UP], fill=lit(a, 1.08), width=UP)
    words(d, (30, 52, W - 60, 130), b["n"], SERIF, lit(k, 0.4), most=46, lines=4)
    words(d, (30, 436, W - 60, 24), b["by"], SERIF, WHITE, most=21, lines=1)


def c_memoir(d, b, r):
    c = pick(r, (236, 224, 200), (214, 224, 220), (240, 214, 186), (222, 214, 226))
    rect(d, 0, 0, W, H, c)
    k = pick(r, (70, 110, 126), (150, 84, 58), (84, 112, 74), (122, 82, 112))
    # A photograph, stuck on a little crooked.
    im = Image.new("RGB", (230 * UP, 210 * UP), WHITE)
    e = ImageDraw.Draw(im)
    e.rectangle([10 * UP, 10 * UP, 220 * UP, 178 * UP], fill=lit(k, 1.5))
    e.polygon([(10 * UP, 178 * UP), (10 * UP, 128 * UP), (90 * UP, 110 * UP), (220 * UP, 134 * UP), (220 * UP, 178 * UP)], fill=k)
    getattr(mo, b["m"])(Pen(e, 115 * UP, 98 * UP, 66 * UP), None)
    turned = im.rotate(r.uniform(-5, 5), expand=True, fillcolor=c, resample=Image.BICUBIC)
    d._image.paste(turned, (int(W * UP / 2 - turned.width / 2), 186 * UP))
    words(d, (20, 24, W - 40, 144), b["n"], pick(r, "hand", SERIF, "typewriter"), lit(k, 0.6), most=48, lines=5)
    words(d, (20, 438, W - 40, 26), b["by"], SERIF, lit(k, 0.6), most=22, lines=1)


def c_history(d, b, r):
    a, k = pick(r, ((226, 206, 166), (150, 104, 62)), ((202, 212, 204), (60, 92, 96)), ((230, 198, 160), (134, 56, 44)), ((208, 210, 222), (62, 72, 112)))
    facets(d, r, a, lit(a, 0.86), n=5, noise=0.04)
    rect(d, 0, 206, W, 420, k)
    facets(d, r, lit(k, 1.35), k, y0=212, y1=414, n=6, noise=0.07)
    picture(d, b, W / 2, 314, 84)
    words(d, (20, 26, W - 40, 164), b["n"], pick(r, "slab", "didone", "west"), lit(k, 0.5), most=48, lines=5)
    words(d, (20, 432, W - 40, 30), b["by"].upper(), "sans", lit(k, 0.5), most=17, lines=1)


def c_nature(d, b, r):
    a, k = pick(r, ((190, 222, 236), (76, 132, 78)), ((250, 222, 170), (94, 116, 62)), ((206, 228, 214), (44, 104, 104)))
    facets(d, r, lit(a, 0.94), lit(a, 1.06), n=6, noise=0.03)
    hills(d, r, 330, k, 3, 40)
    pines(d, r, 352, lit(k, 0.55), 10)
    picture(d, b, W / 2, 304, 92)
    rect(d, 0, 26, W, 158, WHITE)
    words(d, (18, 32, W - 36, 120), b["n"], pick(r, "round", SERIF, "sans"), lit(k, 0.5), most=42, lines=4)
    words(d, (20, 438, W - 40, 26), b["by"], "round", WHITE, most=19, lines=1)


def c_cookbook(d, b, r):
    c = pick(r, (208, 60, 52), (62, 126, 92), (236, 158, 52), (74, 118, 170))
    rect(d, 0, 0, W, H, WHITE)
    for k in range(9):
        for q in range(13):
            rect(d, k * 36, q * 37, k * 36 + 36, q * 37 + 37, mix(WHITE, c, (0.0, 0.45, 0.9)[(k % 2) + (q % 2)]))
    oval(d, W / 2 + 4, 310, 126, 126, (150, 150, 150))
    oval(d, W / 2, 304, 126, 126, (246, 246, 242))
    oval(d, W / 2, 304, 96, 96, (228, 230, 230))
    picture(d, b, W / 2, 304, 76)
    rect(d, 18, 20, W - 18, 158, WHITE, c, 3)
    words(d, (28, 28, W - 56, 122), b["n"], pick(r, "script", "round"), lit(c, 0.7), most=46, lines=4)
    rect(d, 40, 440, W - 40, 470, c)
    words(d, (48, 444, W - 96, 22), b["by"], "round", WHITE, most=19, lines=1)


def c_selfhelp(d, b, r):
    c = pick(r, (250, 214, 70), (120, 204, 190), (250, 166, 120), (176, 208, 246))
    facets(d, r, lit(c, 1.12), c, n=3, noise=0.03)
    words(d, (24, 28, W - 48, 210), b["n"], pick(r, "round", "light", "sans"), INK, most=52, lines=6, align="t")
    picture(d, b, W / 2, 336, 74, dark=lit(c, 0.7))
    for k in range(7):
        t = math.pi + math.pi * k / 6
        d.line([(W / 2 + 92 * math.cos(t)) * UP, (336 + 92 * math.sin(t)) * UP, (W / 2 + 108 * math.cos(t)) * UP, (336 + 108 * math.sin(t)) * UP], fill=WHITE, width=5 * UP)
    words(d, (24, 440, W - 48, 24), b["by"], "round", INK, most=19, lines=1)


def c_business(d, b, r):
    c = pick(r, (28, 48, 82), (66, 70, 78), (120, 30, 36), (24, 74, 70))
    rect(d, 0, 0, W, H, (240, 240, 236))
    rect(d, 0, 0, W, 226, c)
    words(d, (22, 26, W - 44, 176), b["n"], "sans", WHITE, most=48, lines=6)
    picture(d, b, W / 2, 334, 78, dark=(190, 190, 190))
    words(d, (22, 440, W - 44, 24), b["by"].upper(), "sans", c, most=17, lines=1)


def c_law(d, b, r):
    c = pick(r, (112, 72, 48), (76, 40, 36), (52, 62, 52))
    rect(d, 0, 0, W, H, (206, 184, 146))
    for y0, y1, q in ((64, 176, c), (196, 216, BLACK), (404, 424, BLACK)):
        rect(d, 0, y0, W, y1, q)
        rect(d, 0, y0 + 3, W, y0 + 5, (226, 190, 110))
        rect(d, 0, y1 - 5, W, y1 - 3, (226, 190, 110))
    spine(d, (206, 184, 146))
    words(d, (26, 74, W - 46, 92), b["n"], SERIF, (236, 206, 130), most=34, lines=4)
    picture(d, b, W / 2 + 4, 310, 60, dark=(166, 144, 108))
    words(d, (26, 434, W - 46, 28), b["by"], SERIF, INK, most=19, lines=1)


def c_reference(d, b, r):
    c = pick(r, (40, 86, 120), (186, 66, 40), (70, 100, 62), (96, 84, 126), (54, 54, 60))
    rect(d, 0, 0, W, H, c)
    for k in range(-6, 12):
        poly(d, [(k * 44, 0), (k * 44 + 22, 0), (k * 44 + 22 + 200, H), (k * 44 + 200, H)], lit(c, 1.07))
    rect(d, 18, 196, W - 18, 412, (238, 234, 222))
    picture(d, b, W / 2, 304, 82, dark=(196, 192, 180))
    words(d, (20, 24, W - 40, 156), b["n"], pick(r, "sans", "slab", "cond"), WHITE, most=48, lines=5)
    words(d, (20, 430, W - 40, 32), b["by"], "sans", WHITE, most=19, lines=1)


def c_poetry(d, b, r):
    c = pick(r, (226, 220, 206), (206, 218, 214), (232, 212, 206), (60, 72, 86))
    ink = WHITE if sum(c) < 300 else (70, 66, 74)
    rect(d, 0, 0, W, H, c)
    oval(d, W / 2, 316, 78, 78, lit(c, 1.25 if ink == WHITE else 0.92))
    picture(d, b, W / 2, 316, 52, shadow=False)
    words(d, (36, 60, W - 72, 130), b["n"], pick(r, "script", SERIF, "didone"), ink, most=44, lines=4)
    words(d, (36, 436, W - 72, 22), b["by"], SERIF, ink, most=20, lines=1)


def c_puzzle(d, b, r):
    c = pick(r, (236, 92, 60), (52, 128, 190), (122, 84, 160), (52, 148, 100))
    rect(d, 0, 0, W, H, c)
    picture(d, b, W / 2, 322, 104, c=lit(c, 1.3), turn=0.08)
    words(d, (18, 24, W - 36, 164), b["n"].upper(), "heavy", YELLOW, edge=BLACK, most=50, lines=5, thick=0.06)
    words(d, (20, 446, W - 40, 20), b["by"], "round", WHITE, most=18, lines=1)


def c_kids(d, b, r):
    a, k = pick(r, ((142, 212, 240), (126, 198, 92)), ((255, 220, 120), (240, 150, 82)), ((60, 66, 128), (66, 116, 110)), ((250, 196, 206), (152, 206, 140)), ((178, 232, 218), (250, 208, 96)))
    rect(d, 0, 0, W, H, a)
    if sum(a) < 330:
        stars(d, r, 34, 260, (255, 240, 170))
    else:
        for _ in range(3):
            x, y = r.uniform(20, W - 20), r.uniform(150, 220)
            for q in ((-20, 4, 18), (0, -5, 24), (22, 3, 17)):
                oval(d, x + q[0], y + q[1], q[2], q[2] * 0.7, lit(a, 1.25))
    oval(d, 60, 510, 250, 150, lit(k, 0.92))
    oval(d, 280, 530, 230, 150, k)
    picture(d, b, W / 2, 316, 112, face="kids", dark=lit(k, 0.7))
    ink = WHITE if sum(a) < 330 else (60, 46, 86)
    words(d, (16, 18, W - 32, 124), b["n"], pick(r, "hand", "script", "round", "brush"), ink, most=52, lines=4)
    words(d, (20, 446, W - 40, 22), b["by"], "hand", INK if sum(k) > 330 else WHITE, most=21, lines=1)


# ------------------------------------------------------------------ magazines

def barcode(d, r, x, y):
    rect(d, x, y, x + 54, y + 34, WHITE)
    q = x + 4
    while q < x + 49:
        w = r.choice((1, 1, 2, 3))
        rect(d, q, y + 4, q + w, y + 30, BLACK)
        q += w + r.choice((1, 2))


def c_magazine(d, b, r):
    name, _, issue = b["n"].partition(": ")
    if b["g"] == "gossip" and b["by"].startswith("Tabloid"):
        rect(d, 0, 0, W, H, (238, 234, 222))
        rect(d, 0, 0, W, 78, (204, 32, 34))
        words(d, (12, 10, W - 24, 58), name.upper(), "cond", WHITE, most=54, lines=1)
        rect(d, 0, 78, W, 246, (250, 222, 40))
        words(d, (12, 86, W - 24, 152), issue.upper(), "heavy", BLACK, most=62, lines=4)
        facets(d, r, (120, 124, 136), (72, 74, 86), y0=246, y1=440, n=5)
        picture(d, b, W / 2, 344, 82)
        poly(d, [(250 + 46 * math.cos(math.tau * k / 24) * (1 if k % 2 else 0.8), 410 + 40 * math.sin(math.tau * k / 24) * (1 if k % 2 else 0.8)) for k in range(24)], (204, 32, 34))
        words(d, (220, 388, 60, 44), "REAL PHOTO!", "heavy", WHITE, most=17, lines=2)
        barcode(d, r, 14, 440)
        words(d, (80, 446, W - 96, 24), "HUNDREDS OF OTHER LIES INSIDE", "cond", INK, most=20, lines=1)
        return
    a, k = {"nature": ((150, 196, 214), (66, 112, 78)), "sports": ((236, 96, 48), (90, 22, 32)), "gossip": ((250, 170, 196), (226, 60, 120)), "business": ((210, 214, 220), (70, 84, 110)),
            "cookbook": ((252, 224, 150), (226, 140, 60))}.get(b["g"], pick(r, ((210, 216, 214), (80, 116, 126)), ((240, 214, 170), (176, 92, 56)), ((196, 212, 190), (88, 122, 80)), ((226, 206, 226), (120, 84, 130))))
    facets(d, r, a, k, n=5, noise=0.05)
    picture(d, b, W / 2 + 10, 290, 122)
    head = WHITE if mo_dist(a, WHITE) > 160 else (196, 36, 40)
    words(d, (10, 12, W - 20, 92), name, {"sports": "italic", "gossip": "round", "business": "didone"}.get(b["g"], pick(r, "slab", "heavy", "didone", "cond")), head, edge=None if head != WHITE else lit(k, 0.45), most=70, lines=2, align="t", thick=0.04)
    if issue:
        rect(d, 0, 388, W, 432, YELLOW)
        words(d, (12, 391, W - 24, 38), issue, "heavy", BLACK, most=28, lines=2)
    lines = {"nature": ["9 LURES THAT LIE", "WHERE TO SIT", "MUD: A GUIDE"], "sports": ["BLOOD! SWEAT! NACHOS!", "HIS OTHER KNEE", "FREE POSTER"], "gossip": ["SHE SAID WHAT?", "WHO WORE LESS?", "QUIZ: IS HE A DUCK?"],
             "business": ["LAYOFFS WE LOVE", "TIES", "PAGE 4: NUMBERS"], "cookbook": ["MORE CHEESE", "LESS SALAD", "ONE PAN, NO SHAME"]}.get(b["g"], ["TESTED: 12 HAMMERS", "GLUE & YOU", "DO IT TWICE"])
    ink = lit(k, 0.4)
    for q, s in enumerate(lines):
        words(d, (8, 124 + q * 40, 92, 36), s, "sans", ink, most=12, lines=3, align="t", gap=1.4)
    barcode(d, r, W - 66, 438)
    words(d, (12, 444, 190, 22), "STILL ONLY $%d.99" % r.randint(2, 7), "cond", WHITE, most=22, lines=1)


# ------------------------------------------------------------------ comics

def skyline(d, r, y, c):
    x = -10
    while x < W:
        w, h = r.uniform(24, 56), r.uniform(40, 150)
        rect(d, x, y - h, x + w, H, lit(c, r.uniform(0.85, 1.15)))
        for j in range(int(h / 14)):
            for i in range(int(w / 11)):
                if r.random() < 0.4:
                    rect(d, x + 4 + i * 11, y - h + 6 + j * 14, x + 8 + i * 11, y - h + 13 + j * 14, (250, 220, 120))
        x += w


def c_comic(d, b, r):
    c = COLORS[b["hue"]]
    rs = random.Random(b["s"])
    other = pick(r, *[q for q in COLORS.values() if mo_dist(q, c) > 120])
    g = b["g"]
    x, y, s, turn = W / 2 + r.uniform(-26, 26), 290 + r.uniform(-12, 12), r.uniform(92, 118), r.uniform(-0.22, 0.22)
    # What is behind.
    if g == "horror":
        facets(d, r, (18, 14, 30), lit(other, 0.62), n=5, noise=0.16)
        oval(d, r.uniform(60, 260), 178, 44, 44, (236, 226, 160))
        pines(d, r, 460, (10, 12, 14), 12)
    elif g in ("space",):
        facets(d, r, (14, 14, 44), lit(other, 0.7), n=4)
        stars(d, r, 80)
        oval(d, r.uniform(40, 280), r.uniform(170, 220), 40, 40, lit(other, 1.2))
    elif g == "western":
        facets(d, r, (250, 200, 110), (214, 104, 54), n=5, noise=0.05)
        for q in (20, 210):
            poly(d, [(q - 30, 400), (q - 14, 280), (q + 70, 280), (q + 92, 400)], (146, 66, 46))
        rect(d, 0, 398, W, H, (196, 136, 76))
    elif g == "war":
        facets(d, r, (206, 196, 150), (110, 112, 78), n=5, noise=0.08)
        for _ in range(3):
            q = (r.uniform(20, W - 20), r.uniform(180, 330), r.uniform(26, 48))
            poly(d, star_pts(q[0], q[1], q[2], 9, 0.55), (250, 180, 60))
            poly(d, star_pts(q[0], q[1], q[2] * 0.6, 9, 0.55), (255, 236, 150))
        hills(d, r, 392, (90, 88, 58), 2, 30)
    elif g == "crime":
        facets(d, r, (44, 48, 66), (18, 20, 30), n=4, noise=0.12)
        skyline(d, r, 330, (34, 36, 52))
        poly(d, [(x - 24, 120), (x + 24, 120), (x + 150, H), (x - 150, H)], (92, 90, 84))
    elif g == "romance":
        facets(d, r, (252, 206, 200), (232, 116, 136), n=5, noise=0.04)
        for _ in range(9):
            mo.heart(pen(d, r.uniform(0, W), r.uniform(120, 420), r.uniform(8, 18)), (250, 160, 176))
    elif g == "fantasy":
        facets(d, r, lit(other, 1.2), lit(other, 0.5), n=5)
        hills(d, r, 360, lit(other, 0.55), 3, 70)
    elif g == "hero" and r.random() < 0.5:
        facets(d, r, lit(other, 1.1), lit(other, 0.6), n=4)
        skyline(d, r, 400, lit(other, 0.42))
    else:
        way = r.randrange(3)
        if way == 0:
            rays(d, x, y, other, lit(other, 1.18), 14, r.random())
        elif way == 1:
            rect(d, 0, 0, W, H, lit(other, 1.25))
            dots(d, r, other, 120, H, False)
        else:
            rect(d, 0, 0, W, H, lit(other, 1.2))
            poly(d, star_pts(x, y, 170, 11, 0.72, r.random()), YELLOW if mo_dist(other, YELLOW) > 150 else WHITE)
    # Who it is about.
    alive = "hero" if g == "hero" else "funny" if g in ("funny", "western") else None
    also = {**b, "m": b["m2"]}
    way = r.randrange(4)
    side = 1 if r.random() < 0.5 else -1
    if way == 0:                         # huge, behind them
        picture(d, also, W / 2 - side * 20, 226, 150, shadow=False, turn=turn * 0.5)
        x, y, s = W / 2 + side * 34, 336, 78
    elif way == 1:                       # face to face
        x, y, s = W / 2 - side * 62, 300, 80
        picture(d, also, W / 2 + side * 78, 246, 70, turn=side * 0.12)
    elif way == 2:                       # small, all around them
        for k in range(6):
            t = math.tau * k / 6 + turn
            picture(d, also, W / 2 + 118 * math.cos(t), 278 + 122 * math.sin(t), 28, turn=t * 0.3)
        x, y, s = W / 2, 278, 84
    else:                                # in front of them
        x, y, s = W / 2 - side * 22, 240, 100
    if g == "hero":
        cape = lit(c, 0.62) if mo_dist(c, (198, 46, 42)) > 90 else (44, 60, 130)
        p = pen(d, x, y, s, turn=turn)
        for k, q in ((0.0, cape), (0.35, lit(cape, 0.75))):
            p.poly([(-0.45 + k, -0.42), (0.45, -0.42), (1.18, 0.95), (0.70, 0.74), (0.30, 1.15), (-0.12 + k * 0.3, 0.80), (-0.62 + k, 1.12), (-1.15 + k * 1.6, 0.86)], q)
    picture(d, b, x, y, s, c=tint_of(b, c), face=alive, turn=turn, flip=r.random() < 0.5)
    if way == 3:
        picture(d, also, W / 2 + side * 72, 364, 58, turn=-turn)
    # The name of the series, always in its own letters, and the title of this one.
    face = {"horror": "horror", "space": "tech", "western": "west", "fantasy": "didone", "war": "stencil", "crime": "cond", "romance": "script", "kids": "round"}.get(g) or rs.choice(("brush", "slab", "italic", "heavy"))
    ink = rs.choice((YELLOW, WHITE, (255, 150, 60))) if g != "horror" else rs.choice(((226, 44, 38), (178, 220, 90), (240, 190, 70)))
    back = lit(c, 0.9)
    poly(d, [(0, 0), (W, 0), (W, 104), (0, 116)], back)
    poly(d, [(0, 116), (W, 104), (W, 108), (0, 121)], INK)
    words(d, (66, 8, W - 76, 92), b["s"], face, ink, edge=INK, most=52, lines=2, shadow=INK, thick=0.08)
    rect(d, 6, 8, 58, 78, WHITE, INK, 2)
    words(d, (9, 12, 46, 20), b["by"].split()[0].upper(), "cond", c, most=14, lines=1)
    words(d, (9, 32, 46, 26), str(b["no"]), "heavy", INK, most=25, lines=1)
    words(d, (9, 60, 46, 13), "%d¢" % rs.choice((25, 60, 75, 95)), "cond", INK, most=14, lines=1)
    f = font("hand", 27 * UP)
    lines = wrap(b["n"], "hand", 27 * UP, (W - 60) * UP)
    wide = max(f.getlength(t) for t in lines) / UP + 26
    high = 31 * len(lines) + 12
    x0 = 12 if r.random() < 0.5 else W - 12 - wide
    rect(d, x0 + 4, H - 16 - high + 4, x0 + wide + 4, H - 12, INK)
    rect(d, x0, H - 16 - high, x0 + wide, H - 16, YELLOW if ink != YELLOW else WHITE, INK, 2)
    words(d, (x0 + 8, H - 12 - high, wide - 16, high - 8), b["n"], "hand", INK, most=27, lines=3, gap=1.1)
    frame(d, 0, INK, 2)


# ------------------------------------------------------------------ newspapers and skill books

def column(d, x, y, w, h, text, size=7.4, ink=INK, face=SERIF):
    """Small print from the top of a box, as much of it as goes in. Returns where it ends."""
    f = font(face, round(size * UP))
    step = size * 1.22
    for s in wrap(text, face, round(size * UP), w * UP):
        if h < step:
            break
        d.text((x * UP, y * UP), s, font=f, fill=ink)
        y += step
        h -= step
    return y


def c_newspaper(d, b, r):
    year = re.search(r"\d{4}", b["day"])
    old = min(max((2020 - int(year.group())) / 130, 0), 1) if year else 0.0
    last = not year
    paper, ink = mix((238, 236, 226), (222, 204, 162), old), mix((26, 26, 28), (60, 46, 34), old)
    rect(d, 0, 0, W, H, paper)
    for _ in range(int(3 + old * 9)):
        q = r.uniform(6, 34)
        oval(d, r.uniform(0, W), r.uniform(0, H), q, q * r.uniform(0.6, 1), lit(paper, r.uniform(0.965, 0.99)))
    words(d, (12, 6, W - 24, 40), b["by"], b["face"], ink, most=40, lines=1)
    d.line([12 * UP, 50 * UP, (W - 12) * UP, 50 * UP], fill=ink, width=2 * UP)
    f = font(SERIF, 8 * UP)
    d.text((13 * UP, 52 * UP), b["day"], font=f, fill=ink)
    d.text(((W - 13) * UP, 52 * UP), b["price"], font=f, fill=ink, anchor="ra")
    d.text((W * UP / 2, 52 * UP), '"' + b["motto"] + '"', font=f, fill=ink, anchor="ma")
    d.line([12 * UP, 64 * UP, (W - 12) * UP, 64 * UP], fill=ink, width=UP)
    high = 128 if last else 96
    words(d, (12, 68, W - 24, high), b["n"], "cond" if last or r.random() < 0.6 else "slab", ink, most=70, lines=4, gap=1.08)
    top = 68 + high + 6
    # The picture, in the dots of cheap printing.
    wide, tall = 168, 150
    im = Image.new("RGB", (wide * UP, tall * UP), (176, 176, 176))
    e = ImageDraw.Draw(im)
    e._image = im
    g = lit((150, 150, 150), r.uniform(1.0, 1.45))
    e.rectangle([0, 0, wide * UP, tall * UP], fill=g)
    e.polygon([(0, tall * UP), (0, (tall - 40) * UP), (wide * UP * 0.4, (tall - 52) * UP), (wide * UP, (tall - 30) * UP), (wide * UP, tall * UP)], fill=lit(g, 0.6))
    getattr(mo, b["m"])(Pen(e, wide * UP / 2, tall * UP / 2, 62 * UP, turn=r.uniform(-0.1, 0.1)), None)
    gray = im.convert("L")
    shot = Image.new("RGB", im.size, paper)
    e = ImageDraw.Draw(shot)
    q = 3
    for j in range(0, im.height, q):
        for i in range((j // q) % 2 * q, im.width, q * 2):
            k = (1 - gray.getpixel((i, j)) / 255) ** 0.75 * q * 1.05
            e.ellipse([i - k, j - k, i + k, j + k], fill=ink)
    left = r.random() < 0.5
    px, cx = (12, 12 + wide + 8) if left else (W - 12 - wide, 12)
    d._image.paste(shot, (px * UP, top * UP))
    d.rectangle([px * UP, top * UP, (px + wide) * UP, (top + tall) * UP], outline=ink, width=UP)
    cw = W - 24 - wide - 8
    size = 11.0
    while size > 7.4 and len(wrap(b["x"], SERIF, round(size * UP), cw * UP)) * size * 1.22 > tall:
        size -= 0.2
    column(d, cx, top - 1, cw, tall + 6, b["x"], size, ink)
    low = top + tall + 6
    rect(d, 12, low, W - 12, low + 1, ink)
    half = (W - 24 - 10) / 2
    for k, (head, story) in enumerate(b["more"]):
        x = 12 + k * (half + 10)
        tall_ = words(d, (x, low + 5, half, 34), head, "slab", ink, most=15, lines=2, align="t")
        column(d, x, low + 10 + tall_, half, H - 52 - (low + 10 + tall_), story, 9.4, ink)
    rect(d, W / 2 - 0.5, low + 4, W / 2 + 0.5, H - 50, ink)
    d.rectangle([12 * UP, (H - 44) * UP, (W - 12) * UP, (H - 10) * UP], outline=ink, width=UP)
    column(d, 18, H - 40, W - 36, 30, b["ad"], 8.8, ink, "typewriter")
    # The fold across its middle.
    band = d._image.crop((0, H * UP // 2 - UP, W * UP, H * UP // 2 + UP))
    d._image.paste(Image.blend(band, Image.new("RGB", band.size, lit(paper, 0.8)), 0.3), (0, H * UP // 2 - UP))


SKILL_COLORS = {"cooking": (176, 60, 44), "mechanics": (52, 78, 104), "first_aid": (164, 40, 48), "aiming": (74, 84, 52), "reloading": (92, 78, 50), "axe": (120, 62, 34), "long_blunt": (84, 66, 58), "sprinting": (36, 108, 120),
                "nimble": (92, 60, 118), "sewing": (148, 72, 104), "strength": (56, 60, 70), "fitness": (40, 112, 82), "fishing": (30, 92, 122)}


def c_manual(d, b, r):
    c = SKILL_COLORS.get(b["skill"], (70, 76, 96))
    gold = (240, 200, 96)
    name = b["skill"].replace("_", " ").upper()
    if b["by"] == "The Numbskull Press":
        rect(d, 0, 0, W, H, (252, 206, 34))
        poly(d, [(0, 0), (W, 0), (W, 176), (0, 206)], (24, 24, 26))
        words(d, (16, 14, W - 32, 158), b["n"], "brush", (252, 206, 34), most=46, lines=5)
        picture(d, b, W / 2, 312, 92, c=None, face="funny", turn=r.uniform(-0.1, 0.1), dark=(196, 152, 20))
        ink = (24, 24, 26)
    else:
        rect(d, 0, 0, W, H, c)
        for k in range(-8, 14):
            poly(d, [(k * 40, 0), (k * 40 + 20, 0), (k * 40 - 180, H), (k * 40 - 200, H)], lit(c, 1.08))
        frame(d, 10, gold, 3)
        frame(d, 17, gold, 1)
        words(d, (30, 28, W - 60, 130), b["n"], pick(r, "didone", "slab"), gold, most=46, lines=5)
        words(d, (30, 164, W - 60, 24), b["by"], SERIF, WHITE, most=19, lines=1)
        oval(d, W / 2, 304, 92, 92, gold)
        oval(d, W / 2, 304, 87, 87, lit(c, 0.62))
        picture(d, b, W / 2, 304, 66)
        ink = lit(c, 0.45)
    rect(d, 28, 418, W - 28, 462, ink, gold, 2)
    words(d, (36, 422, 160, 36), name, "cond", gold, most=30, lines=1)
    for k in range(3):
        q = star_pts(218 + k * 26, 441, 11)
        poly(d, q, gold if k < b["vol"] else lit(ink, 1.9))


def tint_of(b, c):
    """Things that can have any color have that of the series."""
    return c if b["m"] in ("mitten", "door", "rocket", "book", "car", "umbrella") else None


MADE = {"thriller": c_thriller, "romance": c_romance, "horror": c_horror, "scifi": c_scifi, "fantasy": c_fantasy, "western": c_western, "comedy": c_comedy, "classic": c_classic, "sad": c_sad, "memoir": c_memoir,
        "history": c_history, "nature": c_nature, "cookbook": c_cookbook, "selfhelp": c_selfhelp, "business": c_business, "law": c_law, "reference": c_reference, "poetry": c_poetry, "puzzle": c_puzzle, "kids": c_kids}


def cover(b):
    im = Image.new("RGB", (W * UP, H * UP), WHITE)
    d = ImageDraw.Draw(im)
    r = random.Random(b["id"])
    {"comic": c_comic, "magazine": c_magazine, "newspaper": c_newspaper, "manual": c_manual}.get(b["f"], MADE.get(b["g"]))(d, b, r)
    # Somebody may want to read the small print of a newspaper.
    im = im.resize((W * 3 // 2, H * 3 // 2) if b["f"] == "newspaper" else (W, H), Image.LANCZOS)
    out = io.BytesIO()
    im.save(out, "WEBP", quality=72 if b["f"] == "newspaper" else 84, method=6)
    if b["f"] == "newspaper":
        im = im.crop((0, 0, im.width, im.height // 2))          # folded, it shows its upper half
    # On the world's sheet it has no more pixels than its size in feet allows, stretched to the whole cell.
    w, h = (round(m / 0.3048 * 48) for m in SIZES[b["f"]])
    small = im.resize((min(w, CELL[0]), min(h, CELL[1])), Image.LANCZOS).resize(CELL, Image.BICUBIC)
    return out.getvalue(), small


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", type=Path)
    ap.add_argument("--only")
    a = ap.parse_args()
    all_ = catalog()
    if a.only:
        all_ = [b for b in all_ if b["g"] in a.only.split(",") or b["f"] in a.only.split(",")]
    with ProcessPoolExecutor(4) as ex:
        made = list(ex.map(cover, all_, chunksize=8))
    if a.sheet:
        a.sheet.mkdir(parents=True, exist_ok=True)
        for q in range(0, len(all_), 40):
            im = Image.new("RGB", (10 * 200, 4 * 300), "white")
            for k, (data, _) in enumerate(made[q:q + 40]):
                im.paste(Image.open(io.BytesIO(data)).resize((196, 294), Image.LANCZOS), (k % 10 * 200 + 2, k // 10 * 300 + 3))
            im.save(a.sheet / f"covers_{q // 40:02d}.jpg", quality=88)
    if a.only:
        return
    at = 0
    with open(ROOT / "game/data/covers.bin", "wb") as f:
        for b, (data, _) in zip(all_, made):
            b["at"] = [at, len(data)]
            at += len(data)
            f.write(data)
    per = ACROSS * DOWN
    for old in LISTS.glob("small_*.png"):
        old.unlink()
    for q in range(0, len(all_), per):
        im = Image.new("RGB", (256, 256), (90, 84, 78))
        for k, (_, small) in enumerate(made[q:q + per]):
            im.paste(small, (k % ACROSS * CELL[0], k // ACROSS * CELL[1]))
        im.save(LISTS / f"small_{q // per:02d}.png")
    for b in all_:
        del b["m"]
        b.pop("hue", None)
        for k in ("m2", "motto", "face", "price"):
            b.pop(k, None)
    (ROOT / "game/data/books.json").write_text(json.dumps(all_, ensure_ascii=False, separators=(",", ":")).replace("},{", "},\n{") + "\n")
    print(len(all_), "titles,", -(-len(all_) // per), "layers,", at // 1024, "KB of covers")


if __name__ == "__main__":
    main()
