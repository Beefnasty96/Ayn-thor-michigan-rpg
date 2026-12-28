"""Helpers for prints that are drawn with PIL: words with a rim, sunbursts, neon, posters, letter boards.
Used by make_weed_textures.py and gun_pawn_prints.py."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from make_furniture_textures import N, _font, fat, picture

INK, PAPER, CREAM = (22, 18, 24), (250, 246, 234), (250, 238, 206)


def turn(x, y, a):
    return x * np.cos(a) - y * np.sin(a), x * np.sin(a) + y * np.cos(a)


def rays(d, cx, cy, a, b, n=12, r=720):
    d.rectangle([0, 0, N, N], fill=a)
    for q in range(n):
        a0, a1 = q * 2 * np.pi / n, (q + 0.5) * 2 * np.pi / n
        d.polygon([(cx, cy), (cx + r * np.cos(a0), cy + r * np.sin(a0)), (cx + r * np.cos(a1), cy + r * np.sin(a1))], fill=b)


def fade(d, w, h, top, low):
    for y in range(h):
        k = y / h
        d.line([(0, y), (w, y)], fill=tuple(int(a + (b - a) * k) for a, b in zip(top, low)))


def fit(d, x, y, text, px, wide, *more, **kw):
    while _font(px).getlength(text) * 1.12 > wide:
        px -= 2
    fat(d, x, y, text, px, *more, **kw)


def letters(im, text, px, x, y, wide, top, low, edge, thick, gap=0.0):
    """A word in fading colours with a dark rim, letter by letter; x, y: its middle."""
    f = _font(px)
    k = max(1, round(px * thick))
    step_ = 2 * k + px * gap
    while f.getlength(text) + step_ * (len(text) - 1) > wide:
        px -= 4
        f, k = _font(px), max(1, round(px * thick))
        step_ = 2 * k + px * gap
    mask, rim = Image.new("L", im.size, 0), Image.new("L", im.size, 0)
    m, r = ImageDraw.Draw(mask), ImageDraw.Draw(rim)
    at = x - (f.getlength(text) + step_ * (len(text) - 1)) / 2
    base = y + f.getbbox("H", anchor="ls")[1] / -2
    for ch in text:
        m.text((at, base), ch, font=f, fill=255, anchor="ls", stroke_width=k, stroke_fill=255)
        r.text((at, base), ch, font=f, fill=255, anchor="ls", stroke_width=k + max(4, round(px * 0.055)), stroke_fill=255)
        at += f.getlength(ch) + step_
    im.paste(edge, (0, 0), rim)
    ramp = Image.new("RGB", (1, 256))
    h = f.getbbox("H", anchor="ls")[1]
    for q in range(256):
        u = np.clip((q / 255 * im.size[1] - (base + h)) / -h, 0, 1)
        ramp.putpixel((0, q), tuple(int(a + (b - a) * u) for a, b in zip(top, low)))
    im.paste(ramp.resize(im.size), (0, 0), mask)


def third(make, k):
    def draw_(t):
        w = 5 * N / 3
        im = make().crop((round(k * w), 0, round((k + 1) * w), N)).resize((N, N), Image.LANCZOS)
        t.c = np.asarray(im, float) / 255
        t.m[:] = 0
    return draw_


def image(make):
    """A layer from a function that gives a picture of N x N."""
    def draw_(t):
        t.c = np.asarray(make(t.rng).convert("RGB"), float) / 255
        t.m[:] = 0
    return draw_


def board(lines_, red):
    """Black letters slid into rails on a lit white board."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=(246, 244, 232))
        for k, line in enumerate(lines_):
            y = 66 + k * 128
            d.rectangle([0, y + 52, N, y + 58], fill=(196, 194, 184))
            size = min(92, int(92 * 460 / _font(92).getlength(line)))
            for q, ch in enumerate(line):
                x = N / 2 + _font(size).getlength(line[:q]) - _font(size).getlength(line) / 2
                d.text((x, y + 44 + rng.uniform(-3, 3)), ch, font=_font(size), fill=(24, 22, 22) if k != 1 else red, anchor="ls")
    return lambda t: picture(t, go)


def poster(a, b, top, art, low, ink=CREAM):
    def go(d, rng):
        rays(d, 256, 270, a, b, 12)
        art(d)
        fit(d, N / 2, 64, top, 88, 470, ink, edge=INK)
        fit(d, N / 2, 454, low, 66, 470, ink, edge=INK)
    return lambda t: picture(t, go)


def glow(draw_, ground=(18, 14, 24)):
    """Glass tubes with gas in them, on black."""
    def make(rng):
        im = Image.new("RGB", (N, N), 0)
        draw_(ImageDraw.Draw(im))
        a = np.asarray(im, float)
        halo = np.asarray(im.resize((128, 128)).filter(ImageFilter.GaussianBlur(5)).resize((N, N), Image.BICUBIC), float)
        core = np.asarray(im.filter(ImageFilter.MinFilter(5)), float)
        return Image.fromarray(np.clip(np.array(ground) + a * 0.9 + halo * 0.9 + core * 0.5, 0, 255).astype(np.uint8))
    return image(make)


def tube(d, text, y, px, col, w=7, wide=470):
    while _font(px).getlength(text) > wide:
        px -= 4
    d.text((256, y), text, font=_font(px), fill=(0, 0, 0), anchor="mm", stroke_width=w, stroke_fill=col)


def mural(cols, art):
    """A wall painting that repeats sideways."""
    def go(d, rng):
        d.rectangle([0, 0, N, N], fill=cols[0])
        for q, col in enumerate(cols[1:]):
            y = 250 + q * 62
            pts = [(x, y + 44 * np.sin((x / N + q * 0.21) * 2 * np.pi)) for x in range(0, N + 8, 8)]
            d.polygon(pts + [(N, N), (0, N)], fill=col)
        art(d)
    return lambda t: picture(t, go)


def plain(col):
    def draw_(t):
        t.c[:] = np.array(col) / 255
    return draw_
