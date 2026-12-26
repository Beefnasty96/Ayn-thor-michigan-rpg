"""Pictures for the furniture textures of the hospitals: screens, X-rays, signs, posters, and what is on the shelves.

Each one draws on a 512 px canvas (PIL). make_furniture_textures.py puts them on the second page of its sheet."""
import math
from pathlib import Path

import numpy as np
from PIL import ImageFont

N = 512
OVERPASS = str(Path(__file__).resolve().parent / "fonts" / "Overpass-Bold.ttf")
BLUE, DEEP, RED, WHITE, INK = (30, 98, 178), (16, 52, 104), (200, 30, 36), (250, 250, 248), (38, 44, 54)
TEAL, GREEN, YELLOW, PALE = (32, 138, 140), (40, 150, 80), (250, 200, 30), (232, 240, 244)
SKIN, MINT = (232, 186, 150), (176, 216, 206)


def font(px):
    return ImageFont.truetype(OVERPASS, px)


def text(d, x, y, s, px, fill, wide=490, anchor="mm", bold=0.03):
    """No wider than it may be."""
    px = min(px, int(px * wide / max(font(px).getlength(s), 1)))
    k = max(0, round(px * bold))
    d.text((x, y), s, font=font(px), fill=fill, anchor=anchor, stroke_width=k, stroke_fill=fill)


def lines(d, x, y, rows, px, fill, step=1.35, wide=460, anchor="lm"):
    for k, s in enumerate(rows):
        text(d, x, y + k * px * step, s, px, fill, wide, anchor, 0.0)


def beat(x):
    """One heartbeat of an ECG, x from 0 to 1."""
    g = lambda c, w, h: h * math.exp(-((x - c) / w) ** 2)  # noqa: E731
    return g(0.22, 0.045, 0.14) - g(0.37, 0.014, 0.12) + g(0.40, 0.016, 1.0) - g(0.435, 0.016, 0.26) + g(0.62, 0.065, 0.24)


def trace(d, y, h, col, f, beats=4, w=4, x0=14, x1=380):
    d.line([(x, y - h * f(((x - x0) / (x1 - x0) * beats) % 1.0)) for x in range(x0, x1, 2)], fill=col, width=w, joint="curve")


def cross(d, x, y, r, col):
    d.rectangle([x - r, y - r * 0.32, x + r, y + r * 0.32], fill=col)
    d.rectangle([x - r * 0.32, y - r, x + r * 0.32, y + r], fill=col)


# ------------------------------------------------------------------ screens

def vitals(d, rng):
    d.rectangle([0, 0, N, N], fill=(6, 9, 14))
    green, cyan, yellow, red = (70, 240, 110), (70, 210, 240), (245, 220, 70), (240, 80, 80)
    trace(d, 118, 84, green, beat)
    trace(d, 232, 58, red, lambda x: max(0.0, math.sin(x * math.pi)) ** 1.6 * (1.0 - 0.35 * x) + 0.12 * math.exp(-((x - 0.62) / 0.06) ** 2))
    trace(d, 336, 54, cyan, lambda x: math.sin(min(x * 1.5, 1.0) * math.pi) ** 1.4)
    trace(d, 440, 46, yellow, lambda x: min(1.0, max(0.0, (0.5 - abs(x - 0.45)) * 6)), 2)
    for y, s, u, c in ((80, "72", "HR", green), (200, "118/76", "ABP", red), (310, "98", "SpO2", cyan), (420, "16", "RESP", yellow)):
        text(d, 500, y, s, 78, c, 126, "rm")
        text(d, 500, y - 48, u, 20, c, 100, "rm", 0)
    d.rectangle([0, 482, N, N], fill=(24, 32, 44))
    text(d, 12, 498, "BED 7    ADULT    14:22", 20, (190, 200, 210), 480, "lm", 0)


def ecg(d, rng):
    d.rectangle([0, 0, N, N], fill=(252, 226, 222))
    for k in range(0, N, 13):
        d.line([(k, 0), (k, N)], fill=(240, 176, 170) if k % 65 else (222, 120, 116), width=1 if k % 65 else 2)
        d.line([(0, k), (N, k)], fill=(240, 176, 170) if k % 65 else (222, 120, 116), width=1 if k % 65 else 2)
    for r in range(4):
        s = (0.8, 1.0, -0.6, 0.9)[r]
        trace(d, 110 + r * 116, 80, (28, 28, 40), lambda x, s=s: beat(x) * s, 6, 3, 6, 506)


def ultrasound(d, rng):
    d.rectangle([0, 0, N, N], fill=(4, 4, 6))
    for _ in range(9000):
        a, r = rng.uniform(-0.62, 0.62), rng.uniform(90, 450)
        x, y = 240 + math.sin(a) * r, -20 + math.cos(a) * r
        inside = ((x - 236) / 120) ** 2 + ((y - 262) / 84) ** 2 < 1
        g = int(np.clip(rng.normal(20 if inside else 96, 26), 0, 200))
        d.ellipse([x - 3, y - 1, x + 3, y + 1], fill=(g, g, g))
    for box, g in (([166, 214, 238, 286], 168), ([222, 246, 316, 316], 142), ([296, 280, 336, 300], 130)):
        d.ellipse(box, fill=(g, g, g), outline=(214, 214, 210), width=4)
    d.arc([176, 226, 226, 272], 40, 200, fill=(60, 60, 60), width=4)
    text(d, 500, 26, "OB 20w3d", 24, (240, 210, 90), 160, "rm", 0)
    lines(d, 400, 380, ["GA 20w3d", "BPD 4.7cm", "FL 3.3cm", "HR 148"], 20, (150, 220, 150), wide=108)


def scanner(d, rng):
    """The screens of a CT scanner: slices of a head."""
    d.rectangle([0, 0, N, N], fill=(10, 12, 18))
    for q in range(9):
        x, y = 90 + q % 3 * 166, 88 + q // 3 * 158
        k = 1.0 - abs(q - 4) * 0.07
        d.ellipse([x - 58 * k, y - 70 * k, x + 58 * k, y + 70 * k], fill=(232, 232, 226))
        d.ellipse([x - 50 * k, y - 62 * k, x + 50 * k, y + 62 * k], fill=(112, 112, 114))
        d.line([(x, y - 58 * k), (x, y + 58 * k)], fill=(70, 70, 74), width=3)
        for s in (-1, 1):
            d.ellipse([x + s * 16 - 8, y - 26 * k, x + s * 16 + 8, y + 12 * k], fill=(40, 40, 46))
            for g in range(5):
                a = -1.0 + g * 0.5
                d.arc([x + s * 34 - 14, y + a * 42 - 12, x + s * 34 + 14, y + a * 42 + 12], 0, 300, fill=(142, 142, 144), width=3)
        text(d, x - 70, y - 70, str(q + 11), 14, (120, 200, 240), 40, "lm", 0)
    d.rectangle([0, 484, N, N], fill=(28, 40, 60))
    text(d, 12, 498, "HEAD WO CONTRAST   120 kV  280 mA  5.0 mm", 17, (190, 205, 225), 490, "lm", 0)


def chart(d, rng):
    """A computer with somebody's record."""
    d.rectangle([0, 0, N, N], fill=(236, 240, 244))
    d.rectangle([0, 0, N, 54], fill=DEEP)
    text(d, 14, 28, "PATIENT RECORD", 26, WHITE, 300, "lm")
    d.rectangle([0, 54, 120, N], fill=(206, 216, 226))
    for k in range(9):
        d.rounded_rectangle([8, 68 + k * 46, 112, 102 + k * 46], 6, fill=(BLUE if k == 2 else (226, 233, 240)))
        d.rectangle([18, 82 + k * 46, 60 + int(rng.integers(0, 40)), 88 + k * 46], fill=(WHITE if k == 2 else (120, 134, 150)))
    for k in range(5):
        d.rectangle([134, 70 + k * 30, 220 + int(rng.integers(0, 90)), 80 + k * 30], fill=(70, 84, 100))
    d.rectangle([340, 66, 498, 214], fill=WHITE, outline=(180, 190, 200), width=2)
    d.line([(350 + k * 14, 170 - 60 * float(rng.random())) for k in range(11)], fill=RED, width=4)
    for r in range(9):
        y = 236 + r * 28
        d.rectangle([134, y, 498, y + 26], fill=(WHITE if r % 2 else (222, 230, 238)))
        for c in range(4):
            d.rectangle([142 + c * 92, y + 9, 170 + c * 92 + int(rng.integers(0, 46)), y + 16], fill=(RED if (r, c) == (3, 2) else (90, 104, 120)))


def pump(d, rng):
    d.rectangle([0, 0, N, N], fill=(206, 212, 218))
    d.rounded_rectangle([40, 40, 472, 230], 14, fill=(14, 40, 34))
    text(d, 256, 94, "125.0", 100, (120, 250, 170), 380)
    text(d, 256, 186, "mL/hr   NaCl 0.9%", 38, (120, 250, 170), 400, "mm", 0)
    for k in range(12):
        x, y = 80 + k % 4 * 92, 262 + k // 4 * 78
        d.rounded_rectangle([x, y, x + 76, y + 62], 10, fill=((60, 160, 90) if k == 3 else (200, 60, 50) if k == 7 else (244, 246, 248)), outline=(140, 148, 156), width=3)
        text(d, x + 38, y + 32, "1234567890.C"[k] if k not in (3, 7) else ("GO" if k == 3 else "X"), 34, (WHITE if k in (3, 7) else INK), 60)


# ------------------------------------------------------------------ X-rays

def bone(d, a, b, w, col=(226, 232, 236)):
    d.line([a, b], fill=col, width=int(w))
    for p in (a, b):
        for s in (-1, 1):
            ux, uy = (b[0] - a[0]), (b[1] - a[1])
            n = math.hypot(ux, uy) or 1
            x, y = p[0] - uy / n * w * 0.42 * s, p[1] + ux / n * w * 0.42 * s
            d.ellipse([x - w * 0.5, y - w * 0.5, x + w * 0.5, y + w * 0.5], fill=col)


def xray_chest(d, rng):
    d.rectangle([0, 0, N, N], fill=(16, 22, 30))
    d.rounded_rectangle([60, 40, 452, 540], 90, fill=(66, 78, 90))
    for s in (-1, 1):
        d.ellipse([256 + s * 92 - 78, 96, 256 + s * 92 + 78, 420], fill=(24, 32, 42))
    d.ellipse([206, 246, 356, 424], fill=(150, 162, 172))
    for k in range(10):
        y = 92 + k * 34
        for s in (-1, 1):
            d.arc([256 + s * 90 - 104, y, 256 + s * 90 + 104, y + 90], 190 if s < 0 else 230, 310 if s < 0 else 350, fill=(168, 182, 192), width=9)
    for k in range(15):
        d.rounded_rectangle([240, 20 + k * 33, 272, 46 + k * 33], 6, fill=(204, 214, 220))
    for s in (-1, 1):
        d.line([(256 + s * 20, 92), (256 + s * 190, 60)], fill=(214, 222, 228), width=15)
    text(d, 470, 40, "L", 40, WHITE, 60)


def xray_hand(d, rng):
    d.rectangle([0, 0, N, N], fill=(14, 20, 28))
    tips = [(96, 250), (180, 60), (262, 34), (342, 66), (420, 150)]
    roots = [(200, 392), (222, 330), (262, 322), (302, 330), (338, 350)]
    for (a, b), (x, y) in zip(tips, roots):
        d.line([(a, b), (x, y)], fill=(52, 64, 76), width=62)
    d.polygon([(170, 330), (356, 330), (350, 512), (190, 512)], fill=(52, 64, 76))
    for (a, b), (x, y) in zip(tips, roots):
        cuts = (0.0, 0.24, 0.52, 1.0)
        for q in range(3):
            p = [(a + (x - a) * (t + g), b + (y - b) * (t + g)) for t, g in ((cuts[q], 0.02), (cuts[q + 1], -0.02))]
            bone(d, *p, 13 + q * 3)
        bone(d, (x, y + 8), (x * 0.55 + 266 * 0.45, 420), 17)
    for _ in range(8):
        x, y = 224 + _ % 4 * 28, 430 + _ // 4 * 24
        d.ellipse([x - 14, y - 12, x + 14, y + 12], fill=(206, 214, 220))
    bone(d, (238, 480), (232, 512), 34)
    bone(d, (296, 480), (300, 512), 26)


# ------------------------------------------------------------------ signs and posters

def big_h(d, rng):
    d.rectangle([0, 0, N, N], fill=(20, 84, 168))
    d.rounded_rectangle([12, 12, 500, 500], 40, outline=WHITE, width=12)
    for x in (132, 312):
        d.rectangle([x, 96, x + 70, 416], fill=WHITE)
    d.rectangle([132, 222, 380, 290], fill=WHITE)


def star_of_life(d, rng):
    d.rectangle([0, 0, N, N], fill=WHITE)
    for k in range(3):
        a = math.radians(k * 60)
        ux, uy, vx, vy = math.sin(a), math.cos(a), math.cos(a), -math.sin(a)
        d.polygon([(256 + ux * i * 232 + vx * j * 58, 256 + uy * i * 232 + vy * j * 58) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=(24, 74, 160))
    d.rectangle([248, 70, 264, 446], fill=WHITE)
    d.line([(256 + 46 * math.sin(k / 9.0), 110 + k * 5) for k in range(62)], fill=WHITE, width=15, joint="curve")


def wash(d, rng):
    d.rectangle([0, 0, N, N], fill=(226, 242, 250))
    d.rectangle([0, 0, N, 104], fill=TEAL)
    text(d, 256, 54, "WASH YOUR HANDS", 56, WHITE)
    for s in (-1, 1):
        x = 256 + s * 66
        d.rounded_rectangle([x - 50, 236, x + 50, 356], 36, fill=SKIN, outline=(170, 110, 80), width=5)
        for q in range(4):
            fx = x - 40 + q * 27
            d.rounded_rectangle([fx - 12, 176 + abs(q - 1.5) * 9, fx + 12, 280], 12, fill=SKIN, outline=(170, 110, 80), width=4)
    for _ in range(26):
        x, y, r = rng.uniform(120, 392), rng.uniform(170, 372), rng.uniform(8, 24)
        d.ellipse([x - r, y - r, x + r, y + r], fill=WHITE, outline=(120, 190, 220), width=3)
    text(d, 256, 422, "20 SECONDS", 50, DEEP)
    text(d, 256, 474, "Before and after every patient", 25, INK, 460, "mm", 0)


def heart_poster(d, rng):
    d.rectangle([0, 0, N, N], fill=(248, 244, 232))
    text(d, 256, 40, "THE HUMAN HEART", 42, INK)
    d.polygon([(256, 456), (120, 300), (116, 190), (180, 140), (256, 180), (330, 136), (396, 190), (388, 304)], fill=(196, 62, 60))
    d.ellipse([112, 140, 270, 320], fill=(196, 62, 60))
    d.ellipse([242, 140, 400, 330], fill=(176, 48, 50))
    d.rounded_rectangle([232, 80, 288, 210], 26, fill=(210, 80, 74), outline=(120, 24, 28), width=5)
    d.rounded_rectangle([172, 86, 214, 200], 18, fill=(74, 96, 176), outline=(36, 48, 110), width=5)
    d.line([(214, 200), (330, 124), (396, 108)], fill=(74, 96, 176), width=26)
    for a, b in (((256, 200), (210, 380)), ((260, 200), (320, 372)), ((290, 220), (372, 300)), ((230, 240), (150, 300))):
        d.line([a, ((a[0] + b[0]) / 2 + 14, (a[1] + b[1]) / 2), b], fill=(240, 176, 90), width=6)
    for y, s, p in ((140, "Aorta", (290, 120)), (232, "Left atrium", (372, 210)), (360, "Left ventricle", (330, 340))):
        d.line([p, (420, y)], fill=INK, width=2)
        text(d, 424, y, s, 17, INK, 86, "lm", 0)
    for y, s, p in ((120, "Vena cava", (176, 130)), (240, "Right atrium", (140, 230)), (390, "Right ventricle", (200, 350))):
        d.line([p, (92, y)], fill=INK, width=2)
        text(d, 4, y, s, 17, INK, 88, "lm", 0)


def skeleton(d, rng):
    d.rectangle([0, 0, N, N], fill=(40, 70, 96))
    b = (240, 238, 224)
    text(d, 90, 44, "SKELETAL", 34, WHITE, 170)
    text(d, 90, 84, "SYSTEM", 34, WHITE, 170)
    d.ellipse([222, 18, 290, 92], fill=b)
    d.rectangle([238, 78, 274, 104], fill=b)
    for s in (-1, 1):
        d.ellipse([256 + s * 15 - 9, 50, 256 + s * 15 + 9, 68], fill=(40, 70, 96))
    for k in range(13):
        d.rectangle([249, 106 + k * 13, 263, 116 + k * 13], fill=b)
    for k in range(7):
        d.arc([204 + k * 1.5, 122 + k * 13, 308 - k * 1.5, 158 + k * 13], 160, 380, fill=b, width=5)
    d.polygon([(206, 262), (306, 262), (286, 304), (226, 304)], fill=b)
    for s in (-1, 1):
        bone(d, (256, 118), (256 + s * 62, 116), 7, b)
        bone(d, (256 + s * 64, 124), (256 + s * 80, 210), 11, b)
        bone(d, (256 + s * 82, 220), (256 + s * 94, 296), 9, b)
        bone(d, (256 + s * 30, 300), (256 + s * 40, 392), 14, b)
        bone(d, (256 + s * 40, 404), (256 + s * 42, 486), 11, b)
        d.ellipse([256 + s * 44 - 12, 484, 256 + s * 52 + 16, 502], fill=b)
        for q in range(4):
            d.line([(256 + s * 95, 300), (256 + s * (88 + q * 7), 336)], fill=b, width=3)


def eye_chart(d, rng):
    d.rectangle([0, 0, N, N], fill=(252, 252, 250))
    y = 70
    for k, s in enumerate(("E", "F P", "T O Z", "L P E D", "P E C F D", "E D F C Z P", "F E L O P Z D")):
        px = [116, 84, 62, 46, 36, 28, 22][k]
        text(d, 256, y, s, px, (16, 16, 18), 420)
        text(d, 490, y, str(k + 1), 16, (90, 90, 96), 30, "mm", 0)
        y += px * 0.62 + [86, 62, 48, 38, 30, 26, 22][k] * 0.62 + 8
    d.rectangle([60, 400, 452, 407], fill=GREEN)
    d.rectangle([60, 460, 452, 467], fill=RED)


def care_board(d, rng):
    """The whiteboard across from a bed."""
    d.rectangle([0, 0, N, N], fill=(250, 251, 252))
    d.rectangle([0, 0, N, 66], fill=BLUE)
    text(d, 256, 34, "MY CARE TODAY", 42, WHITE)
    ink = [(36, 60, 160), (180, 40, 50), (30, 120, 70)]
    for k, (a, b) in enumerate((("Room", "214"), ("Nurse", "Tasha"), ("Doctor", "Dr. Patel"), ("Diet", "Regular"), ("Goal", "walk 2x"), ("Going home", "soon!"))):
        y = 100 + k * 52
        text(d, 18, y, a + ":", 24, INK, 150, "lm", 0)
        text(d, 178, y, b, 32, ink[k % 3], 300, "lm", 0)
        d.line([(170, y + 20), (490, y + 20)], fill=(190, 198, 206), width=2)
    text(d, 256, 418, "Pain", 22, INK, 100, "mm", 0)
    for q in range(6):
        x = 56 + q * 80
        d.ellipse([x - 26, 440, x + 26, 492], fill=[(110, 200, 110), (170, 214, 90), (236, 220, 80), (246, 180, 70), (240, 130, 60), (224, 70, 60)][q], outline=INK, width=3)
        for s in (-1, 1):
            d.ellipse([x + s * 9 - 3, 456, x + s * 9 + 3, 462], fill=INK)
        d.arc([x - 13, 464 + max(0, q - 2) * 3, x + 13, 484], *((20, 160) if q < 3 else (200, 340)), fill=INK, width=3)


def danger(d, rng):
    """Four warning signs."""
    for q, (col, ink, head, foot) in enumerate((((250, 206, 30), (20, 20, 20), "BIOHAZARD", ""), ((250, 206, 30), (130, 20, 110), "CAUTION", "X-RAY"), (WHITE, RED, "DANGER", "STRONG MAGNET"), (WHITE, (24, 110, 60), "OXYGEN", "NO SMOKING"))):
        x, y = q % 2 * 256, q // 2 * 256
        c = (x + 128, y + 122)
        d.rectangle([x, y, x + 256, y + 256], fill=col)
        d.rectangle([x + 5, y + 5, x + 250, y + 250], outline=ink, width=5)
        if q == 0:
            for k in range(3):
                a = math.radians(k * 120 - 90)
                p = (c[0] + 28 * math.cos(a), c[1] + 28 * math.sin(a))
                d.ellipse([p[0] - 36, p[1] - 36, p[0] + 36, p[1] + 36], outline=ink, width=13)
                o = (c[0] + 60 * math.cos(a), c[1] + 60 * math.sin(a))
                d.ellipse([o[0] - 15, o[1] - 15, o[0] + 15, o[1] + 15], fill=col)
            d.ellipse([c[0] - 9, c[1] - 9, c[0] + 9, c[1] + 9], fill=col)
        elif q == 1:
            for k in range(3):
                d.pieslice([c[0] - 58, c[1] - 58, c[0] + 58, c[1] + 58], k * 120 + 60 - 30 + 60, k * 120 + 60 + 30 + 60, fill=ink)
            d.ellipse([c[0] - 20, c[1] - 20, c[0] + 20, c[1] + 20], fill=col)
            d.ellipse([c[0] - 11, c[1] - 11, c[0] + 11, c[1] + 11], fill=ink)
        elif q == 2:
            d.arc([c[0] - 46, c[1] - 52, c[0] + 46, c[1] + 40], 180, 360, fill=ink, width=30)
            for s in (-1, 1):
                d.rectangle([c[0] + s * 31 - 15, c[1] - 6, c[0] + s * 31 + 15, c[1] + 34], fill=ink)
                d.rectangle([c[0] + s * 31 - 15, c[1] + 34, c[0] + s * 31 + 15, c[1] + 52], fill=(120, 126, 132))
        else:
            d.ellipse([c[0] - 56, c[1] - 56, c[0] + 56, c[1] + 56], outline=RED, width=12)
            d.rectangle([c[0] - 36, c[1] - 7, c[0] + 26, c[1] + 7], fill=(120, 120, 120))
            d.rectangle([c[0] + 26, c[1] - 7, c[0] + 38, c[1] + 7], fill=(230, 120, 40))
            d.line([(c[0] - 40, c[1] - 40), (c[0] + 40, c[1] + 40)], fill=RED, width=12)
        text(d, x + 128, y + 32, head, 32, ink, 226)
        if foot:
            text(d, x + 128, y + 222, foot, 28, ink, 226)


def way(d, rng):
    """Where everything is."""
    d.rectangle([0, 0, N, N], fill=(238, 242, 246))
    d.rectangle([0, 0, N, 84], fill=DEEP)
    cross(d, 48, 42, 26, WHITE)
    text(d, 90, 44, "DIRECTORY", 50, WHITE, 390, "lm")
    for k, (s, c) in enumerate((("Emergency", RED), ("Admitting", BLUE), ("Imaging", TEAL), ("Laboratory", GREEN), ("Surgery", (120, 70, 150)), ("Cafeteria", (220, 130, 30)), ("Chapel", (110, 110, 120)), ("Patient Rooms", BLUE))):
        y = 116 + k * 50
        d.rectangle([14, y - 19, 54, y + 19], fill=c)
        a = (0, 90, 0, 180, 90, 0, 180, 90)[k]
        p = [(-12, -5), (2, -5), (2, -12), (15, 0), (2, 12), (2, 5), (-12, 5)]
        r = math.radians(-a)
        d.polygon([(34 + u * math.cos(r) - v * math.sin(r), y + u * math.sin(r) + v * math.cos(r)) for u, v in p], fill=WHITE)
        text(d, 72, y + 1, s, 32, INK, 330, "lm", 0.01)
        text(d, 496, y + 1, str((1, 1, 1, 2, 2, 1, 1, 3)[k]), 32, (100, 110, 124), 80, "rm", 0)


def evacuate(d, rng):
    d.rectangle([0, 0, N, N], fill=WHITE)
    d.rectangle([0, 0, N, 58], fill=RED)
    text(d, 256, 30, "EVACUATION PLAN", 38, WHITE)
    d.rectangle([30, 84, 482, 420], outline=INK, width=5)
    for k in range(6):
        for y in (84, 292):
            d.rectangle([30 + k * 75, y, 105 + k * 75, y + 128], outline=INK, width=3)
    d.line([(56, 252), (456, 252)], fill=GREEN, width=10)
    d.polygon([(456, 232), (482, 252), (456, 272)], fill=GREEN)
    d.ellipse([196, 238, 222, 264], fill=RED)
    text(d, 256, 446, "You are here", 24, RED, 300, "mm", 0)
    text(d, 256, 484, "Do not use elevators in a fire", 22, INK, 470, "mm", 0)


def thanks(d, rng):
    d.rectangle([0, 0, N, N], fill=(74, 140, 196))
    for k in range(5):
        d.ellipse([-80 + k * 130, 390 + k % 2 * 20, 120 + k * 130, 590], fill=(96, 176, 110))
    d.ellipse([394, 26, 480, 112], fill=(255, 214, 80))
    text(d, 256, 150, "HEROES", 104, WHITE)
    text(d, 256, 236, "WORK HERE", 72, WHITE)
    for s in (-1, 0, 1):
        x, y, r = 256 + s * 110, 330 - abs(s) * -14, 30
        for e in (-1, 1):
            d.ellipse([x + e * r * 0.5 - r * 0.55, y - r * 0.9, x + e * r * 0.5 + r * 0.55, y + r * 0.2], fill=(226, 50, 60))
        d.polygon([(x - r * 0.98, y - r * 0.12), (x + r * 0.98, y - r * 0.12), (x, y + r)], fill=(226, 50, 60))


def animals(d, rng):
    """On the walls where the children are: Michigan's animals."""
    d.rectangle([0, 0, N, N], fill=(172, 220, 240))
    d.rectangle([0, 330, N, N], fill=(134, 196, 104))
    d.ellipse([20, 20, 100, 100], fill=(255, 220, 90))
    for x in (380, 450):
        d.rectangle([x - 8, 250, x + 8, 346], fill=(120, 84, 56))
        for k in range(3):
            d.polygon([(x - 50 + k * 8, 284 - k * 52), (x + 50 - k * 8, 284 - k * 52), (x, 200 - k * 52)], fill=(54, 128, 80))
    b = (124, 84, 54)                                                     # a bear
    d.ellipse([60, 250, 230, 430], fill=b)
    d.ellipse([86, 160, 206, 280], fill=b)
    for s in (-1, 1):
        d.ellipse([146 + s * 48 - 22, 150, 146 + s * 48 + 22, 194], fill=b)
        d.ellipse([146 + s * 24 - 7, 204, 146 + s * 24 + 7, 218], fill=(30, 24, 20))
        d.ellipse([146 + s * 52 - 28, 400, 146 + s * 52 + 28, 450], fill=(104, 70, 44))
    d.ellipse([116, 222, 176, 268], fill=(214, 176, 136))
    d.ellipse([134, 226, 158, 244], fill=(30, 24, 20))
    d.ellipse([96, 300, 196, 410], fill=(196, 152, 112))
    d.ellipse([270, 380, 372, 442], fill=(92, 120, 72))                   # a turtle
    for k in range(3):
        d.ellipse([288 + k * 24, 390, 308 + k * 24, 412], fill=(140, 170, 96))
    d.ellipse([360, 396, 398, 428], fill=(150, 180, 110))
    r = (226, 110, 50)                                                    # a robin
    d.ellipse([276, 90, 340, 140], fill=(96, 84, 80))
    d.ellipse([284, 104, 330, 142], fill=r)
    d.polygon([(340, 108), (360, 114), (338, 120)], fill=(240, 190, 60))


def glass_window(d, rng):
    """Stained glass."""
    d.rectangle([0, 0, N, N], fill=(26, 26, 30))
    cols = [(40, 90, 190), (60, 140, 210), (120, 60, 150), (30, 130, 120), (200, 60, 60), (230, 160, 50)]
    for k in range(24):
        a, b = 2 * math.pi * k / 24, 2 * math.pi * (k + 0.9) / 24
        for q, (r0, r1) in enumerate(((60, 150), (158, 250), (258, 380))):
            d.polygon([(256 + r0 * math.cos(a), 200 + r0 * math.sin(a)), (256 + r1 * math.cos(a), 200 + r1 * math.sin(a)), (256 + r1 * math.cos(b), 200 + r1 * math.sin(b)), (256 + r0 * math.cos(b), 200 + r0 * math.sin(b))], fill=cols[(k * (q + 1) + q * 2) % 6])
    d.ellipse([204, 148, 308, 252], fill=(250, 220, 120))
    d.polygon([(256, 160), (226, 214), (256, 240), (286, 214)], fill=WHITE)
    for k in range(7):
        x = k * 76
        d.polygon([(x + 5, 392), (x + 70, 392), (x + 70, 506), (x + 5, 506)], fill=cols[(k * 2 + 1) % 6])


# ------------------------------------------------------------------ on the shelves

def pills(d, rng):
    d.rectangle([0, 0, N, N], fill=(226, 230, 234))
    for r in range(4):
        y = r * 128
        x = 6
        while x < 500:
            w = int(rng.integers(34, 62))
            h = int(rng.integers(74, 108))
            kind = rng.random()
            if kind < 0.45:
                d.rounded_rectangle([x, y + 120 - h + 16, x + w, y + 120], 6, fill=(226, 130, 40))
                d.rectangle([x - 1, y + 120 - h, x + w + 1, y + 120 - h + 18], fill=WHITE)
            elif kind < 0.75:
                d.rounded_rectangle([x, y + 120 - h + 12, x + w, y + 120], 8, fill=WHITE)
                d.rectangle([x + 4, y + 120 - h, x + w - 4, y + 120 - h + 14], fill=(60, 110, 180))
            else:
                d.rectangle([x, y + 120 - h, x + w, y + 120], fill=[(80, 160, 190), (210, 90, 90), (110, 170, 110), (150, 120, 180)][int(rng.integers(0, 4))])
            d.rectangle([x + 3, y + 70, x + w - 3, y + 104], fill=(250, 250, 246))
            for q in range(3):
                d.line([(x + 6, y + 78 + q * 9), (x + w - 8 - int(rng.integers(0, 12)), y + 78 + q * 9)], fill=(80, 84, 96), width=3)
            x += w + int(rng.integers(3, 9))
        d.rectangle([0, y + 120, N, y + 127], fill=(150, 156, 162))


def supplies(d, rng):
    d.rectangle([0, 0, N, N], fill=(214, 220, 226))
    names = [("GLOVES", (70, 120, 200)), ("GAUZE", (240, 244, 246)), ("SALINE", (120, 190, 220)), ("MASKS", (120, 200, 190)), ("SYRINGE", (240, 160, 60)), ("TAPE", (236, 236, 226)), ("CATHETER", (180, 120, 190)), ("WIPES", (60, 170, 110)),
             ("BANDAGE", (222, 90, 80)), ("GOWNS", (240, 214, 90)), ("TUBING", (150, 160, 175)), ("SPLINT", (100, 130, 150))]
    for r in range(4):
        y, x = r * 128, 4
        while x < 490:
            n, c = names[int(rng.integers(0, len(names)))]
            w = int(rng.integers(80, 128))
            h = int(rng.integers(84, 112))
            d.rectangle([x, y + 120 - h, x + w, y + 120], fill=c)
            d.rectangle([x, y + 120 - h, x + w, y + 128 - h], fill=tuple(int(v * 0.8) for v in c))
            d.rectangle([x + 7, y + 74, x + w - 7, y + 104], fill=WHITE)
            text(d, x + w / 2, y + 90, n, 22, INK, w - 20)
            x += w + 5
        d.rectangle([0, y + 120, N, y + 127], fill=(150, 156, 162))


def bottles(d, rng):
    """In the laboratory: reagents and racks of tubes."""
    d.rectangle([0, 0, N, N], fill=(222, 228, 232))
    for r in range(3):
        y, x = r * 171, 8
        while x < 480:
            if rng.random() < 0.6:
                w, h = int(rng.integers(40, 66)), int(rng.integers(90, 132))
                c = [(120, 70, 36), (120, 70, 36), (214, 228, 236), (100, 150, 200), (190, 214, 120)][int(rng.integers(0, 5))]
                d.rounded_rectangle([x, y + 162 - h + 30, x + w, y + 162], 8, fill=c)
                d.rectangle([x + w * 0.3, y + 162 - h + 8, x + w * 0.7, y + 162 - h + 34], fill=c)
                d.rectangle([x + w * 0.25, y + 162 - h, x + w * 0.75, y + 162 - h + 14], fill=(30, 30, 34))
                d.rectangle([x + 4, y + 106, x + w - 4, y + 142], fill=WHITE)
                d.line([(x + 8, y + 118), (x + w - 10, y + 118)], fill=INK, width=3)
                x += w + 7
            else:
                d.rectangle([x, y + 124, x + 128, y + 162], fill=(70, 140, 190))
                for q in range(6):
                    c = [(170, 24, 32), (190, 40, 40), (230, 200, 90)][int(rng.integers(0, 3))]
                    d.rounded_rectangle([x + 6 + q * 20, y + 84, x + 20 + q * 20, y + 150], 6, fill=(236, 240, 240))
                    d.rectangle([x + 7 + q * 20, y + 104, x + 19 + q * 20, y + 146], fill=c)
                    d.rectangle([x + 5 + q * 20, y + 74, x + 21 + q * 20, y + 88], fill=[(130, 60, 160), (60, 150, 90), (220, 60, 50)][q % 3])
                d.rectangle([x, y + 128, x + 128, y + 162], fill=(70, 140, 190))
                x += 136
        d.rectangle([0, y + 162, N, y + 170], fill=(140, 148, 156))


def blood(d, rng):
    d.rectangle([0, 0, N, N], fill=(228, 234, 238))
    for r in range(3):
        for q in range(4):
            x, y = 10 + q * 126, 6 + r * 170
            d.rounded_rectangle([x, y, x + 112, y + 152], 18, fill=(150, 14, 26) if (r + q) % 5 else (224, 188, 90))
            d.rounded_rectangle([x + 14, y + 26, x + 98, y + 108], 4, fill=WHITE)
            text(d, x + 56, y + 58, ["O+", "A+", "O-", "B+", "AB+", "A-"][int(rng.integers(0, 6))], 46, (170, 20, 30), 76)
            for k in range(14):
                d.rectangle([x + 20 + k * 5, y + 84, x + 22 + k * 5 + k % 3, y + 100], fill=INK)


def linen(d, rng):
    d.rectangle([0, 0, N, N], fill=(210, 216, 220))
    cols = [(244, 246, 246), (180, 210, 226), (244, 246, 246), (184, 216, 200), (238, 232, 214), (150, 186, 214)]
    for r in range(3):
        for q in range(3):
            y = r * 171 + 162
            x = 8 + q * 170
            c = cols[int(rng.integers(0, 6))]
            for k in range(int(rng.integers(4, 8))):
                d.rounded_rectangle([x, y - 19, x + 156 - int(rng.integers(0, 8)), y - 1], 8, fill=c, outline=tuple(int(v * 0.8) for v in c), width=2)
                y -= 20
        d.rectangle([0, r * 171 + 162, N, r * 171 + 170], fill=(140, 148, 156))


def toys(d, rng):
    """Teddy bears, balloons and flowers: the gift shop."""
    d.rectangle([0, 0, N, N], fill=(250, 238, 228))
    for r in range(3):
        for q in range(4):
            x, y = 64 + q * 128, r * 171 + 96
            kind = (r * 3 + q * 2) % 5
            if kind < 2:
                c = [(176, 122, 76), (226, 196, 160), (120, 86, 64), (240, 180, 190)][(r + q) % 4]
                d.ellipse([x - 38, y - 6, x + 38, y + 66], fill=c)
                d.ellipse([x - 32, y - 58, x + 32, y + 4], fill=c)
                for s in (-1, 1):
                    d.ellipse([x + s * 26 - 13, y - 66, x + s * 26 + 13, y - 40], fill=c)
                    d.ellipse([x + s * 11 - 4, y - 36, x + s * 11 + 4, y - 28], fill=INK)
                d.ellipse([x - 12, y - 26, x + 12, y - 8], fill=(246, 226, 200))
                d.rectangle([x - 20, y - 2, x + 20, y + 8], fill=RED)
            elif kind < 4:
                d.polygon([(x - 26, y + 10), (x + 26, y + 10), (x + 17, y + 64), (x - 17, y + 64)], fill=[(90, 150, 200), (200, 120, 160)][q % 2])
                for k in range(7):
                    a = k * 0.9
                    fx, fy = x + 26 * math.cos(a), y - 24 + 22 * math.sin(a)
                    d.ellipse([fx - 15, fy - 15, fx + 15, fy + 15], fill=[(236, 90, 110), (250, 200, 70), (240, 240, 240), (190, 110, 200)][k % 4])
                    d.ellipse([fx - 5, fy - 5, fx + 5, fy + 5], fill=(250, 220, 120))
            else:
                d.rectangle([x - 42, y - 50, x + 42, y + 64], fill=[(120, 190, 220), (250, 200, 80)][q % 2])
                text(d, x, y - 4, "Get", 34, WHITE, 76)
                text(d, x, y + 30, "Well", 34, WHITE, 76)
        d.rectangle([0, r * 171 + 162, N, r * 171 + 170], fill=(190, 160, 130))


def instruments(d, rng):
    """A tray for an operation, on a blue cloth."""
    d.rectangle([0, 0, N, N], fill=(52, 116, 170))
    for k in range(9):
        d.line([(k * 60, 0), (k * 60 + 14, N)], fill=(46, 104, 154), width=5)
    steel, dark = (206, 212, 218), (130, 138, 146)
    for k in range(9):
        x = 40 + k * 54
        if k % 3 == 0:                                                   # a scalpel
            d.rounded_rectangle([x - 7, 180, x + 7, 440], 6, fill=steel, outline=dark, width=2)
            d.polygon([(x - 6, 180), (x + 7, 180), (x + 7, 90), (x - 2, 130)], fill=(232, 236, 240), outline=dark)
        elif k % 3 == 1:                                                 # clamps
            for s in (-1, 1):
                d.line([(x + s * 2, 90), (x + s * 3, 220), (x + s * 13, 390)], fill=steel, width=7)
                d.ellipse([x + s * 13 - 14, 386, x + s * 13 + 14, 430], outline=steel, width=7)
            d.ellipse([x - 5, 214, x + 5, 226], fill=dark)
        else:                                                            # tweezers
            d.polygon([(x - 9, 430), (x + 9, 430), (x + 3, 110), (x - 3, 110)], outline=steel, fill=(52, 116, 170))
            d.line([(x - 9, 430), (x - 3, 110)], fill=steel, width=6)
            d.line([(x + 9, 430), (x + 3, 110)], fill=steel, width=6)
    d.rectangle([20, 456, 160, 504], fill=WHITE)
    d.rectangle([330, 456, 490, 504], fill=(240, 244, 246))


def meal(d, rng):
    """The serving line: hot food in steel pans."""
    d.rectangle([0, 0, N, N], fill=(176, 182, 188))
    what = [((224, 176, 96), (250, 210, 130)), ((90, 150, 60), (140, 190, 90)), ((150, 86, 48), (190, 120, 70)), ((240, 220, 180), (252, 240, 214)), ((200, 60, 36), (234, 120, 60)), ((236, 190, 60), (250, 224, 120))]
    for q, (a, b) in enumerate(what):
        x, y = 12 + q % 3 * 166, 12 + q // 3 * 250
        d.rounded_rectangle([x, y, x + 156, y + 238], 14, fill=(120, 126, 132))
        d.rounded_rectangle([x + 9, y + 9, x + 147, y + 229], 10, fill=a)
        for _ in range(120):
            px, py, r = rng.uniform(x + 20, x + 136), rng.uniform(y + 20, y + 218), rng.uniform(4, 11)
            d.ellipse([px - r, py - r * 0.7, px + r, py + r * 0.7], fill=b if rng.random() < 0.6 else a, outline=tuple(int(v * 0.75) for v in a))


def curtain(d, rng):
    d.rectangle([0, 0, N, N], fill=(150, 190, 200))
    for k in range(16):
        x = k * 32
        for q in range(16):
            g = math.cos(q / 16 * 2 * math.pi)
            d.line([(x + q * 2, 0), (x + q * 2, N)], fill=(int(150 + 26 * g), int(188 + 22 * g), int(198 + 20 * g)), width=2)
    for k in range(40):
        x, y = (k * 97) % N, (k * 173) % N
        d.ellipse([x - 12, y - 8, x + 12, y + 8], outline=(222, 236, 238), width=4)


def panel(d, rng):
    """In the wall over a bed: oxygen, air, suction, sockets, the call button."""
    d.rectangle([0, 0, N, N], fill=(222, 214, 198))
    d.rectangle([0, 150, N, 362], fill=(236, 238, 240))
    d.rectangle([0, 146, N, 154], fill=(160, 166, 172))
    d.rectangle([0, 358, N, 366], fill=(160, 166, 172))
    for k, (c, s) in enumerate((((40, 150, 80), "O2"), ((40, 150, 80), "O2"), ((240, 200, 50), "AIR"), ((240, 240, 240), "VAC"))):
        x = 44 + k * 66
        d.rectangle([x - 26, 178, x + 26, 330], fill=c, outline=(110, 118, 126), width=3)
        d.ellipse([x - 16, 216, x + 16, 248], fill=(60, 66, 74))
        d.ellipse([x - 7, 225, x + 7, 239], fill=(190, 196, 202))
        text(d, x, 296, s, 24, WHITE if k < 2 else INK, 46)
    for k in range(4):
        x = 320 + k * 46
        d.rectangle([x - 18, 190, x + 18, 262], fill=(200, 50, 44) if k < 2 else (250, 250, 246), outline=(150, 150, 150), width=2)
        for y in (212, 242):
            for s in (-1, 1):
                d.rectangle([x + s * 6 - 2, y - 7, x + s * 6 + 1, y + 6], fill=(30, 30, 30))
    d.ellipse([396, 284, 440, 328], fill=RED)
    text(d, 418, 344, "CALL", 15, INK, 60, "mm", 0)
    d.ellipse([330, 288, 366, 324], fill=(80, 140, 220))


def magnet(d, rng):
    """The front of a scanner: a soft light, the controls and the name of nobody's brand."""
    d.rectangle([0, 0, N, N], fill=(238, 241, 243))
    d.rectangle([0, 210, N, 222], fill=(90, 170, 220))
    for s in (0, 1):
        x = 40 + s * 330
        d.rounded_rectangle([x, 262, x + 102, 366], 14, fill=(40, 48, 58))
        for q in range(6):
            d.ellipse([x + 12 + q % 3 * 28, 276 + q // 3 * 42, x + 34 + q % 3 * 28, 298 + q // 3 * 42], fill=[(90, 200, 120), (240, 240, 240), (240, 240, 240), (240, 240, 240), (240, 240, 240), RED][q])
    text(d, 256, 120, "TESLA 3.0", 40, (110, 122, 134), 300, "mm", 0)


# name, picture, meters it covers across and up, how rough
PRINTS = [
    ("HP_VITALS", vitals, 1, 1, .15), ("HP_SONO", ultrasound, 1, 1, .15), ("HP_SCAN", scanner, 1, 1, .15), ("HP_RECORD", chart, 1, 1, .15), ("HP_PUMP", pump, 1, 1, .25),
    ("HP_CHEST", xray_chest, 1, 1, .20), ("HP_HAND", xray_hand, 1, 1, .20), ("HP_H", big_h, 1, 1, .40), ("HP_GLASS", glass_window, 1, 1, .15),
    ("HP_ECG", ecg, 1, 1, .70), ("HP_STAR", star_of_life, 1, 1, .40), ("HP_WASH", wash, 1, 1, .45), ("HP_HEART", heart_poster, 1, 1, .45), ("HP_BONES", skeleton, 1, 1, .45),
    ("HP_EYES", eye_chart, 1, 1, .50), ("HP_CARE", care_board, 1, 1, .20), ("HP_DANGER", danger, 1, 1, .40), ("HP_WAY", way, 1, 1, .40), ("HP_PLAN", evacuate, 1, 1, .45), ("HP_HEROES", thanks, 1, 1, .45),
    ("HP_ANIMALS", animals, 1, 1, .60), ("HP_PILLS", pills, 1, 1, .40), ("HP_SUPPLIES", supplies, 1, 1, .60), ("HP_BOTTLES", bottles, 1, 1, .30), ("HP_BLOOD", blood, 1, 1, .30), ("HP_LINEN", linen, 1, 1, .90),
    ("HP_TOYS", toys, 1, 1, .70), ("HP_TOOLS", instruments, 1, 1, .40), ("HP_MEAL", meal, 1, 1, .35), ("HP_CURTAIN", curtain, 1.2, 1.2, .90), ("HP_PANEL", panel, 1, 1, .45), ("HP_MAGNET", magnet, 1, 1, .30),
]
