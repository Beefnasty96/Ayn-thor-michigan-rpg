"""What clothes look like: cloth, patterns, seams, buttons and prints, painted where they are on the body.

The textures are tiny (128 pixels for a whole garment), so everything is broad: a button is a dot, a seam a dark line.
Each function changes `c.rgb`; wardrobe.py strings them together."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont

from paint import Noise, mix, smooth

BLACK, WHITE = (0.055, 0.055, 0.062), (0.86, 0.85, 0.82)
STAR_STEEL = (0.60, 0.63, 0.65)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


class Look:
    """A garment on the easel. p: where each pixel is, edge: meters inside the hem, t: along the arm."""

    def __init__(self, canvas, seed):
        c = canvas
        self.canvas, self.noise = c, Noise(seed)
        self.p, self.edge, self.t, self.kind = c.p, c.edge, c.arm_t, np.round(c.kind).astype(int)
        self.x, self.y, self.z = c.p.T
        self.ax = np.abs(self.x)
        self.trunk = self.t < 0.03
        self.front = self.trunk & (self.z > -0.02)
        self.rgb = np.zeros((len(c.p), 3), np.float32)
        # Meters around the trunk, a leg or an arm: so stripes run straight down.
        k = np.clip(self.t, 0, 2)
        leg = (self.y < 0.83) & (self.kind != 1)
        self.around = np.where(self.t > 0.12, np.arctan2(self.z + 0.045 - 0.007 * k, self.ax - np.interp(k, [0, 1, 2], [0.205, 0.281, 0.320])) * 0.056,
                               np.where(leg, np.arctan2(self.ax - 0.10, self.z + 0.02) * 0.075 + 0.075 * np.pi / 2, np.arctan2(self.x, self.z + 0.02) * 0.15))
        self.seed = seed

    def on(self, where, color, amount=1.0):
        self.rgb = mix(self.rgb, color, np.asarray(where, float) * amount)

    def finish(self):
        """Folds and the shade under arms and at hems, the same for all cloth."""
        n = self.noise
        folds = n(self.p, 0.075, 2, (1.0, 0.55, 1.0))
        k = 0.80 + 0.40 * folds
        k *= 1 - 0.22 * smooth(0.012, 0.0, self.edge) * (self.kind < 4)
        k *= 0.88 + 0.12 * smooth(-0.6, 0.6, self.canvas.n[:, 1] + 0.3)
        self.rgb = np.clip(self.rgb * k[:, None], 0, 1)
        return self.canvas.image(self.rgb)


# -------------------------------------------------------------------- cloth

def plain(c, color, grain=0.05):
    c.rgb[:] = color
    c.rgb *= (1 - grain + 2 * grain * c.noise(c.p, 0.006, 1))[:, None]


def denim(c, color, fade=0.5, holes=False):
    plain(c, color, 0.10)
    leg = np.minimum(np.abs(c.ax - 0.10), 0.08)
    worn = np.exp(-(leg / 0.035) ** 2) * (c.z > -0.02) * (smooth(0.95, 0.75, c.y) * smooth(0.25, 0.55, c.y) if c.y.max() < 1.2 else 0.5)
    c.on(worn, np.minimum(np.array(color) * 1.9 + 0.05, 1), fade)
    seam(c, np.array(color) * 0.55)
    if holes:
        knee = np.sqrt(((c.ax - 0.10) / 0.035) ** 2 + ((c.y - 0.50) / 0.022) ** 2) + c.noise(c.p, 0.02, 2) * 0.6
        c.on(smooth(1.15, 0.95, knee) * (c.z > 0), (0.72, 0.72, 0.70), 0.8)


def plaid(c, color, line, second=None, size=0.085):
    plain(c, color)
    a, b = c.around / size, c.y / size
    band = lambda q, w, o=0.0: (np.abs((q + o) % 1 - 0.5) < w / 2).astype(float)
    c.on((band(a, 0.42) + band(b, 0.42)) / 2, line, 0.85)
    if second is not None:
        c.on(np.maximum(band(a, 0.09, 0.5), band(b, 0.09, 0.5)), second, 0.75)


def stripes(c, color, other, size=0.05, share=0.5, up=False, sleeves=True):
    plain(c, color)
    q = c.around if up else c.y + np.where(c.t > 0.03, 0.015, 0)
    m = (q / size) % 1 < share
    c.on(m & (sleeves | c.trunk), other)


def camo(c, colors, size=0.09):
    plain(c, colors[0])
    for k, q in enumerate(colors[1:]):
        c.on(c.noise(c.p + 3.7 * (k + 1), size, 2, (0.7, 1.2, 0.7)) > 0.56 + 0.03 * k, q)


def digital(c, colors, size=0.022):
    q = np.floor(c.p / size) * size
    plain(c, colors[0], 0.02)
    for k, col in enumerate(colors[1:]):
        c.on(c.noise(q + 5.1 * (k + 1), 0.07, 2) > 0.55 + 0.04 * k, col)


def flowers(c, color, petals, size=0.055, dot=0.30):
    plain(c, color)
    q = c.p / size
    cell = np.floor(q)
    rng = np.random.default_rng(c.seed).random((64, 3))
    h = rng[(np.abs(cell @ [7, 31, 61]).astype(int)) % 64]
    d = np.linalg.norm((q - cell - 0.25 - h * 0.5) * [1, 1, 0.6], axis=1)
    for k, col in enumerate(petals):
        c.on((d < dot) & ((h[:, 0] * len(petals)).astype(int) == k), col)
    c.on(d < dot * 0.35, np.minimum(np.array(color) * 0.5 + 0.5, 1))


def dots(c, color, other, size=0.045, dot=0.28):
    plain(c, color)
    a, b = c.around, c.y
    row = np.floor(b / size)
    c.on(np.hypot((a / size + row * 0.5) % 1 - 0.5, (b / size) % 1 - 0.5) < dot, other)


def tie_dye(c, colors):
    r = np.sqrt(c.x ** 2 + (c.y - 1.22) ** 2 + (c.z * 0.3) ** 2) + 0.05 * c.noise(c.p, 0.06, 2)
    a = np.arctan2(c.y - 1.22, c.x)
    k = (r / 0.045 + a / np.pi * 1.5) % len(colors)
    i = k.astype(int) % len(colors)
    pal = np.array(colors, np.float32)
    c.rgb[:] = pal[i] + (pal[(i + 1) % len(colors)] - pal[i]) * smooth(0.6, 1.0, k - k.astype(int))[:, None]


def fade(c, top, low, y0=0.9, y1=1.4):
    c.rgb[:] = np.array(low) + (np.array(top) - np.array(low)) * smooth(y0, y1, c.y)[:, None]


def knit(c, color, size=0.014, strong=0.16):
    plain(c, color)
    c.rgb *= (1 - strong * ((c.around / size) % 1 < 0.45))[:, None]


def nordic(c, color, other):
    knit(c, color)
    for y in (1.34, 1.27, 1.03):
        zig = np.abs((c.around / 0.04) % 1 - 0.5) * 0.045
        c.on((np.abs(c.y - y - zig + 0.011) < 0.007) & c.trunk, other)
        c.on((np.abs(c.y - y + 0.032) < 0.006) & c.trunk, other)
    c.on(np.abs((c.t % 1) - 0.4) < 0.03, other)


def leather(c, color):
    plain(c, color, 0.12)
    c.on(c.noise(c.p, 0.03, 3) > 0.62, np.minimum(np.array(color) * 1.9 + 0.03, 1), 0.45)
    seam(c, np.array(color) * 0.4)


def quilt(c, color, size=0.085):
    plain(c, color, 0.03)
    d = np.where(c.t > 0.03, c.t * 0.30, c.y) / size % 1
    c.rgb *= (0.62 + 0.46 * np.sin(np.clip(d, 0, 1) * np.pi) ** 0.6)[:, None]


def shiny(c, color):
    plain(c, color, 0.02)
    c.on(smooth(0.2, 0.9, c.canvas.n[:, 1] * 0.6 + c.canvas.n[:, 2] * 0.5 + 0.2 * c.noise(c.p, 0.08, 2)), (1, 1, 1), 0.20)


# -------------------------------------------------------------------- details

def seam(c, color, amount=0.55):
    """Down the outside of the legs and the sides."""
    c.on(np.exp(-((c.z + 0.02) / 0.006) ** 2) * (c.ax > 0.10) * c.trunk, color, amount)


def hem(c, color, wide=0.012, amount=1.0, where=None):
    m = (c.edge < wide) & (c.kind == 0)
    if where == "sleeves":
        m &= c.t > 0.03
    if where == "neck":
        m &= c.trunk & (c.y > 1.36)
    if where == "bottom":
        m &= c.trunk & (c.y < 1.2)
    c.on(m, color, amount)


def part(c, kind, color, amount=1.0):
    """Collars and hoods are 2, straps 3, pockets 4, and brims, skirts and boxes 1."""
    c.on(c.kind == kind, color, amount)


def sleeves(c, color, at=0.10):
    c.on(c.t > at, color)


def yoke(c, color, y=1.33):
    c.on(c.trunk & (c.y > y - 0.10 * np.clip(0.10 - c.ax, 0, 0.1)), color)


def buttons(c, color=WHITE, line=None, step=0.075, top=1.44, low=0.86):
    f = c.front & (c.y < top) & (c.kind == 0)
    if line is not None:
        c.on(f & (np.abs(c.ax - 0.014) < 0.0028), line, 0.8)
    c.on(f & (np.hypot(c.x, (c.y - low) % step - step / 2) < 0.0062) & (c.y > low), color)


def zipper(c, color=(0.55, 0.56, 0.58), top=1.5, low=0.0, wide=0.0045):
    f = c.front & (c.y < top) & (c.y > low) & ~((c.y < 0.87) & (c.kind == 0))      # down a coat, but not down the inside of a suit's legs
    c.on(f & (c.ax < wide + 0.004), np.array(color) * 0.45)
    c.on(f & (c.ax < wide), color)


def pocket(c, x=0.085, y=1.27, wide=0.075, high=0.085, color=None, line=None, both=True, flap=False):
    d = np.maximum(np.abs((c.ax if both else c.x) - x) / wide, np.abs(c.y - y) / high) * 2
    f = c.front & (c.kind == 0)
    if color is not None:
        c.on(f & (d < 1), color)
    line = np.array(line) if line is not None else c.rgb.mean(0) * 0.45
    c.on(f & (d < 1) & (np.maximum(np.abs((c.ax if both else c.x) - x) - wide / 2, np.abs(c.y - y) - high / 2) > -0.0065), line, 0.75)
    if flap:
        c.on(f & (c.y > y + high * 0.12) & (d < 1), line, 0.35)


def pants_front(c, line, belt=None, buckle=(0.72, 0.66, 0.42), waist=0.975):
    f = (c.z > 0.0) & c.trunk
    c.on(f & (np.abs(c.x) < 0.004) & (c.y > 0.86) & (c.y < waist), line, 0.6)
    c.on(f & (np.abs(c.y - 0.935 + (c.ax - 0.09) * 0.8) < 0.0045) & (c.ax > 0.06), line, 0.6)
    b = (c.z < -0.03) & c.trunk & (np.abs(c.ax - 0.075) < 0.045) & (np.abs(c.y - 0.885) < 0.05)
    c.on(b & ((np.abs(np.abs(c.ax - 0.075) - 0.041) < 0.0045) | (np.abs(np.abs(c.y - 0.885) - 0.046) < 0.0045)), line, 0.6)
    if belt is not None:
        c.on((c.y > waist - 0.040) & (c.y < waist + 0.03) & c.trunk, belt)
        c.on(f & (c.ax < 0.020) & (c.y > waist - 0.036) & (c.y < waist - 0.004), buckle)


def cargo(c, line):
    """Big pockets on the sides of the thighs."""
    m = (c.ax > 0.135) & (np.abs(c.y - 0.62) < 0.075) & (np.abs(c.z + 0.02) < 0.075)
    c.on(m, np.minimum(c.rgb.mean(0) * 1.12, 1), 0.7)
    c.on((c.ax > 0.135) & (np.abs(np.abs(c.y - 0.62) - 0.073) < 0.006) & (np.abs(c.z + 0.02) < 0.078), line, 0.8)
    c.on((c.ax > 0.135) & (np.abs(c.y - 0.665) < 0.005) & (np.abs(c.z + 0.02) < 0.075), line, 0.7)


def side_stripe(c, color, count=1, wide=0.010):
    for k in range(count):
        c.on((np.abs(c.z + 0.02 - (k - (count - 1) / 2) * wide * 2.0) < wide / 2) & (np.where(c.t > 0.03, 1.0, c.ax) > 0.09), color)


def tape(c, color=(0.80, 0.82, 0.80), edge=(0.93, 0.45, 0.06), rows=(1.02, 1.16), upright=True):
    """The bright bands of work clothes."""
    m = np.zeros(len(c.p), bool)
    wide = np.zeros(len(c.p), bool)
    for y in rows:
        m |= (np.abs(c.y - y) < 0.013) & c.trunk
        wide |= (np.abs(c.y - y) < 0.023) & c.trunk
    if upright:
        m |= (np.abs(c.ax - 0.095) < 0.012) & c.trunk & (c.y > rows[-1])
        wide |= (np.abs(c.ax - 0.095) < 0.021) & c.trunk & (c.y > rows[-1])
    for k in (0.6, 1.5):
        m |= np.abs(c.t - k) < 0.045
        wide |= np.abs(c.t - k) < 0.08
    c.on(wide, edge)
    c.on(m, color)


def tie(c, color, other=None):
    wide = np.interp(c.y, [1.00, 1.05, 1.38, 1.41, 1.45], [0.002, 0.026, 0.013, 0.011, 0.018])
    m = c.front & (c.ax < wide) & (c.y > 1.0) & (c.y < 1.45)
    c.on(c.front & (c.ax < wide + 0.004) & (c.y > 1.0) & (c.y < 1.45), c.rgb.mean(0) * 0.5, 0.6)
    c.on(m, color)
    if other is not None:
        c.on(m & (((c.y + c.x) / 0.035) % 1 < 0.35), other)


def lapels(c, color):
    d = 0.42 * np.clip(c.y - 1.21, 0, 0.3)
    c.on(c.front & (c.ax < d + 0.036) & (c.y > 1.20) & (c.kind == 0), color)
    c.on(c.front & (np.abs(c.ax - d - 0.036) < 0.0035) & (c.y > 1.20) & (c.kind == 0), np.array(color) * 0.4, 0.8)


def badge(c, color, x=0.085, y=1.30, r=0.016, other=None, wide=1.0):
    d = np.hypot((c.x - x) / wide, c.y - y)
    c.on(c.front & (d < r), color)
    if other is not None:
        c.on(c.front & (d < r * 0.5), other)


def panel(c, color, wide=0.05):
    """Darker sides, as on sports shirts."""
    c.on(c.trunk & (np.abs(c.z + 0.02) < wide) & (c.ax > 0.08) & (c.y < 1.27), color)


def chest_band(c, color, y=1.24, high=0.07, arms=True):
    c.on((c.trunk & (np.abs(c.y - y) < high / 2)) | (arms & (np.abs(c.t - 0.55) < high / 0.6)), color)


# -------------------------------------------------------------------- prints

_prints = {}


def _stamp(what):
    """A picture as a mask, 0 to 1, up to 1 wide: words, or one of the drawings below."""
    if what in _prints:
        return _prints[what]
    im = Image.new("L", (400, 400), 0)
    d = ImageDraw.Draw(im)
    if what in DRAWINGS:
        DRAWINGS[what](d)
    else:
        lines = what.split("|")
        size = 400
        path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
        while size > 20:
            f = ImageFont.truetype(path, size)
            if max(d.textlength(l, font=f) for l in lines) <= 396 and size * 0.95 * len(lines) <= 396:
                break
            size -= 6
        y = 200 - size * 0.95 * len(lines) / 2
        for l in lines:
            d.text((200 - d.textlength(l, font=f) / 2, y - size * 0.10), l, font=f, fill=255)
            y += size * 0.95
    _prints[what] = np.asarray(im, np.float32) / 255
    return _prints[what]


def stamp(c, what, color, y=1.24, size=0.21, x=0.0, back=False, amount=0.95):
    im = _stamp(what)
    side = -1 if back else 1
    u, v = ((c.x - x) * side / size + 0.5) * 400, (0.5 - (c.y - y) / size) * 400
    ok = (u >= 0) & (u < 399) & (v >= 0) & (v < 399) & c.trunk & ((c.z < -0.05) if back else (c.z > 0.0)) & (c.kind < 2)
    m = np.zeros(len(u))
    m[ok] = im[v[ok].astype(int), u[ok].astype(int)]
    c.on(m, color, amount)


def _poly(*pts):
    return lambda d: d.polygon([(x * 4, y * 4) for x, y in pts], fill=255)


def _mitten(d):
    """The two halves of Michigan, roughly."""
    lower = [(38, 98), (36, 84), (31, 70), (33, 56), (39, 44), (45, 37), (52, 36), (60, 40), (64, 48), (62, 58), (66, 60), (73, 52), (79, 60), (78, 74), (71, 84), (67, 98)]
    upper = [(3, 22), (14, 17), (24, 9), (27, 13), (22, 19), (34, 21), (46, 19), (58, 21), (67, 26), (56, 29), (47, 28), (38, 31), (31, 37), (26, 30), (14, 26)]
    for q in (lower, upper):
        d.polygon([(x * 4, y * 4) for x, y in q], fill=255)


def _skull(d):
    d.ellipse((80, 40, 320, 270), fill=255); d.rectangle((130, 230, 270, 350), fill=255)
    for x in (115, 215):
        d.ellipse((x, 130, x + 70, 205), fill=0)
    d.polygon([(200, 205), (180, 245), (220, 245)], fill=0)
    for x in (160, 197, 234):
        d.rectangle((x, 290, x + 8, 350), fill=0)


def _star(d):
    a = np.arange(10) * np.pi / 5 - np.pi / 2
    d.polygon([(200 + np.cos(t) * r, 210 + np.sin(t) * r) for t, r in zip(a, [195, 78] * 5)], fill=255)


def _smile(d):
    d.ellipse((20, 20, 380, 380), fill=255)
    for x in (120, 240):
        d.ellipse((x, 110, x + 40, 180), fill=0)
    d.arc((90, 120, 310, 310), 20, 160, fill=0, width=26)


def _pine(d):
    for y, w in ((20, 80), (110, 120), (200, 165)):
        d.polygon([(200, y), (200 - w, y + 130), (200 + w, y + 130)], fill=255)
    d.rectangle((178, 325, 222, 390), fill=255)


def _paw(d):
    d.ellipse((110, 190, 290, 360), fill=255)
    for x, y in ((40, 130), (115, 50), (215, 50), (290, 130)):
        d.ellipse((x, y, x + 75, y + 105), fill=255)


def _wave(d):
    for y in (90, 200, 310):
        d.line([(x, y + 34 * np.sin(x / 32)) for x in range(10, 392, 6)], fill=255, width=34)


def _fish(d):
    d.ellipse((90, 120, 380, 290), fill=255); d.polygon([(20, 110), (130, 205), (20, 300)], fill=255); d.ellipse((310, 170, 335, 195), fill=0)


def _bolt(d):
    d.polygon([(240, 10), (90, 230), (190, 230), (150, 390), (320, 160), (215, 160), (280, 10)], fill=255)


def _deer(d):
    d.polygon([(150, 190), (250, 190), (225, 380), (175, 380)], fill=255)
    for s in (-1, 1):
        d.line([(200 + s * 30, 195), (200 + s * 80, 110), (200 + s * 130, 20)], fill=255, width=18)
        d.line([(200 + s * 80, 110), (200 + s * 60, 30)], fill=255, width=16)
        d.line([(200 + s * 95, 95), (200 + s * 170, 80)], fill=255, width=16)
        d.polygon([(200 + s * 40, 200), (200 + s * 120, 180), (200 + s * 50, 240)], fill=255)


def _heart(d):
    d.ellipse((40, 60, 210, 230), fill=255); d.ellipse((190, 60, 360, 230), fill=255); d.polygon([(52, 185), (348, 185), (200, 370)], fill=255)


def _cross(d):
    d.rectangle((150, 40, 250, 360), fill=255); d.rectangle((40, 150, 360, 250), fill=255)


def _flag(d):
    for k in range(7):
        d.rectangle((20, 90 + k * 34, 380, 107 + k * 34), fill=255)
    d.rectangle((20, 90, 180, 209), fill=130)


def _car(d):
    d.polygon([(20, 260), (30, 190), (110, 180), (160, 120), (280, 120), (320, 185), (385, 200), (385, 260)], fill=255)
    for x in (70, 270):
        d.ellipse((x, 220, x + 80, 300), fill=255); d.ellipse((x + 22, 242, x + 58, 278), fill=0)


DRAWINGS = {"MITTEN": _mitten, "SKULL": _skull, "STAR": _star, "SMILE": _smile, "PINE": _pine, "PAW": _paw, "WAVE": _wave, "FISH": _fish, "BOLT": _bolt,
            "DEER": _deer, "HEART": _heart, "CROSS": _cross, "FLAG": _flag, "CAR": _car}


# -------------------------------------------------------------------- shoes, hats and the rest

def sole(c, color, high=0.022, toe=None, tongue=None):
    if tongue is not None:
        laces = (c.z > 0.0) & (np.abs(c.ax - 0.100) < 0.022) & (c.y > 0.045)
        c.on(laces, tongue)
        c.on(laces & ((c.z + c.y) / 0.016 % 1 < 0.4), c.rgb.mean(0) * 0.6, 0.7)
    if toe is not None:
        c.on((c.z > 0.135) & (c.y > high), toe)
    c.on(c.y < high, color)


def swoosh(c, color):
    """A slanted flash on the sides of a sports shoe."""
    c.on((np.abs(c.y - 0.050 - (c.z - 0.03) * 0.30) < 0.008) & (c.z > -0.06) & (c.z < 0.10) & (np.abs(c.canvas.n[:, 0]) > 0.45), color)


def cuff(c, color, wide=0.030):
    c.on((c.edge < wide) & (c.kind == 0), color)


def cap_front(c, color):
    c.on((c.z > 0.005) & (c.kind == 0), color)


def cap_badge(c, what, color, size=0.055, y=1.742):
    im = _stamp(what)
    u, v = (c.x / size + 0.5) * 400, (0.5 - (c.y - y) / size) * 400
    ok = (u >= 0) & (u < 399) & (v >= 0) & (v < 399) & (c.z > 0) & (c.kind == 0)
    m = np.zeros(len(u))
    m[ok] = im[v[ok].astype(int), u[ok].astype(int)]
    c.on(m, color)


def hat_band(c, color, y=1.735):
    c.on((c.y < y) & (c.kind == 0), color)


def frame(c, lens, rim, glare=True):
    """Glasses: the lens, a rim around it, and the arms."""
    plain(c, rim, 0.0)
    k = np.abs(((c.ax - 0.0085) / 0.054).clip(0, 1) - 0.5) * 2
    inside = (c.kind == 1) & (k < 0.86) & (np.abs(c.y - 1.658) < 0.0125)
    c.on(inside, lens)
    if glare:
        c.on(inside & (np.abs(c.y - 1.660 - (c.ax - 0.035) * 0.8) < 0.003), WHITE, 0.6)


def bag(c, line, pocket_color=None, flap=1.36):
    if pocket_color is not None:
        c.on(c.kind == 4, pocket_color)
    c.on((c.kind == 1) & (np.abs(c.y - flap) < 0.006), line, 0.9)
    c.on((c.kind == 4) & (np.abs(c.edge - 0.075) < 0.006), line, 0.9)
