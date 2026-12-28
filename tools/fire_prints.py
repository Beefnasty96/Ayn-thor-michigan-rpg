"""Pictures for the furniture textures of the fire stations: badges, boards, posters, maps, patches, hoses and diamond plate.

Each one draws on a 512 px canvas (PIL). make_furniture_textures.py puts them on the second page of its sheet."""
import math

from hospital_prints import INK, N, WHITE, lines, text
from justice_prints import CORK, GOLD, NAVY, STEEL, head, shade, star, streets

FIRE, DEEP, CREAM, SMOKE = (190, 28, 24), (120, 16, 18), (246, 236, 208), (52, 54, 60)
FLAME, YELLOW, LIME, TAN = (240, 120, 24), (250, 206, 56), (206, 220, 40), (206, 176, 116)
GRASS, SKY, BROWN, SILVER = (74, 120, 62), (150, 196, 226), (112, 72, 42), (190, 196, 202)


def board(d, back, frame=(120, 84, 50), w=14):
    d.rectangle([0, 0, N, N], fill=frame)
    d.rectangle([w, w, N - w, N - w], fill=back)


def cross(d, x, y, r, fill, rim, inner=None):
    """The cross of the fire service: four arms that widen outward, with round ends."""
    for k, c in ((1.0, rim), (0.90, fill)):
        for q in range(4):
            a = math.radians(q * 90)
            p = []
            for u, v in ((0.16, -0.10), (0.30, -0.20), (0.70, -0.42), (0.86, -0.40), (0.97, -0.20), (1.0, 0.0), (0.97, 0.20), (0.86, 0.40), (0.70, 0.42), (0.30, 0.20), (0.16, 0.10)):
                u, v = (u - 0.5) * (0.90 + 0.10 * k) * (1 if k == 1.0 else 0.97) + 0.5, v * k
                p.append((x + r * (u * math.cos(a) - v * math.sin(a)), y + r * (u * math.sin(a) + v * math.cos(a))))
            d.polygon(p, fill=c)
    d.ellipse([x - r * 0.40, y - r * 0.40, x + r * 0.40, y + r * 0.40], fill=rim)
    d.ellipse([x - r * 0.35, y - r * 0.35, x + r * 0.35, y + r * 0.35], fill=inner or CREAM)


def axe(d, x, y, r, turn, wood=BROWN, steel=SILVER, edge=FIRE):
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    at = lambda u, v: (x + r * (u * c - v * s), y + r * (u * s + v * c))  # noqa: E731
    d.line([at(0, 1), at(0, -0.95)], fill=wood, width=max(3, int(r * 0.11)))
    d.polygon([at(-0.06, -0.92), at(0.10, -0.95), at(0.44, -1.06), at(0.50, -0.78), at(0.44, -0.50), at(0.10, -0.62), at(-0.06, -0.64)], fill=edge)
    d.polygon([at(0.40, -1.05), at(0.52, -1.08), at(0.58, -0.78), at(0.52, -0.48), at(0.40, -0.52), at(0.46, -0.78)], fill=steel)
    d.polygon([at(-0.05, -0.90), at(-0.42, -0.76), at(-0.05, -0.66)], fill=steel)


def helmet(d, x, y, r, col=FIRE, sign="1"):
    d.ellipse([x - r * 1.25, y + r * 0.14, x + r * 1.25, y + r * 0.62], fill=shade(col, 0.7))
    d.pieslice([x - r * 0.86, y - r * 0.92, x + r * 0.86, y + r * 1.10], 180, 360, fill=col)
    d.rectangle([x - r * 0.86, y + r * 0.04, x + r * 0.86, y + r * 0.34], fill=col)
    for q in (-0.44, 0.0, 0.44):
        d.arc([x + q * r - r * 0.10, y - r * 0.86, x + q * r + r * 0.10, y + r * 0.9], 180, 360, fill=shade(col, 0.72), width=4)
    d.polygon([(x - r * 0.30, y - r * 0.62), (x + r * 0.30, y - r * 0.62), (x + r * 0.36, y + r * 0.24), (x, y + r * 0.40), (x - r * 0.36, y + r * 0.24)], fill=CREAM)
    text(d, x, y - r * 0.12, sign, int(r * 0.56), INK, r * 0.5, "mm")


def flame(d, x, y, h, cols=(FIRE, FLAME, YELLOW)):
    """Its foot at x, y."""
    for k, c in enumerate(cols):
        f = h * (1.0 - 0.30 * k)
        p = [(0, 0), (-0.34, -0.10), (-0.40, -0.36), (-0.22, -0.60), (-0.20, -0.44), (-0.06, -0.72), (0.02, -1.0), (0.16, -0.70), (0.14, -0.50), (0.28, -0.62), (0.40, -0.34), (0.32, -0.08)]
        d.polygon([(x + u * f, y + v * f) for u, v in p], fill=c)


def engine(d, x, y, w, col=FIRE):
    """A fire engine from the side, driving left. x, y: the ground under its middle."""
    f = w / 100.0
    at = lambda a, b, c, e: [x + a * f, y + b * f, x + c * f, y + e * f]  # noqa: E731
    d.rectangle(at(-50, -34, -22, -8), fill=col)
    d.polygon([(x - 50 * f, y - 22 * f), (x - 48 * f, y - 35 * f), (x - 22 * f, y - 35 * f), (x - 22 * f, y - 22 * f)], fill=col)
    d.rectangle(at(-47, -32, -38, -21), fill=(170, 206, 226))
    d.rectangle(at(-35, -32, -26, -21), fill=(170, 206, 226))
    d.rectangle(at(-20, -30, -10, -8), fill=STEEL)
    d.rectangle(at(-10, -30, 50, -8), fill=col)
    for k in range(3):
        d.rectangle(at(-8 + k * 19, -26, 9 + k * 19, -12), fill=SILVER)
        for q in range(4):
            d.line([(x + (-8 + k * 19) * f, y - (24 - q * 3) * f), (x + (9 + k * 19) * f, y - (24 - q * 3) * f)], fill=shade(SILVER, 0.75), width=1)
    d.rectangle(at(-50, -19, 50, -17), fill=WHITE)
    d.line([(x - 12 * f, y - 35 * f), (x + 48 * f, y - 33 * f)], fill=SILVER, width=max(2, int(3 * f)))
    d.rectangle(at(-44, -38, -32, -35), fill=(255, 90, 70))
    for u in (-34, 28):
        d.ellipse(at(u - 7, -14, u + 7, 0), fill=(28, 28, 30))
        d.ellipse(at(u - 3, -10, u + 3, -4), fill=SILVER)


# ------------------------------------------------------------------ screens

def turnout(d, rng):
    """The screen over the doors of the hall: the call, the clock, a map."""
    d.rectangle([0, 0, N, N], fill=(10, 12, 18))
    d.rectangle([0, 0, N, 84], fill=(180, 24, 24))
    text(d, 256, 44, "STRUCTURE FIRE", 56, WHITE, 480)
    text(d, 256, 112, "ENTIRE STRUCTURE  ALL OF IT", 26, YELLOW, 480)
    streets(d, 262, 140, 502, 392, (96, 108, 130), (26, 32, 46))
    d.line([(290, 380), (330, 300), (390, 290), (430, 210)], fill=(80, 200, 255), width=9, joint="curve")
    flame(d, 432, 214, 56)
    for k, (u, s, c) in enumerate((("E1", "RESPONDING", (60, 200, 110)), ("E2", "NO ANSWER", (230, 80, 60)), ("L1", "NO ANSWER", (230, 80, 60)), ("R1", "EATEN", (230, 80, 60)), ("BC", "ON BREAK", (230, 170, 50)))):
        y = 146 + k * 50
        d.rectangle([10, y, 248, y + 42], fill=(28, 34, 46))
        text(d, 20, y + 22, u, 30, WHITE, 50, "lm")
        text(d, 240, y + 22, s, 22, c, 160, "rm", 0)
    d.rectangle([0, 404, N, N], fill=(20, 24, 34))
    text(d, 150, 460, "00:41:07", 72, (90, 255, 140), 270)
    text(d, 404, 440, "TURNOUT", 28, WHITE, 180, "mm", 0)
    text(d, 404, 478, "GOAL 1:20", 26, (250, 150, 120), 180, "mm", 0)


def scope(d, rng):
    """A thermal camera: a warm door and somebody not quite warm enough."""
    d.rectangle([0, 0, N, N], fill=(26, 10, 58))
    for k in range(9):
        d.rectangle([0, k * 58, N, k * 58 + 57], fill=(30 + k * 10, 12, 70 + k * 6))
    d.rectangle([60, 90, 220, 430], fill=(150, 40, 110))
    for k, c in enumerate(((200, 60, 80), (240, 120, 40), (254, 210, 90))):
        d.rectangle([80 + k * 18, 230 + k * 40, 200 - k * 18, 430], fill=c)
    for s, c in ((1.0, (64, 70, 170)), (0.72, (90, 110, 200))):
        d.ellipse([372 - 40 * s, 150 - 46 * s, 372 + 40 * s, 150 + 46 * s], fill=c)
        d.rounded_rectangle([372 - 66 * s, 306 - 100 * s, 372 + 66 * s, 306 + 130 * s], 26, fill=c)
    d.line([(236, 256), (276, 256)], fill=WHITE, width=4)
    d.line([(256, 236), (256, 276)], fill=WHITE, width=4)
    d.rectangle([0, 456, N, N], fill=(8, 8, 12))
    text(d, 14, 486, "MAN 61 F ?", 40, WHITE, 270, "lm", 0)
    text(d, 498, 486, "DOOR 614 F", 34, (254, 190, 80), 200, "rm", 0)
    for k in range(40):
        d.rectangle([484, 90 + k * 8, 504, 98 + k * 8], fill=(255 - k * 5, max(0, 220 - k * 7), 60 + k * 2))


# ------------------------------------------------------------------ badges and boards

def badge(d, rng):
    d.rectangle([0, 0, N, N], fill=DEEP)
    axe(d, 256, 256, 236, 38)
    axe(d, 256, 256, 236, -38)
    cross(d, 256, 256, 236, FIRE, GOLD)
    text(d, 256, 78, "FIRE", 62, CREAM, 180)
    text(d, 256, 436, "DEPT", 62, CREAM, 180)
    text(d, 76, 256, "MI", 60, CREAM, 100)
    text(d, 438, 256, "EST", 46, CREAM, 100)
    helmet(d, 256, 256, 58)


def brass(d, rng):
    """The same as a plate of brass."""
    d.rectangle([0, 0, N, N], fill=(44, 28, 22))
    cross(d, 256, 256, 240, (196, 152, 66), (120, 88, 34), (214, 176, 92))
    for r in (150, 176):
        d.arc([256 - r, 256 - r, 256 + r, 256 + r], 0, 360, fill=(150, 112, 46), width=3)
    d.rectangle([226, 210, 286, 300], fill=(150, 112, 46))
    d.rounded_rectangle([234, 188, 278, 230], 16, fill=(150, 112, 46))
    d.rectangle([206, 226, 306, 244], fill=(150, 112, 46))
    text(d, 256, 82, "VALOR", 46, (70, 46, 20), 170)
    text(d, 256, 432, "CHILI", 46, (70, 46, 20), 170)


def runs(d, rng):
    """The last calls, in chalk."""
    board(d, (36, 56, 48))
    text(d, 256, 48, "RUNS THIS WEEK", 48, (240, 240, 226), 440)
    rows = ["MON  CAT IN TREE", "MON  SAME CAT", "TUE  BURNT TOAST", "WED  ALARM - DUST", "WED  MAN BITES MAN", "THU  MEN BITE MEN", "THU  HOSPITAL", "FRI  EVERYTHING", "SAT  CAT IS FINE"]
    for k, s in enumerate(rows):
        c = (250, 200, 120) if k > 5 else (226, 232, 220)
        text(d, 34, 98 + k * 44, s, 32, c, 440, "lm", 0)
    d.line([(150, 80), (150, 484)], fill=(150, 170, 158), width=2)
    for _ in range(60):
        x, y = rng.uniform(20, 490), rng.uniform(20, 490)
        d.line([(x, y), (x + rng.uniform(6, 26), y + rng.uniform(-3, 3))], fill=(58, 78, 68), width=2)


def chores(d, rng):
    board(d, (244, 246, 246), (170, 176, 182), 10)
    text(d, 256, 42, "STATION DUTIES", 44, (30, 70, 150), 460)
    names = ["KOWALSKI", "BIG RON", "LITTLE RON", "VANDERVEEN", "PROBIE", "CAP"]
    jobs = ["TOILETS", "DISHES", "HOSE TOWER", "WASH ENGINE", "EVERYTHING ELSE", "SUPERVISES"]
    for k in range(6):
        y = 92 + k * 62
        d.rectangle([20, y - 24, 492, y + 32], outline=(120, 130, 140), width=2)
        text(d, 30, y + 4, names[k], 32, INK, 200, "lm", 0)
        text(d, 246, y + 4, jobs[k], 30, (190, 40, 36) if k in (0, 4) else (40, 120, 70), 236, "lm", 0)
    text(d, 256, 480, "WHO ATE MY CHILI?? - RON (BIG)", 25, (190, 40, 36), 460, "mm", 0)


def district(d, rng):
    """Every street the station has to know, with its hydrants."""
    streets(d, 0, 0, N, N, (250, 248, 238), (222, 216, 194))
    d.polygon([(0, 330), (120, 300), (240, 350), (360, 300), (512, 340), (512, 400), (360, 360), (240, 410), (120, 360), (0, 390)], fill=(140, 186, 214))
    d.line([(0, 200), (512, 150)], fill=(226, 140, 50), width=12)
    d.line([(330, 0), (290, 512)], fill=(226, 140, 50), width=12)
    for k, (x, y, c) in enumerate(((40, 60, (240, 200, 190)), (346, 40, (200, 220, 190)), (60, 420, (240, 224, 170)))):
        d.rectangle([x, y, x + 120, y + 84], outline=shade(c, 0.6), width=5)
        text(d, x + 60, y + 42, "ZONE %d" % (k + 1), 28, shade(c, 0.45), 110, "mm", 0)
    for _ in range(34):
        x, y = rng.uniform(16, 496), rng.uniform(56, 496)
        d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=FIRE)
    star(d, 300, 176, 30, 5, 0.42, FIRE, WHITE, 3)
    d.rectangle([0, 0, N, 42], fill=FIRE)
    text(d, 256, 22, "FIRST DUE DISTRICT", 32, WHITE, 460)


def patches(d, rng):
    """Patches other departments left, on red felt."""
    board(d, (92, 24, 28), (90, 60, 36), 16)
    cols = [NAVY, FIRE, (30, 30, 34), (34, 84, 54), (196, 150, 50), (90, 40, 100)]
    for r in range(4):
        for q in range(4):
            x, y = 76 + q * 120, 76 + r * 120
            c, e = cols[int(rng.integers(0, 6))], [GOLD, WHITE, FIRE][int(rng.integers(0, 3))]
            kind = int(rng.integers(0, 3))
            if kind == 0:
                cross(d, x, y, 52, c, e)
            elif kind == 1:
                d.ellipse([x - 48, y - 48, x + 48, y + 48], fill=e)
                d.ellipse([x - 42, y - 42, x + 42, y + 42], fill=c)
                axe(d, x, y, 32, 40)
                axe(d, x, y, 32, -40)
            else:
                p = [(-44, -46), (44, -46), (46, 6), (0, 52), (-46, 6)]
                d.polygon([(x + a, y + b) for a, b in p], fill=e)
                d.polygon([(x + a * 0.88, y + b * 0.88) for a, b in p], fill=c)
                flame(d, x, y + 26, 44)
            text(d, x, y - (0 if kind == 0 else 32), str(int(rng.integers(1, 40))) if kind == 0 else "FIRE", 24 if kind == 0 else 18, INK if kind == 0 else WHITE, 50)


def photos(d, rng):
    """The crew with their engine, then and now."""
    d.rectangle([0, 0, N, N], fill=(98, 66, 42))
    for k, (x, y, w, h) in enumerate(((22, 22, 468, 226), (22, 270, 222, 220), (266, 270, 222, 220))):
        old = k < 2
        d.rectangle([x, y, x + w, y + h], fill=(34, 26, 22))
        d.rectangle([x + 8, y + 8, x + w - 8, y + h - 8], fill=(214, 198, 164) if old else SKY)
        d.rectangle([x + 8, y + h * 0.70, x + w - 8, y + h - 8], fill=(150, 134, 104) if old else (120, 124, 126))
        if k == 0:
            engine(d, x + w * 0.62, y + h * 0.88, 230, (104, 84, 62))
            for q in range(6):
                px = x + 36 + q * 34
                d.rectangle([px - 12, y + h * 0.52, px + 12, y + h * 0.90], fill=(70, 58, 44))
                d.ellipse([px - 9, y + h * 0.38, px + 9, y + h * 0.53], fill=(216, 190, 150))
                d.pieslice([px - 13, y + h * 0.32, px + 13, y + h * 0.52], 180, 360, fill=(52, 42, 34))
            text(d, x + w * 0.5, y + 28, "1924", 24, (90, 72, 50), 100, "mm", 0)
        elif k == 1:
            for q in range(3):                                               # horses
                px = x + 52 + q * 56
                d.ellipse([px - 30, y + 96, px + 30, y + 138], fill=(120, 96, 70))
                d.polygon([(px - 26, y + 110), (px - 44, y + 66), (px - 28, y + 62), (px - 10, y + 100)], fill=(120, 96, 70))
                for s in (-22, -8, 10, 22):
                    d.line([(px + s, y + 128), (px + s, y + 172)], fill=(100, 78, 56), width=7)
        else:
            engine(d, x + w * 0.5, y + h * 0.90, 190)
            for q in range(4):
                head(d, x + 44 + q * 45, y + 84, 15, q * 3 + 1)


def knots(d, rng):
    """Knots on a board, with their names."""
    board(d, (168, 124, 78), (92, 60, 36), 16)
    names = ["BOWLINE", "CLOVE HITCH", "FIGURE 8", "HALF HITCH", "WATER KNOT", "NO IDEA"]
    for k in range(6):
        x, y = 90 + k % 3 * 166, 130 + k // 3 * 236
        c = [(236, 226, 196), (206, 60, 44), (60, 110, 180)][k % 3]
        for w, col in ((21, shade(c, 0.6)), (15, c)):
            d.line([(x, y - 92), (x, y - 40)], fill=col, width=w)
            d.line([(x, y + 34), (x, y + 74)], fill=col, width=w)
            if k % 2 == 0:
                d.ellipse([x - 40, y - 54, x + 40, y + 2], outline=col, width=w)
                d.ellipse([x - 34, y - 14, x + 34, y + 40], outline=col, width=w)
            else:
                for q in range(3):
                    d.line([(x - 44, y - 34 + q * 26), (x + 44, y - 24 + q * 26)], fill=col, width=w)
        d.rectangle([x - 74, y + 80, x + 74, y + 108], fill=(232, 206, 130))
        text(d, x, y + 95, names[k], 20, INK, 136, "mm", 0)


def placards(d, rng):
    """What burns, what blows up, what one leaves alone."""
    d.rectangle([0, 0, N, N], fill=(248, 246, 240))
    d.rectangle([0, 0, N, 52], fill=FIRE)
    text(d, 256, 28, "KNOW YOUR PLACARDS", 36, WHITE, 460)
    kinds = [((230, 90, 30), "EXPLODES", INK), ((206, 34, 34), "BURNS", WHITE), ((40, 140, 70), "HISSES", WHITE), ((250, 206, 40), "RUSTS", INK), ((250, 250, 250), "POISON", INK), ((250, 214, 60), "GLOWS", INK),
             ((40, 90, 170), "HATES RAIN", WHITE), ((250, 250, 250), "BITES", (190, 30, 30)), ((60, 60, 66), "WHO KNOWS", WHITE)]
    for k, (c, s, e) in enumerate(kinds):
        x, y = 90 + k % 3 * 166, 130 + k // 3 * 148
        for r, col in ((74, INK), (69, c)):
            d.polygon([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], fill=col)
        text(d, x, y + 4, s, 22, e, 108)
        text(d, x, y + 40, str(k + 1), 22, e, 30)
        if k in (0, 1, 7):
            flame(d, x, y - 10, 38, (e, c, e) if k != 7 else (e, e, e))


def days(d, rng):
    board(d, (250, 250, 246), GRASS, 16)
    d.rectangle([16, 16, 496, 104], fill=GRASS)
    text(d, 256, 60, "SAFETY FIRST", 58, WHITE, 440)
    text(d, 256, 150, "THIS STATION HAS WORKED", 28, INK, 450, "mm", 0)
    d.rectangle([166, 186, 346, 366], fill=(26, 28, 32))
    text(d, 256, 280, "0", 170, (255, 90, 60), 160)
    text(d, 256, 408, "DAYS", 44, INK, 300)
    text(d, 256, 456, "WITHOUT SOMEBODY BITTEN", 28, INK, 450, "mm", 0)


# ------------------------------------------------------------------ posters

def rays(d, a, b, y=270):
    d.rectangle([0, 0, N, N], fill=a)
    for q in range(14):
        k = q * 2 * math.pi / 14
        d.polygon([(256, y), (256 + 720 * math.cos(k), y + 720 * math.sin(k)), (256 + 720 * math.cos(k + 0.22), y + 720 * math.sin(k + 0.22))], fill=b)


def body(d, x, y, r, turn, col, arms=60):
    """Somebody made of sausages."""
    a = math.radians(turn)
    u, v = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    at = lambda p, q: (x + r * (p * u[0] + q * v[0]), y + r * (p * u[1] + q * v[1]))  # noqa: E731
    w = max(4, int(r * 0.26))
    b = math.radians(arms)
    d.line([at(0, -0.3), at(0, 0.35)], fill=col, width=int(w * 1.5))
    for s in (-1, 1):
        d.line([at(0, -0.24), at(s * 0.55 * math.sin(b), -0.24 + 0.55 * math.cos(b))], fill=col, width=w)
        d.line([at(0, 0.3), at(s * 0.26, 0.95)], fill=col, width=w)
    c = at(0, -0.62)
    d.ellipse([c[0] - r * 0.24, c[1] - r * 0.24, c[0] + r * 0.24, c[1] + r * 0.24], fill=col)


def stop_drop(d, rng):
    d.rectangle([0, 0, N, N], fill=(252, 226, 150))
    for k, (s, c) in enumerate((("STOP", FIRE), ("DROP", FLAME), ("ROLL", GRASS), ("RUN", NAVY))):
        x, y = 128 + k % 2 * 256, 128 + k // 2 * 256
        d.rectangle([x - 118, y - 118, x + 118, y + 118], fill=WHITE, outline=c, width=9)
        d.rectangle([x - 118, y + 70, x + 118, y + 118], fill=c)
        text(d, x, y + 94, s, 48, WHITE, 200)
        if k == 0:
            flame(d, x, y + 50, 150, (FLAME, YELLOW))
            body(d, x, y - 14, 62, 0, INK, 130)
        elif k == 1:
            body(d, x, y + 6, 66, 74, INK, 20)
            flame(d, x + 14, y - 4, 64, (FLAME, YELLOW))
        elif k == 2:
            body(d, x, y + 30, 68, 90, INK, 10)
            d.arc([x - 90, y - 90, x + 90, y + 40], 200, 340, fill=c, width=9)
            d.polygon([(x + 92, y - 60), (x + 60, y - 66), (x + 86, y - 24)], fill=c)
        else:
            body(d, x - 40, y - 14, 60, 12, INK, 70)
            body(d, x + 56, y - 14, 60, 8, (96, 130, 84), 92)


def bear(d, rng):
    """A bear with a hat. Any likeness is a coincidence."""
    rays(d, (60, 110, 70), (74, 130, 82), 240)
    for x in (34, 100, 420, 484):
        d.polygon([(x, 90), (x - 46, 330), (x + 46, 330)], fill=(34, 74, 46))
    d.ellipse([146, 270, 366, 500], fill=(116, 76, 44))
    d.rectangle([150, 390, 362, 512], fill=(48, 78, 132))
    for s in (-1, 1):
        d.ellipse([256 + s * 92 - 32, 120, 256 + s * 92 + 32, 184], fill=(116, 76, 44))
    d.ellipse([150, 126, 362, 330], fill=(132, 88, 52))
    d.ellipse([204, 226, 308, 314], fill=(206, 166, 116))
    d.ellipse([232, 226, 280, 260], fill=INK)
    d.arc([222, 240, 290, 296], 20, 160, fill=INK, width=6)
    for s in (-1, 1):
        d.ellipse([256 + s * 46 - 11, 194, 256 + s * 46 + 11, 216], fill=INK)
    d.ellipse([124, 128, 388, 178], fill=(176, 138, 80))
    d.polygon([(184, 150), (196, 66), (316, 66), (328, 150)], fill=(196, 156, 92))
    text(d, 256, 128, "SOGGY", 30, BROWN, 110)
    d.rectangle([0, 0, N, 58], fill=BROWN)
    text(d, 256, 31, "ONLY YOU", 52, YELLOW, 460)
    d.rectangle([0, 440, N, N], fill=BROWN)
    text(d, 256, 478, "ARE LEFT", 60, YELLOW, 460)


def pancakes(d, rng):
    rays(d, (250, 206, 90), (252, 222, 130), 280)
    d.ellipse([70, 330, 442, 440], fill=WHITE)
    for k in range(5):
        y = 366 - k * 26
        d.ellipse([116, y - 34, 396, y + 34], fill=(176, 110, 50))
        d.ellipse([116, y - 42, 396, y + 26], fill=(226, 172, 92))
    d.ellipse([170, 212, 342, 272], fill=(140, 76, 26))
    d.rectangle([226, 206, 286, 240], fill=(255, 236, 130))
    text(d, 256, 58, "PANCAKE", 88, FIRE, 470)
    text(d, 256, 138, "BREAKFAST", 74, FIRE, 470)
    d.rectangle([0, 452, N, N], fill=FIRE)
    text(d, 256, 484, "SAT 7 AM  ALL YOU CAN EAT  $6", 30, WHITE, 480)


def alarm(d, rng):
    d.rectangle([0, 0, N, N], fill=(36, 60, 116))
    d.ellipse([136, 128, 376, 368], fill=(238, 236, 226))
    d.ellipse([166, 158, 346, 338], outline=(200, 198, 188), width=8)
    for k in range(8):
        a = k * math.pi / 4
        d.line([(256 + 46 * math.cos(a), 248 + 46 * math.sin(a)), (256 + 78 * math.cos(a), 248 + 78 * math.sin(a))], fill=(170, 168, 160), width=10)
    d.ellipse([240, 232, 272, 264], fill=(230, 40, 36))
    for s in (-1, 1):
        for r in (150, 184, 218):
            d.arc([256 - r, 248 - r, 256 + r, 248 + r], *((150, 210) if s < 0 else (-30, 30)), fill=YELLOW, width=10)
    text(d, 256, 62, "CHIRP. CHIRP.", 70, YELLOW, 480)
    text(d, 256, 418, "CHANGE THE BATTERY", 44, WHITE, 480)
    text(d, 256, 470, "IT HAS BEEN ELEVEN YEARS", 32, YELLOW, 480, "mm", 0)


def join(d, rng):
    rays(d, DEEP, FIRE, 300)
    flame(d, 110, 400, 210)
    flame(d, 410, 400, 230)
    head(d, 256, 240, 66, 1)
    d.rectangle([140, 330, 372, 430], fill=TAN)
    d.rectangle([140, 366, 372, 386], fill=LIME)
    helmet(d, 256, 180, 76, YELLOW, "?")
    text(d, 256, 54, "VOLUNTEERS WANTED", 60, WHITE, 480)
    d.rectangle([0, 412, N, N], fill=INK)
    text(d, 256, 444, "NO PAY  NO SLEEP", 40, YELLOW, 470)
    text(d, 256, 486, "GOOD CHILI", 40, WHITE, 470)


def boot(d, rng):
    d.rectangle([0, 0, N, N], fill=(250, 246, 232))
    d.rectangle([0, 0, N, 104], fill=FIRE)
    text(d, 256, 54, "FILL THE BOOT", 72, WHITE, 480)
    d.polygon([(166, 150), (326, 150), (330, 340), (430, 384), (440, 440), (160, 440)], fill=(36, 36, 40))
    d.rectangle([152, 432, 446, 462], fill=(210, 176, 50))
    d.rectangle([158, 144, 334, 176], fill=(210, 176, 50))
    for k in range(7):
        x = 172 + k * 22
        d.polygon([(x, 150), (x + 8, 104 + (k * 37) % 30), (x + 34, 112 + (k * 23) % 26), (x + 26, 150)], fill=(130, 172, 120), outline=(70, 110, 70))
    text(d, 256, 488, "CASH, CHECKS, CANNED GOODS", 28, INK, 470)


def spots(d, rng):
    """The best member of the crew."""
    d.rectangle([0, 0, N, N], fill=(60, 84, 110))
    d.polygon([(130, 512), (160, 330), (352, 330), (382, 512)], fill=(246, 246, 242))
    d.ellipse([140, 90, 372, 366], fill=(250, 250, 246))
    for s in (-1, 1):
        d.polygon([(256 + s * 92, 118), (256 + s * 152, 150), (256 + s * 164, 290), (256 + s * 118, 260)], fill=(36, 34, 36))
        d.ellipse([256 + s * 48 - 17, 188, 256 + s * 48 + 17, 224], fill=(52, 34, 24))
        d.ellipse([256 + s * 48 - 6, 194, 256 + s * 48 + 5, 205], fill=WHITE)
    d.ellipse([196, 236, 316, 350], fill=(238, 236, 230))
    d.ellipse([222, 240, 290, 284], fill=(34, 30, 32))
    d.line([(256, 282), (256, 312)], fill=(34, 30, 32), width=6)
    d.arc([212, 284, 256, 330], 10, 150, fill=(34, 30, 32), width=6)
    d.arc([256, 284, 300, 330], 30, 170, fill=(34, 30, 32), width=6)
    for x, y, r in ((190, 146, 15), (232, 118, 12), (306, 134, 17), (330, 262, 12), (184, 300, 11), (276, 158, 9), (200, 420, 18), (288, 390, 15), (330, 460, 20), (232, 480, 14), (170, 480, 12), (264, 440, 9)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=(40, 38, 40))
    d.rectangle([172, 352, 340, 378], fill=FIRE)
    cross(d, 256, 392, 26, GOLD, shade(GOLD, 0.6), GOLD)
    d.rectangle([0, 0, N, 60], fill=FIRE)
    text(d, 256, 32, "LIEUTENANT SPOT", 46, WHITE, 460)


# ------------------------------------------------------------------ things

def folds(d, rng):
    """Hoses that lie folded in a rack or a bed, from the end."""
    d.rectangle([0, 0, N, N], fill=(34, 34, 38))
    cols = [(224, 204, 130), (214, 214, 204), (190, 60, 48), (210, 214, 70)]
    for q in range(4):
        c = cols[q]
        x0, x1 = 8 + q * 126, 8 + q * 126 + 116
        for k in range(14):
            y = 8 + k * 36
            d.rounded_rectangle([x0, y, x1, y + 31], 14, fill=shade(c, 1.0 - 0.06 * (k % 3)), outline=shade(c, 0.6), width=3)
            d.line([(x0 + 14, y + 15), (x1 - 14, y + 15)], fill=shade(c, 0.7), width=3)
            if k % 5 == q:
                d.rounded_rectangle([x0 + 34, y - 2, x1 - 34, y + 33], 6, fill=(206, 164, 70), outline=(120, 90, 34), width=3)


def tread(d, rng):
    """Diamond plate."""
    d.rectangle([0, 0, N, N], fill=(176, 180, 184))
    for r in range(8):
        for q in range(8):
            x, y = 32 + q * 64, 32 + r * 64
            s = 1 if (q + r) % 2 else -1
            p = [(-24, -24 * s), (-10, -20 * s), (24, 24 * s), (10, 20 * s)]
            d.polygon([(x + a + 3, y + b + 4) for a, b in p], fill=(120, 124, 130))
            d.polygon([(x + a, y + b) for a, b in p], fill=(214, 218, 222))


def tools(d, rng):
    """A board with a painted shape for each tool: one sees what is missing."""
    d.rectangle([0, 0, N, N], fill=(186, 40, 34))
    for x in range(32, N, 32):
        for y in range(24, N, 32):
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(120, 22, 20))
    axe(d, 80, 170, 130, 0, (222, 196, 60), SILVER, INK)
    axe(d, 432, 170, 130, 0, CREAM, CREAM, CREAM)                             # gone
    for x, c in ((176, SILVER), (336, SILVER)):                              # the bar that opens every door
        d.line([(x, 44), (x, 300)], fill=c, width=15)
        d.polygon([(x - 8, 40), (x + 40, 52), (x + 38, 70), (x - 8, 72)], fill=c)
        d.polygon([(x - 6, 56), (x - 46, 44), (x - 44, 58), (x - 6, 74)], fill=c)
        d.polygon([(x - 18, 300), (x + 18, 300), (x + 26, 336), (x + 4, 324), (x - 4, 324), (x - 26, 336)], fill=c)
    d.line([(256, 40), (256, 330)], fill=(224, 200, 90), width=11)             # a pike pole
    d.polygon([(256, 14), (268, 52), (290, 60), (278, 76), (250, 62)], fill=SILVER)
    d.rounded_rectangle([40, 372, 220, 440], 12, fill=FLAME, outline=INK, width=5)       # a saw
    d.ellipse([190, 350, 300, 460], fill=SILVER, outline=INK, width=5)
    d.ellipse([232, 392, 258, 418], fill=INK)
    d.arc([60, 336, 180, 400], 180, 360, fill=INK, width=13)
    for k in range(3):                                                       # nozzles
        x = 344 + k * 56
        d.polygon([(x - 12, 360), (x + 12, 360), (x + 20, 410), (x - 20, 410)], fill=INK)
        d.rectangle([x - 12, 410, x + 12, 456], fill=(206, 164, 70))
    lines(d, 30, 488, ["PUT IT BACK WHERE YOU FOUND IT. YES, YOU."], 20, WHITE, wide=450)


def panel(d, rng):
    """Gauges and valves of a filling station for air bottles, or of a pump."""
    d.rectangle([0, 0, N, N], fill=(150, 156, 162))
    d.rectangle([0, 0, N, 56], fill=(40, 60, 110))
    text(d, 256, 30, "BREATHING AIR", 38, WHITE, 460)
    for k in range(6):
        x, y, r = 92 + k % 3 * 164, 144 + k // 3 * 158, 66
        d.ellipse([x - r, y - r, x + r, y + r], fill=(90, 94, 100))
        d.ellipse([x - r + 8, y - r + 8, x + r - 8, y + r - 8], fill=(248, 248, 240))
        for q in range(11):
            a = math.radians(140 + q * 26)
            d.line([(x + 44 * math.cos(a), y + 44 * math.sin(a)), (x + 54 * math.cos(a), y + 54 * math.sin(a))], fill=FIRE if q > 8 else INK, width=4)
        a = math.radians(140 + rng.uniform(10, 240))
        d.line([(x, y), (x + 46 * math.cos(a), y + 46 * math.sin(a))], fill=FIRE, width=6)
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=INK)
        text(d, x, y + 30, ["PSI", "PSI", "TEMP", "CO", "H2O", "??"][k], 18, INK, 50, "mm", 0)
    for k in range(4):
        x = 76 + k * 120
        c = [FIRE, (40, 110, 190), YELLOW, (40, 140, 80)][k]
        d.ellipse([x - 34, 408, x + 34, 476], fill=c)
        d.ellipse([x - 14, 428, x + 14, 456], fill=(150, 156, 162))
        for q in range(3):
            a = math.radians(q * 120 + 20 * k)
            d.line([(x, 442), (x + 28 * math.cos(a), 442 + 28 * math.sin(a))], fill=c, width=9)
        text(d, x, 494, ["FILL 1", "FILL 2", "BLEED", "DRAIN"][k], 18, INK, 90, "mm", 0)


def turnouts(d, rng):
    """Cloth of the coats: tan with bands that shine. Repeats sideways."""
    d.rectangle([0, 0, N, N], fill=(196, 166, 108))
    for k in range(0, N, 16):
        d.line([(k, 0), (k, N)], fill=(186, 156, 98), width=3)
    for y in (96, 352):
        d.rectangle([0, y, N, y + 84], fill=(212, 226, 40))
        d.rectangle([0, y + 26, N, y + 58], fill=(206, 212, 216))


def notes(d, rng):
    """The cork board in the crew's kitchen."""
    board(d, CORK, (150, 112, 68), 14)
    for _ in range(260):
        x, y = rng.uniform(16, 496), rng.uniform(16, 496)
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(160, 118, 72))
    sheets = [(28, 30, 190, 210, WHITE, "SHIFT TRADES", ["RON - SAT", "RON - SUN", "NO, RON"]), (246, 26, 236, 150, YELLOW, "UNION MTG", ["THURS 7 PM", "CANCELED"]), (30, 268, 150, 208, (250, 170, 180), "FOR SALE", ["BASS BOAT", "RUNS", "SOMEWHAT"]),
              (206, 204, 140, 120, (170, 220, 170), "LOST", ["ONE LEFT", "GLOVE"]), (368, 200, 116, 150, WHITE, "WI-FI", ["hydrant1", "no caps"]), (206, 344, 276, 140, WHITE, "DO NOT FEED", ["SPOT CHILI", "AGAIN"])]
    for x, y, w, h, c, a, b in sheets:
        d.rectangle([x + 5, y + 6, x + w + 5, y + h + 6], fill=(140, 100, 62))
        d.rectangle([x, y, x + w, y + h], fill=c)
        text(d, x + w / 2, y + 34, a, 30, FIRE, w - 16)
        lines(d, x + w / 2, y + 74, b, 26, INK, 1.25, w - 16, "mm")
        d.ellipse([x + w / 2 - 7, y + 3, x + w / 2 + 7, y + 17], fill=(40, 90, 170))


# name, picture, meters it covers across and up, how rough. The first two glow.
PRINTS = [
    ("FD_TURNOUT", turnout, 1, 1, .15), ("FD_SCOPE", scope, 1, 1, .15),
    ("FD_BADGE", badge, 1, 1, .45), ("FD_BRASS", brass, 1, 1, .35), ("FD_RUNS", runs, 1, 1, .80), ("FD_CHORES", chores, 1, 1, .30), ("FD_DISTRICT", district, 1, 1, .60), ("FD_PATCHES", patches, 1, 1, .85),
    ("FD_PHOTOS", photos, 1, 1, .40), ("FD_KNOTS", knots, 1, 1, .70), ("FD_PLACARDS", placards, 1, 1, .50), ("FD_DAYS", days, 1, 1, .45),
    ("FD_STOPDROP", stop_drop, 1, 1, .55), ("FD_BEAR", bear, 1, 1, .55), ("FD_PANCAKES", pancakes, 1, 1, .55), ("FD_ALARM", alarm, 1, 1, .55), ("FD_JOIN", join, 1, 1, .55), ("FD_BOOT", boot, 1, 1, .55), ("FD_SPOT", spots, 1, 1, .45),
    ("FD_FOLDS", folds, 1, 1, .85), ("FD_TREAD", tread, .5, .5, .35), ("FD_TOOLS", tools, 1, 1, .50), ("FD_PANEL", panel, 1, 1, .35), ("FD_COATS", turnouts, .5, .5, .90), ("FD_NOTES", notes, 1, 1, .75),
]
