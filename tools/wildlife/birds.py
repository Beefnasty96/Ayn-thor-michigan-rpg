"""The birds of Michigan, from one description: a body, a neck, a beak, legs, a tail, folded wings for the ground and open
ones for the air. (Folded wings shrink to nothing while the others unfold: see the bones "fold" and "wing".)

Space as in shapes.py, but a bird is modeled 1 m long from breast to rump and made as small as it is by its scale.
"""
import numpy as np

from deer import mix
from shapes import Model, Pose, Skeleton, smooth

C = lambda *a: np.array(a, float)
WHITE, BLACK = C(0.93, 0.92, 0.89), C(0.045, 0.045, 0.05)
YELLOW, ORANGE, HORN, GREY = C(0.88, 0.66, 0.16), C(0.84, 0.40, 0.11), C(0.32, 0.29, 0.25), C(0.45, 0.46, 0.48)

# What the numbers mean (meters are of the 1 m bird; "size" makes it real: the length of the body without neck and tail):
#   size, stand: height of the belly over the ground, tilt: how upright the body is, deg, fat, neck: length, lean: how far
#   forward the neck goes, head: radius, beak: (length, thickness, hook), tail: (length, width, raise), span: of one wing,
#   deep: chord of the wing, tip: how pointed, 0 to 1
# Colors: back, wing, breast, belly, head, tail, beak, leg, flight (feathers of the open wing), under (the open wing from below)
BASE = dict(tilt=14, fat=1.0, neck=0.16, lean=0.5, head=0.17, beak=(0.16, 0.050, 0.0), tail=(0.60, 0.13, 0), stand=0.30, span=1.15, deep=0.52, tip=0.5,
            beak_c=HORN, leg_c=HORN, more=None, extras=())


def kind(**k):
    d = dict(BASE)
    d.update(k)
    d.setdefault("wing", d["back"])
    d.setdefault("belly", d["breast"])
    d.setdefault("tail_c", d["wing"])
    d.setdefault("flight", d["wing"] * 0.8)
    d.setdefault("under", mix(d["flight"][None], C(0.7, 0.7, 0.7), np.array([0.45]))[0])
    d.setdefault("head_c", d["back"])
    return d


# ---- marks that no two birds share: more(c, p, n, w) paints over the body; w: what part ("body", "head", "wing", "tail", "open")

def _robin(c, p, n, w):
    if w == "head":
        r = np.hypot(p[:, 1] - EYE[1], p[:, 2] - EYE[2])
        c = mix(c, WHITE, smooth(0.075 - r, 0, 0.02) * smooth(r, 0.03, 0.05) * 0.8)
    if w == "body":
        c = mix(c, WHITE, smooth(-p[:, 2], 0.28, 0.42) * smooth(-n[:, 1], 0.1, 0.5))
    return c


def _jay(c, p, n, w):
    if w == "head":
        c = mix(c, WHITE, smooth(EYE[1] - p[:, 1], 0.0, 0.04))
        c = mix(c, BLACK, smooth(0.035 - np.abs(p[:, 2] - EYE[2] + 0.13), 0.0, 0.02))
    if w in ("wing", "open", "tail"):
        bars = smooth(np.sin(p[:, 2] * 46 if w != "open" else p[:, 0] * 40), 0.45, 0.75)
        c = mix(c, BLACK, bars * 0.75)
        edge = smooth(-p[:, 2], 0.42, 0.46) if w == "wing" else smooth(-p[:, 2], 0.96, 1.0) if w == "tail" else np.zeros(len(p))
        c = mix(c, WHITE, edge)
    return c


def _cardinal(c, p, n, w):
    if w == "head":
        r = np.hypot(p[:, 1] - EYE[1] + 0.04, p[:, 2] - EYE[2] - 0.10)
        c = mix(c, BLACK, smooth(0.10 - r, 0.0, 0.03))
    return c


def _goldfinch(c, p, n, w):
    if w == "head":
        c = mix(c, BLACK, smooth(p[:, 1] - EYE[1], 0.02, 0.06) * smooth(p[:, 2] - EYE[2], -0.06, 0.0))
    if w == "wing":
        c = mix(c, WHITE, smooth(0.030 - np.abs(p[:, 2] + 0.06), 0, 0.02) * 0.9)
    return c


def _chickadee(c, p, n, w):
    if w == "head":
        c = mix(c, WHITE, smooth(EYE[1] - 0.005 - p[:, 1], 0.0, 0.03))
        c = mix(c, BLACK, smooth(EYE[1] - 0.12 - p[:, 1], 0.0, 0.03))
    return c


def _sparrow(c, p, n, w):
    if w in ("wing", "body"):
        c = c * (1 - 0.45 * smooth(np.sin(np.arctan2(p[:, 0], p[:, 1] - 0.3) * 16), 0.3, 0.8) * (n[:, 1] > 0.1))[:, None]
    if w == "wing":
        c = mix(c, WHITE, smooth(0.022 - np.abs(p[:, 2] - 0.02), 0, 0.02) * 0.8)
    if w == "head":
        c = mix(c, BLACK, smooth(p[:, 2] - EYE[2], -0.02, 0.03) * smooth(EYE[1] - 0.05 - p[:, 1], 0.0, 0.03))
        c = mix(c, C(0.72, 0.70, 0.66), smooth(EYE[1] - p[:, 1], 0.0, 0.03) * smooth(EYE[2] - p[:, 2], 0.0, 0.04))
    return c


def _redwing(c, p, n, w):
    if w == "wing":
        r = np.hypot(p[:, 1] - 0.55, p[:, 2] - 0.18)
        c = mix(c, C(0.90, 0.70, 0.22), smooth(0.200 - r, 0.0, 0.02))
        c = mix(c, C(0.80, 0.08, 0.04), smooth(0.150 - r, 0.0, 0.02))
    if w == "open":
        near = smooth(0.44 - p[:, 0], 0.0, 0.03) * smooth(p[:, 2], -0.02, 0.03)
        c = mix(c, C(0.80, 0.08, 0.04), near)
    return c


def _starling(c, p, n, w):
    dots = smooth(np.sin(p[:, 0] * 75) * np.sin(p[:, 1] * 70 + 1) * np.sin(p[:, 2] * 72), 0.25, 0.5)
    gloss = 0.5 + 0.5 * np.sin(p[:, 2] * 7 + p[:, 1] * 9)
    c = mix(c, mix(np.tile(C(0.05, 0.11, 0.085), (len(p), 1)), C(0.10, 0.06, 0.13), gloss), np.full(len(p), 0.7))
    return mix(c, C(0.55, 0.50, 0.42), dots * 0.6)


def _dove(c, p, n, w):
    if w == "wing":
        c = mix(c, BLACK, smooth(np.sin(p[:, 2] * 33) * np.sin(p[:, 1] * 30), 0.55, 0.75))
    if w == "tail":
        c = mix(c, WHITE, smooth(np.abs(p[:, 0]), 0.055, 0.08))
    return c


def _pigeon(c, p, n, w):
    if w == "body":
        c = mix(c, mix(np.tile(C(0.10, 0.30, 0.22), (len(p), 1)), C(0.33, 0.16, 0.34), smooth(p[:, 1], 0.55, 0.75)), smooth(p[:, 2], 0.28, 0.36))
    if w == "wing":
        c = mix(c, BLACK, np.maximum(smooth(0.03 - np.abs(p[:, 2] + 0.16), 0, 0.015), smooth(0.03 - np.abs(p[:, 2] + 0.30), 0, 0.015)))
    if w == "tail":
        c = mix(c, BLACK, smooth(-p[:, 2], 0.85, 0.9))
    return c


def _woodpecker(c, p, n, w):
    if w in ("wing", "open"):
        a = p[:, 2] if w == "wing" else p[:, 0]
        c = mix(c, WHITE, smooth(np.sin(a * 42) * np.sin(p[:, 1] * 38 if w == "wing" else p[:, 2] * 30), 0.2, 0.45))
    if w == "body":
        c = mix(c, WHITE, smooth(0.07 - np.abs(p[:, 0]), 0.0, 0.03) * smooth(n[:, 1], 0.2, 0.5))
    if w == "head":
        c = mix(c, WHITE, np.maximum(smooth(0.03 - np.abs(p[:, 1] - EYE[1] - 0.065), 0, 0.02), smooth(0.03 - np.abs(p[:, 1] - EYE[1] + 0.06), 0, 0.02)))
        c = mix(c, C(0.80, 0.08, 0.05), smooth(EYE[2] - 0.17 - p[:, 2], 0.0, 0.03) * smooth(p[:, 1] - EYE[1], 0.0, 0.03))
    return c


def _mallard(c, p, n, w):
    if w == "body":
        c = mix(c, WHITE, smooth(0.028 - np.abs(p[:, 2] - 0.44), 0, 0.02) * smooth(p[:, 1], 0.4, 0.5))
        c = mix(c, C(0.04, 0.15, 0.09), smooth(p[:, 2], 0.465, 0.48))
        c = mix(c, BLACK, smooth(-p[:, 2], 0.42, 0.47))
    if w in ("wing", "open"):
        a = (smooth(0.05 - np.abs(p[:, 2] + 0.25), 0, 0.02) * smooth(0.40 - p[:, 1], 0, 0.04)) if w == "wing" else smooth(-p[:, 2], 0.14, 0.18) * smooth(0.6 - p[:, 0], 0, 0.05)
        c = mix(c, C(0.12, 0.17, 0.52), a)
    return c


def _hen_mallard(c, p, n, w):
    mottle = smooth(np.sin(p[:, 0] * 45) * np.sin(p[:, 2] * 40 + p[:, 1] * 25), 0.0, 0.5)
    c = c * (1.12 - 0.42 * mottle)[:, None]
    if w == "open":
        c = mix(c, C(0.12, 0.17, 0.52), smooth(-p[:, 2], 0.14, 0.18) * smooth(0.6 - p[:, 0], 0, 0.05))
    if w == "head":
        c = mix(c, C(0.16, 0.12, 0.08), smooth(0.022 - np.abs(p[:, 1] - EYE[1]), 0, 0.02))
    return c


def _goose(c, p, n, w):
    if w == "body":
        c = mix(c, BLACK, smooth(p[:, 1] + p[:, 2] * 0.8, 1.00, 1.03))
        c = mix(c, WHITE, smooth(-p[:, 2], 0.38, 0.45) * smooth(-n[:, 1], -0.1, 0.2))
        c = c * (1 - 0.18 * smooth(np.sin(p[:, 2] * 34), 0.2, 0.7) * smooth(0.95 - p[:, 1] - p[:, 2] * 0.8, 0, 0.05))[:, None]
    if w == "wing":
        c = mix(c, C(0.62, 0.55, 0.45), smooth(np.sin(p[:, 2] * 34 + p[:, 1] * 10), 0.6, 0.9) * 0.6)
    if w == "head":
        r = np.hypot(p[:, 1] - EYE[1] + 0.055, p[:, 2] - EYE[2] + 0.055)
        c = mix(c, WHITE, smooth(0.062 - r, 0.0, 0.02))
    if w == "tail":
        c = mix(c, WHITE, smooth(0.62 + p[:, 2], 0.0, 0.03))
    return c


def _turkey(c, p, n, w):
    scale = np.sin(p[:, 2] * 38) * np.sin(p[:, 1] * 34 + 0.7)
    if w in ("body", "wing"):
        c = mix(c, C(0.36, 0.20, 0.08), smooth(scale, 0.2, 0.6) * 0.75)
        c = mix(c, C(0.10, 0.16, 0.10), smooth(-scale, 0.3, 0.7) * 0.5)
    if w == "wing" or w == "open":
        a = p[:, 1] if w == "wing" else p[:, 0]
        c = mix(c, C(0.72, 0.68, 0.60), smooth(np.sin((a - p[:, 2] * 0.3) * 60), 0.3, 0.6) * (smooth(0.36 - p[:, 1], 0, 0.05) if w == "wing" else smooth(-p[:, 2], -0.05, 0.05)))
    if w == "tail":
        c = mix(c, C(0.52, 0.30, 0.14), smooth(np.sin(p[:, 2] * 50), 0.2, 0.6) * 0.6)
        c = mix(c, BLACK, smooth(-p[:, 2], 0.86, 0.90))
        c = mix(c, C(0.60, 0.36, 0.17), smooth(-p[:, 2], 0.94, 0.97))
    return c


def _pheasant(c, p, n, w):
    if w == "body":
        s = np.sin(p[:, 2] * 40) * np.sin(p[:, 1] * 36)
        c = mix(c, C(0.12, 0.07, 0.05), smooth(s, 0.3, 0.6) * 0.8)
        ring = p[:, 1] + p[:, 2] * 0.6
        c = mix(c, WHITE, smooth(0.028 - np.abs(ring - 0.865), 0.0, 0.015))
        c = mix(c, C(0.05, 0.18, 0.12), smooth(ring, 0.89, 0.90))
    if w == "wing":
        c = mix(c, C(0.55, 0.52, 0.42), smooth(np.sin(p[:, 2] * 36) * np.sin(p[:, 1] * 40 + 1), 0.2, 0.6) * 0.8)
    if w == "head":
        r = np.hypot(p[:, 1] - EYE[1], p[:, 2] - EYE[2])
        c = mix(c, C(0.76, 0.08, 0.06), smooth(0.075 - r, 0.0, 0.02))
    if w == "tail":
        c = mix(c, C(0.16, 0.10, 0.06), smooth(np.sin(p[:, 2] * 30), 0.55, 0.8))
    return c


def _grouse(c, p, n, w):
    s = np.sin(p[:, 2] * 38 + p[:, 0] * 20) * np.sin(p[:, 1] * 34)
    c = mix(c, C(0.20, 0.13, 0.08), smooth(s, 0.15, 0.55) * 0.75)
    if w == "tail":
        c = mix(c, BLACK, smooth(0.035 - np.abs(p[:, 2] + 0.92), 0, 0.02))
    if w == "body":
        c = mix(c, WHITE * 0.9, smooth(-n[:, 1], 0.2, 0.7) * smooth(np.sin(p[:, 2] * 30), -0.2, 0.4) * 0.8)
    return c


def _hawk(c, p, n, w):
    if w == "body":
        band = smooth(0.09 - np.abs(p[:, 1] - 0.42), 0.0, 0.05) * smooth(np.sin(p[:, 0] * 60) * np.sin(p[:, 1] * 50 + 1), -0.2, 0.4) * smooth(p[:, 2], -0.1, 0.05)
        c = mix(c, C(0.30, 0.19, 0.11), band)
    if w == "wing":
        c = mix(c, WHITE * 0.8, smooth(np.sin(p[:, 2] * 30) * np.sin(p[:, 1] * 33), 0.45, 0.8) * 0.5)
    if w == "tail":
        c = mix(c, C(0.12, 0.08, 0.06), smooth(0.014 - np.abs(p[:, 2] + 0.90), 0, 0.01))
    if w == "under":
        c = mix(c, C(0.24, 0.17, 0.12), smooth(p[:, 0], 1.35, 1.42) * smooth(-p[:, 2], 0.05, 0.12) + smooth(0.40 - p[:, 0], 0.0, 0.1) * 0 + smooth(p[:, 2], 0.10, 0.14) * smooth(0.75 - p[:, 0], 0.0, 0.05))
        c = mix(c, C(0.30, 0.22, 0.16), smooth(np.sin(p[:, 2] * 42), 0.5, 0.8) * smooth(-p[:, 2], 0.0, 0.05) * 0.5)
    return c


def _vulture(c, p, n, w):
    if w == "under":
        c = mix(c, C(0.52, 0.51, 0.50), smooth(-p[:, 2], -0.01, 0.06))
    if w == "head":
        c = mix(c, C(0.72, 0.62, 0.55), smooth(p[:, 2] - EYE[2], 0.03, 0.09))
    return c


def _eagle(c, p, n, w):
    if w == "body":
        c = mix(c, WHITE, smooth(p[:, 1] + p[:, 2] * 0.35, 0.84, 0.87))
        c = mix(c, WHITE, smooth(-p[:, 2], 0.42, 0.46))
    return c


def _heron(c, p, n, w):
    if w == "head":
        c = mix(c, WHITE, smooth(p[:, 1] - EYE[1], -0.09, -0.05) * smooth(p[:, 2] - EYE[2], -0.18, -0.1))
        c = mix(c, C(0.08, 0.09, 0.12), smooth(p[:, 1] - EYE[1], 0.012, 0.03) * smooth(EYE[2] + 0.02 - p[:, 2], 0.0, 0.04))
    if w == "body":
        c = mix(c, C(0.10, 0.11, 0.14), smooth(p[:, 1] - 0.62, 0.0, 0.05) * smooth(np.sin(p[:, 1] * 30), 0.6, 0.9) * smooth(n[:, 2], 0.5, 0.8))
        c = mix(c, C(0.62, 0.55, 0.52), smooth(p[:, 1] - 0.62, 0.0, 0.1) * smooth(-n[:, 2], -0.5, 0.2) * 0.8)
    if w == "open":
        c = mix(c, C(0.12, 0.13, 0.17), np.maximum(smooth(p[:, 0], 1.2, 1.35), smooth(-p[:, 2], 0.22, 0.28)))
    return c


def _crane(c, p, n, w):
    if w == "head":
        c = mix(c, C(0.72, 0.10, 0.07), smooth(p[:, 1] - EYE[1], 0.0, 0.03) * smooth(p[:, 2] - EYE[2], -0.08, -0.02))
    if w in ("body", "wing"):
        c = mix(c, C(0.52, 0.36, 0.22), smooth(np.sin(p[:, 2] * 11 + p[:, 1] * 14), 0.2, 0.8) * 0.4)
    return c


def _gull(c, p, n, w):
    if w == "body":
        c = mix(c, WHITE, smooth(p[:, 1] + p[:, 2] * 0.6, 0.82, 0.88))
    if w == "wing":
        c = mix(c, BLACK, smooth(-p[:, 2], 0.42, 0.47))
        c = mix(c, WHITE, smooth(0.02 - np.abs(p[:, 2] + 0.60), 0, 0.01))
    if w in ("open", "under"):
        c = mix(c, BLACK, smooth(p[:, 0], 1.70, 1.80))
        c = mix(c, WHITE, smooth(-p[:, 2], 0.20, 0.24) * smooth(1.7 - p[:, 0], 0, 0.1))
    return c


def _loon(c, p, n, w):
    if w in ("body", "wing"):
        c = mix(c, WHITE, smooth(np.sin(p[:, 2] * 52) * np.sin(np.arctan2(p[:, 0], p[:, 1]) * 22), 0.25, 0.5) * smooth(n[:, 1], 0.0, 0.3) * smooth(0.62 - p[:, 1] * 0.6 - p[:, 2] * 0.5, 0, 0.05))
    if w == "body":
        c = mix(c, WHITE, smooth(-n[:, 1], 0.0, 0.3) * smooth(0.55 - p[:, 1], 0, 0.05))
        neck = smooth(p[:, 1], 0.52, 0.56)
        c = mix(c, BLACK, neck)
        c = mix(c, WHITE, smooth(0.030 - np.abs(p[:, 1] - 0.66), 0, 0.01) * smooth(np.sin(np.arctan2(p[:, 0], p[:, 2] - 0.42) * 16), 0.0, 0.3) * neck)
    return c


def _barred(c, p, n, w):
    a = p[:, 2] * 40 + p[:, 1] * 8
    return mix(c, C(0.10, 0.10, 0.12), smooth(np.sin(a), -0.1, 0.35) * 0.85)


def _rooster(c, p, n, w):
    if w == "body":
        ring = p[:, 1] + p[:, 2] * 0.5
        c = mix(c, C(0.80, 0.44, 0.10), smooth(ring, 0.66, 0.74))
        c = mix(c, C(0.80, 0.44, 0.10), smooth(-p[:, 2], 0.22, 0.32) * smooth(p[:, 1], 0.5, 0.6))
    if w == "wing":
        c = mix(c, C(0.06, 0.16, 0.13), smooth(0.05 - np.abs(p[:, 2] + 0.10), 0, 0.03))
    return c


def _buff(c, p, n, w):
    return c * (1 - 0.10 * smooth(np.sin(p[:, 2] * 34) * np.sin(p[:, 1] * 34), 0.2, 0.6))[:, None]


COMB, SKIN = C(0.78, 0.07, 0.06), C(0.72, 0.16, 0.12)
HEN = dict(tilt=8, fat=1.22, neck=0.24, lean=0.30, head=0.115, beak=(0.10, 0.045, 0.3), tail=(0.42, 0.13, 48), stand=0.34, span=0.85, deep=0.55, tip=0.2,
           beak_c=C(0.80, 0.62, 0.28), leg_c=C(0.82, 0.62, 0.20), extras=("comb",))

BIRDS = {
    # The small ones. size: the real length of the body in meters.
    "robin": kind(size=0.125, back=C(0.31, 0.29, 0.26), breast=C(0.72, 0.29, 0.10), head_c=C(0.13, 0.12, 0.12), beak_c=YELLOW, tail=(0.62, 0.13, 0), stand=0.33, more=_robin),
    "jay": kind(size=0.13, back=C(0.26, 0.40, 0.66), wing=C(0.20, 0.40, 0.76), breast=C(0.78, 0.78, 0.78), tail_c=C(0.20, 0.40, 0.76), beak_c=BLACK, leg_c=BLACK, beak=(0.20, 0.055, 0.1), tail=(0.80, 0.15, 0), more=_jay, extras=("crest",)),
    "cardinal": kind(size=0.105, back=C(0.62, 0.10, 0.07), wing=C(0.52, 0.09, 0.07), breast=C(0.80, 0.09, 0.05), head_c=C(0.82, 0.09, 0.05), beak_c=C(0.90, 0.40, 0.14), beak=(0.14, 0.085, 0.2), tail=(0.80, 0.13, 0), more=_cardinal, extras=("crest",)),
    "cardinal_hen": kind(size=0.105, back=C(0.45, 0.33, 0.23), wing=C(0.52, 0.24, 0.17), breast=C(0.62, 0.46, 0.31), head_c=C(0.52, 0.36, 0.25), beak_c=C(0.90, 0.40, 0.14), beak=(0.14, 0.085, 0.2), tail_c=C(0.55, 0.20, 0.14), tail=(0.80, 0.13, 0), more=_cardinal, extras=("crest",)),
    "goldfinch": kind(size=0.070, back=C(0.90, 0.72, 0.08), wing=BLACK, breast=C(0.95, 0.78, 0.10), beak_c=C(0.90, 0.55, 0.25), leg_c=C(0.6, 0.42, 0.3), beak=(0.12, 0.065, 0.0), more=_goldfinch),
    "chickadee": kind(size=0.066, back=C(0.42, 0.42, 0.39), breast=C(0.80, 0.77, 0.70), belly=C(0.78, 0.66, 0.50), head_c=BLACK, beak_c=BLACK, head=0.20, beak=(0.09, 0.040, 0.0), tail=(0.66, 0.10, 0), more=_chickadee),
    "sparrow": kind(size=0.082, back=C(0.42, 0.27, 0.16), breast=C(0.60, 0.56, 0.50), head_c=C(0.36, 0.25, 0.18), beak=(0.12, 0.065, 0.0), beak_c=C(0.20, 0.18, 0.16), more=_sparrow),
    "bluebird": kind(size=0.092, back=C(0.13, 0.27, 0.66), breast=C(0.68, 0.32, 0.15), belly=WHITE, beak_c=BLACK, beak=(0.12, 0.045, 0.0), tail=(0.5, 0.12, 0)),
    "redwing": kind(size=0.112, back=BLACK, breast=BLACK, beak_c=BLACK, leg_c=BLACK, beak=(0.20, 0.055, 0.0), tail=(0.62, 0.13, 0), more=_redwing),
    "starling": kind(size=0.112, back=C(0.08, 0.09, 0.09), breast=C(0.07, 0.08, 0.08), beak_c=YELLOW, leg_c=C(0.6, 0.35, 0.25), beak=(0.21, 0.045, 0.0), tail=(0.36, 0.12, 0), stand=0.32, tip=0.8, more=_starling),
    "woodpecker": kind(size=0.092, back=BLACK, breast=WHITE, head_c=BLACK, beak_c=BLACK, beak=(0.20, 0.045, 0.0), tail=(0.52, 0.09, 0), tilt=20, stand=0.22, more=_woodpecker),
    "dove": kind(size=0.150, back=C(0.50, 0.42, 0.35), breast=C(0.66, 0.53, 0.45), head_c=C(0.60, 0.49, 0.41), beak_c=BLACK, leg_c=C(0.70, 0.30, 0.26), head=0.125, neck=0.20, beak=(0.12, 0.032, 0.0), tail=(0.86, 0.12, 0), stand=0.22, tip=0.8, more=_dove),
    "pigeon": kind(size=0.185, back=C(0.42, 0.45, 0.50), wing=C(0.55, 0.58, 0.62), breast=C(0.36, 0.39, 0.45), head_c=C(0.24, 0.28, 0.35), beak_c=C(0.2, 0.2, 0.2), leg_c=C(0.74, 0.28, 0.24), head=0.125, neck=0.22, beak=(0.10, 0.038, 0.1), tail=(0.44, 0.15, 0), stand=0.22, tip=0.7, under=C(0.8, 0.81, 0.83), more=_pigeon),
    "crow": kind(size=0.225, back=BLACK, breast=BLACK, beak_c=BLACK, leg_c=BLACK, head=0.15, beak=(0.24, 0.070, 0.15), tail=(0.62, 0.16, 0), stand=0.32, span=1.55, deep=0.62, tip=0.25, under=C(0.09, 0.09, 0.10)),
    # On and by the water.
    "mallard": kind(size=0.33, back=C(0.46, 0.43, 0.40), wing=C(0.52, 0.49, 0.45), breast=C(0.29, 0.15, 0.09), belly=C(0.72, 0.71, 0.69), head_c=C(0.04, 0.17, 0.10), tail_c=WHITE, beak_c=C(0.78, 0.68, 0.22), leg_c=ORANGE, tilt=3, fat=1.0, neck=0.30, lean=0.28, head=0.125, beak=(0.19, 0.055, "flat"), tail=(0.26, 0.13, 10), stand=0.17, span=1.20, deep=0.42, tip=0.8, under=C(0.86, 0.86, 0.84), more=_mallard, extras=("webbed",)),
    "mallard_hen": kind(size=0.31, back=C(0.42, 0.30, 0.19), breast=C(0.56, 0.42, 0.28), head_c=C(0.56, 0.44, 0.31), beak_c=C(0.72, 0.42, 0.18), leg_c=ORANGE, tilt=3, fat=1.0, neck=0.30, lean=0.28, head=0.125, beak=(0.19, 0.055, "flat"), tail=(0.26, 0.13, 10), stand=0.17, span=1.20, deep=0.42, tip=0.8, under=C(0.80, 0.78, 0.74), more=_hen_mallard, extras=("webbed",)),
    "goose": kind(size=0.52, back=C(0.38, 0.31, 0.245), breast=C(0.74, 0.67, 0.57), belly=C(0.68, 0.60, 0.50), head_c=BLACK, tail_c=BLACK, beak_c=BLACK, leg_c=BLACK, tilt=5, fat=1.06, neck=0.60, lean=0.20, head=0.092, beak=(0.12, 0.052, "flat"), tail=(0.24, 0.14, 5), stand=0.28, span=1.42, deep=0.46, tip=0.5, under=C(0.52, 0.46, 0.40), more=_goose, extras=("webbed",)),
    "loon": kind(size=0.52, back=C(0.06, 0.065, 0.075), breast=WHITE, head_c=C(0.04, 0.06, 0.06), beak_c=BLACK, leg_c=BLACK, tilt=0, fat=0.88, neck=0.26, lean=0.35, head=0.105, beak=(0.20, 0.045, 0.0), tail=(0.12, 0.10, 0), stand=0.10, span=1.1, deep=0.32, tip=0.8, under=WHITE, more=_loon, extras=("webbed",)),
    "gull": kind(size=0.30, back=C(0.64, 0.67, 0.71), breast=WHITE, head_c=WHITE, tail_c=WHITE, beak_c=C(0.90, 0.72, 0.20), leg_c=C(0.82, 0.60, 0.52), tilt=6, neck=0.22, head=0.125, beak=(0.18, 0.055, 0.3), tail=(0.36, 0.14, 0), stand=0.25, span=2.05, deep=0.42, tip=0.9, flight=C(0.66, 0.69, 0.73), under=C(0.90, 0.90, 0.90), more=_gull, extras=("webbed",)),
    "heron": kind(size=0.46, back=C(0.42, 0.48, 0.56), breast=C(0.56, 0.58, 0.62), belly=C(0.30, 0.32, 0.36), head_c=WHITE, beak_c=C(0.82, 0.62, 0.22), leg_c=C(0.36, 0.33, 0.26), tilt=24, fat=0.78, neck=1.00, lean=0.16, head=0.082, beak=(0.36, 0.045, 0.0), tail=(0.26, 0.12, 0), stand=1.12, span=1.95, deep=0.62, tip=0.1, flight=C(0.36, 0.41, 0.49), under=C(0.44, 0.48, 0.55), more=_heron, extras=("plume",)),
    "crane": kind(size=0.52, back=C(0.52, 0.51, 0.50), breast=C(0.60, 0.59, 0.57), head_c=C(0.66, 0.65, 0.63), beak_c=C(0.24, 0.23, 0.22), leg_c=BLACK, tilt=14, fat=0.86, neck=0.86, lean=0.14, head=0.078, beak=(0.25, 0.040, 0.0), tail=(0.30, 0.16, -25), stand=1.10, span=1.80, deep=0.52, tip=0.1, under=C(0.62, 0.61, 0.60), more=_crane),
    # To hunt.
    "turkey": kind(size=0.52, back=C(0.14, 0.10, 0.075), breast=C(0.13, 0.095, 0.07), wing=C(0.16, 0.12, 0.09), head_c=C(0.40, 0.50, 0.64), beak_c=C(0.80, 0.70, 0.52), leg_c=C(0.62, 0.36, 0.30), tilt=16, fat=1.16, neck=0.56, lean=0.24, head=0.072, beak=(0.075, 0.034, 0.3), tail=(0.62, 0.17, 0), stand=0.50, span=1.12, deep=0.56, tip=0.1, tail_c=C(0.24, 0.15, 0.09), more=_turkey, extras=("wattle", "beard")),
    "turkey_hen": kind(size=0.42, back=C(0.21, 0.15, 0.105), breast=C(0.25, 0.18, 0.13), head_c=C(0.46, 0.44, 0.46), beak_c=C(0.70, 0.60, 0.46), leg_c=C(0.55, 0.36, 0.30), tilt=16, fat=1.02, neck=0.54, lean=0.24, head=0.075, beak=(0.085, 0.036, 0.3), tail=(0.60, 0.15, 0), stand=0.48, span=1.12, deep=0.56, tip=0.1, tail_c=C(0.26, 0.17, 0.11), more=_turkey),
    "pheasant": kind(size=0.27, back=C(0.56, 0.28, 0.10), breast=C(0.60, 0.24, 0.08), head_c=C(0.05, 0.16, 0.12), beak_c=C(0.82, 0.78, 0.60), leg_c=GREY, tilt=12, fat=1.02, neck=0.32, lean=0.34, head=0.105, beak=(0.11, 0.045, 0.3), tail=(1.75, 0.085, 6), stand=0.34, span=1.05, deep=0.52, tip=0.2, tail_c=C(0.58, 0.42, 0.24), more=_pheasant),
    "grouse": kind(size=0.23, back=C(0.44, 0.30, 0.19), breast=C(0.62, 0.50, 0.36), beak_c=HORN, leg_c=C(0.55, 0.45, 0.36), tilt=14, fat=1.10, neck=0.22, lean=0.34, head=0.115, beak=(0.085, 0.045, 0.3), tail=(0.62, 0.20, 0), stand=0.26, span=1.0, deep=0.54, tip=0.2, more=_grouse, extras=("crest",)),
    # Overhead.
    "hawk": kind(size=0.31, back=C(0.32, 0.215, 0.14), breast=C(0.86, 0.80, 0.70), head_c=C(0.36, 0.24, 0.155), beak_c=C(0.12, 0.12, 0.13), leg_c=YELLOW, tilt=38, fat=1.02, neck=0.14, lean=0.7, head=0.155, beak=(0.12, 0.070, 1.0), tail=(0.62, 0.17, 0), stand=0.30, span=1.62, deep=0.72, tip=0.1, tail_c=C(0.66, 0.29, 0.13), flight=C(0.34, 0.24, 0.165), under=C(0.84, 0.78, 0.68), more=_hawk),
    "vulture": kind(size=0.42, back=C(0.115, 0.085, 0.070), breast=C(0.10, 0.075, 0.065), head_c=C(0.66, 0.13, 0.11), beak_c=C(0.86, 0.80, 0.70), leg_c=C(0.62, 0.45, 0.40), tilt=22, fat=0.98, neck=0.18, lean=0.8, head=0.085, beak=(0.10, 0.045, 1.0), tail=(0.62, 0.17, 0), stand=0.28, span=1.90, deep=0.66, tip=0.05, under=C(0.13, 0.10, 0.09), more=_vulture),
    "eagle": kind(size=0.48, back=C(0.18, 0.115, 0.075), breast=C(0.18, 0.115, 0.075), head_c=WHITE, tail_c=WHITE, beak_c=C(0.92, 0.72, 0.14), leg_c=C(0.90, 0.68, 0.16), tilt=36, fat=1.0, neck=0.18, lean=0.6, head=0.130, beak=(0.15, 0.080, 1.0), tail=(0.50, 0.19, 0), stand=0.28, span=2.00, deep=0.72, tip=0.05, under=C(0.17, 0.115, 0.08), more=_eagle),
    # On farms.
    "hen_red": kind(size=0.26, back=C(0.42, 0.16, 0.07), breast=C(0.50, 0.20, 0.085), head_c=C(0.54, 0.23, 0.09), tail_c=C(0.12, 0.07, 0.05), more=_buff, **HEN),
    "hen_white": kind(size=0.25, back=WHITE, breast=WHITE, head_c=WHITE, tail_c=WHITE * 0.95, more=None, **HEN),
    "hen_barred": kind(size=0.26, back=C(0.80, 0.80, 0.78), breast=C(0.82, 0.82, 0.80), head_c=C(0.84, 0.84, 0.82), tail_c=C(0.74, 0.74, 0.72), more=_barred, **HEN),
    "hen_buff": kind(size=0.265, back=C(0.76, 0.49, 0.19), breast=C(0.82, 0.56, 0.24), head_c=C(0.82, 0.54, 0.22), tail_c=C(0.56, 0.36, 0.15), more=_buff, **HEN),
    "hen_black": kind(size=0.26, back=C(0.055, 0.062, 0.065), breast=C(0.065, 0.062, 0.065), head_c=C(0.06, 0.055, 0.06), **HEN),
    "rooster": kind(size=0.30, back=C(0.46, 0.14, 0.05), wing=C(0.55, 0.17, 0.05), breast=C(0.065, 0.075, 0.070), head_c=C(0.82, 0.46, 0.11), tail_c=C(0.04, 0.13, 0.11), more=_rooster,
                    **{**HEN, "neck": 0.34, "lean": 0.22, "tilt": 16, "fat": 1.08, "stand": 0.44, "tail": (0.30, 0.10, 40), "extras": ("comb", "big", "sickles")}),
    "chick": kind(size=0.062, back=C(0.90, 0.74, 0.30), breast=C(0.95, 0.82, 0.40), head_c=C(0.93, 0.79, 0.36), beak_c=C(0.82, 0.52, 0.22), leg_c=C(0.84, 0.54, 0.26), tilt=10, fat=1.12, neck=0.12, lean=0.5, head=0.25, beak=(0.12, 0.055, 0.0), tail=(0.12, 0.07, 20), stand=0.26, span=0.45, deep=0.3, tip=0.2),
}

EYE = np.zeros(3)


def bird(name):
    global EYE
    d = BIRDS[name]
    fat, stand = d["fat"], d["stand"]
    a = np.radians(d["tilt"])
    ahead = np.array([0, np.sin(a), np.cos(a)])          # along the body
    up = np.array([0, np.cos(a), -np.sin(a)])
    r = 0.235 * fat                                       # how thick the body is
    mid = np.array([0, stand + r * 0.95 + 0.10 * np.sin(a), 0.0])
    # The body: rump, middle, breast. The feet stand under its middle.
    rump, breast = mid - ahead * 0.30, mid + ahead * 0.20
    base = mid + ahead * 0.30 + up * 0.07 * fat
    n_len, lean = d["neck"], d["lean"]
    top = base + np.array([0, np.cos(lean * 1.4), np.sin(lean * 1.4)]) * (n_len + 0.10)
    hr = d["head"]
    head = top + np.array([0, hr * 0.35, hr * 0.35])
    EYE = np.array([hr * 0.80, head[1] + hr * 0.12, head[2] + hr * 0.38])
    s = Skeleton()
    s.add("root", None, (0, 0, 0))
    s.add("body", "root", mid)
    s.add("neck1", "body", base)
    s.add("neck2", "neck1", (base + top) / 2)
    s.add("head", "neck2", top)
    s.add("tail", "body", rump - ahead * 0.10)
    s.both("fold", "body", breast + up * 0.05 + [r * 0.8, 0, 0])
    s.both("wing", "body", breast + up * r * 0.55 + [r * 0.62, 0, 0])
    span, deep = d["span"], d["deep"]
    sh = breast + up * r * 0.55 + np.array([r * 0.62, 0, 0])
    s.both("wing2", "wing", sh + [span * 0.36, 0, 0.0])
    s.both("wing3", "wing2", sh + [span * 0.66, 0, 0.0])
    s.both("leg", "body", (r * 0.48, stand + r * 0.42, 0.0))
    s.both("shin", "leg", (r * 0.48, stand * 0.52 + 0.01, 0.0 - stand * 0.10))
    s.both("foot", "shin", (r * 0.48, 0.02, 0.0))
    m = Model(s)
    paint = d["more"] or (lambda c, p, n, w: c)

    def body(p, n, part):
        c = mix(np.tile(d["breast"], (len(p), 1)), d["back"], smooth(n @ up, -0.15, 0.35))
        low = smooth(-(p - mid) @ ahead, -0.05, 0.12) * smooth(-(n @ up), -0.25, 0.2)
        c = mix(c, d["belly"], low)
        c = mix(c, d["head_c"], smooth((p - base) @ (top - base) / max((top - base) @ (top - base), 1e-9), 0.45, 0.8) * (part == 1))
        c = mix(c, d["breast"] * 0.5 + d["belly"] * 0.5, (part == 2).astype(float))
        return paint(c, p, n, "body")

    longneck = n_len > 0.4
    thick = hr * (0.72 if longneck else 0.92)
    kn = 0.10 if not longneck else 0.07
    m.melt([
        ([rump - ahead * 0.13 + up * 0.01, rump, breast], [r * 0.42, r * 0.80, r], ["body"], 0.94, 0.12),
        ([base - ahead * 0.10 - up * 0.04, base, (base + top) / 2, top], [r * 0.78, min(r * 0.62, max(thick * 1.45, r * 0.4)), thick * 1.02, thick], ["body", "neck1", "neck2"], 0.95, kn),
        ([(r * 0.48, stand + r * 0.45, 0.0), (r * 0.48, stand * 0.62 + 0.02, -stand * 0.06)], [r * 0.40, max(0.045 * fat, 0.03)], "leg", 1.0, 0.06),
    ], 330 if d["size"] < 0.2 else 430, body, 0.018)

    def face(p, n, part):
        return paint(np.tile(d["head_c"], (len(p), 1)), p, n, "head")
    m.melt([([head - [0, hr * 0.1, hr * 0.15], head + [0, 0, hr * 0.22]], [hr * 0.97, hr * 0.84], "head", 0.90, 0.05)], 110, face, max(hr * 0.13, 0.011))

    # The beak.
    length, th, hook = d["beak"]
    q = head + np.array([0, -hr * 0.10, hr * 0.84])
    if hook == "flat":
        grid = lambda w0, w1, y: np.array([[(-w0, q[1] + y, q[2]), (0, q[1] + y + th * 0.7, q[2]), (w0, q[1] + y, q[2])], [(-w1, q[1] + y - th * 0.5, q[2] + length * 0.7), (0, q[1] + y - th * 0.2, q[2] + length * 0.7), (w1, q[1] + y - th * 0.5, q[2] + length * 0.7)],
                                           [(-w1 * 0.6, q[1] + y - th * 0.7, q[2] + length), (0, q[1] + y - th * 0.55, q[2] + length), (w1 * 0.6, q[1] + y - th * 0.7, q[2] + length)]])
        m.plate(grid(th * 0.95, th * 0.95, 0.0)[:, ::-1], d["beak_c"], d["beak_c"] * 0.7, "head", thick=0.03)
    else:
        drop = th * 1.1 * hook
        m.tube([q - [0, 0, hr * 0.25], q + [0, -drop * 0.10, length * 0.45], q + [0, -drop * 0.45, length * 0.85], q + [0, -th * 0.25 - drop * 1.0, length]],
               [th, th * 0.72, th * (0.34 + 0.12 * min(hook, 1)), 0.003], 5, d["beak_c"], "head", cap=False)
    # Eyes.
    ec = C(0.02, 0.018, 0.016) if name not in ("hawk", "eagle", "gull", "heron", "loon", "crane", "rooster") else {"loon": C(0.6, 0.05, 0.03)}.get(name, C(0.80, 0.55, 0.12))
    er = hr * (0.17 if hr > 0.1 else 0.19)
    m.ball(EYE - [hr * 0.03, 0, 0], (er * 0.6, er, er), ec, "head", mirror=True, rings=3, around=5)
    if ec[0] > 0.3:
        m.ball(EYE + [er * 0.34, 0, er * 0.05], (er * 0.42, er * 0.62, er * 0.62), C(0.02, 0.02, 0.02), "head", mirror=True, rings=2, around=5)
    m.ball(EYE + [er * 0.52, er * 0.38, er * 0.30], er * 0.26, C(0.96, 0.96, 0.96), "head", mirror=True, rings=2, around=4)

    # Folded wings on the flanks, their tips over the tail.
    def flank(p, n, part):
        c = np.tile(d["wing"], (len(p), 1))
        c = mix(c, d["flight"], smooth(-(p - mid) @ ahead, 0.22, 0.34))
        return paint(c, p, n, "wing")
    if d["size"] > 0.0:
        w0 = breast + up * r * 0.22 + ahead * 0.02
        w1 = mid - ahead * 0.12 + up * r * 0.30
        w2 = rump - ahead * (0.16 + 0.14 * d["tip"]) + up * r * 0.42
        m.melt([([w0 + [r * 0.80, 0, 0], w1 + [r * 0.80, 0, 0], w2 + [r * 0.34, 0, 0]], [r * 0.52, r * 0.56, 0.030], "fold", 0.42, 0.05)], 110, flank, 0.016)

    # Open wings: an arm, and feathers in three stretches. The outermost feathers part like fingers on those that soar.
    stations = [0.0, 0.12, 0.24, 0.36, 0.48, 0.60, 0.70, 0.79, 0.87, 0.94, 1.0]
    tip = d["tip"]
    rows = []
    for q_, u in enumerate(stations):
        x = u * span
        lead = 0.10 * deep + 0.16 * deep * np.sin(np.pi * min(u / 0.95, 1.0)) - tip * 0.30 * max(u - 0.45, 0) ** 1.4 * span
        chord = deep * (0.92 + 0.10 * np.sin(np.pi * u) - (0.30 + 0.70 * tip) * smooth(u, 0.35 + 0.15 * (1 - tip), 1.0) * 0.95)
        chord = max(chord, 0.05)
        notch = 0.0
        if tip < 0.3 and u > 0.75:
            notch = 0.22 * deep * (q_ % 2)                # fingers
        scallop = 0.03 * (q_ % 2)
        y = 0.03 * np.sin(np.pi * u)
        rows.append([(x, y - 0.012, lead), (x, y + 0.045 * deep, lead - chord * 0.28), (x, y + 0.02 * deep, lead - chord * 0.62), (x, y - 0.015, lead - chord + notch + scallop)])
    g = np.array(rows) + sh

    def spread(v):
        x = (v[:, 0] - sh[0]) / span
        a_, b_ = smooth(x, 0.31, 0.41), smooth(x, 0.61, 0.71)
        return [("wing", 1 - a_), ("wing2", a_ * (1 - b_)), ("wing3", a_ * b_)]

    def above(v):
        q_ = v - sh
        c = mix(np.tile(d["wing"], (len(v), 1)), d["flight"], smooth(-q_[:, 2], 0.02 * deep, 0.25 * deep))
        return paint(c, q_, np.tile([0, 1.0, 0], (len(v), 1)), "open")

    def below(v):
        q_ = v - sh
        c = mix(np.tile(d["under"], (len(v), 1)), d["under"] * 0.86, smooth(-q_[:, 2], 0.1 * deep, 0.4 * deep))
        return paint(c, q_, np.tile([0, -1.0, 0], (len(v), 1)), "under")
    m.plate(g, above, below, spread, mirror=True, thick=0.012)

    # The tail.
    t_len, t_w, t_up = d["tail"]
    ta = a + np.radians(-t_up)
    back = -np.array([0, np.sin(ta), np.cos(ta)])
    tu = np.array([0, np.cos(ta), -np.sin(ta)])
    t0 = rump - ahead * 0.10 + up * 0.03
    rows = []
    for k, (u, w) in enumerate([(0.0, 0.8), (0.35, 0.9), (0.75, 1.05), (1.0, 0.95 if t_len < 1.2 else 0.15)]):
        roof = 0.35 if t_up > 20 else 0.12
        rows.append([t0 + back * t_len * u + np.array([x * t_w * w, 0, 0]) - tu * abs(x) * t_w * roof - back * abs(x) * 0.05 * (k == 3) for x in (-1, -0.5, 0, 0.5, 1)])
    # In the painters' space the tail points straight back: z from -0.4 on.
    def tailed(v):
        q_ = np.stack([v[:, 0], np.zeros(len(v)), -0.4 - (v - t0) @ back], 1)
        q_[:, 2] = -0.4 - (-q_[:, 2] - 0.4) * 0.6 / t_len
        return paint(np.tile(d["tail_c"], (len(v), 1)), q_, np.tile([0, 1.0, 0], (len(v), 1)), "tail")
    g = np.array(rows)
    m.plate(g, tailed, lambda v: tailed(v) * 0.85 + 0.06, "tail", thick=0.045)

    # Legs and toes.
    x = r * 0.48
    lw = 0.020 if stand < 0.8 else 0.022
    lw = max(lw, 0.028 if d["size"] < 0.12 else lw)
    m.tube([(x, stand * 0.66 + 0.02, -stand * 0.05), (x, stand * 0.50 + 0.01, -stand * 0.10)], [lw * 1.2, lw], 4, d["leg_c"], "leg", mirror=True, cap=False)
    m.tube([(x, stand * 0.52 + 0.01, -stand * 0.10), (x, 0.025, 0.0)], [lw, lw * 0.9], 4, d["leg_c"], "shin", mirror=True, cap=False)
    toe = 0.17 if stand > 0.2 else 0.15
    if d["size"] > 0.24 and stand < 0.7:
        toe = 0.15
    pts, tri = [], []
    if "webbed" in d["extras"]:
        pts = [(x, 0.030, -0.02), (x - toe * 0.55, 0.008, toe * 0.9), (x, 0.008, toe * 1.1), (x + toe * 0.55, 0.008, toe * 0.9)]
        tri = [[0, 1, 2], [0, 2, 3]]
    else:
        for deg, ln in ((-32, 0.9), (0, 1.1), (32, 0.9), (180, 0.6)):
            e = np.radians(deg)
            w = np.array([np.sin(e), 0, np.cos(e)])
            o = np.array([w[2], 0, -w[0]])
            k = len(pts)
            pts += [np.array([x, 0.028, 0]) - o * lw, np.array([x, 0.028, 0]) + o * lw, np.array([x, 0.006, 0]) + w * toe * ln]
            tri.append([k, k + 2, k + 1])
    pts = np.array(pts, float)
    for t in tri:
        if np.cross(pts[t[1]] - pts[t[0]], pts[t[2]] - pts[t[0]])[1] > 0:
            t[1], t[2] = t[2], t[1]
    m.add(pts, tri + [t[::-1] for t in tri], d["leg_c"], "foot", mirror=True)

    # Whatever else there is.
    ex = d["extras"]
    if "crest" in ex:
        c0 = head + [0, hr * 0.62, hr * 0.35]
        big = 1.0 if name != "grouse" else 0.55
        v = np.array([c0, head + [0, hr * (0.9 + 0.95 * big), -hr * (0.6 + 0.4 * big)], head + [0, hr * 0.35, -hr * 0.85], head + [hr * 0.40, hr * 0.62, -hr * 0.15], head + [-hr * 0.40, hr * 0.62, -hr * 0.15]])
        f = [[0, 3, 1], [3, 2, 1], [0, 1, 4], [4, 1, 2]]
        for t in f:
            nn = np.cross(v[t[1]] - v[t[0]], v[t[2]] - v[t[0]])
            if nn[0] * v[t].mean(0)[0] > 0:
                t[1], t[2] = t[2], t[1]
        m.add(v, f, d["head_c"], "head")
    if "comb" in ex:
        k = 1.7 if "big" in ex else 1.0
        z = np.linspace(-0.75, 0.80, 7)
        hi = [0.25, 0.75, 0.45, 0.95, 0.5, 0.85, 0.15]
        lowr = [head + [0, hr * (0.80 - 0.25 * abs(u) ** 2), hr * u] for u in z]
        topr = [head + [0, hr * (0.80 + h * 0.62 * k), hr * (u - 0.12 * k)] for u, h in zip(z, hi)]
        m.plate(np.array([lowr, topr]), COMB, COMB * 0.9, "head", thick=0.022)
        for sgn in (1,):
            w = head + np.array([hr * 0.30, -hr * 0.72, hr * 0.72])
            m.ball(w - [0, hr * 0.30 * k, 0], (hr * 0.13, hr * 0.42 * k, hr * 0.24), COMB, "head", mirror=True, rings=3, around=5)
        r2 = EYE - [hr * 0.02, 0, 0]
        m.ball(r2 - [er * 0.25, er * 0.1, 0], (er * 0.55, er * 1.65, er * 1.7), SKIN, "head", mirror=True, rings=2, around=6)
    if "sickles" in ex:
        # The long curved feathers of a rooster's tail.
        for k, (x0, ln, hgt, w) in enumerate([(0.02, 0.78, 0.42, 0.055), (0.05, 0.66, 0.30, 0.055), (0.03, 0.88, 0.30, 0.05), (0.07, 0.50, 0.12, 0.055)]):
            st = t0 + up * 0.05 + np.array([x0, 0, 0])
            rows = []
            for u in np.linspace(0, 1, 6):
                c_ = st + np.array([x0 * u * 1.4, hgt * 1.5 * np.sin(np.pi * min(u * 0.80 + 0.02, 1.0)) - 0.22 * u * u, -ln * u * 0.8])
                ww = w * (1 - 0.75 * u ** 3)
                rows.append([c_ + [0.012, -ww, -ww * 0.4], c_ + [0.026, 0, 0], c_ + [0.012, ww, ww * 0.4]])
            col = C(0.035, 0.12, 0.10) if k % 2 == 0 else C(0.05, 0.16, 0.10)
            m.plate(np.array(rows), col, col * 0.85, "tail", mirror=True, thick=0.008)
    if "wattle" in ex:
        m.ball(head + [0, -hr * 1.25, hr * 0.55], (hr * 0.35, hr * 0.95, hr * 0.45), SKIN, "head", rings=3, around=6)
        m.tube([head + [0, hr * 0.45, hr * 0.95], head + [hr * 0.12, 0, hr * 1.35], head + [hr * 0.22, -hr * 1.1, hr * 1.35]], [hr * 0.20, hr * 0.18, hr * 0.12], 4, SKIN, "head")
    if "beard" in ex:
        b0 = breast + ahead * r * 0.92 - up * 0.02
        m.tube([b0, b0 + [0, -0.12, 0.035], b0 + [0, -0.27, 0.02]], [0.020, 0.026, 0.006], 4, C(0.05, 0.045, 0.04), "body")
    if "plume" in ex:
        p0 = head + np.array([0, hr * 0.55, -hr * 0.55])
        for sgn in (1,):
            m.tube([p0 + [hr * 0.25, 0, 0], p0 + [hr * 0.25, -0.03, -0.14], p0 + [hr * 0.2, -0.11, -0.27]], [0.020, 0.014, 0.002], 3, C(0.07, 0.08, 0.11), "head", mirror=True, cap=False)
    m.scale = d["size"] / 0.80
    m.hits = [("head", head, head + [0, 0, hr * 0.2], hr * 1.05, "brain"), ("neck2", base, top, max(thick * 1.0, 0.05), "neck"),
              ("body", rump, breast, r * 1.02, "vitals")]
    m.stand, m.r, m.mid = stand, r, mid
    m.kind = d
    return m


# ------------------------------------------------------------------ how they move

def _wings(p, open_, up=0.0, bend=0.0, sweep=0.0, twist=0.0, bend2=None):
    """open_ 0: folded, 1: spread. up, bend: degrees each stretch goes up."""
    o = max(open_, 0.0)
    for side, m in (("L", 1), ("R", -1)):
        p.size["wing" + side] = max(o, 0.001)
        p.size["fold" + side] = max(1.0 - o * 1.6, 0.001)
        p.set("wing" + side, twist, -sweep * m, up * m)
        p.set("wing2" + side, 0, sweep * 0.5 * m, bend * m)
        p.set("wing3" + side, 0, -sweep * 0.9 * m, (bend if bend2 is None else bend2) * m)


def clips(m):
    b = m.bones
    d = m.kind
    tau = 2 * np.pi
    big = d["size"] > 0.2
    long_ = d["neck"] > 0.4
    out = {}
    base_tilt = d["tilt"]

    def ground():
        p = Pose(b)
        _wings(p, 0.0)
        return p

    def step(p, side, swing, lift):
        """A leg from the hip: swing in degrees, lift 0 to 1."""
        p.set("leg" + side, -swing * 0.9 - 24 * lift)
        p.set("shin" + side, 52 * lift)
        p.set("foot" + side, swing * 0.9 - 28 * lift + 22 * lift)

    n = 32
    # Standing, looking this way and that with quick turns.
    poses = []
    looks = [0, 0, 38, 38, -20, -20, -46, 10]
    for q in range(n):
        t = q / n
        p = ground()
        a, k = int(t * 8), smooth((t * 8) % 1.0, 0.0, 0.35)
        y = looks[a - 1] * (1 - k) + looks[a] * k
        p.set("neck2", 0, y * 0.4)
        p.set("head", 3 * np.sin(tau * 3 * t), y * 0.6, 6 * np.sin(tau * 2 * t))
        p.set("body", 1.2 * np.sin(tau * t))
        for side in "LR":
            p.set("leg" + side, -1.2 * np.sin(tau * t))
        p.set("tail", 5 * np.exp(-((t - 0.5) / 0.04) ** 2))
        poses.append(p)
    out["idle"] = (poses, 4.5 if big else 2.8, True)

    # Picking things from the ground.
    top = b.at("head")
    reach_ = 1.0
    poses = []
    down_body = 26 if not long_ else 12
    # How far the neck has to turn so that the beak meets the ground.
    def bowed(k, y=0.0):
        p = ground()
        tb = down_body * k
        p.set("body", tb)
        for side in "LR":
            p.set("leg" + side, -tb)
        p.set("neck1", nk[0] * k, y * 0.5)
        p.set("neck2", nk[1] * k, y * 0.5)
        p.set("head", nk[2] * k)
        return p
    best = None
    tipz = m.bones.at("head") + np.array([0, d["head"] * 0.2, d["head"] * 1.2 + d["beak"][0]])
    for a1 in range(20, 131, 6):
        for a2 in range(-20, 71, 10):
            nk = (a1, a2, -a1 * 0.25)
            g = bowed(1.0).matrices()[b.index("head")]
            e = g[:, :3] @ tipz + g[:, 3]
            miss = abs(e[1] - 0.01) + 0.0012 * abs(a2 - 18) + 0.0004 * a1 + (0.3 if e[2] < 0.12 else 0)
            if best is None or miss < best[0]:
                best = (miss, nk)
    nk = best[1]
    for q in range(n):
        t = q / n
        k = np.clip(smooth(t, 0.02, 0.12) - smooth(t, 0.60, 0.72) + 0.0, 0, 1)
        peck = 0.16 * np.abs(np.sin(np.pi * 5 * (t - 0.12) / 0.48)) * (0.12 < t < 0.60)
        p = bowed(k * (1 - peck), 14 * np.sin(tau * t))
        if k < 0.02:
            p.set("head", 0, 30 * np.sin(np.pi * (t - 0.72) / 0.28) if t > 0.72 else 0)
        poses.append(p)
    out["graze"] = (poses, 3.4 if big else 2.2, True)

    # Walking; the head stays behind and then catches up. The smallest ones hop.
    n = 20
    poses = []
    hops = d["size"] < 0.10 or m.kind is BIRDS["jay"]
    leg = b.at("legL")[1]
    if hops:
        stride = 1.1
        for q in range(n):
            t = q / n
            p = ground()
            air = np.maximum(np.sin(np.pi * smooth(t, 0.2, 0.9)), 0) * (t > 0.2)
            p.move["root"] = (0, 0.22 * air - 0.05 * np.exp(-((t - 0.12) / 0.08) ** 2), 0)
            p.set("body", 10 * np.sin(tau * t))
            for side in "LR":
                step(p, side, 26 * np.sin(tau * (t + 0.05)), 0.35 * air)
            poses.append(p)
        secs = 0.30
    else:
        swing = 24 if not long_ or d["stand"] < 0.8 else 20
        stride = 4 * leg * np.sin(np.radians(swing)) * 1.0
        for q in range(n):
            t = q / n
            p = ground()
            p.set("body", 2, 0, 3.0 * np.sin(tau * t))
            for side, at in (("L", 0.0), ("R", 0.5)):
                u = (t - at) % 1.0
                if u < 0.6:
                    step(p, side, swing * (1 - 2 * u / 0.6), 0)
                else:
                    k = (u - 0.6) / 0.4
                    step(p, side, swing * (2 * smooth(k) - 1), np.sin(np.pi * k))
            u = (t * 2) % 1.0
            jerk = (u / 0.65 if u < 0.65 else 1 - (u - 0.65) / 0.35) * 2 - 1             # back slowly, forward at once
            p.set("neck1", -jerk * 9)
            p.set("neck2", jerk * 3)
            p.set("head", jerk * 6)
            poses.append(p)
        secs = 0.75 if big else 0.42
    out["walk"] = (poses, secs, True, stride)

    # Running from somebody, wings half out (chickens, turkeys, pheasants).
    poses = []
    for q in range(n):
        t = q / n
        p = ground()
        p.set("body", 10, 0, 5 * np.sin(tau * t))
        flap = np.sin(tau * 3 * t)
        _wings(p, 0.55, 30 + 26 * flap, 10 * flap, sweep=30)
        p.size["foldL"] = p.size["foldR"] = 0.25
        for side, at in (("L", 0.0), ("R", 0.5)):
            u = (t - at) % 1.0
            if u < 0.42:
                step(p, side, 38 * (1 - 2 * u / 0.42) - 10, 0)
            else:
                k = (u - 0.42) / 0.58
                step(p, side, 38 * (2 * smooth(k) - 1) - 10, np.sin(np.pi * k) * 1.2)
        p.set("neck1", 26)
        p.set("neck2", -8)
        p.set("head", -20)
        p.move["root"] = (0, 0.05 * abs(np.sin(tau * t)), 0)
        poses.append(p)
    out["scurry"] = (poses, 0.30 if big else 0.2, True, 4 * leg * np.sin(np.radians(38)) * 1.3)

    # In the air. The body comes level, the legs go away (long ones trail behind), a goose stretches its neck, a heron folds it.
    def aloft(p):
        p.set("body", base_tilt - 4)
        for side in "LR":
            if d["stand"] > 0.8:
                p.set("leg" + side, 78)
                p.set("shin" + side, 12)
                p.set("foot" + side, 70)
            else:
                p.set("leg" + side, 62)
                p.set("shin" + side, 40)
                p.set("foot" + side, 30)
                p.size["shin" + side] = 0.55
        name = [k for k in BIRDS if BIRDS[k] is d][0]
        if name == "heron":
            p.set("neck1", 96)
            p.set("neck2", -128)
            p.set("head", 42)
        elif long_ or d["neck"] > 0.25:
            p.set("neck1", 52)
            p.set("neck2", 22)
            p.set("head", -66)
        else:
            p.set("neck1", 14)
            p.set("head", -14)
        t_up = d["tail"][2]
        p.set("tail", -t_up * 0.95 if t_up > 0 else -t_up)
        p.size["tail"] = (1.55, 1.0, 1.0)

    n = 20
    poses = []
    deep_ = 1.0 if big else 1.25
    for q in range(n):
        t = q / n
        p = Pose(b)
        aloft(p)
        # Down with spread feathers, up with the wrist bent.
        beat = np.cos(tau * t)
        late = np.cos(tau * t - 0.75)
        rise = np.maximum(np.sin(tau * t - np.pi), 0)              # on the way up
        _wings(p, 1.0, 34 * beat * deep_ + 6, 20 * late * deep_ - 14 * rise, sweep=10 + 22 * rise, twist=8 * np.sin(tau * t), bend2=22 * np.cos(tau * t - 1.3) * deep_ - 10 * rise)
        p.move["root"] = (0, -0.055 * beat, 0)
        poses.append(p)
    per = {"small": 0.11, "mid": 0.20, "large": 0.42}["small" if d["size"] < 0.14 else "mid" if d["size"] < 0.29 else "large"]
    if d["stand"] > 0.8 or d["size"] in (0.42, 0.48):
        per = 0.55
    if [k for k in BIRDS if BIRDS[k] is d][0] in ("mallard", "mallard_hen", "loon", "pheasant", "grouse", "turkey_hen", "turkey"):
        per *= 0.6
    out["fly"] = (poses, per, True)

    # Gliding: hardly moving. A vulture holds its wings up in a V.
    poses = []
    vee = {"vulture": 17, "hawk": 6, "eagle": 0, "gull": 9}.get([k for k in BIRDS if BIRDS[k] is d][0], 5)
    for q in range(n):
        t = q / n
        p = Pose(b)
        aloft(p)
        _wings(p, 1.0, vee + 2.5 * np.sin(tau * t), (-7 if vee == 9 else 2) + 1.5 * np.sin(tau * t - 0.6), sweep=4, bend2=4 + 3 * np.sin(tau * 2 * t))
        p.add("tail", 0, 0, 8 * np.sin(tau * t))
        p.add("head", 0, 16 * np.sin(tau * t))
        poses.append(p)
    out["glide"] = (poses, 3.0, True)

    # Calling: a rooster stretches up, others lean into it.
    poses = []
    n = 24
    for q in range(n):
        t = q / n
        p = ground()
        k = smooth(t, 0.05, 0.25) - smooth(t, 0.75, 0.95)
        shake = np.sin(tau * 12 * t) * k
        p.set("body", -22 * k)
        for side in "LR":
            p.set("leg" + side, 22 * k)
        p.set("neck1", -14 * k)
        p.set("neck2", 8 * k)
        p.set("head", 4 * k + 4 * shake)
        p.set("tail", 14 * k)
        poses.append(p)
    out["call"] = (poses, 1.9 if big else 1.2, True)

    # Dead: on the back, one wing half open.
    lie = Pose(b)
    lie.set("root", 0, 0, 168)
    lie.move["root"] = (0.10, m.mid[1] + m.r * 0.86, 0)
    _wings(lie, 0.0)
    lie.size["wingL"], lie.size["foldL"] = 0.75, 0.001
    lie.set("wingL", 0, 20, -8)
    lie.set("wing2L", 0, -12, 4)
    lie.set("wing3L", 0, 24, 2)
    flat = 90 - np.degrees(d["lean"] * 1.4)                 # the neck along the ground
    lie.set("neck1", flat - 4, 14, 0)
    lie.set("neck2", 2, 20, 0)
    lie.set("head", -26, 10, 20)
    for side in "LR":
        lie.set("leg" + side, 20)
        lie.set("shin" + side, 44)
        lie.set("foot" + side, 40)
    g = [Pose.mix(ground(), lie, smooth(q / 11, 0.0, 0.85)) for q in range(12)]
    out["die"] = (g, 0.45, False)
    return out
