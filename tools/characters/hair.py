"""Hair as one low-poly shell that is draped over the head: a cap that follows the skull and,
for long hair, a curtain that falls from it onto the back and shoulders."""
import numpy as np


def drape(ray, body, style, seed):
    """ray(origin, direction) gives the distance to the body, or None.
    Returns points, quads and texture coordinates (v: 0 at the crown, 1 at the tips)."""
    rng = np.random.default_rng(seed)
    cols = style["cols"]
    mid = np.array([0.0, body["brow_y"] + 0.012, body["ear"][2] + 0.004])
    turn = np.linspace(-np.pi, np.pi, cols + 1)          # 0 is the back of the head
    clump = rng.random(cols)
    lift = style["lift"]
    caps, tail = style["cap_rows"], style.get("tail_rows", 0)

    def out(a):
        return np.array([np.sin(a), 0.0, -np.cos(a)])

    pts, uv, used = [], [], np.zeros((caps + tail + 1, cols + 1), bool)
    for c, a in enumerate(turn):
        face = abs(a) / np.pi                            # 1 is straight ahead
        k = clump[c % cols]
        long = tail and face < style["open"]
        # How far down the cap goes: to the hairline in front, lower beside and behind.
        front = np.interp(face, [0, 0.35, 0.56, 0.66, 0.78, 1.0], style["edge"])
        end = 90.0 if long else front + style["messy"] * 5 * (k - 0.5)
        last = None
        for r in range(caps + 1):
            t = r / caps
            phi = np.radians(end * t + 0.5)
            d = out(a) * np.sin(phi) + np.array([0, np.cos(phi), 0])
            hit = ray(mid, d, True) or 0.1
            puff = lift * (1 if long else 1 - 1.25 * t ** 4)
            puff *= 0.8 + style["messy"] * (k - 0.3) * (0.3 + t)
            if style.get("quiff"):
                puff += style["quiff"] * np.exp(-((1 - face) / 0.35) ** 2) * np.sin(min(t * 1.15, 1) * np.pi) ** 0.7
            pts.append(mid + d * (hit + puff))
            uv.append([c / cols * 3, 0.5 * t])
            used[r, c] = True
            last = pts[-1]
        for r in range(1, tail + 1):
            if not long:
                pts.append(last)
                uv.append([c / cols * 3, 0.5])
                continue
            t = r / tail
            tip = style["tip"] + (rng.random() if r == tail else 0) * 0.02 * style["messy"]
            y = mid[1] + (body["neck"][1] + tip - mid[1]) * t
            radius = np.hypot(last[0] - mid[0], last[2] - mid[2])
            axis = np.array([0, y, mid[2]])
            hit = ray(axis, out(a)) or 0.06
            wide = radius * (1 - 0.10 * t) + style["messy"] * 0.010 * (k - 0.5) * t
            wide = max(wide, min(hit + 0.012, radius + 0.045))
            pts.append(np.array([0, y, mid[2]]) + out(a) * wide)
            uv.append([c / cols * 3, 0.5 + 0.5 * t])
            used[caps + r, c] = True
    pts, uv = np.array(pts), np.array(uv)
    row = caps + tail + 1
    quads = []
    for c in range(cols):
        for r in range(row - 1):
            if used[r, c] and used[r + 1, c] and used[r, c + 1] and used[r + 1, c + 1]:
                a, b = c * row + r, (c + 1) * row + r
                quads.append([a, b, b + 1, a + 1])
    return pts, np.array(quads), uv


def strands(color, seed, size=(128, 256)):
    """The hair texture: strands along v, darker at the roots and in the gaps."""
    rng = np.random.default_rng(seed)
    w, h = size
    img = np.zeros((h, w), np.float32)
    x = np.arange(w)
    for width, weight in ((3, 0.30), (8, 0.35), (21, 0.35)):
        row = rng.random(w // width + 1)
        wave = np.sin(np.linspace(0, 5, h) + rng.random() * 6) * width * 0.35
        for y in range(h):
            u = ((x + wave[y]) % w) / width
            i = u.astype(int) % (w // width)
            f = u - u.astype(int)
            img[y] += weight * (row[i] * (1 - f) + row[(i + 1) % (w // width)] * f)
    v = np.linspace(0, 1, h)[:, None]
    shine = 0.35 * np.exp(-(((v - 0.30) / 0.09) ** 2)) + 0.12 * np.exp(-(((v - 0.66) / 0.10) ** 2))
    light = (0.55 + 1.0 * img) * (0.90 + 0.20 * v) + shine * img
    return (np.clip(np.array(color)[None, None] * light[..., None], 0, 1) * 255).astype(np.uint8)
