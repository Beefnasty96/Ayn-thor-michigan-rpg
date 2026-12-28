"""Pictures for the furniture textures of the schools: boards, posters, maps, screens and what is in the cases.

Each one draws on a 512 px canvas (PIL). make_furniture_textures.py puts them on the second page of its sheet. Most hold four
(or a few strips) in one: school_maker.gd takes the part it needs."""
import math

from hospital_prints import INK, N, OVERPASS, WHITE, lines, text
from PIL import ImageFont

NAVY, RED, GREEN, YELLOW, SKY, ORANGE, PURPLE, CREAM = (28, 52, 110), (196, 42, 40), (44, 140, 76), (246, 196, 44), (120, 190, 226), (238, 128, 40), (118, 72, 158), (246, 238, 216)
BRIGHT = [RED, ORANGE, YELLOW, GREEN, (40, 120, 200), PURPLE, (230, 110, 160), (40, 170, 170)]


def hand(px):
    return ImageFont.truetype(OVERPASS, px)


def quarters(d, draws, rng):
    """Four small ones in one. Each draws with x, y from its own corner, 256 px to a side."""
    for k, go in enumerate(draws):
        go(d, k % 2 * 256, k // 2 * 256, rng)


def scribble(d, rng, x, y, w, rows, step, col, width=3):
    """Lines of writing nobody can read."""
    for r in range(rows):
        x0, end = x, x + w * rng.uniform(0.6, 1.0)
        while x0 < end:
            e = min(end, x0 + rng.uniform(14, 52))
            pts, q = [], x0
            while q < e:
                pts.append((q, y + r * step + rng.uniform(-step * 0.18, step * 0.18)))
                q += 4
            if len(pts) > 1:
                d.line(pts, fill=col, width=width)
            x0 = e + 9


# ------------------------------------------------------------------ boards

def _white(d):
    d.rectangle([0, 0, N, N], fill=(244, 246, 246))


def board_abc(d, rng):
    _white(d)
    text(d, 256, 48, "Good Morning, Class!", 50, (30, 90, 190), 480)
    d.line([(20, 84), (492, 84)], fill=(210, 216, 220), width=3)
    for k, (s, c) in enumerate((("Aa", RED), ("Bb", GREEN), ("Cc", NAVY))):
        text(d, 76 + k * 112, 146, s, 84, c, 104)
    d.ellipse([376, 106, 476, 192], fill=(214, 48, 44))
    d.line([(426, 112), (434, 88)], fill=(100, 66, 34), width=8)
    d.ellipse([434, 84, 468, 104], fill=GREEN)
    text(d, 96, 252, "cat", 56, INK)
    text(d, 96, 318, "hat", 56, INK)
    text(d, 96, 384, "bat", 56, INK)
    for k, s in enumerate(("2 + 3 = 5", "4 + 1 = 5", "6 - 2 = 4")):
        text(d, 334, 252 + k * 66, s, 54, (30, 90, 190), 300)
    d.rectangle([20, 440, 492, 492], outline=RED, width=5)
    text(d, 256, 467, "Today is MONDAY", 36, RED, 440)


def board_sums(d, rng):
    _white(d)
    text(d, 130, 40, "Fractions", 46, (190, 40, 50), 240)
    for k, (a, b) in enumerate(((1, 2), (3, 4), (2, 3))):
        x, y = 74 + k * 116, 136
        d.ellipse([x - 46, y - 46, x + 46, y + 46], fill=(255, 255, 255), outline=INK, width=4)
        d.pieslice([x - 46, y - 46, x + 46, y + 46], -90, -90 + 360 * a / b, fill=SKY, outline=INK)
        text(d, x, y + 74, f"{a}/{b}", 40, INK)
    for k, s in enumerate(("  348", "+ 276", "  624")):
        text(d, 484, 92 + k * 50, s.strip() if k != 1 else s, 50, (30, 90, 190), 200, "rm")
    d.line([(390, 166), (492, 166)], fill=INK, width=4)
    text(d, 24, 270, "Vocabulary", 38, GREEN, 230, "lm")
    for k, s in enumerate(("peninsula", "glacier", "mitten", "harbor")):
        text(d, 40, 320 + k * 46, f"{k + 1}. {s}", 36, INK, 230, "lm", 0.0)
    d.polygon([(338, 470), (318, 420), (330, 370), (352, 330), (372, 300), (384, 330), (400, 350), (404, 384), (424, 366), (438, 396), (430, 440), (410, 472)], fill=(150, 206, 160), outline=INK)
    text(d, 376, 414, "MI", 40, INK)
    text(d, 384, 494, "Homework: p. 42", 28, RED, 230)


def board_algebra(d, rng):
    _white(d)
    blue, red = (24, 70, 170), (190, 36, 40)
    for k, s in enumerate(("y = 2x² - 4x + 1", "x = (-b ± √(b² - 4ac)) / 2a", "x = (4 ± √8) / 4")):
        text(d, 20, 44 + k * 58, s, 42, blue, 470, "lm", 0.0)
    d.line([(60, 480), (60, 230)], fill=INK, width=4)
    d.line([(20, 420), (290, 420)], fill=INK, width=4)
    d.line([(70 + x * 2, 452 - (x - 50) ** 2 * 0.085) for x in range(0, 101, 4)], fill=red, width=5)
    for k in range(6):
        d.line([(92 + k * 34, 412), (92 + k * 34, 428)], fill=INK, width=3)
    d.polygon([(330, 460), (482, 460), (482, 300)], outline=INK, width=4)
    text(d, 406, 482, "a", 32, blue)
    text(d, 498, 380, "b", 32, blue)
    text(d, 388, 362, "c", 32, blue)
    text(d, 400, 258, "a² + b² = c²", 34, red, 210)


def board_essay(d, rng):
    _white(d)
    text(d, 256, 42, "Causes of the Civil War", 44, (24, 70, 170), 480)
    d.line([(24, 76), (488, 76)], fill=(24, 70, 170), width=4)
    d.line([(30, 250), (482, 250)], fill=INK, width=5)
    for k, s in enumerate(("1820", "1850", "1854", "1857", "1860", "1861")):
        x = 52 + k * 82
        d.line([(x, 238), (x, 262)], fill=INK, width=4)
        text(d, x, 282, s, 28, (190, 36, 40), 80)
        scribble(d, rng, x - 32, 120 + (k % 2) * 50, 66, 2, 20, (40, 46, 60), 2)
    text(d, 24, 338, "Essay due FRIDAY", 40, (190, 36, 40), 330, "lm")
    scribble(d, rng, 24, 384, 440, 4, 30, (40, 46, 60), 3)


def board_chem(d, rng):
    _white(d)
    blue, green = (24, 70, 170), (30, 130, 70)
    text(d, 20, 42, "CH4 + 2 O2 = CO2 + 2 H2O", 40, blue, 470, "lm", 0.0)
    text(d, 20, 98, "PV = nRT      pH = -log[H+]", 34, green, 470, "lm", 0.0)
    ring = [(110 + 62 * math.cos(math.radians(a)), 230 + 62 * math.sin(math.radians(a))) for a in range(30, 390, 60)]
    d.polygon(ring, outline=INK, width=5)
    d.ellipse([72, 192, 148, 268], outline=INK, width=4)
    d.line([ring[5], (ring[5][0] + 44, ring[5][1] - 26)], fill=INK, width=5)
    text(d, ring[5][0] + 72, ring[5][1] - 34, "OH", 34, (190, 36, 40))
    for k, (c, r) in enumerate((((190, 36, 40), 22), (blue, 48), (green, 74))):
        d.ellipse([384 - r, 240 - r, 384 + r, 240 + r], outline=c, width=4)
        d.ellipse([384 + r - 8, 232, 384 + r + 8, 248], fill=c)
    text(d, 24, 346, "LAB SAFETY", 36, (190, 36, 40), 300, "lm")
    for k, s in enumerate(("goggles ON", "hair tied back", "no food or drink")):
        text(d, 40, 390 + k * 38, "- " + s, 30, INK, 300, "lm", 0.0)
    d.polygon([(396, 340), (430, 340), (430, 384), (470, 470), (356, 470), (396, 384)], outline=INK, width=5)
    d.polygon([(384, 414), (442, 414), (466, 466), (360, 466)], fill=(150, 220, 170))


def board_slide(d, rng):
    """What a projector throws on a smart board."""
    d.rectangle([0, 0, N, N], fill=(24, 58, 104))
    d.rectangle([0, 0, N, 92], fill=(16, 40, 76))
    text(d, 24, 48, "The Great Lakes", 52, WHITE, 460, "lm")
    d.rectangle([22, 112, 316, 488], fill=(224, 232, 222))
    lake = (74, 144, 200)
    d.polygon([(40, 210), (90, 160), (170, 150), (236, 190), (210, 214), (150, 200), (100, 226)], fill=lake)
    d.polygon([(96, 250), (130, 232), (146, 262), (140, 350), (118, 412), (94, 392), (88, 310)], fill=lake)
    d.polygon([(182, 232), (222, 236), (252, 280), (240, 330), (214, 310), (206, 350), (192, 300)], fill=lake)
    d.polygon([(196, 412), (280, 366), (300, 376), (244, 426)], fill=lake)
    d.polygon([(262, 330), (306, 310), (310, 336), (276, 350)], fill=lake)
    for k, s in enumerate(("Huron", "Ontario", "Michigan", "Erie", "Superior")):
        d.ellipse([338, 140 + k * 66, 360, 162 + k * 66], fill=YELLOW)
        text(d, 374, 152 + k * 66, s, 36, WHITE, 130, "lm", 0.0)


def board_chalk(d, rng):
    d.rectangle([0, 0, N, N], fill=(42, 74, 58))
    for _ in range(26):
        x, y = rng.uniform(0, N), rng.uniform(0, N)
        d.line([(x, y), (x + rng.uniform(-90, 90), y + rng.uniform(-30, 30))], fill=(52, 84, 68), width=16)
    chalk = (226, 230, 220)
    text(d, 256, 46, "Spelling Test", 50, chalk, 460, "mm", 0.0)
    for k, s in enumerate(("Michigan", "neighbor", "because", "library", "February")):
        text(d, 26, 118 + k * 62, f"{k + 1}. {s}", 44, chalk, 280, "lm", 0.0)
    for k, s in enumerate(("7 x 8 = 56", "9 x 6 = 54", "12 x 4 = 48")):
        text(d, 316, 122 + k * 62, s, 40, (244, 220, 130), 190, "lm", 0.0)
    d.ellipse([350, 320, 460, 430], outline=chalk, width=4)
    for x in (384, 426):
        d.ellipse([x - 6, 352, x + 6, 368], fill=chalk)
    d.arc([376, 350, 434, 412], 20, 160, fill=chalk, width=5)
    text(d, 256, 472, "no talking - Mrs. K.", 34, (240, 170, 160), 460, "mm", 0.0)


def strips(d, rng):
    """Four strips, from the top: the alphabet in two halves, numbers, handwriting."""
    for r, s in enumerate(("AaBbCcDdEeFfGgHhIiJjKkLlMm", "NnOoPpQqRrSsTtUuVvWwXxYyZz")):
        for k in range(13):
            x = k * N / 13
            d.rectangle([x, r * 128, x + N / 13, r * 128 + 128], fill=[(252, 250, 240), (236, 244, 250)][k % 2])
            text(d, x + N / 26, r * 128 + 66, s[2 * k:2 * k + 2], 34, BRIGHT[(k + r * 5) % 8], 36)
        for y in (r * 128 + 4, r * 128 + 122):
            d.rectangle([0, y - 4, N, y + 4], fill=(44, 130, 80))
    for k in range(20):
        x = k * N / 20
        d.rectangle([x, 256, x + N / 20, 384], fill=BRIGHT[k % 8])
        text(d, x + N / 40, 320, str(k + 1), 24, WHITE, 24)
    d.rectangle([0, 384, N, N], fill=(28, 66, 52))
    text(d, 256, 448, "PRACTICE  MAKES  PROGRESS", 44, (240, 236, 214), 480)


# ------------------------------------------------------------------ on the walls

def bulletin_kids(d, rng):
    d.rectangle([0, 0, N, N], fill=(66, 148, 200))
    for k in range(32):
        d.ellipse([k * 16 - 2, -10, k * 16 + 18, 12], fill=YELLOW)
        d.ellipse([k * 16 - 2, N - 12, k * 16 + 18, N + 10], fill=YELLOW)
    text(d, 256, 48, "LOOK WHAT WE MADE!", 50, WHITE, 440)
    for k in range(12):
        x, y = 22 + k % 4 * 120, 92 + k // 4 * 134
        j = rng.uniform(-6, 6)
        d.rectangle([x + j, y, x + 104 + j, y + 116], fill=(250, 250, 244))
        c = BRIGHT[(k * 3 + 1) % 8]
        cx = x + 52 + j
        what = k % 4
        if what == 0:
            d.rectangle([cx - 28, y + 54, cx + 28, y + 100], fill=c)
            d.polygon([(cx - 38, y + 54), (cx, y + 20), (cx + 38, y + 54)], fill=BRIGHT[k % 8])
        elif what == 1:
            d.ellipse([cx - 24, y + 16, cx + 24, y + 62], fill=(244, 206, 160))
            d.line([(cx, y + 62), (cx, y + 96)], fill=c, width=7)
            d.line([(cx - 28, y + 76), (cx + 28, y + 76)], fill=c, width=6)
        elif what == 2:
            for q in range(6):
                a = q * math.pi / 3
                d.ellipse([cx + 20 * math.cos(a) - 12, y + 44 + 20 * math.sin(a) - 12, cx + 20 * math.cos(a) + 12, y + 44 + 20 * math.sin(a) + 12], fill=c)
            d.ellipse([cx - 11, y + 33, cx + 11, y + 55], fill=YELLOW)
            d.line([(cx, y + 66), (cx, y + 106)], fill=GREEN, width=6)
        else:
            for q in range(5):
                d.arc([cx - 44 + q * 6, y + 30 + q * 6, cx + 44 - q * 6, y + 130 - q * 6], 180, 360, fill=BRIGHT[q], width=6)


def bulletin_teens(d, rng):
    d.rectangle([0, 0, N, N], fill=(178, 136, 88))
    for _ in range(500):
        x, y = rng.uniform(0, N), rng.uniform(0, N)
        d.point([(x, y), (x + 1, y)], fill=(140, 100, 60))
    notes = [("PROM", "Sat. May 16", PURPLE), ("DRAMA CLUB", "auditions Tue.", RED), ("SAT PREP", "Room 114", NAVY), ("LOST CAT", "call Jenny", (90, 90, 90)), ("ROBOTICS", "new members!", GREEN), ("BLOOD DRIVE", "gym, 8 to 2", RED),
             ("YEARBOOK", "order now", ORANGE), ("FOOTBALL", "Friday 7 PM", NAVY), ("COLLEGE FAIR", "cafeteria", (30, 120, 130))]
    for k, (a, b, c) in enumerate(notes):
        x, y = 14 + k % 3 * 166 + rng.uniform(-5, 5), 14 + k // 3 * 166 + rng.uniform(-5, 5)
        d.rectangle([x + 4, y + 5, x + 156, y + 157], fill=(120, 88, 54))
        d.rectangle([x, y, x + 152, y + 152], fill=[(250, 249, 240), (252, 244, 180), (214, 236, 214), (250, 220, 226)][k % 4])
        d.rectangle([x, y + 10, x + 152, y + 52], fill=c)
        text(d, x + 76, y + 32, a, 28, WHITE, 140)
        text(d, x + 76, y + 76, b, 24, INK, 140, "mm", 0.0)
        scribble(d, rng, x + 14, y + 104, 124, 3, 15, (120, 120, 120), 2)
        d.ellipse([x + 70, y - 2, x + 82, y + 10], fill=RED)


def posters_kids(d, rng):
    def read(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(40, 120, 190))
        text(d, x + 128, y + 46, "READ", 74, YELLOW, 230)
        d.polygon([(x + 128, y + 130), (x + 36, y + 110), (x + 36, y + 200), (x + 128, y + 222), (x + 220, y + 200), (x + 220, y + 110)], fill=(252, 250, 240))
        d.line([(x + 128, y + 130), (x + 128, y + 222)], fill=(150, 150, 150), width=4)
        for q in range(4):
            d.line([(x + 50, y + 130 + q * 18), (x + 114, y + 144 + q * 18)], fill=(170, 174, 180), width=3)
            d.line([(x + 206, y + 130 + q * 18), (x + 142, y + 144 + q * 18)], fill=(170, 174, 180), width=3)
        text(d, x + 128, y + 240, "every day", 22, WHITE, 200)

    def kind(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(252, 226, 120))
        for q in range(8):
            a = math.radians(q * 45)
            d.ellipse([x + 128 + 78 * math.cos(a) - 24, y + 120 + 78 * math.sin(a) - 24, x + 128 + 78 * math.cos(a) + 24, y + 120 + 78 * math.sin(a) + 24], fill=BRIGHT[q])
        text(d, x + 128, y + 104, "BE", 44, INK, 100)
        text(d, x + 128, y + 146, "KIND", 44, RED, 110)
        text(d, x + 128, y + 236, "always!", 26, INK, 200)

    def shapes(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(250, 250, 246))
        text(d, x + 128, y + 30, "SHAPES", 40, NAVY, 220)
        d.ellipse([x + 20, y + 62, x + 90, y + 132], fill=RED)
        d.rectangle([x + 104, y + 62, x + 172, y + 132], fill=(40, 120, 200))
        d.polygon([(x + 212, y + 60), (x + 180, y + 132), (x + 246, y + 132)], fill=GREEN)
        d.polygon([(x + 55 + 38 * math.cos(math.radians(a)), y + 194 + 38 * math.sin(math.radians(a))) for a in range(0, 360, 60)], fill=ORANGE)
        d.rectangle([x + 100, y + 172, x + 178, y + 216], fill=PURPLE)
        d.polygon([(x + 214 + (38 if q % 2 == 0 else 16) * math.cos(math.radians(-90 + q * 36)), y + 196 + (38 if q % 2 == 0 else 16) * math.sin(math.radians(-90 + q * 36))) for q in range(10)], fill=YELLOW)

    def weather(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(170, 214, 238))
        text(d, x + 128, y + 30, "WEATHER", 38, NAVY, 230)
        d.ellipse([x + 24, y + 62, x + 104, y + 142], fill=YELLOW)
        for bx, by in ((150, 90), (180, 78), (208, 92)):
            d.ellipse([x + bx - 26, y + by - 22, x + bx + 26, y + by + 24], fill=(250, 250, 250))
        for bx, by in ((36, 176), (66, 166), (96, 178)):
            d.ellipse([x + bx - 24, y + by - 18, x + bx + 24, y + by + 20], fill=(120, 130, 146))
        for q in range(5):
            d.line([(x + 26 + q * 20, y + 204), (x + 18 + q * 20, y + 234)], fill=(40, 90, 180), width=5)
        for q in range(6):
            cx, cy = x + 154 + q % 3 * 34, y + 172 + q // 3 * 40
            for a in (0, 60, 120):
                r = math.radians(a)
                d.line([(cx - 13 * math.cos(r), cy - 13 * math.sin(r)), (cx + 13 * math.cos(r), cy + 13 * math.sin(r))], fill=WHITE, width=4)
    quarters(d, [read, kind, shapes, weather], rng)


def posters_science(d, rng):
    def elements(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(244, 244, 240))
        text(d, x + 128, y + 22, "PERIODIC TABLE", 26, INK, 230)
        cell = 13.4
        for r in range(7):
            for c in range(18):
                if r == 0 and 0 < c < 17 or r in (1, 2) and 1 < c < 12:
                    continue
                k = 0 if c == 0 else 1 if c == 1 else 2 if c < 12 else 3 if c < 16 else 4 if c == 16 else 5
                x0, y0 = x + 8 + c * cell, y + 46 + r * 21
                d.rectangle([x0, y0, x0 + cell - 2, y0 + 19], fill=[(236, 120, 100), (244, 190, 90), (150, 190, 230), (150, 210, 150), (230, 220, 110), (200, 160, 220)][k])
        for r in range(2):
            for c in range(14):
                x0, y0 = x + 36 + c * cell, y + 204 + r * 21
                d.rectangle([x0, y0, x0 + cell - 2, y0 + 19], fill=[(230, 170, 190), (180, 200, 180)][r])

    def planets(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(14, 16, 38))
        for _ in range(70):
            px, py = x + rng.uniform(2, 252), y + rng.uniform(2, 252)
            d.point([(px, py), (px + 1, py)], fill=(230, 230, 250))
        text(d, x + 128, y + 26, "OUR SOLAR SYSTEM", 26, WHITE, 236)
        d.pieslice([x - 44, y + 100, x + 44, y + 190], -90, 90, fill=(252, 190, 50))
        for k, (r, c) in enumerate(((6, (170, 150, 130)), (9, (226, 190, 120)), (10, (70, 130, 210)), (7, (206, 90, 60)), (25, (214, 170, 130)), (20, (230, 206, 150)), (13, (150, 210, 220)), (12, (70, 100, 210)))):
            cx = x + [58, 78, 101, 122, 160, 202, 224, 242][k]
            cy = y + 145 + [0, 16, -18, 14, -6, 30, -34, 12][k]
            if k == 5:
                d.ellipse([cx - 34, cy - 7, cx + 34, cy + 7], outline=(230, 214, 170), width=4)
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c)

    def cell_(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(252, 250, 238))
        text(d, x + 128, y + 26, "ANIMAL CELL", 32, (120, 40, 90), 230)
        d.ellipse([x + 22, y + 52, x + 234, y + 236], fill=(246, 206, 190), outline=(200, 110, 100), width=6)
        d.ellipse([x + 96, y + 100, x + 172, y + 176], fill=(160, 110, 190), outline=(110, 60, 150), width=4)
        d.ellipse([x + 122, y + 126, x + 148, y + 152], fill=(90, 40, 120))
        for px, py, a in ((66, 110, 0), (74, 184, 1), (196, 104, 1), (190, 196, 0)):
            d.ellipse([x + px - 22, y + py - 11, x + px + 22, y + py + 11], fill=(240, 150, 70), outline=(180, 90, 40), width=3)
            d.line([(x + px - 14, y + py), (x + px - 6, y + py - 6), (x + px + 2, y + py + 6), (x + px + 12, y + py - 4)], fill=(180, 90, 40), width=3)
        for px, py in ((130, 78), (54, 146), (208, 150), (132, 208), (104, 200)):
            d.ellipse([x + px - 8, y + py - 8, x + px + 8, y + py + 8], fill=(110, 180, 130))

    def water(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(178, 220, 240))
        text(d, x + 128, y + 24, "THE WATER CYCLE", 27, NAVY, 236)
        d.polygon([(x, y + 210), (x + 60, y + 110), (x + 96, y + 160), (x + 130, y + 120), (x + 176, y + 200), (x, y + 256)], fill=(110, 160, 100))
        d.polygon([(x + 60, y + 110), (x + 44, y + 136), (x + 60, y + 130), (x + 76, y + 138)], fill=WHITE)
        d.polygon([(x + 130, y + 200), (x + 256, y + 190), (x + 256, y + 256), (x + 60, y + 256)], fill=(50, 120, 190))
        for bx, by in ((60, 74), (88, 64), (112, 76)):
            d.ellipse([x + bx - 24, y + by - 18, x + bx + 24, y + by + 18], fill=(250, 250, 250))
        d.ellipse([x + 206, y + 46, x + 246, y + 86], fill=YELLOW)
        d.arc([x + 110, y + 76, x + 226, y + 220], -80, 60, fill=RED, width=6)
        d.polygon([(x + 158, y + 66), (x + 190, y + 74), (x + 166, y + 92)], fill=RED)
        for q in range(4):
            d.line([(x + 50 + q * 18, y + 96), (x + 44 + q * 18, y + 112)], fill=(40, 90, 180), width=4)
    quarters(d, [elements, planets, cell_, water], rng)


def posters_teens(d, rng):
    def bard(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(96, 34, 40))
        d.ellipse([x + 74, y + 34, x + 182, y + 170], fill=(60, 40, 30))
        d.ellipse([x + 88, y + 44, x + 168, y + 152], fill=(232, 196, 160))
        d.rectangle([x + 82, y + 20, x + 176, y + 66], fill=(232, 196, 160))
        d.ellipse([x + 60, y + 144, x + 196, y + 196], fill=(244, 240, 230))
        d.line([(x + 110, y + 122), (x + 146, y + 122)], fill=(70, 44, 32), width=6)
        for px in (110, 146):
            d.ellipse([x + px - 5, y + 86, x + px + 5, y + 96], fill=INK)
        text(d, x + 128, y + 226, "TO BE OR NOT TO BE", 25, (244, 226, 170), 236)

    def law(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(238, 222, 180))
        text(d, x + 128, y + 44, "We the People", 38, (74, 44, 24), 230)
        scribble(d, rng, x + 24, y + 86, 210, 9, 15, (110, 80, 50), 2)
        d.ellipse([x + 176, y + 204, x + 220, y + 246], fill=(170, 40, 36))

    def drive(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(30, 34, 40))
        text(d, x + 128, y + 36, "DON'T TEXT", 40, YELLOW, 236)
        text(d, x + 128, y + 78, "AND DRIVE", 40, WHITE, 236)
        d.rounded_rectangle([x + 98, y + 108, x + 158, y + 214], 10, fill=(200, 206, 212))
        d.rectangle([x + 105, y + 120, x + 151, y + 196], fill=(60, 140, 210))
        d.line([(x + 64, y + 100), (x + 192, y + 226)], fill=RED, width=14)
        d.ellipse([x + 56, y + 94, x + 200, y + 238], outline=RED, width=14)

    def goal(d, x, y, rng):
        for q in range(32):
            c = q / 31
            d.rectangle([x, y + q * 8, x + 256, y + q * 8 + 8], fill=(int(60 + 180 * c), int(80 + 90 * c), int(150 - 40 * c)))
        d.polygon([(x, y + 256), (x + 70, y + 130), (x + 110, y + 180), (x + 170, y + 80), (x + 256, y + 256)], fill=(40, 44, 66))
        d.polygon([(x + 170, y + 80), (x + 152, y + 112), (x + 170, y + 106), (x + 184, y + 112)], fill=WHITE)
        text(d, x + 128, y + 36, "ATTITUDE", 42, WHITE, 236)
        text(d, x + 128, y + 236, "it is all up to you", 22, WHITE, 230)
    quarters(d, [bard, law, drive, goal], rng)


def maps(d, rng):
    """The United States above, the world below."""
    d.rectangle([0, 0, N, 256], fill=(156, 200, 226))
    us = [(30, 46), (120, 52), (238, 54), (262, 66), (290, 60), (312, 76), (322, 100), (340, 96), (362, 84), (392, 70), (420, 58), (440, 44), (452, 64), (438, 84), (420, 100), (410, 128), (396, 150), (384, 170), (398, 214), (386, 222), (370, 190),
          (330, 188), (290, 198), (266, 232), (244, 214), (222, 194), (196, 200), (170, 184), (120, 180), (76, 166), (52, 140), (36, 100)]
    d.polygon(us, fill=(244, 226, 170), outline=(120, 90, 60))
    for a, b in (((120, 52), (118, 180)), ((76, 50), (80, 166)), ((170, 54), (168, 184)), ((222, 56), (220, 194)), ((262, 70), (264, 196)), ((300, 72), (302, 192)), ((340, 98), (338, 188)), ((372, 84), (372, 186)), ((36, 100), (322, 100)), ((46, 140), (408, 136))):
        d.line([a, b], fill=(180, 130, 90), width=2)
    for k, (x0, y0, x1, y1) in enumerate(((78, 52, 118, 98), (170, 102, 220, 136), (264, 138, 300, 192), (302, 100, 338, 136), (120, 138, 166, 180), (220, 56, 262, 98), (372, 90, 402, 134))):
        d.rectangle([x0 + 2, y0 + 2, x1 - 2, y1 - 2], fill=[(226, 160, 150), (170, 206, 160), (200, 180, 222), (250, 200, 130)][k % 4])
    d.polygon([(300, 74), (312, 78), (320, 98), (306, 98)], fill=(60, 130, 80))
    text(d, 256, 24, "UNITED STATES OF AMERICA", 28, NAVY, 440)
    d.rectangle([0, 256, N, N], fill=(120, 180, 216))
    land = [(230, 200, 130), (170, 200, 130), (220, 160, 120), (200, 176, 210), (240, 220, 150)]
    for k, p in enumerate(([(40, 300), (110, 288), (160, 300), (140, 330), (116, 352), (100, 376), (84, 356), (56, 334)], [(112, 382), (148, 390), (164, 414), (144, 450), (126, 484), (116, 440), (106, 404)], [(226, 300), (268, 284), (290, 300), (272, 330), (236, 336)],
                           [(222, 350), (276, 344), (300, 372), (284, 420), (262, 456), (246, 410), (220, 384)], [(290, 284), (400, 276), (470, 296), (440, 330), (416, 360), (386, 384), (350, 370), (330, 350), (298, 330)], [(408, 414), (456, 408), (470, 440), (430, 456), (406, 440)])):
        d.polygon(p, fill=land[k % 5], outline=(110, 90, 70))
    for y in (320, 384, 448):
        d.line([(0, y), (N, y)], fill=(170, 210, 230), width=1)
    text(d, 256, 500, "THE WORLD", 22, WHITE, 300)


def flag(d, rng):
    for k in range(13):
        d.rectangle([0, k * N / 13, N, (k + 1) * N / 13], fill=(186, 30, 46) if k % 2 == 0 else (248, 248, 246))
    d.rectangle([0, 0, N * 0.42, N * 7 / 13], fill=(38, 48, 100))
    for r in range(9):
        for c in range(6 if r % 2 == 0 else 5):
            x, y = N * 0.42 * ((c * 2 + 1 + r % 2) / 12), N * 7 / 13 * (r + 1) / 10
            d.polygon([(x + (9 if q % 2 == 0 else 4) * math.cos(math.radians(-90 + q * 36)), y + (9 if q % 2 == 0 else 4) * math.sin(math.radians(-90 + q * 36))) for q in range(10)], fill=(250, 250, 250))


def scoreboard(d, rng):
    d.rectangle([0, 0, N, N], fill=(18, 20, 26))
    d.rectangle([8, 8, N - 8, N - 8], outline=(210, 214, 220), width=6)

    def seven(x, y, n, h, col=(255, 70, 40)):
        w, t = h * 0.52, h * 0.13
        on = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}[n]
        for s, r in {"a": (0, 0, w, t), "b": (w - t, 0, w, h / 2), "c": (w - t, h / 2, w, h), "d": (0, h - t, w, h), "e": (0, h / 2, t, h), "f": (0, 0, t, h / 2), "g": (0, h / 2 - t / 2, w, h / 2 + t / 2)}.items():
            d.rectangle([x + r[0], y + r[1], x + r[2], y + r[3]], fill=col if s in on else (44, 24, 24))
    text(d, 118, 52, "HOME", 52, WHITE, 180)
    text(d, 394, 52, "VISITOR", 52, WHITE, 200)
    for x, s in ((44, "58"), (320, "57")):
        for k, c in enumerate(s):
            seven(x + k * 78, 98, c, 118)
    for k, c in enumerate("03"):
        seven(170 + k * 50, 262, c, 74, (255, 190, 50))
    for y in (284, 312):
        d.rectangle([271, y, 281, y + 10], fill=(255, 190, 50))
    for k, c in enumerate("12"):
        seven(294 + k * 50, 262, c, 74, (255, 190, 50))
    for x, s, n in ((96, "FOULS", "7"), (256, "PERIOD", "4"), (416, "FOULS", "9")):
        text(d, x, 380, s, 34, (220, 224, 230), 140)
        seven(x - 20, 408, n, 74, (120, 240, 110))


def trophies(d, rng):
    d.rectangle([0, 0, N, N], fill=(74, 50, 36))
    for r in range(3):
        y = 164 + r * 170
        d.rectangle([0, y, N, y + 10], fill=(150, 176, 180))
        x = 10
        while x < N - 50:
            what = rng.integers(5)
            gold = [(226, 176, 60), (204, 206, 212), (196, 130, 70)][rng.integers(3)]
            dark = tuple(int(c * 0.66) for c in gold)
            w = rng.integers(46, 66)
            h = rng.integers(84, 142)
            cx = x + w / 2
            if what < 3:
                d.rectangle([cx - w * 0.32, y - 26, cx + w * 0.32, y], fill=[(60, 34, 24), (30, 30, 34), (240, 238, 230)][rng.integers(3)])
                d.rectangle([cx - 5, y - 52, cx + 5, y - 26], fill=dark)
                d.pieslice([cx - w * 0.36, y - h - 30, cx + w * 0.36, y - 46], 0, 180, fill=gold)
                d.arc([cx - w * 0.52, y - h + 6, cx - w * 0.16, y - h + 48], 60, 300, fill=dark, width=5)
                d.arc([cx + w * 0.16, y - h + 6, cx + w * 0.52, y - h + 48], -120, 120, fill=dark, width=5)
            elif what == 3:
                d.rectangle([x, y - h * 0.62, x + w, y], fill=(104, 60, 34))
                d.rectangle([x + 7, y - h * 0.62 + 8, x + w - 7, y - 26], fill=gold)
            else:
                d.rectangle([x, y - h * 0.8, x + w + 14, y], fill=(236, 232, 220))
                d.rectangle([x + 5, y - h * 0.8 + 6, x + w + 9, y - 14], fill=(86, 122, 88))
                for q in range(5):
                    px = x + 14 + q * (w - 4) / 4
                    d.ellipse([px - 5, y - h * 0.5 - 5, px + 5, y - h * 0.5 + 5], fill=(232, 190, 156))
                    d.rectangle([px - 6, y - h * 0.5 + 5, px + 6, y - 20], fill=NAVY)
                x += 14
            x += w + rng.integers(8, 20)


def menus(d, rng):
    def lunch(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(38, 70, 56))
        text(d, x + 128, y + 30, "TODAY'S LUNCH", 32, YELLOW, 230)
        for q, s in enumerate(("Pizza boat", "Tater tots", "Green beans", "Applesauce", "Milk")):
            text(d, x + 24, y + 80 + q * 34, s, 30, (240, 240, 230), 210, "lm", 0.0)

    def plate(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(250, 250, 246))
        text(d, x + 128, y + 26, "EAT A RAINBOW", 30, GREEN, 230)
        for q in range(6):
            d.pieslice([x + 22 + q * 15, y + 66 + q * 15, x + 234 - q * 15, y + 278 - q * 15], 180, 360, fill=BRIGHT[q])
        for q in range(5):
            d.ellipse([x + 20 + q * 46, y + 194, x + 60 + q * 46, y + 234], fill=[RED, ORANGE, YELLOW, GREEN, PURPLE][q])

    def dairy(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(40, 110, 190))
        d.rectangle([x + 80, y + 76, x + 176, y + 236], fill=WHITE)
        d.polygon([(x + 80, y + 76), (x + 128, y + 34), (x + 176, y + 76)], fill=(226, 232, 240))
        text(d, x + 128, y + 126, "MILK", 40, (40, 110, 190), 90)
        d.ellipse([x + 98, y + 160, x + 158, y + 216], fill=(40, 40, 44))
        text(d, x + 128, y + 18, "GOT SOME?", 26, WHITE, 200)

    def noise(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(250, 244, 226))
        text(d, x + 128, y + 26, "CAFETERIA RULES", 28, RED, 236)
        for q, s in enumerate(("Walk, don't run", "Use inside voices", "Clean your spot", "No food fights", "Stack your tray")):
            text(d, x + 22, y + 74 + q * 36, f"{q + 1}. {s}", 26, INK, 220, "lm", 0.0)
    quarters(d, [lunch, plate, dairy, noise], rng)


def screens(d, rng):
    def typing(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(36, 60, 120))
        text(d, x + 128, y + 34, "TYPING RACER", 32, YELLOW, 230)
        text(d, x + 128, y + 84, "the quick brown fox", 26, WHITE, 230, "mm", 0.0)
        d.rectangle([x + 20, y + 150, x + 236, y + 174], fill=(70, 80, 90))
        d.polygon([(x + 90, y + 150), (x + 104, y + 134), (x + 136, y + 134), (x + 150, y + 150), (x + 150, y + 166), (x + 90, y + 166)], fill=RED)
        text(d, x + 128, y + 214, "42 WPM", 34, (130, 240, 130), 200)

    def paper(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(206, 212, 220))
        d.rectangle([x, y, x + 256, y + 26], fill=(40, 90, 180))
        d.rectangle([x + 40, y + 40, x + 216, y + 256], fill=(252, 252, 252))
        text(d, x + 128, y + 62, "My Report", 24, INK, 160)
        scribble(d, rng, x + 54, y + 90, 146, 9, 17, (80, 84, 92), 2)

    def login(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(30, 130, 130))
        d.rectangle([x + 48, y + 72, x + 208, y + 190], fill=(236, 240, 240))
        text(d, x + 128, y + 96, "STUDENT LOGIN", 22, INK, 146)
        for q in range(2):
            d.rectangle([x + 62, y + 116 + q * 32, x + 194, y + 138 + q * 32], fill=WHITE, outline=(140, 150, 150))

    def trail(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(8, 10, 10))
        d.rectangle([x, y + 150, x + 256, y + 190], fill=(50, 170, 60))
        d.pieslice([x + 90, y + 84, x + 170, y + 164], 180, 360, fill=(230, 230, 230))
        d.rectangle([x + 90, y + 124, x + 170, y + 142], fill=(150, 90, 40))
        for cx in (106, 154):
            d.ellipse([x + cx - 13, y + 134, x + cx + 13, y + 160], outline=(230, 200, 150), width=5)
        text(d, x + 128, y + 46, "YOU HAVE DIED", 28, (90, 250, 120), 230, "mm", 0.0)
        text(d, x + 128, y + 222, "of dysentery", 26, (90, 250, 120), 230, "mm", 0.0)
    quarters(d, [typing, paper, login, trail], rng)


def rug(d, rng):
    d.rectangle([0, 0, N, N], fill=(40, 84, 150))
    d.rectangle([22, 22, N - 22, N - 22], fill=(236, 220, 176))
    for k in range(25):
        x, y = 34 + k % 5 * 89.5, 34 + k // 5 * 89.5
        d.rectangle([x, y, x + 84, y + 84], fill=BRIGHT[(k * 3) % 8])
        text(d, x + 42, y + 46, chr(65 + k), 60, WHITE, 70)


def covers(d, rng):
    """Picture books with their covers to the front, in three rows."""
    d.rectangle([0, 0, N, N], fill=(150, 110, 70))
    words = ["The Cat Who", "Blue Whale", "Good Bear", "Up North", "Dig! Dig!", "Moon Soup", "A Bus Ride", "Wild Goose", "Pete Pine", "Lost Sock", "Big Lake", "Sleepy Owl"]
    for k, s in enumerate(words):
        x, y = 8 + k % 4 * 126, 12 + k // 4 * 170
        c = BRIGHT[(k * 5 + 2) % 8]
        d.rectangle([x, y, x + 118, y + 146], fill=c)
        text(d, x + 59, y + 24, s, 24, WHITE, 108)
        e = BRIGHT[(k * 3 + 5) % 8]
        if k % 3 == 0:
            d.ellipse([x + 24, y + 50, x + 94, y + 120], fill=e)
            for px in (46, 72):
                d.ellipse([x + px - 5, y + 74, x + px + 5, y + 84], fill=INK)
        elif k % 3 == 1:
            d.polygon([(x + 12, y + 128), (x + 59, y + 50), (x + 106, y + 128)], fill=e)
        else:
            d.rectangle([x + 20, y + 74, x + 98, y + 114], fill=e)
            for px in (38, 80):
                d.ellipse([x + px - 11, y + 104, x + px + 11, y + 126], fill=INK)
        d.rectangle([x - 4, y + 146, x + 122, y + 158], fill=(116, 80, 48))


def paintings(d, rng):
    """Nine pictures children painted, wet on the rack."""
    for k in range(9):
        x, y = k % 3 * 171, k // 3 * 171
        d.rectangle([x, y, x + 171, y + 171], fill=(90, 94, 98))
        d.rectangle([x + 7, y + 7, x + 163, y + 163], fill=(250, 249, 242))
        for _ in range(7):
            c = BRIGHT[rng.integers(8)]
            x0, y0 = x + rng.uniform(20, 140), y + rng.uniform(20, 140)
            if k % 3 == 0:
                d.line([(x0, y0), (min(max(x0 + rng.uniform(-90, 90), x + 14), x + 156), min(max(y0 + rng.uniform(-90, 90), y + 14), y + 156))], fill=c, width=13)
            elif k % 3 == 1:
                r = rng.uniform(7, 18)
                d.ellipse([x0 - r, y0 - r, x0 + r, y0 + r], fill=c)
            else:
                d.rectangle([x + 14, y + 14 + _ * 21, x + 156, y + 30 + _ * 21], fill=c)


def desktop(d, rng):
    """A desk top that many have sat at."""
    d.rectangle([0, 0, N, N], fill=(206, 178, 134))
    for k in range(60):
        y = rng.uniform(0, N)
        d.line([(0, y), (170, y + rng.uniform(-8, 8)), (340, y + rng.uniform(-8, 8)), (N, y + rng.uniform(-6, 6))], fill=[(196, 166, 122), (214, 188, 146)][k % 2], width=3)
    pen, ink = (92, 88, 92), (40, 60, 140)
    text(d, 104, 90, "J + K", 34, pen, 120, "mm", 0.0)
    d.arc([44, 48, 160, 136], 0, 360, fill=pen, width=3)
    text(d, 380, 70, "BORED", 30, ink, 120, "mm", 0.0)
    text(d, 130, 430, "2+2=5", 28, pen, 120, "mm", 0.0)
    for q in range(3):
        d.line([(320 + q * 30, 380), (320 + q * 30, 470)], fill=ink, width=3)
        d.line([(290, 395 + q * 30), (410, 395 + q * 30)], fill=ink, width=3) if q < 2 else None
    for x, y, s in ((305, 408, "X"), (335, 440, "O"), (366, 410, "X"), (395, 440, "O")):
        text(d, x, y, s, 22, pen, 40, "mm", 0.0)
    d.ellipse([232, 236, 262, 266], fill=(170, 140, 98))
    scribble(d, rng, 210, 180, 90, 1, 10, pen, 2)


def signs(d, rng):
    def boys(d, x, y, rng):
        _sign(d, x, y, "BOYS", NAVY)
        d.ellipse([x + 108, y + 44, x + 148, y + 84], fill=WHITE)
        d.rectangle([x + 100, y + 92, x + 156, y + 146], fill=WHITE)
        for px in (103, 133):
            d.rectangle([x + px, y + 146, x + px + 20, y + 192], fill=WHITE)

    def girls(d, x, y, rng):
        _sign(d, x, y, "GIRLS", (150, 40, 80))
        d.ellipse([x + 108, y + 44, x + 148, y + 84], fill=WHITE)
        d.polygon([(x + 116, y + 92), (x + 140, y + 92), (x + 172, y + 158), (x + 84, y + 158)], fill=WHITE)
        for px in (107, 135):
            d.rectangle([x + px, y + 158, x + px + 14, y + 192], fill=WHITE)

    def drill(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=(250, 250, 246))
        d.rectangle([x, y, x + 256, y + 56], fill=RED)
        text(d, x + 128, y + 30, "FIRE DRILL", 38, WHITE, 230)
        for q, s in enumerate(("Line up at the door", "No talking", "Leave by the gym", "Meet at the flagpole")):
            text(d, x + 16, y + 88 + q * 38, f"{q + 1}. {s}", 24, INK, 226, "lm", 0.0)

    def tornado(d, x, y, rng):
        d.rectangle([x, y, x + 256, y + 256], fill=YELLOW)
        d.rectangle([x + 8, y + 8, x + 248, y + 248], outline=INK, width=6)
        for q in range(6):
            w = 84 - q * 13
            d.ellipse([x + 128 - w + q * 6, y + 30 + q * 20, x + 128 + w + q * 6, y + 52 + q * 20], fill=INK)
            d.ellipse([x + 128 - w + q * 6 + 8, y + 34 + q * 20, x + 128 + w + q * 6 - 8, y + 44 + q * 20], fill=(120, 124, 130))
        text(d, x + 128, y + 196, "TORNADO", 40, INK, 220)
        text(d, x + 128, y + 230, "SHELTER", 34, INK, 220)

    def _sign(d, x, y, s, c):
        d.rectangle([x, y, x + 256, y + 256], fill=c)
        d.rectangle([x + 10, y + 10, x + 246, y + 246], outline=WHITE, width=5)
        text(d, x + 128, y + 220, s, 44, WHITE, 220)
    quarters(d, [boys, girls, drill, tornado], rng)


def instruments(d, rng):
    """Shelves of instrument cases."""
    d.rectangle([0, 0, N, N], fill=(58, 44, 34))
    for r in range(3):
        y1 = 164 + r * 171
        d.rectangle([0, y1, N, y1 + 7], fill=(186, 146, 96))
        x = 8
        while x < N - 60:
            w, h = rng.integers(60, 130), rng.integers(50, 134)
            c = [(30, 30, 34), (44, 40, 38), (70, 40, 28), (34, 44, 66)][rng.integers(4)]
            d.rounded_rectangle([x, y1 - h, x + w, y1], 14, fill=c)
            d.rectangle([x, y1 - h * 0.52, x + w, y1 - h * 0.52 + 3], fill=(16, 16, 18))
            for px in (0.25, 0.75):
                d.rectangle([x + w * px - 5, y1 - h * 0.52 - 6, x + w * px + 5, y1 - h * 0.52 + 9], fill=(206, 196, 150))
            d.arc([x + w * 0.38, y1 - h * 0.52 - 4, x + w * 0.62, y1 - h * 0.52 + 22], 0, 180, fill=(120, 110, 90), width=5)
            d.rectangle([x + w * 0.4, y1 - h + 12, x + w * 0.62, y1 - h + 26], fill=(230, 226, 210))
            x += w + rng.integers(6, 14)


def books(d, rng):
    """Three rows of library books with labels on their backs."""
    d.rectangle([0, 0, N, N], fill=(52, 38, 28))
    pal = [(130, 34, 36), (34, 62, 110), (44, 92, 62), (196, 160, 70), (90, 60, 110), (210, 204, 190), (60, 60, 66), (178, 92, 44), (52, 122, 140)]
    for r in range(3):
        y1 = 164 + r * 171
        x = 3
        while x < N - 8:
            w, h = rng.integers(11, 28), rng.integers(98, 146)
            if rng.random() < 0.05:
                x += w
                continue
            c = pal[rng.integers(9)]
            d.rectangle([x, y1 - h, x + w, y1], fill=c)
            d.line([(x + w, y1 - h), (x + w, y1)], fill=tuple(int(v * 0.6) for v in c), width=2)
            d.rectangle([x + 2, y1 - 34, x + w - 2, y1 - 14], fill=(240, 238, 230))
            d.rectangle([x + 3, y1 - h + 14, x + w - 3, y1 - h + 14 + rng.integers(5, 28)], fill=tuple(min(255, int(v * 1.5 + 30)) for v in c))
            x += w + 1
        d.rectangle([0, y1, N, y1 + 7], fill=(176, 136, 86))


def backpacks(d, rng):
    """Backpacks and coats on their hooks."""
    d.rectangle([0, 0, N, N], fill=(196, 160, 112))
    for k in range(4):
        x = k * 128
        d.rectangle([x, 0, x + 6, N], fill=(150, 116, 74))
        d.rectangle([x + 6, 170, x + 128, 178], fill=(150, 116, 74))
        c, e = BRIGHT[(k * 3 + 1) % 8], BRIGHT[(k * 5 + 4) % 8]
        d.rectangle([x + 20, 30, x + 114, 168], fill=(120, 92, 60))
        d.rectangle([x + 28, 108, x + 104, 166], fill=e)
        d.ellipse([x + 34, 60, x + 74, 110], fill=BRIGHT[(k * 7 + 2) % 8])
        d.rounded_rectangle([x + 24, 236, x + 108, 416], 30, fill=c)
        d.rounded_rectangle([x + 34, 322, x + 98, 402], 12, fill=tuple(int(v * 0.72) for v in c))
        d.line([(x + 38, 338), (x + 94, 338)], fill=(240, 240, 240), width=4)
        d.arc([x + 48, 206, x + 84, 254], 180, 360, fill=INK, width=6)
        d.rectangle([x + 20, 440, x + 60, 500], fill=INK)
        d.rectangle([x + 70, 440, x + 110, 500], fill=INK)
        d.rectangle([x + 20, 488, x + 110, 502], fill=(236, 236, 230))


# name, picture, meters it covers across and up, how rough
PRINTS = [
    ("SC_SLIDE", board_slide, 1, 1, .25), ("SC_SCORE", scoreboard, 1, 1, .20), ("SC_SCREENS", screens, 1, 1, .15),
    ("SC_ABC", board_abc, 1, 1, .20), ("SC_SUMS", board_sums, 1, 1, .20), ("SC_ALGEBRA", board_algebra, 1, 1, .20), ("SC_ESSAY", board_essay, 1, 1, .20), ("SC_CHEM", board_chem, 1, 1, .20), ("SC_CHALK", board_chalk, 1, 1, .80), ("SC_STRIPS", strips, 1, 1, .50),
    ("SC_PIN_KIDS", bulletin_kids, 1, 1, .85), ("SC_PIN_TEENS", bulletin_teens, 1, 1, .85), ("SC_POSTERS_KIDS", posters_kids, 1, 1, .45), ("SC_POSTERS_SCI", posters_science, 1, 1, .45), ("SC_POSTERS_TEENS", posters_teens, 1, 1, .45),
    ("SC_MAPS", maps, 1, 1, .50), ("SC_FLAG", flag, 1, 1, .85), ("SC_TROPHIES", trophies, 1, 1, .25), ("SC_MENUS", menus, 1, 1, .45), ("SC_RUG", rug, 1, 1, .95), ("SC_COVERS", covers, 1, 1, .40), ("SC_PAINTINGS", paintings, 1, 1, .60), ("SC_DESKTOP", desktop, 1, 1, .40),
    ("SC_SIGNS", signs, 1, 1, .45), ("SC_CASES", instruments, 1, 1, .60), ("SC_BOOKS", books, 1, 1, .60), ("SC_BACKPACKS", backpacks, 1, 1, .85),
]
