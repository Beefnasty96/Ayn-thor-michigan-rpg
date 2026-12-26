"""Draws the bark: one seamless square per kind, 1.62 m wide and high, 256 pixels (48 per foot, texel.py)."""
import numpy as np

SIZE = 256
FINE = 2
METERS = 1.6256

rng = np.random.default_rng(1)


def noise(n, fx, fy, seed, octaves=4, gain=.55):
    """Seamless value noise, 0 to 1; fx, fy: cells across and up."""
    r = np.random.default_rng(seed)
    out = np.zeros((n, n), np.float32)
    amp = 1.0
    for _ in range(octaves):
        fx_, fy_ = max(1, int(fx)), max(1, int(fy))
        g = r.random((fy_, fx_)).astype(np.float32)
        y = np.arange(n) / n * fy_
        x = np.arange(n) / n * fx_
        y0, x0 = y.astype(int), x.astype(int)
        ty, tx = y - y0, x - x0
        ty, tx = (ty * ty * (3 - 2 * ty))[:, None], (tx * tx * (3 - 2 * tx))[None]
        a = g[y0][:, x0] * (1 - tx) + g[y0][:, (x0 + 1) % fx_] * tx
        b = g[(y0 + 1) % fy_][:, x0] * (1 - tx) + g[(y0 + 1) % fy_][:, (x0 + 1) % fx_] * tx
        out += amp * (a * (1 - ty) + b * ty)
        amp *= gain
        fx, fy = fx * 2, fy * 2
        if fx > n / 2 or fy > n / 2:
            break
    lo, hi = out.min(), out.max()
    return (out - lo) / (hi - lo)


def cells(n, fx, fy, seed, jitter=.9):
    """Seamless cells: distance to the edge between two, and a number per cell."""
    r = np.random.default_rng(seed)
    px = (np.arange(fx) + .5 + (r.random((fy, fx)) - .5) * jitter)
    py = (np.arange(fy)[:, None] + .5 + (r.random((fy, fx)) - .5) * jitter)
    val = r.random((fy, fx))
    Y, X = np.meshgrid(np.arange(n) / n * fy, np.arange(n) / n * fx, indexing="ij")
    d1 = np.full((n, n), 9.0)
    d2 = np.full((n, n), 9.0)
    v = np.zeros((n, n))
    cy, cx = Y.astype(int), X.astype(int)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            iy, ix = (cy + oy) % fy, (cx + ox) % fx
            dx = px[iy, ix] + np.floor((cx + ox) / fx) * fx - X
            dy = py[iy, ix] + np.floor((cy + oy) / fy) * fy - Y
            d = np.hypot(dx, dy)
            near = d < d1
            d2 = np.where(near, d1, np.minimum(d2, d))
            v = np.where(near, val[iy, ix], v)
            d1 = np.minimum(d1, d)
    return d2 - d1, v


def warp(a, dx, dy):
    n = a.shape[0]
    y, x = np.mgrid[0:n, 0:n]
    return a[(y + dy * n).astype(int) % n, (x + dx * n).astype(int) % n]


def lit(h, k):
    """Light from the upper left on a relief, so that ridges stand out."""
    return 1 + np.clip((h - np.roll(h, (2, 2), (0, 1))) * k, -.45, .40)


def mix(a, b, t):
    return np.asarray(a, float) * (1 - t[..., None]) + np.asarray(b, float) * t[..., None]


def soft(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def ridges(n, across, up, seed, weave=.05, sharp=.45):
    """Long ridges that split and join again; 0 in the furrows, 1 on top."""
    w = noise(n, 5, 3, seed + 9) - .5
    e, v = cells(n, across, up, seed, .95)
    e = warp(e, w * weave * 2, w * .02)
    v = warp(v, w * weave * 2, w * .02)
    return soft(e, .02, sharp), v


def rough(h, low, high, seed, k=1.6, grain=.20):
    n = h.shape[0]
    fine = noise(n, 40, 14, seed + 5, 3)
    c = mix(low, high, np.clip(h * .85 + fine * .25, 0, 1))
    return c * (lit(h + fine * .25, k) * (1 - grain / 2 + grain * fine))[..., None]


def spots(c, n, count, w, h, color, seed, strength=.9, thin=1.0):
    """Short dark marks across the bark, w x h in shares of the picture."""
    r = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n] / n
    m = np.zeros((n, n))
    for _ in range(count):
        cx, cy, s = r.random(), r.random(), r.uniform(.4, 1.3)
        dx = np.abs((x - cx + .5) % 1 - .5) / (w * s)
        dy = np.abs((y - cy + .5) % 1 - .5) / (h * r.uniform(.7, 1.3))
        m = np.maximum(m, np.clip((1 - dx ** 2 - dy ** 2) * 2.5, 0, 1) * r.uniform(.5, 1))
    return mix(np.ones(3), np.ones(3), m) * c * (1 - m[..., None] * strength) + np.asarray(color, float) * (m * strength)[..., None]


def draw(kind):
    """An sRGB picture (float), FINE times too large."""
    n = SIZE * FINE
    N = lambda fx, fy, s, o=4: noise(n, fx, fy, s, o)
    if kind == "furrowed":
        h, v = ridges(n, 24, 3, 1, .05, .85)
        return rough(h, (62, 56, 50), (142, 134, 124), 1) * (.9 + .2 * v[..., None])
    if kind == "deep":
        h, v = ridges(n, 17, 3, 2, .06, .95)
        return rough(h, (48, 42, 38), (138, 128, 116), 2, 2.4, .3) * (.88 + .24 * v[..., None])
    if kind == "ridged_fine":
        h, v = ridges(n, 34, 4, 3, .04, .8)
        return rough(h, (80, 74, 68), (138, 131, 122), 3, 1.1) * (.92 + .16 * v[..., None])
    if kind == "diamond":
        # Ridges that cross: narrow diamonds, as on ashes.
        x, y = np.meshgrid(np.arange(n) / n, np.arange(n) / n)
        w = (N(6, 4, 4) - .5) * .10
        a = np.abs(np.sin(np.pi * (8 * (x + w) + 3 * y)))
        b = np.abs(np.sin(np.pi * (8 * (x + w) - 3 * y)))
        h = soft(np.minimum(a, b) + (N(24, 8, 5) - .5) * .35, .10, .60)
        return rough(h, (70, 65, 60), (150, 143, 134), 4, 1.7)
    if kind == "corky":
        h, v = ridges(n, 24, 10, 5, .05, .9)
        return rough(h, (112, 106, 98), (166, 160, 150), 5, 1.0, .3)
    if kind == "ski_tracks":
        # Red oak: smooth grey stripes run up between the furrows.
        h, v = ridges(n, 16, 2, 6, .05, .55)
        c = rough(h, (54, 49, 46), (118, 111, 104), 6, 1.6)
        flat = soft(h, .75, 1) * soft(v, .45, .55)
        return c * (1 - flat[..., None] * .6) + np.array((160, 155, 148)) * (flat * .6 * (.9 + .2 * N(30, 5, 7)))[..., None]
    if kind == "plates_pale":
        h, v = ridges(n, 22, 6, 8, .05, .75)
        lift = noise(n, 30, 9, 81, 3)
        return rough(h * (.7 + .3 * lift), (96, 90, 82), (178, 171, 160), 8, 1.4, .26) * (.9 + .18 * v[..., None])
    if kind == "plates_dark":
        h, v = ridges(n, 15, 4, 9, .06, .80)
        return rough(h, (46, 40, 37), (118, 106, 98), 9, 1.8, .26) * (.88 + .24 * v[..., None])
    if kind == "blocky":
        h, v = ridges(n, 26, 26, 10, .02, .42)
        return rough(h, (62, 56, 52), (136, 125, 114), 10, 1.6) * (.84 + .3 * v[..., None])
    if kind == "scaly":
        h, v = ridges(n, 26, 9, 11, .05, .60)
        return rough(h * (.6 + .4 * N(20, 12, 12)), (92, 84, 76), (152, 142, 130), 11, 1.2) * (.88 + .22 * v[..., None])
    if kind in ("shaggy", "shagbark"):
        # Long strips that come loose at their ends.
        big = kind == "shagbark"
        h, v = ridges(n, 13 if big else 20, 2 if big else 3, 13, .03, .45)
        y = np.arange(n)[:, None] / n
        curl = (y * (2 if big else 3) + v * 7) % 1.0
        edge = soft(curl, .0, .12) * soft(1 - curl, .0, .05)
        fib = N(60, 5, 14, 3)
        c = mix((92, 86, 78), (164, 157, 146), np.clip(h * .7 + fib * .35, 0, 1)) * (.84 + .28 * v[..., None])
        return c * ((.40 + .60 * edge * soft(h, 0, .5)) * lit(h * 1.2 + curl * .5 * h, 1.8 if big else 1.1))[..., None]
    if kind == "shreddy":
        h, v = ridges(n, 30, 6, 15, .03, .35)
        return rough(h, (92, 82, 72), (150, 138, 124), 15, 1.2, .3) * (.9 + .2 * v[..., None])
    if kind == "smooth":
        c = mix((130, 126, 118), (164, 160, 150), N(4, 7, 16) * .6 + N(30, 40, 17, 2) * .4)
        return spots(c, n, 90, .010, .0035, (190, 182, 166), 18, .5)
    if kind == "beech":
        c = mix((138, 140, 138), (176, 177, 172), N(3, 5, 19) * .65 + N(26, 44, 20, 3) * .35)
        c = spots(c, n, 26, .07, .0035, (116, 118, 116), 21, .4)
        return mix(c / 1.0, (150, 160, 140), np.zeros((n, n))) * (1 - .12 * soft(N(5, 6, 22), .62, .80)[..., None])
    if kind == "striped":
        x = np.arange(n)[None] / n
        w = (N(4, 5, 23) - .5) * .06
        s = soft(np.abs(((x + w) * 13) % 1 - .5) + (N(40, 6, 24) - .5) * .25, .33, .45)
        return mix((92, 112, 74), (186, 194, 170), s) * (.90 + .18 * N(20, 30, 25)[..., None])
    if kind == "birch_white":
        paper = N(3, 9, 26) * .5 + N(8, 60, 27, 2) * .5
        c = mix((206, 202, 192), (238, 235, 227), paper)
        peel = soft(N(4, 8, 28), .74, .84)
        c = mix(np.ones(3), np.ones(3), peel) * c * (1 - peel[..., None]) + np.array((216, 176, 140)) * (peel * (.85 + .2 * N(6, 80, 29, 2)))[..., None]
        c = spots(c, n, 170, .030, .0026, (92, 84, 78), 30, .8)
        return spots(c, n, 7, .075, .020, (44, 40, 38), 31, .95)
    if kind == "birch_yellow":
        strip = N(6, 70, 32, 3)
        c = mix((138, 112, 74), (206, 182, 128), strip)
        curl = soft(N(7, 28, 33, 3), .60, .72)
        c = c * (lit(curl, .55) * (1 - .30 * curl * (1 - strip)))[..., None]
        return spots(c, n, 120, .028, .0025, (92, 74, 52), 34, .6)
    if kind == "birch_river":
        e, v = cells(n, 10, 22, 35, .95)
        e, v = (warp(q, (N(5, 9, 36) - .5) * .14, (N(9, 5, 37) - .5) * .05) for q in (e, v))
        c = mix((150, 104, 80), (224, 184, 154), v * .8 + N(10, 50, 38, 2) * .2)
        return c * ((.62 + .38 * soft(e, .0, .16)) * lit(soft(e, 0, .3), 1.0))[..., None]
    if kind == "aspen":
        c = mix((160, 164, 142), (198, 200, 180), N(3, 6, 39) * .6 + N(24, 40, 40, 2) * .4)
        c = spots(c, n, 60, .012, .006, (92, 90, 76), 41, .8)
        return spots(c, n, 7, .055, .020, (52, 48, 42), 42, .9)
    if kind == "cherry_young":
        c = mix((104, 74, 62), (142, 106, 90), N(4, 18, 43) * .6 + N(12, 60, 44, 2) * .4)
        return spots(c, n, 200, .032, .0040, (182, 154, 130), 45, .75)
    if kind == "cherry_plates":
        # Like burnt cornflakes.
        e, v = cells(n, 20, 17, 46, .9)
        w = N(8, 8, 47) - .5
        e, v = warp(e, w * .05, w * .05), warp(v, w * .05, w * .05)
        cup = soft(e, 0, .5)
        return mix((34, 28, 27), (96, 82, 76), cup * .6 + v * .25 + N(30, 30, 48) * .15) * lit(1 - soft(e, .1, .9), 1.7)[..., None]
    if kind == "sycamore":
        # Olive and grey plates fall off and leave cream-coloured wood.
        a = N(4, 5, 49, 5)
        b = N(6, 7, 50, 5)
        c = mix((222, 216, 194), (232, 228, 212), N(20, 30, 51))
        for q, col, lo in ((a, (168, 168, 136), .46), (b, (128, 124, 100), .60)):
            m = soft(q, lo, lo + .018)
            c = c * (1 - m[..., None]) + np.array(col) * (m * lit(m, .35) * (.9 + .2 * N(30, 40, 52)))[..., None]
        return c
    if kind == "warty":
        c = mix((134, 128, 118), (168, 162, 150), N(8, 12, 53))
        e, v = cells(n, 26, 12, 54, .95)
        w = soft(1 - e * 1.1, .15, .8) * soft(v, .40, .60) * soft(N(12, 6, 55), .35, .60)
        return c * lit(w, 2.0)[..., None] * (1 - .22 * w[..., None])
    if kind == "cedar":
        h, v = ridges(n, 20, 2, 56, .06, .36)
        fib = N(70, 4, 57, 3)
        return mix((86, 72, 60), (168, 150, 130), np.clip(h * .65 + fib * .45, 0, 1)) * (lit(h, 1.2) * (.86 + .26 * v))[..., None]
    if kind == "spruce":
        e, v = cells(n, 30, 24, 58, .95)
        cup = soft(e, 0, .8)
        return mix((86, 72, 64), (152, 134, 120), cup * .55 + v * .45) * lit(cup, .9)[..., None]
    if kind == "fir":
        c = mix((124, 122, 114), (160, 158, 148), N(4, 6, 59) * .6 + N(30, 50, 60, 2) * .4)
        r = np.random.default_rng(61)
        y, x = np.mgrid[0:n, 0:n] / n
        h = np.zeros((n, n))
        for _ in range(110):
            d = np.hypot(((x - r.random() + .5) % 1 - .5) / .011, ((y - r.random() + .5) % 1 - .5) / .006)
            h = np.maximum(h, np.clip(1 - d, 0, 1) ** .5)
        return c * lit(h, 1.2)[..., None] * (1 + .10 * h[..., None])
    if kind == "pine_red":
        e, v = cells(n, 13, 7, 62, .95)
        w = N(7, 7, 63) - .5
        e, v = warp(e, w * .10, w * .06), warp(v, w * .10, w * .06)
        flakes = N(18, 30, 64, 3)
        c = mix((146, 94, 72), (196, 150, 122), np.clip(v * .5 + flakes * .5, 0, 1))
        return c * ((.45 + .55 * soft(e, .01, .35)) * lit(soft(e, 0, .6) + flakes * .4, .9))[..., None]
    if kind == "pine_orange":
        e, v = cells(n, 13, 10, 65, .95)
        flakes = N(14, 22, 66, 4)
        return mix((184, 112, 66), (224, 164, 112), np.clip(v * .4 + flakes * .6, 0, 1)) * ((.84 + .16 * soft(e, 0, .5)) * lit(flakes, .9))[..., None]
    if kind == "pine_dark":
        e, v = cells(n, 24, 11, 67, .95)
        return mix((66, 54, 48), (132, 116, 104), soft(e, 0, .7) * .6 + v * .4) * lit(soft(e, 0, .8), 1.0)[..., None]
    if kind == "twigs_red":
        return spots(mix((132, 44, 40), (172, 62, 52), N(6, 10, 68)), n, 120, .010, .004, (200, 150, 120), 69, .6)
    if kind == "dead":
        # Standing dead wood: silver-grey, cracked along the grain.
        fib = N(50, 3, 70, 4)
        h, v = ridges(n, 12, 1, 71, .05, .16)
        c = mix((112, 104, 94), (182, 176, 166), fib) * (.45 + .55 * h[..., None])
        return spots(c, n, 10, .012, .010, (40, 34, 30), 72, .9)
    raise KeyError(kind)


def picture(kind):
    a = np.clip(draw(kind), 0, 255)
    n = SIZE
    return a.reshape(n, FINE, n, FINE, 3).mean((1, 3)).astype(np.uint8)
