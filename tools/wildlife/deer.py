"""White-tailed deer: doe, buck and fawn from one description."""
import numpy as np

from shapes import Model, Pose, Skeleton, reach, smooth

COAT = np.array([0.50, 0.325, 0.185])
BACK = np.array([0.38, 0.24, 0.135])
PALE = np.array([0.90, 0.86, 0.79])
DARK = np.array([0.10, 0.07, 0.055])
HOOF = np.array([0.07, 0.06, 0.055])
EAR = np.array([0.80, 0.66, 0.56])
BONE = np.array([0.70, 0.60, 0.46])


def mix(a, b, k):
    k = np.clip(k, 0, 1)[:, None]
    return a * (1 - k) + b * k


def deer(who):
    """who: "doe", "buck" or "fawn"."""
    size = {"doe": 1.0, "buck": 1.13, "fawn": 0.60}[who]
    neck = {"doe": 1.0, "buck": 1.28, "fawn": 0.92}[who]
    thin = {"doe": 1.0, "buck": 1.06, "fawn": 0.84}[who]          # a fawn is all legs
    face = {"doe": 1.0, "buck": 1.0, "fawn": 1.22}[who]
    s = Skeleton()
    s.add("root", None, (0, 0, 0))
    s.add("pelvis", "root", (0, 0.80, -0.30))
    s.add("spine", "pelvis", (0, 0.80, -0.08))
    s.add("chest", "spine", (0, 0.80, 0.14))
    s.add("neck1", "chest", (0, 0.84, 0.34))
    s.add("neck2", "neck1", (0, 1.02, 0.48))
    s.add("head", "neck2", (0, 1.185, 0.565))
    s.both("ear", "head", (0.048, 1.245, 0.575))
    s.add("tail", "pelvis", (0, 0.875, -0.505))
    s.add("tail2", "tail", (0, 0.77, -0.555))
    s.both("fU", "chest", (0.085, 0.76, 0.25))
    s.both("fM", "fU", (0.085, 0.575, 0.195))
    s.both("fL", "fM", (0.076, 0.335, 0.235))
    s.both("fP", "fL", (0.073, 0.085, 0.228))
    s.both("hU", "pelvis", (0.080, 0.78, -0.34))
    s.both("hM", "hU", (0.092, 0.565, -0.225))
    s.both("hL", "hM", (0.080, 0.365, -0.435))
    s.both("hP", "hL", (0.075, 0.085, -0.405))
    m = Model(s)
    t = thin
    H = lambda y, z: (0, 1.185 + (y - 1.185) * face, 0.565 + (z - 0.565) * (face if z < 0.7 else {"fawn": 0.98}.get(who, face)))

    def paint(p, n, part):
        y, z = p[:, 1], p[:, 2]
        c = mix(COAT, BACK, smooth(n[:, 1], 0.35, 0.95) * smooth(y, 0.6, 0.85))
        body = part == 0
        # Belly, the inside of the legs, the seat, the throat.
        under = smooth(-n[:, 1], 0.45, 0.85) * (body | (part == 1))
        c = mix(c, PALE, under * smooth(0.30 - z, 0.0, 0.15) * 0.95)
        inside = smooth(-n[:, 0] * np.sign(p[:, 0]), 0.35, 0.8) * (part >= 3) * smooth(y, 0.22, 0.5)
        c = mix(c, PALE, inside * 0.8)
        seat = smooth(-z, 0.47, 0.52) * smooth(0.11 - np.abs(p[:, 0]), 0.0, 0.03) * smooth(y, 0.5, 0.62) * smooth(0.90 - y, 0.0, 0.04)
        c = mix(c, PALE, seat)
        head = part == 2
        throat = smooth(z - y * 0.75, -0.245, -0.21) * smooth(n[:, 2] - n[:, 1] * 0.8, 0.5, 0.9) * (part == 1) * smooth(y, 1.0, 1.08)
        c = mix(c, PALE, throat)
        chin = smooth(-n[:, 1], 0.25, 0.6) * head
        c = mix(c, PALE, chin)
        nose = head * smooth(z, H(0, 0.822)[2], H(0, 0.838)[2])
        ring = head * smooth(z, H(0, 0.775)[2], H(0, 0.79)[2]) * (1 - nose)
        c = mix(c, PALE, ring * 0.75)
        c = mix(c, DARK, nose)
        c = mix(c, BACK * 0.8, head * smooth(y, H(1.225, 0)[1], H(1.255, 0)[1]))
        c = mix(c, HOOF, smooth(0.048 - y, 0.0, 0.01))
        if who == "fawn":
            c = c * [1.08, 1.0, 0.95]
        return c

    k = 0.05
    m.melt([
        ([(0, 0.795, -0.385), (0, 0.765, -0.13), (0, 0.738, 0.13), (0, 0.775, 0.32)], [0.138 * t, 0.146 * t, 0.176 * t, 0.122 * t], ["pelvis", "spine", "chest"], 0.80, k),
        ([(0, 0.82, 0.335), (0, 1.02, 0.485), (0, 1.165, 0.560)], [0.108 * neck, 0.074 * neck, 0.056 * (neck + 1) / 2], ["neck1", "neck2"], 0.80, k),
        ([H(1.205, 0.595), H(1.165, 0.705), H(1.122, 0.825)], [0.066 * face, 0.047 * face, 0.027 * face], "head", 0.86, 0.03),
        ([(0.080, 0.77, 0.24), (0.085, 0.575, 0.195), (0.076, 0.335, 0.235)], [0.082 * t, 0.046 * t, 0.026], ["fU", "fM"], 0.85, k),
        ([(0.076, 0.335, 0.235), (0.073, 0.085, 0.228)], [0.0265, 0.0185], "fL", 1.0, 0.02),
        ([(0.073, 0.085, 0.228), (0.073, 0.022, 0.262)], [0.021, 0.024], "fP", 1.0, 0.015),
        ([(0.080, 0.775, -0.34), (0.092, 0.565, -0.225), (0.080, 0.365, -0.435)], [0.126 * t, 0.066 * t, 0.027], ["hU", "hM"], 0.78, k),
        ([(0.080, 0.365, -0.435), (0.075, 0.085, -0.405)], [0.029, 0.0195], "hL", 1.0, 0.02),
        ([(0.075, 0.085, -0.405), (0.075, 0.022, -0.368)], [0.021, 0.024], "hP", 1.0, 0.015),
    ], 980, paint, 0.0085)

    # The tail: brown over white, and white is all one sees when it goes up.
    rows = []
    for q, (y, z, w) in enumerate([(0.885, -0.500, 0.030), (0.82, -0.545, 0.048), (0.74, -0.572, 0.058), (0.665, -0.590, 0.042), (0.615, -0.600, 0.006)]):
        rows.append([(-w, y, z + 0.012), (0, y, z - 0.014), (w, y, z + 0.012)])
    hang = lambda v: [("tail", 1 - smooth(-v[:, 1], -0.80, -0.74)), ("tail2", smooth(-v[:, 1], -0.80, -0.74))]
    g = np.array(rows)
    outer = lambda v: np.where((np.abs(v[:, 0]) > 0.02)[:, None] | (v[:, 1] < 0.63)[:, None], PALE, COAT * 0.85)
    m.plate(g, outer, PALE * 1.05, hang, thick=0.012)

    # Ears like leaves, hollow to the front and side.
    ear = []
    for q, (along, w) in enumerate([(0.0, 0.014), (0.05, 0.036), (0.10, 0.038), (0.145, 0.024), (0.175, 0.003)]):
        base = np.array(H(1.243, 0.578)) + np.array([0.046 * face, 0, 0])
        way = np.array([0.72, 0.66, -0.20])
        side = np.array([0.35, -0.62, -0.70])
        out = np.cross(way, side)
        p = base + way * along * face
        ear.append([p - side * w * face, p - out * w * 0.55 * face, p + side * w * face])
    inner = lambda v: np.tile(EAR, (len(v), 1)) * np.where(np.arange(len(v)) % 3 == 1, 0.72, 1.12)[:, None]
    m.plate(np.array(ear), BACK * 1.05, inner, "ear", mirror=True, thick=0.006)
    # Eyes.
    e = np.array(H(1.212, 0.655)) + [0.0445 * face, 0, 0]
    m.ball(e, (0.010 * face, 0.0135 * face, 0.0155 * face), (0.025, 0.018, 0.015), "head", mirror=True)
    m.ball(e + [0.008 * face, 0.006 * face, 0.004 * face], 0.0032 * face, (0.95, 0.95, 0.95), "head", mirror=True, rings=2, around=4)

    if who == "buck":
        # Four points on each side: a beam that sweeps out, back and forward again.
        beam = np.array([(0.030, 1.262, 0.590), (0.062, 1.325, 0.560), (0.128, 1.395, 0.535), (0.185, 1.440, 0.575), (0.205, 1.465, 0.660), (0.175, 1.480, 0.745), (0.130, 1.500, 0.790)])
        color = lambda v: mix(BONE * 0.72, np.array([0.90, 0.84, 0.72]), smooth(v[:, 1], 1.33, 1.58))
        m.tube(beam, [0.021, 0.0165, 0.0155, 0.0145, 0.0125, 0.0095, 0.002], 5, color, "head", mirror=True, cap=False)
        for a, b, r in [((0.048, 1.300, 0.573), (0.045, 1.385, 0.625), 0.010), ((0.165, 1.425, 0.555), (0.170, 1.600, 0.520), 0.0115),
                        ((0.204, 1.462, 0.650), (0.196, 1.610, 0.655), 0.0105), ((0.182, 1.478, 0.728), (0.165, 1.575, 0.760), 0.008)]:
            a, b = np.array(a), np.array(b)
            m.tube([a, (a + b) / 2 + [0.004, 0, -0.012], b], [r, r * 0.75, 0.0015], 4, color, "head", mirror=True, cap=False)
    if who == "fawn":
        # White spots in rows, a hair above the coat.
        d = m.done()
        rng = np.random.default_rng(4)
        spots = []
        v, f = d["v"], d["f"]
        mid = v[f].mean(1)
        nn = -np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        for side in (1, -1):
            for row, y in enumerate((0.70, 0.76, 0.82, 0.865)):
                for z in np.arange(-0.44, 0.34, 0.088):
                    want = np.array([0.12 * side, y + rng.uniform(-0.014, 0.014), z + 0.044 * (row % 2) + rng.uniform(-0.015, 0.015)])
                    good = (nn[:, 0] * side > 0.12) | (nn[:, 1] > 0.7)
                    dist = np.linalg.norm((mid - want) * [0.4, 1, 1], axis=1) + ~good * 9
                    # Onto the body: along x, on the nearest facet.
                    b = int(dist.argmin())
                    n = nn[b]
                    if abs(n[0]) < 0.12:
                        continue
                    x = v[f[b, 0], 0] - (n[1] * (want[1] - v[f[b, 0], 1]) + n[2] * (want[2] - v[f[b, 0], 2])) / n[0]
                    if abs(x) < 0.03 or abs(x) > 0.16:
                        continue
                    spots.append((np.array([x, want[1], want[2]]), n, d["b"][f[b, 0]], d["w"][f[b, 0]], rng.uniform(0.009, 0.014)))
        for p, n, b, w, r in spots:
            a = np.cross(n, [0, 0, 1])
            a /= np.linalg.norm(a)
            c = np.cross(n, a)
            ring = [p + n * 0.0035 + (a * np.cos(q) + c * np.sin(q) * 1.3) * r for q in np.arange(5) * 2 * np.pi / 5]
            weight = np.zeros((5, len(s.names)))
            weight[:, b[0]] = w[0]
            weight[:, b[1]] += w[1]
            tri = [[0, 1, 2], [0, 2, 3], [0, 3, 4]]
            q = np.array(ring)
            if np.cross(q[1] - q[0], q[2] - q[0]) @ n > 0:
                tri = [x[::-1] for x in tri]
            m._add(q, np.array(tri), np.array([0.93, 0.88, 0.80]), weight)
    m.scale = size
    m.hits = [
        ("head", H(1.205, 0.60), H(1.18, 0.66), 0.058 * face, "brain"), ("head", H(1.165, 0.70), H(1.125, 0.82), 0.040 * face, "head"),
        ("neck1", (0, 0.86, 0.38), (0, 1.02, 0.485), 0.080 * neck, "neck"), ("neck2", (0, 1.02, 0.485), (0, 1.15, 0.55), 0.058 * neck, "neck"),
        ("chest", (0, 0.74, 0.07), (0, 0.75, 0.25), 0.115 * t, "vitals"), ("chest", (0, 0.80, 0.02), (0, 0.80, 0.33), 0.115 * t, "body"),
        ("spine", (0, 0.76, -0.22), (0, 0.755, 0.02), 0.142 * t, "gut"), ("pelvis", (0, 0.785, -0.40), (0, 0.77, -0.25), 0.130 * t, "rump"),
    ] + [(b + q, (a[0] * x, a[1], a[2]), (e[0] * x, e[1], e[2]), r, "leg") for q, x in (("L", 1), ("R", -1)) for b, a, e, r in [
        ("fU", (0.085, 0.72, 0.235), (0.085, 0.575, 0.195), 0.060), ("fM", (0.085, 0.575, 0.195), (0.076, 0.335, 0.235), 0.036),
        ("fL", (0.076, 0.335, 0.235), (0.073, 0.05, 0.235), 0.024), ("hU", (0.085, 0.74, -0.32), (0.092, 0.565, -0.235), 0.090),
        ("hM", (0.092, 0.565, -0.225), (0.080, 0.365, -0.435), 0.044), ("hL", (0.080, 0.365, -0.435), (0.075, 0.05, -0.40), 0.026)]]
    return m


# ------------------------------------------------------------------ how they move

FRONT = {"L": (0.0, 0.262), "R": (0.0, 0.262)}
FOOT_F, FOOT_H = 0.228, -0.405         # where the fetlocks stand
FET = 0.085                            # and how high


def legs(p, spots):
    """spots: name of the leg ("fL", "fR", "hL", "hR") -> (z of the fetlock, y of it, slope of the cannon bone, turn of the hoof)."""
    for leg, (z, y, slope, hoof) in spots.items():
        kind, side = leg
        reach(p, kind + "U" + side, kind + "M" + side, kind + "L" + side, p.bones.at(kind + "P" + side), (y, z), slope, 1 if kind == "h" else -1)
        p.set(kind + "P" + side, hoof - slope)


def stand(b, sway=0.0):
    p = Pose(b)
    legs(p, {"fL": (FOOT_F + 0.02, FET, 0, 0), "fR": (FOOT_F - 0.025, FET, 0, 0), "hL": (FOOT_H - 0.05, FET, 0, 0), "hR": (FOOT_H + 0.05, FET, 0, 0)})
    return p


def neck(p, down, nod=0.0, side=0.0):
    """down: 0 the head up as modeled, 1 at the ground."""
    p.set("neck1", 78 * down, side * 0.5)
    p.set("neck2", 40 * down, side * 0.5)
    p.set("head", -32 * down + nod, side * 0.4)


def _stance(b, breathe=0.0):
    p = Pose(b)
    p.move["root"] = (0, breathe, 0)
    return p


def clips(m):
    """name -> (list of poses, seconds, does it go round)."""
    b = m.bones
    out = {}
    tau = 2 * np.pi

    def ears(p, l, r):
        p.set("earL", 0, l, 0)
        p.set("earR", 0, -r, 0)

    # Looking around.
    n = 40
    poses = []
    for q in range(n):
        t = q / n
        p = stand(b)
        side = 34 * (smooth(t, 0.08, 0.2) - smooth(t, 0.38, 0.5)) - 28 * (smooth(t, 0.55, 0.65) - smooth(t, 0.85, 0.97))
        neck(p, 0.05 + 0.03 * np.sin(tau * t), 2 * np.sin(tau * 2 * t), side)
        flick = lambda a: 38 * np.exp(-((t - a) / 0.018) ** 2)
        ears(p, 10 * np.sin(tau * t) - flick(0.3) - flick(0.36), 12 * np.cos(tau * t) - flick(0.72))
        p.set("tail", 4 * np.sin(tau * 3 * t), 14 * np.sin(tau * 5 * t) * (smooth(t, 0.4, 0.45) - smooth(t, 0.6, 0.65)))
        poses.append(p)
    out["idle"] = (poses, 6.0, True)

    # Grazing: nibbling, one step on, nibbling.
    poses = []
    for q in range(n):
        t = q / n
        p = stand(b)
        legs(p, {"fL": (FOOT_F + 0.10, FET, -6, 0), "fR": (FOOT_F - 0.09, FET, 8, 0)})
        side = 16 * np.sin(tau * t)
        neck(p, 1.0 + 0.02 * np.sin(tau * 5 * t), 6 * np.sin(tau * 10 * t), side)
        p.add("neck1", 6)
        p.add("neck2", -12)
        p.set("spine", 5)
        p.set("chest", 10)
        legs(p, {"fL": (FOOT_F + 0.10, FET, -6, 0), "fR": (FOOT_F - 0.09, FET, 8, 0)})
        ears(p, 14 * np.sin(tau * 2 * t), 14 * np.sin(tau * 2 * t + 2))
        p.set("tail", 0, 20 * np.sin(tau * 6 * t) * (smooth(t, 0.2, 0.25) - smooth(t, 0.4, 0.45) + smooth(t, 0.75, 0.8) - smooth(t, 0.92, 0.97)))
        poses.append(p)
    out["graze"] = (poses, 6.5, True)

    # Heard something: stiff, ears forward, a stamp with the front hoof.
    poses = []
    for q in range(n):
        t = q / n
        p = stand(b)
        neck(p, -0.10, 6)
        p.add("neck1", 0, 3 * np.sin(tau * t))
        up = np.exp(-((t - 0.45) / 0.05) ** 2) + np.exp(-((t - 0.80) / 0.05) ** 2)
        legs(p, {"fL": (FOOT_F + 0.02 + 0.06 * up, FET + 0.16 * up, 40 * up, 60 * up)})
        ears(p, 34, 34)
        p.set("tail", 30)
        poses.append(p)
    out["alert"] = (poses, 4.0, True)

    # Walking: hind left, front left, hind right, front right.
    n = 24
    stride, duty = 0.80, 0.64
    poses = []
    for q in range(n):
        t = q / n
        p = _stance(b, 0.012 * np.sin(tau * 2 * t))
        p.set("pelvis", 0, 0, 2.5 * np.sin(tau * t))
        p.set("chest", 0, 0, -2.5 * np.sin(tau * t + 1.2))
        neck(p, 0.22 + 0.035 * np.sin(tau * 2 * t + 0.6), 0)
        spots = {}
        for leg, at in (("hL", 0.0), ("fL", 0.22), ("hR", 0.5), ("fR", 0.72)):
            u = (t - at) % 1.0
            home = FOOT_F if leg[0] == "f" else FOOT_H
            if u < duty:
                k = u / duty
                z, y, slope, hoof = home + stride * duty * (0.5 - k), FET, (24 if leg[0] == "f" else 14) * (k - 0.5) * 2, 0
                late = smooth(k, 0.8, 1.0)
                y += 0.02 * late
                hoof = 25 * late
            else:
                k = (u - duty) / (1 - duty)
                z = home + stride * duty * (smooth(k) - 0.5)
                lift = np.sin(np.pi * k)
                y = FET + 0.02 * (1 - k) + (0.11 if leg[0] == "f" else 0.09) * lift
                slope = (24 if leg[0] == "f" else 14) * (1 - 2 * smooth(k)) + (46 if leg[0] == "f" else 18) * lift
                hoof = 25 * (1 - k) + 70 * lift
            spots[leg] = (z, y, slope, hoof)
        legs(p, spots)
        ears(p, 6 * np.sin(tau * t), 6 * np.sin(tau * t + 2))
        p.set("tail", 3 * np.sin(tau * 2 * t), 4 * np.sin(tau * t))
        poses.append(p)
    out["walk"] = (poses, 1.0, True, stride)

    # Bounding away with the tail up: hind legs push, a long float, front legs land and pull through.
    stride = 5.2
    poses = []
    for q in range(n):
        t = q / n
        p = Pose(b)
        gather = np.cos(tau * (t - 0.02))                                   # 1: all feet under the body, -1: stretched
        high = 0.20 * np.maximum(np.sin(np.pi * smooth(t, 0.16, 0.74)), 0) + 0.05 * np.sin(np.pi * smooth(t, 0.80, 1.0))
        p.move["root"] = (0, high - 0.05 * gather, 0)
        pitch = -13 * np.sin(tau * (t - 0.02))
        p.set("root", pitch)
        p.set("pelvis", 12 * gather)
        p.set("spine", -10 * gather - 2)
        p.set("chest", -8 * gather)
        neck(p, 0.20 + 0.10 * gather, -pitch * 0.7 - 4)
        p.add("neck1", -pitch * 0.4)
        # Feet as seen from the body: fore feet swing under and forward, hind feet the same, later.
        ground = high - 0.05 * gather
        spots = {}
        for leg, at in (("hL", 0.00), ("hR", 0.045), ("fL", 0.66), ("fR", 0.73)):
            u = (t - at + 0.10) % 1.0
            f = leg[0] == "f"
            home = (FOOT_F + 0.02) if f else (FOOT_H + 0.05)
            on = 0.24
            if u < on:
                k = u / on
                z = home + (0.62 if f else 0.70) * (0.5 - k)
                y, slope, hoof = FET, (34 if f else 26) * (2 * k - 1), 20 * smooth(k, 0.6, 1.0)
            else:
                k = (u - on) / (1 - on)
                z = home + (0.62 if f else 0.70) * (smooth(k) - 0.5) + (0.12 if f else -0.10) * np.sin(np.pi * k)
                fold = np.sin(np.pi * smooth(k, 0.0, 1.0))
                y = FET + (0.36 if f else 0.30) * fold + ground * (1 - fold) * smooth(k, 0.0, 0.2) * smooth(1 - k, 0.0, 0.2)
                slope = (34 if f else 26) * (1 - 2 * smooth(k)) + (66 if f else 40) * fold
                hoof = 80 * fold + 20 * (1 - k)
            spots[leg] = (z, y, slope, hoof)
        legs(p, spots)
        p.set("tail", -104 + 8 * np.sin(tau * t), 10 * np.sin(tau * t))
        p.set("tail2", -22 + 12 * np.sin(tau * t + 1))
        p.both("ear", 0, -48, 0)
        poses.append(p)
    out["run"] = (poses, 0.52, True, stride)

    # Lying on the side, dead; and how it gets there.
    lie = Pose(b)
    lie.move["root"] = (0.45, 0.118, 0)
    lie.set("root", 0, 0, 86)
    lie.move["pelvis"] = (0, 0, 0)
    lie.set("neck1", 34, 0, 6)
    lie.set("neck2", 10, 0, 6)
    lie.set("head", -8, 0, 8)
    for q, (u, l) in {"L": (-8, 14), "R": (10, 24)}.items():
        side = 1 if q == "L" else -1
        lie.set("fU" + q, -u - 12, 0, -4 if q == "L" else 9)
        lie.set("fM" + q, 26 + l)
        lie.set("fL" + q, 20)
        lie.set("fP" + q, 30)
        lie.set("hU" + q, u + 14, 0, -4 if q == "L" else 9)
        lie.set("hM" + q, -6)
        lie.set("hL" + q, 8 + l * 0.5)
        lie.set("hP" + q, 30)
    lie.set("tail", 8)
    up = stand(b)
    knees = Pose(b)
    knees.move["root"] = (0.04, -0.30, 0.05)
    knees.set("root", 12, 0, 14)
    legs(knees, {"fL": (FOOT_F - 0.20, FET, 60, 60), "fR": (FOOT_F - 0.10, FET, 50, 60), "hL": (FOOT_H + 0.12, FET, 20, 0), "hR": (FOOT_H + 0.2, FET, 20, 0)})
    neck(knees, 0.1, 20, 20)
    poses = []
    n = 24
    for q in range(n):
        t = q / (n - 1)
        if t < 0.42:
            p = Pose.mix(up, knees, smooth(t, 0.0, 0.42) ** 1.2)
        else:
            k = smooth(t, 0.42, 0.80)
            p = Pose.mix(knees, lie, k)
            # The head comes down last, and settles.
            p.add("neck1", -26 * np.sin(np.pi * k) * 0.6 + 6 * np.exp(-((t - 0.84) / 0.03) ** 2))
        poses.append(p)
    out["die"] = (poses, 1.35, False)
    return out
