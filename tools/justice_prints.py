"""Pictures for the furniture textures of the police stations, jails and prisons: screens, badges, flags, signs, what hangs on
the walls and what lies on the shelves.

Each one draws on a 512 px canvas (PIL). make_furniture_textures.py puts them on the second page of its sheet."""
import math

from hospital_prints import INK, N, RED, WHITE, lines, text

NAVY, GOLD, STEEL, BUFF = (22, 36, 72), (214, 170, 62), (150, 158, 166), (214, 190, 150)
ORANGE, CORK, SKY, GRASS = (232, 104, 28), (190, 146, 98), (150, 196, 226), (110, 150, 86)
FACE = [(236, 196, 160), (196, 142, 104), (122, 82, 58), (222, 176, 140), (160, 112, 80)]
HAIR = [(40, 30, 26), (92, 60, 36), (60, 58, 58), (150, 110, 60), (22, 20, 22)]


def shade(c, k):
    return tuple(int(min(255, v * k)) for v in c)


def star(d, x, y, r, points, inner, fill, outline=None, width=4, turn=-90.0):
    p = []
    for k in range(points * 2):
        a, q = math.radians(turn + 180.0 / points * k), r if k % 2 == 0 else r * inner
        p.append((x + q * math.cos(a), y + q * math.sin(a)))
    d.polygon(p, fill=fill)
    if outline:
        d.line(p + p[:2], fill=outline, width=width, joint="curve")


def shield(d, x, y, w, h, fill, outline=None, width=8):
    """The outline of a badge, w and h from its middle."""
    p = [(-0.86, -0.72), (-0.44, -0.84), (0, -1.0), (0.44, -0.84), (0.86, -0.72), (1.0, -0.30), (0.88, 0.22), (0.56, 0.66), (0, 1.0), (-0.56, 0.66), (-0.88, 0.22), (-1.0, -0.30)]
    p = [(x + u * w, y + v * h) for u, v in p]
    d.polygon(p, fill=fill)
    if outline:
        d.line(p + p[:2], fill=outline, width=width, joint="curve")


def head(d, x, y, r, who, hat=None):
    """Somebody from the front, shoulders and all."""
    d.ellipse([x - r * 1.5, y + r * 0.9, x + r * 1.5, y + r * 3.2], fill=[(70, 80, 100), (120, 50, 46), (60, 90, 70), (150, 140, 120), (50, 50, 56)][who % 5])
    d.rectangle([x - r * 0.36, y + r * 0.6, x + r * 0.36, y + r * 1.3], fill=shade(FACE[who % 5], 0.85))
    if who % 3 != 2:
        d.ellipse([x - r * 0.98, y - r * 1.26, x + r * 0.98, y + r * 0.6], fill=HAIR[(who * 2 + 1) % 5])
    d.ellipse([x - r * 0.84, y - r * 1.02, x + r * 0.84, y + r * 1.04], fill=FACE[who % 5])
    if who % 2:
        d.chord([x - r * 0.8, y - r * 0.1, x + r * 0.8, y + r * 1.05], 10, 170, fill=HAIR[(who * 2 + 1) % 5])
    for s in (-1, 1):
        d.ellipse([x + s * r * 0.34 - r * 0.1, y - r * 0.22, x + s * r * 0.34 + r * 0.1, y - r * 0.02], fill=(30, 26, 26))
        d.line([(x + s * r * 0.18, y - r * 0.38), (x + s * r * 0.52, y - r * 0.40)], fill=(50, 36, 30), width=max(2, int(r * 0.09)))
    d.line([(x - r * 0.26, y + r * 0.52), (x + r * 0.26, y + r * 0.50)], fill=(130, 60, 54), width=max(2, int(r * 0.1)))
    if hat:
        d.rectangle([x - r * 1.2, y - r * 0.72, x + r * 1.2, y - r * 0.56], fill=hat)
        d.rectangle([x - r * 0.8, y - r * 1.4, x + r * 0.8, y - r * 0.6], fill=hat)


# ------------------------------------------------------------------ screens

def cctv(d, rng):
    """Nine cameras, all a little green."""
    d.rectangle([0, 0, N, N], fill=(8, 10, 12))
    for k in range(9):
        x, y = 4 + k % 3 * 169, 4 + k // 3 * 169
        b, f = (66, 78, 76), (92, 104, 100)
        d.rectangle([x, y, x + 163, y + 163], fill=b)
        if k % 3 == 0:                                                       # a corridor
            d.polygon([(x, y + 163), (x + 163, y + 163), (x + 98, y + 84), (x + 66, y + 84)], fill=f)
            d.polygon([(x, y), (x + 163, y), (x + 98, y + 60), (x + 66, y + 60)], fill=(120, 132, 126))
            d.rectangle([x + 66, y + 60, x + 98, y + 84], fill=(40, 48, 48))
            for q in range(3):
                for s in (0, 1):
                    u = x + 8 + q * 22 if s == 0 else x + 155 - q * 22
                    d.line([(u, y + 24 + q * 14), (u, y + 146 - q * 20)], fill=(40, 48, 48), width=5)
        elif k % 3 == 1:                                                     # a row of cells
            d.rectangle([x, y + 104, x + 163, y + 163], fill=f)
            for q in range(4):
                d.rectangle([x + 6 + q * 40, y + 32, x + 36 + q * 40, y + 104], fill=(36, 44, 44), outline=(130, 140, 136), width=2)
                for w in range(1, 4):
                    d.line([(x + 6 + q * 40 + w * 7, y + 32), (x + 6 + q * 40 + w * 7, y + 104)], fill=(120, 130, 126), width=2)
        else:                                                                # the yard or the lot
            d.rectangle([x, y, x + 163, y + 60], fill=(130, 142, 138))
            d.rectangle([x, y + 60, x + 163, y + 163], fill=(76, 86, 80))
            for q in range(0, 163, 13):
                d.line([(x + q, y + 40), (x + q, y + 76)], fill=(170, 180, 176), width=2)
            d.line([(x, y + 42), (x + 163, y + 42)], fill=(170, 180, 176), width=3)
        if k in (1, 2, 5, 6):
            px, py = x + int(rng.integers(40, 120)), y + int(rng.integers(100, 126))
            d.ellipse([px - 6, py - 30, px + 6, py - 18], fill=(180, 188, 180))
            d.rectangle([px - 8, py - 18, px + 8, py + 6], fill=(150, 160, 152))
            d.rectangle([px - 7, py + 6, px + 7, py + 28], fill=(60, 66, 64))
        text(d, x + 6, y + 12, "CAM %02d" % (k + 1), 15, (220, 240, 224), 90, "lm", 0)
        text(d, x + 158, y + 152, "03:%02d" % (14 + k), 13, (220, 240, 224), 90, "rm", 0)


def streets(d, x0, y0, x1, y1, road, block):
    d.rectangle([x0, y0, x1, y1], fill=block)
    for k in range(9):
        w = 7 if k % 3 == 1 else 3
        u = x0 + (x1 - x0) * (k + 0.4) / 9
        v = y0 + (y1 - y0) * (k + 0.6) / 9
        d.line([(u, y0), (u + 14, y1)], fill=road, width=w)
        d.line([(x0, v), (x1, v - 10)], fill=road, width=w)


def cad(d, rng):
    """What a dispatcher has before them: calls that wait, units, a map."""
    d.rectangle([0, 0, N, N], fill=(14, 18, 28))
    d.rectangle([0, 0, N, 34], fill=(30, 60, 120))
    text(d, 10, 18, "CENTRAL DISPATCH", 22, WHITE, 300, "lm", 0)
    text(d, 502, 18, "PENDING 47", 20, (255, 120, 100), 150, "rm", 0)
    calls = [("P1", "BITING", "MAIN ST"), ("P1", "BITING", "2ND AVE"), ("P1", "ASSAULT", "ELM ST"), ("P1", "UNK TROUBLE", "HOSPITAL"), ("P2", "ALARM", "RIVER RD"), ("P1", "MANY SUBJECTS", "I-75"), ("P3", "WELFARE CHK", "OAK LN"), ("P1", "OFFICER DOWN", "STATE ST")]
    for k, (p, what, where) in enumerate(calls):
        y = 40 + k * 31
        d.rectangle([4, y, 316, y + 27], fill=(120, 24, 30) if p == "P1" else (110, 84, 20) if p == "P2" else (30, 70, 50))
        text(d, 10, y + 15, p, 18, WHITE, 30, "lm", 0)
        text(d, 44, y + 15, what, 18, WHITE, 154, "lm", 0)
        text(d, 312, y + 15, where, 16, (240, 230, 210), 106, "rm", 0)
    streets(d, 322, 40, 508, 286, (90, 100, 124), (28, 34, 48))
    for k in range(7):
        x, y = rng.uniform(336, 494), rng.uniform(56, 270)
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(255, 80, 70) if k % 2 else (90, 170, 255))
    for k in range(12):
        x, y = 4 + k % 4 * 127, 296 + k // 4 * 68
        c = [(40, 120, 70), (170, 40, 40), (60, 66, 80), (170, 120, 30)][int(rng.integers(0, 4))]
        d.rectangle([x, y, x + 122, y + 62], fill=c)
        text(d, x + 61, y + 24, "%dA%d" % (2 + k // 4, 10 + k), 26, WHITE, 100, "mm", 0)
        text(d, x + 61, y + 48, {40: "AVAIL", 170: "NO ANSWER", 60: "OUT"}.get(c[0], "ONSCENE"), 14, WHITE, 110, "mm", 0)


def big_map(d, rng):
    """On the wall of the dispatch room: the whole county."""
    streets(d, 0, 0, N, N, (74, 92, 120), (18, 26, 40))
    p = [(0, 300), (90, 270), (170, 320), (260, 280), (340, 210), (430, 230), (512, 180)]
    d.line(p, fill=(40, 100, 170), width=22, joint="curve")
    d.line([(60, 0), (190, 200), (300, 330), (330, 512)], fill=(214, 170, 60), width=9, joint="curve")
    for k in range(16):
        x, y = rng.uniform(20, 492), rng.uniform(50, 480)
        c = (255, 70, 60) if k % 3 else (80, 190, 255)
        d.ellipse([x - 14, y - 14, x + 14, y + 14], outline=c, width=4)
        d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=c)
    d.rectangle([0, 0, N, 36], fill=(150, 20, 26))
    text(d, 256, 19, "ALL UNITS: STAY IN YOUR VEHICLES", 24, WHITE, 490, "mm", 0)


def doors(d, rng):
    """The board in the control room that opens the doors of a cell block."""
    d.rectangle([0, 0, N, N], fill=(38, 46, 54))
    text(d, 14, 24, "HOUSING UNIT", 28, WHITE, 240, "lm", 0)
    text(d, 498, 24, "DOOR CONTROL", 24, (240, 200, 80), 220, "rm", 0)
    for r in range(4):
        for q in range(8):
            x, y = 12 + q * 62, 52 + r * 82
            is_open = rng.random() < 0.6
            d.rectangle([x, y, x + 54, y + 70], fill=(24, 30, 36), outline=(110, 124, 136), width=2)
            text(d, x + 27, y + 16, "%d%02d" % (r + 1, q + 1), 18, (220, 228, 234), 48, "mm", 0)
            d.ellipse([x + 14, y + 32, x + 40, y + 58], fill=(230, 60, 50) if is_open else (60, 210, 100))
    for k, (s, c) in enumerate((("SALLYPORT", (40, 120, 190)), ("LOCK ALL", (190, 40, 40)), ("INTERCOM", (90, 100, 112)))):
        d.rectangle([12 + k * 166, 392, 166 + k * 166, 450], fill=c, outline=WHITE, width=2)
        text(d, 89 + k * 166, 422, s, 24, WHITE, 140, "mm", 0)
    d.rectangle([12, 462, 500, 502], fill=(120, 24, 24))
    text(d, 256, 483, "FAULT: 19 DOORS UNSECURED", 24, WHITE, 470, "mm", 0)


def prints(d, rng):
    """The fingerprint machine."""
    d.rectangle([0, 0, N, N], fill=(232, 236, 240))
    d.rectangle([0, 0, N, 44], fill=NAVY)
    text(d, 12, 24, "TEN-PRINT CAPTURE", 26, WHITE, 400, "lm", 0)
    for k in range(10):
        x, y = 54 + k % 5 * 101, 134 + k // 5 * 158
        d.rectangle([x - 46, y - 66, x + 46, y + 62], fill=WHITE, outline=(120, 130, 140), width=2)
        if k > 7:
            text(d, x, y, "PLACE", 20, (170, 60, 50), 80, "mm", 0)
            continue
        for q in range(8):
            r = 6 + q * 5
            d.arc([x - r * 0.8, y - r * 1.15, x + r * 0.8, y + r * 1.15], 20 + q * 6 + k * 9, 330 - q * 4 + k * 9, fill=(40, 44, 60), width=3)
        text(d, x, y + 74, ("R", "L")[k // 5] + " " + ("THUMB", "INDEX", "MIDDLE", "RING", "LITTLE")[k % 5], 14, INK, 90, "mm", 0)
    d.rectangle([14, 410, 498, 496], fill=(214, 236, 218))
    text(d, 256, 440, "NO MATCH FOUND", 30, (30, 110, 60), 440, "mm", 0)
    text(d, 256, 474, "sending to state records ...", 20, INK, 440, "mm", 0)


def simulator(d, rng):
    """A street on the screen of the training simulator, one of them comes along it."""
    d.rectangle([0, 0, N, N], fill=(128, 140, 160))
    d.rectangle([0, 0, N, 210], fill=(168, 180, 196))
    for k, (x0, x1, y, c) in enumerate(((0, 150, 70, (120, 74, 60)), (150, 250, 130, (150, 130, 104)), (300, 390, 120, (96, 100, 108)), (390, 512, 40, (134, 90, 70)))):
        d.rectangle([x0, y, x1, 330], fill=c)
        for q in range((x1 - x0) // 34):
            for r in range((290 - y) // 48):
                d.rectangle([x0 + 10 + q * 34, y + 14 + r * 48, x0 + 28 + q * 34, y + 40 + r * 48], fill=(60, 70, 84) if (q + r + k) % 4 else (240, 214, 130))
    d.polygon([(0, 330), (512, 330), (512, 512), (0, 512)], fill=(84, 86, 90))
    d.polygon([(250, 330), (300, 330), (470, 512), (60, 512)], fill=(62, 64, 68))
    for q in range(4):
        d.polygon([(270 - q * 2, 344 + q * 40), (280 + q * 2, 344 + q * 40), (284 + q * 3, 366 + q * 44), (264 - q * 3, 366 + q * 44)], fill=(236, 214, 110))
    d.rectangle([236, 270, 312, 380], fill=(74, 92, 70))                     # it
    d.rectangle([242, 378, 270, 470], fill=(50, 54, 66))
    d.rectangle([278, 378, 306, 470], fill=(50, 54, 66))
    d.ellipse([248, 214, 300, 274], fill=(150, 164, 126))
    for x, s in ((240, -1), (308, 1)):
        d.line([(x, 284), (x + s * 40, 300), (x + s * 34, 350)], fill=(150, 164, 126), width=16, joint="curve")
    for x in (264, 284):
        d.ellipse([x - 5, 236, x + 5, 246], fill=(210, 40, 30))
    d.rectangle([264, 256, 286, 264], fill=(70, 20, 20))
    text(d, 12, 24, "SCENARIO 12", 22, WHITE, 200, "lm", 0)
    text(d, 500, 24, "HITS 0 / 6", 22, (255, 230, 90), 200, "rm", 0)


# ------------------------------------------------------------------ badges and flags

def badge(d, rng):
    """The shield of a city's police."""
    d.rectangle([0, 0, N, N], fill=NAVY)
    shield(d, 256, 262, 208, 232, GOLD, shade(GOLD, 0.6))
    shield(d, 256, 262, 178, 200, shade(GOLD, 1.18), shade(GOLD, 0.72), 4)
    d.ellipse([146, 152, 366, 372], fill=NAVY, outline=shade(GOLD, 0.62), width=6)
    star(d, 256, 262, 96, 5, 0.40, GOLD, shade(GOLD, 0.6))
    d.rounded_rectangle([104, 90, 408, 146], 12, fill=(40, 70, 140), outline=shade(GOLD, 0.6), width=4)
    text(d, 256, 119, "POLICE", 48, WHITE, 280)
    d.rounded_rectangle([140, 376, 372, 420], 10, fill=(40, 70, 140), outline=shade(GOLD, 0.6), width=4)
    text(d, 256, 399, "MICHIGAN", 34, WHITE, 214)


def sheriff(d, rng):
    d.rectangle([0, 0, N, N], fill=(66, 44, 28))
    star(d, 256, 256, 244, 6, 0.58, GOLD, shade(GOLD, 0.58), 8)
    for k in range(6):
        a = math.radians(-90 + k * 60)
        x, y = 256 + 232 * math.cos(a), 256 + 232 * math.sin(a)
        d.ellipse([x - 17, y - 17, x + 17, y + 17], fill=shade(GOLD, 1.2), outline=shade(GOLD, 0.6), width=4)
    d.ellipse([130, 130, 382, 382], fill=(74, 50, 32), outline=shade(GOLD, 1.2), width=9)
    text(d, 256, 200, "SHERIFF", 58, (250, 226, 150), 226)
    d.line([(160, 236), (352, 236)], fill=GOLD, width=4)
    text(d, 256, 276, "COUNTY", 42, (250, 226, 150), 200)
    text(d, 256, 330, "OF MICHIGAN", 26, (250, 226, 150), 170)


def trooper(d, rng):
    d.rectangle([0, 0, N, N], fill=(26, 74, 140))
    shield(d, 256, 262, 196, 226, (232, 236, 240), (180, 146, 60), 12)
    shield(d, 256, 262, 164, 192, (30, 66, 130), (180, 146, 60), 5)
    text(d, 256, 146, "MICHIGAN", 40, (246, 222, 140), 240)
    d.rectangle([150, 184, 362, 324], fill=SKY)                              # the lake, a peninsula, the sun
    d.ellipse([224, 196, 288, 260], fill=(250, 214, 90))
    d.rectangle([150, 252, 362, 324], fill=(60, 120, 180))
    d.polygon([(150, 324), (150, 280), (208, 262), (262, 286), (290, 324)], fill=(70, 120, 70))
    d.rectangle([150, 184, 362, 324], outline=(180, 146, 60), width=4)
    text(d, 256, 358, "STATE", 38, WHITE, 180)
    text(d, 256, 400, "POLICE", 38, WHITE, 140)


def corrections(d, rng):
    d.rectangle([0, 0, N, N], fill=(46, 62, 52))
    d.ellipse([20, 20, 492, 492], fill=(222, 212, 182), outline=(150, 120, 50), width=12)
    d.ellipse([92, 92, 420, 420], fill=(46, 84, 74), outline=(150, 120, 50), width=8)
    for s, y in (("DEPARTMENT OF", 70), ("CORRECTIONS", 446)):
        text(d, 256, y, s, 34, (52, 60, 54), 250)
    d.line([(256, 140), (256, 350)], fill=GOLD, width=12)                    # the scales
    d.line([(150, 182), (362, 182)], fill=GOLD, width=10)
    for x in (150, 362):
        d.line([(x, 182), (x - 38, 286)], fill=GOLD, width=4)
        d.line([(x, 182), (x + 38, 286)], fill=GOLD, width=4)
        d.chord([x - 46, 250, x + 46, 322], 0, 180, fill=GOLD)
    d.rectangle([196, 344, 316, 366], fill=GOLD)
    d.ellipse([240, 124, 272, 156], fill=GOLD)


def flag(d, rng):
    for k in range(13):
        d.rectangle([0, k * N / 13, N, (k + 1) * N / 13], fill=(182, 30, 46) if k % 2 == 0 else (240, 240, 236))
    d.rectangle([0, 0, 205, 7 * N / 13], fill=(40, 46, 96))
    for r in range(9):
        for q in range(6 - r % 2):
            star(d, 18 + (q + 0.5 * (r % 2)) * 34, 20 + r * 29.5, 13, 5, 0.40, WHITE)


def michigan(d, rng):
    """Blue, an elk and a moose hold the shield."""
    d.rectangle([0, 0, N, N], fill=(20, 52, 116))
    for s, c in ((-1, (150, 100, 58)), (1, (108, 74, 48))):
        x = 256 + s * 128
        d.polygon([(x - 24, 390), (x - 14, 250), (x + 14, 214), (x + 32, 250), (x + 24, 390)], fill=c)
        d.ellipse([x - s * 34 - 22, 180, x - s * 34 + 22, 222], fill=c)
        d.line([(x, 250), (x - s * 26, 204)], fill=c, width=26)
        for q in (-1, 0, 1):
            d.line([(x - s * 26, 186), (x - s * 26 + q * 26, 126 + abs(q) * 14)], fill=(214, 190, 140), width=8)
        d.line([(x - s * 6, 270), (x - s * 62, 282)], fill=c, width=16)
    shield(d, 256, 296, 74, 92, (120, 180, 214), GOLD, 7)
    d.polygon([(196, 330), (316, 330), (290, 366), (256, 384), (222, 366)], fill=(80, 130, 80))
    d.ellipse([234, 230, 278, 274], fill=(250, 214, 90))
    d.rectangle([251, 280, 261, 336], fill=(90, 60, 40))
    d.ellipse([222, 112, 290, 180], fill=(120, 80, 46))                       # the eagle
    for s in (-1, 1):
        d.polygon([(256, 142), (256 + s * 100, 96), (256 + s * 84, 150), (256, 172)], fill=(120, 80, 46))
    d.ellipse([243, 92, 269, 120], fill=WHITE)
    d.polygon([(90, 416), (422, 416), (404, 458), (108, 458)], fill=(236, 228, 200))
    text(d, 256, 438, "SI QUAERIS PENINSULAM AMOENAM", 19, (60, 40, 30), 290, "mm", 0)


# ------------------------------------------------------------------ on the walls

def height(d, rng):
    """Feet and inches behind whoever is photographed: from three to seven feet."""
    d.rectangle([0, 0, N, N], fill=(226, 226, 220))
    for k in range(49):
        y = N - k * N / 48
        big = k % 12 == 0
        d.line([(0, y), (N, y)], fill=(30, 34, 40) if big else (120, 126, 132) if k % 6 == 0 else (190, 194, 196), width=6 if big else 3 if k % 6 == 0 else 2)
        if k % 6 == 0 and 0 < k < 48:
            for x, a in ((8, "lm"), (504, "rm")):
                text(d, x, y - 17, "%d'%s" % (3 + k // 12, "" if k % 12 == 0 else " 6\""), 30 if big else 22, INK, 80, a)


def wanted(d, rng):
    d.rectangle([0, 0, N, N], fill=CORK)
    for _ in range(1400):
        x, y = rng.uniform(0, N), rng.uniform(0, N)
        d.point((x, y), fill=shade(CORK, rng.uniform(0.7, 1.2)))
    for k in range(6):
        x, y = 10 + k % 3 * 168, 8 + k // 3 * 252
        d.rectangle([x, y, x + 156, y + 240], fill=[(248, 244, 230), WHITE, (244, 236, 210)][k % 3])
        text(d, x + 78, y + 24, ("WANTED", "MISSING", "WANTED", "HAVE YOU SEEN", "WANTED", "MISSING")[k], 34, RED if k % 2 == 0 else NAVY, 140)
        d.rectangle([x + 28, y + 46, x + 128, y + 158], fill=(196, 204, 210))
        head(d, x + 78, y + 92, 28, k + 1)
        d.rectangle([x, y + 159, x + 156, y + 240], fill=[(248, 244, 230), WHITE, (244, 236, 210)][k % 3])
        for q in range(4):
            d.line([(x + 14, y + 172 + q * 13), (x + 142 - int(rng.integers(0, 46)), y + 172 + q * 13)], fill=(90, 90, 96), width=4)
        if k % 2 == 0:
            text(d, x + 78, y + 228, "REWARD", 18, RED, 120)
        d.ellipse([x + 72, y - 2, x + 84, y + 10], fill=[(210, 40, 40), (40, 90, 190), (240, 190, 40)][k % 3])


def case(d, rng):
    """The detectives' wall: faces, a map, notes, red string between them."""
    d.rectangle([0, 0, N, N], fill=(236, 238, 236))
    streets(d, 176, 150, 344, 320, (150, 154, 160), (222, 226, 214))
    pins = []
    for k, (x, y) in enumerate(((60, 66), (256, 58), (440, 78), (74, 254), (446, 262), (110, 440), (300, 430), (450, 444))):
        w = 46
        d.rectangle([x - w, y - 50, x + w, y + 56], fill=WHITE, outline=(170, 170, 170), width=2)
        if k % 3 == 2:
            for q in range(5):
                d.line([(x - 36, y - 32 + q * 17), (x + 30 - (q * 13) % 24, y - 32 + q * 17)], fill=(70, 80, 100), width=4)
        else:
            d.rectangle([x - w + 6, y - 44, x + w - 6, y + 34], fill=(180, 190, 196))
            head(d, x, y - 14, 17, k)
            d.rectangle([x - w, y + 35, x + w, y + 56], fill=WHITE)
        pins.append((x, y - 44))
    for a, b in ((0, 1), (1, 2), (0, 3), (1, 4), (3, 5), (5, 6), (4, 7), (6, 1), (3, 4), (2, 6)):
        d.line([pins[a], pins[b]], fill=(204, 30, 34), width=5)
    for x, y in pins:
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(204, 30, 34))
    text(d, 260, 348, "WHO BIT WHO?", 38, (30, 60, 150), 190)
    for x, y, c in ((196, 370, (250, 226, 90)), (344, 372, (250, 160, 190))):
        d.rectangle([x, y, x + 44, y + 40], fill=c)


def roster(d, rng):
    d.rectangle([0, 0, N, N], fill=(246, 248, 248))
    text(d, 16, 32, "SHIFT ROSTER", 42, NAVY, 330, "lm")
    text(d, 498, 32, "NIGHTS", 34, RED, 130, "rm")
    for x in (16, 150, 316, 410, 498):
        d.line([(x, 60), (x, 470)], fill=INK, width=3)
    names = ["KOWALSKI", "NGUYEN", "VAN DYK", "WASHINGTON", "HAKALA", "GARCIA", "MILLER", "HADDAD", "O'BRIEN"]
    for k in range(10):
        y = 60 + k * 41
        d.line([(16, y), (498, y)], fill=INK, width=3)
        if k == 0:
            for x, s in ((82, "UNIT"), (233, "NAME"), (363, "CAR"), (454, "OUT")):
                text(d, x, y + 21, s, 22, INK, 90, "mm")
            continue
        text(d, 82, y + 21, "2A%d" % (10 + k), 26, (30, 60, 150), 110, "mm", 0)
        text(d, 233, y + 21, names[k - 1], 26, (30, 60, 150), 156, "mm", 0)
        text(d, 363, y + 21, str(int(rng.integers(310, 399))), 26, (30, 60, 150), 80, "mm", 0)
        text(d, 454, y + 21, ("SICK", "??", "SICK", "BIT")[int(rng.integers(0, 4))], 24, RED, 76, "mm", 0)
        if k % 3 == 0:
            d.line([(154, y + 24), (312, y + 16)], fill=RED, width=5)
    text(d, 256, 492, "STAY TOGETHER. CHECK YOUR RADIOS.", 22, RED, 480, "mm", 0)


def signs(d, rng):
    """Four in one: no weapons, no phones, one at a time, sally port."""
    what = [("NO WEAPONS", "beyond this point", RED), ("ALL VISITORS", "will be searched", (30, 80, 160)), ("STOP", "wait for the buzzer", RED), ("AUTHORIZED", "personnel only", INK)]
    for k, (big, small, c) in enumerate(what):
        x, y = k % 2 * 256, k // 2 * 256
        d.rectangle([x, y, x + 255, y + 255], fill=(250, 250, 246))
        d.rectangle([x + 5, y + 5, x + 250, y + 250], outline=c, width=7)
        if k == 0:
            d.rectangle([x + 84, y + 48, x + 184, y + 72], fill=INK)
            d.polygon([(x + 84, y + 70), (x + 116, y + 70), (x + 104, y + 124), (x + 74, y + 124)], fill=INK)
            d.ellipse([x + 60, y + 18, x + 196, y + 154], outline=RED, width=13)
            d.line([(x + 82, y + 40), (x + 174, y + 132)], fill=RED, width=13)
        elif k == 1:
            d.rectangle([x + 88, y + 30, x + 98, y + 148], fill=c)
            d.rectangle([x + 158, y + 30, x + 168, y + 148], fill=c)
            d.rectangle([x + 88, y + 24, x + 168, y + 36], fill=c)
            d.ellipse([x + 116, y + 50, x + 140, y + 74], fill=INK)
            d.rectangle([x + 112, y + 76, x + 144, y + 146], fill=INK)
        elif k == 2:
            star(d, x + 128, y + 86, 72, 8, 0.93, RED, turn=22.5)
            text(d, x + 128, y + 87, "STOP", 42, WHITE, 116)
        else:
            d.ellipse([x + 100, y + 26, x + 156, y + 82], fill=INK)
            d.chord([x + 72, y + 84, x + 184, y + 214], 180, 360, fill=INK)
        text(d, x + 128, y + 182, big, 38, c, 220)
        text(d, x + 128, y + 220, small, 24, INK, 220, "mm", 0)


def rules(d, rng):
    d.rectangle([0, 0, N, N], fill=(244, 240, 222))
    d.rectangle([0, 0, N, 66], fill=INK)
    text(d, 256, 35, "INMATE RULES", 44, WHITE)
    lines(d, 24, 100, ["1. Make your bunk by 6:00.", "2. Stand for every count.", "3. No talking after lights out.", "4. Shirts tucked in at chow.", "5. Nothing on the bars or vents.", "6. No trading, no gambling.",
                       "7. Ten minutes on the phone.", "8. Keep your ID on you.", "9. No biting."], 29, INK, 1.42)
    text(d, 256, 484, "BY ORDER OF THE WARDEN", 24, RED, 470)


def visit(d, rng):
    d.rectangle([0, 0, N, N], fill=(228, 236, 242))
    d.rectangle([0, 0, N, 72], fill=(30, 80, 160))
    text(d, 256, 38, "VISITING HOURS", 44, WHITE)
    for k, (a, b) in enumerate((("MON", "closed"), ("TUE", "1 pm to 8 pm"), ("WED", "closed"), ("THU", "1 pm to 8 pm"), ("FRI", "closed"), ("SAT", "9 am to 5 pm"), ("SUN", "9 am to 5 pm"))):
        y = 104 + k * 41
        d.rectangle([20, y - 18, 492, y + 18], fill=(250, 250, 250) if k % 2 else (214, 226, 236))
        text(d, 36, y + 1, a, 28, INK, 90, "lm")
        text(d, 480, y + 1, b, 26, (150, 50, 46) if b == "closed" else (40, 110, 60), 260, "rm", 0)
    d.rectangle([20, 402, 492, 492], fill=(190, 36, 34))
    text(d, 256, 430, "ALL VISITS CANCELED", 34, WHITE, 440)
    text(d, 256, 468, "until further notice", 26, WHITE, 440, "mm", 0)


def rights(d, rng):
    """What they have to say to you."""
    d.rectangle([0, 0, N, N], fill=(250, 248, 240))
    d.rectangle([14, 14, 498, 498], outline=NAVY, width=6)
    text(d, 256, 56, "YOUR RIGHTS", 50, NAVY)
    lines(d, 36, 116, ["You have the right to remain", "silent. Anything you say can", "be used against you in court.", "You have the right to a lawyer.", "If you can't afford one, one", "will be appointed for you."], 28, INK, 1.4, 440)
    d.line([(40, 366), (472, 366)], fill=NAVY, width=3)
    text(d, 256, 398, "Tiene derecho a guardar silencio", 24, INK, 440, "mm", 0)
    for y in (446, 476):
        d.line([(60, y), (452, y)], fill=(120, 120, 124), width=3)


def photos(d, rng):
    """What somebody has stuck to the wall over their bunk."""
    d.rectangle([0, 0, N, N], fill=(214, 206, 188))
    d.rectangle([20, 24, 196, 220], fill=WHITE)                              # a month, days crossed out
    d.rectangle([20, 24, 196, 60], fill=(180, 50, 46))
    text(d, 108, 43, "OCTOBER", 26, WHITE, 160, "mm", 0)
    for k in range(31):
        x, y = 28 + k % 7 * 24, 68 + k // 7 * 29
        d.rectangle([x, y, x + 20, y + 24], outline=(120, 120, 124), width=1)
        if k < 23:
            d.line([(x + 3, y + 3), (x + 17, y + 21)], fill=RED, width=3)
            d.line([(x + 17, y + 3), (x + 3, y + 21)], fill=RED, width=3)
    for k, (x, y) in enumerate(((226, 20), (376, 46), (30, 250), (190, 262))):      # family
        d.rectangle([x, y, x + 116, y + 140], fill=(250, 250, 246), outline=(190, 186, 176), width=2)
        d.rectangle([x + 8, y + 8, x + 108, y + 108], fill=(SKY, (240, 200, 150), GRASS, (190, 180, 210))[k])
        for q in range(1 + k % 3):
            head(d, x + 58 + (q - (k % 3) * 0.5) * 34, y + 54, 17, k * 2 + q)
        d.rectangle([x + 2, y + 109, x + 114, y + 138], fill=(250, 250, 246))
        d.line([(x + 20, y + 124), (x + 90, y + 122)], fill=(60, 70, 140), width=4)
    d.rectangle([332, 220, 492, 344], fill=WHITE)                            # a child's drawing
    d.rectangle([332, 320, 492, 344], fill=(120, 200, 90))
    d.polygon([(356, 270), (396, 236), (436, 270)], fill=(220, 60, 50))
    d.rectangle([364, 270, 428, 322], fill=(250, 210, 90))
    d.ellipse([446, 230, 480, 264], fill=(255, 220, 60))
    text(d, 412, 334, "I miss you dad", 18, INK, 150, "mm", 0)
    d.rectangle([330, 366, 490, 494], fill=(40, 70, 130))                    # a pennant, a card
    d.ellipse([372, 384, 448, 460], fill=(240, 240, 236))
    text(d, 410, 424, "D", 62, (40, 70, 130), 60)
    d.rectangle([24, 416, 168, 494], fill=(250, 236, 150))
    lines(d, 34, 436, ["Out in", "2031"], 28, INK, 1.2, 120)
    d.rectangle([190, 420, 306, 494], fill=(236, 230, 214))
    for q in range(5):
        d.line([(200, 434 + q * 12), (294 - q * 9 % 30, 434 + q * 12)], fill=(60, 60, 110), width=3)


def tally(d, rng):
    """Days, scratched into the paint."""
    c, ink = (206, 200, 180), (112, 104, 88)
    d.rectangle([0, 0, N, N], fill=c)
    for _ in range(500):
        x, y = rng.uniform(0, N), rng.uniform(0, N)
        d.line([(x, y), (x + rng.uniform(-8, 8), y + rng.uniform(-3, 3))], fill=shade(c, rng.uniform(0.9, 1.05)), width=2)
    for r in range(6):
        for q in range(7):
            x, y = 24 + q * 68 + rng.uniform(-3, 3), 26 + r * 58 + rng.uniform(-3, 3)
            if r == 5 and q > 2:
                break
            for k in range(4):
                d.line([(x + k * 11, y), (x + k * 11 + rng.uniform(-3, 3), y + 40)], fill=ink, width=4)
            d.line([(x - 6, y + 34), (x + 42, y + 5)], fill=ink, width=4)
    text(d, 366, 342, "RAY WAS HERE", 38, ink, 250, "mm", 0)
    text(d, 150, 412, "JACKTOWN 1987", 34, ink, 260, "mm", 0)
    text(d, 350, 470, "THEY WON'T DIE", 40, (110, 40, 34), 300)


# ------------------------------------------------------------------ on the shelves

def boxes(d, rng):
    """Evidence in cartons, each with its label."""
    d.rectangle([0, 0, N, N], fill=(70, 74, 78))
    for r in range(3):
        for q in range(3):
            x, y = 6 + q * 169, 8 + r * 171
            c = shade((196, 158, 108), rng.uniform(0.86, 1.08))
            d.rectangle([x, y + 8, x + 162, y + 156], fill=c)
            d.rectangle([x - 2, y + 4, x + 164, y + 36], fill=shade(c, 0.9))
            d.rectangle([x, y + 36, x + 162, y + 39], fill=shade(c, 0.6))
            d.rectangle([x + 26, y + 50, x + 136, y + 132], fill=WHITE)
            d.rectangle([x + 26, y + 50, x + 136, y + 72], fill=(196, 36, 36))
            text(d, x + 81, y + 62, "EVIDENCE", 19, WHITE, 100, "mm", 0)
            text(d, x + 81, y + 89, "%d-%04d" % (rng.integers(9, 27), rng.integers(100, 9000)), 22, INK, 100, "mm", 0)
            for k in range(20):
                d.rectangle([x + 34 + k * 5, y + 106, x + 36 + k * 5 + k * 7 % 3, y + 126], fill=INK)
        d.rectangle([0, r * 171 + 164, N, r * 171 + 171], fill=(120, 126, 132))


def bags(d, rng):
    """Small things in sealed bags."""
    d.rectangle([0, 0, N, N], fill=(178, 184, 188))
    for r in range(3):
        for q in range(4):
            x, y = 5 + q * 127, 5 + r * 170
            d.rounded_rectangle([x, y, x + 118, y + 158], 6, fill=(222, 228, 230), outline=(150, 156, 160), width=2)
            d.rectangle([x, y, x + 118, y + 20], fill=(214, 60, 46))
            text(d, x + 59, y + 11, "EVIDENCE", 14, WHITE, 100, "mm", 0)
            d.rectangle([x + 8, y + 26, x + 110, y + 62], fill=WHITE)
            for k in range(3):
                d.line([(x + 14, y + 34 + k * 10), (x + 100 - k * 14, y + 34 + k * 10)], fill=(80, 84, 96), width=3)
            c, k = (x + 59, y + 110), (r * 4 + q) % 6
            if k == 0:                                                       # a pistol
                d.rectangle([c[0] - 36, c[1] - 16, c[0] + 36, c[1] - 2], fill=(44, 46, 50))
                d.polygon([(c[0] + 12, c[1] - 4), (c[0] + 34, c[1] - 4), (c[0] + 42, c[1] + 32), (c[0] + 22, c[1] + 32)], fill=(44, 46, 50))
            elif k == 1:                                                     # a knife
                d.polygon([(c[0] - 40, c[1] + 4), (c[0] + 6, c[1] - 12), (c[0] + 6, c[1] + 6)], fill=(170, 178, 184))
                d.rectangle([c[0] + 6, c[1] - 12, c[0] + 42, c[1] + 4], fill=(70, 44, 30))
            elif k == 2:                                                     # money
                for w in range(4):
                    d.rectangle([c[0] - 34, c[1] - 20 + w * 11, c[0] + 34, c[1] - 11 + w * 11], fill=(120, 160, 112), outline=(70, 110, 70))
            elif k == 3:                                                     # a phone
                d.rounded_rectangle([c[0] - 18, c[1] - 34, c[0] + 18, c[1] + 34], 6, fill=(34, 36, 42))
                d.rectangle([c[0] - 14, c[1] - 26, c[0] + 14, c[1] + 24], fill=(70, 90, 120))
            elif k == 4:                                                     # keys
                for w in range(3):
                    d.line([(c[0], c[1] - 18), (c[0] - 22 + w * 22, c[1] + 28)], fill=(190, 160, 70), width=8)
                d.ellipse([c[0] - 16, c[1] - 34, c[0] + 16, c[1] - 2], outline=(150, 156, 160), width=5)
            else:                                                            # something that grows
                d.ellipse([c[0] - 34, c[1] - 26, c[0] + 34, c[1] + 28], fill=(90, 120, 60))
                for _ in range(16):
                    px, py = c[0] + rng.uniform(-26, 26), c[1] + rng.uniform(-18, 20)
                    d.ellipse([px - 7, py - 7, px + 7, py + 7], fill=(120, 150, 74))


def target(d, rng):
    d.rectangle([0, 0, N, N], fill=(236, 230, 210))
    c = (40, 44, 52)
    d.ellipse([190, 40, 322, 200], fill=c)
    d.rectangle([222, 170, 290, 230], fill=c)
    d.polygon([(70, 500), (82, 270), (150, 214), (362, 214), (430, 270), (442, 500)], fill=c)
    for k, r in enumerate((130, 92, 56, 22)):
        d.ellipse([256 - r, 356 - r * 1.1, 256 + r, 356 + r * 1.1], outline=(210, 206, 190), width=3)
        text(d, 256 + r - 14, 356, str(7 + k), 20, (210, 206, 190), 30, "mm", 0)
    for _ in range(17):
        x, y = rng.normal(256, 50), rng.normal(330, 74)
        d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(236, 230, 210), outline=(150, 146, 130), width=2)


def plates(d, rng):
    """License plates, made in prison."""
    d.rectangle([0, 0, N, N], fill=(90, 94, 98))
    letters = "ABCDEFGHJKLMNPRSTVWXYZ"
    for r in range(4):
        for q in range(2):
            x, y = 6 + q * 253, 5 + r * 127
            d.rounded_rectangle([x, y, x + 246, y + 118], 12, fill=[(246, 246, 244), (30, 70, 140), (246, 246, 244), (40, 44, 50)][(r + q) % 4], outline=(170, 176, 180), width=4)
            c, e = [((30, 60, 130), (30, 60, 130)), ((250, 214, 90), WHITE), ((30, 60, 130), (30, 60, 130)), ((246, 246, 244), WHITE)][(r + q) % 4]
            text(d, x + 123, y + 20, "MICHIGAN", 24, e, 180, "mm")
            text(d, x + 123, y + 66, "".join(letters[int(rng.integers(0, 22))] for _ in range(3)) + " %04d" % rng.integers(0, 9999), 54, c, 220, "mm")
            text(d, x + 123, y + 104, "GREAT LAKES", 16, e, 180, "mm", 0)


def keys(d, rng):
    d.rectangle([0, 0, N, N], fill=(84, 96, 104))
    d.rectangle([0, 0, N, 40], fill=(50, 58, 64))
    text(d, 256, 21, "KEY CONTROL", 28, WHITE, 400, "mm", 0)
    for r in range(5):
        for q in range(8):
            x, y = 32 + q * 64, 62 + r * 92
            text(d, x, y, str(r * 8 + q + 1), 18, (236, 230, 200), 40, "mm", 0)
            d.ellipse([x - 5, y + 12, x + 5, y + 22], fill=(210, 214, 218))
            if rng.random() < 0.72:
                d.ellipse([x - 13, y + 18, x + 13, y + 44], outline=(190, 196, 200), width=4)
                for w in range(2 + (q + r) % 2):
                    u = x - 10 + w * 10
                    d.line([(u, y + 42), (u + (w - 1) * 3, y + 72)], fill=[(200, 164, 74), (186, 192, 196)][(q + w) % 2], width=7)
            else:
                d.ellipse([x - 12, y + 18, x + 12, y + 42], fill=(196, 60, 46))


def shadows(d, rng):
    """The tools of a prison's workshop, each over its painted outline: what is missing shows."""
    d.rectangle([0, 0, N, N], fill=(238, 214, 90))
    red, dark, steel = (196, 40, 34), (50, 52, 56), (182, 188, 194)
    for k in range(12):
        x, y = 66 + k % 4 * 127, 88 + k // 4 * 168
        gone = k in (2, 7, 9)
        a, b = (red, red) if gone else (steel, dark)
        kind = k % 4
        if kind == 0:                                                        # a hammer
            d.rectangle([x - 7, y - 40, x + 7, y + 64], fill=red if gone else (150, 100, 56))
            d.rounded_rectangle([x - 38, y - 60, x + 34, y - 34], 6, fill=b)
        elif kind == 1:                                                      # a wrench
            d.rectangle([x - 9, y - 40, x + 9, y + 56], fill=a)
            for v in (-50, 60):
                d.ellipse([x - 22, y + v - 20, x + 22, y + v + 20], fill=a)
                d.rectangle([x - 8, y + v - 22 if v < 0 else y + v, x + 8, y + v if v < 0 else y + v + 24], fill=(238, 214, 90))
        elif kind == 2:                                                      # pliers
            for s in (-1, 1):
                d.line([(x, y - 14), (x + s * 20, y + 64)], fill=red, width=15)
                d.line([(x, y - 14), (x + s * 9, y - 62)], fill=a, width=15)
        else:                                                                # a saw
            d.polygon([(x - 50, y - 26), (x + 26, y - 44), (x + 26, y + 6)], fill=a)
            d.rounded_rectangle([x + 20, y - 50, x + 52, y + 14], 10, fill=red if gone else (150, 100, 56))
        text(d, x, y + 78, "#%d" % (k + 1), 17, dark, 60, "mm", 0)


def jumpsuits(d, rng):
    """Folded, by size."""
    d.rectangle([0, 0, N, N], fill=(150, 156, 160))
    for r in range(3):
        for q in range(4):
            y, x = r * 171 + 160, 6 + q * 127
            c = [ORANGE, ORANGE, (54, 78, 116), ORANGE][(r + q * 2) % 4] if r < 2 else (214, 210, 196)
            for k in range(int(rng.integers(4, 7))):
                d.rounded_rectangle([x, y - 22, x + 116 - int(rng.integers(0, 7)), y - 1], 9, fill=shade(c, 1.0 - 0.05 * (k % 2)), outline=shade(c, 0.72), width=2)
                y -= 23
        d.rectangle([0, r * 171 + 160, N, r * 171 + 171], fill=(96, 102, 108))
        for q in range(4):
            text(d, 64 + q * 127, r * 171 + 166, ("M", "L", "XL", "3XL")[q], 13, WHITE, 60, "mm", 0)


# name, picture, meters it covers across and up, how rough. Up to the simulator they glow.
PRINTS = [
    ("PD_CCTV", cctv, 1, 1, .15), ("PD_CAD", cad, 1, 1, .15), ("PD_MAP", big_map, 1, 1, .15), ("PD_DOORS", doors, 1, 1, .20), ("PD_PRINTS", prints, 1, 1, .20), ("PD_SIM", simulator, 1, 1, .50),
    ("PD_BADGE", badge, 1, 1, .35), ("PD_STAR", sheriff, 1, 1, .35), ("PD_TROOPER", trooper, 1, 1, .35), ("PD_SEAL", corrections, 1, 1, .45), ("PD_FLAG", flag, 1, 1, .85), ("PD_MICHIGAN", michigan, 1, 1, .85),
    ("PD_HEIGHT", height, 1, 1, .50), ("PD_WANTED", wanted, 1, 1, .70), ("PD_CASE", case, 1, 1, .50), ("PD_ROSTER", roster, 1, 1, .25), ("PD_SIGNS", signs, 1, 1, .40), ("PD_RULES", rules, 1, 1, .60),
    ("PD_VISIT", visit, 1, 1, .45), ("PD_RIGHTS", rights, 1, 1, .55), ("PD_PHOTOS", photos, 1, 1, .70), ("PD_TALLY", tally, 1, 1, .60), ("PD_BOXES", boxes, 1, 1, .85), ("PD_BAGS", bags, 1, 1, .35),
    ("PD_TARGET", target, 1, 1, .80), ("PD_PLATES", plates, 1, 1, .35), ("PD_KEYS", keys, 1, 1, .45), ("PD_SHADOWS", shadows, 1, 1, .45), ("PD_SUITS", jumpsuits, 1, 1, .90),
]
