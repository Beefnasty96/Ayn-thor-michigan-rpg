"""Paints a character's texture: every pixel knows where on the body it lies, so skin, hair, clothes,
dirt and wounds are placed in 3D and run across the texture's seams without a break. It is all placed on the
body before it is reshaped, so the same numbers fit everyone."""
import numpy as np
from PIL import Image
from scipy import ndimage

SIZE = 1024


class Noise:
    """Smooth 3D noise in 0..1 that is the same for the same seed."""

    def __init__(self, seed):
        self.g = np.random.default_rng(seed).random((48, 48, 48)).astype(np.float32)

    def __call__(self, p, scale, octaves=3, stretch=(1, 1, 1)):
        out, amp, total = np.zeros(len(p), np.float32), 1.0, 0.0
        q = p * np.array(stretch) / scale + 7.3
        for _ in range(octaves):
            out += amp * ndimage.map_coordinates(self.g, q.T % 47.0, order=1, mode="wrap")
            total += amp
            amp *= 0.5
            q = q * 2.03 + 11.1
        return np.clip((out / total - 0.5) * 1.6 + 0.5, 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Canvas:
    """Per-vertex fields spread over the texture. Only pixels some triangle covers are kept."""

    def __init__(self, uv_tris, vert_tris, fields, size=SIZE):
        self.size = size
        tri_at = np.full((size, size), -1, np.int32)
        bary = np.zeros((size, size, 3), np.float32)
        pts = np.stack([uv_tris[..., 0] * size, (1 - uv_tris[..., 1]) * size], -1) - 0.5
        for k, p in enumerate(pts):
            lo = np.maximum(np.floor(p.min(0)).astype(int), 0)
            hi = np.minimum(np.ceil(p.max(0)).astype(int), size - 1)
            d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
            if abs(d) < 1e-9 or (hi < lo).any():
                continue
            x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
            a = ((p[1, 1] - p[2, 1]) * (x - p[2, 0]) + (p[2, 0] - p[1, 0]) * (y - p[2, 1])) / d
            b = ((p[2, 1] - p[0, 1]) * (x - p[2, 0]) + (p[0, 0] - p[2, 0]) * (y - p[2, 1])) / d
            c = 1 - a - b
            m = (a >= -1e-4) & (b >= -1e-4) & (c >= -1e-4)
            tri_at[y[m], x[m]] = k
            bary[y[m], x[m]] = np.stack([a[m], b[m], c[m]], -1)
        self.mask = tri_at >= 0
        self.tri = tri_at[self.mask]
        t, w = vert_tris[self.tri], bary[self.mask]
        for name, f in fields.items():
            f = np.asarray(f, np.float32)
            setattr(self, name, np.einsum("ij,ij...->i...", w, f[t]))
        self.n /= np.maximum(np.linalg.norm(self.n, axis=1, keepdims=True), 1e-6)

    def image(self, rgb):
        """Back to a picture; colors bleed past the seams so none shows when scaled down."""
        out = np.zeros((self.size, self.size, 3), np.uint8)
        out[self.mask] = np.clip(rgb * 255 + 0.5, 0, 255).astype(np.uint8)
        near = ndimage.distance_transform_edt(~self.mask, return_distances=False, return_indices=True)
        return out[near[0], near[1]]


def mix(rgb, color, amount):
    a = np.clip(amount, 0, 1)[:, None]
    return rgb * (1 - a) + np.asarray(color, np.float32) * a


# Where things are on the body, meters. x is to the side.
EYE = np.array([0.034, 1.657, 0.092])
BODY = {
    "eyes": [(1, EYE), (-1, EYE * [-1, 1, 1])], "brow_y": 1.680, "nose_y": 1.619, "mouth": np.array([0, 1.592, 0.092]), "chin_y": 1.556,
    "ear": np.array([0.090, 1.663, -0.042]), "neck": np.array([0, 1.470, -0.045]), "chest": np.array([0, 1.30, 0.114]), "navel": np.array([0, 1.055, 0.120]),
    "waist_y": 1.005, "crotch_y": 0.830, "knee_y": 0.490, "bust_y": 1.235, "strap_x": 0.085, "arm_len": 0.300,
}
SPOTS = {
    "neck_l": (0.075, 1.500, 0.020), "neck_r": (-0.075, 1.500, 0.020), "cheek_r": (-0.052, 1.612, 0.072), "belly_l": (0.080, 1.070, 0.100),
    "shoulder_l": (0.205, 1.400, 0.015), "shoulder_r": (-0.205, 1.400, 0.015), "forearm_l": (0.320, 0.960, 0.015), "forearm_r": (-0.320, 0.960, 0.015),
    "upperarm_l": (0.265, 1.240, 0.015), "upperarm_r": (-0.265, 1.240, 0.015), "shin_l": (0.115, 0.340, 0.045), "shin_r": (-0.115, 0.340, 0.045),
}
WARM = [((0.052, 1.615, 0.075), 0.028, 0.45), ((0, 1.622, 0.095), 0.016, 0.40), ((0.095, 1.665, -0.03), 0.035, 0.6), ((0.285, 1.10, -0.09), 0.05, 0.5),
        ((0.10, 0.50, 0.06), 0.06, 0.45), ((0.345, 0.725, -0.02), 0.045, 0.5), ((0.10, 0.02, 0.17), 0.05, 0.5)]


def paint(c, spec):
    """c: Canvas. spec: how this character looks."""
    noise = Noise(spec["seed"])
    p, body = c.p, BODY
    zombie = spec.get("zombie", False)
    skin = np.array(spec["skin"], np.float32)
    rgb = np.tile(skin, (len(p), 1))

    # Broad, quiet blotches: the shape itself is all flat facets, and small detail would fight them.
    rgb *= (0.94 + 0.12 * noise(p, 0.12, 2))[:, None]
    warm = np.zeros(len(p), np.float32)
    side = np.abs(p) * [1, 0, 0] + p * [0, 1, 1]
    for q, r, a in WARM:
        warm = np.maximum(warm, a * np.exp(-(((side - q) / r) ** 2).sum(1)))
    rgb = mix(rgb, (0.80, 0.42, 0.34) if not zombie else (0.36, 0.24, 0.26), warm * 0.5)
    if zombie:
        rgb = _dead_skin(c, rgb, noise, body, spec)
    rgb = _chest(c, rgb, spec)
    if "body_hair" in spec:
        rgb = _body_hair(c, rgb, noise, body, spec)
    rgb = _face(c, rgb, noise, body, spec)
    rgb = _nails(c, rgb, spec)

    # Light that never changes: corners are dark, what faces up is lighter.
    ao = np.clip(c.ao, 0, 1)
    rgb *= (0.46 + 0.54 * ao)[:, None] * (np.array([1, 1, 1]) - (1 - ao)[:, None] * [0.0, 0.10, 0.12])
    if zombie:
        rgb = _wounds(c, rgb, noise, spec)
    for g in spec["clothes"]:
        rgb = _garment(c, rgb, noise, g, body)
    if zombie:
        rgb = _grime(c, rgb, noise, body, spec)
    return c.image(rgb)


def _ellipse(x, y, wide, high):
    return np.sqrt((x / wide) ** 2 + (y / high) ** 2)


def _face(c, rgb, noise, body, spec):
    p, skin = c.p, np.array(spec["skin"], np.float32)
    x, y = p[:, 0], p[:, 1]
    hair, zombie = np.array(spec["hair"], np.float32), spec.get("zombie", False)
    front = c.head * smooth(0.035, 0.055, p[:, 2])
    e = spec["eye"]
    for side, eye in body["eyes"]:
        out, up = (x - eye[0]) * side, y - eye[1]
        tilt = up - out * e.get("tilt", 0.08)
        socket = spec.get("socket", (0.72, 0.55, 0.50))
        rgb = mix(rgb, skin * socket, smooth(1.5, 0.6, _ellipse(out, up - 0.004, 0.026, 0.019)) * front * spec.get("socket_depth", 0.55))
        # An almond: two arcs that meet in the corners.
        wide, high = e["wide"], e["high"]
        lid = high * np.clip(1 - (out / wide) ** 2, 0, 1)
        open_ = np.minimum(lid * e.get("upper", 1.0) - tilt, tilt + lid * 0.75)
        on = smooth(-0.0003, 0.0007, open_) * (np.abs(out) < wide) * front
        ball = np.tile(np.array(spec["sclera"], np.float32), (len(p), 1)) * smooth(-0.0005, 0.005, open_ + 0.0035)[:, None]
        r = np.hypot(out + e.get("look", 0.0), up)
        ball = mix(ball, spec["iris"], smooth(e["iris"] + 0.0005, e["iris"] - 0.0005, r))
        ball = mix(ball, np.array(spec["iris"]) * 0.35, np.exp(-(((r - e["iris"]) / 0.0008) ** 2)) * 0.7)
        ball = mix(ball, spec.get("pupil", (0.03, 0.025, 0.025)), smooth(e["iris"] * 0.52, e["iris"] * 0.40, r))
        ball = mix(ball, (1, 1, 1), smooth(0.0019, 0.0011, np.hypot(x - eye[0] + 0.002, up - 0.0026)) * spec.get("shine", 0.9))
        rim = np.exp(-(((tilt - lid * e.get("upper", 1.0)) / e["lash"]) ** 2)) * smooth(wide * 1.18, wide * 0.95, np.abs(out + 0.001)) * front
        rgb = rgb * (1 - on)[:, None] + ball * on[:, None]
        rgb = mix(rgb, spec.get("lash", (0.10, 0.06, 0.05)), rim * 0.95)
        b = spec["brow"]
        t = (out - b["from"]) / (b["to"] - b["from"])
        mid = b["up"] + b["slope"] * out + b["arch"] * np.sin(np.clip(t, 0, 1) * np.pi)
        half = b["thick"] * (1 - 0.6 * np.clip(t, 0, 1)) * smooth(-0.03, 0.10, t) * smooth(1.05, 0.75, t)
        brow = smooth(1.1, 0.8, np.abs(up - mid) / np.maximum(half, 1e-5)) * front * (half > 0.0004)
        rgb = mix(rgb, hair * 0.75, brow * b.get("dark", 0.95))
    # The nose is only painted: shade beside the bridge and under the tip.
    ax, ny = np.abs(x), body["nose_y"]
    bridge = np.exp(-(((ax - 0.0085 - 0.05 * np.clip(1.655 - y, 0, 0.04)) / 0.0045) ** 2)) * smooth(ny - 0.002, ny + 0.012, y) * smooth(1.684, 1.660, y)
    under = np.exp(-(((y - ny + 0.0035 - 0.10 * ax) / 0.0034) ** 2)) * smooth(0.0165, 0.0110, ax)
    rgb = mix(rgb, skin * [0.58, 0.42, 0.38], np.maximum(bridge * 0.38, under * 0.70) * front)
    rgb = mix(rgb, np.minimum(skin * 1.12, 1), smooth(0.006, 0.002, ax) * smooth(ny, ny + 0.006, y) * smooth(1.672, 1.650, y) * front * 0.55)
    rgb = mix(rgb, (0.14, 0.05, 0.045), smooth(1.25, 0.8, _ellipse(ax - 0.0075, y - ny + 0.0020, 0.0032, 0.0017)) * front * 0.85)
    m = body["mouth"]
    d, w = y - m[1], spec.get("mouth_wide", 0.024)
    if zombie:
        jaw = _ellipse(x, d + 0.004, w * 0.92, 0.0125) + (noise(p, 0.012, 2) - 0.5) * 0.22
        rgb = mix(rgb, spec["lips"], smooth(1.35, 1.10, jaw) * front * 0.9)
        rgb = mix(rgb, (0.075, 0.012, 0.012), smooth(1.05, 0.95, jaw) * front)
        tooth = (np.abs(d - 0.0040) < 0.0030) | (np.abs(d + 0.0125) < 0.0024)
        gap = np.abs(((x + 0.0016) / 0.0052) % 1 - 0.5) * 2
        lost = noise(p * [1, 0, 0] + np.where(d > -0.004, 0.0, 0.31)[:, None], 0.007, 1) > 0.66
        rgb = mix(rgb, np.array(spec["teeth"]) * (0.75 + 0.5 * noise(p, 0.008, 1))[:, None], tooth * smooth(0.95, 0.80, gap) * ~lost * smooth(0.94, 0.84, jaw) * front)
    else:
        bow = 0.0016 * np.cos(np.clip(ax / 0.012, 0, 1) * np.pi * 2) * -1
        upper = np.clip(1 - (ax / w) ** 2, 0, 1) * spec.get("lip", 0.0055)
        lips = smooth(-0.0006, 0.0006, np.minimum(upper + bow * (ax < 0.012) - d, d + upper * 1.35)) * (ax < w) * front
        rgb = mix(rgb, np.array(spec["lips"]) * np.where(d > 0, 0.88, 1.05)[:, None], lips * spec.get("lipstick", 0.7))
        rgb = mix(rgb, (0.24, 0.09, 0.08), np.exp(-(((d + 0.0010 * np.cos(ax / w * 3)) / 0.0011) ** 2)) * smooth(w * 1.05, w * 0.85, ax) * front * 0.85)
        rgb = mix(rgb, skin * [0.62, 0.46, 0.42], np.exp(-(((d + 0.0135) / 0.0032) ** 2)) * smooth(0.017, 0.006, ax) * front * 0.40)
    if spec.get("stubble"):
        back = body["mouth"][2] - p[:, 2]
        jaw = c.head * smooth(m[1] + 0.006, m[1] - 0.010, y - 0.62 * np.maximum(back - 0.012, 0)) * smooth(0.132, 0.112, back)
        jaw = np.maximum(jaw, smooth(0.0072, 0.0040, np.abs(d - 0.0125 + 0.10 * ax)) * smooth(0.031, 0.024, ax) * front)
        jaw *= smooth(1.530, 1.545, y)
        rgb = mix(rgb, hair * 0.85, jaw * (0.75 + 0.35 * noise(p, 0.006, 1)) * spec["stubble"])
    if spec.get("scalp"):
        s = scalp(p, body, spec["scalp"].get("line", 0.0)) + (noise(p, 0.010, 2) - 0.5) * 0.006
        rgb = mix(rgb, hair, smooth(-0.002, 0.005, s) * c.head * spec["scalp"]["dark"])
    return rgb


def scalp(p, body, line=0.0):
    """Meters inside the hairline: over 0 is where hair grows."""
    ear, ax = body["ear"], np.abs(p[:, 0])
    z = p[:, 2] - ear[2]
    front = body["brow_y"] + 0.043 + line - 0.010 * smooth(0.035, 0.060, ax)
    temple = body["brow_y"] + 0.008 + line * 0.5
    limit = np.interp(z, [-0.090, -0.045, -0.025, 0.000, 0.030, 0.046, 0.052, 0.080],
                      [ear[1] - 0.075, ear[1] - 0.060, ear[1] - 0.030, ear[1] + 0.052, ear[1] + 0.010, ear[1] - 0.015, temple, temple + 0.012])
    limit = np.where(z > 0.095, front, np.where(z > 0.049, np.maximum(limit, np.interp(z, [0.049, 0.100], [temple, front.max()])), limit))
    return p[:, 1] - limit


def _chest(c, rgb, spec):
    p = c.p
    if not spec.get("nipples"):
        return rgb
    r = np.linalg.norm((np.abs(p) * [1, 0, 0] + p * [0, 1, 1] - np.array([0.088, 1.262, 0.10])) * [1, 1, 0.3], axis=1)
    return mix(rgb, np.array(spec["skin"]) * [0.70, 0.48, 0.44], smooth(0.015, 0.012, r) * 0.7 * smooth(0, 0.05, p[:, 2]))


def _body_hair(c, rgb, noise, body, spec):
    p = c.p
    d = p - body["chest"]
    front = smooth(0.0, 0.04, p[:, 2]) * (1 - c.arm)
    grow = np.exp(-((d[:, 0] / 0.085) ** 2 + (d[:, 1] / 0.05) ** 2))
    line = np.exp(-((d[:, 0] / 0.016) ** 2)) * smooth(0.95, 1.0, p[:, 1]) * smooth(1.30, 1.25, p[:, 1])
    return mix(rgb, np.array(spec["hair"]) * 0.8, np.maximum(grow, line * 0.6) * front * (0.5 + 0.5 * noise(p, 0.012, 2)) * spec["body_hair"])


def _nails(c, rgb, spec):
    """Lines where the fingers and toes would part, and the nails."""
    p, skin = c.p, np.array(spec["skin"], np.float32)
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    hand = smooth(2.0, 2.02, c.arm_t)
    dark = skin * [0.55, 0.38, 0.33]
    # The four fingers, as grooves down the slab.
    for g in (-0.0445, -0.0210, 0.0025):
        rgb = mix(rgb, dark, np.exp(-(((z - g) / 0.0022) ** 2)) * smooth(0.728, 0.712, y) * hand * (x > 0.318) * 0.75)
    nail = np.array(spec.get("nails", np.minimum(skin * 1.12 + 0.03, 1)))
    f = np.abs(((z + 0.0680) / 0.0235) % 1 - 0.5) * 0.0235
    rgb = mix(rgb, nail, smooth(0.0074, 0.0060, f) * smooth(0.612, 0.616, y) * smooth(0.633, 0.628, y) * hand * smooth(0.331, 0.334, x) * 0.8)
    foot = smooth(0.10, 0.08, y) * smooth(0.135, 0.150, z)
    toe = np.abs(((x - 0.0520) / 0.0180) % 1 - 0.5) * 0.0180
    return mix(rgb, dark, smooth(0.0068, 0.0084, toe) * foot * (x > 0.060) * (x < 0.133) * smooth(-0.2, 0.2, c.n[:, 1] + 0.6 * c.n[:, 2]) * 0.8)


# ------------------------------------------------------------------ clothes

def cover(p, arm, arm_t, g, body, noise):
    """Meters inside a garment's edge: over 0 is covered. Used for both the paint and the shape."""
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    k = g["cut"]
    ax = np.abs(x)
    if k == "trunks":
        d = np.minimum(body["waist_y"] + g.get("rise", 0) - y, y - (body["crotch_y"] - g.get("leg", 0.075)))
        d = np.where(arm > 0.4, -1, d)
    elif k == "briefs":
        d = np.minimum(body["waist_y"] + g.get("rise", -0.03) - y, y - (body["crotch_y"] - 0.012 + 0.62 * np.maximum(ax - 0.035, 0)))
        d = np.where(arm > 0.4, -1, d)
    elif k == "top":
        b = body["bust_y"]
        band = np.minimum(b + 0.055 - 0.25 * np.maximum(ax - 0.05, 0) - y, y - (b - 0.075))
        strap = np.minimum(0.014 - np.abs(ax - body["strap_x"]), y - b)
        d = np.maximum(band, strap)
        # The back is cut higher, between the straps.
        d = np.where(z < body["neck"][2], np.maximum(d, np.minimum(np.minimum(b + 0.105 - y, y - (b - 0.075)), 0.12 - ax)), d)
        d = np.where((arm > 0.55) & (arm_t > 0.02), -1, d)
    elif k in ("shirt", "vest"):
        n = body["neck"]
        hole = np.sqrt((x / 0.075) ** 2 + ((y - n[1] - 0.012) / (0.085 if k == "vest" else 0.062)) ** 2 + ((z - n[2]) / 0.12) ** 2) - 1
        d = np.minimum(y - (body["waist_y"] + g.get("hem", -0.06)), hole * 0.07)
        sleeve = (g.get("sleeve", 0.62) - arm_t) * body["arm_len"]
        d = np.where(arm > 0.02, np.minimum(d, sleeve), d)
    elif k == "jeans":
        d = np.minimum(body["waist_y"] + g.get("rise", 0) - y, y - g.get("cuff", 0.09))
        d = np.where(arm > 0.4, -1, d)
    if k in ("top", "shirt", "vest"):
        d = np.minimum(d, body["neck"][1] + 0.045 - y)
    if g.get("torn"):
        t = g["torn"]
        edge = np.minimum(noise(p, 0.05, 3), 0.75)
        loose = (y - body["waist_y"]) if k == "jeans" else np.full(len(p), -1.0)
        d = d - np.where(loose > -0.05, 0, edge * 0.11 * t)
        d = np.minimum(d, (0.80 - 0.13 * t - noise(p + 3.1, 0.085, 3)) * 0.14)
    return d


def _garment(c, rgb, noise, g, body):
    d = cover(c.p, c.arm, c.arm_t, g, body, noise)
    on = smooth(-0.0006, 0.0010, d)
    p, y = c.p, c.p[:, 1]
    col = np.tile(np.array(g["color"], np.float32), (len(p), 1))
    k = g["cut"]
    folds = noise(p, 0.05, 3, (1.0, 0.45, 1.0))
    col *= (0.80 + 0.40 * folds)[:, None]
    weave = noise(p, 0.0028, 1)
    col *= (0.93 + 0.14 * weave)[:, None]
    if k == "jeans":
        fade = np.exp(-(((np.abs(p[:, 0]) - 0.10) / 0.05) ** 2)) * smooth(-0.1, 0.6, c.n[:, 2])
        col = mix(col, np.array(g["color"]) * 1.7, fade * 0.45)
        seam = np.exp(-((c.n[:, 2] / 0.05) ** 2)) * (np.abs(p[:, 0]) > 0.08)
        col *= (1 - 0.35 * seam)[:, None]
        band = smooth(0.036, 0.034, body["waist_y"] + g.get("rise", 0) - y)
        col *= (1 - 0.25 * band)[:, None]
    if k in ("trunks", "briefs"):
        w = body["waist_y"] + g.get("rise", 0 if k == "trunks" else -0.03) - y
        col = mix(col, np.array(g["band"]), smooth(0.028, 0.026, w))
        col *= (1 - 0.4 * np.exp(-(((w - 0.027) / 0.0018) ** 2)))[:, None]
    if g.get("plaid"):
        a = np.maximum(smooth(0.45, 0.55, np.abs(((p[:, 0] + p[:, 2] * 0.6) / 0.075) % 1 - 0.5) * 2), 0)
        b = smooth(0.45, 0.55, np.abs((y / 0.075) % 1 - 0.5) * 2)
        col = mix(col, g["plaid"], (a + b) * 0.36)
    ao = np.clip(c.ao, 0, 1)
    col *= (0.45 + 0.55 * ao)[:, None]
    # Hem: a stitched line and a thin shadow on the skin beside it.
    col *= (1 - 0.30 * np.exp(-(((d - 0.012) / 0.0014) ** 2)) * (0 if g.get("torn") else 1))[:, None]
    if g.get("torn"):
        col = mix(col, np.minimum(np.array(g["color"]) * 1.5 + 0.08, 1), smooth(0.007, 0.0, d) * (0.4 + 0.6 * weave) * 0.8)
    else:
        col *= (1 - 0.25 * smooth(0.004, 0.0, d))[:, None]
    rgb = rgb * (1 - 0.45 * smooth(-0.012, 0.0, d) * (1 - on))[:, None]
    return rgb * (1 - on)[:, None] + col * on[:, None]


# ------------------------------------------------------------------ the dead

def _dead_skin(c, rgb, noise, body, spec):
    p = c.p
    rgb = mix(rgb, spec["rot"], smooth(0.50, 0.80, noise(p, 0.13, 4)) * 0.75)
    rgb = mix(rgb, spec["bruise"], smooth(0.58, 0.80, noise(p + 5.0, 0.10, 4)) * 0.65)
    # Veins: thin lines where two noises cross.
    v = np.abs(noise(p + 9.0, 0.045, 2) - 0.5)
    where = smooth(0.35, 0.65, noise(p + 2.0, 0.16, 2))
    rgb = mix(rgb, spec["bruise"], (1 - smooth(0.004, 0.022, v)) * where * (0.55 - 0.25 * c.head))
    # Hands and feet have gone dark.
    ends = np.maximum(smooth(1.55, 2.1, c.arm_t), smooth(0.16, 0.03, p[:, 1]))
    return rgb * (1 - 0.42 * ends)[:, None]


def _wounds(c, rgb, noise, spec):
    p = c.p
    for at, r in spec["wounds"]:
        q = np.array(SPOTS[at])
        d = np.linalg.norm((p - q), axis=1) / r + (noise(p, 0.022, 3) - 0.5) * 0.95
        rgb = mix(rgb, np.array(spec["bruise"]) * 0.8, smooth(1.55, 0.95, d) * 0.7)
        rgb = mix(rgb, [0.30, 0.035, 0.03], smooth(1.0, 0.85, d) * 0.95)
        meat = 0.35 + 0.9 * noise(p, 0.006, 3, (1, 0.35, 1))
        rgb = np.where((d < 0.78)[:, None], np.array([0.36, 0.06, 0.045]) * meat[:, None], rgb)
        rgb = mix(rgb, [0.09, 0.01, 0.01], np.exp(-(((d - 0.80) / 0.06) ** 2)) * 0.8)
        # What ran down from it
        run = smooth(0.55, 0.75, noise(p * [1, 0.06, 1], 0.012, 2)) * smooth(q[1] - r * 4.5, q[1] - r, p[:, 1]) * (p[:, 1] < q[1])
        near = np.exp(-(((p[:, [0, 2]] - q[[0, 2]]) / (r * 0.9)) ** 2).sum(1))
        rgb = mix(rgb, [0.20, 0.02, 0.02], run * near * 0.9)
    return rgb


def _grime(c, rgb, noise, body, spec):
    p, y = c.p, c.p[:, 1]
    m = body["mouth"]
    d = p - m
    front = smooth(-0.075, -0.02, d[:, 2])
    # Blood round the mouth, down the chin, neck and chest.
    spread = np.sqrt((d[:, 0] / 0.030) ** 2 + ((d[:, 1] + 0.012) / 0.034) ** 2) + (noise(p, 0.014, 3) - 0.5) * 1.1
    blood = smooth(1.15, 0.75, spread) * front * c.head
    run = smooth(0.50, 0.70, noise(p * [1, 0.10, 1], 0.014, 2)) * np.exp(-((d[:, 0] / 0.045) ** 2))
    blood = np.maximum(blood, run * front * (d[:, 1] < 0) * smooth(-0.42, -0.12, d[:, 1]) * (1 - c.arm))
    blood = blood * smooth(0.95, 1.10, _ellipse(d[:, 0], d[:, 1] + 0.004, spec.get("mouth_wide", 0.024) * 0.92, 0.0125))     # not over the teeth
    hands = smooth(1.8, 2.15, c.arm_t) * smooth(0.40, 0.62, noise(p + 1.7, 0.05, 3))
    splash = smooth(0.76, 0.84, noise(p + 4.4, 0.11, 4)) * 0.7
    blood = np.maximum(np.maximum(blood, hands), splash * (1 - c.head)) * spec.get("blood", 1.0)
    rgb = mix(rgb, np.array([0.165, 0.022, 0.018]) * (0.7 + 0.6 * noise(p, 0.01, 2))[:, None], blood * 0.88)
    dirt = smooth(0.42, 0.85, noise(p + 6.1, 0.17, 4)) * 0.55 + smooth(0.40, 0.0, y) * 0.40
    return mix(rgb, [0.17, 0.13, 0.085], dirt * (0.4 + 0.6 * noise(p, 0.02, 2)) * (1 - 0.6 * c.head))
