"""Pictures for the furniture textures of the airports: departures, radar, weather, x-rays, instruments, charts, posters, rules, magazines.

Each one draws on a 512 px canvas (PIL). make_furniture_textures.py puts them on the second page of its sheet."""
import math

from hospital_prints import INK, N, WHITE, lines, text
from justice_prints import shade

NIGHT, AMBER, GREEN, CYAN = (12, 15, 22), (252, 190, 50), (70, 220, 110), (90, 210, 236)
RED, NAVY, SKY, SAND = (198, 40, 36), (20, 40, 88), (140, 194, 226), (236, 224, 190)
GRASS, LAKE, TOWN, ROAD = (196, 214, 160), (166, 206, 232), (248, 226, 120), (150, 132, 108)
MAGENTA, CHART_BLUE = (170, 40, 120), (36, 74, 150)


def plane(d, x, y, r, turn, col):
    """An airliner from above, its nose at `turn` degrees (0 is up)."""
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    at = lambda u, v: (x + r * (u * c - v * s), y + r * (u * s + v * c))  # noqa: E731
    d.polygon([at(0, -1), at(0.10, -0.86), at(0.11, 0.70), at(0, 0.98), at(-0.11, 0.70), at(-0.10, -0.86)], fill=col)
    for e in (-1, 1):
        d.polygon([at(0.08 * e, -0.22), at(0.98 * e, 0.34), at(0.98 * e, 0.46), at(0.08 * e, 0.20)], fill=col)
        d.polygon([at(0.06 * e, 0.66), at(0.36 * e, 0.90), at(0.36 * e, 0.98), at(0.04 * e, 0.88)], fill=col)


def mitten(d, x, y, r, fill, line=None, w=3):
    """Both peninsulas of Michigan, x, y: the middle."""
    low = [(-0.14, -0.30), (-0.02, -0.34), (0.10, -0.26), (0.20, -0.12), (0.16, 0.02), (0.10, 0.10), (0.20, 0.10), (0.30, 0.02), (0.38, 0.18), (0.36, 0.36), (0.26, 0.60), (0.18, 0.72), (-0.30, 0.72), (-0.24, 0.52), (-0.32, 0.26), (-0.30, 0.02), (-0.20, -0.14)]
    up = [(-1.0, -0.60), (-0.74, -0.74), (-0.50, -0.90), (-0.56, -0.72), (-0.34, -0.66), (-0.10, -0.68), (0.10, -0.60), (0.20, -0.48), (0.02, -0.42), (-0.22, -0.42), (-0.44, -0.34), (-0.56, -0.18), (-0.62, -0.36), (-0.86, -0.50)]
    for p in (low, up):
        q = [(x + r * a, y + r * b) for a, b in p]
        d.polygon(q, fill=fill)
        if line:
            d.line(q + q[:1], fill=line, width=w)


# ------------------------------------------------------------------ screens

FLIGHTS = [("0600", "CHICAGO", "UNTIED", "214", "A4", "CANCELLED"), ("0615", "ATLANTA", "DULLTAH", "1187", "A12", "CANCELLED"), ("0640", "CLEVELAND", "DULLTAH", "33", "A9", "WHY"), ("0655", "DALLAS", "AMERICAN'T", "702", "D8", "CANCELLED"),
           ("0710", "ORLANDO", "SPEARIT", "9", "D21", "ON TIME LOL"), ("0725", "MACKINAC", "DULLTAH", "4401", "C2", "SWIMMING"), ("0745", "DENVER", "SOUTHWORST", "655", "D5", "DELAYED"), ("0750", "NEW YORK", "DULLTAH", "88", "A30", "CANCELLED"),
           ("0810", "LAS VEGAS", "FRONTEAR", "77", "D14", "LOST BET"), ("0830", "TOLEDO", "DULLTAH", "5", "B1", "JUST DRIVE"), ("0845", "AMSTERDAM", "DULLTAH", "132", "A36", "CANCELLED"), ("0900", "ANYWHERE", "ANYBODY", "1", "?", "NOW BOARDING")]


def departures(d, rng):
    d.rectangle([0, 0, N, N], fill=NIGHT)
    d.rectangle([0, 0, N, 58], fill=(24, 60, 120))
    plane(d, 34, 30, 20, 60, AMBER)
    text(d, 66, 30, "DEPARTURES", 40, WHITE, 300, "lm")
    text(d, 498, 30, "5:47", 40, AMBER, 120, "rm")
    for k, (when, to, line, no, gate, how) in enumerate(FLIGHTS):
        y = 78 + k * 36
        if k % 2:
            d.rectangle([0, y - 18, N, y + 18], fill=(20, 26, 38))
        text(d, 8, y, when, 24, WHITE, 60, "lm")
        text(d, 72, y, to, 24, AMBER, 132, "lm")
        text(d, 210, y, f"{line} {no}", 20, (180, 190, 204), 134, "lm")
        text(d, 352, y, gate, 24, WHITE, 40, "lm")
        text(d, 506, y, how, 22, RED if how in ("CANCELLED", "DELAYED") else GREEN, 112, "rm")


def radar(d, rng):
    """What the tower sees: a sweep, rings, the runways and a few that never landed."""
    d.rectangle([0, 0, N, N], fill=(4, 12, 8))
    for q in range(28):
        d.pieslice([12, 12, 500, 500], -70 - q * 2, -68 - q * 2, fill=(6, 60 - q * 2 + 14, 28 - q // 2))
    for r in (244, 183, 122, 61):
        d.ellipse([256 - r, 256 - r, 256 + r, 256 + r], outline=(26, 104, 56), width=3)
    for q in range(12):
        a = math.radians(q * 30)
        d.line([(256 + 230 * math.cos(a), 256 + 230 * math.sin(a)), (256 + 244 * math.cos(a), 256 + 244 * math.sin(a))], fill=(60, 180, 96), width=4)
    d.line([(226, 280), (292, 226)], fill=(190, 230, 190), width=5)
    d.line([(214, 256), (300, 262)], fill=(190, 230, 190), width=5)
    d.line([(256, 256), (256 + 244 * math.cos(math.radians(-68)), 256 + 244 * math.sin(math.radians(-68)))], fill=(120, 255, 150), width=4)
    for x, y, name, high in ((120, 150, "DUL88", "020"), (370, 180, "SPR9", "000"), (330, 372, "N714ZB", "015"), (150, 350, "????", "001"), (246, 96, "GEESE", "004")):
        d.rectangle([x - 5, y - 5, x + 5, y + 5], fill=(160, 255, 170))
        d.line([(x + 5, y - 5), (x + 22, y - 20)], fill=(90, 220, 120), width=2)
        text(d, x + 24, y - 30, name, 20, (150, 255, 170), 100, "lm")
        text(d, x + 24, y - 11, high, 20, (110, 220, 130), 100, "lm")


def weather(d, rng):
    d.rectangle([0, 0, N, N], fill=(14, 20, 32))
    mitten(d, 262, 262, 230, (40, 62, 50), (140, 160, 150), 3)
    for x, y, r in ((150, 300, 92), (214, 236, 70), (110, 210, 56), (300, 330, 60)):
        for k, c in ((1.0, (32, 130, 56)), (0.72, (226, 200, 50)), (0.46, (214, 96, 34)), (0.22, (196, 34, 44))):
            p = []
            for q in range(18):
                a = math.tau * q / 18
                f = r * k * (0.82 + 0.36 * ((q * 7 + int(x)) % 5) / 4)
                p.append((x + f * math.cos(a), y + f * 0.8 * math.sin(a)))
            d.polygon(p, fill=c)
    mitten(d, 262, 262, 230, None, (170, 190, 180), 2)
    d.rectangle([0, 0, N, 46], fill=(28, 66, 128))
    text(d, 256, 24, "RADAR  0547Z  LAKE EFFECT", 28, WHITE, 490)
    d.rectangle([0, 456, N, N], fill=(10, 12, 18))
    text(d, 256, 474, "KTVC 280647Z 31018G29KT 1/2SM SN BKN008", 21, GREEN, 496)
    text(d, 256, 498, "RMK DON'T", 22, AMBER, 496)


def xray(d, rng):
    """A suitcase the machine looks into: a bottle, shoes, a hair dryer, a duck, and a cast iron pan."""
    d.rectangle([0, 0, N, N], fill=(238, 242, 240))
    d.rounded_rectangle([44, 96, 468, 420], 40, fill=(250, 208, 140), outline=(196, 120, 50), width=10)
    d.rounded_rectangle([196, 60, 316, 104], 14, outline=(60, 80, 130), width=10)
    d.ellipse([70, 130, 210, 270], fill=(40, 70, 140), outline=(20, 40, 100), width=8)
    d.rectangle([196, 188, 300, 210], fill=(30, 54, 120))
    for x in (330, 392):
        d.rounded_rectangle([x, 130, x + 48, 270], 22, fill=(232, 160, 80), outline=(170, 96, 40), width=5)
    d.ellipse([96, 304, 190, 386], fill=(140, 190, 110), outline=(70, 130, 70), width=5)
    d.ellipse([164, 280, 214, 330], fill=(140, 190, 110), outline=(70, 130, 70), width=5)
    d.polygon([(210, 302), (236, 308), (210, 318)], fill=(70, 130, 70))
    d.rounded_rectangle([262, 300, 306, 400], 12, fill=(120, 170, 200), outline=(50, 90, 150), width=5)
    d.rectangle([274, 276, 294, 302], fill=(50, 90, 150))
    d.rounded_rectangle([336, 300, 440, 346], 20, fill=(70, 100, 160))
    d.rectangle([396, 340, 424, 398], fill=(70, 100, 160))
    d.rectangle([84, 284, 226, 400], outline=RED, width=7)
    text(d, 154, 428, "DUCK?", 34, RED, 200)
    d.rectangle([0, 0, N, 40], fill=(30, 36, 48))
    text(d, 12, 20, "LANE 2   BAG 0447", 26, CYAN, 300, "lm")
    text(d, 500, 20, "SEARCH", 28, (255, 90, 80), 160, "rm")
    d.rectangle([0, 456, N, N], fill=(30, 36, 48))
    text(d, 256, 484, "TSA: TAKE SHOES ALWAYS", 28, WHITE, 480)


def _dial(d, x, y, r, needle, marks=12, face=(16, 17, 20)):
    d.ellipse([x - r - 6, y - r - 6, x + r + 6, y + r + 6], fill=(70, 72, 76))
    d.ellipse([x - r, y - r, x + r, y + r], fill=face)
    for q in range(marks):
        a = math.tau * q / marks
        d.line([(x + r * 0.80 * math.cos(a), y + r * 0.80 * math.sin(a)), (x + r * 0.96 * math.cos(a), y + r * 0.96 * math.sin(a))], fill=(236, 236, 230), width=4)
    if needle is not None:
        a = math.radians(needle)
        d.line([(x - r * 0.2 * math.cos(a), y - r * 0.2 * math.sin(a)), (x + r * 0.74 * math.cos(a), y + r * 0.74 * math.sin(a))], fill=WHITE, width=7)
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(40, 42, 46))


def cockpit(d, rng):
    """The six instruments of a small plane, and what is under them."""
    d.rectangle([0, 0, N, N], fill=(44, 46, 50))
    r = 70
    for k in range(6):
        x, y = 92 + (k % 3) * 164, 92 + (k // 3) * 164
        if k == 1:
            _dial(d, x, y, r, None)
            d.pieslice([x - r, y - r, x + r, y + r], 176, 356, fill=(70, 140, 206))
            d.pieslice([x - r, y - r, x + r, y + r], -4, 176, fill=(120, 80, 46))
            d.line([(x - 40, y + 2), (x - 12, y + 2), (x, y + 14), (x + 12, y + 2), (x + 40, y + 2)], fill=AMBER, width=6)
            continue
        _dial(d, x, y, r, (200, 0, 300, 130, 262, 180)[k])
        if k == 0:
            d.arc([x - r * 0.9, y - r * 0.9, x + r * 0.9, y + r * 0.9], 0, 110, fill=(60, 190, 80), width=9)
            d.arc([x - r * 0.9, y - r * 0.9, x + r * 0.9, y + r * 0.9], 110, 160, fill=AMBER, width=9)
        if k == 4:
            plane(d, x, y, 42, -8, AMBER)
        text(d, x, y + r * 0.45, ("MPH", "", "ALT", "TURN", "", "UP")[k], 20, (220, 220, 210), 60)
    d.rectangle([16, 350, 320, 496], fill=(20, 21, 24))
    for k, s in enumerate(("121.50", "118.40", "7700")):
        d.rectangle([28, 362 + k * 45, 170, 398 + k * 45], fill=(10, 24, 14))
        text(d, 99, 380 + k * 45, s, 32, GREEN if k < 2 else AMBER, 130)
        for q in range(3):
            d.ellipse([190 + q * 42, 366 + k * 45, 218 + q * 42, 394 + k * 45], fill=(110, 112, 116))
    for k, (s, c) in enumerate((("MASTER", RED), ("FUEL", AMBER), ("LIGHTS", WHITE), ("HOPE", GREEN))):
        y = 366 + k * 34
        d.rectangle([340, y - 12, 366, y + 12], fill=c)
        text(d, 376, y, s, 22, WHITE, 120, "lm")


# ------------------------------------------------------------------ paper

def _field(d, x, y, name, tower=False, r=13):
    c = CHART_BLUE if tower else MAGENTA
    d.ellipse([x - r, y - r, x + r, y + r], fill=c)
    d.line([(x - r * 0.6, y + r * 0.5), (x + r * 0.6, y - r * 0.5)], fill=WHITE, width=5)
    text(d, x, y + r + 14, name, 21, c, 140)


def chart(d, rng):
    """A piece of a sectional chart: green lowland, tan hills, yellow towns, circles round the towers' air."""
    d.rectangle([0, 0, N, N], fill=GRASS)
    for x, y, r in ((390, 130, 150), (420, 200, 90), (120, 410, 110)):
        d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=(226, 222, 168))
    d.polygon([(0, 0), (150, 0), (120, 70), (150, 150), (110, 220), (60, 250), (40, 330), (0, 350)], fill=LAKE)
    d.polygon([(170, 0), (210, 0), (196, 90), (176, 110)], fill=LAKE)
    for x, y, r in ((330, 330, 26), (300, 380, 18), (440, 300, 16)):
        d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=LAKE)
    for p in (((160, 180), (190, 150), (226, 170), (214, 214), (170, 216)), ((380, 420), (420, 410), (430, 446), (392, 456)), ((60, 440), (90, 430), (96, 466), (64, 470))):
        d.polygon(p, fill=TOWN, outline=(150, 130, 60))
    for p in (((190, 190), (300, 240), (400, 430), (512, 480)), ((190, 190), (180, 320), (80, 450), (60, 512)), ((190, 190), (330, 120), (512, 90))):
        d.line(p, fill=ROAD, width=5)
    d.line([(0, 480), (240, 330), (512, 200)], fill=(90, 90, 92), width=3)
    for q in range(0, 360, 12):
        d.arc([110, 120, 330, 340], q, q + 7, fill=CHART_BLUE, width=6)
    d.ellipse([60, 70, 380, 390], outline=MAGENTA, width=4)
    for q in range(0, 9):
        d.line([(q * 64, 0), (q * 64, N)], fill=(120, 140, 130), width=1)
        d.line([(0, q * 64), (N, q * 64)], fill=(120, 140, 130), width=1)
    _field(d, 220, 232, "CHERRY CAPITOL", True)
    _field(d, 420, 96, "ANTRIM")
    _field(d, 404, 376, "KALKASKA")
    _field(d, 96, 384, "BEULAH")
    _field(d, 300, 470, "NOWHERE INTL")
    text(d, 330, 170, "2,049", 26, INK, 90)
    text(d, 130, 330, "40", 40, CHART_BLUE, 60)
    text(d, 60, 120, "LAKE", 26, CHART_BLUE, 100)
    d.rectangle([352, 474, 512, 512], fill=WHITE)
    text(d, 432, 494, "NOT FOR WALKING", 18, INK, 150)


def diagram(d, rng):
    d.rectangle([0, 0, N, N], fill=(248, 247, 240))
    d.rectangle([14, 14, 498, 498], outline=INK, width=4)
    text(d, 256, 42, "AIRPORT DIAGRAM", 36, INK, 460)
    d.line([(60, 420), (440, 130)], fill=INK, width=26)
    d.line([(70, 190), (450, 330)], fill=INK, width=22)
    for p in (((90, 440), (468, 152)), ((120, 180), (130, 380)), ((330, 270), (400, 420)), ((260, 240), (330, 200))):
        d.line(p, fill=(150, 150, 146), width=9)
    d.polygon([(330, 380), (450, 380), (450, 440), (330, 440)], fill=(190, 190, 184), outline=INK)
    d.rectangle([350, 396, 430, 424], fill=INK)
    text(d, 390, 462, "TERMINAL", 22, INK, 140)
    for x, y, s in ((52, 446, "3"), (456, 108, "21"), (48, 170, "10"), (474, 346, "28"), (112, 290, "A"), (386, 330, "B"), (316, 190, "C")):
        text(d, x, y, s, 30, INK, 60)
    d.ellipse([196, 296, 236, 336], fill=RED)
    text(d, 216, 316, "!", 32, WHITE, 40)
    text(d, 200, 360, "THEM", 28, RED, 120)
    text(d, 150, 470, "HOT SPOT 1: DO NOT STOP", 24, RED, 240)


def posters(d, rng):
    """Four in one: Detroit, the bridge, the dunes, anywhere else."""
    def frame(x, y, back, title, under, ink):
        d.rectangle([x, y, x + 256, y + 256], fill=back)
        d.rectangle([x, y + 196, x + 256, y + 256], fill=ink)
        text(d, x + 128, y + 216, title, 34, WHITE, 236)
        text(d, x + 128, y + 243, under, 17, SAND, 236)
    frame(0, 0, (236, 150, 70), "DETROIT", "IT WAS LIKE THIS BEFORE", NAVY)
    d.ellipse([84, 30, 172, 118], fill=(250, 214, 110))
    for q, h in enumerate((60, 96, 80, 132, 150, 132, 74, 100, 56)):
        d.rectangle([14 + q * 26, 196 - h, 36 + q * 26, 196], fill=(52, 44, 74))
    frame(256, 0, (150, 200, 222), "MACKINAW", "FIVE MILES, NO SHOULDER", (30, 78, 90))
    d.rectangle([256, 150, 512, 196], fill=(46, 110, 142))
    for x in (316, 452):
        d.rectangle([x - 7, 34, x + 7, 176], fill=(240, 240, 230))
    d.line([(256, 134), (512, 134)], fill=(40, 90, 70), width=10)
    d.line([(256, 100), (316, 38), (350, 96), (384, 118), (418, 96), (452, 38), (512, 100)], fill=(40, 90, 70), width=5)
    frame(0, 256, (190, 222, 232), "THE DUNES", "RUN DOWN. CRAWL UP.", (150, 92, 40))
    d.polygon([(0, 452), (0, 340), (110, 300), (190, 380), (256, 452)], fill=(238, 206, 140))
    d.polygon([(110, 300), (190, 380), (256, 452), (130, 452)], fill=(214, 176, 108))
    d.rectangle([190, 420, 256, 452], fill=(40, 120, 170))
    frame(256, 256, (246, 214, 84), "ANYWHERE", "BUT HERE. ONE WAY FROM $49", RED)
    plane(d, 384, 356, 84, 48, NAVY)


def rules(d, rng):
    """What may not come along."""
    d.rectangle([0, 0, N, N], fill=(250, 250, 248))
    d.rectangle([0, 0, N, 82], fill=NAVY)
    text(d, 256, 42, "NOT IN YOUR CARRY-ON", 42, WHITE, 480)
    for k, s in enumerate(("KNIVES", "AXES", "BIG SHAMPOO", "SNOW GLOBES", "CROSSBOWS", "THE BITTEN")):
        x, y = 88 + (k % 3) * 168, 172 + (k // 3) * 186
        d.ellipse([x - 66, y - 66, x + 66, y + 66], fill=WHITE, outline=RED, width=12)
        if k == 0:
            d.polygon([(x - 34, y + 8), (x + 20, y - 26), (x + 32, y - 10), (x - 24, y + 22)], fill=(120, 126, 134))
            d.line([(x - 44, y + 34), (x - 24, y + 14)], fill=(90, 60, 36), width=14)
        elif k == 1:
            d.line([(x - 24, y + 40), (x + 14, y - 36)], fill=(120, 80, 44), width=10)
            d.polygon([(x + 2, y - 40), (x + 42, y - 30), (x + 38, y + 4), (x + 4, y - 12)], fill=RED)
        elif k == 2:
            d.rounded_rectangle([x - 24, y - 20, x + 24, y + 44], 10, fill=(80, 170, 170))
            d.rectangle([x - 9, y - 42, x + 9, y - 20], fill=INK)
        elif k == 3:
            d.ellipse([x - 34, y - 40, x + 34, y + 28], fill=SKY)
            d.polygon([(x, y - 26), (x + 16, y + 16), (x - 16, y + 16)], fill=(40, 110, 60))
            d.rectangle([x - 30, y + 24, x + 30, y + 44], fill=(110, 60, 40))
        elif k == 4:
            d.arc([x - 44, y - 40, x + 44, y + 48], 200, 340, fill=(110, 70, 40), width=9)
            d.line([(x, y - 44), (x, y + 44)], fill=(110, 70, 40), width=9)
            d.line([(x - 40, y - 8), (x + 40, y - 8)], fill=INK, width=3)
        else:
            d.ellipse([x - 24, y - 44, x + 24, y + 6], fill=(130, 158, 110))
            d.rectangle([x - 28, y + 4, x + 28, y + 46], fill=(90, 80, 74))
            for e in (-10, 10):
                d.ellipse([x + e - 5, y - 26, x + e + 5, y - 16], fill=WHITE)
        d.line([(x - 46, y - 46), (x + 46, y + 46)], fill=RED, width=11)
        text(d, x, y + 86, s, 24, INK, 160)
    d.rectangle([0, 458, N, N], fill=AMBER)
    text(d, 256, 486, "PUT THEM IN THE AMNESTY BOX", 30, INK, 480)


def safety(d, rng):
    """The card in the pocket of the seat, four pictures."""
    d.rectangle([0, 0, N, N], fill=(236, 240, 242))
    d.rectangle([0, 0, N, 60], fill=RED)
    text(d, 256, 31, "SAFETY ON BOARD", 38, WHITE, 480)
    for k, s in enumerate(("BUCKLE UP", "YOUR MASK FIRST", "HEAD DOWN", "LEAVE YOUR BAGS")):
        x, y = 10 + (k % 2) * 250, 72 + (k // 2) * 220
        d.rectangle([x, y, x + 242, y + 210], fill=(200, 224, 236), outline=INK, width=4)
        cx, cy = x + 121, y + 92
        d.rounded_rectangle([cx - 56, cy - 40, cx - 22, cy + 70], 10, fill=NAVY)
        if k < 3:
            lean = 34 if k == 2 else 0
            d.line([(cx - 14, cy + 50), (cx - 6 + lean, cy - 4 + lean * 0.6)], fill=(230, 150, 60), width=34)
            d.ellipse([cx - 24 + lean * 1.6, cy - 60 + lean, cx + 16 + lean * 1.6, cy - 20 + lean], fill=(232, 190, 150))
            d.line([(cx - 14, cy + 58), (cx + 40, cy + 58)], fill=(80, 80, 100), width=26)
            if k == 0:
                d.line([(cx - 30, cy + 36), (cx + 6, cy + 48)], fill=INK, width=9)
            if k == 1:
                d.line([(cx + 10, cy - 80), (cx + 14, cy - 34)], fill=AMBER, width=4)
                d.ellipse([cx + 4, cy - 40, cx + 28, cy - 18], fill=AMBER)
        else:
            d.polygon([(cx - 20, cy - 60), (cx + 90, cy + 70), (cx + 50, cy + 80), (cx - 50, cy - 40)], fill=AMBER)
            d.ellipse([cx + 4, cy - 34, cx + 34, cy - 4], fill=(232, 190, 150))
            d.line([(cx + 26, cy), (cx + 50, cy + 30)], fill=(80, 120, 80), width=24)
        text(d, x + 121, y + 190, s, 24, INK, 230)


def covers(d, rng):
    """Magazines and paperbacks, four rows of six."""
    names = [("PLANE", "& PAIN"), ("LAKE", "REGRET"), ("PEOPLE", "WHO BITE"), ("GUNS", "& GRAVY"), ("BETTER", "BUNKERS"), ("SNOW", "MONTHLY"), ("DEER", "ME"), ("LAYOVER", "TODAY"), ("CROSS", "WORDS"), ("ROAD &", "TRACKED"), ("CAT", "FANCIER"), ("MONEY", "WAS IT"),
             ("GONE", "UP NORTH"), ("THE LAST", "PASTY"), ("DEAD", "OF WINTER"), ("GATE 13", "A NOVEL"), ("LOVE IN", "TOLEDO"), ("THE BRIDGE", "KEEPER"), ("WHO?", "HIM?"), ("FEAR OF", "LANDING"), ("50 SHADES", "OF SNOW"), ("HOW TO", "LEAVE"), ("EAT PRAY", "RUN"), ("DUNE", "BUGGED")]
    cols = [(196, 44, 40), (30, 84, 150), (236, 186, 50), (40, 110, 70), (120, 50, 110), (30, 34, 44), (226, 120, 44), (84, 170, 190)]
    d.rectangle([0, 0, N, N], fill=(60, 50, 44))
    for k, (a, b) in enumerate(names):
        x, y = 5 + (k % 6) * 85, 5 + (k // 6) * 127
        c = cols[(k * 5 + k // 6) % 8]
        d.rectangle([x, y, x + 77, y + 117], fill=c)
        ink = INK if sum(c) > 420 else WHITE
        text(d, x + 39, y + 16, a, 24, ink, 70)
        text(d, x + 39, y + 104, b, 17, ink, 70)
        s = shade(c, 0.6)
        if k % 3 == 0:
            plane(d, x + 39, y + 60, 30, 30 + k * 20, WHITE)
        elif k % 3 == 1:
            d.ellipse([x + 18, y + 36, x + 60, y + 78], fill=(232, 196, 160))
            d.rectangle([x + 14, y + 74, x + 64, y + 90], fill=s)
        else:
            d.polygon([(x + 8, y + 88), (x + 30, y + 44), (x + 46, y + 68), (x + 58, y + 54), (x + 70, y + 88)], fill=s)


def photos(d, rng):
    """Six framed photographs: first flights, big days, a warbird, somebody with a goose."""
    d.rectangle([0, 0, N, N], fill=(206, 196, 176))
    for k, s in enumerate(("FIRST SOLO 1948", "OPENING DAY", "THE MAIL PLANE", "B-24 NO. 5,000", "ROY AND GOOSE", "BLIZZARD OF 78")):
        x, y = 12 + (k % 2) * 250, 10 + (k // 2) * 168
        d.rectangle([x, y, x + 238, y + 156], fill=(48, 36, 28))
        old = k in (0, 2, 3)
        d.rectangle([x + 10, y + 10, x + 228, y + 92], fill=(200, 192, 172) if old else (150, 194, 220))
        d.rectangle([x + 10, y + 92, x + 228, y + 122], fill=(140, 132, 112) if old else ((120, 150, 90) if k != 5 else (240, 242, 244)))
        c = (90, 84, 74) if old else (190, 60, 40)
        if k == 4:
            d.ellipse([x + 80, y + 30, x + 108, y + 58], fill=(226, 184, 146))
            d.rectangle([x + 76, y + 56, x + 112, y + 118], fill=(60, 80, 120))
            d.ellipse([x + 130, y + 80, x + 176, y + 112], fill=(120, 100, 80))
            d.line([(x + 170, y + 90), (x + 178, y + 56)], fill=INK, width=9)
        else:
            m = y + 84
            d.rounded_rectangle([x + 50, m - 16, x + 184, m + 6], 10, fill=c)
            d.polygon([(x + 50, m - 8), (x + 40, m - 40), (x + 62, m - 40), (x + 78, m - 12)], fill=c)
            d.rectangle([x + 104, m - (34 if k in (0, 2) else 4), x + 156, m - (28 if k in (0, 2) else -3)], fill=shade(c, 0.6))
            d.line([(x + 186, m - 26), (x + 186, m + 14)], fill=INK, width=4)
            for q in (84, 160):
                d.ellipse([x + q - 8, m + 6, x + q + 8, m + 22], fill=INK)
        d.rectangle([x + 10, y + 126, x + 228, y + 148], fill=(230, 222, 200))
        text(d, x + 119, y + 137, s, 19, INK, 210)


def freight(d, rng):
    """The side of a container that fits a freighter's belly: ribs, a name, scars."""
    d.rectangle([0, 0, N, N], fill=(186, 190, 194))
    for q in range(16):
        d.rectangle([q * 32, 0, q * 32 + 5, N], fill=(150, 154, 160))
    d.rectangle([0, 0, N, 22], fill=(120, 124, 130))
    d.rectangle([0, 490, N, N], fill=(120, 124, 130))
    d.rectangle([60, 120, 452, 270], fill=(76, 30, 120))
    text(d, 256, 196, "FEDUP", 128, WHITE, 370)
    text(d, 256, 310, "AKE 44708 FU", 40, INK, 380)
    text(d, 256, 356, "MAX GROSS 1588 KG", 26, INK, 380)
    d.rectangle([80, 400, 210, 462], fill=(230, 90, 40))
    text(d, 145, 431, "THIS SIDE UP", 20, WHITE, 120)
    d.line([(270, 430), (440, 404)], fill=(110, 112, 116), width=7)
    d.line([(300, 462), (420, 448)], fill=(224, 226, 228), width=5)


def rental(d, rng):
    """Four signs of people with cars."""
    for k, (name, under, back, ink) in enumerate((("HURTS", "WE'RE NUMBER ONE. IT HURTS.", (250, 204, 30), INK), ("AVOID", "WE TRY. SOMETIMES.", (196, 30, 38), WHITE), ("BUDGE IT", "PUSH TO START", (32, 74, 150), (250, 170, 50)), ("ENTERPAIN", "WE'LL PICK YOU UP. MAYBE.", (30, 112, 66), WHITE))):
        y = k * 128
        d.rectangle([0, y, N, y + 128], fill=back)
        text(d, 256, y + 52, name, 78, ink, 480)
        text(d, 256, y + 104, under, 26, ink, 480)


PRINTS = [
    ("AP_DEPART", departures, 1, 1, .15), ("AP_RADAR", radar, 1, 1, .15), ("AP_WEATHER", weather, 1, 1, .15), ("AP_XRAY", xray, 1, 1, .15), ("AP_PANEL", cockpit, 1, 1, .20),
    ("AP_CHART", chart, 1, 1, .75), ("AP_DIAGRAM", diagram, 1, 1, .75), ("AP_POSTERS", posters, 1, 1, .50), ("AP_RULES", rules, 1, 1, .50), ("AP_SAFETY", safety, 1, 1, .35), ("AP_COVERS", covers, 1, 1, .30), ("AP_PHOTOS", photos, 1, 1, .45),
    ("AP_FREIGHT", freight, 1, 1, .45), ("AP_RENTAL", rental, 1, 1, .40),
]
