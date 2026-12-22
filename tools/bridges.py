"""Bridges: where they are, how high their decks sit, and what holds them up.

A road is split into ground parts and bridge parts. A bridge part is any stretch that
  * Overture marks `is_bridge` (usually only part of a segment), or
  * crosses mapped water (lake, river area, or a river / stream / canal line), marked or not.
Tunnels are cut out. Deck heights are solved over each connected set of bridge parts from the
heights where they meet the ground, so a bridge made of several segments doesn't sag at the
joints; the approach roads are then ramped to meet the deck.
"""
from __future__ import annotations

import heapq
import math
from collections import Counter, defaultdict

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
ROOM = 22.0           # from the edge of a road to where the deck above it ends
VIADUCT = 250.0       # longer railway bridges stand above the streets, shorter ones have a road dug under
CLEAR, CLEAR_RAIL, CLEAR_FOOT = 5.4, 6.8, 3.6     # deck surface above what runs under it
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


def water_areas(water_table, to_meters, box, skip):
    """Polygons of the mapped water, in meters."""
    wd = water_table.to_pydict()
    polys = []
    for g, cls in zip(shapely.from_wkb(wd["geometry"]), wd["class"]):
        if cls not in skip and g.geom_type in ("Polygon", "MultiPolygon"):
            g = shapely.make_valid(to_meters(g)).intersection(box)
            polys += [p for p in getattr(g, "geoms", [g]) if p.geom_type == "Polygon" and p.area > 20]
    return polys


def count_legs(table):
    """Connector -> how many ways of driving on it has (3 or more: a junction)."""
    legs = Counter()
    for sub, cls, con in zip(table["subtype"], table["class"], table["connectors"]):
        if sub == "road" and cls not in FOOT:
            for c in con or []:
                legs[c["connector_id"]] += 2 if 0.0 < c["at"] < 1.0 else 1
    return legs


def _level(s, at):
    """Mapped level of a road at a place (meters along it)."""
    f = at / s["g"].length
    return max([v for v, a, b in s["lv"] if a - 0.02 <= f <= b + 0.02], default=0)


def overpass_spans(segs, geoms):
    """[(segment, from, to)]: decks long enough to clear the roads and railways they cross.
    Often only the few meters above the road are mapped as a bridge; the ground needs room
    to come down beside the road below."""
    tree = shapely.STRtree(geoms)
    over = np.array([k for k, s in enumerate(segs) if s["bridge_m"]], dtype=int)
    if not len(over):
        return []
    ki, mi = tree.query(geoms[over], predicate="crosses")
    ki = over[ki]
    hits = shapely.intersection(geoms[ki], geoms[mi])
    ends = defaultdict(list)
    for k, s in enumerate(segs):
        if s["c"] not in FOOT and s["c"] != "rail":
            co = s["g"].coords
            ends[node_key(co[0])].append((k, 0))
            ends[node_key(co[-1])].append((k, -1))
    out = []
    for k, m, p in zip(ki, mi, hits):
        s, o = segs[k], segs[m]
        if o["c"] in FOOT and o["w"] < 3.0:
            continue
        for q in getattr(p, "geoms", [p]):
            if q.geom_type != "Point":
                continue
            d, e = s["g"].project(q), o["g"].project(q)
            if not any(a - 2.0 <= d <= b + 2.0 for a, b in s["bridge_m"]):
                continue
            if any(a <= e <= b for a, b in o["bridge_m"]) and _level(o, e) >= _level(s, d):
                continue
            half = (o["w"] / 2 + (ROOM if o["c"] not in FOOT else 5.0)) / max(_sine(s["g"], d, o["g"], e), 0.5)
            for way in (-1, 1):
                _reach(segs, ends, k, d, way, half, out)
    return out


def _sine(g, d, h, e):
    u, v = (np.subtract(r.interpolate(min(t + 3, r.length)).coords[0], r.interpolate(max(t - 3, 0)).coords[0])
            for r, t in ((g, d), (h, e)))
    return abs(u[0] * v[1] - u[1] * v[0]) / max(np.hypot(*u) * np.hypot(*v), 1e-6)


def _reach(segs, ends, k, at, way, far, out):
    """A deck from `at` along the road for `far` meters, also into the next pieces of the road,
    but never across a junction."""
    for _ in range(4):
        s = segs[k]
        L = s["g"].length
        stop = [j for j in s["joints"] if (j - at) * way > 0.5 and 1.0 < j < L - 1.0]
        room = min([abs(j - at) - 1.5 for j in stop] + [far])
        to = min(max(at + way * room, 0.0), L)
        if abs(to - at) > 0.5:
            out.append((k, min(at, to), max(at, to)))
        left = far - abs(to - at)
        end = L if way > 0 else 0.0
        if left < 1.0 or abs(to - end) > 0.01 or room < far:
            return
        nxt = [t for t in ends[node_key(s["g"].coords[-1 if way > 0 else 0])] if t[0] != k]
        if len(nxt) != 1 or any(abs(j - end) < 1.0 for j in s["joints"]):
            return
        k, side = nxt[0]
        way, far = (1, left) if side == 0 else (-1, left)
        at = 0.0 if side == 0 else segs[k]["g"].length


def split_segments(segs, polys, streams):
    """segs: dicts with g (LineString, meters), bridge / tunnel fraction ranges, c, w ...
    streams: [(line, width)] of the rivers and streams a road needs a bridge over.
    Returns the parts, each a segment dict plus "br"."""
    geoms = np.array([s["g"] for s in segs], dtype=object)
    spans = [[] for _ in segs]        # [start, end, flagged, over water]
    for k, s in enumerate(segs):
        L = s["g"].length
        spans[k] = [[a * L, b * L] for a, b in s["bridge"]]
        s["wet"] = []
        s["drop"] = [[a * L, b * L] for a, b in s["tunnel"]]
    for k, a, b in overpass_spans(segs, geoms):
        spans[k].append([a, b])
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
    if streams:
        sg = np.array([p for p, _ in streams], dtype=object)
        tree = shapely.STRtree(sg)
        li, si = tree.query(geoms, predicate="crosses")
        pts = shapely.intersection(geoms[li], sg[si])
        for k, n, p in zip(li, si, pts):
            s, (stream, width) = segs[k], streams[n]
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
                half = (width / 2 + 6.0) / max(cross, 0.5)
                spans[k].append([d - half, d + half])
                s["wet"].append([d - 2.0, d + 2.0])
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
            parts.append(dict(g=g, c=s["c"], w=s["w"], n=s["n"], sc=s["sc"], ow=s["ow"], br=br,
                              lv=max([v for v, x, y in s["lv"] if x * L < b - 0.5 and y * L > a + 0.5], default=0),
                              wet=br and any(x < b and y > a for x, y in s["wet"]),
                              flagged=br and any(x < b and y > a for x, y in s["bridge_m"])))
    return parts


def node_key(p):
    return (round(float(p[0]) * 5), round(float(p[1]) * 5))


def solve_decks(reg, H, lines, polys, dem):
    """Set z on every bridge line and ramp the roads that meet them."""
    touch = defaultdict(list)                    # node -> [(line, end 0 / -1)]
    for k, ln in enumerate(lines):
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


def _way_up(x, rise, flat, grade):
    """How much of a rise is left `x` meters from its middle: flat, then a smooth ramp."""
    t = np.clip((x - flat) / (1.5 * abs(rise) / grade), 0, 1)
    return rise * (1 - t * t * (3 - 2 * t))


def _joints(lines):
    """Points that lines share: ([(point, node)] of each line, [(line, point)] of each node)."""
    count = np.array([len(ln["xy"]) for ln in lines])
    owner = np.repeat(np.arange(len(lines)), count)
    point = np.arange(len(owner)) - np.repeat(np.cumsum(count) - count, count)
    key = np.round(np.vstack([ln["xy"] for ln in lines]) * 5).astype(np.int64)
    _, node, times = np.unique((key[:, 0] << 32) + key[:, 1], return_inverse=True, return_counts=True)
    on, at = defaultdict(list), defaultdict(list)
    for i in np.flatnonzero(times[node] > 1).tolist():
        on[int(owner[i])].append((int(point[i]), int(node[i])))
        at[int(node[i])].append((int(owner[i]), int(point[i])))
    return on, at


def _bend(lines, joints, k, where, rise, flat, still, moves):
    """Raise (or lower) a line by `rise` at a place, with ramps on along everything it meets,
    except the line `still`, the other one of the crossing."""
    on, at = joints
    kind = lambda ln: "foot" if ln["c"] in FOOT else "rail" if ln["c"] == "rail" else "road"  # noqa: E731
    own = kind(lines[k])
    grade = {"foot": 0.08, "rail": 0.025, "road": 0.05}[own]
    far = flat + 1.5 * abs(rise) / grade
    better = np.maximum if rise > 0 else np.minimum
    heap, seen = [], set()

    def lift(o, x):
        """`x`: meters from the middle of the rise for every point of the line."""
        up = _way_up(x, rise, flat, grade)
        moves[o] = better(moves[o], up) if o in moves else up
        for v, node in on[o]:
            if node not in seen and x[v] < far:
                heapq.heappush(heap, (float(x[v]), node))

    lift(k, np.abs(lines[k]["d"] - where))
    while heap:
        x, node = heapq.heappop(heap)
        if node in seen:
            continue
        seen.add(node)
        for o, v in at[node]:
            other = kind(lines[o])
            if o in (k, still) or other != own and (own, other) != ("road", "foot"):
                continue
            along = np.abs(lines[o]["d"] - lines[o]["d"][v])
            if lines[o]["c"] == "steps":              # stairs make up the difference
                up = _way_up(x, rise, flat, grade) * (1 - along / max(along.max(), 0.1))
                moves[o] = better(moves[o], up) if o in moves else up
            else:
                lift(o, x + along)


def level_rails(lines, grade=0.02):
    """Railways go straight on over a road that dips below them. The elevation data dips with the
    road, so fill every hollow that is too steep for a train."""
    rails = [ln for ln in lines if ln["c"] == "rail"]
    for sign in (1.0, -1.0):                          # the highest reachable level, then back down
        height = [sign * ln["z"] for ln in rails]
        node = {}
        for _ in range(8):
            change = False
            for k, ln in enumerate(rails):
                d, z = ln["d"], height[k]
                a, b = node_key(ln["xy"][0]), node_key(ln["xy"][-1])
                z = np.maximum(z, np.maximum(node.get(a, -1e9) - grade * d, node.get(b, -1e9) - grade * (d[-1] - d)))
                z = np.maximum(np.maximum.accumulate(z + grade * d) - grade * d,
                               np.maximum.accumulate((z - grade * d)[::-1])[::-1] + grade * d)
                height[k] = z
                for key, v in ((a, z[0]), (b, z[-1])):
                    if v > node.get(key, -1e9) + 0.01:
                        node[key], change = float(v), True
            if not change:
                break
        for ln, z in zip(rails, height):
            ln["z"] = sign * z


def clear_crossings(lines, log):
    """Room under every bridge. The elevation data has no bridges, so a ramp that is on stilts
    all the way, or a short bridge over a road in a cutting, comes out too low, some even flat on
    the road they cross. Bridges are raised with ramps on both sides; under city streets and short
    railway bridges the road below is dug out instead."""
    touch = defaultdict(list)
    for k, ln in enumerate(lines):
        ln["d"] = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(ln["xy"], axis=0).T))])
        for end in (0, -1):
            touch[node_key(ln["xy"][end])].append((k, end))
    geoms = np.array([shapely.LineString(ln["xy"]) for ln in lines], dtype=object)
    decks = np.array([k for k, ln in enumerate(lines) if ln["br"] and not ln.get("lm")], dtype=int)
    if not len(decks):
        return
    level_rails(lines)
    joints = _joints(lines)
    ki, mi = shapely.STRtree(geoms).query(geoms[decks], predicate="crosses")
    ki = decks[ki]
    hits = shapely.intersection(geoms[ki], geoms[mi])
    todo = []
    for u, o, p in zip(ki.tolist(), mi.tolist(), hits):
        a, b = lines[u], lines[o]
        if b.get("lm") or b["br"] and b["lv"] >= a["lv"] or not a["flagged"] and a["lv"] <= b["lv"]:
            continue
        shared = [a["xy"][v] for v, node in joints[0][u] if any(k == o for k, _ in joints[1][node])]
        for q in getattr(p, "geoms", [p]):
            if q.geom_type != "Point" or any(abs(q.x - x) + abs(q.y - y) < 0.5 for x, y in shared):
                continue                              # not a bridge there, but a junction
            d, e = geoms[u].project(q), geoms[o].project(q)
            sine = max(_sine(geoms[u], d, geoms[o], e), 0.4)
            need = CLEAR_RAIL if b["c"] == "rail" else CLEAR_FOOT if b["c"] in FOOT else CLEAR
            todo.append((u, d, o, e, b["w"] / 2 / sine + 3.0, a["w"] / 2 / sine + 3.0, need))
            if not b["br"] and b["c"] != "rail" and b["c"] not in FOOT:
                on = np.abs(b["d"] - e) < a["w"] / 2 / sine + 16.0
                b["under"] = b.get("under", False) | on
    if not todo:
        return

    def gaps():
        return np.array([np.interp(d, lines[u]["d"], lines[u]["z"]) - np.interp(e, lines[o]["d"], lines[o]["z"])
                         for u, d, o, e, *_ in todo])

    def digs(q):
        """Is it the lower road that gives way?"""
        u, _, o, e = todo[q][:4]
        a, b = lines[u], lines[o]
        if first[q] < -1.5 or np.interp(e, b["d"], ground[o] - b["z"]) > CLEAR_RAIL:
            return False
        if b["br"] or b["c"] == "rail":
            return False
        if a["c"] == "rail":
            return a["d"][-1] < VIADUCT
        return b["c"] in ("motorway", "trunk") and a["c"] not in ("motorway", "trunk") and a["c"] not in FOOT

    need = np.array([t[-1] for t in todo])
    first = gaps()
    ground = [ln["z"] for ln in lines]
    left = np.maximum(need - first, 0.0) + 2.0        # a crossing whose roads meet nearby may never fit
    for turn in range(8):
        low = np.minimum(need - gaps(), left)
        moves = {}
        for q in np.flatnonzero(low > 0.12):
            u, d, o, e, fu, fo, _ = todo[q]
            part = {}
            dig = digs(q)
            if turn == 0 and not dig:                 # what is dug out for one bridge helps the next
                continue
            left[q] -= low[q]
            if dig:
                _bend(lines, joints, o, e, -float(low[q]), fo, u, part)
            else:
                _bend(lines, joints, u, d, float(low[q]), fu, o, part)
            for k, m in part.items():
                up, down = moves.get(k, (0.0, 0.0))
                moves[k] = (np.maximum(up, m), np.minimum(down, m))
        if not moves and turn > 0:
            break
        for k, (up, down) in moves.items():
            lines[k]["z"] = lines[k]["z"] + up + down
    # Sidewalks go with their bridge again, and what ends at a road ends at its height.
    ground_z = {}
    _snap_walkways(lines, touch, ground_z)
    _ramp_roads(lines, touch, ground_z)
    _ramp_roads(lines, touch, _road_ends(lines, joints))
    after = gaps()
    log(f"  {len(todo)} crossings under bridges: {int((first < need - 1.0).sum())} were too low, now "
        f"{int((after < need - 1.0).sum())}; lowest {after.min():.1f} m, {turn} rounds")


def _road_ends(lines, joints):
    """Heights for the ends of side roads and paths: that of the road they end at."""
    out = {}
    for meet in joints[1].values():
        ends = [(o, v) for o, v in meet if v in (0, len(lines[o]["z"]) - 1) and not lines[o]["br"]]
        through = [(o, v) for o, v in meet if (o, v) not in ends]
        if not ends or not through:
            continue
        o, v = max(through, key=lambda t: (lines[t[0]]["c"] not in FOOT, lines[t[0]]["w"]))
        z = float(lines[o]["z"][v])
        if any(abs(z - lines[k]["z"][i]) > 0.1 for k, i in ends):
            out[node_key(lines[o]["xy"][v])] = z
    return out


def abutment_points(ln):
    """The first meters of a deck, where it still rests on the bank."""
    d = ln["d"]
    return (np.minimum(d, d[-1] - d) < min(7.0, d[-1] * 0.2)) & (not ln["wet"] and not ln.get("lm"))


def clear_under(reg, H, lines, S):
    """Lower the terrain where it would poke through a deck."""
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
    roads = [ln for ln in lines if not ln["br"] and ln["w"] >= 3.0]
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
