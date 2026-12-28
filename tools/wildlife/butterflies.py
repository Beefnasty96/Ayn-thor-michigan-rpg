"""Butterflies of Michigan: two wings that hinge at a thin body. Modeled with wings 1 m long and made small by their scale."""
import numpy as np

from deer import mix
from shapes import Model, Pose, Skeleton, smooth

C = lambda *a: np.array(a, float)
BLACK, WHITE = C(0.035, 0.03, 0.03), C(0.95, 0.94, 0.90)
FORE = [(0.02, 0.10), (0.30, 0.42), (0.62, 0.68), (0.90, 0.76), (0.98, 0.66), (0.92, 0.42), (0.84, 0.20), (0.70, 0.02), (0.40, -0.04), (0.06, -0.02)]
HIND = [(0.04, 0.03), (0.38, 0.02), (0.66, -0.04), (0.78, -0.22), (0.76, -0.44), (0.62, -0.62), (0.46, -0.72), (0.30, -0.70), (0.14, -0.58), (0.03, -0.30)]
TAILED = [(0.04, 0.03), (0.38, 0.02), (0.64, -0.06), (0.72, -0.26), (0.68, -0.50), (0.60, -0.68), (0.62, -1.02), (0.46, -0.74), (0.26, -0.72), (0.04, -0.40)]
ROWS = [0.12, 0.45, 0.74, 0.88, 1.0]

# name: (length of a wing, tailed, wings above, wings below, paint(c, rho, col, x, z, fore))


def _monarch(c, r, k, x, z, fore):
    vein = (k % 2 == 1) & (r > 0.2)
    c = np.where(vein[:, None], c * 0.30, c)
    c = np.where((r > 0.86)[:, None], BLACK, c)
    c = np.where(((r > 0.86) & (r < 0.95) & (k % 2 == 0))[:, None], WHITE, c)
    return np.where((fore & (x > 0.80) & (r > 0.7))[:, None], BLACK, c)


def _tiger(c, r, k, x, z, fore):
    stripe = fore & (((k == 2) | (k == 4)) & (r > 0.4) | (r < 0.2))
    c = np.where(stripe[:, None], BLACK, c)
    c = np.where((r > 0.86)[:, None], BLACK, c)
    c = np.where((fore & (r > 0.86) & (r < 0.95) & (k % 2 == 0))[:, None], C(0.92, 0.80, 0.30), c)
    return np.where((~fore & (r > 0.8) & (r < 0.95) & (k >= 5) & (k % 2 == 1))[:, None], C(0.16, 0.30, 0.66), c)


def _black(c, r, k, x, z, fore):
    c = np.where(((r > 0.70) & (r < 0.80) & (k % 2 == 0) | (r > 0.86) & (r < 0.95) & (k % 2 == 1))[:, None], C(0.92, 0.80, 0.34), c)
    return np.where((~fore & (r > 0.8) & (r < 0.95) & (k >= 4) & (k % 2 == 0))[:, None], C(0.16, 0.32, 0.70), c)


def _white(c, r, k, x, z, fore):
    c = np.where((fore & (k >= 2) & (k <= 4) & (r > 0.95))[:, None], C(0.20, 0.19, 0.18), c)
    return np.where((fore & (k == 6) & (r > 0.7) & (r < 0.8))[:, None], C(0.20, 0.19, 0.18), c)


def _sulphur(c, r, k, x, z, fore):
    c = np.where(((r > 0.86) & (k >= 2))[:, None], C(0.12, 0.10, 0.06), c)
    return np.where((~fore & (k == 4) & (r > 0.4) & (r < 0.5))[:, None], C(0.90, 0.46, 0.12), c)


def _cloak(c, r, k, x, z, fore):
    c = np.where((r > 0.95)[:, None], C(0.93, 0.85, 0.58), c)
    return np.where(((r > 0.84) & (r < 0.95) & (k % 2 == 0))[:, None], C(0.20, 0.34, 0.72), c)


def _blue(c, r, k, x, z, fore):
    c = np.where((r > 0.95)[:, None], C(0.82, 0.84, 0.88), c)
    return np.where((~fore & (r > 0.8) & (r < 0.95) & (k >= 3) & (k % 2 == 0))[:, None], C(0.88, 0.46, 0.14), c)


def _admiral(c, r, k, x, z, fore):
    c = np.where((fore & (r > 0.6) & (r < 0.8) & (k >= 2))[:, None], C(0.86, 0.26, 0.07), c)
    c = np.where((~fore & (r > 0.8) & (k >= 2))[:, None], C(0.86, 0.26, 0.07), c)
    return np.where((fore & (r > 0.8) & (r < 0.95) & (k >= 2) & (k <= 4))[:, None], WHITE, c)


KINDS = {
    "monarch": (0.052, False, C(0.88, 0.38, 0.05), C(0.88, 0.55, 0.20), _monarch),
    "swallowtail": (0.058, True, C(0.93, 0.76, 0.14), C(0.93, 0.84, 0.44), _tiger),
    "black_swallowtail": (0.048, True, BLACK * 1.3, C(0.09, 0.08, 0.075), _black),
    "cabbage_white": (0.030, False, C(0.93, 0.93, 0.88), C(0.88, 0.89, 0.66), _white),
    "sulphur": (0.030, False, C(0.93, 0.84, 0.22), C(0.86, 0.84, 0.42), _sulphur),
    "mourning_cloak": (0.042, False, C(0.23, 0.075, 0.055), C(0.12, 0.085, 0.07), _cloak),
    "karner_blue": (0.019, False, C(0.26, 0.36, 0.80), C(0.66, 0.68, 0.72), _blue),
    "red_admiral": (0.033, False, C(0.11, 0.075, 0.055), C(0.22, 0.17, 0.13), _admiral),
}


def butterfly(name):
    size, tailed, above, below, paint = KINDS[name]
    s = Skeleton()
    s.add("root", None, (0, 0, 0))
    s.add("body", "root", (0, 0.12, 0))
    s.both("wing", "body", (0.025, 0.14, 0))
    m = Model(s)
    for fore, line in ((True, FORE), (False, TAILED if tailed else HIND)):
        line = np.array(line)
        g = np.array([[(0.025 + x * r, 0.14 + (0.012 if fore else 0.0) + 0.03 * r * (1 - r), z * r) for x, z in line] for r in ROWS])
        n = len(line)

        def color(base):
            def f(v):
                k = np.tile(np.arange(n), len(ROWS))
                r = np.repeat(ROWS, n)
                c = np.tile(base, (len(v), 1)) * (0.90 + 0.1 * r)[:, None]
                return paint(c, r, k, v[:, 0], v[:, 2], np.full(len(v), fore))
            return f
        # The outline runs from the front to the back.
        m.plate(g, color(above), color(below), "wing", mirror=True, thick=0.008)
    m.tube([(0, 0.13, 0.34), (0, 0.135, 0.26), (0, 0.13, 0.08), (0, 0.11, -0.12), (0, 0.10, -0.48)], [0.018, 0.045, 0.060, 0.042, 0.012], 5, C(0.07, 0.055, 0.045), "body")
    m.tube([(0.02, 0.15, 0.32), (0.13, 0.22, 0.52), (0.19, 0.25, 0.62)], [0.009, 0.007, 0.012], 3, C(0.07, 0.055, 0.045), "body", mirror=True)
    m.scale = size * 1.25                    # a little larger than life, or nobody would see one
    m.hits = [("body", (0, 0.13, 0.25), (0, 0.11, -0.4), 0.25, "vitals")]
    return m


def clips(m):
    b = m.bones
    tau = 2 * np.pi

    def wings(a):
        p = Pose(b)
        p.set("wingL", 0, 0, a)
        p.set("wingR", 0, 0, -a)
        return p
    fly = []
    for q in range(16):
        t = q / 16
        p = wings(24 + 56 * np.cos(tau * t))
        p.move["root"] = (0, -0.22 * np.cos(tau * t), 0)
        p.set("body", -12 + 8 * np.sin(tau * t))
        fly.append(p)
    idle = [wings(44 + 40 * np.cos(tau * q / 24)) for q in range(24)]
    glide = [wings(16 + 4 * np.cos(tau * q / 8)) for q in range(8)]
    dead = wings(4)
    dead.move["root"] = (0, -0.10, 0)
    return {"idle": (idle, 2.6, True), "fly": (fly, 0.16, True), "glide": (glide, 0.6, True), "die": ([wings(30), dead], 0.2, False)}
