"""Turns the trees of grow.py into triangles, exactly as the game does (game/scripts/tree_models.gd), and draws them:
for the pictures of far trees (bake.py) and to look at while working on them."""
import math

import numba
import numpy as np

BARK_METERS = 1.6256
ROWS = (0.0, 0.45, 1.0)         # heights of a card's three edges; their widths fit the picture (card_shape)


def card_shape(alpha):
    """Half the width a card needs at each of its ROWS so that nothing of the picture is cut off, as small as possible."""
    n = alpha.shape[0]
    a = alpha > 90
    need = np.zeros(n)
    x = np.abs((np.arange(n) + .5) / n - .5)
    for r in range(n):
        if a[r].any():
            need[n - 1 - r] = min(.5, x[a[r]].max() + 1.5 / n)
    v = (np.arange(n) + .5) / n
    best, out = 9e9, None
    lo, hi = v <= ROWS[1], v > ROWS[1]
    for m in np.linspace(.30, .60, 31):
        t = v[lo] / ROWS[1]
        w0 = max(0.02, float(np.max(np.where(t < .985, (need[lo] - m * t) / np.maximum(1 - t, .015), 0))))
        t = (v[hi] - ROWS[1]) / (1 - ROWS[1])
        w2 = max(0.02, float(np.max(np.where(t > .015, (need[hi] - m * (1 - t)) / np.maximum(t, .015), 0))))
        if np.any(need[lo] > w0 * (1 - v[lo] / ROWS[1]) + m * v[lo] / ROWS[1] + .02):
            continue
        area = (w0 + m) * ROWS[1] + (m + w2) * (1 - ROWS[1])
        if area < best and w0 <= .75 and w2 <= .75:
            best, out = area, (w0, m, w2)
    return out or (.5, .5, .5)


def triangles(tree, shapes):
    """-> position (n, 3, 3), uv (n, 3, 2), normal (n, 3, 3), shade (n, 3), picture (n): -1 bark, else 0 or 1."""
    P, U, N, S, L = [], [], [], [], []
    for sides, rings in tree.tubes:
        rings = np.array(rings)
        pts, rad = rings[:, :3], rings[:, 3]
        around = max(1, round(2 * math.pi * rad[0] / BARK_METERS * 2)) / 2      # half repeats, so the seam is hardly seen
        d = np.gradient(pts, axis=0)
        d /= np.linalg.norm(d, axis=1)[:, None]
        ref = np.array([1.0, 0, 0]) if abs(d[0][0]) < .8 else np.array([0, 0, 1.0])
        length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]) / BARK_METERS
        ring = []
        for q in range(len(pts)):
            a = np.cross(d[q], ref)
            a /= np.linalg.norm(a)
            b = np.cross(d[q], a)
            ang = np.arange(sides + 1) / sides * 2 * math.pi
            nn = np.cos(ang)[:, None] * a + np.sin(ang)[:, None] * b
            ring.append((pts[q] + nn * rad[q], nn))
        for q in range(len(pts) - 1):
            for k in range(sides):
                (p0, n0), (p1, n1) = ring[q], ring[q + 1]
                uv = lambda qq, kk: (kk / sides * around, length[qq])
                A = (p0[k], n0[k], uv(q, k)), (p0[k + 1], n0[k + 1], uv(q, k + 1)), (p1[k], n1[k], uv(q + 1, k)), (p1[k + 1], n1[k + 1], uv(q + 1, k + 1))
                for tri in ((0, 1, 2), (1, 3, 2)):
                    P.append([A[i][0] for i in tri]); N.append([A[i][1] for i in tri]); U.append([A[i][2] for i in tri])
                    S.append([1.0] * 3); L.append(-1)
    for foot, along, across, length, wide, shade, pic, bend in tree.cards:
        w = shapes[pic]
        half = length * wide
        n = np.cross(across, along)
        rows = []
        for q, v in enumerate(ROWS):
            c = foot + along * length * v + n * bend * length * (1 if q == 1 else 0)
            rows.append([(c - across * w[q] * half, (.5 - w[q], v)), (c + across * w[q] * half, (.5 + w[q], v))])
        for q in range(2):
            quad = rows[q] + rows[q + 1]
            for tri in ((0, 1, 2), (1, 3, 2)):
                p = np.array([quad[i][0] for i in tri])
                P.append(p); U.append([quad[i][1] for i in tri])
                o = p * (1, 0, 1) + np.array([0, 1, 0]) * (p[:, 1:2] - tree.middle) * tree.round
                o /= np.linalg.norm(o, axis=1)[:, None] + 1e-6
                o[:, 1] += tree.up
                N.append(o / (np.linalg.norm(o, axis=1)[:, None] + 1e-6)); S.append([shade] * 3); L.append(pic)
    return np.array(P), np.array(U), np.array(N), np.array(S), np.array(L)


@numba.njit(cache=True)
def raster(P, U, N, S, L, leaves, bark, W, H, out, nrm, zbuf, cut):
    """P in pixels (x right, y down, z larger = nearer)."""
    lh, bh = leaves.shape[1], bark.shape[0]
    for t in range(P.shape[0]):
        x0, y0, z0 = P[t, 0]
        x1, y1, z1 = P[t, 1]
        x2, y2, z2 = P[t, 2]
        d = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(d) < 1e-9:
            continue
        ax, bx = max(0, int(min(x0, x1, x2))), min(W - 1, int(max(x0, x1, x2)) + 1)
        ay, by = max(0, int(min(y0, y1, y2))), min(H - 1, int(max(y0, y1, y2)) + 1)
        for y in range(ay, by + 1):
            for x in range(ax, bx + 1):
                px, py = x + .5, y + .5
                b = ((px - x0) * (y2 - y0) - (x2 - x0) * (py - y0)) / d
                c = ((x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)) / d
                a = 1 - b - c
                if a < 0 or b < 0 or c < 0:
                    continue
                z = a * z0 + b * z1 + c * z2
                if z <= zbuf[y, x]:
                    continue
                u = a * U[t, 0, 0] + b * U[t, 1, 0] + c * U[t, 2, 0]
                v = a * U[t, 0, 1] + b * U[t, 1, 1] + c * U[t, 2, 1]
                s = a * S[t, 0] + b * S[t, 1] + c * S[t, 2]
                if L[t] >= 0:
                    iy, ix = int((1 - v) * lh), int(u * lh)
                    if iy < 0 or ix < 0 or iy >= lh or ix >= lh or leaves[L[t], iy, ix, 3] < cut:
                        continue
                    for k in range(3):
                        out[y, x, k] = leaves[L[t], iy, ix, k] * s
                else:
                    iy, ix = int((v % 1.0) * bh) % bh, int((u % 1.0) * bh) % bh
                    for k in range(3):
                        out[y, x, k] = bark[iy, ix, k] * s
                zbuf[y, x] = z
                for k in range(3):
                    nrm[y, x, k] = a * N[t, 0, k] + b * N[t, 1, k] + c * N[t, 2, k]


def picture(tris, box, W, H, leaves, bark, yaw=0.0):
    """The tree seen from +z after turning it by yaw: colour (float, 0..255), normals, covered. box: x0, y0, x1, y1 in meters."""
    P, U, N, S, L = tris
    c, s = math.cos(yaw), math.sin(yaw)
    M = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    Q, NN = P @ M.T, N @ M.T
    x0, y0, x1, y1 = box
    R = np.empty_like(Q)
    R[..., 0] = (Q[..., 0] - x0) / (x1 - x0) * W
    R[..., 1] = (y1 - Q[..., 1]) / (y1 - y0) * H
    R[..., 2] = Q[..., 2]
    out, nrm, z = np.zeros((H, W, 3), np.float32), np.zeros((H, W, 3), np.float32), np.full((H, W), -1e9, np.float32)
    raster(R, U, NN, S, L.astype(np.int64), leaves, bark, W, H, out, nrm, z, 110)
    return out, nrm, z > -1e8
