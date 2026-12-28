"""Every shape of garment, by name. Each is worn in a slot and can be painted in many ways, see wardrobe.py.

Layers from the inside out: skin, pants or a tucked shirt (about 1 cm), shirts (2 cm), jackets (3 to 4 cm)."""
import numpy as np

from body import smooth
from clothes import bottom, brim, crown, foot, join, loose, skirt, top

TEE = [(0.88, 0.183, 0.142), (1.05, 0.172, 0.138), (1.20, 0.182, 0.146), (1.32, 0.190, 0.148)]
BAGGY = [(0.86, 0.190, 0.150), (0.98, 0.200, 0.160), (1.10, 0.198, 0.160), (1.22, 0.200, 0.160), (1.32, 0.202, 0.158)]
COAT = [(0.80, 0.205, 0.166), (0.98, 0.204, 0.168), (1.10, 0.200, 0.166), (1.22, 0.206, 0.168), (1.34, 0.208, 0.166)]
PUFFY = [(0.86, 0.215, 0.180), (0.98, 0.226, 0.192), (1.10, 0.226, 0.192), (1.22, 0.228, 0.192), (1.34, 0.226, 0.180)]
SHORT_SLEEVE = [(0, 0.075), (0.6, 0.072), (1.0, 0.070)]
SLEEVE = [(0, 0.068), (1.0, 0.058), (1.7, 0.050), (2.0, 0.046)]
WIDE_SLEEVE = [(0, 0.080), (1.0, 0.072), (1.7, 0.064), (1.92, 0.052), (2.0, 0.046)]
COAT_SLEEVE = [(0, 0.088), (1.0, 0.078), (1.7, 0.068), (2.0, 0.064)]
PUFFY_SLEEVE = [(0, 0.098), (1.0, 0.090), (1.7, 0.078), (1.9, 0.066), (2.0, 0.056)]


def _collar(T, high=1.512, puff=0.016, gap=0.018, low=1.452):
    """Stands around the neck, open in front."""
    def f(p, part, t):
        if part not in ("head", "torso"):
            return None
        x, y, z = p.T
        d = np.minimum(high - y - np.maximum(z + 0.03, 0) * 0.25, y - low + np.maximum(z + 0.02, 0) * 0.35)
        d = np.minimum(d, 0.105 - np.abs(x))
        return np.where(z > 0, np.minimum(d, np.abs(x) - gap), d)
    return T.cut(f, soft=2, puff=puff, kind=2)


def _tube_neck(T, high, puff, low=1.448, soft=2, fit=None):
    def f(p, part, t):
        if part not in ("head", "torso"):
            return None
        d = np.minimum(high - p[:, 1] - np.maximum(p[:, 2] + 0.03, 0) * 0.30, p[:, 1] - low + np.maximum(p[:, 2] + 0.02, 0) * 0.30)
        return np.minimum(d, 0.078 - np.abs(p[:, 0]))
    return T.cut(f, soft=soft, puff=puff, kind=2, fit=fit)


def _hood_down(T):
    """A hood that lies on the back and around the neck."""
    def puff(at, part):
        back = smooth(0.02, -0.12, at[2])
        return 0.028 + 0.034 * back * smooth(1.36, 1.44, at[1])

    def f(p, part, t):
        if part not in ("head", "torso"):
            return None
        x, y, z = p.T
        low = np.where(z > -0.04, 1.440 - np.maximum(z, 0) * 0.35, 1.335 + np.abs(x) * 0.55)
        return np.minimum(np.minimum(1.530 - y - np.maximum(z + 0.03, 0) * 0.55, y - low), 0.115 - np.abs(x))
    return T.cut(f, soft=3, puff=puff, kind=2)


def _straps(T, puff, wide=0.019, front=((0.085, 1.29, 0.11), (0.090, 1.38, 0.08)), back=((0.085, 1.40, -0.15), (0.050, 1.28, -0.14), (0.045, 1.15, -0.10))):
    """Two bands over the shoulders."""
    line = [*front, (0.088, 1.465, 0.0), (0.086, 1.475, -0.06), *back]
    return join(*[T.strap([(x * s, y, z) for x, y, z in line], wide, puff) for s in (1, -1)])


def _shirt(T, hem, sleeve, neck=(0.070, 0.050), v=0.0, puff=0.015, trunk=TEE, sleeves=SHORT_SLEEVE, soft=5, **k):
    return T.cut(top(hem, sleeve, neck, v, **k), soft=soft, puff=puff, fit=loose(T.b.joints, sleeves=sleeves, trunk=trunk))


def _pants(T, waist, cuff, legs, puff=0.010, soft=4, trunk=None):
    return T.cut(bottom(waist, cuff), soft=soft, puff=puff, fit=loose(T.b.joints, legs=legs, trunk=trunk))


def _shoe(T, height, puff=0.009, open_top=0.0, sole=0.008, square=0.0, heel=0.0):
    def fit(p, at, part):
        low = smooth(0.030, 0.0, at[1])
        s = 1 if at[0] > 0 else -1
        mid = np.array([s * 0.101, 0, 0.03])
        d = p - mid
        p = p + np.array([d[0] * 0.9, 0, d[2] * 0.35]) * sole * 6 * low * 0.2 / 0.1
        p[1] = max(p[1], 0.0)
        return p
    return T.cut(foot(height, open_top), soft=1, puff=puff, fit=fit, keep=0.4)


def _glove(T, at=1.90, puff=0.005, fingers=True):
    def f(p, part, t):
        if part == "hand":
            return np.full(len(p), 0.05) if fingers else p[:, 1] - 0.700
        if part == "arm":
            return (t - at) * 0.30
        return None
    return T.cut(f, soft=0, puff=puff)


def _hat_line(y, back=0.0, front=0.0):
    return lambda p: p[:, 1] - y - np.where(p[:, 2] > 0, front * smooth(0, 0.09, p[:, 2]), back * smooth(0, 0.12, -p[:, 2]))


def _backpack(T, size, y=1.23, puff=0.030, pocket=True):
    back = T.only(spine_03=0.6, spine_02=0.4)
    bits = [T.box((0, y, -0.150 - size[2] / 2), size, lambda p: back, kind=1, tilt=0.02)]
    if pocket:
        bits.append(T.box((0, y - size[1] * 0.18, -0.150 - size[2] - 0.022), (size[0] * 0.72, size[1] * 0.42, 0.055), lambda p: back, kind=4, columns=6))
    bits.append(_straps(T, puff, 0.021, ((0.125, 1.06, -0.10), (0.160, 1.08, 0.0), (0.135, 1.16, 0.09), (0.105, 1.30, 0.11), (0.095, 1.40, 0.07)), ((0.085, 1.42, -0.14),)))
    return join(*bits)


def _glasses(T, wide, high, thick=0.004, y=1.658, one=False):
    """Lenses in front of the eyes and arms back to the ears."""
    head = T.only(head=1.0)
    w = lambda p: head
    bits = []
    for s in (1, -1):
        xs = np.linspace(0.003 if one else 0.0085, 0.0085 + wide, 3)
        curve = lambda x: 0.108 - (x / 0.075) ** 2 * 0.030
        rows = [[[x * s, y + high * k, curve(x)] for x in xs] for k in (0.5, -0.5)]
        bits.append(T.sheet(rows, w, kind=1, closed=False, flip=s < 0))
        end = xs[-1]
        arm = [[[end * s, y + 0.006 + d, curve(end)], [0.091 * s, y + 0.006 + d, 0.030], [0.097 * s, y + 0.006 + d, -0.030]] for d in (0.003, -0.003)]
        bits.append(T.sheet(arm, w, kind=2, closed=False, flip=s < 0))
    if not one:
        bits.append(T.sheet([[[-0.010, y + 0.006, 0.108], [0.010, y + 0.006, 0.108]], [[-0.010, y + 0.001, 0.108], [0.010, y + 0.001, 0.108]]], w, kind=2, closed=False, flip=True))
    return join(*bits)


def _mask(p, part, t):
    if part != "head":
        return None
    x, y, z = p.T
    return np.minimum(np.minimum(1.632 - y - np.abs(x) * 0.05, y - 1.542), z - 0.005)


def _bandana(p, part, t):
    if part != "head":
        return None
    x, y, z = p.T
    return np.minimum(1.638 - y + np.minimum(z, 0) * 0.05, y - 1.500 - np.abs(x) * 0.35 - np.maximum(-z, 0) * 0.8)


def _dress(T, hem, sleeve, flare, neck=(0.085, 0.085), v=0.0, armhole=None, puff=0.012, slit=None):
    """A bodice to the waist and a skirt."""
    return join(T.cut(top(1.00, sleeve, neck, v, armhole=armhole), soft=4, puff=puff, fit=loose(T.b.joints, sleeves=SHORT_SLEEVE if sleeve < 1.5 else SLEEVE)),
                skirt(T, 1.035, hem, flare, puff=puff + 0.006))


def _overalls(T):
    def f(p, part, t):
        if part not in ("torso", "leg"):
            return None
        x, y, z = p.T
        bib = np.minimum(0.105 - np.abs(x), 1.300 - y)
        side = np.where(y > 1.03, np.where(z > 0, bib, np.minimum(1.16 - y, 0.12 - np.abs(x))), 1.0)
        return np.minimum(side, y - 0.075)
    body = T.cut(f, soft=3, puff=0.024, fit=loose(T.b.joints, legs=[(0, 0.108), (1, 0.090), (2, 0.082)]))
    return join(body, _straps(T, 0.030))


def _coat(T, hem, trunk=COAT, sleeves=COAT_SLEEVE, puff=0.030, open_=0.045, flare=0.05, v=0.20, slit=0.30):
    """A coat: the upper half like a jacket, the lower half a skirt that is open in front."""
    return join(T.cut(top(0.955, 1.97, (0.080, 0.075), v=v, open_=open_), soft=5, puff=puff, fit=loose(T.b.joints, sleeves=sleeves, trunk=trunk)),
                skirt(T, 0.985, hem, flare, slit=slit, puff=puff + 0.018, legs=0.75), _collar(T, 1.520, 0.030, 0.045))


def _jacket(T, hem=0.890, open_=0.004, trunk=COAT, sleeves=COAT_SLEEVE, puff=0.029, v=0.0, sleeve=1.97, neck=(0.080, 0.070), collar=(1.520, 0.027, 0.030)):
    body = T.cut(top(hem, sleeve, neck, v, open_=open_), soft=5, puff=puff, fit=loose(T.b.joints, sleeves=sleeves, trunk=trunk))
    return join(body, _collar(T, *collar)) if collar else body


SHAPES = {
    # ---- shirts
    "tee": lambda T: _shirt(T, 0.890, 0.72),
    "tee_v": lambda T: _shirt(T, 0.890, 0.68, v=0.10),
    "tee_long": lambda T: _shirt(T, 0.885, 1.95, sleeves=SLEEVE),
    "tank": lambda T: _shirt(T, 0.895, 0, neck=(0.092, 0.115), armhole=0.150, trunk=TEE),
    "polo": lambda T: join(_shirt(T, 0.890, 0.75, neck=(0.066, 0.045), v=0.055), _collar(T)),
    "shirt": lambda T: join(_shirt(T, 0.865, 1.95, neck=(0.066, 0.045), v=0.05, sleeves=SLEEVE), _collar(T)),
    "shirt_short": lambda T: join(_shirt(T, 0.870, 0.85, neck=(0.066, 0.045), v=0.05), _collar(T)),
    "shirt_open": lambda T: join(_shirt(T, 0.862, 1.95, neck=(0.075, 0.060), v=0.10, open_=0.030, puff=0.024, sleeves=WIDE_SLEEVE, trunk=BAGGY), _collar(T, 1.512, 0.022, 0.045)),
    "shirt_tucked": lambda T: join(_shirt(T, 0.965, 1.95, neck=(0.066, 0.045), v=0.035, puff=0.008, trunk=None, sleeves=SLEEVE), _collar(T, gap=0.010)),
    "sweater": lambda T: _shirt(T, 0.895, 1.96, puff=0.020, trunk=BAGGY, sleeves=WIDE_SLEEVE, neck=(0.068, 0.045)),
    "turtleneck": lambda T: join(_shirt(T, 0.895, 1.96, sleeves=SLEEVE, neck=(0.060, 0.040)), _tube_neck(T, 1.530, 0.010)),
    "hoodie": lambda T: join(_shirt(T, 0.890, 1.96, puff=0.022, trunk=BAGGY, sleeves=WIDE_SLEEVE), _hood_down(T)),
    "scrubs": lambda T: _shirt(T, 0.860, 0.80, v=0.115, trunk=BAGGY, sleeves=[(0, 0.080), (1, 0.082)]),
    "crop": lambda T: _shirt(T, 1.120, 0.40, neck=(0.090, 0.080), puff=0.009, trunk=None, sleeves=None),
    "camisole": lambda T: _shirt(T, 0.960, 0, neck=(0.095, 0.150), armhole=0.118, puff=0.008, trunk=None, soft=3),
    "blouse": lambda T: _shirt(T, 0.935, 1.35, neck=(0.090, 0.075), v=0.09, trunk=TEE, sleeves=[(0, 0.066), (1.0, 0.076), (1.4, 0.084)]),
    "sports_bra": lambda T: _shirt(T, 1.165, 0, neck=(0.090, 0.130), armhole=0.128, puff=0.007, trunk=None, soft=3),
    # ---- dresses: worn instead of a shirt and pants
    "sundress": lambda T: _dress(T, 0.56, 0, 0.28, neck=(0.095, 0.140), armhole=0.122),
    "dress": lambda T: _dress(T, 0.50, 0.55, 0.20, v=0.06),
    "long_dress": lambda T: _dress(T, 0.14, 1.95, 0.14, neck=(0.075, 0.060)),
    "gown": lambda T: _dress(T, 0.52, 0.80, 0.06, neck=(0.085, 0.065), puff=0.020),
    # ---- pants and skirts
    "jeans": lambda T: _pants(T, 0.985, 0.060, [(0, 0.098), (1, 0.079), (1.9, 0.080), (2, 0.082)]),
    "slim": lambda T: _pants(T, 0.975, 0.075, [(0, 0.0), (1, 0.066), (2, 0.058)], puff=0.008),
    "baggy": lambda T: _pants(T, 0.975, 0.050, [(0, 0.112), (1, 0.100), (2, 0.102)], puff=0.013),
    "bootcut": lambda T: _pants(T, 0.965, 0.045, [(0, 0.092), (1, 0.076), (1.6, 0.086), (2, 0.102)]),
    "slacks": lambda T: _pants(T, 1.000, 0.055, [(0, 0.100), (1, 0.086), (2, 0.080)]),
    "sweatpants": lambda T: _pants(T, 0.985, 0.090, [(0, 0.106), (1, 0.092), (1.7, 0.084), (1.92, 0.062), (2, 0.058)], puff=0.012),
    "leggings": lambda T: _pants(T, 1.010, 0.095, None, puff=0.005, soft=2),
    "shorts": lambda T: _pants(T, 0.985, 0.530, [(0, 0.106), (0.5, 0.104), (1, 0.104)], puff=0.011),
    "long_shorts": lambda T: _pants(T, 0.970, 0.430, [(0, 0.112), (1, 0.110), (1.2, 0.110)], puff=0.013),
    "short_shorts": lambda T: _pants(T, 0.970, 0.730, [(0, 0.0)], puff=0.009),
    "skirt": lambda T: skirt(T, 1.010, 0.58, 0.16, puff=0.012),
    "mini": lambda T: skirt(T, 0.985, 0.70, 0.10, puff=0.012),
    "long_skirt": lambda T: skirt(T, 1.010, 0.13, 0.13, puff=0.012, rows=6),
    "overalls": _overalls,
    # ---- jackets: over a shirt
    "jacket": lambda T: _jacket(T),
    "jacket_open": lambda T: _jacket(T, open_=0.050, v=0.12, collar=(1.520, 0.027, 0.055)),
    "zip_hoodie": lambda T: join(_jacket(T, 0.882, 0.004, BAGGY, WIDE_SLEEVE, 0.027, collar=None), _hood_down(T)),
    "puffer": lambda T: join(_jacket(T, 0.880, 0.004, PUFFY, PUFFY_SLEEVE, 0.040, collar=None), _tube_neck(T, 1.528, 0.030)),
    "puffer_vest": lambda T: join(T.cut(top(0.885, 0, (0.080, 0.070), open_=0.004, armhole=0.172), soft=5, puff=0.040, fit=loose(T.b.joints, trunk=PUFFY)), _tube_neck(T, 1.522, 0.028)),
    "blazer": lambda T: _jacket(T, 0.850, 0.006, COAT, [(0, 0.080), (1, 0.070), (2, 0.060)], 0.026, v=0.25, collar=(1.505, 0.024, 0.045)),
    "vest": lambda T: T.cut(top(0.930, 0, (0.090, 0.080), v=0.13, open_=0.004, armhole=0.158), soft=4, puff=0.028, fit=loose(T.b.joints, trunk=TEE)),
    "vest_open": lambda T: T.cut(top(0.940, 0, (0.092, 0.085), v=0.10, open_=0.050, armhole=0.160), soft=4, puff=0.028, fit=loose(T.b.joints, trunk=TEE)),
    "coat": lambda T: _coat(T, 0.42),
    "short_coat": lambda T: _coat(T, 0.66),
    "apron": lambda T: join(T.cut(lambda p, part, t: None if part not in ("torso", "leg") else np.minimum(np.where(p[:, 1] > 1.04, 0.110 - np.abs(p[:, 0]), 0.14 - np.abs(p[:, 0])),
                            np.minimum(np.minimum(1.310 - p[:, 1], p[:, 1] - 0.60), p[:, 2] - 0.02 + np.where(p[:, 1] > 0.9, 0.0, 0.03))), soft=5, puff=0.028, rim=False), _straps(T, 0.030, 0.010, ((0.070, 1.29, 0.11), (0.060, 1.40, 0.07)), ((0.040, 1.45, -0.13),))),
    # ---- feet
    "sneakers": lambda T: _shoe(T, 0.105, open_top=0.045),
    "high_tops": lambda T: _shoe(T, 0.150),
    "shoes": lambda T: _shoe(T, 0.095, puff=0.007, open_top=0.040),
    "boots": lambda T: _shoe(T, 0.210, puff=0.012),
    "tall_boots": lambda T: _shoe(T, 0.350, puff=0.013),
    "slippers": lambda T: _shoe(T, 0.075, puff=0.012, open_top=0.012),
    "socks": lambda T: _shoe(T, 0.190, puff=0.003, sole=0.0),
    # ---- hands
    "gloves": lambda T: _glove(T),
    "work_gloves": lambda T: _glove(T, 1.84, 0.008),
    "fingerless": lambda T: _glove(T, 1.92, 0.004, False),
    # ---- head
    "beanie": lambda T: crown(T, _hat_line(1.688, -0.030), 0.024, high=0.020),
    "cap": lambda T: join(crown(T, _hat_line(1.703, -0.012), 0.022, high=0.012), brim(T, 1.713, 0.098, 0.128, 0.070, front_only=True, drop=0.010, curl=-0.030)),
    "cap_back": lambda T: join(crown(T, _hat_line(1.703, 0.012), 0.022, high=0.012), _turned(brim(T, 1.722, 0.098, 0.130, 0.065, front_only=True, drop=0.014, curl=-0.020))),
    "bucket": lambda T: join(crown(T, _hat_line(1.703), 0.024, high=0.010, flat=1.812), brim(T, 1.716, 0.108, 0.138, 0.048, drop=0.036)),
    "cowboy": lambda T: join(crown(T, _hat_line(1.706), 0.024, high=0.060), brim(T, 1.716, 0.107, 0.136, lambda t: 0.090 + 0.015 * np.cos(2 * t), curl=0.055, drop=0.006)),
    "sun_hat": lambda T: join(crown(T, _hat_line(1.703), 0.022, high=0.020), brim(T, 1.714, 0.106, 0.136, 0.115, drop=0.022)),
    "hard_hat": lambda T: join(crown(T, _hat_line(1.700), 0.031, high=0.018), brim(T, 1.708, 0.116, 0.146, lambda t: 0.012 + 0.036 * max(np.cos(t), 0) ** 2, drop=0.004)),
    "helmet": lambda T: crown(T, lambda p: p[:, 1] - 1.700 + np.where(p[:, 2] < 0.02, 0.055, 0.0) * smooth(0.03, -0.02, p[:, 2]), 0.036, high=0.012),
    "ear_flaps": lambda T: join(crown(T, lambda p: p[:, 1] - np.interp(p[:, 2], [-0.12, -0.06, -0.01, 0.035, 0.05], [1.64, 1.60, 1.575, 1.66, 1.70]), 0.026, high=0.014),
                                T.cut(lambda p, part, t: np.minimum(p[:, 1] - 1.695, np.minimum(1.742 - p[:, 1], p[:, 2] - 0.035)) if part == "head" else None, soft=1, puff=0.036, kind=2)),
    "headband": lambda T: T.cut(lambda p, part, t: np.minimum(p[:, 1] - 1.696 - np.minimum(p[:, 2], 0) * 0.10, 1.734 + np.minimum(p[:, 2], 0) * 0.10 - p[:, 1]) if part == "head" else None, soft=1, puff=0.021),
    # ---- face and neck
    "glasses": lambda T: _glasses(T, 0.050, 0.030),
    "sunglasses": lambda T: _glasses(T, 0.054, 0.034),
    "goggles": lambda T: _glasses(T, 0.062, 0.050, one=True),
    "mask": lambda T: T.cut(_mask, soft=2, puff=0.009),
    "bandana": lambda T: T.cut(_bandana, soft=2, puff=0.010),
    "scarf": lambda T: _tube_neck(T, 1.545, 0.034, 1.440, soft=3),
    # ---- backs and hips
    "backpack": lambda T: _backpack(T, (0.29, 0.40, 0.14)),
    "small_pack": lambda T: _backpack(T, (0.24, 0.31, 0.10), 1.25),
    "hiking_pack": lambda T: _backpack(T, (0.32, 0.58, 0.19), 1.28),
    "sling": lambda T: join(T.box((-0.10, 0.93, -0.165), (0.24, 0.19, 0.08), lambda p: T.only(pelvis=1.0), kind=1, columns=6),
                            T.strap([(-0.17, 0.98, -0.10), (-0.165, 1.02, 0.02), (-0.10, 1.12, 0.12), (0.0, 1.27, 0.13), (0.075, 1.39, 0.07), (0.095, 1.465, -0.02), (0.085, 1.44, -0.13), (0.0, 1.27, -0.15), (-0.09, 1.08, -0.10), (-0.14, 1.00, -0.10)], 0.019, 0.036)),
    "waist_pack": lambda T: join(T.box((0.0, 0.985, 0.165), (0.19, 0.10, 0.065), lambda p: T.only(pelvis=0.7, spine_01=0.3), kind=1, columns=6),
                                 T.cut(lambda p, part, t: 0.017 - np.abs(p[:, 1] - 0.99) if part in ("torso", "leg") else None, soft=1, puff=0.030, kind=3)),
}


def _turned(o):
    """Front to back, around the middle of the head."""
    o.p[:, 0] *= -1
    o.p[:, 2] = -0.044 - o.p[:, 2]
    o.n *= [-1, 1, -1]
    return o
