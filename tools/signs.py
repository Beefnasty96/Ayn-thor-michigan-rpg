#!/usr/bin/env python3
"""Finds where Michigan's stop signs, yield signs, traffic lights and street name signs stand.

  * Stop and yield signs and traffic lights: mapped one by one in OpenStreetMap (Overture's
    `infrastructure` layer). A sign belongs to the traffic heading for the next junction, unless
    its `direction` tag says otherwise, and stands at the right-hand edge of that road.
  * Traffic lights hang on the far side of the junction, facing every road that leads into it:
    from wires between corner poles on bigger roads, as is usual in Michigan, or from arms.
  * Street names: no public data has the posts themselves, but every corner where two named
    roads meet gets one, with the real names. They share the post of a stop sign, or hang
    beside the lights.
  * Exit signs on highways: numbers are mapped at the exits, and what the real sign says in the
    `destinations` of the road before it. Exits without that name the road the ramp leads to.

The whole state takes about two minutes and is written as one small file per 32 km region, which
ships inside the game (3 cm steps, see `pack_tile` for the format):

  python3 tools/signs.py --cache cache/ --out game/data/signs
"""
from __future__ import annotations

import argparse
import collections
import gzip
import math
import re
import struct
import sys
import time
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.parquet as pq
import shapely
import shapely.ops
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402
from build_tiles import TILE, TO_M, one_way, road_width, to_meters  # noqa: E402

REGION = 32
BBOX = (-90.45, 41.69, -82.4, 48.3)
CLASSES = ["service", "living_street", "residential", "unclassified", "tertiary", "secondary", "primary",
           "trunk", "motorway"]            # from small to big
RANK = {c: k for k, c in enumerate(CLASSES)}
SERVICE, RESIDENTIAL, TERTIARY, SECONDARY = 0, 2, 4, 5
MOTORWAY = RANK["motorway"]

EDGE = 1.4            # signs stand this far from the edge of the road
POLE_EDGE = 1.6       # and poles of traffic lights this far
MERGE = 22.0          # crossings of a divided road closer than this share their lights


def log(*a):
    print(f"[{time.time() - T0:6.1f}s]", *a, flush=True)


T0 = time.time()


# ---------------------------------------------------------------- source data

def fetch(cache: Path):
    """All drivable roads and mapped signs of the state, cached as parquet."""
    cache.mkdir(parents=True, exist_ok=True)
    lon0, lat0, lon1, lat1 = BBOX
    f = ((pc.field("bbox", "xmin") < lon1) & (pc.field("bbox", "xmax") > lon0)
         & (pc.field("bbox", "ymin") < lat1) & (pc.field("bbox", "ymax") > lat0))
    root = f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}"
    roads, points = cache / f"roads_{sources.OVERTURE_RELEASE}.parquet", cache / f"signs_{sources.OVERTURE_RELEASE}.parquet"
    if not roads.exists():
        d = ds.dataset(f"{root}/theme=transportation/type=segment/", filesystem=sources._s3(), format="parquet")
        tb = d.to_table(columns=["id", "geometry", "class", "subclass", "names", "routes", "connectors", "access_restrictions",
                                 "width_rules", "road_flags", "destinations"],
                        filter=f & (pc.field("subtype") == "road") & pc.field("class").isin(CLASSES))
        pq.write_table(tb, roads, compression="zstd")
        log("roads downloaded")
    if not points.exists():
        d = ds.dataset(f"{root}/theme=base/type=infrastructure/", filesystem=sources._s3(), format="parquet")
        tb = d.to_table(columns=["geometry", "class", "source_tags"],
                        filter=f & pc.field("class").isin(["stop", "give_way", "traffic_signals", "motorway_junction"]))
        pq.write_table(tb, points, compression="zstd")
        log("signs downloaded")
    return pq.read_table(roads), pq.read_table(points)


def coord_key(lon, lat):
    """OpenStreetMap's own coordinate grid: a sign mapped on a road is one of the road's points."""
    return (np.round((lon + 180) * 1e7).astype(np.int64) << 32) | np.round((lat + 90) * 1e7).astype(np.int64)


class Roads:
    """The road network in flat arrays. A place on it is (segment, meters from its start)."""

    def __init__(self, tb, inside):
        g = shapely.from_wkb(tb["geometry"].to_numpy(zero_copy_only=False))
        first = shapely.get_point(g, 0)
        x, y = TO_M.transform(shapely.get_x(first), shapely.get_y(first))
        ok = shapely.contains_xy(inside, x, y) & (shapely.get_type_id(g) == 1)
        g, tb = g[ok], tb.filter(ok)
        n = len(g)
        ll, idx = shapely.get_coordinates(g, return_index=True)
        self.key = coord_key(ll[:, 0], ll[:, 1])
        self.xy = np.column_stack(TO_M.transform(ll[:, 0], ll[:, 1]))
        self.vseg = idx
        self.off = np.searchsorted(idx, np.arange(n + 1))
        step = np.hypot(*np.diff(self.xy, axis=0, prepend=self.xy[:1]).T)
        step[self.off[:-1]] = 0.0
        # Meters along each road, offset so they increase over the whole array.
        run = np.cumsum(step)
        self.len = np.maximum(run[self.off[1:] - 1] - run[self.off[:-1]], 1e-3)
        self.base = np.concatenate([[0], np.cumsum(self.len + 1.0)])[:-1]
        self.along = run - run[self.off[:-1]][idx]
        self.gal = self.along + self.base[idx]

        self.cls = np.array([RANK[c] for c in tb["class"].to_pylist()], np.int8)
        sub = tb["subclass"].to_pylist()
        self.lane = np.array([s in ("driveway", "parking_aisle", "alley", "drive_through") for s in sub])
        self.link = np.array([s == "link" for s in sub])
        self.oneway = np.array([one_way(rules) for rules in tb["access_restrictions"].to_pylist()], np.int8)
        self.half = np.array([road_width(CLASSES[c], link, way, wr) / 2 for c, link, way, wr in
                              zip(self.cls, self.link, self.oneway, tb["width_rules"].to_pylist())])
        self.names = [""]
        ids = {"": 0}
        self.name = np.zeros(n, np.int32)
        for k, (nm, rt) in enumerate(zip(tb["names"].to_pylist(), tb["routes"].to_pylist())):
            if self.link[k] or self.cls[k] == MOTORWAY:
                continue
            s = short_name((nm or {}).get("primary") or "") or route_name(rt)
            if s:
                self.name[k] = ids.setdefault(s, len(ids))
        self.names = list(ids)
        self._highways(tb, sub)
        root = [street_root(s) for s in self.names]
        rid = {}
        self.root = np.array([rid.setdefault(r, len(rid)) for r in root], np.int32)     # name -> its street
        self.root_name = list(rid)

        con = tb["connectors"].combine_chunks()
        flat = con.flatten()
        self.cseg = pc.list_parent_indices(con).to_numpy()
        enc = flat.field("connector_id").dictionary_encode()
        node = enc.indices.to_numpy()
        at = flat.field("at").to_numpy(zero_copy_only=False) * self.len[self.cseg]
        self.nodes = len(enc.dictionary)
        order = np.lexsort((at, self.cseg))
        self.cseg, self.cat, self.cnode = self.cseg[order], at[order], node[order]
        self.cofs = np.searchsorted(self.cseg, np.arange(n + 1))
        self.nxy = np.zeros((self.nodes, 2))
        self.nxy[self.cnode] = self.at(self.cseg, self.cat)
        self._legs()

    def _highways(self, tb, sub):
        """What the exit signs need: bridges, route numbers, and what signs say about ramps."""
        self.route = {}
        for k in np.flatnonzero(self.cls >= RANK["trunk"]).tolist():
            name = highway_name(tb["routes"][k].as_py())
            if name:
                self.route[k] = name
        self.bridges = []
        flags = tb["road_flags"]
        for k in np.flatnonzero(pc.greater(pc.fill_null(pc.list_value_length(flags), 0), 0).to_numpy(zero_copy_only=False)):
            for f in flags[int(k)].as_py():
                if "is_bridge" in (f["values"] or []):
                    a, b = f["between"] or (0.0, 1.0)
                    line = shapely.LineString(self.xy[self.off[k]:self.off[k + 1]])
                    self.bridges.append(shapely.ops.substring(line, a, b, normalized=True))
        ramp = {}
        ids = tb["id"]
        for k in np.flatnonzero(self.cls >= RANK["primary"]).tolist():
            ramp[ids[k].as_py()] = k
        self.says = {}
        for rows in tb["destinations"].to_pylist():
            for d in rows or []:
                k = ramp.get(d["to_segment_id"])
                if k is not None and d["labels"]:
                    self.says.setdefault(k, collections.Counter())[tuple((l["type"], l["value"]) for l in d["labels"])] += 1

    def at(self, seg, s):
        """Points on roads."""
        seg, s = np.asarray(seg), np.clip(np.asarray(s, float), 0.0, self.len[seg])
        g = self.base[seg] + s
        k = np.clip(np.searchsorted(self.gal, g, side="right"), self.off[seg] + 1, self.off[seg + 1] - 1)
        a, b = self.gal[k - 1], self.gal[k]
        t = np.clip((g - a) / np.maximum(b - a, 1e-9), 0, 1)[..., None]
        return self.xy[k - 1] * (1 - t) + self.xy[k] * t

    def heading(self, seg, s, way, reach=9.0):
        """Unit vectors of travel along a road from a place on it."""
        # At the very end of a road, look back a little instead.
        s = np.where(np.asarray(way) > 0, np.minimum(s, self.len[seg] - 1.0), np.maximum(s, 1.0))
        a = self.at(seg, s)
        b = self.at(seg, np.asarray(s) + np.asarray(way) * reach)
        d = b - a
        return d / np.maximum(np.hypot(d[..., 0], d[..., 1]), 1e-9)[..., None]

    def _legs(self):
        """Every way out of every connector: node, road, place, direction (+1 / -1) along it."""
        up = self.cat < self.len[self.cseg] - 0.8
        dn = self.cat > 0.8
        self.lnode = np.concatenate([self.cnode[up], self.cnode[dn]])
        self.lseg = np.concatenate([self.cseg[up], self.cseg[dn]])
        self.ls = np.concatenate([self.cat[up], self.cat[dn]])
        self.lway = np.concatenate([np.ones(up.sum(), np.int8), -np.ones(dn.sum(), np.int8)])
        order = np.argsort(self.lnode, kind="stable")
        self.lnode, self.lseg, self.ls, self.lway = (a[order] for a in (self.lnode, self.lseg, self.ls, self.lway))
        self.lofs = np.searchsorted(self.lnode, np.arange(self.nodes + 1))
        self.lhead = self.heading(self.lseg, self.ls, self.lway)
        # Traffic comes in against the leg's direction.
        self.lin = self.oneway[self.lseg] != self.lway
        self.lout = self.oneway[self.lseg] != -self.lway
        real = ~self.lane[self.lseg]
        self.legs = np.bincount(self.lnode, minlength=self.nodes)
        self.road_legs = np.bincount(self.lnode, weights=real, minlength=self.nodes).astype(int)

    def leg_range(self, node):
        return range(self.lofs[node], self.lofs[node + 1])

    def next_junction(self, seg, s, way, limit=120.0, any_road=False):
        """Follow a road to the next junction: (meters, node, road it is reached on, way), or None."""
        count = self.legs if any_road or self.lane[seg] else self.road_legs
        gone, seen = 0.0, 0
        while gone < limit and seen < 12:
            seen += 1
            a, b = self.cofs[seg], self.cofs[seg + 1]
            ks = range(a, b) if way > 0 else range(b - 1, a - 1, -1)
            last = None
            for k in ks:
                d = (self.cat[k] - s) * way
                if d < -0.3:
                    continue
                last = k
                if count[self.cnode[k]] >= 3:
                    return gone + max(d, 0.0), self.cnode[k], seg, way
            if last is None:
                return None
            node = self.cnode[last]
            on = [q for q in self.leg_range(node) if not (self.lseg[q] == seg and self.lway[q] == -way)
                  and not (self.lane[self.lseg[q]] and not self.lane[seg])]
            if len(on) != 1:
                return None
            gone += max((self.cat[last] - s) * way, 0.0)
            q = on[0]
            seg, s, way = self.lseg[q], self.ls[q], self.lway[q]
        return None


# ---------------------------------------------------------------- names

SHORT = {"Street": "St", "Avenue": "Ave", "Road": "Rd", "Drive": "Dr", "Boulevard": "Blvd", "Court": "Ct",
         "Lane": "Ln", "Circle": "Cir", "Place": "Pl", "Parkway": "Pkwy", "Highway": "Hwy", "Trail": "Trl",
         "Terrace": "Ter", "Freeway": "Fwy", "Expressway": "Expy", "Square": "Sq", "Crossing": "Xing",
         "North": "N", "South": "S", "East": "E", "West": "W",
         "Northeast": "NE", "Northwest": "NW", "Southeast": "SE", "Southwest": "SW"}
COMPASS = {"N", "S", "E", "W", "NE", "NW", "SE", "SW"}
KINDS = {"St", "Ave", "Rd", "Dr", "Blvd", "Ct", "Ln", "Cir", "Pl", "Pkwy", "Hwy", "Trl", "Ter", "Fwy", "Expy", "Sq"}
PLAIN = str.maketrans({"–": "-", "—": "-", "’": "'", "‘": "'", "⁄": "/", "ß": "ss", "¹": "1", "₂": "2"})
LONG, MAX_NAME = 26, 34


def short_name(name: str) -> str:
    """A street's name as its sign spells it: "West Front Street" -> "W Front St"."""
    import unicodedata
    name = unicodedata.normalize("NFKD", name.translate(PLAIN))
    name = re.sub(r"\s+", " ", re.sub(r"[^\x20-\x7e]", "", name.split(";")[0].split("(")[0])).strip()
    w = name.split(" ")
    if len(w) > 1:
        tail = len(w)
        while tail > 1 and w[tail - 1] in SHORT and SHORT[w[tail - 1]] in COMPASS and tail == len(w):
            tail -= 1
            w[tail] = SHORT[w[tail]] if tail > 1 else w[tail]
        if tail > 1 and w[tail - 1] in SHORT and not SHORT[w[tail - 1]] in COMPASS:
            w[tail - 1] = SHORT[w[tail - 1]]
        if len(w) > 2 and w[0] in SHORT and SHORT[w[0]] in COMPASS:
            w[0] = SHORT[w[0]]
        elif len(w) == 2 and w[0] in SHORT and SHORT[w[0]] in COMPASS and w[1] not in KINDS:
            w[0] = SHORT[w[0]]
    name = " ".join(w)
    name = re.sub(r"\bCounty (Road|Rd|Highway|Hwy)\b", "Co Rd", name)
    if len(name) > LONG:
        name = re.sub(r"\bSaint\b", "St", name)
        name = " ".join(w if SHORT.get(w, "N") in COMPASS else SHORT[w] for w in name.split(" "))
    # The rest of a very long name is dropped at a word.
    return name if len(name) <= MAX_NAME else name[:MAX_NAME + 1].rsplit(" ", 1)[0]


def route_name(routes) -> str:
    for r in routes or []:
        ref, net = (r.get("ref") or "").strip(), r.get("network") or ""
        if not ref or r.get("between"):
            continue
        if net == "US:US":
            return f"US-{ref}"
        if net == "US:MI":
            return f"M-{ref}" if ref[0].isdigit() else ref
    return ""


def highway_name(routes) -> str:
    """The number a highway is best known by: "I-96" rather than "M-43"."""
    best = []
    for r in routes or []:
        ref, net = (r.get("ref") or "").strip(), r.get("network") or ""
        if ref and not r.get("between") and net in ("US:I", "US:US", "US:MI"):
            best.append((("US:I", "US:US", "US:MI").index(net), len(ref), f"{('I', 'US', 'M')[('US:I', 'US:US', 'US:MI').index(net)]}-{ref}"))
    return min(best)[2] if best else ""


def street_root(name: str) -> str:
    """The street without its compass point, to tell a cross street from the same street going on."""
    w = name.split(" ")
    if len(w) > 2 and w[0] in COMPASS or len(w) == 2 and w[0] in COMPASS and w[1] not in KINDS:
        w = w[1:]
    if len(w) > 1 and w[-1] in COMPASS:
        w = w[:-1]
    return " ".join(w)


# ---------------------------------------------------------------- stop and yield signs

STOP, YIELD, ALL_WAY, GUESS = 1, 2, 4, 8


def right_of(d):
    return np.array([d[1], -d[0]])


def cross_reach(R, node, q, extra):
    """Meters from a junction at which the leg `q` is clear of the roads it crosses."""
    h, reach = R.lhead[q], 2.0
    for o in R.leg_range(node):
        if o == q or R.lane[R.lseg[o]] and not R.lane[R.lseg[q]]:
            continue
        sin = abs(h[0] * R.lhead[o][1] - h[1] * R.lhead[o][0])
        if sin > 0.35:
            reach = max(reach, R.half[R.lseg[o]] / sin)
    return min(reach + extra, 22.0)


class Posts:
    """Sign posts at the roadside, one per junction leg at most."""

    def __init__(self, R):
        self.R, self.by_leg, self.items, self.at_node = R, {}, [], collections.defaultdict(list)

    def on_leg(self, node, q, kind, meters=0.0):
        """A post for the traffic that comes in on leg `q` (its place among the legs)."""
        R = self.R
        post = self.by_leg.get(q)
        if post is None:
            seg, way = R.lseg[q], R.lway[q]
            s = R.ls[q] + way * max(cross_reach(R, node, q, 1.8), meters)
            s = min(max(s, 0.5), R.len[seg] - 0.5)
            p, d = R.at(seg, s), -R.heading(seg, s - way * 2.0, way, 4.0)
            xy = p + right_of(d) * (R.half[seg] + EDGE)
            post = dict(xy=xy, d=d, kind=0, blades=[], node=node, leg=q)
            self.by_leg[q] = post
            self.items.append(post)
            self.at_node[node].append(post)
        post["kind"] |= kind
        return post


def match_points(R, lon, lat):
    """For each point, the (road, meters along it) pairs where a road has a point at the same place."""
    order = np.argsort(R.key)
    keys = R.key[order]
    k = coord_key(lon, lat)
    a, b = np.searchsorted(keys, k, "left"), np.searchsorted(keys, k, "right")
    return [[(R.vseg[v], R.along[v]) for v in order[p:q]] for p, q in zip(a, b)]


def junction_at(R, hits):
    for seg, s in hits:
        for k in range(R.cofs[seg], R.cofs[seg + 1]):
            if abs(R.cat[k] - s) < 0.3 and R.road_legs[R.cnode[k]] >= 3:
                return R.cnode[k]
    return -1


def leg_of(R, node, seg, way):
    for q in R.leg_range(node):
        if R.lseg[q] == seg and R.lway[q] == way:
            return q
    return -1


def road_side(R, node):
    """The legs of a junction that a driver would call roads."""
    return [q for q in R.leg_range(node) if not R.lane[R.lseg[q]]]


def opposite(R, legs, q):
    """The leg straight across from `q`, or -1."""
    best, at = -0.8, -1
    for o in legs:
        c = float(R.lhead[q] @ R.lhead[o])
        if o != q and c < best:
            best, at = c, o
    return at


def mapped_signs(R, posts, kind, hits, tags):
    """Stop / yield signs from the map."""
    count = collections.Counter()
    for h, tag in zip(hits, tags):
        if not h:
            count["not on a road"] += 1
            continue
        way = {"forward": 1, "backward": -1}.get(tag.get("direction"), 0)
        node = junction_at(R, h)
        if node >= 0:
            # Mapped on the junction itself: it means every road, or the smaller ones.
            legs = [q for q in road_side(R, node) if R.lin[q]]
            rank = [R.cls[R.lseg[q]] for q in legs]
            small = [q for q, c in zip(legs, rank) if c < max(rank)] if legs else []
            if tag.get("stop") == "all" or not small and kind == STOP:
                picked = legs
            else:
                picked = small
            for q in picked:
                posts.on_leg(node, q, kind)
            count["on the junction"] += 1
            continue
        seg, s = h[0]
        ways = [way] if way else [1, -1]
        found = [j for j in (R.next_junction(seg, s, w, any_road=bool(R.lane[seg])) for w in ways) if j]
        found = min(found, key=lambda j: j[0]) if found else None
        if found is None or found[0] > 60.0:
            count["far from a junction"] += 1
            for w in [way] if way else []:
                d = R.heading(seg, s, w)
                posts.items.append(dict(xy=R.at(seg, s) + right_of(d) * (R.half[seg] + EDGE), d=d, kind=kind,
                                        blades=[], node=-1, leg=-1))
            continue
        meters, node, on, w = found
        q = leg_of(R, node, on, -w)
        if q >= 0:
            posts.on_leg(node, q, kind, meters)
            count["on a road"] += 1
    return count


def roundabouts(R):
    """Roundabouts aren't marked in Overture: find small round loops of one-way road. Returns
    {node: roads of its ring}."""
    way = R.oneway[R.cseg]
    a = np.flatnonzero((R.cseg[:-1] == R.cseg[1:]) & (way[:-1] != 0) & (R.cls[R.cseg[:-1]] < MOTORWAY) & ~R.lane[R.cseg[:-1]])
    fwd = way[a] > 0
    n0, n1 = np.where(fwd, R.cnode[a], R.cnode[a + 1]), np.where(fwd, R.cnode[a + 1], R.cnode[a])
    size = R.cat[a + 1] - R.cat[a]
    keep = size < 90.0
    out = collections.defaultdict(list)
    for p, q, m, seg, k in zip(n0[keep].tolist(), n1[keep].tolist(), size[keep].tolist(), R.cseg[a[keep]].tolist(), a[keep].tolist()):
        out[p].append((q, m, seg, k))
    rings, seen = {}, set()

    def look(start):
        stack = [(start, 0.0, [], {start})]
        while stack:
            node, gone, path, been = stack.pop()
            for q, m, seg, k in out.get(node, ()):
                if gone + m > 230.0 or len(path) > 16:
                    continue
                if q == start:
                    yield path + [(node, seg, k)], gone + m
                elif q not in been:
                    stack.append((q, gone + m, path + [(node, seg, k)], been | {q}))

    for start in list(out):
        if start in rings or start in seen or R.road_legs[start] < 3:
            continue
        for path, around in look(start):
            if around < 25.0:
                continue
            pts = np.vstack([R.at(np.full(4, seg), np.linspace(R.cat[k], R.cat[k + 1], 5)[:-1] if R.oneway[seg] > 0
                                  else np.linspace(R.cat[k + 1], R.cat[k], 5)[:-1]) for _, seg, k in path])
            if 4 * math.pi * shapely.Polygon(pts).area / around ** 2 > 0.72:
                on = {seg for _, seg, _ in path}
                roads = sum(any(R.lseg[q] not in on for q in road_side(R, node)) for node, _, _ in path)
                if roads < 3:
                    break              # a turning circle at the end of a street
                for node, _, _ in path:
                    rings.setdefault(node, set()).update(on)
                break
    return rings


def likely_stops(R, posts, lit, rings):
    """The map has far from every stop sign. Where a side road meets a through road it does have
    them for, 96% stand on exactly the side roads, so junctions like that without any mapped sign
    get them too. Junctions of small streets stay as they are: many really have no sign."""
    count = collections.Counter()
    big = np.zeros(R.nodes, np.int8)
    real = ~R.lane[R.lseg]
    np.maximum.at(big, R.lnode[real], R.cls[R.lseg[real]])
    links = np.zeros(R.nodes, bool)
    links[R.lnode[R.link[R.lseg]]] = True
    signed = {n for n in posts.at_node}
    for node, on in rings.items():         # everyone yields to the traffic going round
        if not lit[node]:
            for q in road_side(R, node):
                if R.lin[q] and R.lseg[q] not in on and q not in posts.by_leg:
                    posts.on_leg(node, q, YIELD | GUESS)
                    count["into a roundabout"] += 1
    for node in np.flatnonzero((R.road_legs >= 3) & (big >= RESIDENTIAL) & ~lit):
        if node in rings:
            continue
        legs = road_side(R, node)
        if node in signed:
            # The other half of a two-way stop.
            if len(legs) == 4:
                have = [p for p in posts.at_node[node] if p["kind"] & STOP and p["leg"] in legs]
                for p in have:
                    o = opposite(R, legs, p["leg"])
                    if len(have) == 1 and o >= 0 and R.lin[o] and o not in posts.by_leg:
                        posts.on_leg(node, o, STOP | GUESS)
                        count["other half of a two-way stop"] += 1
            continue
        if big[node] < TERTIARY or big[node] == MOTORWAY or links[node]:
            continue
        top = [q for q in legs if R.cls[R.lseg[q]] == big[node]]
        side = [q for q in legs if R.cls[R.lseg[q]] < big[node]]
        if len(top) == 3 and not side:
            stem = [q for q in top if opposite(R, top, q) < 0]
            side = stem if len(stem) == 1 else []
        elif len(top) != 2 or not all(1 <= R.cls[R.lseg[q]] < TERTIARY for q in side):
            continue
        for q in side:
            if R.lin[q] and R.name[R.lseg[q]]:
                posts.on_leg(node, q, STOP | GUESS)
                count["side road meets a through road"] += 1
    return count


def all_way(R, posts):
    n = 0
    for node, items in posts.at_node.items():
        legs = [q for q in road_side(R, node) if R.lin[q]]
        stops = {p["leg"] for p in items if p["kind"] & STOP}
        if len(legs) >= 3 and all(q in stops for q in legs):
            n += 1
            for p in items:
                p["kind"] |= ALL_WAY
    return n


# ---------------------------------------------------------------- traffic lights

ARM, WIRE = 0, 1


def light_nodes(R, hits, tags):
    """Junctions with lights as groups of connectors, and lights between junctions."""
    where, alone = {}, []
    for h, tag in zip(hits, tags):
        if not h or tag.get("traffic_signals") == "ramp_meter":
            continue
        flash = tag.get("traffic_signals") == "blinker"
        node = junction_at(R, h)
        if node < 0:
            seg, s = h[0]
            way = {"forward": 1, "backward": -1}.get(tag.get("traffic_signals:direction") or tag.get("direction"), 0)
            found = [j for j in (R.next_junction(seg, s, w, 60.0) for w in ([way] if way else [1, -1])) if j]
            if not found or min(found, key=lambda j: j[0])[0] > 45.0:
                alone.append((seg, s, flash))
                continue
            node = min(found, key=lambda j: j[0])[1]
        where[node] = where.get(node, True) and flash
    # The crossings of a divided road belong together.
    nodes = np.array(sorted(where))
    group = {n: n for n in nodes}

    def top(n):
        while group[n] != n:
            n = group[n]
        return n

    busy = np.flatnonzero(R.road_legs >= 3)
    tree = cKDTree(R.nxy[busy])
    for n, near in zip(nodes, tree.query_ball_point(R.nxy[nodes], MERGE)):
        roots = {R.root[R.name[R.lseg[q]]] for q in R.leg_range(n)} - {0}
        for m in busy[near]:
            if m == n:
                continue
            same = {R.root[R.name[R.lseg[q]]] for q in R.leg_range(m)} - {0}
            if m in where or len(roots & same) >= 2:
                group.setdefault(m, m)
                a, b = top(n), top(m)
                if a != b:
                    group[b] = a
    sites = collections.defaultdict(list)
    for m in group:
        sites[top(m)].append(m)
    return [(sorted(v), all(where.get(n, True) for n in v)) for v in sites.values()], alone


def cross_name(R, legs, d):
    """Name of the street that crosses the direction `d`."""
    best = {}
    for q in legs:
        nm = R.name[R.lseg[q]]
        if nm and abs(float(R.lhead[q] @ d)) < 0.75:
            best.setdefault((R.cls[R.lseg[q]], R.root[nm]), set()).add(nm)
    if not best:
        return -1
    names = best[max(best)]
    return names.pop() if len(names) == 1 else -2 - max(best)[1]      # both halves: "Front St"


def build_site(R, nodes, flash):
    nodes = list(nodes)
    inside = set(nodes)
    c = R.nxy[nodes].mean(axis=0)
    legs, outer = [], []
    for n in nodes:
        for q in road_side(R, n):
            legs.append(q)
            far = R.next_junction(R.lseg[q], R.ls[q] + R.lway[q] * 1.0, R.lway[q], MERGE * 1.6)
            if not (far and far[1] in inside):
                outer.append(q)
    ways = [q for q in outer if R.lin[q] and not R.link[R.lseg[q]]] or [q for q in outer if R.lin[q]]
    if not ways:
        return None
    main = max(ways, key=lambda q: (R.cls[R.lseg[q]], R.half[R.lseg[q]]))
    axis = R.lhead[main]
    style = WIRE if R.cls[R.lseg[main]] >= SECONDARY else ARM
    poles, spans = [], []

    def pole(p):
        for k, o in enumerate(poles):
            if np.hypot(*(o - p)) < 5.0:
                return k
        poles.append(p)
        return len(poles) - 1

    todo = []
    for q in ways:
        d = -R.lhead[q]
        r = right_of(d)
        half = R.half[R.lseg[q]]
        lat = float((R.nxy[R.lnode[q]] - c) @ r)
        far = [float((R.nxy[R.lnode[o]] - c) @ d) + R.half[R.lseg[o]] / max(abs(float(R.lhead[o] @ r)), 0.5)
               for o in legs if abs(float(R.lhead[o] @ r)) > 0.6]
        far = (max(far) if far else 5.0) + POLE_EDGE
        on = [(float((R.nxy[R.lnode[o]] - c) @ r), R.half[R.lseg[o]]) for o in outer if float(R.lhead[o] @ d) > 0.85]
        hi = max([lat + half] + [a + b for a, b in on])
        lo = min([lat - half] + [a - b for a, b in on])
        if hi - lo > 34.0:
            hi, lo = lat + half, lat - half
        base = c + d * far
        if R.oneway[R.lseg[q]]:
            at = [-0.6, 0.0, 0.6] if half >= 7.5 else [-0.42, 0.42]
        else:
            at = [0.22, 0.72]
        todo.append((q, d, r, base, hi + POLE_EDGE, lo - POLE_EDGE, [lat + half * t for t in at]))
    for q, d, r, base, hi, lo, heads in todo:
        a = pole(base + r * hi)
        if style == WIRE:
            b = pole(base + r * lo)
            end = poles[b]
        else:
            b, end = -1, base + r * (heads[0] - 0.7)
        span = end - poles[a]
        size = float(np.hypot(*span))
        if size < 2.5 or size > 45.0:
            continue
        ts = [float(np.clip((base + r * h - poles[a]) @ span / size ** 2, 0.06, 0.97)) for h in heads]
        phase = 0 if abs(float(d @ axis)) > 0.7 else 1
        spans.append(dict(a=a, b=b, end=end - c, d=d, phase=phase, heads=ts, name=cross_name(R, legs, d),
                          sign=min(1.7 / size, 0.3)))
    if not spans:
        return None
    return dict(c=c, poles=[p - c for p in poles], spans=spans, style=style, flash=flash, nodes=nodes)


def build_lone(R, seg, s, flash):
    """Lights between junctions, such as at a crosswalk or a fire station."""
    c, d0, half = R.at(seg, s), R.heading(seg, s, 1), R.half[seg]
    poles, spans = [], []
    for way in ([R.oneway[seg]] if R.oneway[seg] else [1, -1]):
        d = d0 * way
        r = right_of(d)
        at = [-0.42, 0.42] if R.oneway[seg] else [0.22, 0.72]
        a, end = d * 2.5 + r * (half + POLE_EDGE), d * 2.5 + r * (half * at[0] - 0.7)
        size = float(np.hypot(*(end - a)))
        poles.append(a)
        spans.append(dict(a=len(poles) - 1, b=-1, end=end, d=d, phase=0, name=-1, sign=0.0,
                          heads=[float((half + POLE_EDGE - half * t) / size) for t in at]))
    return dict(c=c, poles=poles, spans=spans, style=ARM, flash=flash, nodes=[])


# ---------------------------------------------------------------- street names

def name_posts(R, posts, lit):
    """Name plates at every corner of two named streets. Returns how many corners got them."""
    nm = R.name[R.lseg]
    root = R.root[nm]
    ok = (nm > 0) & (R.cls[R.lseg] < MOTORWAY) & ~R.link[R.lseg]
    pairs = np.unique(R.lnode[ok].astype(np.int64) * len(R.root_name) + root[ok])
    count = np.bincount(pairs // len(R.root_name), minlength=R.nodes)
    nodes = np.flatnonzero((count >= 2) & ~lit)
    # A divided road crosses a street twice, a few steps apart: one sign is enough.
    streets = [tuple(sorted({int(root[q]) for q in R.leg_range(n) if ok[q]})) for n in nodes]
    tree, skip = cKDTree(R.nxy[nodes]), set()
    for a, b in sorted(tree.query_pairs(30.0)):
        if a not in skip and set(streets[b]) <= set(streets[a]):
            skip.add(b)
        elif b not in skip and a not in skip and set(streets[a]) <= set(streets[b]):
            skip.add(a)
    n_posts = 0
    for k, node in enumerate(nodes):
        if k in skip:
            continue
        legs = [q for q in R.leg_range(node) if ok[q]]
        blades = []
        for street in streets[k][:4]:
            on = [q for q in legs if root[q] == street]
            full = {int(nm[q]) for q in on}
            q = max(on, key=lambda q: R.cls[R.lseg[q]])
            blades.append((R.cls[R.lseg[q]], full.pop() if len(full) == 1 else -2 - street, R.lhead[q]))
        blades.sort(key=lambda b: b[0])
        own = [p for p in posts.at_node.get(node, []) if p["kind"] & (STOP | YIELD)]
        own.sort(key=lambda p: (R.cls[R.lseg[p["leg"]]], p["leg"]))
        if own:
            use = own[:1]
        else:
            use = [posts.on_leg(node, min(legs, key=lambda q: (R.cls[R.lseg[q]], q)), 0)]
        if len(legs) >= 4 and blades[-1][0] >= SECONDARY:
            o = opposite(R, legs, use[0]["leg"])          # big crossings have a second one across
            if o >= 0:
                use.append(posts.on_leg(node, o, 0))
        for p in use:
            p["blades"] = [(b[1], b[2]) for b in blades]
            n_posts += 1
    return len(nodes) - len(skip), n_posts


# ---------------------------------------------------------------- highway exits

LEFT, OVERHEAD, GORE, ARROW = 1, 2, 4, 8
KEEP_BRIDGE = 28.0    # no exit sign this close to a bridge


def walk(R, seg, s, way, dist, against=False, ramp=False):
    """Follow a highway (`against`: towards where its traffic comes from) for `dist` meters.
    Returns (road, place, way, [(meters, node) passed]), the road is -1 where it's unclear."""
    gone, passed = 0.0, []
    for _ in range(60):
        a, b = R.cofs[seg], R.cofs[seg + 1]
        for k in (range(a, b) if way > 0 else range(b - 1, a - 1, -1)):
            d = (R.cat[k] - s) * way
            if 0.5 < d and gone + d < dist:
                passed.append((gone + d, int(R.cnode[k])))
        room = R.len[seg] - s if way > 0 else s
        if gone + room >= dist:
            return seg, s + way * (dist - gone), way, passed
        node = R.cnode[b - 1 if way > 0 else a]
        d = R.heading(seg, R.len[seg] if way > 0 else 0.0, way)
        on = [q for q in R.leg_range(node) if (R.lin[q] if against else R.lout[q]) and R.lseg[q] != seg
              and (ramp or not R.link[R.lseg[q]]) and R.cls[R.lseg[q]] >= RANK["primary"]]
        if not on:
            return -1, 0.0, way, passed
        q = max(on, key=lambda q: float(R.lhead[q] @ d))
        if float(R.lhead[q] @ d) < 0.6:
            return -1, 0.0, way, passed
        gone += room
        seg, s, way = R.lseg[q], R.ls[q], R.lway[q]
    return -1, 0.0, way, passed


def route_label(text):
    """As on Michigan's signs: "US 127 South" -> "US-127 South", "BUS US 127" -> "US-127 BUS"."""
    m = re.match(r"^(BUS |BL |BR |BS )?(I|US|M|OH|IN|SR)[ -]?(\d+)\b ?(.*)$", text.strip(), re.I)
    if not m:
        return short_name(text)
    kind = (m[1] or "").strip().upper()
    rest = m[4].title()
    for a, b in (("Business Loop", "BL"), ("Business Spur", "BS"), ("Business", "BUS"), ("Bus", "BUS"), ("Bl", "BL")):
        rest = re.sub(rf"\b{a}\b", b, rest)
    return " ".join(w for w in (f"{m[2].upper()}-{m[3]}", kind, rest) if w)


def exit_lines(labels):
    """What an exit sign says, at most three lines: routes, then streets, then cities."""
    routes, streets, places = [], [], []
    for kind, text in labels:
        text = text.replace("\n", " ").strip()
        text = " ".join(w.title() if w in ("NORTH", "SOUTH", "EAST", "WEST") else w for w in text.split(" "))
        if "Emergency" in text or not text:
            continue
        if kind in ("route_ref", "toward_route_ref"):
            text = route_label(text)
            routes.append(("To " if kind == "toward_route_ref" else "") + text)
            continue
        text = short_name(text)
        last = text.split(" ")[-1]
        (streets if kind == "street" or last in SHORT.values() and " " in text else places).append(text)
    lines = []
    for text in sorted(dict.fromkeys(routes), key=lambda t: t.startswith("To ")):
        if lines and len(lines[-1]) + len(text) <= 20 and not text.startswith("To "):
            lines[-1] += " / " + text
        else:
            lines.append(text)
    lines = lines[:2]
    for text in dict.fromkeys(streets + places):
        if text and not any(text in t for t in lines):
            lines.append(text)
    return lines[:3]


def leads_to(R, q):
    """The road at the end of a ramp, for exits nobody wrote the sign of down."""
    seg, s, way = R.lseg[q], R.ls[q], R.lway[q]
    for _ in range(12):
        node = R.cnode[R.cofs[seg + 1] - 1 if way > 0 else R.cofs[seg]]
        on = [o for o in R.leg_range(node) if R.lseg[o] != seg]
        for o in sorted(on, key=lambda o: -R.cls[R.lseg[o]]):
            k = R.lseg[o]
            if not R.link[k] and (R.name[k] or k in R.route):
                return [R.route[k]] if k in R.route else [R.names[R.name[k]]]
        d = R.heading(seg, R.len[seg] if way > 0 else 0.0, way)
        on = [o for o in on if R.lout[o] and R.link[R.lseg[o]]]
        if not on:
            return []
        o = max(on, key=lambda o: float(R.lhead[o] @ d))
        seg, s, way = R.lseg[o], R.ls[o], R.lway[o]
    return []


def exit_number(tag, left):
    ref = tag.get("ref:left" if left else "ref:right") or tag.get("ref") or ""
    ref = re.sub(r"[^0-9A-Za-z-]", "", ref.replace(";", "-").replace(",", "-")).upper()
    m = re.match(r"^(\d+)([A-Z])-\1([A-Z])$", ref)            # 44A;44B -> 44A-B
    return f"{m[1]}{m[2]}-{m[3]}" if m else ref[:8]


def find_exits(R, hits, tags):
    """Every place where a ramp leaves a highway: [{node, main, ramp, on, left, number, lines}].
    `main`, `ramp`, `on` are the legs traffic comes from, leaves by and goes on by."""
    number = {}
    for h, tag in zip(hits, tags):
        for seg, s in h:
            for k in range(R.cofs[seg], R.cofs[seg + 1]):
                if abs(R.cat[k] - s) < 0.3:
                    number[int(R.cnode[k])] = tag
    big = (R.cls[R.lseg] >= RANK["trunk"]) & (R.oneway[R.lseg] != 0) & ~R.link[R.lseg]
    come = np.bincount(R.lnode, weights=big & R.lin, minlength=R.nodes)
    ramps = np.bincount(R.lnode, weights=R.link[R.lseg] & R.lout, minlength=R.nodes)
    goes = np.bincount(R.lnode, weights=big & R.lout, minlength=R.nodes)
    out, count = [], collections.Counter()
    for node in np.flatnonzero((come == 1) & (ramps >= 1) & (goes == 1)).tolist():
        legs = list(R.leg_range(node))
        main = next(q for q in legs if big[q] and R.lin[q])
        on = next(q for q in legs if big[q] and R.lout[q])
        d = -R.lhead[main]
        if R.cls[R.lseg[main]] < MOTORWAY and node not in number:
            continue                                  # turning lanes of ordinary divided roads
        for q in legs:
            k = int(R.lseg[q])
            if not (R.link[k] and R.lout[q]) or float(R.lhead[q] @ d) < 0.5:
                continue
            h, m = (R.at(*walk(R, R.lseg[o], R.ls[o], R.lway[o], 60.0, ramp=o == q)[:2]) - R.nxy[node] for o in (q, on))
            left = m[0] * h[1] - m[1] * h[0] > 0
            says = R.says.get(k)
            lines = exit_lines(says.most_common(1)[0][0]) if says else []
            count["sign text mapped" if lines else "named after the road it leads to"] += 1
            lines = lines or leads_to(R, q)
            no = exit_number(number.get(node, {}), left)
            count["with a number" if no else "without a number"] += 1
            if lines or no:
                out.append(dict(node=node, main=main, on=on, ramp=q, left=left, number=no, lines=lines))
    return out, count


def exit_signs(R, exits):
    """Places the signs of every exit: half a mile ahead, before the ramp and where it splits off."""
    leaves = np.bincount(R.lnode, weights=R.link[R.lseg] & R.lout, minlength=R.nodes) > 0
    cand = []                                         # (sign, order, point, room it needs)
    signs = []

    def beside(sign, order, seg, s, way, left, wide):
        """Places next to the road, `way` is against the traffic there."""
        d = -R.heading(seg, s, way)
        side = right_of(d) * (-1 if left else 1)
        p = R.at(seg, s)
        for k, more in enumerate((2.4, 4.5)):
            cand.append((sign, order + k * 0.1, p + side * (R.half[seg] + wide / 2 + more), wide / 2 + 0.6, d, 0))
        cand.append((sign, order + 10, p + side * (R.half[seg] + 1.7), 0.9, d, OVERHEAD))

    for e in exits:
        q, left = e["main"], e["left"]
        seg, s, way = R.lseg[q], R.ls[q], R.lway[q]
        wide = max([len(t) for t in e["lines"]] + [6]) * 0.36 + 2.2
        ahead = walk(R, seg, s, way, 830.0, against=True)
        other = min([d for d, n in ahead[3] if leaves[n]], default=1e9)
        if e["lines"]:
            signs.append(dict(kind=ARROW | (LEFT if left else 0), number=e["number"], lines=e["lines"]))
            for order, dist in enumerate((130, 160, 105, 190, 80, 220, 55, 250)):
                if dist < other - 6:
                    w = walk(R, seg, s, way, dist, against=True)
                    if w[0] >= 0:
                        beside(len(signs) - 1, order, *w[:3], left, wide)
            if other > 830.0:
                signs.append(dict(kind=LEFT if left else 0, number=e["number"], lines=e["lines"][:2] + ["1/2 MILE"]))
                for order, dist in enumerate((800, 770, 830, 740, 710)):
                    w = walk(R, seg, s, way, dist, against=True)
                    if w[0] >= 0:
                        beside(len(signs) - 1, order, *w[:3], left, wide)
        if e["number"]:
            signs.append(dict(kind=GORE | ARROW | (LEFT if left else 0), number=e["number"], lines=[]))
            for order, dist in enumerate(range(20, 330, 6)):
                a = walk(R, R.lseg[e["ramp"]], R.ls[e["ramp"]], R.lway[e["ramp"]], dist, ramp=True)
                b = walk(R, R.lseg[e["on"]], R.ls[e["on"]], R.lway[e["on"]], dist)
                if a[0] < 0 or b[0] < 0:
                    break
                p, o = R.at(a[0], a[1]), R.at(b[0], b[1])
                gap = float(np.hypot(*(o - p)))
                room = gap - R.half[a[0]] - R.half[b[0]]
                if room > 4.0:
                    mid = p + (o - p) / gap * (R.half[a[0]] + room / 2)
                    cand.append((len(signs) - 1, order, mid, 1.7, R.heading(b[0], b[1], b[2]), 0))
                if room > 9.0:
                    break
    xy = np.array([c[2] for c in cand])
    pts = shapely.points(xy)
    room = np.full(len(cand), 99.0)
    lines = shapely.linestrings(R.xy, indices=R.vseg)
    p, k = shapely.STRtree(lines).query(pts, predicate="dwithin", distance=16.0)
    np.minimum.at(room, p, shapely.distance(pts[p], lines[k]) - R.half[k])
    near = np.zeros(len(cand), bool)
    near[shapely.STRtree(R.bridges).query(pts, predicate="dwithin", distance=KEEP_BRIDGE)[0]] = True
    best = {}
    for i, c in enumerate(cand):
        if room[i] >= c[3] and not near[i] and (c[0] not in best or c[1] < cand[best[c[0]]][1]):
            best[c[0]] = i
    count = collections.Counter()
    out = []
    for n, sign in enumerate(signs):
        what = "at the split" if sign["kind"] & GORE else "before the exit" if sign["kind"] & ARROW else "half a mile ahead"
        if n not in best:
            count[what + ", no room"] += 1
            continue
        c = cand[best[n]]
        count[what + (", over the road" if c[5] else "")] += 1
        out.append(dict(sign, kind=sign["kind"] | c[5], xy=c[2], d=c[4]))
    return out, count


# ---------------------------------------------------------------- clear of the roads

def step_aside(R, xy, keep):
    """Move points that stand on (or too close to) any road away from it."""
    lines = shapely.linestrings(R.xy, indices=R.vseg)
    tree = shapely.STRtree(lines)
    xy = xy.copy()
    for _ in range(3):
        pt = shapely.points(xy)
        p, s = tree.query(pt, predicate="dwithin", distance=12.0)
        near = shapely.shortest_line(lines[s], pt[p])
        co = shapely.get_coordinates(near).reshape(-1, 2, 2)
        away = co[:, 1] - co[:, 0]
        d = np.hypot(away[:, 0], away[:, 1])
        short = R.half[s] + keep - d
        bad = short > 0.02
        if not bad.any():
            break
        # The worst road first; the others get their turn in the next round.
        worst = np.lexsort((-short[bad], p[bad]))
        pb, first = np.unique(p[bad][worst], return_index=True)
        w = np.flatnonzero(bad)[worst][first]
        xy[pb] += away[w] / np.maximum(d[w], 1e-3)[:, None] * short[w][:, None]
    return xy, int(bad.sum())


# ---------------------------------------------------------------- output

def angle(d):
    return int(round(math.atan2(d[1], d[0]) / (2 * math.pi) * 256)) % 256


def pack_tile(R, i, j, posts, sites, exits) -> bytes:
    """One tile, little-endian. Positions are in 1/64 m from the tile's west / north edge, angles
    are of travel, 1/256 turn counter-clockwise from east, names count from 1 (0 = none).

      uint16 names, then for each: uint8 length, ASCII
      uint16 posts, then for each: uint16 u, uint16 v, uint8 kind (1 stop, 2 yield, 4 all way,
          8 not mapped but likely), uint8 travel angle, uint8 plates, each: uint16 name, uint8 angle
      uint16 lights, then for each: uint16 u, uint16 v, uint8 style (0 arms, 1 wires, 2 flashing),
          uint8 start in the cycle, uint8 poles, each: int16 cm east, int16 cm south;
          uint8 spans, each: uint8 pole, int16 cm east, int16 cm south (its other end), uint8 other
          pole (255 = an arm), uint8 travel angle, uint8 phase, uint16 street name, uint8 its place,
          uint8 heads, each: uint8 place along the span (1/255)
      uint16 exit signs, then for each: uint16 u, uint16 v, uint8 kind (1 on the left, 2 over the
          road, 4 where the ramp splits off, 8 with an arrow), uint8 travel angle, uint16 number,
          uint8 lines, each: uint16 text
    """
    x0, y1 = i * TILE, (j + 1) * TILE
    names, table = {}, []

    def name(k):
        if k == -1:
            return 0
        return word(R.names[k] if k >= 0 else R.root_name[-2 - k])

    def word(text):
        if not text:
            return 0
        if text not in names:
            names[text] = len(names) + 1
            table.append(text)
        return names[text]

    def spot(p):
        return [min(max(int(round(v * 64)), 0), 65535) for v in (p[0] - x0, y1 - p[1])]

    def cm(p):
        return [int(round(p[0] * 100)), int(round(-p[1] * 100))]

    body = [struct.pack("<H", len(posts))]
    for p in posts:
        body.append(struct.pack("<HHBBB", *spot(p["xy"]), p["kind"], angle(p["d"]), len(p["blades"])))
        for nm, d in p["blades"]:
            body.append(struct.pack("<HB", name(nm), angle(d)))
    body.append(struct.pack("<H", len(sites)))
    for s in sites:
        start = int(abs(s["c"][0] * 7 + s["c"][1] * 13)) % 60
        body.append(struct.pack("<HHBBB", *spot(s["c"]), s["style"] | (2 if s["flash"] else 0), start, len(s["poles"])))
        for p in s["poles"]:
            body.append(struct.pack("<hh", *cm(p)))
        body.append(struct.pack("<B", len(s["spans"])))
        for w in s["spans"]:
            body.append(struct.pack("<BhhBBBHBB", w["a"], *cm(w["end"]), w["b"] if w["b"] >= 0 else 255, angle(w["d"]),
                                    w["phase"], name(w["name"]), int(w["sign"] * 255), len(w["heads"])))
            body.append(bytes(int(min(max(t, 0.0), 1.0) * 255) for t in w["heads"]))
    body.append(struct.pack("<H", len(exits)))
    for e in exits:
        body.append(struct.pack("<HHBBHB", *spot(e["xy"]), e["kind"], angle(e["d"]), word(e["number"]), len(e["lines"])))
        body.extend(struct.pack("<H", word(t)) for t in e["lines"])
    head = [struct.pack("<H", len(table))] + [struct.pack("<B", len(t)) + t.encode("ascii") for t in table]
    return b"".join(head + body)


def write(R, out: Path, posts, sites, exits):
    """{ri}_{rj}.bin per region, gzipped: "MIS2", uint16 tiles, then for each uint8 i, uint8 j in
    the region, uint32 offset of its data from the start of the file."""
    tiles = collections.defaultdict(lambda: ([], [], []))
    for p in posts:
        tiles[int(p["xy"][0] // TILE), int(p["xy"][1] // TILE)][0].append(p)
    for s in sites:
        tiles[int(s["c"][0] // TILE), int(s["c"][1] // TILE)][1].append(s)
    for e in exits:
        tiles[int(e["xy"][0] // TILE), int(e["xy"][1] // TILE)][2].append(e)
    regions = collections.defaultdict(list)
    for (i, j), v in sorted(tiles.items()):
        regions[i // REGION, j // REGION].append((i % REGION, j % REGION, pack_tile(R, i, j, *v)))
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("*.bin"):
        old.unlink()
    total = 0
    for (ri, rj), items in regions.items():
        at = 6 + 6 * len(items)
        head = [b"MIS2", struct.pack("<H", len(items))]
        for i, j, data in items:
            head.append(struct.pack("<BBI", i, j, at))
            at += len(data)
        blob = gzip.compress(b"".join(head + [d for _, _, d in items]), 9, mtime=0)
        (out / f"{ri}_{rj}.bin").write_bytes(blob)
        total += len(blob)
    return len(regions), total


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    roads, points = fetch(a.cache)
    inside = sources.michigan_boundary(to_meters).buffer(1500.0).simplify(100.0)
    shapely.prepare(inside)
    R = Roads(roads, inside)
    del roads
    log(f"{len(R.cls)} roads, {R.nodes} connectors, {len(R.names) - 1} street names")
    posts, sites, exits = place(R, points, inside)
    log("%d files, %.1f MB" % ((lambda n, b: (n, b / 1e6))(*write(R, a.out, posts, sites, exits))))


def place(R, points, inside):
    g = shapely.from_wkb(points["geometry"].to_numpy(zero_copy_only=False))
    lon, lat = shapely.get_x(g), shapely.get_y(g)
    ok = shapely.contains_xy(inside, *TO_M.transform(lon, lat))
    cls = np.array(points["class"].to_pylist())[ok]
    tags = [dict(t or []) for t, o in zip(points["source_tags"].to_pylist(), ok) if o]
    hits = match_points(R, lon[ok], lat[ok])

    def of(c):
        at = np.flatnonzero(cls == c)
        return [hits[k] for k in at], [tags[k] for k in at]

    groups, alone = light_nodes(R, *of("traffic_signals"))
    lit = np.zeros(R.nodes, bool)
    for nodes, _ in groups:
        lit[nodes] = True
    rings = roundabouts(R)
    log(f"{len(groups)} junctions with lights, {len(alone)} lights between junctions, {len(rings)} roundabout entries")
    posts = Posts(R)
    for kind, c in ((STOP, "stop"), (YIELD, "give_way")):
        log(c, dict(mapped_signs(R, posts, kind, *of(c))))
    log("likely:", dict(likely_stops(R, posts, lit, rings)))
    log("all-way stops:", all_way(R, posts))
    sites = [s for s in (build_site(R, *g) for g in groups) if s] + [build_lone(R, *a) for a in alone]
    log("street corners, name posts:", name_posts(R, posts, lit))
    # Everything clear of every road.
    xy, moved = step_aside(R, np.array([p["xy"] for p in posts.items]), 0.7)
    for p, q in zip(posts.items, xy):
        p["xy"] = q
    pole = [(s, k) for s in sites for k in range(len(s["poles"]))]
    xy, _ = step_aside(R, np.array([s["c"] + s["poles"][k] for s, k in pole]), 0.9)
    for (s, k), q in zip(pole, xy):
        s["poles"][k] = q - s["c"]
        for w in s["spans"]:
            if w["b"] == k:
                w["end"] = s["poles"][k]
    log(f"{len(posts.items)} posts, {len(sites)} sets of lights")
    exits, count = find_exits(R, *of("motorway_junction"))
    log(f"{len(exits)} highway exits", dict(count))
    exits, count = exit_signs(R, exits)
    log("exit signs:", dict(count))
    return posts.items, sites, exits


if __name__ == "__main__":
    main()
