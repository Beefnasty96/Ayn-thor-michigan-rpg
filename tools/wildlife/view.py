"""Pictures of the models, to look at while making them: view.sheet(path, [[(model, matrices or None, yaw, pitch), ...], ...])."""
import numba as nb
import numpy as np
from PIL import Image


@nb.njit(cache=True)
def _fill(px, py, pz, col, depth, img):
    h, w = depth.shape
    for t in range(len(px)):
        x0, x1, x2 = px[t]
        y0, y1, y2 = py[t]
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        for y in range(max(int(min(y0, y1, y2)), 0), min(int(max(y0, y1, y2)) + 2, h)):
            for x in range(max(int(min(x0, x1, x2)), 0), min(int(max(x0, x1, x2)) + 2, w)):
                b = ((x - x0) * (y2 - y0) - (x2 - x0) * (y - y0)) / area
                c = ((x1 - x0) * (y - y0) - (x - x0) * (y1 - y0)) / area
                a = 1 - b - c
                if a < 0 or b < 0 or c < 0:
                    continue
                z = a * pz[t, 0] + b * pz[t, 1] + c * pz[t, 2]
                if z > depth[y, x]:
                    depth[y, x] = z
                    for q in range(3):
                        img[y, x, q] = a * col[t, 0, q] + b * col[t, 1, q] + c * col[t, 2, q]


def skinned(m, mats):
    if mats is None:
        return m["v"]
    h = np.hstack([m["v"], np.ones((len(m["v"]), 1))])
    return sum(np.einsum("nij,nj->ni", mats[m["b"][:, k]], h) * m["w"][:, k:k + 1] for k in range(2))


def picture(m, mats=None, yaw=60, pitch=12, size=(420, 360), span=None, mid=None, ground=True):
    w, h = size[0] * 2, size[1] * 2
    v = skinned(m, mats)
    if mid is None:
        mid = (v.min(0) + v.max(0)) / 2
    if span is None:
        span = np.linalg.norm(v.max(0) - v.min(0)) * 0.86
    a, b = np.radians(yaw), np.radians(pitch)
    right = np.array([np.cos(a), 0, -np.sin(a)])
    to = np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)])
    up = np.cross(to, right)
    f, c = m["f"], m["c"]
    if ground:
        s = span
        v = np.vstack([v, [[-s, 0, -s], [s, 0, -s], [s, 0, s], [-s, 0, s]]])
        n0 = len(v) - 4
        f = np.vstack([f, [[n0, n0 + 1, n0 + 2], [n0, n0 + 2, n0 + 3]]])
        c = np.vstack([c, np.full((4, 3), 0.42) * [0.8, 1.0, 0.6]])
    q = v - mid
    scale = min(w, h) / span
    sx, sy, sz = q @ right * scale + w / 2, h / 2 - q @ up * scale, q @ to
    n = -np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    front = n @ to > 0                       # what the game doesn't draw isn't drawn here either
    sun = np.array([0.5, 0.75, 0.45])
    sun /= np.linalg.norm(sun)
    light = (np.maximum(n @ sun, 0) * 0.85 + 0.42 + 0.18 * n[:, 1])[:, None, None]
    col = np.clip(c[f] * light, 0, 1) ** (1 / 1.0)
    img = np.empty((h, w, 3), np.float32)
    img[:] = [0.70, 0.78, 0.86]
    depth = np.full((h, w), -1e9, np.float32)
    f, col = f[front], col[front]
    _fill(sx[f].astype(np.float64), sy[f].astype(np.float64), sz[f].astype(np.float64), col.astype(np.float64), depth, img)
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    return im.resize(size, Image.LANCZOS)


def sheet(path, rows):
    w = max(sum(i.width for i in r) for r in rows)
    h = sum(r[0].height for r in rows)
    out = Image.new("RGB", (w, h))
    y = 0
    for r in rows:
        x = 0
        for i in r:
            out.paste(i, (x, y))
            x += i.width
        y += r[0].height
    out.save(path, quality=88)
