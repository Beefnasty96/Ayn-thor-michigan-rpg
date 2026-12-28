"""Squirrels and the cottontail rabbit."""
import numpy as np

from deer import mix
from shapes import Model, Pose, Skeleton, reach, smooth

# back, sides, belly, tail, edge of the tail, feet
SQUIRRELS = {
    "gray": [(0.40, 0.375, 0.34), (0.45, 0.42, 0.375), (0.88, 0.86, 0.82), (0.38, 0.36, 0.33), (0.80, 0.79, 0.76), (0.48, 0.44, 0.38)],
    "black": [(0.055, 0.050, 0.050), (0.075, 0.066, 0.062), (0.085, 0.072, 0.066), (0.050, 0.045, 0.045), (0.085, 0.075, 0.070), (0.045, 0.040, 0.040)],
    "fox": [(0.40, 0.31, 0.21), (0.52, 0.36, 0.20), (0.80, 0.47, 0.20), (0.46, 0.30, 0.16), (0.82, 0.48, 0.19), (0.72, 0.42, 0.19)],
    "red": [(0.42, 0.245, 0.14), (0.49, 0.29, 0.165), (0.92, 0.90, 0.85), (0.44, 0.24, 0.125), (0.60, 0.37, 0.20), (0.55, 0.33, 0.19)],
}
SCALE = {"gray": 1.0, "black": 1.0, "fox": 1.12, "red": 0.76}


def squirrel(kind):
    back, sides, belly, tail, edge, feet = (np.array(c) for c in SQUIRRELS[kind])
    s = Skeleton()
    s.add("root", None, (0, 0, 0))
    s.add("pelvis", "root", (0, 0.062, -0.055))
    s.add("chest", "pelvis", (0, 0.066, 0.005))
    s.add("neck", "chest", (0, 0.074, 0.055))
    s.add("head", "neck", (0, 0.088, 0.080))
    s.add("tail1", "pelvis", (0, 0.066, -0.108))
    s.add("tail2", "tail1", (0, 0.092, -0.165))
    s.add("tail3", "tail2", (0, 0.158, -0.192))
    s.add("tail4", "tail3", (0, 0.225, -0.200))
    s.both("fU", "chest", (0.022, 0.058, 0.040))
    s.both("fM", "fU", (0.028, 0.034, 0.024))
    s.both("fL", "fM", (0.026, 0.010, 0.046))
    s.both("hU", "pelvis", (0.028, 0.058, -0.070))
    s.both("hM", "hU", (0.038, 0.034, -0.030))
    s.both("hL", "hM", (0.034, 0.012, -0.078))
    m = Model(s)

    def paint(p, n, part):
        c = mix(np.tile(sides, (len(p), 1)), back, smooth(n[:, 1], 0.1, 0.7))
        c = mix(c, belly, smooth(-n[:, 1], 0.05, 0.45) * (part <= 1) * smooth(0.11 - p[:, 2], 0.0, 0.03))
        c = mix(c, belly, smooth(n[:, 2] - n[:, 1], 0.7, 1.1) * (part == 0))                       # the breast
        c = mix(c, feet, (part >= 3) * smooth(0.026 - p[:, 1], 0.0, 0.012))
        ring = (part == 2) * smooth(0.0125 - np.hypot(p[:, 1] - 0.0975, (p[:, 2] - 0.1005)), -0.002, 0.003)
        return mix(c, mix(np.tile(belly, (len(p), 1)), sides, np.full(len(p), 0.25)), ring)

    k = 0.018
    m.melt([
        ([(0, 0.063, -0.075), (0, 0.064, -0.015), (0, 0.060, 0.040)], [0.044, 0.041, 0.032], ["pelvis", "chest"], 0.92, k),
        ([(0, 0.068, 0.050), (0, 0.088, 0.085)], [0.030, 0.025], ["neck"], 0.95, k),
        ([(0, 0.092, 0.092), (0, 0.084, 0.118), (0, 0.079, 0.134)], [0.0265, 0.018, 0.0095], "head", 0.94, 0.012),
        ([(0.022, 0.056, 0.038), (0.028, 0.034, 0.024), (0.026, 0.010, 0.046)], [0.019, 0.0125, 0.0075], ["fU", "fM"], 1.0, 0.012),
        ([(0.026, 0.009, 0.046), (0.026, 0.0065, 0.064)], [0.0078, 0.0065], "fL", 1.15, 0.006),
        ([(0.028, 0.058, -0.066), (0.038, 0.036, -0.034), (0.034, 0.012, -0.076)], [0.036, 0.0225, 0.0095], ["hU", "hM"], 0.85, 0.014),
        ([(0.034, 0.010, -0.080), (0.035, 0.007, -0.032)], [0.0095, 0.0075], "hL", 1.2, 0.006),
    ], 560, paint, 0.0032)

    # The tail, longer hair at its edges.
    def brush(p, n, part):
        r = np.abs(n[:, 0])
        streak = 0.5 + 0.5 * np.sin(p[:, 1] * 260 + p[:, 2] * 190)
        return mix(np.tile(tail, (len(p), 1)), edge, smooth(r, 0.45, 0.9) * (0.75 + 0.25 * streak))
    m.melt([([(0, 0.066, -0.104), (0, 0.092, -0.162), (0, 0.158, -0.190), (0, 0.225, -0.200), (0, 0.272, -0.236)],
             [0.014, 0.026, 0.031, 0.029, 0.010], ["tail1", "tail2", "tail3", "tail4"], 1.35, 0.02)], 170, brush, 0.005)
    for q in (0,):
        ear = np.array([[(0.012, 0.112, 0.082), (0.020, 0.108, 0.088), (0.024, 0.106, 0.078)], [(0.014, 0.129, 0.078), (0.021, 0.128, 0.083), (0.026, 0.123, 0.074)],
                        [(0.019, 0.139 + 0.005 * (kind == "red"), 0.074), (0.020, 0.140 + 0.006 * (kind == "red"), 0.075), (0.022, 0.138, 0.073)]])
        m.plate(ear, sides * 1.02, back, "head", mirror=True, thick=0.003)
    m.ball((0.0215, 0.0985, 0.1025), (0.0042, 0.0062, 0.0062), (0.02, 0.016, 0.014), "head", mirror=True)
    m.ball((0.0250, 0.1010, 0.1045), 0.0016, (0.95, 0.95, 0.95), "head", mirror=True, rings=2, around=4)
    m.ball((0, 0.0820, 0.1415), (0.0040, 0.0032, 0.0032), (0.06, 0.04, 0.04), "head", rings=2, around=5)
    m.scale = SCALE[kind]
    m.hits = [("head", (0, 0.092, 0.092), (0, 0.082, 0.125), 0.024, "brain"), ("chest", (0, 0.062, 0.0), (0, 0.062, 0.045), 0.036, "vitals"),
              ("pelvis", (0, 0.063, -0.08), (0, 0.063, -0.02), 0.043, "gut")]
    return m


def rabbit():
    back, sides, belly = np.array((0.42, 0.335, 0.235)), np.array((0.52, 0.42, 0.305)), np.array((0.88, 0.85, 0.79))
    rust = np.array((0.58, 0.36, 0.20))
    s = Skeleton()
    s.add("root", None, (0, 0, 0))
    s.add("pelvis", "root", (0, 0.090, -0.075))
    s.add("chest", "pelvis", (0, 0.105, 0.005))
    s.add("neck", "chest", (0, 0.112, 0.070))
    s.add("head", "neck", (0, 0.142, 0.100))
    s.both("ear", "head", (0.014, 0.178, 0.100))
    s.add("tail1", "pelvis", (0, 0.082, -0.165))
    s.both("fU", "chest", (0.030, 0.082, 0.052))
    s.both("fM", "fU", (0.034, 0.050, 0.034))
    s.both("fL", "fM", (0.030, 0.013, 0.066))
    s.both("hU", "pelvis", (0.040, 0.085, -0.095))
    s.both("hM", "hU", (0.056, 0.052, -0.030))
    s.both("hL", "hM", (0.048, 0.016, -0.112))
    m = Model(s)

    def paint(p, n, part):
        speck = 0.90 + 0.2 * np.random.default_rng(3).random(len(p))
        c = mix(np.tile(sides, (len(p), 1)), back, smooth(n[:, 1], 0.1, 0.7)) * speck[:, None]
        c = mix(c, belly, smooth(-n[:, 1], 0.2, 0.6) * (part <= 1))
        c = mix(c, belly, (part == 2) * smooth(-n[:, 1], 0.2, 0.6))
        c = mix(c, rust, (part == 1) * smooth(-n[:, 2], 0.0, 0.5))
        c = mix(c, belly * 0.95, (part >= 4) * smooth(0.026 - p[:, 1], 0.0, 0.01) * 0.8)
        ring = (part == 2) * smooth(0.016 - np.hypot(p[:, 1] - 0.158, p[:, 2] - 0.128), -0.002, 0.004)
        return mix(c, belly, ring * 0.8)

    k = 0.026
    m.melt([
        ([(0, 0.092, -0.105), (0, 0.108, -0.035), (0, 0.092, 0.050)], [0.066, 0.066, 0.048], ["pelvis", "chest"], 0.88, k),
        ([(0, 0.100, 0.062), (0, 0.142, 0.105)], [0.043, 0.034], ["neck"], 0.92, k),
        ([(0, 0.152, 0.115), (0, 0.142, 0.150), (0, 0.134, 0.168)], [0.036, 0.0265, 0.0155], "head", 0.88, 0.016),
        ([(0.030, 0.082, 0.050), (0.034, 0.050, 0.034), (0.030, 0.013, 0.066)], [0.027, 0.0165, 0.0105], ["fU", "fM"], 1.0, 0.016),
        ([(0.030, 0.012, 0.066), (0.030, 0.0095, 0.092)], [0.0112, 0.0095], "fL", 1.1, 0.008),
        ([(0.040, 0.082, -0.090), (0.056, 0.054, -0.036), (0.048, 0.016, -0.110)], [0.055, 0.034, 0.0125], ["hU", "hM"], 0.80, 0.02),
        ([(0.048, 0.013, -0.116), (0.050, 0.0105, -0.030)], [0.0130, 0.0108], "hL", 1.25, 0.008),
    ], 640, paint, 0.0045)
    m.ball((0, 0.088, -0.172), (0.026, 0.026, 0.021), (0.96, 0.95, 0.92), "tail1", rings=4, around=7)
    ear = []
    for along, w in [(0.0, 0.009), (0.030, 0.0165), (0.065, 0.0165), (0.088, 0.010), (0.100, 0.001)]:
        p = np.array([0.0135, 0.176, 0.098]) + np.array([0.20, 0.94, -0.30]) * along
        side = np.array([0.75, -0.10, 0.45])
        out = np.array([0.35, -0.1, 0.9])
        ear.append([p - side * w, p - out * w * 0.35, p + side * w])
    edge = lambda v: mix(np.tile(sides, (len(v), 1)), np.array([0.13, 0.10, 0.08]), smooth(v[:, 1], 0.250, 0.268) * 0.8)
    m.plate(np.array(ear)[:, ::-1], edge, lambda v: np.tile(np.array([0.78, 0.60, 0.52]), (len(v), 1)) * np.where(np.arange(len(v)) % 3 == 1, 0.8, 1.05)[:, None], "ear", mirror=True, thick=0.003)
    m.ball((0.0300, 0.1590, 0.1300), (0.0055, 0.0088, 0.0088), (0.03, 0.018, 0.012), "head", mirror=True)
    m.ball((0.0346, 0.1625, 0.1325), 0.0022, (0.95, 0.95, 0.95), "head", mirror=True, rings=2, around=4)
    m.ball((0, 0.1400, 0.1830), (0.0055, 0.0040, 0.0035), (0.42, 0.24, 0.20), "head", rings=2, around=5)
    m.scale = 1.05
    m.hits = [("head", (0, 0.152, 0.115), (0, 0.140, 0.155), 0.034, "brain"), ("chest", (0, 0.100, 0.0), (0, 0.095, 0.055), 0.050, "vitals"),
              ("pelvis", (0, 0.092, -0.115), (0, 0.105, -0.03), 0.064, "gut")]
    return m


# ------------------------------------------------------------------ how they move

def _legs(p, spots):
    """name of the leg -> (how far its paw is from where it was modeled: z, y; slope of the foot)."""
    b = p.bones
    for leg, (z, y, slope) in spots.items():
        kind, side = leg
        tip = b.at(kind + "L" + side).copy()
        tip[1] -= 0.004
        toe = tip + [0, 0, 0.02 if kind == "f" else 0.046]
        reach(p, kind + "U" + side, kind + "M" + side, kind + "L" + side, toe, (toe[1] + y, toe[2] + z), slope, 1 if kind == "h" else -1)


ALL = ("fL", "fR", "hL", "hR")


def _bound(b, n, stride, high, size, ears=False, tail=None):
    """Squirrels and rabbits run in leaps: the hind feet land in front of where the fore feet were."""
    poses = []
    tau = 2 * np.pi
    for q in range(n):
        t = q / n
        p = Pose(b)
        gather = np.cos(tau * t)
        air = high * np.maximum(np.sin(np.pi * smooth(t, 0.14, 0.72)), 0)
        p.move["root"] = (0, air + size * 0.05 * gather, 0)
        p.set("root", -16 * np.sin(tau * (t - 0.03)))
        p.set("pelvis", 20 * gather - 6)
        p.set("chest", -24 * gather + 8)
        p.set("neck", 8 * gather - 6)
        p.set("head", 12 * np.sin(tau * (t - 0.03)))
        spots = {}
        for leg, at in (("hL", 0.0), ("hR", 0.02), ("fL", 0.66), ("fR", 0.72)):
            u = (t - at + 0.10) % 1.0
            f = leg[0] == "f"
            on = 0.24
            far = size * (0.62 if f else 0.70)
            if u < on:
                k = u / on
                z, y, slope = far * (0.5 - k) + (0.0 if f else size * 0.12), 0.0, 35 * smooth(k, 0.5, 1.0)
            else:
                k = (u - on) / (1 - on)
                fold = np.sin(np.pi * k)
                z = far * (smooth(k) - 0.5) + (0.0 if f else size * 0.12)
                y = air * 0.9 * fold + size * 0.10 * fold
                slope = 35 * (1 - k) + 40 * fold
                if not f:
                    # Stretched out behind, then under the body and forward for the landing.
                    z = far * (smooth(k, 0.40, 1.0) - 0.5) + size * 0.12 - size * 0.42 * np.sin(np.pi * smooth(k, 0.0, 0.85))
                    y = air * 0.95 * fold + size * 0.16 * fold
                    slope = 35 + 50 * smooth(k, 0.0, 0.3) - 95 * smooth(k, 0.45, 0.9) + 10 * smooth(k, 0.9, 1.0)
            spots[leg] = (z, y, slope)
        _legs(p, spots)
        if ears:
            p.both("ear", -52 - 10 * gather, 0, 0)
        if tail:
            for name, base, much, late in tail:
                p.set(name, base + much * np.sin(tau * (t - late)))
        poses.append(p)
    return poses


def _fallen(b, roll, high, legs_, tail=()):
    p = Pose(b)
    p.move["root"] = (high[0], high[1], 0)
    p.set("root", 0, 0, roll)
    p.set("neck", 16, 0, 4)
    p.set("head", 6)
    for name, a in legs_.items():
        p.both(name, a)
    for name, a in tail:
        p.set(name, a)
    return p


def squirrel_clips(m):
    b = m.bones
    tau = 2 * np.pi
    out = {}
    n = 32

    # On its haunches, turning something to eat in its paws.
    poses = []
    for q in range(n):
        t = q / n
        p = Pose(b)
        gnaw = np.sin(tau * 8 * t)
        p.set("pelvis", -44)
        p.move["pelvis"] = (0, 0.002, -0.004)
        p.set("chest", 12 + 1.5 * np.sin(tau * t))
        p.set("neck", 12)
        p.set("head", 22 + 3 * gnaw, 9 * np.sin(tau * t))
        _legs(p, {"hL": (0.012, 0, 0), "hR": (0.012, 0, 0)})
        for side, turn_ in (("L", 1), ("R", -1)):
            p.set("fU" + side, -8 + 3 * gnaw, 0, 0)
            p.set("fM" + side, -58 + 5 * gnaw, 22 * turn_, 0)
            p.set("fL" + side, 40, 0, 0)
        p.set("tail1", 34)
        p.set("tail2", 4 + 3 * np.sin(tau * t))
        p.set("tail3", 0 + 4 * np.sin(tau * t - 0.6))
        p.set("tail4", 18 + 10 * np.sin(tau * t - 1.2))
        poses.append(p)
    out["idle"] = (poses, 3.0, True)

    # Nose on the ground, digging and sniffing.
    poses = []
    for q in range(n):
        t = q / n
        p = Pose(b)
        dig = np.maximum(np.sin(tau * 6 * t), 0) * (smooth(t, 0.5, 0.58) - smooth(t, 0.88, 0.95))
        dig2 = np.maximum(-np.sin(tau * 6 * t), 0) * (smooth(t, 0.5, 0.58) - smooth(t, 0.88, 0.95))
        p.set("chest", 8)
        p.set("neck", 20 + 6 * np.sin(tau * t))
        p.set("head", 10 + 6 * np.sin(tau * 4 * t), 18 * np.sin(tau * t))
        _legs(p, {"fL": (0.004 + 0.016 * dig, 0.012 * dig, 0), "fR": (0.004 + 0.016 * dig2, 0.012 * dig2, 0), "hL": (0, 0, 0), "hR": (0, 0, 0)})
        p.set("tail1", -8)
        p.set("tail2", -20 + 5 * np.sin(tau * 2 * t))
        p.set("tail3", -8 + 6 * np.sin(tau * 2 * t - 0.7))
        p.set("tail4", 10 + 10 * np.sin(tau * 2 * t - 1.4))
        poses.append(p)
    out["graze"] = (poses, 3.4, True)

    # Frozen flat, the tail jerking.
    poses = []
    for q in range(n):
        t = q / n
        p = Pose(b)
        jerk = np.exp(-(((t * 4) % 1.0 - 0.3) / 0.10) ** 2)
        p.set("chest", -10)
        p.set("neck", -14)
        p.set("head", 12 - 4 * jerk)
        _legs(p, {leg: (0.012 if leg[0] == "f" else 0.0, 0, 0) for leg in ALL})
        p.set("tail1", 10 + 6 * jerk)
        p.set("tail2", -4 - 16 * jerk)
        p.set("tail3", 6 - 20 * jerk)
        p.set("tail4", 20 + 30 * jerk)
        poses.append(p)
    out["alert"] = (poses, 2.4, True)

    wave = [("tail1", -26, 8, 0.1), ("tail2", -34, 12, 0.2), ("tail3", -26, 14, 0.32), ("tail4", 6, 16, 0.45)]
    out["walk"] = (_bound(b, 20, 0.30, 0.030, 0.075, tail=wave), 0.42, True, 0.30)
    out["run"] = (_bound(b, 20, 0.72, 0.050, 0.110, tail=wave), 0.26, True, 0.72)

    # Up and down trunks: two legs on opposite corners at a time, body close to the bark (that is the ground here).
    poses = []
    for q in range(20):
        t = q / 20
        p = Pose(b)
        p.move["root"] = (0, -0.016, 0)
        p.set("pelvis", 0, 9 * np.sin(tau * t))
        p.set("chest", 0, -13 * np.sin(tau * t))
        p.set("head", -14, 6 * np.sin(tau * t))
        spots = {}
        for leg, at in (("hL", 0.0), ("fR", 0.06), ("hR", 0.5), ("fL", 0.56)):
            u = (t - at) % 1.0
            if u < 0.6:
                spots[leg] = (0.056 * (0.5 - u / 0.6), 0.0, 0)
            else:
                k = (u - 0.6) / 0.4
                spots[leg] = (0.056 * (smooth(k) - 0.5), 0.014 * np.sin(np.pi * k), 10)
        _legs(p, spots)
        for side, w in (("L", 1), ("R", -1)):
            p.add("fU" + side, 0, 0, 24 * w)
            p.add("hU" + side, 0, 0, 20 * w)
        for name, base, late in (("tail1", -24, 0.1), ("tail2", -34, 0.25), ("tail3", -40, 0.4), ("tail4", -8, 0.55)):
            p.set(name, base, 7 * np.sin(tau * (t - late)))
        poses.append(p)
    out["climb"] = (poses, 0.26, True, 0.112)

    lie = _fallen(b, 88, (0.045, 0.036), {"fU": -20, "fM": -10, "hU": 26, "hM": -20, "hL": 20}, [("tail1", -28), ("tail2", -40), ("tail3", -30), ("tail4", -10)])
    up = Pose(b)
    out["die"] = ([Pose.mix(up, lie, smooth(q / 11, 0.0, 0.9)) for q in range(12)], 0.35, False)
    return out


def rabbit_clips(m):
    b = m.bones
    tau = 2 * np.pi
    out = {}
    n = 32

    def ears(p, a, l=0.0, r=0.0):
        p.set("earL", a + l, 0, -6)
        p.set("earR", a + r, 0, 6)

    # Sitting, nose going.
    poses = []
    for q in range(n):
        t = q / n
        p = Pose(b)
        p.set("chest", -4 + 1.5 * np.sin(tau * 2 * t))
        p.set("head", 2 * np.sin(tau * 10 * t), 14 * (smooth(t, 0.3, 0.4) - smooth(t, 0.7, 0.8)))
        _legs(p, {leg: (0, 0, 0) for leg in ALL})
        ears(p, -14, 26 * np.exp(-((t - 0.25) / 0.05) ** 2), 26 * np.exp(-((t - 0.62) / 0.05) ** 2))
        poses.append(p)
    out["idle"] = (poses, 3.6, True)

    # Eating grass and clover.
    poses = []
    for q in range(n):
        t = q / n
        p = Pose(b)
        p.set("chest", 12)
        p.set("neck", 34 + 4 * np.sin(tau * t))
        p.set("head", 12 + 4 * np.sin(tau * 9 * t), 12 * np.sin(tau * t))
        _legs(p, {leg: (0.012 if leg[0] == "f" else 0, 0, 0) for leg in ALL})
        ears(p, -34, 10 * np.sin(tau * 2 * t), 10 * np.sin(tau * 2 * t + 2))
        poses.append(p)
    out["graze"] = (poses, 4.0, True)

    # Up on its hind legs, looking.
    poses = []
    for q in range(n):
        t = q / n
        p = Pose(b)
        up = smooth(t, 0.04, 0.16) - smooth(t, 0.84, 0.97)
        p.set("pelvis", -46 * up)
        p.move["pelvis"] = (0, 0.012 * up, -0.010 * up)
        p.set("chest", -4 * up)
        p.set("neck", 14 * up)
        p.set("head", 30 * up + 1.5 * np.sin(tau * 8 * t), 24 * np.sin(tau * 2 * t) * up)
        _legs(p, {"hL": (0.010 * up, 0, 0), "hR": (0.010 * up, 0, 0)})
        if up < 0.5:
            _legs(p, {"fL": (0, 0.10 * up, 0), "fR": (0, 0.10 * up, 0)})
        else:
            for side in "LR":
                p.set("fU" + side, 6)
                p.set("fM" + side, -20)
                p.set("fL" + side, 50)
        ears(p, 6)
        poses.append(p)
    out["alert"] = (poses, 5.0, True)

    out["walk"] = (_bound(b, 20, 0.36, 0.030, 0.10, ears=True), 0.55, True, 0.36)
    out["run"] = (_bound(b, 20, 1.55, 0.095, 0.165, ears=True), 0.27, True, 1.55)
    lie = _fallen(b, 86, (0.075, 0.058), {"fU": -20, "fM": -16, "hU": 30, "hM": -34, "hL": 30, "ear": -30})
    out["die"] = ([Pose.mix(Pose(b), lie, smooth(q / 11, 0.0, 0.9)) for q in range(12)], 0.4, False)
    return out
