"""The solid low poly shape of a tree's leaves, worked out from its branch tips (grow.py): a handful of lumps, or for
conifers cones stacked on each other, for trees near the player, and five rings for trees far away. Both follow what the
tree has grown like, so an elm is still a vase and a spruce still a spire.

game/data/crowns.bin: "CRO1", how many, where each begins, then per model
    5 rings from the lowest leaf to the highest: height, radius, middle x and z      int16 / 800
    radius of the trunk, how high it is seen from afar                                uint16 / 20000, int16 / 800
    number of lumps, 1 if they are cones
    per lump: middle x, y, z (of a cone: of its base), radius, half its height (of a cone: its height), how light it is
    per branch tip: the lump it belongs to
"""
import struct

import numpy as np

CONES = {"spruce", "norway_spruce", "black_spruce", "fir", "hemlock", "larch", "pencil", "cedar", "pyramid_conifer"}
PLATES = {"white_pine", "red_pine", "jack_pine", "irregular_pine"}      # branches in flat layers with gaps between them


def tips(tree):
    """Where the branch tips begin, their middles and their ends."""
    foot = np.array([c[0] for c in tree.cards])
    way = np.array([c[1] * c[3] for c in tree.cards])
    return foot, foot + way * .5, foot + way


def rings(tree):
    foot, mid, end = tips(tree)
    p = np.concatenate([foot, mid, end])
    lo, hi = np.percentile(p[:, 1], 2), p[:, 1].max()
    tall = max(hi - lo, .1)
    out = []
    for t, wide in ((0, .10), (.22, .16), (.50, .16), (.78, .14), (1, .06)):
        y = lo + t * tall
        q = p[np.abs(p[:, 1] - y) < wide * tall]
        if len(q) < 4:
            q = p[np.argsort(np.abs(p[:, 1] - y))[:6]]
        cx, cz = q[:, 0].mean(), q[:, 2].mean()
        r = np.percentile(np.hypot(q[:, 0] - cx, q[:, 2] - cz), 86)
        out.append([y, r, cx, cz])
    out[0][1] *= .35
    out[4][1] *= .25
    return out


def cones(tree):
    """-> lumps, the lump of every tip."""
    foot, mid, end = tips(tree)
    lo, hi = np.percentile(end[:, 1], 3), max(end[:, 1].max(), foot[:, 1].max())
    n = int(np.clip(round((hi - lo) / 1.7), 3, 8))
    # Closer together towards the top.
    at = lo + (hi - lo) * (1 - (1 - np.arange(n + 1) / n) ** 1.15)
    who = np.clip(np.searchsorted(at, mid[:, 1], side="right") - 1, 0, n - 1)
    out = []
    last = 9e9
    for k in range(n):
        q = end[who == k] if (who == k).any() else end[np.argsort(np.abs(mid[:, 1] - at[k]))[:4]]
        cx, cz = q[:, 0].mean() * .6, q[:, 2].mean() * .6
        r = min(last, float(np.percentile(np.hypot(q[:, 0] - cx, q[:, 2] - cz), 85)) * 1.08)
        last = r
        high = (at[min(k + 2, n)] - at[k]) * (1.0 if k < n - 1 else 1.05)
        out.append([cx, at[k] - .05 * (hi - lo) / n, cz, max(r, .12), max(high, .3), .80 + .20 * k / max(1, n - 1)])
    return out, who


def lumps(tree, flat):
    foot, mid, end = tips(tree)
    size = np.ptp(np.concatenate([foot, end]), axis=0) + .1
    volume = float(np.prod(size)) ** (1 / 3)
    n = int(np.clip(round(2.2 + volume * (1.25 if flat else .75)), 2, 14 if flat else 11))
    n = min(n, len(mid))
    # k-means, started far apart from each other.
    c = [mid[np.argmax(mid[:, 1])]]
    while len(c) < n:
        d = np.min([((mid - q) ** 2).sum(1) for q in c], axis=0)
        c.append(mid[int(np.argmax(d))])
    c = np.array(c)
    for _ in range(12):
        who = ((mid[:, None] - c[None]) ** 2).sum(2).argmin(1)
        for k in range(n):
            if (who == k).any():
                c[k] = mid[who == k].mean(0)
    out = []
    lo, hi = mid[:, 1].min(), mid[:, 1].max() + .01
    for k in range(n):
        q = np.concatenate([mid[who == k], end[who == k]]) if (who == k).any() else c[k:k + 1]
        m = c[k]
        r = float(np.percentile(np.hypot(q[:, 0] - m[0], q[:, 2] - m[2]), 72 if flat else 82)) * (1.0 if flat else 1.12)
        h = float(np.percentile(np.abs(q[:, 1] - m[1]), 82)) * 1.15
        r = max(r, h * .7, .2)
        out.append([*m, r, max(h, r * .42), .72 + .28 * (m[1] - lo) / (hi - lo)])
    return out, who


def pack(tree, kind):
    r0 = tree.tubes[0][1][0][3]
    place = lambda v: struct.pack(f"<{len(v)}h", *[int(np.clip(round(q * 800), -32767, 32767)) for q in v])
    if not tree.cards:
        top = tree.tubes[0][1][-1]
        return place([top[1], 0, top[0], top[2]] * 5) + struct.pack("<H", round(r0 * 20000)) + place([top[1]]) + b"\0\0"
    ring = rings(tree)
    cone = kind in CONES
    ls, who = cones(tree) if cone else lumps(tree, kind in PLATES)
    out = [place([v for r in ring for v in r]), struct.pack("<H", min(65535, round(r0 * 20000))), place([ring[2][0]]), struct.pack("<BB", len(ls), int(cone))]
    for q in ls:
        out.append(place(q[:5]) + struct.pack("<B", round(q[5] * 200)))
    out.append(bytes(int(w) for w in who))
    return b"".join(out)


def colour(pics):
    """The mean colour of a species' leaves, a little stronger than in the pictures: it has to do without their play of light."""
    p = pics.reshape(-1, 4).astype(float)
    c = p[p[:, 3] > 128][:, :3].mean(0)
    grey = c @ [.3, .59, .11]
    return [round(float(v), 3) for v in np.clip((grey + (c - grey) * 1.12) * 1.02 / 255, 0, 1)]
