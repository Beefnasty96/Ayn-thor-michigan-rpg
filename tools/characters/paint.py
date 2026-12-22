"""Paints a character's texture: every pixel knows where on the body it lies, so skin, hair, clothes,
dirt and wounds are placed in 3D and run across the texture's seams without a break."""
import numpy as np
from PIL import Image
from scipy import ndimage

SIZE = 2048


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
        t, w = vert_tris[tri_at[self.mask]], bary[self.mask]
        for name, f in fields.items():
            f = np.asarray(f, np.float32)
            setattr(self, name, np.einsum("ij,ij...->i...", w, f[t]))
        self.n /= np.maximum(np.linalg.norm(self.n, axis=1, keepdims=True), 1e-6)

    def layer(self, path):
        """A mask image from the source data, sampled at our pixels, 0..1."""
        im = Image.open(path).convert("L").resize((self.size, self.size), Image.BILINEAR)
        return np.asarray(im)[self.mask].astype(np.float32) / 255

    def image(self, rgb):
        """Back to a picture; colors bleed past the seams so none shows when scaled down."""
        out = np.zeros((self.size, self.size, 3), np.uint8)
        out[self.mask] = np.clip(rgb * 255 + 0.5, 0, 255).astype(np.uint8)
        near = ndimage.distance_transform_edt(~self.mask, return_distances=False, return_indices=True)
        return out[near[0], near[1]]


def mix(rgb, color, amount):
    a = np.clip(amount, 0, 1)[:, None]
    return rgb * (1 - a) + np.asarray(color, np.float32) * a


def paint(c, spec, body, masks):
    """c: Canvas. spec: how this character looks. body: landmarks from build.py."""
    noise = Noise(spec["seed"])
    p, y, x = c.p, c.p[:, 1], c.p[:, 0]
    zombie = spec.get("zombie", False)
    skin = np.array(spec["skin"], np.float32)
    rgb = np.tile(skin, (len(p), 1))

    # --- skin tone: blotches, blood under thin skin, darker creases
    rgb *= (0.93 + 0.14 * noise(p, 0.09))[:, None]
    rgb *= (0.97 + 0.06 * noise(p, 0.008, 2))[:, None]
    warm = np.zeros(len(p), np.float32)
    for q, r, a in body["warm"]:
        warm = np.maximum(warm, a * np.exp(-(((p - q) / r) ** 2).sum(1)))
    flush = np.array([0.80, 0.42, 0.34]) if not zombie else np.array([0.36, 0.24, 0.26])
    rgb = mix(rgb, flush, warm * 0.45)
    lips = c.layer(masks / "mpfb_lips.jpg")
    rgb = mix(rgb, spec["lips"], lips * 0.75)
    rgb = mix(rgb, skin * [0.62, 0.42, 0.38], c.layer(masks / "mpfb_aureolae.jpg") * 0.8)
    nails = np.maximum(c.layer(masks / "mpfb_fingernails.jpg"), c.layer(masks / "mpfb_toenails.jpg"))
    rgb = mix(rgb, spec.get("nails", skin * 1.12), nails * 0.8)
    rgb = mix(rgb, [0.22, 0.05, 0.05], c.layer(masks / "mpfb_inside-mouth.jpg"))

    if zombie:
        rgb = _dead_skin(c, rgb, noise, body, spec)

    # --- muscles: hollows darker and redder, ridges lighter, as if painted by hand
    hollow, ridge = np.clip(-c.curve, 0, 0.6), np.clip(c.curve, 0, 1)
    rgb *= 1 - hollow[:, None] * np.array([0.30, 0.40, 0.42]) * spec.get("relief", 1.0)
    rgb *= 1 + ridge[:, None] * 0.16 * spec.get("relief", 1.0)

    rgb = _face(c, rgb, noise, body, spec)
    if "body_hair" in spec:
        rgb = _body_hair(c, rgb, noise, body, spec)

    # --- light that never changes: corners are dark, what faces up is lighter
    ao = np.clip(c.ao, 0, 1) ** 0.8
    rgb *= (0.42 + 0.58 * ao)[:, None] * (np.array([1, 1, 1]) - (1 - ao)[:, None] * [0.0, 0.10, 0.12])
    rgb *= (0.95 + 0.07 * c.n[:, 1])[:, None]

    if zombie:
        rgb = _wounds(c, rgb, noise, body, spec)
    for g in spec["clothes"]:
        rgb = _garment(c, rgb, noise, g, body)
    if zombie:
        rgb = _grime(c, rgb, noise, body, spec)

    # --- eyeballs and teeth have their own places in the texture
    eye = c.eye_uv
    on_eye = c.part > 0.5
    r = np.hypot(eye[:, 0], eye[:, 1])
    e = np.tile(np.array(spec["sclera"], np.float32), (len(p), 1)) * (0.8 + 0.2 * smooth(0.95, 0.5, r))[:, None]
    ang = np.arctan2(eye[:, 1], eye[:, 0])
    iris = np.array(spec["iris"], np.float32) * (0.75 + 0.5 * np.abs(np.sin(ang * 9 + r * 6)))[:, None]
    ir = spec.get("iris_size", 0.52)
    e = e * smooth(ir - 0.03, ir + 0.03, r)[:, None] + iris * (1 - smooth(ir - 0.03, ir + 0.03, r))[:, None]
    e = mix(e, np.array(spec["iris"]) * 0.3, np.exp(-(((r - ir) / 0.05) ** 2)) * 0.7)
    e = mix(e, spec.get("pupil", (0.02, 0.02, 0.02)), 1 - smooth(0.19, 0.24, r))
    e *= (1 - 0.45 * smooth(0.05, 0.6, eye[:, 1]))[:, None]
    e = mix(e, [1, 1, 1], (1 - smooth(0.05, 0.10, np.hypot(eye[:, 0] + 0.17, eye[:, 1] - 0.2))) * spec.get("shine", 0.9))
    rgb = np.where(on_eye[:, None], e, rgb)
    teeth = c.part < -0.5
    tooth = np.array(spec.get("teeth", (0.75, 0.70, 0.58)), np.float32) * (0.55 + 0.5 * noise(p, 0.006, 2))[:, None]
    tooth *= (0.35 + 0.65 * smooth(0.12, 0.35, np.abs(np.sin(x * 420))))[:, None]
    rgb = np.where(teeth[:, None], tooth, rgb)
    return c.image(rgb)


def _face(c, rgb, noise, body, spec):
    p, y = c.p, c.p[:, 1]
    hair = np.array(spec["hair"], np.float32)
    front = c.head * smooth(0.1, 0.4, c.n[:, 2])
    for side, eye, radius in body["eyes"]:
        d = p - eye
        out, up = d[:, 0] * side, d[:, 1]
        # Socket shadow, then the dark rim of the lids where they touch the eyeball.
        near = np.exp(-((out / 0.021) ** 2 + ((up - 0.004) / 0.015) ** 2)) * front
        rgb = mix(rgb, np.array(spec["skin"]) * spec.get("socket", (0.62, 0.48, 0.44)), near * spec.get("socket_depth", 0.5))
        gap = np.linalg.norm(d, axis=1) - radius
        rim = (1 - smooth(0.0008, 0.0032, gap)) * smooth(0.0, 0.5, c.head) * (d[:, 2] > -0.002)
        rgb = mix(rgb, spec.get("lash", (0.09, 0.05, 0.04)), rim * np.where(up > 0, 0.95, 0.5))
        # Eyebrow
        b = spec["brow"]
        t = (out - b["from"]) / (b["to"] - b["from"])
        mid = b["up"] + b["slope"] * out + b["arch"] * np.sin(np.clip(t, 0, 1) * np.pi)
        half = b["thick"] * (1 - 0.55 * np.clip(t, 0, 1)) * smooth(-0.03, 0.12, t) * smooth(1.05, 0.7, t)
        hairs = 0.65 + 0.5 * noise(p, 0.0022, 2, (1.0, 0.5, 1))
        brow = (1 - smooth(0.6, 1.15, np.abs(up - mid) / np.maximum(half, 1e-5))) * hairs * front * (half > 0.0005)
        rgb = mix(rgb, hair * 0.7, brow * b.get("dark", 0.95))
    # The line between the lips, and nostrils (they face down, close to the tip of the nose).
    m = body["mouth"]
    q = p - m
    line = np.exp(-((q[:, 1] / 0.0016) ** 2)) * smooth(0.030, 0.018, np.abs(q[:, 0])) * front
    rgb = mix(rgb, [0.20, 0.07, 0.06], line * 0.75 * (0 if spec.get("zombie") else 1))
    if spec.get("stubble"):
        jaw = c.head * smooth(m[1] + 0.012, m[1] - 0.012, y - 0.30 * np.maximum(m[2] - 0.02 - p[:, 2], 0) * 1.0)
        jaw = np.maximum(jaw, np.exp(-((q[:, 1] - 0.016) / 0.008) ** 2) * smooth(0.036, 0.022, np.abs(q[:, 0])) * front)
        jaw *= smooth(body["chin"][1] - 0.035, body["chin"][1] - 0.005, y) * smooth(-0.10, -0.05, p[:, 2] - m[2])
        rgb = mix(rgb, hair * 0.8, jaw * (0.45 + 0.55 * noise(p, 0.0022, 1)) * spec["stubble"])
    if spec.get("scalp"):
        s = scalp(p, body, spec["scalp"].get("line", 0.0)) * c.head
        # Clipped short at the edges, fuller toward the crown.
        fuzz = (0.7 + 0.3 * noise(p, 0.002, 2)) * smooth(-0.004, 0.012, s) * (0.55 + 0.75 * smooth(0.0, 0.055, s))
        rgb = mix(rgb, hair, fuzz * spec["scalp"]["dark"])
    return rgb


def scalp(p, body, line=0.0):
    """Meters inside the hairline: over 0 is where hair grows."""
    ear, ax = body["ear"], np.abs(p[:, 0])
    z = p[:, 2] - ear[2]
    front = body["brow_y"] + 0.041 + line - 0.012 * smooth(0.030, 0.058, ax)
    temple = body["brow_y"] + 0.006 + line * 0.5
    limit = np.interp(z, [-0.075, -0.030, -0.012, 0.004, 0.022, 0.030, 0.046, 0.080],
                      [ear[1] - 0.040, ear[1] - 0.030, ear[1] + 0.015, ear[1] + 0.030, ear[1] + 0.032, temple, temple + 0.010, front.max() + 0.03])
    limit = np.where(z > 0.046, np.minimum(np.maximum(limit, temple), front), limit)
    return p[:, 1] - limit


def _body_hair(c, rgb, noise, body, spec):
    p = c.p
    chest, navel = body["chest"], body["navel"]
    d = p - chest
    front = smooth(0.0, 0.4, c.n[:, 2]) * (1 - c.arm)
    grow = np.exp(-((d[:, 0] / 0.085) ** 2 + (d[:, 1] / 0.06) ** 2))
    line = np.exp(-((d[:, 0] / 0.018) ** 2)) * smooth(navel[1] - 0.12, navel[1] - 0.04, p[:, 1]) * smooth(chest[1] + 0.02, chest[1] - 0.05, p[:, 1])
    grow = np.maximum(grow, line * 0.7) * front
    shin = (1 - c.arm) * smooth(body["knee_y"] + 0.02, body["knee_y"] - 0.08, p[:, 1]) * smooth(0.10, 0.16, p[:, 1]) * 0.45
    fore = smooth(1.05, 1.25, c.arm_t) * smooth(2.0, 1.8, c.arm_t) * 0.22
    grow = np.maximum(grow, np.maximum(shin, fore))
    strands = smooth(0.42, 0.78, noise(p, 0.006, 3, (1.6, 0.7, 1.0)))
    return mix(rgb, np.array(spec["hair"]) * 0.8, grow * (0.25 + 0.75 * strands) * spec["body_hair"])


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
        strap = np.minimum(0.021 - np.abs(ax - body["strap_x"]), y - b)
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
    col *= (0.45 + 0.55 * ao)[:, None] * (1 + 0.25 * np.clip(c.curve, -1, 1))[:, None]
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


def _wounds(c, rgb, noise, body, spec):
    p = c.p
    for q, r in body["wounds"]:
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
    hands = smooth(1.8, 2.15, c.arm_t) * smooth(0.40, 0.62, noise(p + 1.7, 0.05, 3))
    splash = smooth(0.76, 0.84, noise(p + 4.4, 0.11, 4)) * 0.7
    blood = np.maximum(np.maximum(blood, hands), splash * (1 - c.head)) * spec.get("blood", 1.0)
    rgb = mix(rgb, np.array([0.165, 0.022, 0.018]) * (0.7 + 0.6 * noise(p, 0.01, 2))[:, None], blood * 0.88)
    dirt = smooth(0.42, 0.85, noise(p + 6.1, 0.17, 4)) * 0.55 + smooth(0.40, 0.0, y) * 0.40
    return mix(rgb, [0.17, 0.13, 0.085], dirt * (0.4 + 0.6 * noise(p, 0.02, 2)) * (1 - 0.6 * c.head))
