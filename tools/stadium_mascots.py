"""The mascots of the parody teams, drawn from simple shapes: draw(name, color, other) -> a square picture.

Coordinates run from 0 to 100 in both directions, y down. Used by make_stadium_signs.py."""
import math

from PIL import Image, ImageDraw

BIG = 900                       # drawn at this size, then shrunk
INK = (22, 20, 24)
WHITE = (246, 244, 238)
SKIN = (240, 190, 150)


class Pen:
    def __init__(self, back):
        self.im = Image.new("RGB", (BIG, BIG), back)
        self.d = ImageDraw.Draw(self.im)
        self.w = 2.4

    def s(self, *a):
        return [v * BIG / 100 for v in a]

    def ell(self, x, y, rx, ry=None, fill=WHITE, line=INK, w=None, turn=0):
        ry = rx if ry is None else ry
        w = self.w if w is None else w
        n = 60
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        p = [(x + rx * math.cos(a) * c - ry * math.sin(a) * s, y + rx * math.cos(a) * s + ry * math.sin(a) * c) for a in (2 * math.pi * k / n for k in range(n))]
        self.poly(p, fill, line, w)

    def poly(self, p, fill=WHITE, line=INK, w=None):
        w = self.w if w is None else w
        q = [tuple(self.s(*c)) for c in p]
        if fill is not None:
            self.d.polygon(q, fill=fill)
        if line is not None and w > 0:
            self.path([*p, p[0]], line, w)

    def path(self, p, line=INK, w=None):
        w = self.w if w is None else w
        q = [tuple(self.s(*c)) for c in p]
        r = w * BIG / 200
        self.d.line(q, fill=line, width=max(1, round(2 * r)), joint="curve")
        for x, y in q:
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=line)

    def arc(self, x, y, rx, ry, a0, a1, line=INK, w=None, n=24):
        self.path([(x + rx * math.cos(math.radians(a0 + (a1 - a0) * k / n)), y + ry * math.sin(math.radians(a0 + (a1 - a0) * k / n))) for k in range(n + 1)], line, w)

    def rect(self, x0, y0, x1, y1, fill=WHITE, r=0, line=INK, w=None, turn=0):
        if r <= 0:
            p = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        else:
            p = []
            for cx, cy, a in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
                p += [(cx + r * math.cos(math.radians(a + 15 * k)), cy + r * math.sin(math.radians(a + 15 * k))) for k in range(7)]
        if turn:
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
            p = [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in p]
        self.poly(p, fill, line, w)

    # Faces
    def eyes(self, x, y, gap=16, r=6.5, look=(0, 0), angry=False, sleepy=False, lid=None):
        for k in (-1, 1):
            ex = x + k * gap / 2
            self.ell(ex, y, r, r * 1.15, WHITE, w=1.8)
            self.ell(ex + look[0] * r * 0.4 - k * r * 0.12, y + look[1] * r * 0.4, r * 0.45, r * 0.5, INK, None)
            if sleepy:
                p = [(ex + r * 1.1 * math.cos(math.radians(a)), y + r * 1.25 * math.sin(math.radians(a))) for a in range(180, 361, 15)]
                self.poly(p, lid or (150, 150, 150), w=1.6)
            if angry:
                self.path([(ex - k * r * 1.3, y - r * 0.55), (ex + k * r * 1.2, y - r * 1.75)], INK, 2.8)

    def smile(self, x, y, r=12, deep=0.7, teeth=True):
        p = [(x + r * math.cos(math.radians(a)), y + r * deep * math.sin(math.radians(a))) for a in range(0, 181, 12)]
        self.poly(p, (120, 24, 30))
        if teeth:
            self.poly([(x - r * 0.86, y + 0.6), (x + r * 0.86, y + 0.6), (x + r * 0.74, y + r * deep * 0.34), (x - r * 0.74, y + r * deep * 0.34)], WHITE, None)

    def frown(self, x, y, r=10):
        self.arc(x, y + r * 0.6, r, r * 0.7, 200, 340, INK, 2.8)


def wiener(p, a, b):
    # A hot dog with claws.
    bun = (222, 166, 92)
    p.rect(14, 38, 86, 78, bun, 19)
    p.rect(7, 27, 93, 58, (188, 72, 44), 15)
    p.path([(16, 36), (26, 31), (36, 38), (46, 31), (56, 38), (66, 31), (76, 38), (86, 32)], b, 4.2)
    p.rect(14, 56, 86, 82, bun, 12)
    p.eyes(50, 50, 20, 7, (0, 0.4), True)
    p.smile(50, 63, 13, 0.75)
    p.poly([(41, 63.5), (45, 63.5), (43, 69)], WHITE, w=1)
    p.poly([(55, 63.5), (59, 63.5), (57, 69)], WHITE, w=1)
    for x in (12, 88):
        for k in (-1, 0, 1):
            p.poly([(x + k * 5 - 2, 82), (x + k * 5 + 2, 82), (x + k * 6, 92)], WHITE, w=1.6)


def helmet(p, a, b):
    # A Spartan's helmet that has lost its nerve.
    p.poly([(50 + 40 * math.cos(math.radians(t)), 38 + 33 * math.sin(math.radians(t))) for t in range(180, 361, 10)] + [(78, 42), (50, 24), (22, 42)], (196, 40, 40))
    for k in range(9):
        t = math.radians(190 + 20 * k)
        p.path([(50 + 28 * math.cos(t), 40 + 22 * math.sin(t)), (50 + 38 * math.cos(t), 38 + 31 * math.sin(t))], INK, 1.5)
    p.poly([(24, 46), (30, 28), (50, 20), (70, 28), (76, 46), (74, 88), (58, 92), (56, 62), (44, 62), (42, 92), (26, 88)], a if sum(a) > 120 else (150, 156, 160))
    p.rect(28, 42, 72, 60, INK, 8)
    p.eyes(50, 51, 18, 6.5, (0, 0.8))
    p.rect(47, 40, 53, 66, a if sum(a) > 120 else (150, 156, 160), 2)
    p.ell(80, 56, 4, 6, (120, 190, 235), w=1.6)
    p.poly([(80, 44), (76.6, 53), (83.4, 53)], (120, 190, 235), None)


def chip(p, a, b):
    # A tortilla chip on its way into the dip.
    p.poly([(50, 10), (88, 66), (12, 66)], (236, 184, 84))
    for x, y in ((38, 40), (60, 36), (30, 58), (70, 56), (50, 24)):
        p.ell(x, y, 1.8, fill=(196, 134, 52), line=None)
    p.eyes(50, 42, 17, 6.5, (0, 0.6))
    p.smile(50, 52, 9)
    p.poly([(14, 62), (86, 62), (76, 90), (24, 90)], a)
    p.ell(50, 62, 36, 6.5, (112, 160, 62))
    p.path([(26, 62), (38, 60), (50, 64), (64, 60), (74, 63)], (160, 200, 96), 2.4)
    p.path([(24, 76), (76, 76)], b, 4)


def bronco(p, a, b):
    # A coughing horse.
    brown = (142, 92, 54)
    p.poly([(28, 92), (30, 58), (24, 36), (30, 14), (38, 26), (46, 14), (52, 28), (84, 50), (88, 64), (78, 72), (58, 66), (56, 92)], brown)
    p.poly([(30, 16), (24, 24), (15, 40), (17, 62), (21, 84), (29, 92), (31, 58), (25, 36)], INK)
    p.ell(82, 59, 2.2, 3, INK, None)
    p.ell(50, 42, 6.5, 7.5, WHITE, w=1.8)
    p.ell(51.5, 43.5, 3, fill=INK, line=None)
    p.arc(50, 42, 6.5, 7.5, 180, 360, INK, 3.4)
    p.path([(62, 69), (80, 72)], INK, 2)
    # A thermometer, a scarf.
    p.path([(74, 70), (92, 82)], WHITE, 4.5)
    p.path([(86, 78), (92, 82)], (210, 40, 40), 4)
    p.poly([(27, 76), (58, 76), (58, 88), (27, 88)], b)
    p.poly([(44, 86), (56, 86), (58, 98), (46, 98)], b)


def clog(p, a, b):
    # A wooden shoe with wings.
    for k in range(4):
        p.poly([(34, 50), (12 - k * 1.5, 22 + k * 10), (22, 16 + k * 10), (44, 44)], WHITE)
    p.poly([(20, 54), (34, 46), (50, 50), (66, 46), (84, 36), (94, 40), (88, 62), (76, 78), (34, 82), (20, 74)], (232, 178, 92))
    p.ell(36, 55, 13, 6, (120, 74, 34))
    p.path([(56, 60), (86, 52)], b, 3.5)
    p.eyes(68, 58, 12, 5, (0.6, 0))
    p.smile(70, 67, 7)


def beagle(p, a, b):
    p.ell(50, 48, 25, 29, WHITE)
    p.poly([(26, 36), (38, 18), (48, 22), (46, 46), (30, 54)], (180, 106, 50))
    p.poly([(74, 36), (62, 18), (52, 22), (54, 46), (70, 54)], (180, 106, 50))
    p.ell(20, 50, 10, 25, (110, 62, 32), turn=12)
    p.ell(80, 50, 10, 25, (110, 62, 32), turn=-12)
    p.eyes(50, 42, 19, 5.8, (0, 0.5), sleepy=True, lid=(180, 106, 50))
    p.ell(50, 63, 17, 13, WHITE)
    p.ell(50, 56, 7, 5, INK)
    p.path([(50, 60), (50, 67)])
    p.arc(43, 66, 7, 5, 0, 170)
    p.arc(57, 66, 7, 5, 10, 180)
    p.ell(56, 76, 5, 7.5, (232, 110, 120))
    p.rect(30, 84, 70, 92, a, 3)
    p.ell(50, 92, 5, fill=b if sum(b) < 700 else (230, 190, 60))


def frog(p, a, b):
    g = (96, 158, 62)
    p.ell(50, 60, 38, 26, g)
    for x in (30, 70):
        p.ell(x, 32, 13, fill=g)
        p.ell(x, 31, 8, fill=WHITE)
        p.ell(x, 32, 3.8, 4.4, INK, None)
    p.arc(50, 56, 30, 16, 12, 168, INK, 3)
    p.ell(50, 78, 20, 9, (200, 220, 140))
    for x in (44, 56):
        p.ell(x, 50, 1.6, fill=INK, line=None)
    # Horns of a bull, a ring in the nose.
    p.poly([(18, 28), (6, 20), (8, 6), (13, 16), (24, 21)], WHITE)
    p.poly([(82, 28), (94, 20), (92, 6), (87, 16), (76, 21)], WHITE)
    p.arc(50, 54, 6, 6, -10, 190, b, 2.6)


def worrier(p, a, b):
    # A warrior who bites his nails.
    p.ell(50, 54, 30, 33, SKIN)
    p.poly([(18, 44), (24, 20), (50, 10), (76, 20), (82, 44), (66, 36), (34, 36)], a)
    p.poly([(46, 12), (54, 12), (58, -2), (42, -2)], b)
    p.eyes(50, 50, 22, 8, (0, 0.3))
    p.path([(32, 38), (42, 34)], INK, 3)
    p.path([(68, 38), (58, 34)], INK, 3)
    p.path([(38, 72), (43, 69), (48, 73), (53, 69), (58, 73), (62, 70)], INK, 3)
    for x in (34, 66):
        p.rect(x - 9, 74, x + 9, 92, SKIN, 5)
        for k in (-4.5, 0, 4.5):
            p.path([(x + k, 74), (x + k, 80)], INK, 1.6)
    p.ell(84, 40, 3.4, 5, (120, 190, 235), w=1.6)
    p.ell(14, 52, 3, 4.6, (120, 190, 235), w=1.6)


def glove(p, a, b):
    red = (206, 36, 40)
    p.poly([(26, 78), (20, 48), (24, 26), (42, 14), (64, 16), (80, 32), (82, 56), (72, 78)], red)
    p.ell(28, 50, 12, 18, red, turn=-20)
    p.path([(50, 22), (60, 26), (68, 36)], (240, 130, 130), 3.5)
    p.rect(26, 76, 74, 93, b, 4)
    p.path([(28, 84), (72, 84)], INK, 2)
    p.eyes(56, 44, 18, 6, (0, 0.2), True)
    p.smile(56, 57, 10)


def anchor(p, a, b):
    m = (150, 158, 166)
    p.arc(50, 50, 32, 32, 20, 160, INK, 13)
    p.arc(50, 50, 32, 32, 20, 160, m, 8)
    p.poly([(80, 52), (92, 66), (76, 72)], m)
    p.poly([(20, 52), (8, 66), (24, 72)], m)
    p.rect(44, 28, 56, 84, m, 2)
    p.rect(30, 32, 70, 41, m, 3)
    p.ell(50, 19, 9, fill=None)
    p.ell(50, 19, 9, fill=a, w=5)
    # Fast asleep in a hammock.
    p.ell(50, 54, 15, 14, b)
    p.arc(44, 53, 4, 3, 10, 170, INK, 2.2)
    p.arc(56, 53, 4, 3, 10, 170, INK, 2.2)
    p.ell(50, 61, 2.6, 3.4, INK, None)
    for x, y, r in ((72, 26, 4), (80, 17, 5), (90, 7, 6)):
        p.path([(x - r, y - r), (x + r, y - r), (x - r, y + r), (x + r, y + r)], WHITE, 2.4)


def car(p, a, b):
    p.poly([(6, 66), (12, 48), (28, 44), (38, 28), (68, 28), (80, 44), (94, 50), (95, 68)], a)
    p.poly([(33, 44), (41, 33), (52, 33), (52, 44)], (170, 210, 230))
    p.poly([(56, 44), (56, 33), (66, 33), (75, 44)], (170, 210, 230))
    for x in (27, 75):
        p.ell(x, 68, 11, fill=INK)
        p.ell(x, 68, 5, fill=(190, 192, 196))
    p.poly([(38, 52), (66, 52), (63, 61), (41, 61)], (250, 216, 60))
    p.path([(44, 56.5), (47, 56.5)], INK, 2.4)
    p.path([(51, 56.5), (53, 56.5)], INK, 2.4)
    p.path([(57, 56.5), (60, 56.5)], INK, 2.4)
    p.ell(90, 55, 3, fill=(255, 236, 150))
    p.poly([(44, 28), (50, 10), (66, 14), (60, 28)], (250, 216, 60))
    p.path([(52, 19), (60, 21)], (200, 30, 30), 3)


def lightning(p, a, b):
    p.poly([(58, 4), (22, 52), (44, 54), (34, 96), (80, 42), (56, 40), (72, 6)], (252, 210, 50))
    p.eyes(50, 40, 15, 5.8, (0, 0), True)
    p.smile(50, 51, 7)
    p.path([(14, 20), (24, 28), (18, 34), (28, 42)], WHITE, 2.4)
    p.path([(88, 60), (78, 66), (86, 72), (76, 80)], WHITE, 2.4)


def headset(p, a, b):
    # A husky who asks whether you tried to turn it off and on again.
    p.poly([(22, 40), (22, 10), (42, 24), (58, 24), (78, 10), (78, 40), (82, 58), (64, 86), (50, 92), (36, 86), (18, 58)], (110, 118, 128))
    p.poly([(30, 46), (44, 40), (50, 54), (56, 40), (70, 46), (74, 60), (60, 82), (50, 88), (40, 82), (26, 60)], WHITE, None)
    p.eyes(50, 48, 22, 5.6, (0, 0.2), sleepy=True, lid=(110, 118, 128))
    p.ell(50, 66, 6, 4.4, INK)
    p.arc(50, 70, 9, 7, 20, 160)
    p.arc(50, 42, 37, 36, 180, 360, b, 5)
    p.rect(7, 38, 20, 60, b, 5)
    p.rect(80, 38, 93, 60, b, 5)
    p.path([(86, 60), (82, 78), (64, 82)], b, 3.4)
    p.ell(62, 82, 4, 3, INK)


def log(p, a, b):
    p.rect(18, 34, 88, 74, (140, 90, 50), 6)
    for y in (42, 52, 66):
        p.path([(36, y), (60, y + 1), (84, y - 1)], (100, 60, 32), 1.8)
    p.ell(26, 54, 16, 21, (232, 190, 130))
    p.ell(26, 54, 10, 13, (232, 190, 130), (170, 120, 70), 1.6)
    p.eyes(27, 48, 13, 5, (0.2, 0.4))
    p.path([(18, 62), (22, 60), (26, 63), (30, 60), (34, 62)], INK, 2.4)
    # Shivering.
    for x in (8, 94):
        for k in (-1, 0, 1):
            p.arc(x, 54 + k * 14, 3, 5, 90 if x < 50 else -90, 270 if x < 50 else 90, WHITE, 2.4)
    p.poly([(30, 34), (34, 16), (62, 16), (66, 34)], b)
    p.ell(48, 14, 6, fill=WHITE)


def couch(p, a, b):
    red = a if sum(a) > 150 else (190, 50, 50)
    p.rect(16, 26, 84, 66, red, 8)
    p.rect(8, 44, 24, 80, red, 7)
    p.rect(76, 44, 92, 80, red, 7)
    p.rect(20, 60, 80, 80, red, 4)
    p.path([(50, 62), (50, 79)])
    p.ell(50, 50, 17, 21, (196, 150, 92))
    for x, y in ((42, 62), (58, 64), (60, 38), (40, 36)):
        p.ell(x, y, 1.4, fill=(140, 100, 56), line=None)
    p.eyes(50, 46, 14, 5.4, (0, 0.6), sleepy=True, lid=(196, 150, 92))
    p.arc(50, 56, 7, 4, 10, 170)
    p.rect(64, 56, 74, 60, INK, 1, turn=-20)
    for x in (16, 84):
        p.rect(x - 4, 80, x + 4, 88, (90, 56, 30))


def microphone(p, a, b):
    p.poly([(44, 48), (62, 58), (40, 95), (28, 88)], (70, 72, 80))
    p.ell(60, 34, 24, fill=(176, 180, 188))
    for k in (-14, -5, 4, 13):
        p.arc(60 + k * 0.4, 34 + k * 0.4, 23 - abs(k) * 0.4, 7, 200, 340, (120, 124, 134), 1.6)
    p.poly([(44, 50), (50, 44), (68, 56), (63, 63)], b)
    p.eyes(60, 30, 15, 5.6, (0, 0.3))
    p.smile(60, 40, 8)
    for x, y in ((20, 26), (84, 72), (16, 54)):
        p.ell(x, y, 5, 4, b)
        p.path([(x + 4.6, y), (x + 4.6, y - 14), (x + 10, y - 10)], INK, 2.4)


def olive(p, a, b):
    p.ell(50, 54, 32, 36, (122, 142, 54))
    p.ell(50, 24, 12, 7, (206, 44, 40))
    p.eyes(50, 48, 19, 6.8, (0, -0.4))
    p.ell(50, 66, 9, 7, (90, 24, 30))
    p.poly([(43, 67), (57, 67), (62, 90), (52, 96), (40, 90)], (168, 196, 70))
    p.path([(50, 24), (78, 2)], (222, 190, 120), 3)


def halo(p, a, b):
    p.ell(50, 14, 24, 7, None, (252, 214, 90), 5)
    p.poly([(30, 52), (6, 34), (4, 60), (20, 74)], WHITE)
    p.poly([(70, 52), (94, 34), (96, 60), (80, 74)], WHITE)
    p.ell(50, 56, 27, 30, SKIN)
    p.poly([(24, 48), (30, 28), (50, 24), (70, 28), (76, 48), (62, 38), (40, 40)], (176, 112, 50))
    p.eyes(50, 54, 19, 6, (0.8, 0.2))
    p.path([(40, 72), (50, 70), (60, 74)], INK, 3)
    p.poly([(28, 34), (22, 16), (38, 28)], (206, 40, 40))
    p.poly([(72, 34), (78, 16), (62, 28)], (206, 40, 40))


def cornet(p, a, b):
    y = (240, 190, 60)
    p.path([(18, 50), (70, 50)], INK, 11)
    p.path([(18, 50), (70, 50)], y, 7)
    p.poly([(66, 46), (92, 26), (92, 74), (66, 54)], y)
    p.ell(92, 50, 5, 24, (250, 216, 120))
    p.rect(30, 44, 62, 72, None, 12, INK, 9)
    p.rect(30, 44, 62, 72, None, 12, y, 5)
    for x in (38, 46, 54):
        p.rect(x - 3, 28, x + 3, 60, (220, 224, 228), 1)
        p.ell(x, 26, 4.4, 2.8, WHITE)
    p.rect(10, 45, 18, 55, y, 2)
    # Stripes of a hornet, a sting.
    p.eyes(24, 36, 11, 4.6, (0.4, 0), True)
    p.poly([(8, 46), (8, 54), (-2, 50)], INK)


def outhouse(p, a, b):
    wood = (166, 116, 66)
    p.rect(26, 26, 74, 90, wood)
    for x in (36, 46, 56, 66):
        p.path([(x, 28), (x, 89)], (120, 80, 42), 1.6)
    p.poly([(18, 30), (50, 8), (82, 30)], a)
    p.rect(35, 36, 65, 89, (190, 140, 86))
    p.ell(48, 46, 7, fill=(250, 220, 110))
    p.ell(52, 44.5, 6, fill=(190, 140, 86), line=None)
    p.eyes(50, 62, 14, 4.8, (0, 0.2))
    p.frown(50, 71, 7)
    p.ell(61, 66, 1.8, fill=INK)
    for x in (12, 88):
        p.path([(x, 60), (x + 4, 54), (x - 4, 47), (x + 3, 40)], (150, 190, 80), 2.8)


def buck(p, a, b):
    g = (142, 188, 128)
    p.rect(8, 40, 92, 84, g, 3)
    p.rect(13, 45, 87, 79, None, 2, (70, 120, 70), 1.8)
    p.ell(50, 62, 17, 18, (204, 224, 190))
    p.path([(38, 42), (30, 26), (20, 20)], (150, 100, 56), 4.5)
    p.path([(30, 26), (32, 12)], (150, 100, 56), 4)
    p.path([(62, 42), (70, 26), (80, 20)], (150, 100, 56), 4.5)
    p.path([(70, 26), (68, 12)], (150, 100, 56), 4)
    p.eyes(50, 58, 15, 5.4, (0, 0.6))
    p.frown(50, 68, 7)
    p.ell(38, 68, 2.4, 3.6, (120, 190, 235), w=1.2)
    for x in (20, 80):
        p.path([(x + 4, 56), (x - 4, 56), (x - 4, 62), (x + 4, 62), (x + 4, 68), (x - 4, 68)], (50, 96, 54), 2.2)
        p.path([(x, 53), (x, 71)], (50, 96, 54), 1.8)
    p.path([(92, 40), (78, 58), (84, 64), (72, 84)], INK, 2)


def candy(p, a, b):
    y = (240, 176, 62)
    p.poly([(28, 50), (4, 30), (10, 50), (4, 70)], (252, 226, 160))
    p.poly([(72, 50), (96, 30), (90, 50), (96, 70)], (252, 226, 160))
    p.ell(50, 50, 27, fill=y)
    p.arc(50, 50, 19, 19, 200, 330, (255, 224, 150), 3.4)
    p.eyes(50, 48, 18, 6.2, (0, 0.2))
    p.smile(50, 59, 9)
    # A tam, for the Scots they once were.
    p.poly([(26, 34), (30, 20), (52, 12), (74, 20), (74, 34)], a)
    p.path([(28, 32), (73, 32)], WHITE, 3)
    p.ell(52, 11, 4.5, fill=(206, 40, 40))


def screen(p, a, b):
    p.rect(10, 14, 90, 72, (60, 62, 70), 4)
    p.rect(15, 19, 85, 67, (24, 92, 214), 2)
    p.poly([(42, 72), (58, 72), (62, 86), (38, 86)], (90, 92, 100))
    p.rect(28, 86, 72, 92, (60, 62, 70), 2)
    for x in (30, 44):
        p.path([(x - 3, 29), (x + 3, 35)], WHITE, 3)
        p.path([(x + 3, 29), (x - 3, 35)], WHITE, 3)
    p.arc(37, 49, 10, 7, 200, 340, WHITE, 3)
    for y, w in ((28, 18), (35, 22), (42, 14), (49, 20)):
        p.path([(56, y), (56 + w, y)], WHITE, 2)
    p.path([(22, 60), (60, 60)], WHITE, 2)


def tear(p, a, b):
    drop = [(50, 6)] + [(50 + 30 * math.cos(math.radians(t)), 62 + 30 * math.sin(math.radians(t))) for t in range(-30, 211, 10)]
    p.poly(drop, (108, 180, 232))
    p.arc(50, 62, 22, 22, 120, 170, WHITE, 3.4)
    p.eyes(50, 56, 20, 7, (0, 0.6))
    p.frown(50, 71, 9)
    p.path([(33, 46), (43, 42)], INK, 2.6)
    p.path([(67, 46), (57, 42)], INK, 2.6)
    for x in (16, 84):
        p.ell(x, 76, 3.4, 5.4, (108, 180, 232), w=1.6)


def umbrella(p, a, b):
    y = (238, 196, 60)
    dome = [(50 + 42 * math.cos(math.radians(t)), 48 + 38 * math.sin(math.radians(t))) for t in range(180, 361, 6)]
    p.poly(dome + [(78, 42), (64, 49), (50, 42), (36, 49), (22, 42)], y)
    for x in (22, 36, 64, 78):
        p.path([(50, 10), (x + (4 if x > 50 else -4) * 0, 44)], (180, 136, 30), 1.8)
    p.path([(50, 44), (50, 82), (56, 90), (64, 86)], INK, 6)
    p.path([(50, 44), (50, 82), (56, 90), (64, 86)], (150, 100, 56), 3)
    p.eyes(50, 32, 18, 5.8, (0, 0.8))
    for x, y_ in ((18, 62), (30, 76), (72, 64), (84, 78), (38, 60), (76, 90), (14, 88)):
        p.path([(x, y_), (x - 2.5, y_ + 7)], y, 3)


def _cat(p, fur, stripe, sleepy, mean):
    p.poly([(20, 44), (20, 12), (42, 26)], fur)
    p.poly([(80, 44), (80, 12), (58, 26)], fur)
    p.poly([(24, 34), (24, 19), (36, 27)], (240, 170, 170), None)
    p.poly([(76, 34), (76, 19), (64, 27)], (240, 170, 170), None)
    p.ell(50, 54, 34, 31, fur)
    for x in (-1, 1):
        p.path([(50 + x * 8, 25), (50 + x * 6, 34)], stripe, 3.4)
        p.path([(50 + x * 32, 50), (50 + x * 24, 52)], stripe, 3.4)
        p.path([(50 + x * 30, 62), (50 + x * 23, 62)], stripe, 3.4)
    p.path([(50, 24), (50, 34)], stripe, 3.4)
    p.ell(50, 66, 15, 11, WHITE, None)
    p.eyes(50, 48, 25, 7.8, (0, 0.2), mean, sleepy, fur)
    p.poly([(46, 60), (54, 60), (50, 65)], (232, 110, 120), w=1.6)
    p.arc(45, 66, 5, 4, 0, 170, INK, 2)
    p.arc(55, 66, 5, 4, 10, 180, INK, 2)
    for x in (-1, 1):
        for k in (-4, 1, 6):
            p.path([(50 + x * 18, 65 + k * 0.5), (50 + x * 42, 62 + k * 1.6)], INK, 1.2)


def kitten(p, a, b):
    _cat(p, (246, 146, 50), (60, 34, 22), False, False)
    p.poly([(50, 86), (34, 80), (34, 94)], b if sum(b) > 200 else (240, 90, 90))
    p.poly([(50, 86), (66, 80), (66, 94)], b if sum(b) > 200 else (240, 90, 90))
    p.ell(50, 86, 4, fill=WHITE)


def cat(p, a, b):
    _cat(p, (190, 150, 96), (120, 84, 46), True, False)
    p.rect(66, 74, 90, 92, WHITE, 3)
    p.arc(91, 83, 5, 5, -90, 90, INK, 2.4)
    p.path([(72, 70), (75, 64), (71, 58)], WHITE, 2)
    p.path([(81, 70), (84, 64), (80, 58)], WHITE, 2)


def nightcap(p, a, b):
    p.ell(50, 60, 30, 29, SKIN)
    p.poly([(20, 50), (30, 26), (54, 12), (82, 20), (90, 42), (84, 44), (72, 32), (80, 50), (50, 42)], a if sum(a) > 100 else (60, 90, 160))
    p.path([(22, 50), (50, 43), (79, 50)], WHITE, 7)
    p.ell(87, 46, 6, fill=WHITE)
    p.arc(39, 60, 5.5, 4, 10, 170, INK, 2.6)
    p.arc(61, 60, 5.5, 4, 10, 170, INK, 2.6)
    p.ell(50, 75, 4, 5, (120, 24, 30))
    for x, y, r in ((12, 34, 4), (9, 18, 5)):
        p.path([(x - r, y - r), (x + r, y - r), (x - r, y + r), (x + r, y + r)], WHITE, 2.4)


def nut(p, a, b):
    m = (176, 182, 190)
    p.poly([(50 + 40 * math.cos(math.radians(60 * k + 30)), 50 + 40 * math.sin(math.radians(60 * k + 30))) for k in range(6)], m)
    p.ell(50, 26, 9, 6.5, (60, 62, 70))
    p.arc(50, 50, 33, 33, 150, 250, WHITE, 2.4)
    for k, r in ((-1, 9), (1, 6)):
        p.ell(50 + k * 12, 47, r, fill=WHITE)
        p.ell(50 + k * 12 + k * 2, 47 - k * 2, 2.8, fill=INK, line=None)
    p.smile(50, 60, 14, 0.8)
    p.ell(56, 72, 5, 7, (232, 110, 120))


def loon(p, a, b):
    p.ell(46, 74, 36, 17, (34, 36, 42))
    for x, y in ((30, 70), (40, 76), (52, 70), (62, 78), (24, 78), (48, 82)):
        p.ell(x, y, 1.8, fill=WHITE, line=None)
    p.poly([(44, 66), (44, 40), (60, 40), (62, 68)], (34, 36, 42))
    p.path([(45, 54), (61, 54)], WHITE, 3.4)
    p.ell(54, 30, 16, 15, (34, 60, 50))
    p.poly([(68, 24), (94, 28), (68, 36)], (70, 72, 78))
    p.ell(56, 26, 6.4, fill=WHITE)
    p.ell(57, 26, 3, fill=(214, 40, 40), line=None)
    for k in range(3):
        p.arc(56, 26, 9 + k * 0, 9, 0, 0, INK, 0.1)
    p.path([(40, 14), (36, 4)], b, 2.8)
    p.path([(50, 12), (52, 2)], b, 2.8)
    p.path([(60, 14), (67, 5)], b, 2.8)
    p.path([(6, 88), (20, 84), (34, 88), (48, 84), (62, 88), (76, 84), (92, 88)], (110, 180, 230), 3)


def zit(p, a, b):
    p.ell(50, 54, 35, 35, SKIN)
    for x, y, r in ((30, 40, 4), (70, 72, 4.6), (28, 68, 3.4), (72, 38, 3)):
        p.ell(x, y, r, fill=(226, 90, 84), w=1.4)
        p.ell(x, y - r * 0.2, r * 0.4, fill=WHITE, line=None)
    p.ell(50, 22, 12, 11, (226, 80, 74))
    p.ell(50, 16, 5, 4, (250, 240, 190))
    p.path([(50, 12), (46, 2)], (250, 240, 190), 3)
    p.path([(54, 12), (62, 4)], (250, 240, 190), 3)
    p.eyes(50, 52, 20, 7, (0, -0.8))
    p.path([(40, 72), (46, 69), (54, 72), (61, 69)], INK, 3)


def slug(p, a, b):
    p.poly([(6, 84), (20, 72), (46, 66), (56, 46), (64, 34), (80, 36), (86, 54), (80, 76), (92, 84)], (196, 168, 70))
    p.path([(6, 86), (92, 86)], (190, 220, 200), 4)
    p.path([(66, 36), (60, 16)], INK, 5)
    p.path([(66, 36), (60, 16)], (196, 168, 70), 2.4)
    p.path([(77, 36), (84, 18)], INK, 5)
    p.path([(77, 36), (84, 18)], (196, 168, 70), 2.4)
    for x, y in ((60, 14), (84, 16)):
        p.ell(x, y, 6.4, fill=WHITE)
        p.ell(x + 1, y + 1.6, 2.8, fill=INK, line=None)
    p.arc(74, 54, 8, 6, 20, 160, INK, 2.6)
    p.poly([(58, 38), (84, 38), (85, 45), (56, 45)], b)
    for x in (26, 38, 52):
        p.ell(x, 76, 2.2, fill=(150, 120, 44), line=None)


def bowl(p, a, b):
    p.poly([(12, 50), (88, 50), (74, 84), (26, 84)], a if sum(a) > 160 else (180, 40, 40))
    p.ell(50, 50, 38, 11, WHITE)
    for x, y in ((30, 48), (42, 53), (56, 47), (68, 52), (50, 43)):
        p.ell(x, y, 5, 3.4, (232, 160, 60), w=1.6)
        p.ell(x, y, 1.6, 1.1, WHITE, w=1)
    p.eyes(50, 64, 20, 5.6, (0, 0), True)
    p.smile(50, 72, 9, 0.6)
    p.path([(70, 42), (88, 10)], INK, 6)
    p.path([(70, 42), (88, 10)], (206, 212, 218), 3.2)
    # It is a knife.
    p.poly([(82, 22), (88, 8), (95, 2), (92, 20), (86, 25)], (226, 230, 234))


def burp(p, a, b):
    p.ell(46, 54, 32, 34, SKIN)
    p.poly([(14, 46), (20, 26), (46, 16), (72, 26), (78, 44), (60, 34), (30, 34)], a if sum(a) > 110 else (40, 60, 130))
    p.poly([(68, 40), (92, 38), (94, 45), (72, 46)], a if sum(a) > 110 else (40, 60, 130))
    p.eyes(46, 50, 18, 6, (0.4, -0.2), sleepy=True, lid=SKIN)
    p.ell(50, 71, 9, 8, (110, 24, 30))
    for x, y, r in ((70, 72, 6), (81, 66, 8), (92, 74, 6), (84, 80, 7)):
        p.ell(x, y, r, fill=(170, 206, 90), line=None)
    p.path([(66, 66), (76, 60), (88, 58)], (120, 160, 60), 2.2)


def toe(p, a, b):
    p.poly([(26, 94), (22, 56), (28, 24), (50, 12), (72, 24), (78, 56), (74, 94)], SKIN)
    p.poly([(34, 42), (34, 24), (50, 16), (66, 24), (66, 42), (50, 47)], (250, 226, 200))
    p.path([(66, 26), (74, 12)], (250, 226, 200), 4)
    p.eyes(50, 60, 20, 6.6, (0, -0.4))
    p.path([(40, 76), (50, 73), (60, 77)], INK, 3)
    p.poly([(78, 10), (96, 22), (92, 27), (76, 17)], (180, 186, 194))
    p.poly([(76, 4), (97, 12), (96, 17), (74, 10)], (180, 186, 194))


def handshake(p, a, b):
    p.poly([(0, 40), (22, 34), (50, 44), (66, 58), (56, 72), (26, 64), (0, 66)], SKIN)
    p.poly([(100, 40), (78, 34), (56, 40), (40, 52), (46, 60), (58, 56), (74, 68), (100, 66)], (176, 118, 78))
    for k in range(3):
        p.rect(48 + k * 7, 60 - k * 1.5, 54 + k * 7, 72 - k * 1.5, (176, 118, 78), 3)
    p.rect(0, 34, 14, 70, a)
    p.rect(86, 34, 100, 70, b)
    # And behind their backs: fingers crossed.
    p.path([(46, 28), (52, 8)], INK, 8)
    p.path([(46, 28), (52, 8)], SKIN, 5)
    p.path([(54, 28), (47, 9)], INK, 8)
    p.path([(54, 28), (47, 9)], SKIN, 5)


def pierogi(p, a, b):
    p.poly([(50 + 40 * math.cos(math.radians(t)), 62 + 40 * math.sin(math.radians(t))) for t in range(180, 361, 8)] + [(88, 70), (12, 70)], (244, 220, 168))
    for k in range(9):
        t = math.radians(190 + 20 * k)
        p.ell(50 + 40 * math.cos(t), 62 + 40 * math.sin(t), 5, fill=(250, 232, 190), w=1.8)
    p.eyes(50, 48, 20, 6.4, (0, 0.2))
    p.smile(50, 58, 10)
    p.ell(50, 76, 42, 7, WHITE)
    p.path([(30, 34), (38, 28)], (220, 170, 90), 3)
    p.rect(62, 22, 74, 28, (250, 226, 90), 1, turn=20)


def clover(p, a, b):
    g = (40, 150, 70)
    for x, y in ((36, 36), (64, 36), (36, 62), (64, 62)):
        p.ell(x, y, 16, fill=g)
    p.ell(50, 49, 17, fill=g, line=None)
    p.path([(50, 64), (56, 92)], INK, 6)
    p.path([(50, 64), (56, 92)], g, 3)
    p.eyes(50, 46, 18, 6.2, (0.9, 0))
    p.path([(42, 60), (52, 63), (60, 58)], INK, 3)
    p.rect(34, 8, 66, 26, (30, 100, 50), 2)
    p.path([(24, 27), (76, 27)], INK, 5)
    p.path([(36, 21), (64, 21)], (240, 200, 60), 3)


def cornerstone(p, a, b):
    p.poly([(14, 40), (50, 26), (86, 40), (86, 78), (50, 92), (14, 78)], (190, 188, 178))
    p.path([(14, 40), (50, 54), (86, 40)])
    p.path([(50, 54), (50, 92)])
    for k, (x, y) in enumerate(((26, 60), (40, 66))):
        p.ell(x, y, 5.6, 6, WHITE)
        p.ell(x + 1, y + 0.6, 2.4, fill=INK, line=None)
        p.poly([(x - 6, y - 0.6), (x - 5, y - 6), (x, y - 7), (x + 5, y - 5), (x + 6, y + 0.6)], (190, 188, 178), w=1.6)
    p.arc(33, 74, 6, 4, 30, 170, INK, 2.6)
    p.ell(22, 20, 7, fill=(176, 200, 170), line=None)
    p.ell(32, 12, 9, fill=(176, 200, 170), line=None)
    p.ell(46, 8, 7, fill=(176, 200, 170), line=None)
    p.path([(56, 62), (80, 53)], b, 3)
    p.path([(56, 72), (80, 63)], b, 3)


def nose(p, a, b):
    # A lion with a long nose: the longer, the more he lies.
    for k in range(12):
        t = math.radians(30 * k)
        p.ell(40 + 26 * math.cos(t), 52 + 28 * math.sin(t), 11, fill=(150, 92, 40))
    p.ell(40, 52, 26, 27, (232, 178, 92))
    p.eyes(38, 44, 19, 6.2, (0.9, -0.3))
    p.rect(42, 54, 98, 63, (232, 178, 92), 4.5)
    p.ell(95, 58.5, 4.5, 5.5, INK)
    p.smile(40, 67, 10, 0.6)
    for x in (18, 60):
        p.ell(x, 26, 7, fill=(232, 178, 92))


def ghost(p, a, b):
    p.poly([(50 + 30 * math.cos(math.radians(t)), 40 + 30 * math.sin(math.radians(t))) for t in range(180, 361, 10)]
           + [(80, 86), (70, 78), (60, 88), (50, 78), (40, 88), (30, 78), (20, 86)], WHITE)
    p.ell(39, 40, 5.4, 7.5, INK, None)
    p.ell(61, 40, 5.4, 7.5, INK, None)
    p.ell(50, 57, 6, 8, INK, None)
    p.poly([(20, 48), (2, 32), (2, 44), (8, 48), (4, 56), (20, 62)], (206, 36, 46))
    p.poly([(80, 48), (98, 32), (98, 44), (92, 48), (96, 56), (80, 62)], (206, 36, 46))


def whiff(p, a, b):
    # A griffin that swings and misses.
    y = (226, 166, 62)
    p.poly([(26, 88), (24, 46), (36, 22), (58, 18), (70, 34), (92, 44), (74, 56), (62, 58), (64, 88)], y)
    p.poly([(70, 34), (94, 44), (76, 54), (66, 48)], (250, 206, 90))
    p.poly([(30, 28), (22, 6), (42, 20)], y)
    p.ell(56, 34, 6.4, fill=WHITE)
    p.ell(58, 32, 2.8, fill=INK, line=None)
    for k in range(3):
        p.poly([(28, 52 + k * 10), (4, 44 + k * 12), (8, 58 + k * 10), (28, 64 + k * 9)], WHITE)
    p.path([(60, 74), (92, 66)], INK, 5)
    p.path([(92, 66), (96, 80)], INK, 5)
    p.ell(84, 90, 5, 3, INK)
    p.arc(76, 76, 20, 14, 200, 320, WHITE, 2.4)


def ship(p, a, b):
    p.poly([(4, 60), (22, 60), (70, 38), (92, 30), (86, 52), (60, 76), (16, 80)], (40, 42, 50))
    p.path([(8, 63), (86, 38)], WHITE, 2.4)
    p.poly([(24, 58), (28, 48), (64, 34), (68, 38)], WHITE)
    for x, y in ((36, 44), (47, 39), (58, 34)):
        p.poly([(x - 3, y + 2), (x - 6, y - 15), (x + 2, y - 17), (x + 4, y - 1)], (232, 150, 50))
    p.path([(0, 78), (12, 73), (24, 78), (36, 73), (48, 78), (60, 73), (72, 78), (84, 73), (100, 78)], (110, 180, 230), 5)
    p.poly([(0, 80), (100, 80), (100, 100), (0, 100)], (50, 110, 170), None)
    p.poly([(74, 82), (80, 52), (90, 44), (98, 60), (100, 84)], (220, 240, 250))
    p.eyes(30, 69, 12, 4.4, (1, 0.4))
    p.ell(44, 69, 3, 3.6, WHITE, w=1.4)


def chicken(p, a, b):
    p.ell(50, 56, 31, 33, WHITE)
    for x, y in ((40, 16), (50, 10), (60, 16)):
        p.ell(x, y, 7, 9, (214, 40, 40))
    p.ell(50, 52, 29, 30, WHITE, None)
    p.poly([(42, 52), (58, 52), (50, 66)], (244, 172, 50))
    p.ell(50, 71, 4, 6.5, (214, 40, 40))
    p.eyes(50, 42, 20, 6.6, (0, -0.4))
    p.poly([(22, 84), (78, 84), (72, 98), (28, 98)], b if sum(b) < 640 else (200, 40, 40))
    for x in (34, 50, 66):
        p.path([(x, 86), (x * 0.9 + 5, 97)], WHITE, 3)
    for x in (12, 88):
        p.poly([(x, 86), (x - 6, 74), (x - 1, 77), (x + 1, 64), (x + 6, 76), (x + 5, 86)], (246, 140, 40))


def pillow(p, a, b):
    p.poly([(10, 24), (50, 30), (90, 24), (84, 52), (90, 82), (50, 76), (10, 82), (16, 52)], WHITE)
    for x, y in ((10, 24), (90, 24), (10, 82), (90, 82)):
        p.ell(x, y, 3.4, fill=b)
    p.arc(38, 50, 6, 4, 10, 170, INK, 2.8)
    p.arc(62, 50, 6, 4, 10, 170, INK, 2.8)
    p.ell(50, 62, 4, 5, (120, 24, 30))
    p.path([(66, 88), (92, 58)], INK, 5)
    p.path([(66, 88), (92, 58)], (170, 116, 66), 2.6)
    p.poly([(84, 56), (98, 50), (99, 68), (92, 68)], (190, 196, 204))
    for x, y, r in ((74, 14, 4), (86, 6, 5)):
        p.path([(x - r, y - r), (x + r, y - r), (x - r, y + r), (x + r, y + r)], WHITE, 2.4)


def maple(p, a, b):
    leaf = [(50, 6), (57, 22), (68, 17), (66, 36), (80, 28), (84, 38), (95, 38), (86, 52), (90, 58), (68, 72), (70, 80), (53, 77), (53, 94)]
    p.poly(leaf + [(100 - x, y) for x, y in leaf[::-1][:-1]], (206, 32, 44))
    p.eyes(50, 46, 20, 6.4, (0, 0))
    p.smile(50, 58, 9)
    p.path([(24, 20), (32, 8)], WHITE, 0.1)
    for x, y in ((20, 84), (80, 84), (12, 20), (88, 20)):
        s = 6
        p.poly([(x + (s if k % 2 == 0 else s * 0.42) * math.sin(math.pi * k / 5), y - (s if k % 2 == 0 else s * 0.42) * math.cos(math.pi * k / 5)) for k in range(10)], WHITE, None)


def flake(p, a, b):
    p.poly([(16, 40), (30, 22), (48, 26), (66, 16), (84, 32), (80, 50), (88, 66), (66, 74), (48, 70), (28, 76), (14, 60)], (234, 162, 60))
    for x, y in ((30, 34), (68, 30), (74, 60), (30, 64)):
        p.ell(x, y, 2.4, 1.8, (190, 116, 36), None)
    p.eyes(50, 44, 19, 6.4, (0, 0.8))
    p.frown(50, 57, 8)
    p.path([(0, 84), (14, 78), (28, 84), (42, 78), (56, 84), (70, 78), (84, 84), (100, 78)], WHITE, 6)
    p.poly([(0, 85), (100, 85), (100, 100), (0, 100)], WHITE, None)
    p.ell(82, 78, 3, 5, (120, 190, 235), w=1.6)


def bench(p, a, b):
    wood = (176, 122, 70)
    for y in (34, 44):
        p.rect(8, y, 92, y + 7, wood, 2)
    p.rect(6, 60, 94, 68, wood, 2)
    for x in (16, 84):
        p.path([(x, 32), (x, 90)], (60, 62, 70), 5)
    p.ell(50, 26, 13, 14, SKIN)
    p.poly([(36, 22), (40, 10), (60, 10), (64, 22)], a if sum(a) > 150 else (90, 90, 100))
    p.rect(36, 40, 64, 62, a if sum(a) > 150 else (90, 90, 100), 6)
    p.path([(43, 62), (40, 86)], INK, 7)
    p.path([(57, 62), (60, 86)], INK, 7)
    p.eyes(50, 26, 11, 4, (0.6, 0), sleepy=True, lid=SKIN)
    p.path([(45, 34), (55, 33)], INK, 2)


def mug(p, a, b):
    p.arc(74, 54, 15, 17, -90, 90, INK, 9)
    p.arc(74, 54, 15, 17, -90, 90, (226, 232, 236), 5)
    p.rect(20, 28, 74, 90, (242, 178, 52), 5)
    for x in (30, 64):
        p.path([(x, 44), (x, 84)], (252, 214, 120), 3)
    for x, y, r in ((26, 28, 10), (40, 22, 12), (56, 24, 11), (69, 29, 9)):
        p.ell(x, y, r, fill=WHITE)
    p.poly([(20, 30), (74, 30), (74, 38), (62, 36), (58, 46), (52, 37), (30, 38), (20, 36)], WHITE, None)
    p.eyes(47, 56, 18, 6.2, (0, 0.2), sleepy=True, lid=(242, 178, 52))
    p.smile(47, 68, 10)


def snail(p, a, b):
    p.poly([(6, 82), (14, 72), (60, 70), (74, 44), (88, 44), (92, 58), (84, 80), (78, 86), (10, 88)], (236, 196, 130))
    p.ell(42, 52, 28, fill=a if sum(a) > 160 else (200, 40, 40))
    p.arc(42, 52, 19, 19, 0, 300, INK, 2.6)
    p.arc(44, 52, 10, 10, 60, 400, INK, 2.6)
    p.path([(80, 44), (76, 24)], INK, 3)
    p.path([(87, 45), (92, 26)], INK, 3)
    for x, y in ((76, 22), (92, 24)):
        p.ell(x, y, 5.4, fill=WHITE)
        p.ell(x + 1, y + 0.4, 2.4, fill=INK, line=None)
    p.arc(82, 58, 6, 4, 20, 160, INK, 2.4)
    p.ell(26, 86, 8, fill=INK)
    p.ell(66, 86, 8, fill=INK)
    p.ell(26, 86, 3.4, fill=(200, 204, 208))
    p.ell(66, 86, 3.4, fill=(200, 204, 208))
    p.rect(33, 42, 51, 62, WHITE, 3)
    p.path([(39, 48), (42, 46), (42, 58)], INK, 3)
    p.path([(0, 60), (10, 60)], WHITE, 2.4)
    p.path([(-2, 50), (8, 50)], WHITE, 2.4)


ALL = {f.__name__: f for f in (wiener, helmet, chip, bronco, clog, beagle, frog, worrier, glove, anchor, car, lightning, headset, log, couch, microphone, olive, halo,
                               cornet, outhouse, buck, candy, screen, tear, umbrella, kitten, cat, nightcap, nut, loon, zit, slug, bowl, burp, toe, handshake, pierogi,
                               clover, cornerstone, nose, ghost, whiff, ship, chicken, pillow, maple, flake, bench, mug, snail)}


def draw(name, a, b, back):
    """The mascot on a disc of `back` with a ring of the team's colors."""
    p = Pen(a)
    p.ell(50, 50, 48.5, fill=b, line=None)
    p.ell(50, 50, 45.5, fill=a, line=None)
    p.ell(50, 50, 43, fill=back, line=None)
    q = Pen(back)
    ALL[name](q, a, b)
    # Everything inside the disc.
    small = q.im.resize((round(BIG * 0.70),) * 2, Image.LANCZOS)
    o = round(BIG * 0.15)
    mask = Image.new("L", (BIG, BIG), 0)
    ImageDraw.Draw(mask).ellipse([BIG * 0.075, BIG * 0.075, BIG * 0.925, BIG * 0.925], fill=255)
    whole = Image.new("RGB", (BIG, BIG), back)
    whole.paste(small, (o, o))
    p.im.paste(whole, (0, 0), mask)
    return p.im
