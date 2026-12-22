"""Bridges: where they are, how high their decks sit, and what holds them up.

A road is split into ground parts and bridge parts. A bridge part is any stretch that
  * Overture marks `is_bridge` (usually only part of a segment), or
  * crosses mapped water (lake, river area, or a river / stream / canal line), marked or not.
Tunnels are cut out. Deck heights are solved over each connected set of bridge parts from the
heights where they meet the ground, so a bridge made of several segments doesn't sag at the
joints; the approach roads are then ramped to meet the deck.
"""
from __future__ import annotations

import math
from collections import defaultdict

import numpy as np
import rasterio
import shapely
from scipy.ndimage import uniform_filter1d
from scipy.sparse import csr_matrix
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree
from shapely.ops import substring

import sources

STEP = 4.0            # meters between points along a line
GRADE = 0.045         # steepest approach ramp
FOOT = {"footway", "sidewalk", "crosswalk", "path", "cycleway", "steps", "bridleway", "pedestrian"}
TRAIL = {"footway", "path", "track", "bridleway", "steps", "cycleway"}
MAJOR = {"motorway", "trunk", "primary"}
STREAMS = {"stream", "river", "canal"}   # ditches and drains run through culverts
MAX_TRAIL_ON_WATER = 80.0                # longer unmarked trails on water are ice / boat routes

# Michigan's big crossings. Lengths in meters; `top` is the tower height above the water.
LANDMARKS = [
    dict(name="Mackinac Bridge", kind="suspension", center=(-84.7278, 45.8174), main=1158.0, side=549.0,
         top=168.0, half=10.5, lane_w=8.0, camber=36.0),
    dict(name="Ambassador Bridge", kind="suspension", center=(-83.0740, 42.3119), main=564.0, side=290.0,
         top=118.0, half=9.5, lane_w=None, camber=26.0, water=174.9),
    dict(name="Gordie Howe", kind="stay", center=None, main=853.0, side=320.0,
         top=220.0, half=17.0, lane_w=None, camber=26.0, water=174.9),
    dict(name="Blue Water Bridge", kind="arch", center=None, main=265.0, side=0.0,
         top=62.0, half=9.0, lane_w=None, camber=22.0),
    dict(name="Houghton-Hancock Lift Bridge", kind="lift", center=(-88.5742, 47.1239), main=80.0, side=0.0,
         top=56.0, half=9.5, lane_w=8.0, camber=8.0, water=183.4),
]


class DemPoints:
    """Heights straight from the source DEM, for bridge ends outside the area being built, so
    neighbouring packs agree on the height of a bridge that crosses between them."""

    def __init__(self, to_ll):
        self.to_ll, self.open = to_ll, {}

    def sample(self, xy, default):
        lon, lat = self.to_ll.transform(xy[:, 0], xy[:, 1])
        out = np.full(len(xy), np.nan)
        for q in range(len(xy)):
            for url in sources.dem_urls(lon[q], lat[q], lon[q], lat[q]):
                if url not in self.open:
                    try:
                        self.open[url] = rasterio.open(url)
                    except rasterio.errors.RasterioIOError:
                        self.open[url] = None
                src = self.open[url]
                if src is not None:
                    v = float(next(src.sample([(lon[q], lat[q])]))[0])
                    if v != src.nodata and -50 < v < 700:
                        out[q] = v
        out[np.isnan(out)] = default if np.isnan(out).all() else np.nanmin(out)
        return out


def flag_ranges(flags, name):
    out = []
    for f in flags or []:
        if name in (f.get("values") or []):
            b = f.get("between")
            out.append((0.0, 1.0) if not b else (float(b[0]), float(b[1])))
    return out


def merge(iv, gap):
    out = []
    for a, b in sorted(iv):
        if out and a - out[-1][1] <= gap:
            out[-1][1] = max(out[-1][1], b)
        else:
            out.append([a, b])
    return out


def water_shapes(water_table, to_meters, box, skip):
    """(polygons, [(line, width class)]) of the mapped water, in meters."""
    wd = water_table.to_pydict()
    polys, streams = [], []
    for g, cls in zip(shapely.from_wkb(wd["geometry"]), wd["class"]):
        if cls in skip:
            continue
        if g.geom_type in ("Polygon", "MultiPolygon"):
            g = shapely.make_valid(to_meters(g)).intersection(box)
            polys += [p for p in getattr(g, "geoms", [g]) if p.geom_type == "Polygon" and p.area > 20]
        elif cls in STREAMS and g.geom_type in ("LineString", "MultiLineString"):
            g = to_meters(g)
            streams += [(p, cls) for p in getattr(g, "geoms", [g])]
    return polys, streams


def split_segments(segs, polys, streams, stream_width):
    """segs: dicts with g (LineString, meters), bridge / tunnel fraction ranges, c, w ...
    Returns (parts, stream crossings). Each part is a segment dict plus "br"."""
    geoms = np.array([s["g"] for s in segs], dtype=object)
    spans = [[] for _ in segs]        # [start, end, flagged, over water]
    for k, s in enumerate(segs):
        L = s["g"].length
        spans[k] = [[a * L, b * L] for a, b in s["bridge"]]
        s["wet"] = []
        s["drop"] = [[a * L, b * L] for a, b in s["tunnel"]]
    if polys:
        tree = shapely.STRtree(polys)
        li, pi = tree.query(geoms, predicate="intersects")
        cut = shapely.intersection(geoms[li], np.array(polys, dtype=object)[pi])
        for k, c in zip(li, cut):
            s = segs[k]
            for piece in getattr(c, "geoms", [c]):
                if piece.geom_type != "LineString" or piece.length < 2.0:
                    continue
                a, b = sorted((s["g"].project(shapely.Point(piece.coords[0])),
                               s["g"].project(shapely.Point(piece.coords[-1]))))
                s["wet"].append([a, b])
                marked = any(x[0] < b and x[1] > a for x in s["bridge_m"])
                if not marked and b - a > MAX_TRAIL_ON_WATER and s["c"] in TRAIL:
                    s["drop"].append([a, b])
                else:
                    spans[k].append([a - 6.0, b + 6.0])
    crossings = []
    if streams:
        sg = np.array([p for p, _ in streams], dtype=object)
        tree = shapely.STRtree(sg)
        li, si = tree.query(geoms, predicate="crosses")
        pts = shapely.intersection(geoms[li], sg[si])
        for k, n, p in zip(li, si, pts):
            s, (stream, cls) = segs[k], streams[n]
            for q in getattr(p, "geoms", [p]):
                if q.geom_type != "Point":
                    continue
                d, e = s["g"].project(q), stream.project(q)
                if any(a - 1 <= d <= b + 1 for a, b in s["drop"]):
                    continue
                r0, r1 = (np.array(s["g"].interpolate(v).coords[0]) for v in (max(d - 3, 0), d + 3))
                t0, t1 = (np.array(stream.interpolate(v).coords[0]) for v in (max(e - 3, 0), e + 3))
                u, v = r1 - r0, t1 - t0
                cross = abs(u[0] * v[1] - u[1] * v[0]) / max(np.hypot(*u) * np.hypot(*v), 1e-6)
                half = (stream_width.get(cls, 3.5) / 2 + 6.0) / max(cross, 0.5)
                spans[k].append([d - half, d + half])
                s["wet"].append([d - 2.0, d + 2.0])
                crossings.append((stream, e, stream_width.get(cls, 3.5), s["w"]))
    parts = []
    for k, s in enumerate(segs):
        L = s["g"].length
        drop = merge([[max(a, 0), min(b, L)] for a, b in s["drop"]], 1.0)
        on = [[max(a, 0.0), min(b, L)] for a, b in merge(spans[k], 6.0) if min(b, L) - max(a, 0) > 0.5]
        for iv in on:                       # no useless 2 m stubs of road at a segment's end
            if iv[0] < 3.0:
                iv[0] = 0.0
            if L - iv[1] < 3.0:
                iv[1] = L
        cuts = sorted({0.0, L, *[v for iv in on for v in iv], *[v for iv in drop for v in iv]})
        for a, b in zip(cuts[:-1], cuts[1:]):
            m = (a + b) / 2
            if b - a < 0.05 or any(x <= m <= y for x, y in drop):
                continue
            br = any(x <= m <= y for x, y in on)
            g = s["g"] if (a == 0.0 and b == L) else substring(s["g"], a, b)
            parts.append(dict(g=g, c=s["c"], w=s["w"], n=s["n"], sc=s["sc"], br=br,
                              wet=br and any(x < b and y > a for x, y in s["wet"]),
                              flagged=br and any(x < b and y > a for x, y in s["bridge_m"])))
    return parts, crossings


def node_key(p):
    return (round(float(p[0]) * 5), round(float(p[1]) * 5))


def solve_decks(reg, H, lines, polys, dem):
    """Set z on every bridge line and ramp the roads that meet them."""
    touch = defaultdict(list)                    # node -> [(line, end 0 / -1)]
    for k, ln in enumerate(lines):
        if ln["c"].startswith("water_"):
            continue
        for end in (0, -1):
            touch[node_key(ln["xy"][end])].append((k, end))
    ptree = shapely.STRtree(polys) if polys else None
    seen, bridges = set(), [k for k, ln in enumerate(lines) if ln["br"]]
    ground_z = {}
    for start in bridges:
        if start in seen:
            continue
        comp, stack = [], [start]
        seen.add(start)
        while stack:
            k = stack.pop()
            comp.append(k)
            for end in (0, -1):
                for o, _ in touch[node_key(lines[k]["xy"][end])]:
                    if lines[o]["br"] and o not in seen:
                        seen.add(o)
                        stack.append(o)
        _solve_component(reg, H, lines, comp, touch, ptree, dem, ground_z)
    _snap_walkways(lines, touch, ground_z)
    _ramp_roads(lines, touch, ground_z)


def _snap_walkways(lines, touch, ground_z):
    """Sidewalks mapped beside a road bridge run level with its deck."""
    cars = [ln for ln in lines if ln["br"] and ln["c"] not in FOOT and ln["c"] != "rail"]
    if not cars:
        return
    pts = np.vstack([ln["xy"] for ln in cars])
    z = np.concatenate([ln["z"] for ln in cars])
    hw = np.concatenate([np.full(len(ln["z"]), ln["w"] / 2) for ln in cars])
    tree = cKDTree(pts)
    for ln in lines:
        if not ln["br"] or ln["c"] not in FOOT or ln["d"][-1] < 8.0:
            continue
        dist, idx = tree.query(ln["xy"])
        beside = dist < hw[idx] + 10.0
        if beside.mean() < 0.7 or np.median(np.abs(z[idx] - ln["z"])[beside]) > 4.0:
            continue
        ln["z"], ln["snap"] = smooth(z[idx]), True
        for e in (0, -1):
            key = node_key(ln["xy"][e])
            if any(not lines[o]["br"] or lines[o]["c"] in FOOT for o, _ in touch[key]):
                ground_z[key] = float(ln["z"][e])


def _abutment(lines, touch, k, end, foot):
    """Road height where a bridge starts. The 10 m elevation grid already dips towards the river
    (or the cutting) there, so carry on the line of the road from 18 m back, if that is higher."""
    near, far = 18.0, 45.0
    s, z, at, seen = [0.0], [float(lines[k]["z"][end])], 0.0, set()
    while at < far and k is not None:
        seen.add(k)
        ln = lines[k]
        xy, zz = (ln["xy"], ln["z"]) if end == 0 else (ln["xy"][::-1], ln["z"][::-1])
        d = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(xy, axis=0).T))])
        s += list(at + d[1:])
        z += list(zz[1:])
        at += float(d[-1])
        # Straight on into the next piece of the same road.
        way = xy[-1] - xy[max(len(xy) - 3, 0)]
        k, best = None, 0.6
        for o, e in touch[node_key(xy[-1])]:
            nxt = lines[o]
            if o in seen or nxt["br"] or (nxt["c"] in FOOT) != foot:
                continue
            go = nxt["xy"][min(2, len(nxt["xy"]) - 1)] - nxt["xy"][0] if e == 0 else \
                nxt["xy"][max(len(nxt["xy"]) - 3, 0)] - nxt["xy"][-1]
            cos = float(np.dot(way, go) / max(np.hypot(*way) * np.hypot(*go), 1e-6))
            if cos > best:
                k, end, best = o, e, cos
    if at < near + 8.0:
        return z[0]
    z0, za, zb = np.interp([0.0, near, min(far, at)], s, z)
    slope = (zb - za) / (min(far, at) - near)
    return float(max(z0, min(za - slope * near, za, z0 + 5.0)))


def _solve_component(reg, H, lines, comp, touch, ptree, dem, ground_z):
    nodes, edges = {}, []
    outside = False
    for k in comp:
        ln = lines[k]
        xy = ln["xy"]
        d = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(xy, axis=0).T))])
        ln["d"] = d
        a, b = (nodes.setdefault(node_key(xy[e]), len(nodes)) for e in (0, -1))
        edges.append((a, b, max(float(d[-1]), 0.1)))
        outside |= bool((xy[:, 0] < reg.X0).any() or (xy[:, 0] > reg.X1).any()
                        or (xy[:, 1] < reg.Y0).any() or (xy[:, 1] > reg.Y1).any())
    keys = list(nodes)
    pos = {node_key(lines[k]["xy"][e]): lines[k]["xy"][e] for k in comp for e in (0, -1)}

    def low_under(k):
        xy = lines[k]["xy"]
        if outside:
            return float(dem.sample(xy[:: max(1, len(xy) // 12)], 176.4).min())
        return float(reg.sample(H, xy[:, 0], xy[:, 1]).min())

    fixed = {}
    for key, n in nodes.items():
        road = [(o, e) for o, e in touch[key] if not lines[o]["br"]]
        dead_end = len(touch[key]) == 1
        if not road and not dead_end:
            continue
        p = pos[key]
        if dead_end and ptree is not None and len(ptree.query(shapely.Point(p), predicate="intersects")):
            continue                              # the end of a pier, out over the water
        if outside:
            fixed[n] = float(dem.sample(p[None, :], 176.4)[0])
        elif road:
            fixed[n] = float(np.mean([_abutment(lines, touch, o, e, lines[o]["c"] in FOOT) for o, e in road]))
        else:
            fixed[n] = float(reg.sample(H, p[:1], p[1:])[0])
    wet = any(lines[k]["wet"] for k in comp)
    lows = {k: low_under(k) for k in comp if lines[k]["wet"]}
    if not fixed:
        z = max(float(reg.sample(H, lines[k]["xy"][:, 0], lines[k]["xy"][:, 1]).max()) for k in comp)
        fixed[0] = z
    # Keep the ends of a water crossing clear of the water.
    for k, (a, b, _L) in zip(comp, edges):
        if k in lows:
            clear = 0.8 if lines[k]["c"] in FOOT else 1.6
            for n in (a, b):
                if n in fixed:
                    fixed[n] = min(max(fixed[n], lows[k] + clear), fixed[n] + 2.5)
    # Heights of the joints in between: as if the deck were a stretched string.
    m = len(nodes)
    z = np.zeros(m)
    free = [n for n in range(m) if n not in fixed]
    for n, v in fixed.items():
        z[n] = v
    if free:
        at = {n: q for q, n in enumerate(free)}
        r, c, v, rhs = [], [], [], np.zeros(len(free))
        diag = np.full(len(free), 1e-9)
        for a, b, L in edges:
            for p, q in ((a, b), (b, a)):
                if p in at and p != q:
                    diag[at[p]] += 1 / L
                    if q in at:
                        r.append(at[p]); c.append(at[q]); v.append(-1 / L)
                    else:
                        rhs[at[p]] += z[q] / L
        r += range(len(free)); c += range(len(free)); v += list(diag)
        z[free] = np.atleast_1d(spsolve(csr_matrix((v, (r, c)), shape=(len(free),) * 2), rhs))
    # Long crossings rise towards the middle, so boats fit under.
    dist = np.full(m, np.inf)
    dist[list(fixed)] = 0.0
    for _ in range(m):
        old = dist.copy()
        for a, b, L in edges:
            dist[a], dist[b] = min(dist[a], dist[b] + L), min(dist[b], dist[a] + L)
        if np.array_equal(old, dist):
            break
    span = sum(L for k, (_a, _b, L) in zip(comp, edges) if lines[k]["flagged"] and lines[k]["c"] in MAJOR)
    camber = min(0.012 * span, 10.0) if wet and span > 150 and len(fixed) > 1 else 0.0
    marks = [lines[k]["lm"]["camber"] for k in comp if lines[k].get("lm")]
    camber = max([camber] + marks)
    for k, (a, b, L) in zip(comp, edges):
        d = lines[k]["d"]
        zz = z[a] + (z[b] - z[a]) * d / L
        if camber > 0:
            s = np.minimum(dist[a] + d, dist[b] + L - d)
            zz = zz + camber * (1 - np.exp(-GRADE * s / camber))
        lines[k]["z"] = zz
    for key, n in nodes.items():
        if n in fixed:
            ground_z[key] = z[n]


def _ramp_roads(lines, touch, ground_z):
    """Bend the ground roads that meet a bridge up (or down) to its deck."""
    queue = list(ground_z.items())
    done = dict(ground_z)
    while queue:
        key, target = queue.pop()
        for k, end in touch[key]:
            ln = lines[k]
            if len(ln["z"]) < 2 or (ln["br"] and (ln["c"] not in FOOT or ln.get("snap"))):
                continue
            xy = ln["xy"] if end == 0 else ln["xy"][::-1]
            zz = ln["z"] if end == 0 else ln["z"][::-1]
            delta = target - zz[0]
            if abs(delta) < 0.02:
                continue
            d = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(xy, axis=0).T))])
            reach = max(20.0, abs(delta) / GRADE)
            other = node_key(xy[-1])
            f = np.clip(1 - d / reach, 0, 1)
            if other in done and d[-1] < reach:   # the far end is pinned too
                f = np.clip(1 - d / max(d[-1], 0.1), 0, 1)
            zz = zz + delta * f
            ln["z"] = zz if end == 0 else zz[::-1]
            if f[-1] > 0.02 and other not in done:
                done[other] = float(zz[-1])
                queue.append((other, done[other]))


def clear_under(reg, H, raw, lines, crossings, S):
    """Lower the terrain where it would poke through a deck, and dig the stream beds."""
    rr, cc = np.mgrid[0:reg.ny + 1, 0:reg.nx + 1]
    posts = np.column_stack([reg.X0 + cc.ravel() * S, reg.Y1 - rr.ravel() * S])
    flat = H.ravel().copy()
    decks = [ln for ln in lines if ln["br"]]
    if decks:
        pts = np.vstack([ln["xy"] for ln in decks])
        zs = np.concatenate([ln["z"] for ln in decks])
        hw = np.concatenate([np.full(len(ln["z"]), ln["w"] / 2) for ln in decks])
        # The terrain under a post reaches one grid cell around it, so look that far.
        dist, idx = cKDTree(pts).query(posts, k=1, distance_upper_bound=hw.max() + S)
        ok = np.isfinite(dist)
        ok[ok] = dist[ok] < hw[idx[ok]] + S * 0.8
        flat[ok] = np.minimum(flat[ok], zs[idx[ok]] - 0.25)
    if crossings:
        tree = cKDTree(posts)
        for stream, e, w, road_w in crossings:
            near = [stream.interpolate(v).coords[0] for v in np.linspace(max(e - 30, 0), min(e + 30, stream.length), 9)]
            near = np.asarray(near)[:, :2]
            level = float(reg.sample(raw, near[:, 0], near[:, 1]).min())
            half = road_w / 2 + 16.0
            run = [stream.interpolate(v).coords[0][:2]
                   for v in np.arange(max(e - half, 0), min(e + half, stream.length) + 0.1, 3.0)]
            hit = sorted({q for h in tree.query_ball_point(run, max(w / 2 + 2.5, S * 0.72)) for q in h})
            flat[hit] = np.minimum(flat[hit], level - 0.15)
    return flat.reshape(H.shape)


def dress(reg, H, lines):
    """Railings (per side, open where another deck joins) and pier positions."""
    decks = [ln for ln in lines if ln["br"]]
    if not decks:
        return
    pts = np.vstack([ln["xy"] for ln in decks])
    pz = np.concatenate([ln["z"] for ln in decks])
    pw = np.concatenate([np.full(len(ln["z"]), ln["w"] / 2) for ln in decks])
    pid = np.concatenate([np.full(len(ln["z"]), k) for k, ln in enumerate(decks)])
    tree = cKDTree(pts)
    roads = [ln for ln in lines if not ln["br"] and not ln["c"].startswith("water_") and ln["w"] >= 3.0]
    rtree = cKDTree(np.vstack([ln["xy"] for ln in roads])) if roads else None
    rw = np.concatenate([np.full(len(ln["z"]), ln["w"] / 2) for ln in roads]) if roads else None
    ends = defaultdict(list)
    for k, ln in enumerate(decks):
        for e in (0, -1):
            ends[node_key(ln["xy"][e])].append(k)
    for k, ln in enumerate(decks):
        xy, z = ln["xy"], ln["z"]
        t = np.gradient(xy, axis=0) if len(xy) > 2 else np.repeat(xy[-1:] - xy[:1], len(xy), axis=0)
        t /= np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-6)[:, None]
        ln["t"] = t
        nrm = np.column_stack([-t[:, 1], t[:, 0]])      # left of travel (y north)
        # A deck that simply carries on from this one doesn't open the railing.
        go_on = {o for e in (0, -1) if len(ends[node_key(xy[e])]) == 2 for o in ends[node_key(xy[e])]}
        for side, name in ((1.0, "rl"), (-1.0, "rr")):
            edge = xy + nrm * (side * (ln["w"] / 2 + (1.9 if ln.get("sw") else 0.3)))
            rail = np.ones(len(xy), bool)
            for q, near in enumerate(tree.query_ball_point(edge, pw.max() + 0.5)):
                for o in near:
                    if (pid[o] != k and pid[o] not in go_on and abs(pz[o] - z[q]) < 2.5
                            and np.hypot(*(pts[o] - edge[q])) < pw[o] + 0.5):
                        rail[q] = False
                        break
            ln[name] = rail
        ln["pier"] = np.zeros(len(xy), bool)
        L = ln["d"][-1]
        if L < 24.0:
            continue
        gap = 30.0 if ln["w"] >= 6 else 16.0
        n = max(2, round(L / gap))
        under = z - reg.sample(H, xy[:, 0], xy[:, 1])
        for q in range(1, n):
            i = int(np.argmin(np.abs(ln["d"] - L * q / n)))
            if under[i] < 2.2 or ("hung" in ln and ln["hung"][i]):
                continue
            if rtree is not None:
                dist, o = rtree.query(xy[i])
                if dist < rw[o] + 1.5:
                    continue
            ln["pier"][i] = True


def tag_landmarks(lines):
    for lm in LANDMARKS:
        hits = [ln for ln in lines if ln["br"] and ln["n"] and lm["name"] in ln["n"]]
        if not hits:
            continue
        # The other carriageway often has no name: any big road bridge right beside it.
        tree = cKDTree(np.vstack([ln["xy"] for ln in hits]))
        for ln in lines:
            if ln["br"] and ln["c"] in MAJOR and (ln in hits or (
                    np.hypot(*(ln["xy"][-1] - ln["xy"][0])) > 200
                    and np.median(tree.query(ln["xy"])[0]) < 30.0)):
                ln["lm"] = lm
                if lm["lane_w"]:
                    ln["w"] = lm["lane_w"]


def locate_landmarks(lines, polys, to_m):
    """[(landmark, its lines, points, deck heights, centre, axis)] of the big bridges."""
    out = []
    for lm in LANDMARKS:
        mine = [ln for ln in lines if ln.get("lm") is lm]
        if not mine:
            continue
        # One structure per carriageway for arches (twin bridges), one for all otherwise.
        groups = [mine]
        if lm["kind"] == "arch":
            groups = [[ln] for ln in mine if ln["d"][-1] > lm["main"]]
        for grp in groups:
            pts = np.vstack([ln["xy"] for ln in grp])
            pz = np.concatenate([ln["z"] for ln in grp])
            if lm["center"]:
                c = np.array(to_m.transform(*lm["center"]))
            else:
                p = [x for x in polys if x.area > 50_000]
                wetp = pts[shapely.intersects_xy(shapely.unary_union(p), pts[:, 0], pts[:, 1])] if p else pts
                if len(wetp) < 10:
                    continue
                c = wetp.mean(axis=0)
            near = np.hypot(*(pts - c).T) < lm["main"] / 2 + lm["side"]
            if near.sum() < 10:
                continue
            mid = pts[near].mean(axis=0)
            axis = np.linalg.svd(pts[near] - mid, full_matrices=False)[2][0]
            out.append((lm, grp, pts, pz, mid + axis * np.dot(c - mid, axis), axis))
            for ln in grp:   # the cables or the arch carry this stretch: no piers
                free = lm["main"] / 2 + (lm["side"] if lm["kind"] != "arch" else 0) - 5.0
                ln["hung"] = np.hypot(*(ln["xy"] - out[-1][4]).T) < free
    return out


def landmark_zone(found, polys):
    """Where mapped buildings are really bridge towers: around the towers, and under the deck
    over water. None if there is no landmark bridge here."""
    zones = []
    for lm, grp, _pts, _pz, c, axis in found:
        deck = shapely.unary_union([shapely.LineString(ln["xy"]).buffer(25.0) for ln in grp])
        zones += [p.intersection(deck) for p in polys if p.intersects(deck)]
        if lm["kind"] != "arch":
            zones += [shapely.Point(c + axis * s * lm["main"] / 2).buffer(35.0) for s in (-1, 1)]
    return shapely.unary_union(zones) if zones else None


def landmark_parts(found):
    """Towers, main cables and arches of the big bridges, in world meters.
    [{"k": "tower", x, y, dx, dy, hw, z0, z1}, {"k": "cable", "p": [[x, y, z]...], "h": deck z or None}]"""
    out = []
    for lm, _grp, pts, pz, c, axis in found:
        tree = cKDTree(pts)
        deck = lambda s: float(pz[tree.query(c + axis * s)[1]])   # noqa: E731
        water = lm.get("water", 176.4)
        side = np.array([-axis[1], axis[0]])
        half, top = lm["main"] / 2, water + lm["top"]
        at = lambda s, off: c + axis * s + side * off             # noqa: E731
        if lm["kind"] != "arch":
            for s in (-half, half):
                p = at(s, 0)
                out.append(dict(k="tower", x=p[0], y=p[1], dx=axis[0], dy=axis[1], hw=lm["half"],
                                z0=deck(s), z1=top))
        if lm["kind"] == "lift":
            continue
        for off in (-lm["half"], lm["half"]):
            if lm["kind"] == "stay":
                for s0 in (-half, half):
                    for f in np.linspace(0.12, 1.0, 12):
                        for sgn, far in ((-np.sign(s0), half * 0.96), (np.sign(s0), lm["side"])):
                            a, b = at(s0, off * 0.35), at(s0 + sgn * far * f, off)
                            zt = top - 60 * (1 - f)
                            out.append(dict(k="cable", h=None, r=0.14, p=[
                                [a[0], a[1], zt], [b[0], b[1], deck(s0 + sgn * far * f)]]))
                continue
            n = 48 if lm["kind"] == "suspension" else 20
            runs = [[(s, None) for s in np.linspace(-half, half, n + 1)]]
            if lm["side"]:
                runs += [[(s, "side") for s in np.linspace(-half - lm["side"], -half, n // 2 + 1)],
                         [(s, "side") for s in np.linspace(half, half + lm["side"], n // 2 + 1)]]
            for run in runs:
                p, h = [], []
                for s, where in run:
                    d = deck(s)
                    if lm["kind"] == "arch":
                        z = d + (top - deck(0)) * (1 - (s / half) ** 2)
                    elif where is None:
                        z = deck(0) + 4 + (top - deck(0) - 4) * (s / half) ** 2
                    else:
                        f = (abs(s) - half) / lm["side"]
                        end = deck(math.copysign(half + lm["side"], s)) + 1
                        z = top + (end - top) * f - 4 * 0.09 * lm["side"] * f * (1 - f)
                        z = max(z, d + 1)
                    xy = at(s, off)
                    p.append([xy[0], xy[1], z])
                    h.append(d)
                out.append(dict(k="cable", p=p, h=h, r=0.9 if lm["kind"] == "arch" else 0.32))
    return out


def smooth(z):
    return uniform_filter1d(z, size=min(9, len(z) | 1), mode="nearest") if len(z) >= 5 else z
