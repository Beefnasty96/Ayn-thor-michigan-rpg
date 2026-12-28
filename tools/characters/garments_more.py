"""More shapes of garments, in the same way as garments.py: underwear, suits for the whole body, armor and pads, costumes,
and hats, masks and shoes of every kind."""
import numpy as np
from mathutils import Vector

from body import smooth
from clothes import COVER, bottom, brim, crown, foot, join, loose, skirt, top
from garments import (BAGGY, COAT, COAT_SLEEVE, PUFFY, PUFFY_SLEEVE, SHORT_SLEEVE, SLEEVE, TEE, WIDE_SLEEVE, _coat, _collar, _dress, _glasses, _glove, _hat_line, _hood_down, _jacket, _pants,
                      _shirt, _shoe, _straps, _tube_neck)

BELL = [(0, 0.082), (1.0, 0.096), (1.7, 0.118), (2.0, 0.130)]
HEAD_Z = -0.022                                        # the middle of the head, front to back


def _head(T):
    w = T.only(head=1.0)
    return lambda p: w


def _hides(T, o, line):
    """What stands on the skull without being cut from it still covers the skin above `line`."""
    head = T.b.part == "head"
    o.covers = np.unique(np.concatenate([o.covers, np.nonzero(head & (line(T.b.v[T.b.tris].reshape(-1, 3)).reshape(-1, 3) > COVER).all(1))[0]])).astype(int)
    return o


def _tight(T, o, low, high):
    """A narrow skirt: the legs in it are left out, or they come through when one walks."""
    y = T.b.v[T.b.tris][:, :, 1]
    o.covers = np.nonzero(np.isin(T.b.part, ["torso", "leg_l", "leg_r"]) & (y > low).all(1) & (y < high).all(1))[0]
    return o


def _tube(T, rows, columns=12, kind=1, x=0.0, z=HEAD_Z, line=1.715):
    """A hat out of rings: rows of (height, half width, half depth[, moved right, moved forward])."""
    a = np.linspace(0, 2 * np.pi, columns, endpoint=False)
    grid = []
    for y, rx, rz, *off in rows:
        dx, dz = off if off else (0, 0)
        grid.append(np.stack([x + dx + np.sin(a) * rx, np.full(columns, y), z + dz + np.cos(a) * rz], 1))
    o = T.sheet(grid, _head(T), kind)
    return _hides(T, o, _hat_line(line)) if line else o


def _spike(T, foot_at, tip, wide, thick=None, columns=5, kind=2, weights=None):
    """A horn, an ear, an antler: from a ring to a point."""
    a, b = np.array(foot_at, float), np.array(tip, float)
    d = (b - a) / np.linalg.norm(b - a)
    u = np.cross(d, [0, 0, 1.0])
    u /= np.linalg.norm(u)
    v = np.cross(u, d)
    k = np.linspace(0, 2 * np.pi, columns, endpoint=False)
    rows = []
    for t, s in ((0.0, 1.0), (0.5, 0.72), (1.0, 0.04)):
        rows.append(a + (b - a) * t + np.outer(np.cos(k), u) * wide * s + np.outer(np.sin(k), v) * (thick or wide) * s)
    return T.sheet(rows, weights or _head(T), kind)


def _band(T, y=1.715, high=0.019, puff=0.021):
    return T.cut(lambda p, part, t: np.minimum(p[:, 1] - y + high - np.minimum(p[:, 2], 0) * 0.10, y + high + np.minimum(p[:, 2], 0) * 0.10 - p[:, 1]) if part == "head" else None, soft=1, puff=puff)


def _over_head(T, wide=0.012, r=0.112):
    """A bow from ear to ear."""
    a = np.linspace(-1.75, 1.75, 9)
    rows = [[[np.sin(q) * 0.104, 1.690 + np.cos(q) * r, z] for z in (-0.02 - wide, -0.02 + wide)] for q in a]
    return T.sheet(rows, _head(T), kind=2, closed=False)


def _face_hole(p, wide, high, y=1.635, z=0.0):
    x, py, pz = p.T
    return np.where(pz > z, (np.sqrt((x / wide) ** 2 + ((py - y) / high) ** 2) - 1) * min(wide, high), 1.0)


def _hood(T, puff=0.026, low=1.440, hole=(0.068, 0.098), shoulders=0.115, soft=3):
    """Around the head and the neck, with the face free."""
    def f(p, part, t):
        if part == "head":
            return _face_hole(p, *hole)
        if part == "torso":
            x, y, z = p.T
            return np.minimum(np.minimum(y - low + np.maximum(z, 0) * 0.25, shoulders - np.abs(x)), _face_hole(p, *hole))
        return None
    return T.cut(f, soft=soft, puff=puff)


def _balaclava(T):
    def f(p, part, t):
        if part not in ("head", "torso"):
            return None
        x, y, z = p.T
        d = np.minimum(y - 1.462 + np.maximum(z, 0) * 0.3, 0.085 - np.abs(x) if part == "torso" else 1.0)
        return np.where(z > 0.02, np.minimum(d, np.maximum(np.abs(y - 1.658) - 0.021, (np.abs(x) - 0.058))), d)
    return T.cut(f, soft=1, puff=0.007)


def _full_helmet(T, puff=0.044, low=1.525):
    def f(p, part, t):
        return p[:, 1] - low + np.where(p[:, 2] < -0.02, 0.0, 0.01) if part == "head" else None

    def fit(p, at, part):                              # round, over nose and ears
        q = np.array([p[0] / 0.138, 0, (p[2] + 0.010) / 0.168])
        r = np.linalg.norm(q)
        k = smooth(1.80, 1.70, at[1])
        if 0.05 < r < 1:
            p = np.array([p[0] * (1 + (1 / r - 1) * k), p[1], -0.010 + (p[2] + 0.010) * (1 + (1 / r - 1) * k)])
        return p
    return T.cut(f, soft=4, puff=puff, fit=fit)


def _front_of_face(T, y0, y1, wide, puff, z=0.012, soft=3, back=None):
    def f(p, part, t):
        if part != "head":
            return None
        x, y, pz = p.T
        return np.minimum(np.minimum(y1 - y, y - y0), np.minimum(wide - np.abs(x), pz - z))
    o = T.cut(f, soft=soft, puff=puff)
    return join(o, _strap_around(T, back)) if back else o


def _strap_around(T, y, high=0.012, puff=0.016):
    """Holds a mask: a band around the back of the head."""
    return T.cut(lambda p, part, t: np.minimum(high - np.abs(p[:, 1] - y), 0.030 - p[:, 2]) if part == "head" else None, soft=1, puff=puff, kind=2)


def _arms(T, a, b, puff, r=0.0, soft=3):
    """Something around the arms, from a to b (0 the shoulder, 1 the elbow, 2 the wrist)."""
    return T.cut(lambda p, part, t: np.minimum(t - a, b - t) * 0.30 if part == "arm" else None, soft=soft, puff=puff, fit=loose(T.b.joints, sleeves=[(0, r * 1.15), (1, r), (2, r * 0.86)]) if r else None)


def _legs(T, low, high, puff, r=0.0, soft=3, front=None):
    def f(p, part, t):
        if part not in ("leg", "foot"):
            return None
        d = np.minimum(p[:, 1] - low, high - p[:, 1])
        return np.minimum(d, p[:, 2] - front) if front is not None else d
    return T.cut(f, soft=soft, puff=puff, fit=loose(T.b.joints, legs=[(0, r * 1.15), (1, r), (2, r * 0.90)]) if r else None)


def _suit(T, cuff, sleeve, puff, trunk, sleeves, legs, neck=(0.070, 0.050), v=0.0, soft=5, open_=None):
    """Trunk, arms and legs in one."""
    up = top(0.0, sleeve, neck, v, open_=open_)
    return T.cut(lambda p, part, t: p[:, 1] - cuff if part == "leg" else up(p, part, t), soft=soft, puff=puff, fit=loose(T.b.joints, sleeves=sleeves, legs=legs, trunk=trunk) if trunk or sleeves or legs else None)


def _robe(T, hem=0.10, sleeves=BELL, flare=0.12, puff=0.030, neck=(0.078, 0.060), v=0.06):
    return join(T.cut(top(1.00, 1.93, neck, v), soft=5, puff=puff, fit=loose(T.b.joints, sleeves=sleeves, trunk=COAT)), skirt(T, 1.035, hem, flare, puff=puff + 0.020, rows=6))


def _hang(T, rows, columns, weights, kind=1, a0=0.0, a1=None, z0=-0.035, lift=0.0):
    """Cloth that hangs from the shoulders: rows of (height, half width, half depth), from angle a0 to a1 around the back, or all around.
    lift: at least so far away from the skin."""
    a = np.linspace(0, 2 * np.pi, columns, endpoint=False) if a1 is None else np.linspace(a0, a1, columns)
    grid = [[[np.sin(q) * rx, y, z0 + np.cos(q) * rz] for q in a] for y, rx, rz in rows]
    if lift:
        for p in (p for row in grid for p in row):
            hit, normal, _, dist = T.tree.find_nearest(Vector(p))
            if (Vector(p) - hit).dot(normal) < lift and (dist < lift or (Vector(p) - hit).dot(normal) < 0):
                p[:] = hit + normal * lift
    return T.sheet(grid, weights, kind, closed=a1 is None)


def _poncho(T, hem=0.80, wide=0.40):
    def w(p):
        arm = smooth(0.17, 0.30, abs(p[0])) * smooth(1.44, 1.32, p[1]) * 0.8
        s = "l" if p[0] > 0 else "r"
        low = smooth(1.12, 1.0, p[1]) * 0.6
        hip = smooth(1.05, 0.85, p[1]) * (1 - arm)
        return T.only(spine_03=(1 - arm) * (1 - hip) * 0.6, spine_02=(1 - arm) * (1 - hip) * 0.4, pelvis=hip, **{f"upperarm_{s}": arm * (1 - low), f"lowerarm_{s}": arm * low})
    rows = [(1.475, 0.085, 0.085), (1.452, 0.165, 0.120), (1.405, 0.275, 0.155), (1.20, (wide + 0.30) / 2, 0.200), (1.00, wide * 0.97, 0.235), (hem, wide, 0.255)]
    return _hang(T, rows, 18, w, lift=0.034)


def _cape(T, hem=0.34, wide=0.25):
    def w(p):
        low = smooth(1.15, 0.70, p[1])
        left = smooth(-0.12, 0.12, p[0])
        leg = smooth(0.90, 0.45, p[1]) * 0.6
        return T.only(spine_03=1 - low, pelvis=low * (1 - leg), thigh_l=low * leg * left, thigh_r=low * leg * (1 - left))
    rows = [(1.485, 0.080, 0.075), (1.455, 0.165, 0.110), (1.38, 0.235, 0.145), (1.10, 0.235, 0.175), (0.75, 0.24, 0.215), (hem, wide, 0.26)]
    k = np.pi * 0.42
    return _hang(T, rows, 11, w, a0=k, a1=2 * np.pi - k, lift=0.044)


def _necklace(T, low=1.30, wide=0.007, puff=0.021, up=1.468):
    path = [(0.004, low, 0.12), (0.050, low + 0.055, 0.115), (0.082, up - 0.045, 0.07), (0.088, up, 0.0), (0.060, up + 0.008, -0.075), (0.002, up + 0.012, -0.105)]
    return join(*[T.strap([(x * s, y, z) for x, y, z in path], wide, puff) for s in (1, -1)])


def _sandal(T, straps, sole=0.026):
    o = T.cut(foot(sole), soft=0, puff=0.006)
    bits = [o]
    for path in straps:
        for s in (1, -1):
            bits.append(T.strap([(x * s, y, z) for x, y, z in path], 0.011, 0.006))
    return join(*bits)


def _shell(T, hem, armhole, puff, trunk, neck=(0.085, 0.075), front=None, soft=6):
    f0 = top(hem, 0, neck, armhole=armhole)

    def f(p, part, t):
        d = f0(p, part, t)
        return d if d is None or front is None else np.minimum(d, p[:, 2] - front)
    return T.cut(f, soft=soft, puff=puff, fit=loose(T.b.joints, trunk=trunk))


def _on_back(T, mid, size, **k):
    w = T.only(spine_03=0.6, spine_02=0.4)
    return T.box(mid, size, lambda p: w, kind=1, **k)


BACK_STRAPS = ((0.125, 1.06, -0.10), (0.160, 1.08, 0.0), (0.135, 1.16, 0.09), (0.105, 1.30, 0.11), (0.095, 1.40, 0.07)), ((0.085, 1.42, -0.14),)
SKULL = [(1.708, 0.102, 0.132)]


def _wings(T):
    w = T.only(spine_03=1.0)
    bits = [_straps(T, 0.030, 0.012, *BACK_STRAPS)]
    for s in (1, -1):
        rows = [[[0.03 * s, 1.40, -0.16], [0.03 * s, 1.18, -0.16]], [[0.22 * s, 1.58, -0.24], [0.20 * s, 1.12, -0.22]], [[0.42 * s, 1.60, -0.29], [0.33 * s, 1.02, -0.27]], [[0.50 * s, 1.40, -0.31], [0.40 * s, 1.14, -0.29]]]
        bits.append(T.sheet(rows, lambda p: w, kind=1, closed=False, flip=s < 0))
    return join(*bits)


SHAPES = {
    # ---- next to the skin
    "undershirt": lambda T: _shirt(T, 0.930, 0, neck=(0.092, 0.115), armhole=0.150, trunk=None, puff=0.004, soft=2),
    "thermal_top": lambda T: _shirt(T, 0.930, 1.97, trunk=None, sleeves=None, puff=0.004, soft=2),
    "long_johns": lambda T: _pants(T, 1.000, 0.075, None, puff=0.004, soft=2),
    "union_suit": lambda T: _suit(T, 0.075, 1.97, 0.004, None, None, None, v=0.05, soft=2),
    "boxers": lambda T: _pants(T, 0.985, 0.720, None, puff=0.005, soft=2),
    "tights": lambda T: T.cut(lambda p, part, t: 1.005 - p[:, 1] if part in ("torso", "leg", "foot") else None, soft=1, puff=0.003),
    # ---- shirts
    "tunic": lambda T: join(_shirt(T, 0.960, 1.35, neck=(0.080, 0.065), v=0.06, sleeves=[(0, 0.070), (1.0, 0.082), (1.4, 0.094)]), skirt(T, 1.000, 0.70, 0.20, puff=0.024, rows=3)),
    "big_jersey": lambda T: _shirt(T, 0.835, 1.30, neck=(0.078, 0.058), v=0.045, puff=0.028, trunk=PUFFY, sleeves=[(0, 0.108), (1.3, 0.100)]),
    "quarter_zip": lambda T: join(_shirt(T, 0.890, 1.96, puff=0.019, trunk=BAGGY, sleeves=WIDE_SLEEVE, neck=(0.066, 0.045), v=0.05), _collar(T, 1.522, 0.021, 0.016)),
    "sleeveless": lambda T: _shirt(T, 0.890, 0, neck=(0.070, 0.050), armhole=0.178, trunk=TEE),
    "off_shoulder": lambda T: _shirt(T, 0.930, 1.30, neck=(0.160, 0.095), sleeves=[(0, 0.070), (1.0, 0.080), (1.4, 0.090)], puff=0.013),
    # ---- dresses and suits, worn instead of a shirt and pants
    "mini_dress": lambda T: _dress(T, 0.68, 0, 0.16, neck=(0.092, 0.115), armhole=0.128, puff=0.010),
    "maxi_dress": lambda T: _dress(T, 0.12, 0, 0.17, neck=(0.092, 0.110), armhole=0.135, v=0.10),
    "shirt_dress": lambda T: join(_dress(T, 0.54, 0.90, 0.14, neck=(0.066, 0.045), v=0.06, puff=0.014), _collar(T)),
    "sweater_dress": lambda T: join(_dress(T, 0.60, 1.96, 0.05, neck=(0.062, 0.042), puff=0.017), _tube_neck(T, 1.525, 0.014)),
    "ball_gown": lambda T: _dress(T, 0.05, 0, 0.42, neck=(0.150, 0.125), armhole=0.135, puff=0.010),
    "coveralls": lambda T: join(_suit(T, 0.060, 1.95, 0.018, BAGGY, WIDE_SLEEVE, [(0, 0.112), (1, 0.096), (2, 0.092)], neck=(0.066, 0.045), v=0.05), _collar(T)),
    "wetsuit": lambda T: _suit(T, 0.085, 1.93, 0.007, None, None, None, neck=(0.062, 0.035), soft=2),
    # ---- legs
    "joggers": lambda T: _pants(T, 0.980, 0.105, [(0, 0.108), (1, 0.086), (1.7, 0.066), (1.88, 0.056)], puff=0.011),
    "wide_leg": lambda T: _pants(T, 1.005, 0.040, [(0, 0.106), (1, 0.114), (2, 0.134)], puff=0.012),
    "capris": lambda T: _pants(T, 0.990, 0.270, [(0, 0.0), (1, 0.076), (1.5, 0.074)], puff=0.009),
    "bike_shorts": lambda T: _pants(T, 0.995, 0.560, None, puff=0.005, soft=2),
    "football_pants": lambda T: _pants(T, 0.985, 0.400, [(0, 0.112), (0.7, 0.100), (1, 0.092), (1.2, 0.074)], puff=0.012),
    "hockey_pants": lambda T: _pants(T, 0.990, 0.520, [(0, 0.140), (0.8, 0.138), (1, 0.130)], puff=0.028, soft=5),
    "snow_bibs": lambda T: join(T.cut(lambda p, part, t: None if part not in ("torso", "leg") else np.minimum(np.where(p[:, 1] > 1.10, np.minimum(1.325 - p[:, 1], 0.135 - np.abs(p[:, 0])), 1.0), p[:, 1] - 0.045), soft=4, puff=0.028,
                                      fit=loose(T.b.joints, legs=[(0, 0.124), (1, 0.112), (2, 0.108)], trunk=COAT)), _straps(T, 0.032)),
    "pencil_skirt": lambda T: _tight(T, skirt(T, 1.015, 0.50, 0.04, puff=0.024, rows=5, columns=20, legs=1.0), 0.57, 0.98),
    "full_skirt": lambda T: skirt(T, 1.010, 0.46, 0.42, puff=0.012, rows=5),
    "tutu": lambda T: skirt(T, 0.990, 0.80, 1.10, puff=0.012, rows=3, columns=20),
    "kilt": lambda T: skirt(T, 1.015, 0.47, 0.13, puff=0.022, rows=4, columns=20),
    # ---- over the shirt
    "bomber": lambda T: _jacket(T, 0.945, 0.004, [(0.90, 0.196, 0.158), (1.02, 0.212, 0.176), (1.10, 0.212, 0.176), (1.22, 0.212, 0.174), (1.34, 0.210, 0.168)], [(0, 0.094), (1.0, 0.086), (1.75, 0.076), (1.95, 0.056), (2.0, 0.052)], 0.029, collar=(1.500, 0.027, 0.030)),
    "cardigan": lambda T: _jacket(T, 0.875, 0.012, BAGGY, WIDE_SLEEVE, 0.026, v=0.24, collar=None),
    "sweater_vest": lambda T: T.cut(top(0.915, 0, (0.080, 0.065), v=0.15, armhole=0.160), soft=4, puff=0.026, fit=loose(T.b.joints, trunk=TEE)),
    "long_puffer": lambda T: join(_coat(T, 0.50, PUFFY, PUFFY_SLEEVE, 0.040, 0.004, 0.03, v=0.03, slit=0.03), _tube_neck(T, 1.528, 0.032)),
    "fur_coat": lambda T: join(_coat(T, 0.46, PUFFY, [(0, 0.104), (1.0, 0.100), (2.0, 0.090)], 0.042, 0.020, 0.06), _hood_down(T)),
    "robe": lambda T: _robe(T),
    "poncho": _poncho,
    "big_suit": lambda T: join(_suit(T, 0.045, 1.98, 0.036, PUFFY, PUFFY_SLEEVE, [(0, 0.128), (1, 0.116), (2, 0.108)]), _tube_neck(T, 1.525, 0.030)),
    "shoulder_pads": lambda T: T.cut(top(1.135, 0.36, (0.092, 0.075)), soft=5, puff=0.050, fit=loose(T.b.joints, sleeves=[(0, 0.122), (0.4, 0.112)], trunk=[(1.10, 0.206, 0.172), (1.24, 0.236, 0.186), (1.36, 0.250, 0.180)])),
    "chest_guard": lambda T: join(_shell(T, 0.960, 0.165, 0.042, [(0.95, 0.196, 0.172), (1.20, 0.206, 0.182), (1.34, 0.204, 0.174)], front=-0.01), _straps(T, 0.034, 0.014, ((0.085, 1.32, 0.11), (0.090, 1.40, 0.07)), ((0.060, 1.30, -0.15), (0.130, 1.12, -0.11), (0.165, 1.10, -0.02)))),
    "heavy_vest": lambda T: join(_shell(T, 0.900, 0.172, 0.040, [(0.88, 0.208, 0.176), (1.10, 0.212, 0.182), (1.34, 0.212, 0.178)]), _tube_neck(T, 1.518, 0.030)),
    "cuirass": lambda T: _shell(T, 0.955, 0.168, 0.034, [(0.94, 0.188, 0.156), (1.04, 0.184, 0.156), (1.22, 0.208, 0.182), (1.34, 0.206, 0.168)]),
    # ---- feet
    "ankle_boots": lambda T: _shoe(T, 0.155, puff=0.010),
    "sandals": lambda T: _sandal(T, [[(0.050, 0.030, 0.105), (0.080, 0.075, 0.095), (0.120, 0.070, 0.095), (0.150, 0.030, 0.100)], [(0.062, 0.030, 0.020), (0.090, 0.110, 0.010), (0.120, 0.105, 0.010), (0.145, 0.030, 0.020)]]),
    "flip_flops": lambda T: _sandal(T, [[(0.095, 0.040, 0.150), (0.075, 0.062, 0.100), (0.058, 0.030, 0.055)], [(0.095, 0.040, 0.150), (0.125, 0.060, 0.100), (0.145, 0.030, 0.055)]]),
    "clogs": lambda T: _shoe(T, 0.082, puff=0.013, open_top=0.018),
    "moccasins": lambda T: _shoe(T, 0.120, puff=0.008),
    "mukluks": lambda T: _shoe(T, 0.330, puff=0.024),
    "ski_boots": lambda T: _shoe(T, 0.290, puff=0.026),
    "hip_boots": lambda T: _shoe(T, 0.740, puff=0.020),
    # ---- hands
    "mittens": lambda T: _glove(T, 1.86, 0.013),
    "gauntlets": lambda T: _glove(T, 1.50, 0.014),
    "long_gloves": lambda T: _glove(T, 1.12, 0.004),
    "hockey_gloves": lambda T: _glove(T, 1.70, 0.024),
    "boxing_gloves": lambda T: _glove(T, 1.80, 0.036),
    # ---- arms and legs, over what is worn there
    "elbow_pads": lambda T: _arms(T, 0.78, 1.24, 0.022, 0.070),
    "forearm_guards": lambda T: _arms(T, 1.16, 1.90, 0.016, 0.066),
    "arm_guards": lambda T: _arms(T, 0.22, 1.88, 0.016, 0.070),
    "shoulder_guards": lambda T: _arms(T, -0.05, 0.62, 0.034, 0.088, soft=4),
    "arm_warmers": lambda T: _arms(T, 0.50, 1.94, 0.008, 0.0, soft=2),
    "wristbands": lambda T: _arms(T, 1.74, 1.94, 0.012, 0.0, soft=1),
    "knee_pads": lambda T: _legs(T, 0.415, 0.590, 0.024, 0.090),
    "shin_guards": lambda T: _legs(T, 0.100, 0.450, 0.018, 0.084),
    "leg_guards": lambda T: _legs(T, 0.085, 0.620, 0.022, 0.092),
    "thigh_guards": lambda T: _legs(T, 0.480, 0.800, 0.020, 0.100),
    "full_leg_guards": lambda T: _legs(T, 0.080, 0.830, 0.018, 0.092, soft=4),
    "leg_warmers": lambda T: _legs(T, 0.110, 0.430, 0.016, 0.076, soft=2),
    "gaiters": lambda T: _legs(T, 0.045, 0.430, 0.016, 0.086),
    "chaps": lambda T: T.cut(lambda p, part, t: np.minimum(np.minimum(p[:, 1] - 0.055, 0.900 - p[:, 1]), np.where(p[:, 1] > 0.62, np.abs(p[:, 0]) - 0.052 - (p[:, 1] - 0.62) * 0.13, 1.0)) if part in ("leg", "torso") else None, soft=4, puff=0.022,
                             fit=loose(T.b.joints, legs=[(0, 0.112), (1, 0.100), (2, 0.108)])),
    # ---- hats
    "hood": lambda T: _hood(T),
    "head_scarf": lambda T: _hood(T, 0.013, 1.400, (0.060, 0.086), 0.150, 2),
    "veil": lambda T: join(_hood(T, 0.013, 1.420, (0.058, 0.082), 0.130, 2), _hang(T, [(1.785, 0.055, 0.080), (1.70, 0.112, 0.135), (1.50, 0.150, 0.170), (1.36, 0.185, 0.200), (1.22, 0.195, 0.205)], 9, lambda p: T.only(head=smooth(1.42, 1.60, p[1]), spine_03=1 - smooth(1.42, 1.60, p[1])), a0=np.pi * 0.55, a1=np.pi * 1.45, z0=HEAD_Z)),
    "balaclava": _balaclava,
    "full_helmet": lambda T: _full_helmet(T),
    "cage_helmet": lambda T: join(crown(T, lambda p: p[:, 1] - 1.700 + np.where(p[:, 2] < 0.02, 0.095, 0.0) * smooth(0.04, -0.02, p[:, 2]), 0.038, high=0.010),
                                  *[T.sheet([[[np.sin(q) * 0.112, y + d, -0.02 + np.cos(q) * 0.175] for q in np.linspace(-1.35, 1.35, 7)] for d in (0.005, -0.005)], _head(T), kind=2, closed=False) for y in (1.620, 1.575, 1.535)],
                                  T.sheet([[[x + d, y, z] for d in (-0.005, 0.005)] for y, z, x in ((1.700, 0.140, 0.0), (1.62, 0.156, 0.0), (1.535, 0.156, 0.0))], _head(T), kind=2, closed=False)),
    "horned_helmet": lambda T: join(crown(T, _hat_line(1.695), 0.030, high=0.030), _spike(T, (0.105, 1.760, -0.02), (0.205, 1.900, 0.0), 0.024), _spike(T, (-0.105, 1.760, -0.02), (-0.205, 1.900, 0.0), 0.024)),
    "top_hat": lambda T: join(_tube(T, SKULL + [(1.880, 0.100, 0.128), (1.900, 0.110, 0.140), (1.900, 0.0, 0.0)]), brim(T, 1.716, 0.100, 0.130, 0.045, curl=0.022)),
    "derby": lambda T: join(crown(T, _hat_line(1.706), 0.022, high=0.045), brim(T, 1.716, 0.100, 0.130, 0.036, curl=0.024)),
    "fedora": lambda T: join(_tube(T, SKULL + [(1.775, 0.094, 0.124), (1.822, 0.078, 0.112), (1.806, 0.028, 0.085), (1.804, 0.0, 0.0)]), brim(T, 1.716, 0.100, 0.130, 0.058, curl=0.016, drop=0.010)),
    "flat_cap": lambda T: join(_tube(T, SKULL + [(1.745, 0.116, 0.146, 0.0, 0.006), (1.782, 0.100, 0.128), (1.796, 0.0, 0.0)]), brim(T, 1.716, 0.098, 0.128, 0.045, front_only=True, drop=0.012, curl=-0.020)),
    "beret": lambda T: _tube(T, SKULL + [(1.735, 0.134, 0.156, 0.020, -0.006), (1.775, 0.120, 0.140, 0.026, -0.010), (1.794, 0.0, 0.0, 0.022, -0.010)]),
    "visor": lambda T: join(_band(T, 1.722, 0.018), brim(T, 1.722, 0.100, 0.130, 0.075, front_only=True, drop=0.012, curl=-0.030)),
    "sombrero": lambda T: join(_tube(T, SKULL + [(1.80, 0.085, 0.110), (1.90, 0.045, 0.060), (1.925, 0.0, 0.0)]), brim(T, 1.714, 0.104, 0.134, 0.190, curl=0.035, drop=-0.035)),
    "cone_hat": lambda T: _tube(T, SKULL + [(1.85, 0.056, 0.072), (2.00, 0.0, 0.0)], columns=10),
    "wizard_hat": lambda T: join(_tube(T, SKULL + [(1.80, 0.080, 0.104), (1.93, 0.046, 0.058, 0.0, -0.020), (2.06, 0.0, 0.0, 0.010, -0.075)]), brim(T, 1.715, 0.102, 0.132, 0.085, drop=0.014)),
    "santa_hat": lambda T: join(_tube(T, [(1.695, 0.108, 0.138), (1.735, 0.112, 0.142)], kind=2, line=None), _tube(T, [(1.730, 0.103, 0.133), (1.800, 0.084, 0.108), (1.865, 0.050, 0.062, 0.050, -0.030), (1.840, 0.018, 0.022, 0.120, -0.055)]), T.box((0.142, 1.815, HEAD_Z - 0.060), (0.05, 0.05, 0.05), _head(T), kind=2, columns=6)),
    "chef_hat": lambda T: _tube(T, SKULL + [(1.765, 0.102, 0.132), (1.785, 0.130, 0.160), (1.860, 0.138, 0.168), (1.888, 0.110, 0.140), (1.892, 0.0, 0.0)]),
    "crown": lambda T: _tube(T, [(1.705, 0.106, 0.136), (1.745, 0.110, 0.140)] + [(1.790, 0.114, 0.144)], columns=12),
    "mortarboard": lambda T: join(crown(T, _hat_line(1.700), 0.020, high=0.008), T.box((0, 1.822, HEAD_Z), (0.262, 0.012, 0.262), _head(T), kind=1, columns=4, taper=1.0, round_=0.0), T.sheet([[[0.112, 1.830, 0.04], [0.124, 1.830, 0.04]], [[0.140, 1.822, 0.04], [0.140, 1.822, 0.05]], [[0.142, 1.720, 0.04], [0.142, 1.720, 0.056]]], _head(T), kind=2, closed=False)),
    "animal_ears": lambda T: join(_over_head(T), *[_spike(T, (0.052 * s, 1.795, -0.02), (0.078 * s, 1.875, -0.02), 0.026, 0.010) for s in (1, -1)]),
    "bunny_ears": lambda T: join(_over_head(T), *[_spike(T, (0.040 * s, 1.790, -0.02), (0.070 * s, 1.990, -0.03), 0.030, 0.010) for s in (1, -1)]),
    "antlers": lambda T: join(_over_head(T), *[_spike(T, a, b, w) for s in (1, -1) for a, b, w in (((0.045 * s, 1.79, -0.02), (0.125 * s, 1.95, -0.03), 0.011), ((0.075 * s, 1.85, -0.024), (0.070 * s, 1.95, 0.0), 0.008), ((0.098 * s, 1.90, -0.027), (0.165 * s, 1.915, -0.02), 0.008))]),
    "earmuffs": lambda T: join(_over_head(T, 0.008), *[T.box((0.100 * s, 1.650, -0.028), (0.042, 0.082, 0.082), _head(T), kind=1, columns=8, taper=0.9) for s in (1, -1)]),
    "head_lamp": lambda T: join(_band(T, 1.722, 0.013), T.box((0, 1.726, 0.125), (0.052, 0.036, 0.040), _head(T), kind=2, columns=6)),
    "do_rag": lambda T: join(crown(T, _hat_line(1.694, 0.0), 0.012), T.sheet([[[-0.025, 1.695, -0.155], [0.025, 1.695, -0.155]], [[-0.030, 1.60, -0.165], [0.034, 1.60, -0.160]]], _head(T), kind=2, closed=False)),
    "shower_cap": lambda T: crown(T, _hat_line(1.690, -0.030), 0.038, high=0.022),
    # ---- faces
    "face_mask": lambda T: _front_of_face(T, 1.535, 1.735, 0.078, 0.014, back=1.665),
    "gas_mask": lambda T: join(_front_of_face(T, 1.530, 1.712, 0.080, 0.018, back=1.668), *[T.box((0.046 * s, 1.568, 0.108), (0.052, 0.052, 0.046), _head(T), kind=4, columns=6) for s in (1, -1)]),
    "half_mask": lambda T: join(_front_of_face(T, 1.538, 1.632, 0.066, 0.014, back=1.610), *[T.box((0.044 * s, 1.572, 0.104), (0.044, 0.044, 0.036), _head(T), kind=4, columns=6) for s in (1, -1)]),
    "welding_mask": lambda T: join(T.sheet([[[np.sin(q) * w, y, HEAD_Z + 0.012 + np.cos(q) * d] for q in np.linspace(-1.45, 1.45, 7)] for y, w, d in ((1.775, 0.105, 0.140), (1.70, 0.118, 0.165), (1.58, 0.116, 0.172), (1.50, 0.092, 0.150))], _head(T), kind=1, closed=False), _strap_around(T, 1.705)),
    "clown_nose": lambda T: T.box((0, 1.630, 0.122), (0.036, 0.036, 0.034), _head(T), kind=1, columns=6, taper=0.9),
    "fake_beard": lambda T: join(_front_of_face(T, 1.500, 1.622, 0.074, 0.024, z=-0.010), T.sheet([[[-0.055, 1.560, 0.105], [0.0, 1.565, 0.128], [0.055, 1.560, 0.105]], [[-0.060, 1.49, 0.115], [0.0, 1.49, 0.142], [0.060, 1.49, 0.115]], [[-0.022, 1.40, 0.130], [0.0, 1.385, 0.142], [0.022, 1.40, 0.130]]], lambda p: T.only(head=0.8, neck_01=0.2), kind=0, closed=False)),
    "eye_patch": lambda T: join(T.sheet([[[0.012, 1.676, 0.110], [0.054, 1.674, 0.096]], [[0.018, 1.640, 0.110], [0.050, 1.640, 0.097]]], _head(T), kind=1, closed=False), _strap_around(T, 1.690, 0.007, 0.010)),
    # ---- necks
    "neck_gaiter": lambda T: _tube_neck(T, 1.548, 0.024, 1.446),
    "neck_guard": lambda T: _tube_neck(T, 1.532, 0.030, 1.420, soft=3),
    "bow_tie": lambda T: join(*[T.sheet([[[0.004 * s, 1.462, 0.098], [0.042 * s, 1.474, 0.088]], [[0.004 * s, 1.448, 0.102], [0.042 * s, 1.434, 0.094]]], lambda p: T.only(neck_01=0.5, spine_03=0.5), kind=1, closed=False) for s in (1, -1)]),
    "necklace": lambda T: _necklace(T),
    "thick_chain": lambda T: _necklace(T, 1.335, 0.014, 0.024),
    "lei": lambda T: _necklace(T, 1.27, 0.026, 0.034),
    "stole": lambda T: join(*[T.strap([(x * s, y, z) for x, y, z in ((0.070, 0.93, 0.14), (0.072, 1.15, 0.14), (0.080, 1.33, 0.12), (0.092, 1.44, 0.05), (0.092, 1.468, -0.03), (0.004, 1.462, -0.120))], 0.034, 0.040) for s in (1, -1)]),
    "cape": _cape,
    "short_cape": lambda T: _hang(T, [(1.485, 0.082, 0.078), (1.455, 0.170, 0.118), (1.39, 0.262, 0.155), (1.17, 0.300, 0.190)], 16, lambda p: T.only(spine_03=1 - 0.5 * smooth(0.18, 0.28, abs(p[0])), **{f"upperarm_{'l' if p[0] > 0 else 'r'}": 0.5 * smooth(0.18, 0.28, abs(p[0]))}), lift=0.026),
    # ---- backs
    "duffel_bag": lambda T: join(_on_back(T, (0.02, 1.12, -0.215), (0.46, 0.22, 0.21)), T.strap([(-0.13, 1.18, -0.16), (-0.10, 1.38, -0.16), (-0.07, 1.47, -0.04), (0.02, 1.33, 0.12), (0.14, 1.14, 0.09), (0.175, 1.08, -0.02), (0.15, 1.08, -0.12)], 0.016, 0.032)),
    "guitar_case": lambda T: join(_on_back(T, (0.0, 1.02, -0.215), (0.36, 0.46, 0.11)), _on_back(T, (0.0, 1.50, -0.215), (0.12, 0.62, 0.085)), _straps(T, 0.030, 0.018, *BACK_STRAPS)),
    "quiver": lambda T: join(_on_back(T, (-0.05, 1.24, -0.205), (0.10, 0.44, 0.10), columns=6, tilt=0.03), *[_spike(T, (-0.05 + d, 1.45, -0.205), (-0.05 + d * 1.6, 1.60, -0.205), 0.008, weights=lambda p: T.only(spine_03=1.0)) for d in (-0.025, 0.0, 0.025)],
                             T.strap([(-0.08, 1.40, -0.15), (-0.06, 1.47, -0.03), (0.02, 1.33, 0.12), (0.14, 1.14, 0.09), (0.165, 1.08, -0.02), (0.10, 1.10, -0.13)], 0.012, 0.030)),
    "air_tank": lambda T: join(_on_back(T, (0.0, 1.20, -0.225), (0.17, 0.56, 0.17), columns=8, round_=0.9), _straps(T, 0.030, 0.018, *BACK_STRAPS)),
    "wings": _wings,
}
