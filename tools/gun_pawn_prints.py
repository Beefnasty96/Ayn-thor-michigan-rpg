"""The prints of the four gun store chains and the four pawn shop chains: faces, names, posters,
letter boards, neon, wall paintings, racks of guns, trays of rings. Part of the weed shops' sheet:
make_weed_textures.py puts JOBS behind its own.

  python3 tools/make_weed_textures.py --sheet sheet.jpg --only GA_FACE,GA_NAME_A
"""
import numpy as np
from PIL import Image, ImageDraw

import make_furniture_textures as mf
from make_furniture_textures import BRIGHT, N, SOBER, _font, _goods, _shade, fat, picture
from print_kit import CREAM, INK, PAPER, board, fade, fit, glow, image, letters, mural, plain, poster, rays, third, tube

GOLD, SILVER = (246, 190, 52), (206, 210, 216)
SKIN, SKIN_LOW = (242, 188, 146), (214, 150, 108)
BARK, ORANGE, PINE = (92, 58, 34), (244, 112, 28), (34, 74, 44)                # Right to Bare Arms
ROSE, LACE, PLUM = (232, 116, 150), (255, 244, 240), (140, 44, 84)             # Granny Get Your Gun
MINT, SPEAR, CANDY = (150, 226, 190), (22, 112, 86), (214, 36, 48)             # The Second Amendmint
BLACK, CHROME, HOT = (18, 18, 22), (200, 206, 214), (232, 40, 30)              # The Compensator
SEA, DEEP_SEA, CORAL = (28, 138, 150), (10, 58, 78), (250, 120, 92)            # The Prawn Shop
GRAVE, ROT, FOG = (44, 26, 66), (136, 206, 74), (120, 110, 150)                # Pawn of the Dead
NEON, VELVET, IVORY = (255, 60, 160), (120, 16, 40), (250, 240, 220)           # Pawnography
SAND, SADDLE, SLIME = (232, 196, 136), (134, 74, 36), (150, 208, 60)           # Hock-a-Loogie


# ------------------------------------------------------------------ drawings

def stroke(d, pts, w, fill, edge=INK, rim=None):
    """A thick line with round ends and joints, and a dark rim."""
    rim = max(3, round(w * 0.12)) if rim is None else rim
    for k, col in (((w / 2 + rim), edge), (w / 2, fill)) if edge else ((w / 2, fill),):
        d.line(pts, fill=col, width=max(1, round(2 * k)), joint="curve")
        for x, y in pts:
            d.ellipse([x - k, y - k, x + k, y + k], fill=col)


def ring(d, cx, cy, rx, ry, fill, edge=INK, w=4):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill, outline=edge, width=w)


def at(cx, cy, r):
    return lambda *p: [(cx + r * x, cy + r * y) for x, y in p]


def star(d, cx, cy, r, fill, edge=None, n=5, deep=0.42, w=3):
    pts = [(cx + r * (1 if k % 2 == 0 else deep) * np.sin(np.pi * k / n), cy - r * (1 if k % 2 == 0 else deep) * np.cos(np.pi * k / n)) for k in range(2 * n)]
    d.polygon(pts, fill=fill, outline=edge, width=w)


def rifle(d, x, y, long, a, wood=(140, 84, 44), metal=(48, 50, 56), scope=False, black=False):
    """A long gun seen from the side; x, y: its trigger, long: butt to muzzle, a: where the muzzle points."""
    c, s = np.cos(a), np.sin(a)
    flip = -1 if c < -0.01 else 1
    p = lambda *q: [(x + long * (u * c - v * flip * s), y + long * (u * s + v * flip * c)) for u, v in q]
    if black:
        d.polygon(p((-0.36, -0.03), (-0.20, -0.03), (-0.20, 0.02), (-0.24, 0.10), (-0.36, 0.11)), fill=metal)
        d.polygon(p((-0.20, -0.02), (-0.04, -0.02), (-0.04, 0.01), (-0.20, 0.01)), fill=metal)
        d.polygon(p((-0.06, -0.05), (0.14, -0.05), (0.14, 0.03), (-0.06, 0.03)), fill=_shade(metal, 1.15))
        d.polygon(p((-0.05, 0.03), (0.01, 0.03), (-0.03, 0.14), (-0.08, 0.13)), fill=metal)
        d.polygon(p((0.05, 0.03), (0.11, 0.03), (0.15, 0.17), (0.09, 0.18)), fill=_shade(metal, 0.8))
        d.polygon(p((0.14, -0.045), (0.40, -0.045), (0.40, 0.025), (0.14, 0.025)), fill=_shade(metal, 0.9))
        d.polygon(p((0.40, -0.02), (0.64, -0.02), (0.64, 0.004), (0.40, 0.004)), fill=metal)
        d.polygon(p((0.36, -0.045), (0.38, -0.10), (0.40, -0.045)), fill=metal)
        d.polygon(p((-0.02, -0.12), (0.12, -0.12), (0.12, -0.065), (-0.02, -0.065)), fill=_shade(metal, 0.7))
        return
    d.polygon(p((-0.36, 0.00), (-0.10, -0.02), (0.00, -0.025), (0.02, 0.03), (-0.08, 0.045), (-0.36, 0.13)), fill=wood)
    d.polygon(p((-0.36, 0.00), (-0.345, 0.00), (-0.345, 0.128), (-0.36, 0.13)), fill=(40, 30, 28))
    d.polygon(p((-0.02, -0.03), (0.40, -0.022), (0.40, 0.012), (0.02, 0.03)), fill=wood)
    d.polygon(p((-0.03, -0.045), (0.12, -0.045), (0.12, -0.005), (-0.03, -0.005)), fill=metal)
    d.polygon(p((0.10, -0.038), (0.64, -0.030), (0.64, -0.012), (0.10, -0.010)), fill=metal)
    d.line(p((0.02, 0.03), (0.03, 0.07), (0.07, 0.07), (0.08, 0.025)), fill=metal, width=max(2, round(long * 0.012)))
    if scope:
        d.polygon(p((-0.02, -0.105), (0.20, -0.115), (0.20, -0.060), (-0.02, -0.070)), fill=(26, 26, 30))


def pistol(d, x, y, w, kind=0, flip=1, slide=(64, 66, 72), grip=(34, 32, 34)):
    """A handgun seen from the side, w wide; x, y: its middle. kind: 0 automatic, 1 revolver, 2 derringer."""
    p = lambda *q: [(x + flip * w * u, y + w * v) for u, v in q]
    if kind == 0:
        d.polygon(p((-0.44, -0.28), (0.50, -0.28), (0.50, -0.10), (-0.40, -0.10)), fill=slide)
        d.polygon(p((-0.40, -0.10), (0.46, -0.10), (0.44, -0.03), (-0.02, -0.02), (-0.10, 0.02), (-0.16, 0.40), (-0.44, 0.40), (-0.34, 0.0)), fill=grip)
        d.line(p((-0.08, 0.0), (-0.06, 0.11), (0.10, 0.11), (0.13, -0.03)), fill=grip, width=max(2, round(w * 0.035)))
        for q in range(4):
            d.line(p((-0.36 + q * 0.04, -0.26), (-0.36 + q * 0.04, -0.13)), fill=_shade(slide, 0.6), width=max(1, round(w * 0.012)))
    elif kind == 1:
        d.polygon(p((0.05, -0.27), (0.50, -0.27), (0.50, -0.15), (0.05, -0.12)), fill=slide)
        d.polygon(p((-0.26, -0.28), (0.06, -0.28), (0.12, -0.02), (-0.20, 0.0)), fill=_shade(slide, 0.9))
        d.rounded_rectangle([min(x - flip * w * 0.13, x + flip * w * 0.08), y - w * 0.22, max(x - flip * w * 0.13, x + flip * w * 0.08), y - w * 0.03], w * 0.04, fill=_shade(slide, 1.35))
        d.polygon(p((-0.26, -0.14), (-0.14, -0.02), (-0.22, 0.16), (-0.24, 0.40), (-0.46, 0.38), (-0.42, 0.06)), fill=grip)
        d.polygon(p((-0.30, -0.36), (-0.24, -0.28), (-0.30, -0.24), (-0.36, -0.32)), fill=slide)
        d.line(p((-0.12, 0.0), (-0.09, 0.11), (0.05, 0.10), (0.07, -0.02)), fill=slide, width=max(2, round(w * 0.035)))
    else:
        d.polygon(p((-0.06, -0.20), (0.40, -0.20), (0.40, 0.02), (-0.06, 0.06)), fill=slide)
        d.line(p((-0.02, -0.09), (0.40, -0.09)), fill=_shade(slide, 0.6), width=max(1, round(w * 0.02)))
        d.polygon(p((-0.06, -0.16), (0.02, 0.05), (-0.16, 0.34), (-0.40, 0.26), (-0.24, 0.0)), fill=grip)


def bear(d, cx, cy, r, line=INK):
    """The bear of Right to Bare Arms: fur everywhere except on the arms, which are a bodybuilder's."""
    p, w = at(cx, cy, r), max(3, round(r * 0.035))
    fur, low = (150, 92, 48), (112, 66, 34)
    for e in (-1, 1):
        q = lambda *v: p(*[(e * a, b) for a, b in v])
        stroke(d, q((0.40, 0.36), (0.80, 0.50)), r * 0.32, SKIN, line, w)                   # upper arm
        stroke(d, q((0.86, 0.46), (0.76, -0.12)), r * 0.24, SKIN, line, w)                  # forearm
        ring(d, *q((0.62, 0.32))[0], r * 0.21, r * 0.19, SKIN, line, w)                      # what one shows
        ring(d, *q((0.64, 0.42))[0], r * 0.20, r * 0.15, SKIN, None, 0)
        stroke(d, q((0.46, 0.38), (0.84, 0.50)), r * 0.24, SKIN, None)
        d.arc([*(np.array(q((0.62, 0.34))[0]) - r * 0.14), *(np.array(q((0.62, 0.34))[0]) + r * 0.14)], 200, 340, fill=SKIN_LOW, width=w)
        x, y = q((0.74, -0.26))[0]
        d.rounded_rectangle([x - r * 0.17, y - r * 0.16, x + r * 0.17, y + r * 0.15], r * 0.09, fill=SKIN, outline=line, width=w)
        for k in range(1, 4):
            d.line([(x - r * 0.17 + k * r * 0.085, y - r * 0.15), (x - r * 0.17 + k * r * 0.085, y)], fill=line, width=max(2, w // 2))
    # A heart for mother.
    x, y = p((-0.66, 0.36))[0]
    for e in (-1, 1):
        d.ellipse([x + e * r * 0.045 - r * 0.055, y - r * 0.07, x + e * r * 0.045 + r * 0.055, y + r * 0.04], fill=(206, 40, 50))
    d.polygon([(x - r * 0.098, y - r * 0.005), (x + r * 0.098, y - r * 0.005), (x, y + r * 0.12)], fill=(206, 40, 50))
    d.polygon(p((-0.46, 0.24), (0.46, 0.24), (0.40, 1.0), (-0.40, 1.0)), fill=ORANGE, outline=line, width=w)       # the vest
    d.polygon(p((-0.15, 0.24), (0.15, 0.24), (0.10, 1.0), (-0.10, 1.0)), fill=low)
    for e in (-1, 1):
        d.rectangle([cx + e * r * 0.28 - r * 0.09, cy + r * 0.62, cx + e * r * 0.28 + r * 0.09, cy + r * 0.78], fill=_shade(ORANGE, 0.8))
        ring(d, cx + e * r * 0.36, cy - r * 0.60, r * 0.15, r * 0.15, fur, line, w)
    ring(d, cx, cy - r * 0.20, r * 0.48, r * 0.46, fur, line, w)
    ring(d, cx, cy + r * 0.00, r * 0.25, r * 0.19, (222, 178, 124), line, w)
    d.ellipse([cx - r * 0.10, cy - r * 0.14, cx + r * 0.10, cy - r * 0.02], fill=line)
    d.arc([cx - r * 0.14, cy - r * 0.10, cx + r * 0.14, cy + r * 0.13], 20, 160, fill=line, width=w)
    for e in (-1, 1):
        d.ellipse([cx + e * r * 0.20 - r * 0.055, cy - r * 0.30, cx + e * r * 0.20 + r * 0.055, cy - r * 0.17], fill=line)
        d.line([(cx + e * r * 0.32, cy - r * 0.38), (cx + e * r * 0.11, cy - r * 0.32)], fill=line, width=w + 1)
    d.pieslice([cx - r * 0.42, cy - r * 0.84, cx + r * 0.42, cy - r * 0.02], 180, 360, fill=ORANGE, outline=line, width=w)
    d.rounded_rectangle([cx - r * 0.52, cy - r * 0.50, cx + r * 0.52, cy - r * 0.38], r * 0.06, fill=_shade(ORANGE, 0.82), outline=line, width=w)


def granny(d, cx, cy, r, line=INK, gun=True):
    """Granny: a bun, glasses, pearls, and both barrels."""
    p, w = at(cx, cy, r), max(3, round(r * 0.035))
    hair = (222, 222, 230)
    if gun:
        rifle(d, cx + r * 0.34, cy + r * 0.52, r * 1.55, -1.05, (150, 88, 44), (60, 62, 70))
    ring(d, cx, cy - r * 0.86, r * 0.21, r * 0.18, hair, line, w)
    d.line(p((-0.30, -0.98), (0.28, -0.76)), fill=(230, 170, 60), width=w + 1)
    d.polygon(p((-0.34, 0.34), (0.34, 0.34), (0.68, 1.0), (-0.68, 1.0)), fill=ROSE, outline=line, width=w)
    d.polygon(p((-0.16, 0.34), (0.16, 0.34), (0.0, 0.66)), fill=LACE, outline=line, width=w)
    for k in range(9):
        a = np.pi * (0.08 + 0.84 * k / 8)
        ring(d, cx + r * 0.27 * np.cos(a), cy + r * (0.34 + 0.16 * np.sin(a)), r * 0.045, r * 0.045, (252, 250, 240), line, 2)
    ring(d, cx, cy - r * 0.24, r * 0.60, r * 0.56, hair, line, w)
    for k in range(9):
        a = np.pi * (1.06 + 0.88 * k / 8)
        ring(d, cx + r * 0.52 * np.cos(a), cy - r * 0.22 + r * 0.48 * np.sin(a), r * 0.13, r * 0.13, hair, (178, 178, 192), max(2, w - 1))
    ring(d, cx, cy - r * 0.10, r * 0.46, r * 0.47, SKIN, line, w)
    for e in (-1, 1):
        d.ellipse([cx + e * r * 0.29 - r * 0.10, cy + r * 0.05, cx + e * r * 0.29 + r * 0.10, cy + r * 0.20], fill=(246, 150, 140))
        ring(d, cx + e * r * 0.20, cy - r * 0.12, r * 0.165, r * 0.155, (222, 240, 250), (190, 60, 110), w + 1)
        d.ellipse([cx + e * r * 0.18 - r * 0.05, cy - r * 0.16, cx + e * r * 0.18 + r * 0.05, cy - r * 0.05], fill=line)
        d.line([(cx + e * r * 0.36, cy - r * 0.40), (cx + e * r * 0.10, cy - r * 0.29)], fill=(170, 170, 180), width=w + 2)
        d.arc([cx + e * r * 0.40 - r * 0.10, cy + r * 0.02, cx + e * r * 0.40 + r * 0.10, cy + r * 0.24], 110 if e > 0 else 10, 170 if e > 0 else 70, fill=SKIN_LOW, width=max(2, w // 2))
    d.arc([cx - r * 0.07, cy - r * 0.06, cx + r * 0.09, cy + r * 0.10], 10, 170, fill=SKIN_LOW, width=w)
    d.arc([cx - r * 0.24, cy - r * 0.06, cx + r * 0.22, cy + r * 0.26], 10, 150, fill=(180, 30, 60), width=w + 2)
    if gun:
        for x, y in p((0.22, 0.72), (0.56, 0.16)):
            ring(d, x, y, r * 0.12, r * 0.10, SKIN, line, w)


def swirl(d, cx, cy, r, a, b, n=6, turn_=0.9, start=0.0):
    """A peppermint."""
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=a)
    for k in range(n):
        edge = []
        for side in (0, 0.5):
            row = []
            for q in range(13):
                s = q / 12
                t = start + 2 * np.pi * (k + side) / n + turn_ * s
                row.append((cx + r * s * np.cos(t), cy + r * s * np.sin(t)))
            edge.append(row)
        t0, t1 = start + 2 * np.pi * k / n + turn_, start + 2 * np.pi * (k + 0.5) / n + turn_
        rim = [(cx + r * np.cos(t0 + (t1 - t0) * q / 8), cy + r * np.sin(t0 + (t1 - t0) * q / 8)) for q in range(9)]
        d.polygon(edge[0] + rim + edge[1][::-1], fill=b)


def minuteman(d, cx, cy, r, line=INK, gun=True):
    """The Second Amendmint: a peppermint that stands ready within a minute."""
    p, w = at(cx, cy, r), max(3, round(r * 0.035))
    if gun:
        rifle(d, cx + r * 0.80, cy + r * 0.42, r * 1.50, -1.50, (140, 80, 40), (90, 94, 102))
    for e in (-1, 1):
        stroke(d, p((e * 0.22, 0.60), (e * 0.26, 0.94)), r * 0.10, PAPER, line, w)
        d.rounded_rectangle([cx + e * r * 0.30 - r * 0.15, cy + r * 0.90, cx + e * r * 0.30 + r * 0.15, cy + r * 1.02], r * 0.05, fill=line)
    if not gun:                                                                             # still in the wrapper
        for e in (-1, 1):
            d.polygon(p((e * 0.50, 0.10), (e * 1.02, -0.22), (e * 0.90, 0.10), (e * 1.02, 0.42)), fill=(226, 246, 238), outline=SPEAR, width=w)
    stroke(d, p((0.46, 0.20), (0.66, 0.40), (0.80, 0.26)), r * 0.09, PAPER, line, w)
    stroke(d, p((-0.46, 0.24), (-0.78, 0.42), (-0.60, 0.60)), r * 0.09, PAPER, line, w)
    d.ellipse([cx - r * 0.62, cy - r * 0.50, cx + r * 0.62, cy + r * 0.74], fill=line)
    swirl(d, cx, cy + r * 0.12, r * 0.58, PAPER, CANDY, 6, 0.9, 0.2)
    ring(d, cx, cy + r * 0.12, r * 0.36, r * 0.34, PAPER, None, 0)
    for e in (-1, 1):
        ring(d, cx + e * r * 0.14, cy + r * 0.04, r * 0.085, r * 0.11, (255, 255, 255), line, w)
        d.ellipse([cx + e * r * 0.13 - r * 0.04, cy + r * 0.00, cx + e * r * 0.13 + r * 0.04, cy + r * 0.11], fill=line)
        d.line(p((e * 0.27, -0.12), (e * 0.07, -0.05)), fill=line, width=w + 1)
        ring(d, cx + e * r * 0.24, cy + r * 0.20, r * 0.05, r * 0.035, (246, 170, 170), None, 0)
    d.arc([cx - r * 0.17, cy + r * 0.10, cx + r * 0.17, cy + r * 0.34], 15, 165, fill=line, width=w)
    # The hat: three corners.
    navy = (30, 44, 92)
    d.pieslice([cx - r * 0.40, cy - r * 0.86, cx + r * 0.40, cy + r * 0.04], 180, 360, fill=navy, outline=line, width=w)
    d.polygon(p((-0.84, -0.42), (-0.40, -0.62), (0, -0.40), (0.40, -0.62), (0.84, -0.42), (0.36, -0.22), (0, -0.28), (-0.36, -0.22)), fill=navy, outline=line, width=w)
    d.line(p((-0.80, -0.42), (-0.40, -0.59), (0, -0.37), (0.40, -0.59), (0.80, -0.42)), fill=GOLD, width=w + 1)
    ring(d, cx - r * 0.42, cy - r * 0.42, r * 0.08, r * 0.08, CANDY, PAPER, w)


def flames(d, cx, cy, wide, high, cols=((150, 24, 20), (232, 60, 24), (250, 150, 30), (255, 222, 90)), n=7, seed=3):
    """A row of licking flames, standing on cy."""
    for k, col in enumerate(cols):
        s, pts = 1 - 0.20 * k, [(cx - wide / 2, cy + 4)]
        for q in range(n * 12 + 1):
            u = q / (n * 12)
            tongue = np.abs(np.sin(np.pi * u * n)) ** 1.6
            tall = 0.62 + 0.38 * np.sin(np.floor(u * n) * 2.3 + seed)
            pts.append((cx - wide / 2 + wide * u + 0.05 * wide * tongue * np.sin(u * 9 + seed), cy - high * s * (0.18 + 0.82 * tongue * tall)))
        d.polygon(pts + [(cx + wide / 2, cy + 4)], fill=col)


def revolver(d, cx, cy, w, line=INK, metal=CHROME, barrel=1.0):
    """The big one, polished; w: how long, cx, cy: its cylinder."""
    p, t = at(cx, cy, w), max(3, round(w * 0.012))
    end = 0.16 + 0.42 * barrel
    d.polygon(p((-0.16, -0.02), (-0.24, 0.10), (-0.30, 0.30), (-0.17, 0.33), (-0.08, 0.10)), fill=(120, 66, 34), outline=line, width=t)
    d.polygon(p((-0.18, -0.13), (0.14, -0.13), (0.14, 0.07), (-0.12, 0.09), (-0.18, 0.0)), fill=metal, outline=line, width=t)
    d.polygon(p((0.10, -0.13), (end, -0.13), (end, -0.02), (0.10, 0.04)), fill=metal, outline=line, width=t)
    d.line(p((0.13, -0.105), (end - 0.02, -0.105)), fill=(250, 252, 255), width=t + 1)
    d.line(p((0.13, -0.03), (end - 0.02, -0.045)), fill=_shade(metal, 0.62), width=t)
    d.polygon(p((end - 0.04, -0.13), (end - 0.01, -0.165), (end - 0.005, -0.13)), fill=line)
    d.polygon(p((end - 0.09, -0.15), (end, -0.15), (end, 0.0), (end - 0.09, 0.0)), fill=_shade(metal, 0.85), outline=line, width=t)
    for q in range(2):
        d.rectangle([cx + w * (end - 0.075 + q * 0.033), cy - w * 0.12, cx + w * (end - 0.055 + q * 0.033), cy - w * 0.03], fill=line)
    d.rounded_rectangle([*p((-0.08, -0.11))[0], *p((0.10, 0.05))[0]], w * 0.03, fill=_shade(metal, 1.1), outline=line, width=t)
    for y in (-0.07, -0.02):
        d.line(p((-0.05, y), (0.07, y)), fill=_shade(metal, 0.6), width=t + 1)
    d.polygon(p((-0.20, -0.19), (-0.15, -0.13), (-0.20, -0.10), (-0.24, -0.16)), fill=_shade(metal, 0.7), outline=line, width=t)
    d.arc([*p((-0.10, 0.02))[0], *p((0.06, 0.17))[0]], 0, 180, fill=line, width=t + 2)


def little_man(d, cx, cy, r, line=INK, barrel=1.0):
    """The Compensator: very small, very sure of himself, and what he carries."""
    p, w = at(cx, cy, r), max(2, round(r * 0.028))
    for e in (-1, 1):
        stroke(d, p((e * 0.10, 0.62), (e * 0.17, 0.88)), r * 0.13, (50, 70, 110), line, w)
        d.rounded_rectangle([cx + e * r * 0.20 - r * 0.12, cy + r * 0.88, cx + e * r * 0.20 + r * 0.12, cy + r * 0.99], r * 0.04, fill=(120, 70, 36), outline=line, width=w)
    d.polygon(p((-0.21, 0.30), (0.21, 0.30), (0.19, 0.68), (-0.19, 0.68)), fill=PAPER, outline=line, width=w)
    ring(d, cx, cy + r * 0.14, r * 0.22, r * 0.22, SKIN, line, w)
    d.pieslice([cx - r * 0.23, cy - r * 0.10, cx + r * 0.23, cy + r * 0.32], 180, 360, fill=HOT, outline=line, width=w)
    d.rounded_rectangle([cx + r * 0.02, cy + r * 0.05, cx + r * 0.38, cy + r * 0.11], r * 0.03, fill=HOT, outline=line, width=w)
    d.rectangle([cx - r * 0.02, cy + r * 0.12, cx + r * 0.20, cy + r * 0.20], fill=line)
    d.ellipse([cx - r * 0.10, cy + r * 0.20, cx + r * 0.21, cy + r * 0.31], fill=(110, 60, 28), outline=line, width=1)
    revolver(d, cx - r * 0.10, cy - r * 0.42, r * 1.62, line, CHROME, barrel)
    for e in (-1, 1):
        stroke(d, p((e * 0.20, 0.38), (e * 0.40, 0.14), (e * 0.32 + 0.02, -0.26)), r * 0.10, SKIN, line, w)


def prawn(d, cx, cy, r, line=INK, chain=True):
    """His Prawnness: a monocle, a top hat, and a chain that somebody never came back for."""
    p, w = at(cx, cy, r), max(3, round(r * 0.032))
    body, low = (255, 146, 104), (226, 92, 66)
    # The tail's fan, the body's rings from the tail up to the neck.
    end = p((-0.38, 0.72))[0]
    for a in (2.5, 3.05, 3.6):
        x, y = end[0] + r * 0.30 * np.cos(a), end[1] - r * 0.30 * np.sin(a) * -1
        stroke(d, [end, (x, y)], r * 0.15, low, line, w)
    ring_at = lambda u: (0.02 + 0.52 * np.cos(u), 0.14 + 0.58 * np.sin(u))
    for k in range(6):                                                                     # legs
        u = 1.75 - k * 0.42
        x, y = ring_at(u)
        stroke(d, p((x * 0.80, y * 0.86), (x * 0.30 - 0.06, y * 0.42 + 0.12)), r * 0.045, low, line, max(2, w // 2))
    for k in range(8):
        u = 2.35 - k * 0.45
        x, y = ring_at(u)
        s = 0.17 + 0.022 * k
        ring(d, cx + r * x, cy + r * y, r * s, r * s, body if k % 2 else _shade(body, 0.93), line, w)
        d.arc([cx + r * (x - s * 0.6), cy + r * (y - s * 0.6), cx + r * (x + s * 0.6), cy + r * (y + s * 0.6)], 250, 20, fill=(255, 200, 170), width=w)
    # Feelers, then the head with its spike.
    for e, (a, b) in enumerate((((-0.42, -0.36), (-1.02, -0.10)), ((-0.40, -0.30), (-0.94, 0.34)))):
        x0, y0 = a
        x1, y1 = b
        pts = p(*[(x0 + (x1 - x0) * s + 0.05 * np.sin(s * 7), y0 + (y1 - y0) * s ** 1.6 - 0.18 * np.sin(np.pi * s)) for s in np.linspace(0, 1, 14)])
        d.line(pts, fill=line, width=w + 4, joint="curve")
        d.line(pts, fill=low, width=w, joint="curve")
    d.polygon(p((-0.58, -0.46), (-0.18, -0.62), (0.26, -0.58), (0.44, -0.30), (0.26, -0.04), (-0.10, -0.04), (-0.44, -0.22)), fill=body, outline=line, width=w)
    d.polygon(p((-0.90, -0.60), (-0.16, -0.63), (-0.40, -0.44)), fill=low, outline=line, width=w)
    ring(d, cx - r * 0.14, cy - r * 0.34, r * 0.15, r * 0.16, (255, 255, 255), line, w)
    d.ellipse([cx - r * 0.24, cy - r * 0.36, cx - r * 0.12, cy - r * 0.22], fill=line)
    d.ellipse([cx - r * 0.34, cy - r * 0.54, cx + r * 0.06, cy - r * 0.14], outline=GOLD, width=w + 3)
    d.line(p((0.04, -0.24), (0.12, 0.02), (0.06, 0.20)), fill=GOLD, width=w)
    d.arc([cx - r * 0.42, cy - r * 0.30, cx - r * 0.06, cy - r * 0.06], 30, 130, fill=line, width=w)
    # The hat.
    d.polygon(p((-0.12, -0.60), (0.40, -0.52), (0.43, -0.60), (-0.09, -0.68)), fill=line)
    d.polygon(p((0.00, -0.66), (0.32, -0.61), (0.38, -1.00), (0.06, -1.05)), fill=(40, 36, 48), outline=line, width=w)
    d.polygon(p((0.01, -0.70), (0.33, -0.65), (0.34, -0.73), (0.02, -0.78)), fill=CORAL)
    if chain:
        pts = p(*[(0.02 + 0.30 * np.cos(t), -0.02 + 0.32 * np.sin(t)) for t in np.linspace(-0.1, 3.0, 12)])
        for x, y in pts:
            ring(d, x, y, r * 0.045, r * 0.045, GOLD, (150, 96, 20), 2)
        x, y = p((0.02, 0.40))[0]
        ring(d, x, y, r * 0.15, r * 0.15, GOLD, (150, 96, 20), w)
        fat(d, x, y, "$", max(8, round(r * 0.24)), (120, 74, 14))


def tomb(d, cx, cy, w, h, words=("R.I.P.",), col=(150, 150, 162), line=INK):
    """A headstone standing on cy."""
    k = max(3, round(w * 0.025))
    for dx, c in ((w * 0.08, _shade(col, 0.6)), (0, col)):
        d.rounded_rectangle([cx - w / 2 + dx, cy - h, cx + w / 2 + dx, cy + w * 0.2], w * 0.48, fill=c, outline=line, width=k)
        d.rectangle([cx - w / 2 + dx, cy - h * 0.5, cx + w / 2 + dx, cy], fill=c, outline=None)
        for e in (-1, 1):
            d.line([(cx + e * w / 2 + dx - e * k / 2, cy - h * 0.55), (cx + e * w / 2 + dx - e * k / 2, cy)], fill=line, width=k)
    for q, word in enumerate(words):
        fit(d, cx, cy - h * 0.66 + q * w * 0.26, word, round(w * 0.27), w * 0.86, (60, 58, 70))
    d.line([(cx + w * 0.30, cy - h * 0.92), (cx + w * 0.20, cy - h * 0.74), (cx + w * 0.30, cy - h * 0.62)], fill=(90, 90, 100), width=k)


def undead(d, cx, cy, r, line=INK, stone=True, what="ring"):
    """The hand of Pawn of the Dead, up out of the ground with something to sell."""
    p, w = at(cx, cy, r), max(3, round(r * 0.035))
    skin, low = ROT, (88, 148, 50)
    if stone:
        tomb(d, cx + r * 0.46, cy + r * 0.72, r * 0.82, r * 1.36, ())
    x0 = -0.22
    stroke(d, p((x0, 0.90), (x0, 0.24)), r * 0.28, skin, line, w)
    d.polygon(p((x0 - 0.20, 0.96), (x0 - 0.21, 0.56), (x0 - 0.12, 0.66), (x0 - 0.04, 0.52), (x0 + 0.06, 0.68), (x0 + 0.16, 0.54), (x0 + 0.21, 0.96)), fill=(90, 70, 110), outline=line, width=w)
    ring(d, cx + r * x0, cy + r * 0.10, r * 0.26, r * 0.27, skin, line, w)
    for q, (dx, up, lean) in enumerate(((-0.21, 0.40, -0.16), (-0.07, 0.52, -0.05), (0.07, 0.48, 0.05))):
        stroke(d, p((x0 + dx, 0.0), (x0 + dx + lean * 0.5, -up * 0.55), (x0 + dx + lean, -up)), r * 0.115, skin, line, w)
        x, y = p((x0 + dx + lean, -up - 0.02))[0]
        d.ellipse([x - r * 0.04, y - r * 0.05, x + r * 0.04, y + r * 0.03], fill=(226, 236, 190))
    stroke(d, p((x0 + 0.19, 0.02), (x0 + 0.38, -0.12), (x0 + 0.36, -0.26)), r * 0.11, skin, line, w)
    stroke(d, p((x0 + 0.18, 0.18), (x0 + 0.42, 0.08), (x0 + 0.50, -0.14)), r * 0.12, skin, line, w)
    ring(d, cx + r * x0, cy + r * 0.12, r * 0.20, r * 0.20, skin, None, 0)
    stroke(d, p((x0 - 0.10, 0.20), (x0 + 0.04, 0.10)), r * 0.03, low, None)                # stitches
    for q in range(3):
        d.line(p((x0 - 0.10 + q * 0.06, 0.13 - q * 0.04), (x0 - 0.06 + q * 0.06, 0.22 - q * 0.04)), fill=line, width=max(2, w // 2))
    x, y = p((x0 + 0.45, -0.42))[0]
    if what == "ring":
        d.ellipse([x - r * 0.15, y - r * 0.12, x + r * 0.15, y + r * 0.18], outline=line, width=w * 4)
        d.ellipse([x - r * 0.13, y - r * 0.10, x + r * 0.13, y + r * 0.16], outline=GOLD, width=w * 2)
        g = at(x, y - r * 0.20, r * 0.15)
        d.polygon(g((-0.9, -0.4), (-0.5, -0.95), (0.5, -0.95), (0.9, -0.4), (0, 0.75)), fill=(170, 236, 255), outline=line, width=w)
        d.line(g((-0.8, -0.4), (0.8, -0.4)), fill=(255, 255, 255), width=max(2, w // 2))
    for q in range(11):
        t = q / 10
        ring(d, cx + r * (-0.62 + 0.86 * t), cy + r * (0.92 + 0.06 * np.sin(q * 2.2)), r * 0.13, r * 0.10, (92, 62, 40) if q % 2 else (112, 76, 48), line, max(2, w - 2))


def showman(d, cx, cy, r, line=INK, piece=IVORY):
    """The pawn of Pawnography: a chess piece with a mustache, a gold chain and nothing to hide."""
    p, w = at(cx, cy, r), max(3, round(r * 0.035))
    low = _shade(piece, 0.8)
    d.rounded_rectangle([*p((-0.62, 0.78))[0], *p((0.62, 1.0))[0]], r * 0.08, fill=piece, outline=line, width=w)
    d.rounded_rectangle([*p((-0.50, 0.64))[0], *p((0.50, 0.80))[0]], r * 0.07, fill=low, outline=line, width=w)
    left = [(-0.20 - 0.24 * s ** 2.4, 0.10 + 0.56 * s) for s in np.linspace(0, 1, 12)]
    d.polygon(p(*left, *[(-x, y) for x, y in left[::-1]]), fill=piece, outline=line, width=w)
    d.polygon(p(*[(-x * 0.86, y) for x, y in left], *[(-x * 0.50, y) for x, y in left[::-1]]), fill=low)
    d.rounded_rectangle([*p((-0.42, 0.04))[0], *p((0.42, 0.18))[0]], r * 0.07, fill=piece, outline=line, width=w)
    ring(d, cx, cy - r * 0.38, r * 0.46, r * 0.46, piece, line, w)
    d.chord([cx - r * 0.40, cy - r * 0.80, cx + r * 0.40, cy - r * 0.42], 180, 360, fill=(255, 255, 250))
    for e in (-1, 1):                                                                      # dark glasses
        g = p((e * 0.05, -0.50), (e * 0.36, -0.52), (e * 0.36, -0.34), (e * 0.22, -0.25), (e * 0.08, -0.32))
        d.polygon(g, fill=(60, 30, 60), outline=GOLD, width=w)
        d.line(p((e * 0.13, -0.34), (e * 0.23, -0.47)), fill=(220, 150, 200), width=w)
        d.polygon(p((0, -0.19), (e * 0.14, -0.22), (e * 0.30, -0.11), (e * 0.42, -0.18), (e * 0.34, -0.03), (e * 0.16, -0.06), (0, -0.12)), fill=(70, 38, 22), outline=line, width=max(2, w // 2))
    d.line(p((-0.06, -0.47), (0.06, -0.47)), fill=GOLD, width=w + 1)
    d.arc([cx - r * 0.12, cy - r * 0.10, cx + r * 0.14, cy + r * 0.02], 10, 150, fill=line, width=w)
    pts = [(cx + r * 0.34 * np.cos(t), cy + r * (0.12 + 0.34 * np.sin(t))) for t in np.linspace(0.05, 3.09, 13)]
    for x, y in pts:
        ring(d, x, y, r * 0.04, r * 0.04, GOLD, (150, 96, 20), 2)
    ring(d, cx, cy + r * 0.52, r * 0.12, r * 0.12, GOLD, (150, 96, 20), w)
    star(d, cx, cy + r * 0.52, r * 0.075, (150, 96, 20))


def drapes(d, col=VELVET, top=(200, 40, 70)):
    """A curtain, drawn a little to the sides."""
    d.rectangle([0, 0, N, N], fill=(26, 10, 22))
    for e in (-1, 1):
        for k in range(8):
            x0, x1 = 256 + e * (112 + k * 24), 256 + e * (112 + (k + 1) * 24)
            y0 = 14 * np.sin(k * 1.3)
            d.polygon([(x0 + e * 34, 0), (x1 + e * 30, 0), (x1 + e * 6, 260), (x1, N), (x0, N), (x0 + e * 14, 260 + y0)], fill=_shade(col, 1.3 if k % 2 else 0.8))
    for k in range(9):
        x = k * 64
        d.pieslice([x - 40, -46, x + 40, 62], 0, 180, fill=top if k % 2 else _shade(top, 0.8), outline=GOLD, width=5)


def loogie(d, cx, cy, r, line=INK, hat=True):
    """Loogie: came up one morning and stayed. Runs the place with a hat and a tooth of gold."""
    p, w = at(cx, cy, r), max(3, round(r * 0.035))
    low, hi = (104, 160, 36), (206, 240, 130)
    edge = []
    for t in np.linspace(0, 2 * np.pi, 80):
        wob = 1 + 0.05 * np.sin(5 * t + 1) + 0.03 * np.sin(9 * t)
        x, y = 0.66 * np.cos(t) * wob, 0.16 + 0.60 * np.sin(t) * wob
        if y > 0.40:
            x *= 1 + 0.55 * (y - 0.40)
            y = min(y, 0.86) + (0.10 * max(0, np.sin(x * 11)) if y > 0.70 else 0)
        edge.append((x, y))
    d.polygon(p(*edge), fill=SLIME, outline=line, width=w + 1)
    for x, y, s in ((-0.44, 0.02, 0.09), (-0.52, 0.24, 0.05), (0.50, 0.46, 0.07), (0.40, 0.66, 0.04), (-0.34, 0.68, 0.06)):
        ring(d, cx + r * x, cy + r * y, r * s, r * s, hi, low, max(2, w // 2))
    for e in (-1, 1):
        ring(d, cx + e * r * 0.22, cy + r * 0.02, r * 0.17, r * 0.18, PAPER, line, w)
        d.ellipse([cx + e * r * 0.20 - r * 0.06, cy - r * 0.03, cx + e * r * 0.20 + r * 0.06, cy + r * 0.12], fill=line)
        d.chord([cx + e * r * 0.22 - r * 0.18, cy - r * 0.17, cx + e * r * 0.22 + r * 0.18, cy + r * 0.21], 190 if e < 0 else 170, 370 if e < 0 else 350, fill=low, outline=line, width=w)
    d.chord([cx - r * 0.36, cy + r * 0.10, cx + r * 0.38, cy + r * 0.62], 5, 175, fill=(80, 30, 36), outline=line, width=w)
    for q in range(5):
        x = cx + r * (-0.24 + q * 0.115)
        d.rectangle([x, cy + r * 0.375, x + r * 0.10, cy + r * 0.47], fill=GOLD if q == 3 else PAPER, outline=line, width=2)
    d.polygon(p((-0.62, 0.66), (0.64, 0.66), (0.30, 0.80), (0.02, 0.98), (-0.26, 0.80)), fill=(200, 44, 40), outline=line, width=w)
    for x, y in ((-0.34, 0.72), (-0.10, 0.76), (0.14, 0.74), (0.38, 0.72), (0.02, 0.88)):
        ring(d, cx + r * x, cy + r * y, r * 0.035, r * 0.035, PAPER, None, 0)
    if hat:
        straw = (196, 138, 74)
        d.polygon(p((-0.36, -0.36), (-0.30, -0.82), (-0.12, -0.90), (0.0, -0.80), (0.12, -0.90), (0.30, -0.82), (0.36, -0.36)), fill=straw, outline=line, width=w)
        d.polygon(p((-0.35, -0.38), (-0.335, -0.52), (0.335, -0.52), (0.35, -0.38)), fill=(110, 50, 30))
        star(d, cx, cy - r * 0.45, r * 0.09, GOLD, line, 5, 0.42, 2)
        d.polygon(p((-0.92, -0.52), (-0.60, -0.34), (0, -0.26), (0.60, -0.34), (0.92, -0.52), (0.62, -0.18), (0, -0.10), (-0.62, -0.18)), fill=_shade(straw, 0.86), outline=line, width=w)


def spittoon(d, cx, cy, w, line=INK, col=(214, 160, 60)):
    h = w * 0.8
    d.ellipse([cx - w * 0.44, cy - h * 0.18, cx + w * 0.44, cy + h * 0.56], fill=col, outline=line, width=4)
    d.polygon([(cx - w * 0.17, cy - h * 0.10), (cx + w * 0.17, cy - h * 0.10), (cx + w * 0.42, cy - h * 0.44), (cx - w * 0.42, cy - h * 0.44)], fill=_shade(col, 0.88), outline=line, width=4)
    d.ellipse([cx - w * 0.44, cy - h * 0.55, cx + w * 0.44, cy - h * 0.33], fill=_shade(col, 0.5), outline=line, width=5)
    d.arc([cx - w * 0.34, cy - h * 0.06, cx + w * 0.10, cy + h * 0.46], 140, 230, fill=(255, 232, 170), width=max(4, round(w * 0.05)))
    d.rectangle([cx - w * 0.26, cy + h * 0.50, cx + w * 0.26, cy + h * 0.60], fill=_shade(col, 0.7), outline=line, width=3)
    d.ellipse([cx + w * 0.16, cy - h * 0.40, cx + w * 0.34, cy + h * 0.02], fill=SLIME, outline=line, width=3)


def cookies(d, cx, cy, w):
    ring(d, cx, cy + w * 0.16, w * 0.50, w * 0.16, (250, 250, 252), (180, 120, 150), 6)
    for x, y in ((-0.26, 0.08), (0.02, 0.12), (0.28, 0.07), (-0.13, -0.05), (0.14, -0.06), (0.0, -0.18)):
        ring(d, cx + w * x, cy + w * y, w * 0.15, w * 0.10, (206, 146, 80), (130, 80, 40), 4)
        for q in range(5):
            a = q * 1.3 + x * 9
            ring(d, cx + w * (x + 0.08 * np.cos(a)), cy + w * (y + 0.05 * np.sin(a)), w * 0.018, w * 0.016, (70, 40, 26), None, 0)


def clam(d, cx, cy, w):
    for e, c in ((-1, (240, 150, 170)), (1, (250, 180, 190))):
        pts = [(cx + w * 0.48 * np.cos(t) * (1 + 0.04 * np.cos(9 * t)), cy + e * w * (0.03 + (0.42 if e < 0 else 0.26) * np.sin(t))) for t in np.linspace(0, np.pi, 30)]
        d.polygon(pts, fill=c, outline=INK, width=5)
        for q in range(1, 6):
            t = np.pi * q / 6
            d.line([(cx, cy + e * w * 0.04), (cx + w * 0.44 * np.cos(t), cy + e * w * (0.03 + (0.38 if e < 0 else 0.22) * np.sin(t)))], fill=_shade(c, 0.75), width=5)
    ring(d, cx, cy + w * 0.0, w * 0.11, w * 0.11, (250, 250, 255), INK, 4)
    d.ellipse([cx - w * 0.06, cy - w * 0.06, cx, cy], fill=(255, 255, 255))


# ------------------------------------------------------------------ names

def name_bare():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 5 * N, N], fill=(88, 54, 30))
    for q in range(5):                                                                     # logs
        y = q * 104
        fade_band(d, 5 * N, y, y + 100, (140, 92, 52), (74, 44, 24))
    bear(d, 244, 262, 226)
    letters(im, "RIGHT", 170, 710, 158, 440, (255, 246, 220), (246, 210, 150), INK, 0.05)
    letters(im, "TO", 170, 710, 354, 440, (255, 246, 220), (246, 210, 150), INK, 0.05)
    letters(im, "BARE ARMS", 300, 1750, N * 0.50, 1560, (255, 178, 60), (240, 90, 20), INK, 0.055)
    return im


def fade_band(d, w, y0, y1, top, low):
    for y in range(int(y0), int(y1)):
        k = abs((y - y0) / (y1 - y0) - 0.35) / 0.65
        d.line([(0, y), (w, y)], fill=tuple(int(a + (b - a) * min(1, k)) for a, b in zip(top, low)))


def bloom(d, x, y, r, col, mid=(255, 214, 90)):
    for k in range(5):
        a = 2 * np.pi * k / 5 + x
        d.ellipse([x + r * 0.62 * np.cos(a) - r * 0.5, y + r * 0.62 * np.sin(a) - r * 0.5, x + r * 0.62 * np.cos(a) + r * 0.5, y + r * 0.62 * np.sin(a) + r * 0.5], fill=col)
    d.ellipse([x - r * 0.36, y - r * 0.36, x + r * 0.36, y + r * 0.36], fill=mid)


def paper_roses(d, w, h, ground, seed=5, n=40, r=30):
    d.rectangle([0, 0, w, h], fill=ground)
    rng = np.random.default_rng(seed)
    for _ in range(n):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        bloom(d, x, y, r * rng.uniform(0.6, 1.1), [(244, 150, 176), (250, 190, 204), (236, 120, 150), (190, 160, 220)][int(rng.integers(4))])
        d.ellipse([x + r * 0.9, y + r * 0.2, x + r * 1.7, y + r * 0.7], fill=(140, 186, 130))


def name_granny():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    paper_roses(d, 5 * N, N, (255, 232, 236), 5, 90)
    for k in range(40):                                                                    # lace along both edges
        for y in (0, N):
            ring(d, 32 + k * 64, y, 38, 38, LACE, ROSE, 5)
            ring(d, 32 + k * 64, y + (18 if y == 0 else -18), 7, 7, ROSE, None, 0)
    granny(d, 226, 272, 214)
    letters(im, "GRANNY", 270, 990, N * 0.50, 1010, (246, 110, 160), (180, 40, 96), (90, 16, 52), 0.055)
    letters(im, "GET", 130, 1706, 170, 340, (120, 66, 120), (90, 40, 96), LACE, 0.05)
    letters(im, "YOUR", 130, 1706, 340, 340, (120, 66, 120), (90, 40, 96), LACE, 0.05)
    letters(im, "GUN", 270, 2210, N * 0.50, 560, (246, 110, 160), (180, 40, 96), (90, 16, 52), 0.055)
    return im


def stripes(d, w, h, a, b, wide, lean=0.5):
    d.rectangle([0, 0, w, h], fill=a)
    for x in range(-int(h * lean) - 2 * wide, w + 2 * wide, 2 * wide):
        d.polygon([(x, h), (x + wide, h), (x + wide + h * lean, 0), (x + h * lean, 0)], fill=b)


def name_mint():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 5 * N, N], fill=MINT)
    strip = Image.new("RGB", (5 * N, 56))
    stripes(ImageDraw.Draw(strip), 5 * N, 56, PAPER, CANDY, 40, 0.7)
    for y in (0, N - 56):
        im.paste(strip, (0, y))
    minuteman(d, 236, 268, 206)
    letters(im, "THE", 150, 690, 168, 440, (30, 130, 100), (14, 84, 62), PAPER, 0.05)
    letters(im, "SECOND", 150, 690, 344, 440, (30, 130, 100), (14, 84, 62), PAPER, 0.05)
    letters(im, "AMENDMINT", 270, 1740, N * 0.50, 1580, (240, 60, 70), (170, 16, 34), PAPER, 0.055)
    return im


def name_comp():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    fade(d, 5 * N, N, (14, 14, 18), (44, 42, 50))
    flames(d, 5 * N / 2, N, 5 * N + 40, 330, n=17)
    little_man(d, 240, 250, 226)
    letters(im, "THE", 170, 690, 200, 330, (255, 255, 255), (150, 158, 170), INK, 0.05)
    letters(im, "COMPENSATOR", 300, 1720, 262, 1640, (250, 252, 255), (140, 150, 166), INK, 0.065)
    return im


def name_prawn():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    fade(d, 5 * N, N, (40, 160, 172), (10, 66, 92))
    for q, col in enumerate(((22, 116, 136), (14, 92, 116), (8, 66, 92))):
        pts = [(x, 372 + q * 52 + 22 * np.sin(x / 74 + q * 1.4)) for x in range(0, 5 * N + 20, 20)]
        d.polygon(pts + [(5 * N, N), (0, N)], fill=col)
    prawn(d, 262, 270, 216)
    letters(im, "THE", 170, 700, N * 0.47, 330, (255, 250, 236), (210, 240, 240), (6, 40, 56), 0.05)
    letters(im, "PRAWN SHOP", 300, 1720, N * 0.49, 1620, (255, 196, 160), (250, 96, 70), (6, 40, 56), 0.06)
    return im


def drips(d, x0, x1, y, col, rng, n=9, long=90):
    for k in range(n):
        x = x0 + (x1 - x0) * (k + rng.uniform(0.2, 0.8)) / n
        h, w = long * rng.uniform(0.35, 1.0), rng.uniform(6, 11)
        d.rounded_rectangle([x - w, y - 20, x + w, y + h], w, fill=col)
        d.ellipse([x - w * 1.4, y + h - w * 1.6, x + w * 1.4, y + h + w * 1.2], fill=col)


def name_dead():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    fade(d, 5 * N, N, (30, 16, 50), (86, 60, 110))
    ring(d, 2380, 110, 74, 74, (236, 236, 200), None, 0)
    for q in range(16):
        tomb(d, 560 + q * 136, N + 10, 84, 118 + 40 * np.sin(q * 2.1), (), (70, 56, 96), (30, 18, 46))
    undead(d, 250, 258, 226)
    letters(im, "PAWN", 290, 890, 246, 760, (190, 240, 110), (96, 170, 40), INK, 0.06)
    letters(im, "OF", 140, 1450, 164, 240, (240, 236, 250), (190, 180, 214), INK, 0.05)
    letters(im, "THE", 140, 1450, 330, 240, (240, 236, 250), (190, 180, 214), INK, 0.05)
    letters(im, "DEAD", 290, 2010, 246, 760, (190, 240, 110), (96, 170, 40), INK, 0.06)
    rng = np.random.default_rng(4)
    drips(d, 560, 1220, 344, (110, 184, 48), rng, 8)
    drips(d, 1680, 2330, 344, (110, 184, 48), rng, 8)
    return im


def name_porn():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    for k in range(80):
        d.rectangle([k * 32, 0, k * 32 + 32, N], fill=_shade(VELVET, 0.62 + 0.42 * (k % 2) + 0.1 * np.sin(k)))
    for k in range(32):                                                                    # bulbs all around
        for y in (30, N - 30):
            ring(d, 40 + k * 80, y, 17, 17, (255, 240, 180), (240, 160, 40), 5)
    showman(d, 236, 262, 200)
    letters(im, "PAWNOGRAPHY", 310, 1480, 226, 2020, (255, 190, 230), (255, 40, 150), (40, 6, 26), 0.06)
    fat(d, 1480, 424, "GOLD  -  LOANS  -  LEAF BLOWERS", 70, (255, 226, 130))
    return im


def name_hock():
    im = Image.new("RGB", (5 * N, N))
    d = ImageDraw.Draw(im)
    for q in range(4):                                                                     # boards
        fade_band(d, 5 * N, q * 128, q * 128 + 125, (222, 176, 112), (176, 124, 70))
        rng = np.random.default_rng(q)
        for _ in range(26):
            x, y = rng.uniform(0, 5 * N), q * 128 + rng.uniform(16, 110)
            d.line([(x, y), (x + rng.uniform(60, 260), y + rng.uniform(-3, 3))], fill=(160, 110, 62), width=3)
        d.rectangle([0, q * 128 + 124, 5 * N, q * 128 + 128], fill=(90, 56, 30))
    loogie(d, 246, 262, 218)
    letters(im, "HOCK-A-LOOGIE", 300, 1490, 212, 2000, (150, 60, 26), (84, 28, 14), (255, 236, 190), 0.065)
    fat(d, 1490, 420, "PAWN SHOP  *  SPIT & SHAKE ON IT", 74, (70, 34, 16))
    return im


def stack(ground, who, lines_):
    """The square sign on the pole: the face over the name."""
    def make(rng):
        im = Image.new("RGB", (N, N))
        d = ImageDraw.Draw(im)
        ground(d)
        who(d)
        for text, px, y, top, low, edge in lines_:
            letters(im, text, px, 256, y, 476, top, low, edge, 0.055)
        return im
    return image(make)


def framed(ground, edge, who):
    def go(d, rng):
        ground(d, rng)
        d.rounded_rectangle([9, 9, N - 9, N - 9], 42, outline=edge, width=13)
        who(d)
    return lambda t: picture(t, go)


def hours(ground, ink, bar, name, lines_):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=ground)
        d.rounded_rectangle([12, 12, N - 12, N - 12], 26, outline=ink, width=8)
        d.rectangle([12, 40, N - 12, 134], fill=bar)
        fit(d, 256, 88, name, 66, 460, ground if sum(bar) > 330 else PAPER)
        for k, line in enumerate(lines_):
            fit(d, 256, 188 + k * 68, line, 50, 440, ink)
    return lambda t: picture(t, go)


def dept(words, ground, ink):
    return mf._rows(words, ground, ink, 8)


GUN_DEPTS = ["LONG GUNS", "HANDGUNS", "AMMO", "RANGE", "GUNSMITH", "CHECKOUT", "OUTDOORS", "CLASSES"]
PAWN_DEPTS = ["JEWELRY", "LOANS", "ELECTRONICS", "TOOLS", "MUSIC", "CHECKOUT", "ODDITIES", "WE BUY GOLD"]


def with_words(some, **new):
    return [new.get(w.split()[0], w) for w in some]


# ------------------------------------------------------------------ what hangs and lies in the shops

def rack(cols, black):
    """Long guns standing side by side behind the counter."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(96, 116, 84) if not black else (150, 154, 160))        # felt, or steel
        for y in (0, 128, 256, 384):
            d.line([(0, y), (N, y)], fill=(80, 98, 70) if not black else (128, 132, 138), width=3)
        for k in range(7):
            x = 40 + k * 72
            wood = cols[int(rng.integers(len(cols)))]
            d.line([(x + 12, 40), (x + 12, 480)], fill=(76, 92, 66) if not black else (120, 124, 130), width=22)
            rifle(d, x + 4, 330, 470, -np.pi / 2, wood, (40, 42, 48) if not black else _shade(wood, 1.0), bool(rng.integers(2)), black and rng.random() < 0.8)
            d.rectangle([x + 20, 372, x + 42, 404], fill=PAPER, outline=(190, 60, 40), width=2)
            d.line([(x + 24, 382), (x + 38, 382)], fill=INK, width=3)
        for y, h in ((150, 16), (470, 42)):
            d.rectangle([0, y, N, y + h], fill=(120, 80, 46) if not black else (78, 82, 90))
            d.line([(0, y), (N, y)], fill=(170, 120, 74) if not black else (120, 124, 132), width=3)
    return lambda t: picture(t, go)


def peg_pistols(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(206, 204, 196))
        for y in range(16, N, 32):
            for x in range(16, N, 32):
                d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(120, 118, 112))
        for r in range(4):
            for c in range(3):
                x, y = 88 + c * 168, 62 + r * 128
                slide = [(64, 66, 72), (178, 182, 188), (92, 84, 66), (40, 40, 44)][int(rng.integers(4))]
                grip = [(34, 32, 34), (110, 62, 34), (60, 58, 50), (212, 130, 160)][int(rng.choice(4, p=[.45, .3, .15, .1]))]
                pistol(d, x, y, 118, int(rng.choice(3, p=[.6, .3, .1])), 1, slide, grip)
                d.rectangle([x + 14, y + 22, x + 62, y + 46], fill=(255, 246, 150), outline=(160, 140, 60), width=2)
                fat(d, x + 38, y + 34, "$%d" % (int(rng.integers(12, 99)) * 10 + 9), 17, (190, 30, 30))
    picture(t, go)


def case_pistols(t):
    """Handguns in the glass case, from above."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(38, 44, 58))
        for r in range(4):
            y = 64 + r * 128
            d.rounded_rectangle([6, y - 58, N - 6, y + 58], 8, fill=(54, 62, 84), outline=(28, 32, 44), width=3)
            for c in range(4):
                x = 66 + c * 127
                slide = [(64, 66, 72), (188, 192, 198), (92, 84, 66), (40, 40, 44)][int(rng.integers(4))]
                pistol(d, x, y - 2, 104, int(rng.choice(3, p=[.6, .3, .1])), 1 if r % 2 else -1, slide, [(34, 32, 34), (120, 68, 38), (66, 62, 54)][int(rng.integers(3))])
                d.polygon([(x - 18, y + 38), (x + 26, y + 38), (x + 26, y + 54), (x - 18, y + 54)], fill=PAPER)
    picture(t, go)


ammo_a = _goods(["box"], ["9 MIL-ISH", "45 OUCH", "22 PLINK", "380 MEH", "10 MM-HM", "357 WHY"], (150, 210), (0.36, 0.52), [(196, 40, 36), (30, 30, 34), (232, 170, 40), (40, 90, 60), (60, 84, 140), (220, 214, 196)], (58, 50, 44))
ammo_b = _goods(["box"], ["12 GA DUCK", "00 BUCKEM", "308 HELLO", "30-06ISH", "BIRDSHOTT", "SLUGGO"], (230, 320), (0.50, 0.74), [(150, 36, 30), (60, 80, 44), (226, 120, 30), (110, 72, 40), (34, 40, 60)], (58, 50, 44))
hunt = _goods(["bottle", "blister", "bag", "spray"], ["DOE PEE", "BUCK YOU", "QUACKR", "SCENT-NOT", "MOOSE GUM", "TURKYFON"], (150, 260), (0.60, 0.94), [(74, 92, 50), (226, 120, 30), (110, 80, 50), (40, 50, 40), (200, 180, 120)], (62, 54, 44))
optics = _goods(["box", "case"], ["EAGLE-ISH", "10X BLUR", "REDDOTT", "HOLSTR", "EARPLUGZ", "KLEENKIT"], (200, 300), (0.50, 0.80), [(24, 26, 30), (60, 66, 74), (190, 40, 34), (90, 100, 70)], (62, 58, 54))
used = _goods(["tool", "box", "case"], ["DRILL $15", "SAW-ISH", "2 OF 3", "NO CORD", "WORKS?", "1 GLOVE"], (190, 300), (0.62, 0.95), [(226, 170, 30), (200, 50, 40), (40, 100, 170), (60, 130, 80), (110, 112, 118)], (92, 84, 72))
pledges = _goods(["box", "bag", "case"], ["#1042", "#0007", "#666", "#2981", "#0013", "HOLD"], (240, 430), (0.62, 0.95), [(196, 156, 104), (176, 136, 88), (208, 172, 120), (120, 124, 130), (70, 84, 110)], (62, 62, 66))


def camo(cols, seed):
    def go(d, rng):
        rng = np.random.default_rng(seed)
        d.rectangle([0, 0, N, N], fill=cols[0])
        for k in range(110):
            x, y, r = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(18, 54)
            c = cols[1 + k % (len(cols) - 1)]
            blob = [(r * (1 + 0.45 * np.sin(3 * t + k) + 0.2 * np.sin(5 * t)) * np.cos(t) * 1.5, r * (0.8 + 0.4 * np.sin(2 * t + k)) * np.sin(t)) for t in np.linspace(0, 6.28, 22)]
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    d.polygon([(x + ox + a, y + oy + b) for a, b in blob], fill=c)
    return lambda t: picture(t, go)


def bullseye(d, rng):
    d.rectangle([0, 0, N, N], fill=(240, 232, 208))
    for k, r in enumerate((220, 188, 156, 124, 90, 56, 24)):
        ring(d, 256, 238, r, r, (28, 28, 30) if 2 < k < 6 else HOT if k == 6 else (240, 232, 208), (28, 28, 30) if k < 3 else (240, 232, 208), 3)
    for k in range(9):
        a, r = rng.uniform(0, 6.28), abs(rng.normal(0, 90))
        x, y = 256 + r * np.cos(a), 238 + r * np.sin(a)
        ring(d, x, y, 10, 10, (90, 90, 92), (200, 196, 180), 3)
    ring(d, 470, 40, 10, 10, (90, 90, 92), (200, 196, 180), 3)
    fit(d, 256, 490, "THE HOLE TOP RIGHT IS KEVIN'S", 26, 470, (28, 28, 30))


def zombie_target(d, rng):
    d.rectangle([0, 0, N, N], fill=(232, 226, 206))
    line = (30, 36, 28)
    d.polygon([(110, N), (120, 330), (190, 282), (322, 282), (392, 330), (402, N)], fill=(70, 84, 110), outline=line, width=6)
    stroke(d, [(130, 350), (60, 250), (96, 150)], 44, (128, 170, 90), line)
    stroke(d, [(382, 350), (456, 262), (420, 160)], 44, (128, 170, 90), line)
    ring(d, 256, 180, 92, 108, (140, 184, 98), line, 6)
    for e, r in ((-1, 26), (1, 18)):
        ring(d, 256 + e * 38, 158, r, r, PAPER, line, 5)
        ring(d, 256 + e * 38 + 6, 160, 7, 7, line, None, 0)
    d.chord([206, 190, 306, 262], 0, 180, fill=(90, 30, 30), outline=line, width=5)
    for q in range(4):
        d.rectangle([222 + q * 18, 226, 232 + q * 18, 242], fill=PAPER)
    for r in (150, 100, 50):
        d.ellipse([256 - r, 400 - r, 256 + r, 400 + r], outline=(200, 40, 30), width=4)
    for _ in range(12):
        x, y = rng.normal(256, 70), rng.normal(300, 100)
        ring(d, x, y, 9, 9, (40, 40, 40), (250, 246, 230), 3)
    fit(d, 256, 30, "AIM FOR THE EMPTY PART", 36, 480, line)


def rules(d, rng):
    d.rectangle([0, 0, N, N], fill=PAPER)
    d.rectangle([0, 0, N, 92], fill=(200, 34, 30))
    fit(d, 256, 48, "RANGE RULES", 74, 480, PAPER)
    for k, line in enumerate(("1. BOOM GOES THAT WAY", "2. NOT THAT WAY", "3. EARS ON, KEVIN", "4. NO SIDEWAYS GUNS", "5. NO DUAL WIELDING", "6. (EXCEPT TUESDAYS)", "7. SWEEP UP")):
        fit(d, 26, 130 + k * 55, line, 40, 460, INK if k != 5 else (200, 34, 30), anchor="lm")


def knives(t):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(110, 24, 34))
        for k in range(9):
            y = 34 + k * 56
            long, flip = rng.uniform(300, 440), 1 if k % 2 else -1
            x = 256 - flip * long / 2
            p = lambda *q: [(x + flip * long * a, y + b) for a, b in q]
            grip = [(60, 40, 28), (236, 226, 200), (30, 30, 34), (160, 90, 44), (60, 100, 70)][int(rng.integers(5))]
            d.polygon(p((0.36, -11), (0.80, -12), (1.0, 6), (0.36, 12)), fill=(214, 218, 224))
            d.polygon(p((0.36, 4), (0.94, 4), (1.0, 6), (0.36, 12)), fill=(244, 246, 250))
            d.rounded_rectangle([min(p((0, 0))[0][0], p((0.34, 0))[0][0]), y - 13, max(p((0, 0))[0][0], p((0.34, 0))[0][0]), y + 13], 9, fill=grip)
            d.polygon(p((0.33, -20), (0.37, -20), (0.37, 20), (0.33, 20)), fill=(200, 160, 70))
    picture(t, go)


def foam(t):
    """Wedges that swallow the noise. Repeats."""
    def go(d, rng):
        s = N // 8
        for r in range(8):
            for c in range(8):
                x, y = c * s, r * s
                if (r + c) % 2:
                    for q in range(4):
                        d.rectangle([x + q * 16, y, x + q * 16 + 7, y + s], fill=(74, 76, 84))
                        d.rectangle([x + q * 16 + 8, y, x + q * 16 + 15, y + s], fill=(36, 37, 42))
                else:
                    for q in range(4):
                        d.rectangle([x, y + q * 16, x + s, y + q * 16 + 7], fill=(82, 84, 92))
                        d.rectangle([x, y + q * 16 + 8, x + s, y + q * 16 + 15], fill=(32, 33, 38))
    picture(t, go)


def brass(t):
    """Spent cases, ankle deep. Repeats."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(96, 66, 30))
        for k in range(420):
            x, y, a = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, 6.28)
            long, w = rng.uniform(26, 46), rng.uniform(11, 15)
            c = [(224, 172, 70), (206, 150, 56), (238, 194, 96), (196, 200, 204), (200, 40, 36)][int(rng.choice(5, p=[.38, .28, .2, .08, .06]))]
            c = _shade(c, 0.6 + 0.45 * k / 420)
            dx, dy = np.cos(a) * long / 2, np.sin(a) * long / 2
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    u, v = x + ox, y + oy
                    if -60 < u < N + 60 and -60 < v < N + 60:
                        d.line([(u - dx, v - dy), (u + dx, v + dy)], fill=_shade(c, 0.62), width=int(w) + 4)
                        d.line([(u - dx, v - dy), (u + dx, v + dy)], fill=c, width=int(w))
                        d.line([(u - dx * 0.8 - dy * 0.12, v - dy * 0.8 + dx * 0.12), (u + dx * 0.7 - dy * 0.12, v + dy * 0.7 + dx * 0.12)], fill=_shade(c, 1.3), width=3)
                        ring(d, u + dx, v + dy, w * 0.5, w * 0.5, (60, 42, 22), c, 3)
    picture(t, go)


def screen_till(title, col, words, price):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(20, 24, 30))
        d.rectangle([0, 0, N, 56], fill=col)
        d.text((18, 29), title, font=_font(34), fill=PAPER, anchor="lm")
        for k, word in enumerate(words):
            x, y = 12 + k % 2 * 166, 72 + k // 2 * 108
            d.rounded_rectangle([x, y, x + 156, y + 98], 10, fill=_shade(col, 0.55 + 0.12 * (k % 4)))
            fit(d, x + 78, y + 49, word, 34, 140, PAPER)
        d.rectangle([346, 72, 500, 420], fill=(244, 244, 238))
        for q in range(8):
            d.rectangle([358, 90 + q * 36, 420 + int(rng.integers(0, 40)), 100 + q * 36], fill=(70, 70, 74))
            d.rectangle([466, 90 + q * 36, 490, 100 + q * 36], fill=(70, 70, 74))
        d.rounded_rectangle([346, 432, 500, 500], 10, fill=(60, 170, 80))
        fit(d, 423, 466, price, 40, 140, PAPER)
    return lambda t: picture(t, go)


def form(d, rng):
    """The form that everybody fills in."""
    d.rectangle([0, 0, N, N], fill=(250, 250, 246))
    fit(d, 256, 40, "FORM 4473-ISH", 46, 470, INK)
    for k, (line, yes) in enumerate((("ARE YOU YOU?", 1), ("ARE YOU SURE?", 1), ("ARE YOU MAD AT KEVIN?", 0), ("HOW MAD?", 1), ("DID KEVIN ASK FOR IT?", 1), ("STILL SURE?", 0))):
        y = 104 + k * 54
        d.text((20, y), line, font=_font(30), fill=INK, anchor="lm")
        for q in range(2):
            d.rectangle([400 + q * 52, y - 16, 432 + q * 52, y + 16], outline=INK, width=3)
        x = 416 + (0 if yes else 52)
        d.line([(x - 12, y), (x - 3, y + 12), (x + 20, y - 22)], fill=(30, 50, 160), width=6)
    mf._words(d, rng, 20, 492, 432, 7, (140, 138, 134), 2)
    d.line([(20, 490), (300, 490)], fill=INK, width=3)
    d.line([(40, 486), (66, 456), (84, 490), (112, 452), (130, 486), (190, 466), (240, 484)], fill=(30, 50, 160), width=5, joint="curve")


def velvet_rows(col, rows_, cols_, thing):
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=_shade(col, 0.55))
        h, w = N / rows_, N / cols_
        for r in range(rows_):
            d.rounded_rectangle([5, r * h + 5, N - 5, (r + 1) * h - 5], 12, fill=col)
            for c in range(cols_):
                thing(d, (c + 0.5) * w, (r + 0.5) * h, min(w, h), rng)
    return lambda t: picture(t, go)


def a_ring(d, x, y, s, rng):
    d.rounded_rectangle([x - s * 0.40, y - s * 0.05, x + s * 0.40, y + s * 0.05], 3, fill=(20, 14, 24))
    metal = [GOLD, GOLD, SILVER][int(rng.integers(3))]
    d.arc([x - s * 0.24, y - s * 0.26, x + s * 0.24, y + s * 0.28], 175, 365, fill=metal, width=max(3, round(s * 0.09)))
    if rng.random() < 0.85:
        gem = [(214, 244, 255), (214, 244, 255), (220, 40, 60), (50, 120, 230), (40, 180, 100), (190, 90, 220)][int(rng.integers(6))]
        star(d, x, y - s * 0.27, s * 0.15, gem, _shade(metal, 0.7), 4, 0.7, 2)
        d.ellipse([x - s * 0.05, y - s * 0.33, x + s * 0.02, y - s * 0.26], fill=(255, 255, 255))


def a_watch(d, x, y, s, rng):
    strap = [(70, 44, 30), (30, 30, 34), GOLD, SILVER, (40, 60, 100)][int(rng.integers(5))]
    d.rectangle([x - s * 0.13, y - s * 0.46, x + s * 0.13, y + s * 0.46], fill=strap)
    for q in range(6):
        d.line([(x - s * 0.13, y - s * (0.44 - 0.03 * 5 * q * 1.15)), (x + s * 0.13, y - s * (0.44 - 0.03 * 5 * q * 1.15))], fill=_shade(strap, 0.7), width=2)
    case = [GOLD, SILVER, (60, 62, 68)][int(rng.integers(3))]
    ring(d, x, y, s * 0.24, s * 0.24, [PAPER, (24, 26, 34), (30, 80, 60), (30, 50, 110)][int(rng.integers(4))], case, max(4, round(s * 0.05)))
    a = rng.uniform(0, 6.28)
    for ang, long in ((a, 0.11), (a * 3.7, 0.16)):
        d.line([(x, y), (x + s * long * np.sin(ang), y - s * long * np.cos(ang))], fill=(220, 60, 40) if long > 0.12 else (150, 150, 156), width=3)


def a_coin(d, x, y, s, rng):
    c = [GOLD, SILVER, (184, 112, 60), GOLD][int(rng.integers(4))]
    ring(d, x, y, s * 0.42, s * 0.42, PAPER, (180, 176, 164), 2)
    ring(d, x, y, s * 0.34, s * 0.34, c, _shade(c, 0.6), 3)
    k = int(rng.integers(4))
    if k == 0:
        star(d, x, y, s * 0.20, _shade(c, 0.72))
    elif k == 1:
        fat(d, x, y, "$", round(s * 0.40), _shade(c, 0.62))
    else:
        d.ellipse([x - s * 0.10, y - s * 0.20, x + s * 0.12, y + s * 0.06], fill=_shade(c, 0.74))
        d.chord([x - s * 0.20, y + s * 0.02, x + s * 0.18, y + s * 0.40], 180, 360, fill=_shade(c, 0.74))


def a_phone(d, x, y, s, rng):
    c = [(26, 26, 30), (230, 230, 232), (200, 160, 130), (40, 60, 110)][int(rng.integers(4))]
    d.rounded_rectangle([x - s * 0.21, y - s * 0.42, x + s * 0.21, y + s * 0.42], s * 0.05, fill=c, outline=(90, 92, 98), width=2)
    d.rectangle([x - s * 0.18, y - s * 0.34, x + s * 0.18, y + s * 0.34], fill=(16, 18, 24))
    if rng.random() < 0.6:
        cx, cy = x + s * rng.uniform(-0.1, 0.1), y + s * rng.uniform(-0.2, 0.2)
        for q in range(8):
            a = q * 0.8 + rng.uniform(-0.2, 0.2)
            d.line([(cx, cy), (np.clip(cx + s * 0.4 * np.cos(a), x - s * 0.18, x + s * 0.18), np.clip(cy + s * 0.4 * np.sin(a), y - s * 0.34, y + s * 0.34))], fill=(190, 196, 206), width=2)
    d.rectangle([x + s * 0.02, y + s * 0.20, x + s * 0.26, y + s * 0.36], fill=(255, 240, 120))


def necklaces(t):
    """Chains on black busts."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(70, 20, 40))
        for r in range(2):
            for c in range(3):
                x, y = 86 + c * 170, 140 + r * 254
                d.polygon([(x - 26, y - 120), (x + 26, y - 120), (x + 30, y - 66), (x + 78, y - 20), (x + 66, y + 104), (x - 66, y + 104), (x - 78, y - 20), (x - 30, y - 66)], fill=(26, 22, 30))
                metal = [GOLD, SILVER, GOLD][int(rng.integers(3))]
                for k in range(int(rng.integers(1, 4))):
                    long, big = 60 + k * 34, 4 + 2 * k
                    for q in np.linspace(0, 1, 15 + 4 * k):
                        u, v = x + (q * 2 - 1) * (34 + k * 6), y - 62 + long * np.sin(np.pi * q) ** 0.8 * 1.5
                        ring(d, u, v, big, big, metal, _shade(metal, 0.6), 2)
                    if k == 0 or rng.random() < 0.5:
                        kind = int(rng.integers(3))
                        v = y - 62 + long * 1.5 + 14
                        if kind == 0:
                            ring(d, x, v, 17, 17, GOLD, _shade(GOLD, 0.6), 3)
                            fat(d, x, v, "$", 24, _shade(GOLD, 0.5))
                        elif kind == 1:
                            star(d, x, v, 20, metal, _shade(metal, 0.6))
                        else:
                            d.polygon([(x - 13, v - 8), (x + 13, v - 8), (x, v + 18)], fill=(200, 240, 255), outline=SILVER)
    picture(t, go)


def tellies(t):
    """A wall of used televisions. All of them on, no two agree."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(40, 40, 46))
        for k, (x, y, w, h) in enumerate(((8, 10, 300, 176), (318, 10, 186, 116), (318, 138, 186, 150), (8, 198, 190, 130), (208, 198, 100, 90), (8, 340, 240, 160), (258, 300, 246, 200))):
            d.rounded_rectangle([x, y, x + w, y + h], 8, fill=(14, 14, 18), outline=(80, 80, 88), width=3)
            box = [x + 9, y + 9, x + w - 9, y + h - 14]
            if k == 0:                                                                     # a football field
                d.rectangle(box, fill=(40, 130, 60))
                for q in range(7):
                    d.line([(box[0] + q * 47, box[1]), (box[0] + q * 47, box[3])], fill=(200, 230, 200), width=3)
                for q in range(12):
                    ring(d, rng.uniform(box[0] + 10, box[2] - 10), rng.uniform(box[1] + 10, box[3] - 10), 7, 9, [(30, 90, 180), PAPER][q % 2], INK, 1)
            elif k == 1:                                                                   # no signal
                for q in range(7):
                    d.rectangle([box[0] + q * 24, box[1], box[0] + q * 24 + 24, box[3]], fill=[PAPER, (220, 210, 40), (40, 200, 200), (40, 180, 60), (200, 50, 190), (200, 40, 40), (40, 60, 200)][q])
            elif k == 2:                                                                   # somebody pawns something, on television
                fade(d, 1, 1, PAPER, PAPER)
                d.rectangle(box, fill=(90, 60, 40))
                ring(d, x + 60, y + 70, 24, 28, SKIN, INK, 3)
                ring(d, x + 128, y + 66, 28, 30, SKIN, INK, 3)
                d.rectangle([box[0], y + 100, box[2], box[3]], fill=(150, 104, 60))
                fit(d, x + 93, y + 120, "BEST I CAN DO", 20, 160, (255, 230, 90))
            elif k == 3:                                                                   # weather
                d.rectangle(box, fill=(60, 120, 190))
                d.polygon([(x + 70, y + 40), (x + 110, y + 24), (x + 126, y + 70), (x + 104, y + 108), (x + 66, y + 104)], fill=(80, 170, 80))
                star(d, x + 150, y + 40, 18, (255, 220, 60), None, 8, 0.6)
            elif k == 4:
                d.rectangle(box, fill=(20, 30, 200))
                fit(d, x + 50, y + 42, "VIDEO 1", 18, 80, PAPER)
            elif k == 5:                                                                   # static
                for q in range(900):
                    u, v = rng.uniform(box[0], box[2] - 5), rng.uniform(box[1], box[3] - 4)
                    g = int(rng.uniform(40, 230))
                    d.rectangle([u, v, u + 5, v + 3], fill=(g, g, g))
            else:                                                                          # a game somebody left on
                d.rectangle(box, fill=(96, 160, 250))
                d.rectangle([box[0], y + 150, box[2], box[3]], fill=(190, 110, 50))
                d.rectangle([x + 150, y + 104, x + 184, y + 150], fill=(50, 170, 60), outline=INK, width=3)
                ring(d, x + 74, y + 132, 15, 18, (220, 50, 40), INK, 3)
                for q in range(3):
                    d.rectangle([x + 60 + q * 30, y + 60, x + 86 + q * 30, y + 86], fill=(236, 170, 50), outline=INK, width=3)
            d.rectangle([x + w - 58, y + h - 34, x + w - 12, y + h - 12], fill=(255, 240, 120))
            fat(d, x + w - 35, y + h - 23, "$%d" % (int(rng.integers(2, 19)) * 10 - 1), 15, (200, 30, 30))
    picture(t, go)


def ticket(d, rng):
    d.rectangle([0, 0, N, N], fill=(252, 226, 120))
    for q in range(17):
        for y in (0, N):
            ring(d, q * 32, y, 8, 8, (60, 60, 64), None, 0)
    fit(d, 256, 60, "PAWN TICKET", 70, 470, INK)
    d.text((256, 132), "No. 0" + str(int(rng.integers(100, 999))), font=_font(50), fill=(200, 30, 30), anchor="mm")
    for k, line in enumerate(("ITEM: 1 TUBA (DENTED)", "WORTH: PLENTY", "YOU GET: $11", "PAY BACK: $94", "BY: YESTERDAY")):
        fit(d, 26, 200 + k * 58, line, 42, 460, INK, anchor="lm")


def rates(d, rng):
    d.rectangle([0, 0, N, N], fill=(26, 60, 44))
    d.rectangle([10, 10, N - 10, N - 10], outline=GOLD, width=8)
    fit(d, 256, 66, "TODAY WE PAY", 64, 460, GOLD)
    for k, (what, much) in enumerate((("GOLD, OZ", "$40"), ("SILVER, OZ", "$2"), ("GOLD TEETH", "$5"), ("...ATTACHED", "$1"), ("YOUR EX'S TV", "$25"), ("MIXTAPE", "NO"))):
        y = 142 + k * 62
        d.text((36, y), what, font=_font(40), fill=PAPER, anchor="lm")
        fat(d, N - 36, y, much, 42, (150, 240, 150) if much != "NO" else (250, 90, 80), anchor="rm")


def cams(d, rng):
    """What the cameras see."""
    d.rectangle([0, 0, N, N], fill=(8, 10, 10))
    for k in range(4):
        x, y = 8 + k % 2 * 252, 8 + k // 2 * 252
        d.rectangle([x, y, x + 244, y + 244], fill=(52, 66, 60))
        d.polygon([(x, y + 244), (x + 60, y + 110), (x + 190, y + 110), (x + 244, y + 244)], fill=(84, 102, 94))
        for q in range(4):
            d.line([(x + 60 + q * 43, y + 110), (x + q * 81, y + 244)], fill=(66, 82, 76), width=3)
        if k == 0:
            d.polygon([(x + 90, y + 150), (x + 160, y + 150), (x + 176, y + 210), (x + 74, y + 210)], fill=(120, 140, 130))
        elif k == 1:                                                                       # somebody waves
            ring(d, x + 122, y + 110, 17, 20, (170, 190, 180), INK, 3)
            d.rectangle([x + 102, y + 130, x + 142, y + 196], fill=(110, 130, 122))
            d.line([(x + 140, y + 138), (x + 170, y + 100)], fill=(170, 190, 180), width=12)
        elif k == 2:
            for q in range(3):
                d.rectangle([x + 30 + q * 66, y + 70, x + 84 + q * 66, y + 170], fill=(70, 88, 80), outline=(30, 40, 36), width=3)
        else:
            d.ellipse([x + 92, y + 150, x + 152, y + 182], fill=(30, 36, 34))               # a cat
            d.polygon([(x + 96, y + 156), (x + 100, y + 134), (x + 112, y + 152)], fill=(30, 36, 34))
            d.polygon([(x + 116, y + 152), (x + 126, y + 134), (x + 130, y + 156)], fill=(30, 36, 34))
        for q in range(0, 244, 6):
            d.line([(x, y + q), (x + 244, y + q)], fill=(44, 56, 50), width=1)
        d.text((x + 10, y + 10), "CAM %d  03:33" % (k + 1), font=_font(22), fill=(190, 240, 200))
        ring(d, x + 226, y + 20, 7, 7, (240, 50, 40), None, 0)


# ------------------------------------------------------------------ the list

def flat(col):
    return lambda d, *_: d.rectangle([0, 0, N, N], fill=col)


def sun(a, b, n=12):
    return lambda d, *_: rays(d, 256, 280, a, b, n)


def sky(top, low):
    return lambda d, *_: fade(d, N, N, top, low)


def logs(d, *_):
    for q in range(5):
        fade_band(d, N, q * 104, q * 104 + 100, (140, 92, 52), (74, 44, 24))
        d.line([(0, q * 104 + 101), (N, q * 104 + 101)], fill=(40, 24, 14), width=5)


def wall_paper(d, *_):
    paper_roses(d, N, N, (255, 232, 236), 9, 20, 32)


def candy(d, *_):
    stripes(d, N, N, MINT, (190, 240, 214), 64, 1.0)


def fire(d, *_):
    fade(d, N, N, (14, 14, 18), (60, 26, 24))
    flames(d, 256, N, N + 30, 260, n=5)


def tiled(art):
    """Something drawn twice, so that the wall painting repeats."""
    def go(d):
        for ox in (-N, 0, N):
            art(d, ox)
    return go


def tubes(who, word, a, b, small, c):
    """Neon: the face in outline over two words."""
    def go(d):
        who(d)
        tube(d, word, 318, 150, a, 8)
        tube(d, small, 440, 84, b, 6)
        d.rounded_rectangle([14, 14, N - 14, N - 14], 40, outline=c, width=9)
    return glow(go)


def arm_tube(d, col=(255, 150, 50)):
    """An arm that shows what it has."""
    pts = [(60, 226), (150, 236), (250, 240), (330, 232), (378, 200), (376, 140), (350, 92), (356, 60), (338, 30), (290, 24), (262, 44), (264, 78), (296, 96), (302, 128), (284, 148),
           (250, 118), (206, 110), (166, 132), (130, 156), (60, 158)]
    d.line(smooth(pts), fill=col, width=11, joint="curve")
    d.arc([200, 128, 268, 190], 190, 300, fill=col, width=8)
    for x0, y0, x1, y1 in ((410, 70, 452, 46), (420, 118, 468, 118), (410, 166, 452, 190)):
        d.line([(x0, y0), (x1, y1)], fill=(255, 230, 120), width=9)


def smooth(pts, n=6):
    """A curve through all these points."""
    q = np.array([pts[0], *pts, pts[-1]], float)
    out = []
    for k in range(1, len(q) - 2):
        a, b, c, e = q[k - 1:k + 3]
        for t in np.arange(n) / n:
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t ** 2 + (3 * b - a - 3 * c + e) * t ** 3)))
    return [*out, tuple(q[-1])]


def specs_tube(d):
    for e in (-1, 1):
        d.ellipse([256 + e * 80 - 62, 90, 256 + e * 80 + 62, 208], outline=(255, 130, 190), width=11)
        d.line([(256 + e * 142, 140), (256 + e * 206, 116)], fill=(255, 130, 190), width=11)
    d.arc([226, 124, 286, 176], 200, 340, fill=(255, 130, 190), width=11)
    d.ellipse([222, 20, 290, 80], outline=(230, 230, 250), width=10)


def mint_tube(d):
    d.ellipse([166, 40, 346, 220], outline=(255, 70, 80), width=11)
    for k in range(6):
        pts = [(256 + 86 * s * np.cos(k * 1.047 + 0.9 * s), 130 + 86 * s * np.sin(k * 1.047 + 0.9 * s)) for s in np.linspace(0.05, 1, 10)]
        d.line(pts, fill=(255, 70, 80), width=9, joint="curve")
    for e in (-1, 1):
        d.line([(256 + e * 92, 130), (256 + e * 170, 80), (256 + e * 150, 130), (256 + e * 170, 180), (256 + e * 92, 130)], fill=(120, 255, 200), width=9, joint="curve")


def gun_tube(d):
    c = (180, 220, 255)
    d.line([(66, 90), (390, 90), (390, 140), (180, 150), (166, 170), (146, 232), (82, 226), (100, 160), (66, 90)], fill=c, width=11, joint="curve")
    d.rounded_rectangle([140, 104, 206, 146], 10, outline=c, width=8)
    for q in range(3):
        d.line([(412, 114), (462, 76 + q * 38)], fill=(255, 140, 40), width=9)


def prawn_tube(d):
    c = (255, 130, 100)
    d.arc([150, 50, 350, 236], 190, 440, fill=c, width=12)
    d.arc([200, 100, 300, 190], 200, 430, fill=c, width=10)
    for a in range(200, 440, 34):
        x, y = np.cos(np.radians(a)), np.sin(np.radians(a))
        d.line([(250 + 50 * x, 144 + 45 * y), (250 + 98 * x, 144 + 92 * y)], fill=c, width=8)
    d.line([(154, 130), (90, 80), (60, 110)], fill=c, width=9, joint="curve")
    d.ellipse([170, 92, 206, 128], outline=(255, 220, 90), width=8)


def tomb_tube(d):
    c = (170, 120, 255)
    d.arc([176, 30, 336, 190], 180, 360, fill=c, width=11)
    d.line([(181, 110), (181, 236)], fill=c, width=11)
    d.line([(331, 110), (331, 236)], fill=c, width=11)
    d.line([(120, 236), (392, 236)], fill=(130, 255, 90), width=11)
    tube(d, "RIP", 130, 84, (130, 255, 90), 6)


def pawn_tube(d):
    c = (255, 60, 160)
    d.ellipse([206, 24, 306, 124], outline=c, width=11)
    d.line([(196, 134), (316, 134)], fill=c, width=11)
    d.line([(230, 140), (206, 226), (306, 226), (282, 140)], fill=c, width=11, joint="curve")
    d.arc([212, 70, 256, 104], 10, 170, fill=(255, 220, 120), width=9)
    d.arc([256, 70, 300, 104], 10, 170, fill=(255, 220, 120), width=9)


def hat_tube(d):
    c = (255, 180, 70)
    d.arc([70, 90, 442, 230], 20, 160, fill=c, width=12)
    d.line([(168, 190), (186, 60), (230, 48), (256, 68), (282, 48), (326, 60), (344, 190)], fill=c, width=11, joint="curve")
    d.line([(178, 156), (334, 156)], fill=(170, 255, 90), width=10)


B = lambda *a: a


def brand(tag, face, name, stack_, boards, posters, neon, painting, hours_, depts):
    return [(tag + "_FACE", face, .42, .55, .3), *[(tag + "_NAME_" + "ABC"[k], third(name, k), .5, .6, .3) for k in range(3)],
            (tag + "_STACK", stack_, .5, .6, .3), (tag + "_BOARD", board(*boards), .42, .6, .3),
            (tag + "_POSTER_A", posters[0], .06, 0, .35), (tag + "_POSTER_B", posters[1], .06, 0, .35),
            (tag + "_NEON", neon, .8, 1, .2), (tag + "_MURAL", painting, 0, 0, .7), (tag + "_HOURS", hours_, .1, 0, .3), (tag + "_DEPT", depts, .2, .4, .4)]


JOBS = [
    *brand("GA", framed(sun(PINE, (48, 94, 58)), ORANGE, lambda d: bear(d, 256, 262, 218)), name_bare,
           stack(logs, lambda d: bear(d, 256, 142, 134), (("RIGHT TO", 100, 330, (255, 246, 220), (246, 210, 150), INK), ("BARE ARMS", 130, 434, (255, 178, 60), (240, 90, 20), INK))),
           (("BUY 2 GUNS", "GET 1 GUN", "SLEEVES CUT", "FREE TODAY"), (206, 80, 20)),
           (poster(PINE, (48, 94, 58), "SLEEVES ARE", lambda d: bear(d, 256, 262, 138), "FOR THE GOVERNMENT"),
            poster((214, 120, 40), (230, 140, 54), "NO SHIRT?", lambda d: bear(d, 256, 262, 138), "WE GET IT")),
           tubes(arm_tube, "BARE", (255, 150, 50), (255, 90, 40), "ARMS", (90, 220, 120)),
           mural(((196, 210, 190), (120, 156, 120), (72, 116, 80), (44, 84, 56), (28, 58, 38)), tiled(lambda d, ox: (bear(d, 150 + ox, 250, 130), [d.polygon([(x + ox, 200), (x + ox - 44, 330), (x + ox + 44, 330)], fill=(30, 70, 44)) for x in (330, 390, 460)]))),
           hours((66, 42, 26), CREAM, ORANGE, "RIGHT TO BARE ARMS", ("OPEN 8 - 8", "SUNDAYS: FLEXING", "NO SLEEVES", "NO SERVICE? NO!", "MORE SERVICE")),
           dept(with_words(GUN_DEPTS, OUTDOORS="CAMO & PEE", CHECKOUT="PAY THE BEAR"), (58, 36, 22), (255, 190, 90))),
    *brand("GG", framed(wall_paper, ROSE, lambda d: granny(d, 250, 268, 218)), name_granny,
           stack(wall_paper, lambda d: granny(d, 256, 146, 134), (("GRANNY", 130, 332, (246, 110, 160), (180, 40, 96), LACE), ("GET YOUR GUN", 100, 440, (120, 66, 120), (90, 40, 96), LACE))),
           (("FREE COOKIE", "W/ EVERY GUN", "WIPE FEET", "OR ELSE"), (190, 50, 110)),
           (poster((250, 180, 200), (252, 200, 214), "NANA KNOWS", lambda d: granny(d, 256, 262, 142), "WINDAGE", PLUM),
            poster((170, 206, 190), (188, 220, 204), "COOKIES &", lambda d: cookies(d, 256, 256, 330), "COVER FIRE", PLUM)),
           tubes(specs_tube, "GRANNY", (255, 90, 170), (190, 130, 255), "GET YOUR GUN", (255, 170, 210)),
           mural(((255, 236, 238), (250, 210, 220), (244, 180, 200), (222, 140, 170), (190, 100, 140)), tiled(lambda d, ox: (granny(d, 150 + ox, 210, 120), cookies(d, 392 + ox, 190, 170), [bloom(d, 60 + q * 100 + ox, 440 + 20 * (q % 2), 30, PAPER) for q in range(5)]))),
           hours(LACE, PLUM, ROSE, "GRANNY GET YOUR GUN", ("OPEN AFTER CHURCH", "CLOSED FOR NAPS", "SHOES OFF", "SAFETY ON", "HUG THE OWNER")),
           dept(with_words(GUN_DEPTS, LONG="BIG ONES", HANDGUNS="PURSE GUNS", AMMO="AMMO & YARN", CHECKOUT="PAY, SWEETIE", OUTDOORS="WARM SOCKS"), (250, 214, 224), PLUM)),
    *brand("GM", framed(candy, CANDY, lambda d: minuteman(d, 240, 266, 214)), name_mint,
           stack(candy, lambda d: minuteman(d, 250, 146, 134), (("THE SECOND", 100, 334, (30, 130, 100), (14, 84, 62), PAPER), ("AMENDMINT", 124, 436, (240, 60, 70), (170, 16, 34), PAPER))),
           (("BREATH OF", "FRESH AMMO", "MINTS SHALL", "NOT B INFRGD"), (200, 30, 44)),
           (poster((40, 140, 110), (54, 160, 126), "FRESH", lambda d: minuteman(d, 240, 262, 142), "FIREPOWER"),
            poster((206, 40, 52), (222, 60, 70), "SHALL NOT BE", lambda d: minuteman(d, 256, 252, 146, INK, False), "UNWRAPPED")),
           tubes(mint_tube, "2ND", (120, 255, 200), (255, 90, 100), "AMENDMINT", (255, 255, 255)),
           mural(((232, 250, 242), (190, 238, 216), (150, 222, 190), (90, 186, 150), (34, 122, 94)), tiled(lambda d, ox: (minuteman(d, 150 + ox, 220, 126), [swirl(d, x + ox, y, 40, PAPER, CANDY) for x, y in ((390, 130), (330, 290), (450, 380), (70, 450))]))),
           hours((236, 252, 246), SPEAR, CANDY, "THE SECOND AMENDMINT", ("OPEN 1776 - 1900", "MUSKETS WELCOME", "WELL REGULATED", "MINTY FRESH", "NO GUM")),
           dept(with_words(GUN_DEPTS, LONG="MUSKETS & UP", AMMO="AMMO & MINTS", CHECKOUT="TAXATION", OUTDOORS="CANDY AISLE", CLASSES="MILITIA CLASS"), (214, 246, 232), (150, 20, 36))),
    *brand("GC", framed(fire, CHROME, lambda d: little_man(d, 250, 260, 214)), name_comp,
           stack(fire, lambda d: little_man(d, 250, 142, 134), (("THE", 80, 316, (255, 255, 255), (150, 158, 170), INK), ("COMPENSATOR", 104, 420, (250, 252, 255), (140, 150, 166), INK))),
           (("BIG GUNS", "SMALL REASON", "NOW EVEN", "BIGGER"), (214, 40, 26)),
           (poster((40, 40, 48), (56, 56, 66), "BIGGER IS", lambda d: little_man(d, 250, 270, 148), "LESS SAD"),
            poster((190, 34, 24), (210, 54, 30), "HAVE YOU TRIED", lambda d: revolver(d, 190, 270, 440, INK, CHROME, 1.1), "THERAPY? NO? OK")),
           tubes(gun_tube, "BIG", (255, 80, 40), (180, 220, 255), "GUNS", (255, 140, 40)),
           mural(((34, 34, 40), (90, 20, 18), (170, 36, 22), (236, 90, 26), (252, 170, 50)), tiled(lambda d, ox: (revolver(d, 190 + ox, 170, 400, INK, CHROME, 1.0), star(d, 440 + ox, 330, 40, CHROME, INK)))),
           hours((22, 22, 26), CHROME, HOT, "THE COMPENSATOR", ("OPEN LOUD", "PARKING: 3 SPOTS", "PER TRUCK", "WE DON'T JUDGE", "(MUCH)")),
           dept(with_words(GUN_DEPTS, LONG="LONGEST GUNS", HANDGUNS="2-HAND GUNS", AMMO="BIG BULLETS", OUTDOORS="CHROME", CLASSES="FEELINGS"), (24, 24, 28), (255, 150, 60))),
    *brand("PP", framed(sky((46, 160, 176), DEEP_SEA), CORAL, lambda d: prawn(d, 270, 272, 214)), name_prawn,
           stack(sky((46, 160, 176), DEEP_SEA), lambda d: prawn(d, 262, 150, 132), (("THE PRAWN", 124, 336, (255, 196, 160), (250, 96, 70), (6, 40, 56)), ("SHOP", 130, 440, (255, 250, 236), (210, 240, 240), (6, 40, 56)))),
           (("WE BUY GOLD", "WE SELL BAIT", "SAME COUNTER", "WASH HANDS"), (20, 120, 140)),
           (poster((20, 110, 130), (30, 130, 150), "SHELL OUT", lambda d: prawn(d, 268, 268, 140), "LESS"),
            poster((250, 150, 110), (252, 170, 130), "WE BUY", lambda d: clam(d, 256, 270, 270), "CLAMS")),
           tubes(prawn_tube, "PRAWN", (255, 130, 100), (90, 230, 240), "CASH FAST", (90, 230, 240)),
           mural(((150, 220, 226), (90, 190, 204), (50, 150, 172), (26, 108, 136), (14, 70, 98)), tiled(lambda d, ox: (prawn(d, 160 + ox, 200, 128), clam(d, 400 + ox, 230, 130), [ring(d, x + ox, y, r, r, (190, 236, 240), PAPER, 3) for x, y, r in ((330, 90, 14), (350, 50, 8), (470, 120, 11), (60, 420, 12), (290, 440, 16))]))),
           hours((230, 246, 244), DEEP_SEA, SEA, "THE PRAWN SHOP", ("OPEN AT HIGH TIDE", "WE BUY GOLD", "WE BUY SILVER", "WE BUY SHRIMP", "NO CRABS")),
           dept(with_words(PAWN_DEPTS, LOANS="NET LOANS", ELECTRONICS="ELECTRIC EELS", ODDITIES="FLOTSAM", WE="WE BUY CLAMS"), DEEP_SEA, (255, 190, 150))),
    *brand("PD", framed(sky((40, 22, 64), (110, 90, 140)), ROT, lambda d: undead(d, 256, 262, 218)), name_dead,
           stack(sky((40, 22, 64), (100, 78, 130)), lambda d: undead(d, 256, 146, 136), (("PAWN OF", 120, 336, (190, 240, 110), (96, 170, 40), INK), ("THE DEAD", 120, 440, (190, 240, 110), (96, 170, 40), INK))),
           (("GRAVE DEALS", "DUG UP FRESH", "NO QUESTIONS", "NO PULSE OK"), (90, 40, 130)),
           (poster((60, 40, 90), (76, 54, 110), "WE BUY FROM", lambda d: undead(d, 266, 256, 140), "ANYBODY"),
            poster((60, 100, 50), (76, 120, 60), "YOU CAN'T", lambda d: tomb(d, 250, 400, 190, 270, ("HERE LIES", "A TOASTER", "$12")), "TAKE IT WITH YOU")),
           tubes(tomb_tube, "PAWN", (130, 255, 90), (170, 120, 255), "OF THE DEAD", (130, 255, 90)),
           mural(((60, 44, 92), (78, 60, 112), (60, 44, 86), (44, 66, 50), (28, 44, 34)), tiled(lambda d, ox: (ring(d, 420 + ox, 90, 46, 46, (236, 236, 200), None, 0), undead(d, 150 + ox, 250, 130), tomb(d, 360 + ox, 350, 80, 120, ("BOB",)), tomb(d, 460 + ox, 390, 80, 110, ("KEVIN",))))),
           hours((34, 20, 52), ROT, ROT, "PAWN OF THE DEAD", ("OPEN TILL MIDNIGHT", "GHOSTS: USE DOOR", "NO BODY PARTS", "(TEETH OK)", "R.I.PRICES")),
           dept(with_words(PAWN_DEPTS, JEWELRY="GRAVE GOODS", LOANS="LAST LOANS", MUSIC="ORGANS", ODDITIES="CURSED STUFF", CHECKOUT="CHECK OUT"), (38, 22, 58), (180, 236, 110))),
    *brand("PG", framed(lambda d, *_: drapes(d), NEON, lambda d: showman(d, 256, 284, 196)), name_porn,
           stack(lambda d: drapes(d), lambda d: showman(d, 256, 176, 132), (("PAWNO", 130, 354, (255, 190, 230), (255, 40, 150), (40, 6, 26)), ("GRAPHY", 120, 450, (255, 190, 230), (255, 40, 150), (40, 6, 26)))),
           (("NOT WHAT U", "THINK IT IS", "JUST TOOLS &", "TROMBONES"), (220, 30, 120)),
           (poster((120, 16, 60), (150, 26, 80), "UNCENSORED", lambda d: showman(d, 256, 262, 136), "PRICES"),
            poster((40, 20, 60), (56, 30, 80), "18 AND UP", lambda d: showman(d, 256, 262, 136, INK, (176, 120, 226)), "KIDS HAVE NO GOLD")),
           tubes(pawn_tube, "PAWN", (255, 60, 160), (255, 210, 90), "OGRAPHY", (170, 80, 255)),
           mural(((46, 12, 40), (90, 14, 56), (130, 18, 66), (90, 12, 50), (50, 8, 36)), tiled(lambda d, ox: (showman(d, 140 + ox, 200, 124), showman(d, 390 + ox, 210, 110, INK, (176, 120, 226)), [star(d, 40 + q * 104 + ox, 440 + 24 * (q % 2), 24, GOLD) for q in range(5)]))),
           hours((34, 10, 26), (255, 150, 210), NEON, "PAWNOGRAPHY", ("OPEN LATE", "PLEASE DO TOUCH", "THE LAWN MOWERS", "WE'VE SEEN IT ALL", "$20, FINAL")),
           dept(with_words(PAWN_DEPTS, JEWELRY="SHINY THINGS", LOANS="PRIVATE LOANS", ELECTRONICS="TURNS ON", TOOLS="POWER TOOLS", MUSIC="SMOOTH JAZZ", ODDITIES="WEIRD STUFF"), (44, 12, 34), (255, 140, 206))),
    *brand("PH", framed(sun((236, 200, 140), (244, 214, 160)), SADDLE, lambda d: loogie(d, 256, 264, 208)), name_hock,
           stack(sun((236, 200, 140), (244, 214, 160)), lambda d: loogie(d, 256, 150, 132), (("HOCK-A", 124, 340, (150, 60, 26), (84, 28, 14), (255, 240, 200)), ("LOOGIE", 130, 444, (150, 60, 26), (84, 28, 14), (255, 240, 200)))),
           (("HOWDY", "CASH 4 GOLD", "CASH 4 TEETH", "MIND FLOOR"), (110, 150, 30)),
           (poster((196, 110, 50), (212, 130, 66), "SPIT &", lambda d: loogie(d, 256, 262, 134), "SHAKE ON IT"),
            poster((90, 130, 120), (106, 148, 136), "SPITTOONS", lambda d: spittoon(d, 256, 270, 250), "$9. USED. VERY.")),
           tubes(hat_tube, "HOCK", (170, 255, 90), (255, 180, 70), "A LOOGIE", (255, 180, 70)),
           mural(((250, 214, 150), (240, 176, 104), (214, 130, 70), (170, 90, 50), (120, 60, 36)), tiled(lambda d, ox: (loogie(d, 150 + ox, 220, 126), spittoon(d, 390 + ox, 300, 120), [(stroke(d, [(x + ox, 260), (x + ox, 130)], 22, (70, 130, 70)), stroke(d, [(x + ox, 210), (x + ox + 34, 200), (x + ox + 34, 160)], 14, (70, 130, 70))) for x in (320, 470)]))),
           hours((246, 224, 178), (90, 44, 20), SADDLE, "HOCK-A-LOOGIE", ("SUNUP - SUNDOWN", "HATS ON", "SPIT IN THE POT", "NOT AT THE POT", "NO REFUNDS, PARDNER")),
           dept(with_words(PAWN_DEPTS, JEWELRY="GOLD RUSH", LOANS="SPIT & SHAKE", ELECTRONICS="TALKING BOXES", MUSIC="HONKY TONK", CHECKOUT="PAY HERE, PARD", ODDITIES="LOST SADDLES"), (112, 62, 32), (255, 226, 160))),
    ("GP_RACK_WOOD", rack([(140, 84, 44), (110, 62, 34), (168, 108, 60), (90, 66, 40)], False), 0, 0, .4), ("GP_RACK_BLACK", rack([(44, 46, 52), (70, 72, 64), (120, 108, 82), (40, 40, 44)], True), 0, 0, .4),
    ("GP_PISTOLS", peg_pistols, 0, 0, .4), ("GP_PISTOLS_TOP", case_pistols, 0, 0, .3), ("GP_AMMO_A", ammo_a, 0, 0, .4), ("GP_AMMO_B", ammo_b, 0, 0, .4),
    ("GP_HUNT", hunt, 0, 0, .4), ("GP_OPTICS", optics, 0, 0, .4), ("GP_CAMO", camo([(112, 116, 74), (70, 80, 48), (60, 46, 32), (150, 142, 100)], 2), 0, 0, .95),
    ("GP_BULLSEYE", lambda t: picture(t, bullseye), 0, 0, .7), ("GP_ZOMBIE", lambda t: picture(t, zombie_target), 0, 0, .7), ("GP_RULES", lambda t: picture(t, rules), .04, 0, .4),
    ("GP_KNIVES", knives, 0, 0, .3), ("GP_FOAM", foam, 0, 0, 1), ("GP_BRASS", brass, 0, 0, .35),
    ("GP_GUN_TILL", screen_till("KA-CHING 3000", (170, 60, 30), ("PEW", "PEW PEW", "BIG PEW", "BULLETS", "JERKY", "UPSELL", "SMILE", "NO"), "$999.98"), .2, .9, .2), ("GP_FORM", lambda t: picture(t, form), 0, 0, .7),
    ("GP_RINGS", velvet_rows((70, 40, 96), 6, 6, a_ring), 0, 0, .35), ("GP_WATCHES", velvet_rows((196, 190, 176), 3, 5, a_watch), 0, 0, .3), ("GP_COINS", velvet_rows((30, 50, 90), 6, 6, a_coin), 0, 0, .3),
    ("GP_CHAINS", necklaces, 0, 0, .35), ("GP_TVS", tellies, .3, .85, .15), ("GP_PHONES", velvet_rows((210, 214, 220), 3, 5, a_phone), 0, 0, .25), ("GP_USED", used, 0, 0, .5), ("GP_PLEDGES", pledges, 0, 0, .7),
    ("GP_TICKET", lambda t: picture(t, ticket), 0, 0, .7), ("GP_RATES", lambda t: picture(t, rates), .06, .3, .4), ("GP_CAMS", lambda t: picture(t, cams), .2, .9, .2),
    ("GP_PAWN_TILL", screen_till("LOWBALL-O-MATIC", (40, 90, 130), ("GOLD?", "FAKE", "TV", "GUITAR", "GRANDMA'S", "HAGGLE", "SIGH", "$11"), "$11.00"), .2, .9, .2),
    ("GP_GLOW_ICE", plain((190, 226, 255)), .8, 1, .3), ("GP_GLOW_VIOLET", plain((190, 120, 255)), .8, 1, .3),
]
