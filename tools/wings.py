"""Cuts a big building into the wings and towers it is made of, by what laser scans say about its height.

A footprint on the map is one outline with one height, also when the building is a low base with four
towers on it. wings() cuts it with straight lines along its walls: where the height changes most, then
wherever a piece is still too big, too long, bent or has a courtyard in it. Pieces fit together exactly."""
from __future__ import annotations

import math

import numpy as np
import shapely
from scipy import ndimage

LARGEST = 2400.0        # m2 of a wing
LONGEST = 74.0          # m
SMALLEST = 240.0
STEP = 2.4              # m: less of a difference in height is no other wing
ALIKE = 2.3             # wings this close in height may be one


def parts(g):
    return [p for p in shapely.get_parts(g) if p.geom_type == "Polygon" and p.area > 0.05]


def without_fins(p, thin=0.08):
    """p without parts thinner than twice that, which would stand there as walls without a building behind them."""
    q = p.buffer(-thin, join_style="mitre").buffer(thin, join_style="mitre")
    if q.is_empty or max(q.distance(shapely.Point(c)) for c in p.exterior.coords) < 0.4:
        return p
    best = max(parts(q), key=lambda x: x.area)
    return best if q.area - best.area < 12 else p          # (two big parts that only a thin one joins stay together)


def _unit(degrees):
    return np.array([math.cos(math.radians(degrees)), math.sin(math.radians(degrees))])


def _apart(a, b):
    d = np.abs(a - b)
    return np.minimum(d, 90 - d)


def directions(p):
    """The up to three directions most of the walls have, 0 to 90 degrees."""
    d = np.vstack([np.diff(np.array(r.coords), axis=0) for r in [p.exterior, *p.interiors]])
    length = np.hypot(*d.T)
    angle = np.degrees(np.arctan2(d[:, 1], d[:, 0])) % 90
    left, out = length.copy(), []
    while len(out) < 3:
        votes = [left[_apart(angle, a) < 4].sum() for a in angle]
        k = int(np.argmax(votes))
        if out and votes[k] < 0.15 * length.sum():
            break
        a0 = angle[k]
        near = _apart(angle, a0) < 4
        off = (angle[near] - a0 + 45) % 90 - 45
        out.append((a0 + np.average(off, weights=np.maximum(left[near], 1e-9))) % 90)
        left[_apart(angle, a0) < 12] = 0
        if left.sum() < 0.15 * length.sum():
            break
    return out


def _cut(p, n, t):
    """The two sides of the line n . x = t."""
    e, o, far = np.array([-n[1], n[0]]), n * t, 1e4
    half = shapely.Polygon([o - e * far, o + e * far, o + e * far - n * far, o - e * far - n * far])
    return p.intersection(half), p.difference(half)


def _boxed(p):
    """How much of its smallest rectangle a shape fills."""
    return p.area / max(shapely.minimum_rotated_rectangle(p).area, 1.0)


def _by_height(p, xy, h, dirs, corners):
    best = None
    all_ = ((h - h.mean()) ** 2).sum()
    for a in dirs:
        for n in (_unit(a), _unit(a + 90)):
            s = xy @ n
            k = np.floor(s - s.min()).astype(int)
            count, total = np.bincount(k), np.bincount(k, h)
            if len(count) < 9:
                continue
            c, t = np.cumsum(count)[:-1], np.cumsum(total)[:-1]
            m = np.arange(1, len(c) + 1)
            rest = len(h) - c
            ok = (c > SMALLEST * 0.8) & (rest > SMALLEST * 0.8) & (m >= 7) & (len(count) - m >= 7)
            low, high = t / np.maximum(c, 1), (h.sum() - t) / np.maximum(rest, 1)
            gain = np.where(ok & (np.abs(low - high) >= STEP), (low - h.mean()) ** 2 * c + (high - h.mean()) ** 2 * rest, 0)
            j = int(np.argmax(gain))
            if gain[j] > max(2600.0, 0.03 * all_) and (best is None or gain[j] > best[0]):
                best = (gain[j], n, s.min() + j + 1)
    if best is None:
        return None
    _, n, t = best
    v = corners @ n                  # onto a corner of the outline close by
    k = np.argmin(np.abs(v - t))
    return n, v[k] if abs(v[k] - t) < 2.6 else t


def _by_shape(p, dirs, corners):
    n0, n1 = _unit(dirs[0]), _unit(dirs[0] + 90)
    size = max(np.ptp(corners @ n0), np.ptp(corners @ n1))
    if not (p.interiors or p.area > LARGEST or size > LONGEST or (_boxed(p) < 0.7 and p.area > 500)):
        return None
    best = None
    for a in dirs:
        for n in (_unit(a), _unit(a + 90)):
            v = corners @ n
            lo, hi = v.min(), v.max()
            for t in {*np.round(v, 2), *(lo + (hi - lo) * np.array([0.33, 0.42, 0.5, 0.58, 0.67]))}:
                if t - lo < 6 or hi - t < 6:
                    continue
                one, two = _cut(p, n, t)
                if min(one.area, two.area) < SMALLEST * 1.2:
                    continue
                pieces = parts(one) + parts(two)
                e = np.array([-n[1], n[0]])
                length = p.intersection(shapely.LineString([n * t - e * 1e4, n * t + e * 1e4])).length
                cost = 0.5 * length / math.sqrt(p.area) - 0.8 * min(one.area, two.area) / p.area \
                    + 0.8 * sum(len(q.interiors) for q in pieces) - 1.6 * sum(_boxed(q) * q.area for q in pieces) / p.area \
                    + (0.3 if hi - lo < 0.6 * size else 0.0)
                if best is None or cost < best[0]:
                    best = (cost, n, t)
    return best[1:] if best else None


def _divide(p, xy, h, dirs, depth=0):
    if p.area < 2 * SMALLEST or depth > 16:
        return [p]
    corners = np.vstack([np.array(r.coords) for r in [p.exterior, *p.interiors]])
    cut = _by_height(p, xy, h, dirs, corners) if len(h) > 50 else None
    cut = cut or _by_shape(p, dirs, corners)
    if cut is None:
        return [p]
    out = []
    for side in _cut(p, *cut):
        for q in parts(side):
            if q.area > 1:
                m = shapely.contains_xy(q, xy[:, 0], xy[:, 1])
                out += _divide(q, xy[m], h[m], dirs, depth + 1)
    return out


def snap(g, grid):
    """shapely.set_precision(), also for the few outlines it stumbles over."""
    try:
        return shapely.set_precision(g, grid)
    except shapely.errors.GEOSException:
        g = shapely.make_valid(g.buffer(grid, join_style="mitre").buffer(-grid, join_style="mitre"))
        try:
            return shapely.set_precision(g, grid)
        except shapely.errors.GEOSException:
            return shapely.set_precision(g, grid, mode="pointwise").buffer(0)


def _join(p, q):
    g = shapely.union_all([x.buffer(0.02, join_style="mitre") for x in (p, q)]).buffer(-0.02, join_style="mitre")
    return max(parts(snap(g, 0.001)) or parts(g) or [p, q], key=lambda x: x.area)


def _touch(p, q):
    return p.buffer(0.05).intersection(q.exterior).length if p.distance(q) < 0.05 else 0.0


def _absorb(pieces):
    """Bits too small or narrow join the neighbor they share most wall with."""
    pieces = list(pieces)
    while True:
        for i in sorted(range(len(pieces)), key=lambda k: pieces[k].area):
            p = pieces[i]
            if p.area >= SMALLEST * 0.7 and p.buffer(-3.2).area > 25:
                continue
            near = sorted(((_touch(p, q), j) for j, q in enumerate(pieces) if j != i), reverse=True)
            for length, j in near[:3]:
                if length > 1.0 and not (u := _join(p, pieces[j])).interiors:
                    pieces[j] = u
                    del pieces[i]
                    break
            else:
                continue
            break
        else:
            return pieces


def _merge(pieces, tops):
    """Neighbors of one height become one wing again, where that makes a good shape."""
    pieces, tops = list(pieces), list(tops)
    while True:
        best = None
        for i in range(len(pieces)):
            for j in range(i + 1, len(pieces)):
                p, q = pieces[i], pieces[j]
                if None in (tops[i], tops[j]) or abs(tops[i] - tops[j]) > ALIKE or p.area + q.area > LARGEST or _touch(p, q) < 6:
                    continue
                u = _join(p, q)
                box = np.array(shapely.minimum_rotated_rectangle(u).exterior.coords)[:3]
                better = _boxed(u) - (_boxed(p) * p.area + _boxed(q) * q.area) / u.area
                if u.interiors or u.area < p.area + q.area - 3 or (_boxed(u) < 0.72 and better < -0.03) \
                        or np.hypot(*np.diff(box, axis=0).T).max() > LONGEST * 1.1:
                    continue
                score = better - 0.08 * abs(tops[i] - tops[j]) - (p.area + q.area) / 9000
                if best is None or score > best[0]:
                    best = (score, i, j, u)
        if best is None:
            return pieces
        _, i, j, u = best
        a, b = pieces[i].area, pieces[j].area
        pieces[i], tops[i] = u, (tops[i] * a + tops[j] * b) / (a + b)
        del pieces[j], tops[j]


class Heights:
    """Heights over the ground around, one for each square meter of a scan (Scans.raster)."""

    def __init__(self, scan, buildings):
        self.x0, self.y0 = scan["x0"], scan["y0"]
        top, ground = scan["top"], scan["ground"]
        rows, cols = np.mgrid[0:top.shape[0], 0:top.shape[1]]
        self.x, self.y = cols + self.x0 + 0.5, rows + self.y0 + 0.5
        under = shapely.contains_xy(shapely.union_all(buildings).buffer(1), self.x, self.y)
        ground = self._filled(np.where(under, np.nan, ground))
        h = self._filled(top) - ndimage.gaussian_filter(ground, 6)
        self.h = ndimage.median_filter(h, 5)
        self.rough = h

    @staticmethod
    def _filled(a):
        bad = ~np.isfinite(a)
        if not bad.any() or bad.all():
            return a
        return a[tuple(ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True))]

    def inside(self, p):
        if p.is_empty:
            return np.zeros((0, 2)), np.zeros(0)
        b = p.bounds
        r = slice(max(int(b[1]) - self.y0 - 1, 0), max(int(b[3]) - self.y0 + 2, 0))
        c = slice(max(int(b[0]) - self.x0 - 1, 0), max(int(b[2]) - self.x0 + 2, 0))
        x, y = self.x[r, c].ravel(), self.y[r, c].ravel()
        m = shapely.contains_xy(p, x, y)
        return np.c_[x[m], y[m]], self.h[r, c].ravel()[m]

    def of(self, p):
        """Height of the roof of a piece, or None."""
        q = p.buffer(-1.5)
        h = self.inside(q if q.area > 15 else p)[1]
        h = h[np.isfinite(h)]
        return float(np.percentile(h, 55)) if len(h) > 10 else None

    def plant(self, p, top):
        """What stands on the roof (machine rooms): [[corners of a rectangle], height over the roof], or None."""
        xy, h = self.inside(p.buffer(-1.0))
        high = h > top + 2.0
        if high.sum() < 30:
            return None
        g = max(parts(shapely.union_all(shapely.box(*(xy[high] - 0.55).T, *(xy[high] + 0.55).T)).buffer(0.6).buffer(-0.6)),
                key=lambda q: q.area, default=None)
        if g is None or g.area < 30 or _boxed(g) < 0.55:
            return None
        rect = shapely.minimum_rotated_rectangle(g).buffer(-0.3, join_style="mitre")
        if rect.is_empty or not p.buffer(0.2).contains(rect):
            return None
        m = shapely.contains_xy(g, xy[:, 0], xy[:, 1])
        return [np.array(rect.exterior.coords)[:4], float(np.clip(np.percentile(h[m], 60) - top, 2.0, 9.0))]


def wings(p, heights=None):
    """Pieces of polygon p."""
    o = np.round(np.array(p.centroid.coords[0]))
    q = shapely.transform(p, lambda c: c - o)
    xy, h = heights.inside(p) if heights else (np.zeros((0, 2)), np.zeros(0))
    ok = np.isfinite(h)
    out = [shapely.transform(x, lambda c: c + o) for x in _absorb(_divide(q, xy[ok] - o, h[ok], directions(q)))]
    return _merge(out, [heights.of(x) for x in out]) if heights else out
