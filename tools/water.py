"""Puts the solved rivers and lakes (see rivers.py) into the ground of one area: digs beds,
raises banks, and hands the game water surfaces that follow the current.

Three kinds of water:
  * lakes, ponds, Great Lakes: one flat level each;
  * rivers mapped as areas, and lines at least CHANNEL meters wide: a surface whose height and
    current come from the nearest point of the river's line;
  * smaller streams: a strip of ground is levelled at the height of the water and the game lays
    the stream on it.
"""
from __future__ import annotations

import math
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq
import shapely
from affine import Affine
from rasterio.features import rasterize
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree
from shapely.geometry import box

import rivers

CHANNEL = 10.0        # lines this wide get a bed of their own
NARROW = {"ditch", "drain"}
SKIP = rivers.SKIP
GREAT, LAKE, POND = "g", "l", "p"


def raster_window(geoms, shape, tf, pad=2):
    """Rasterize geoms only inside their bounding window of a big grid.
    Returns (row_slice, col_slice, bool mask) or None if outside the grid."""
    if not geoms:
        return None
    minx, miny, maxx, maxy = shapely.total_bounds(geoms)
    inv = ~tf
    c0, r0 = inv * (minx, maxy)
    c1, r1 = inv * (maxx, miny)
    r0, c0 = max(int(math.floor(r0)) - pad, 0), max(int(math.floor(c0)) - pad, 0)
    r1, c1 = min(int(math.ceil(r1)) + pad, shape[0]), min(int(math.ceil(c1)) + pad, shape[1])
    if r1 <= r0 or c1 <= c0:
        return None
    sub_tf = tf * Affine.translation(c0, r0)
    m = rasterize(geoms, out_shape=(r1 - r0, c1 - c0), transform=sub_tf, fill=0, dtype="uint8").astype(bool)
    return slice(r0, r1), slice(c0, c1), m


def polygons(g, least=20.0):
    return [p for p in getattr(g, "geoms", [g]) if p.geom_type == "Polygon" and p.area > least]


class Rivers:
    """The solved lines near an area and the level of every lake."""

    def __init__(self, folder, bounds, bbox_ll, nhd, cache, log):
        x0, y0, x1, y1 = bounds
        if folder and (Path(folder) / "rivers.parquet").exists():
            t = pq.read_table(Path(folder) / "rivers.parquet",
                              filters=[("x0", "<", x1), ("x1", ">", x0), ("y0", "<", y1), ("y1", ">", y0)])
            w = pq.read_table(Path(folder) / "water.parquet")
        else:
            m = 0.12        # degrees around the area, so the edge effects stay outside it
            t, w = rivers.solve_bbox((bbox_ll[0] - m, bbox_ll[1] - m, bbox_ll[2] + m, bbox_ll[3] + m), nhd, cache, log)
        self.levels = dict(zip(w["id"].to_pylist(), zip(w["level"].to_pylist(), w["river"].to_pylist(),
                                                        w["great"].to_pylist())))
        self.lines = []
        d = {c: t[c].to_pylist() for c in ("class", "name", "v")}
        for k in range(t.num_rows):
            xy = np.asarray(t["xy"][k].values).reshape(-1, 2) / 100.0
            near = (xy[:, 0] > x0) & (xy[:, 0] < x1) & (xy[:, 1] > y0) & (xy[:, 1] < y1)
            if not near.any():
                continue
            z = np.asarray(t["z"][k].values) / 100.0
            ww = np.asarray(t["w"][k].values) / 10.0
            # Keep a point beyond the edge on either side.
            on = near.copy()
            on[1:] |= near[:-1]
            on[:-1] |= near[1:]
            for a, b in spans(on):
                if b - a >= 2:
                    self.lines.append(dict(xy=xy[a:b], z=z[a:b], w=ww[a:b], c=d["class"][k], n=d["name"][k],
                                           v=float(d["v"][k])))
        log(f"  {len(self.lines)} rivers and streams, {len(self.levels)} water levels")

    def crossable(self, classes):
        """[(LineString, width)] of the water a road needs a bridge over."""
        return [(shapely.LineString(ln["xy"]), float(np.median(ln["w"]))) for ln in self.lines if ln["c"] in classes]


def spans(on):
    """[a, b) runs of True."""
    e = np.flatnonzero(np.diff(np.concatenate([[0], on.astype(np.int8), [0]])))
    return list(zip(e[::2], e[1::2]))


def tangents(xy):
    t = np.zeros_like(xy)
    t[1:-1] = xy[2:] - xy[:-2]
    t[0], t[-1] = xy[1] - xy[0], xy[-1] - xy[-2]
    return t / np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-6)[:, None]


def dense(ln, step=3.0):
    """Points of a line every `step` meters: xy, z, w."""
    xy = ln["xy"]
    d = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(xy, axis=0).T))])
    s = np.linspace(0.0, d[-1], max(int(d[-1] / step) + 1, 2))
    return (np.column_stack([np.interp(s, d, xy[:, 0]), np.interp(s, d, xy[:, 1])]), np.interp(s, d, ln["z"]),
            np.interp(s, d, ln["w"]))


def shape_ground(reg, S, H, H0, water_table, riv: Rivers, road_mask, to_meters, sample, log):
    """Returns (H, bodies, streams). bodies are dicts: g (true outline), surf (drawn outline, reaching
    under the banks), level (None for a river), kind, area, and for a river near(xy) -> (z, current).
    streams are the lines the game lays on the ground: xy, w, v, c, n."""
    region = box(reg.X0 - 50, reg.Y0 - 50, reg.X1 + 50, reg.Y1 + 50)
    shape = H.shape
    wd = water_table.to_pydict()
    lakes, flows, brooks = [], [], []
    for g, sub, cls, i in zip(shapely.from_wkb(wd["geometry"]), wd["subtype"], wd["class"], wd["id"]):
        if g.geom_type not in ("Polygon", "MultiPolygon") or cls in SKIP:
            continue
        level, river, great = riv.levels.get(i, (None, False, False))
        full = shapely.make_valid(to_meters(g))
        g = full.intersection(region)
        if g.is_empty:
            continue
        if river:
            for p in polygons(g):
                # Too narrow for the grid of the ground: a stream along its line, that wide.
                (brooks if 2 * p.area / p.length < 8.0 else flows).append(p)
        else:
            if level is not None and math.isnan(level):
                level = None
            lakes.append((full.area, g, level, great))
    # The biggest first; what lies inside another one belongs to it.
    lakes.sort(key=lambda o: -o[0])
    kept, tree = [], None
    if lakes:
        geoms = np.array([g for _, g, _, _ in lakes], dtype=object)
        tree = shapely.STRtree(geoms)
        hits = [[] for _ in lakes]
        for a, b in zip(*tree.query(geoms, predicate="intersects")):
            if b < a:
                hits[a].append(b)
        out = [None] * len(lakes)
        for k, (area, g, level, great) in enumerate(lakes):
            if hits[k]:
                g = g.difference(shapely.unary_union([out[o] for o in hits[k] if out[o] is not None]))
            out[k] = g
            for p in polygons(g):
                kept.append(dict(g=p, level=level, area=area, kind=GREAT if great else LAKE if area > 20_000 else POND))
    for b in kept:
        if b["level"] is None:           # not in the solved data: read it off the shore
            z = sample(H0, *np.asarray(shapely.segmentize(b["g"].exterior, 4.0).coords)[:, :2].T)
            b["level"] = float(np.percentile(z, 5))
        b["surf"] = b["g"].buffer(10.0)

    if brooks:
        at = np.cumsum([0] + [len(ln["xy"]) for ln in riv.lines])
        pts = shapely.points(np.vstack([ln["xy"] for ln in riv.lines])) if riv.lines else np.zeros(0, object)
        own = np.zeros(len(pts))
        used = set()
        for b, k in zip(*shapely.STRtree(pts).query(brooks, predicate="intersects")):
            own[k] = 2 * brooks[b].area / brooks[b].length
            used.add(b)
        for ln, a, b in zip(riv.lines, at[:-1], at[1:]):
            ln["w"] = np.where(own[a:b] > 0, np.clip(own[a:b], 2.0, 8.0), ln["w"])
        flows += [p for k, p in enumerate(brooks) if k not in used and p.area > 60]
    # Wide lines become areas too, joined with the mapped ones.
    channel, small = [], []
    for ln in riv.lines:
        (channel if np.median(ln["w"]) >= CHANNEL and ln["c"] not in NARROW else small).append(ln)
    for ln in channel:
        for a in range(0, len(ln["xy"]) - 1, 4):
            q = slice(a, min(a + 5, len(ln["xy"])))
            flows.append(shapely.LineString(ln["xy"][q]).buffer(float(ln["w"][q].mean()) / 2, quad_segs=3))
    area = shapely.unary_union(flows) if flows else shapely.Polygon()
    if kept and flows:
        area = area.difference(shapely.unary_union([b["g"] for b in kept]))
    outlines = polygons(area.intersection(region))

    # Every point of a line, for heights and currents.
    pts, pz, pv = [np.zeros((0, 2))], [np.zeros(0)], [np.zeros((0, 2))]
    for ln in riv.lines:
        xy, z, _ = dense(ln, 6.0)
        pts.append(xy)
        pz.append(z)
        pv.append(tangents(xy) * ln["v"])
    pts, pz, pv = np.vstack(pts), np.concatenate(pz), np.vstack(pv)
    ptree = shapely.STRtree(shapely.points(pts)) if len(pts) else None

    def follower(xy, z, v):
        kd = cKDTree(xy)

        def near(q):
            q = np.atleast_2d(q)
            k = min(4, len(xy))
            d, i = kd.query(q, k=k)
            d, i = d.reshape(len(q), k), i.reshape(len(q), k)
            w = 1.0 / np.maximum(d, 0.5) ** 2
            w /= w.sum(axis=1, keepdims=True)
            return (z[i] * w).sum(axis=1), np.einsum("qkd,qk->qd", v[i], w)
        return near

    bodies = list(kept)
    lake_surf = shapely.STRtree([b["surf"] for b in kept]) if kept else None
    loose = 0
    for g in outlines:
        idx = ptree.query(g, predicate="intersects") if ptree is not None else []
        if len(idx) == 0 and ptree is not None:
            idx = ptree.query(g, predicate="dwithin", distance=40.0)
        if len(idx) == 0:                # a stretch of river no line runs through: still water
            z = sample(H0, *np.asarray(shapely.segmentize(g.exterior, 4.0).coords)[:, :2].T)
            bodies.append(dict(g=g, surf=g.buffer(S), level=float(np.percentile(z, 5)), area=g.area, kind=POND))
            loose += 1
            continue
        surf = g.buffer(S)
        if lake_surf is not None:
            cut = lake_surf.query(surf, predicate="intersects")
            if len(cut):
                surf = surf.difference(shapely.unary_union([kept[k]["surf"] for k in cut]))
        bodies.append(dict(g=g, surf=surf, level=None, area=g.area, kind="r", near=follower(pts[idx], pz[idx], pv[idx])))

    # ---- the ground
    tf = reg.h_tf
    wet = np.zeros(shape, bool)
    if bodies:
        wet = rasterize([b["g"] for b in bodies], out_shape=shape, transform=tf, fill=0, dtype="uint8").astype(bool)
    solid = road_mask | wet                          # not to be raised

    def posts(rs, cs, m):
        r, c = np.nonzero(m)
        r, c = r + rs.start, c + cs.start
        return r, c, np.column_stack([reg.X0 + c * S, reg.Y1 - r * S])

    # Small streams: level a strip as high as the water, then blend into the slopes.
    streams = []
    if small:
        tree = shapely.STRtree([b["g"] for b in bodies]) if bodies else None
        sp, sz, sw = [], [], []
        for ln in small:
            xy, z, w = dense(ln)
            out = np.ones(len(xy), bool)
            if tree is not None:
                out[np.unique(tree.query(shapely.points(xy), predicate="within")[0])] = False
            if out.any():
                sp.append(xy[out])
                sz.append(z[out])
                sw.append(w[out])
            ln["dense"], ln["dry"] = (xy, z, w), out
        if sp:
            sp, sz, sw = np.vstack(sp), np.concatenate(sz), np.concatenate(sw)
            kd, blend = cKDTree(sp), 9.0
            rr, cc = np.mgrid[0:shape[0], 0:shape[1]]
            q = np.column_stack([reg.X0 + cc.ravel() * S, reg.Y1 - rr.ravel() * S])
            free = np.flatnonzero(~solid.ravel())
            d, i = kd.query(q[free], distance_upper_bound=6.0 + sw.max() / 2 + blend, workers=-1)
            ok = np.isfinite(d)
            free, d, i = free[ok], d[ok], i[ok]
            inner = 5.7 + sw[i] / 2
            t = np.clip((d - inner) / blend, 0, 1)
            t = t * t * (3 - 2 * t)
            flat = H.ravel()
            # Further out the ground is only lowered, never raised.
            to = sz[i] * (1 - t) + flat[free] * t
            flat[free] = np.where(t > 0, np.minimum(to, flat[free]), to)
            H = flat.reshape(shape)

    # Banks: just outside any water the ground stays above it.
    for b in bodies:
        w = raster_window([b["g"].buffer(20.0 if b["level"] is not None else 14.0)], shape, tf)
        if w is None:
            continue
        rs, cs, m = w
        m &= ~wet[rs, cs]
        if b["level"] is not None:
            sub = H[rs, cs]
            sub[m] = np.maximum(sub[m], b["level"] + 0.15)
        else:
            r, c, q = posts(rs, cs, m)
            if len(q):
                H[r, c] = np.maximum(H[r, c], b["near"](q)[0] + 0.2)
    # Beds, deeper away from the shore.
    if wet.any():
        deep = distance_transform_edt(wet) * S
        top = np.full(shape, np.nan, np.float32)
        for b in bodies:
            w = raster_window([b["g"]], shape, tf)
            if w is None or not w[2].any():
                continue
            r, c, q = posts(*w)
            river = b["level"] is None
            level = b["near"](q)[0] if river else b["level"]
            most = 3.0 if river else {GREAT: 6.0, LAKE: 4.0, POND: 2.0}[b["kind"]]
            depth = np.clip(0.55 + (deep[r, c] - S) * (0.06 if river else 0.12), 0.55, most)
            H[r, c] = np.minimum(H[r, c], level - depth)
            top[r, c] = level
        shoreline(H, wet, top, bodies, reg, S)

    # What the game draws of the small streams: where the ground is not above them (a culvert).
    for ln in small:
        xy, z, w = ln.pop("dense")
        dry = ln.pop("dry")
        show = dry & (sample(H, xy[:, 0], xy[:, 1]) < z + 0.45)
        show[:-1] |= show[1:] & dry[:-1]
        on = show.copy()                          # one step into the lake or river it joins
        show[1:] |= on[:-1] & ~dry[1:]
        show[:-1] |= on[1:] & ~dry[:-1]
        for a, e in spans(show):
            if e - a >= 3:
                streams.append(dict(xy=xy[a:e], z=z[a:e], w=w[a:e], c=ln["c"], n=ln["n"], v=ln["v"]))
    n_r = sum(b["level"] is None for b in bodies)
    log(f"  {len(bodies)} water areas ({n_r} rivers, {loose} without a line), {len(streams)} small streams")
    return H, bodies, streams


def shoreline(H, wet, top, bodies, reg, S):
    """The ground is a coarse grid, and the water's edge is where it dips under the water. Set the
    depth of the posts next to the shore so that this happens where the mapped outline runs, not
    somewhere between two posts: that gave rivers saw-tooth banks."""
    from scipy.ndimage import binary_dilation
    grid = np.array([[0, 1, 1], [1, 1, 1], [1, 1, 0]], bool)              # edges of the terrain's triangles
    r, c = np.nonzero(wet & binary_dilation(~wet, grid) & np.isfinite(top))
    if not len(r):
        return
    edge = shapely.get_coordinates(shapely.segmentize([b["g"].boundary for b in bodies], 1.5))
    tree = cKDTree(edge)

    def off(rr, cc):
        return tree.query(np.column_stack([reg.X0 + cc * S, reg.Y1 - rr * S]), workers=-1)[0]
    mine = np.maximum(off(r, c), 0.2)
    total, count = np.zeros(len(r)), np.zeros(len(r))
    for dr, dc in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, -1), (-1, 1)):
        rr, cc = r + dr, c + dc
        ok = (rr >= 0) & (rr < H.shape[0]) & (cc >= 0) & (cc < H.shape[1])
        ok[ok] = ~wet[rr[ok], cc[ok]]
        k = np.flatnonzero(ok)
        if not len(k):
            continue
        rise = np.clip(H[rr[k], cc[k]] - top[r[k], c[k]], 0.1, 6.0)
        total[k] += np.clip(rise * mine[k] / np.maximum(off(rr[k], cc[k]), 0.4), 0.1, 3.5)
        count[k] += 1
    k = count > 0
    H[r[k], c[k]] = top[r[k], c[k]] - total[k] / count[k]


def triangles(poly):
    """Indexed triangles of a polygon: (points, index list)."""
    tri = shapely.constrained_delaunay_triangles(poly).geoms
    c = np.vstack([np.asarray(t.exterior.coords)[:3, :2] for t in tri]) if len(tri) else np.zeros((0, 2))
    key = np.round(c * 100).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    return c[first], inv.ravel()


def tile_water(bodies, tiles, TILE, log):
    """Water surfaces cut into the tiles: {"z", "t": [u,v ...], "k"} for flat water and
    {"k": "r", "v": [u, v, z, east, south (current, m/s) ...], "i": [triangles]} for rivers."""
    surfs = [b["surf"] for b in bodies]
    if not surfs:
        return
    keys = list(tiles)
    boxes = np.array([box(i * TILE, j * TILE, (i + 1) * TILE, (j + 1) * TILE) for i, j in keys], dtype=object)
    si, ti = shapely.STRtree(boxes).query(np.array(surfs, dtype=object), predicate="intersects")
    for s, k in zip(si, ti):
        b, key = bodies[s], keys[k]
        X0t, Y1t = key[0] * TILE, (key[1] + 1) * TILE
        verts, index, flat = [], [], []
        for poly in polygons(surfs[s].intersection(boxes[k]), 1.0):
            river = b["level"] is None
            p, idx = triangles(shapely.segmentize(poly, 10.0) if river else poly)
            if not len(p):
                continue
            u, v = p[:, 0] - X0t, Y1t - p[:, 1]
            if river:
                z, cur = b["near"](p)
                base = len(verts) // 5
                verts += [x for row in zip(np.round(u, 2).tolist(), np.round(v, 2).tolist(), np.round(z, 2).tolist(),
                                           np.round(cur[:, 0], 2).tolist(), np.round(-cur[:, 1], 2).tolist()) for x in row]
                index += (idx + base).tolist()
            else:
                flat += np.round(np.column_stack([u, v])[idx].ravel(), 2).tolist()
        if index:
            tiles[key]["water"].append({"k": "r", "v": verts, "i": index})
        if flat:
            tiles[key]["water"].append({"k": b["kind"], "z": round(b["level"], 2), "t": flat})
