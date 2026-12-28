"""The look of the game (Chris, 2026-12-27): a low poly, stylized version of the real world. Textures are reduced to a few
flat colours in plain shapes: no grain, no stains, no bumps. A brick wall is still a brick wall, but a drawn one.

make_textures.py and make_furniture_textures.py run everything they draw through flat(). The ground has no texture at
all, only a colour per kind (make_ground.py), and trees are solid shapes (trees/crowns.py).
"""
import numpy as np
from scipy import ndimage

SEE = np.array([.55, .75, .35])         # how much a difference in red, green and blue counts
FAINT = 7                               # patterns with less contrast than this (of 255) are left out


def flat(rgb, colors=5, smooth=0.8, calm=0.92, busy=0.30):
    """A seamless picture (uint8) in at most `colors` flat colours. smooth: details smaller than this many pixels go,
    calm: how much of the contrast between the colours stays. Where more than `busy` of the pixels are edges, it is
    grit and not a pattern: that becomes one plain colour. So does what hardly varies at all: those are only blotches."""
    out, edges = _flat(rgb, colors, smooth, calm)
    lo, hi = np.percentile(out @ [.3, .59, .11], [.5, 99.5])
    if edges > busy or hi - lo < FAINT and np.ptp(out.reshape(-1, 3).mean(0) - out.reshape(-1, 3), 0).max() < 2 * FAINT:
        out = np.broadcast_to((rgb.reshape(-1, 3).mean(0) + .5).astype(np.uint8), rgb.shape).copy()
    return out


def _flat(rgb, colors, smooth, calm):
    a = ndimage.median_filter(rgb, (3, 3, 1), mode="wrap").astype(np.float32)
    a = ndimage.gaussian_filter(a, (smooth, smooth, 0), mode="wrap")
    h, w = a.shape[:2]
    p = a.reshape(-1, 3)
    k = middles(p[:: max(1, len(p) // 6000)], colors)
    near = ((p[:, None] * SEE - k[None] * SEE) ** 2).sum(2).argmin(1)
    # Single pixels follow what is around them.
    votes = np.stack([ndimage.uniform_filter((near == q).reshape(h, w).astype(np.float32), 3, mode="wrap") for q in range(len(k))])
    votes += 0.2 * np.stack([(near == q).reshape(h, w) for q in range(len(k))])
    near = votes.argmax(0)
    raw = rgb.reshape(-1, 3).astype(np.float32)
    mean = raw.mean(0)
    k = np.stack([raw[near.ravel() == q].mean(0) if (near == q).any() else k[q] for q in range(len(k))])
    out = np.clip((mean + (k - mean) * calm)[near] + .5, 0, 255).astype(np.uint8)
    # Colours that can hardly be told apart don't count as edges.
    step = np.abs(k[near] @ [.3, .59, .11] - np.roll(k[near] @ [.3, .59, .11], 1, 0)) + np.abs(k[near] @ [.3, .59, .11] - np.roll(k[near] @ [.3, .59, .11], 1, 1))
    return out, float((step > 4).mean())


def middles(p, n):
    """k-means, always the same result."""
    q = p[np.argsort(p @ [.3, .59, .11])]
    k = q[((np.arange(n) + .5) / n * len(q)).astype(int)].copy()
    for _ in range(14):
        near = ((p[:, None] * SEE - k[None] * SEE) ** 2).sum(2).argmin(1)
        for i in range(n):
            if (near == i).any():
                k[i] = p[near == i].mean(0)
    return k
