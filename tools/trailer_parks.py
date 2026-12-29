#!/usr/bin/env python3
"""Finds Michigan's trailer parks (mobile home parks) and where the homes in them stand, and puts homes on the lots the map leaves empty.

  python3 tools/trailer_parks.py --packs path/to/packs --cache cache/ --out game/data/trailer_parks

Which parks there are comes from three lists that each know only some of them: OpenStreetMap's outlines (land use "trailer park", through
Overture), Overture's places (businesses) and the mobile home parks of the Homeland Infrastructure Foundation (Oak Ridge National
Laboratory, from the census of 2010 and aerial pictures; public domain), the copy that FEMA serves. The two lists have only a point,
mostly at the entrance: what belongs to it are the narrow buildings that stand side by side along the roads behind it.

The homes are the map's own buildings, squared to the sizes such homes are made in. Then the park's roads are walked along on both sides, and wherever
there is room for a home, one is put there the way its neighbors stand. In a park of which the map has only the roads, all are.

The result is used on top of the map packs, which don't change. One file for each region of 32 x 32 tiles:
  {"parks": [{"n"       its name ("": the game makes one up)
              "x", "y"  where the rest is measured from (EPSG:3078, whole meters)
              "s"       [x, y, degrees] of the sign at the entrance, and which way it looks, or 0
              "m"       [x, y, degrees] of the mailboxes, or 0
              "h"       its homes, seven numbers each: x and y of the middle (decimeters), which way the front end looks (degrees),
                        length and width (feet), 1: the door is on the right side as one looks out of the front (+ 2: not on the map
                        before, + 4: its side looks at the road), and a number of its own}]}
A park is in the file of the region its x, y are in.
"""
from __future__ import annotations

import argparse
import json
import math
import multiprocessing
import pickle
import random
import re
import time
import urllib.parse
import urllib.request
import zipfile
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.parquet as pq
import shapely

import ground as land
import sources
from build_tiles import to_meters
from storage import Land

FOOT = 0.3048
BOX = (-90.5, 41.65, -82.1, 48.4)
HIFLD = "https://services.arcgis.com/XG15cJAlne2vxtgt/arcgis/rest/services/Mobile_Home_Parks_RAPT/FeatureServer/2/query"

IS_PARK = re.compile(r"mobile (home|est|manor|vill|court|park|city)|manufactured (hom|hous)|trailer (park|court|vill)|\bmhc\b|\bmhp\b", re.I)
NO_PARK = re.compile(r"golf|sales|suppl|repair|service|demoli|transport|certif|parts|access|store|dealer|insur|loan|financ|movers|moving|removal|health|hospital|neuro|oncolog|coach(ing|es motel)|women|clinic|"
                     r"campground|\brv\b|rentals?\b|realt|install|skirting|roof|remodel|purchas|buyer|cash|school|broker|real estate|oldsmobile|^yes! comm", re.I)
HOMES = {"", "house", "static_caravan", "detached", "residential", "bungalow", "cabin"}
MINOR = {"residential", "service", "unclassified", "living_street", "unknown", "track"}
MAJOR = {"motorway", "trunk", "primary", "secondary", "tertiary", "rail"}
WIDTHS = [(3.35, 10), (3.97, 12), (4.60, 14), (6.55, 16), (7.95, 24), (9.10, 28), (99.0, 32)]       # up to so many meters on the map: feet
USUAL = [(66, 14)] * 6 + [(70, 14)] * 4 + [(60, 14)] * 3 + [(60, 12)] * 3 + [(50, 10)] + [(76, 16)] * 4 + [(56, 28)] * 5 + [(52, 28)] * 2 + [(48, 24)] * 3
BESIDE = 5.2                  # meters between two homes side by side, at least: a car stands there
BEHIND = 2.4                  # and end to end
SETBACK = 4.2                 # from the edge of the road
MOST = {"SMALL (<50)": 28, "MEDIUM (51-100)": 80, "LARGE (>100)": 190}
ADDED, SIDEWAYS, RIGHT = 2, 4, 1


def log(*a):
    print(*a, flush=True)


# ------------------------------------------------------------------ the three lists

def overture(cache, name, theme, typ, cols, more=None):
    path = cache / f"trailer_{name}_{sources.OVERTURE_RELEASE}.parquet"
    if not path.exists():
        d = ds.dataset(f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}/theme={theme}/type={typ}/", filesystem=sources._s3(), format="parquet")
        f = (pc.field("bbox", "xmin") < BOX[2]) & (pc.field("bbox", "xmax") > BOX[0]) & (pc.field("bbox", "ymin") < BOX[3]) & (pc.field("bbox", "ymax") > BOX[1])
        pq.write_table(d.to_table(columns=cols, filter=f if more is None else f & more), path)
    return pq.read_table(path).to_pylist()


def parks_of_lists(cache):
    """([(name, outline)], [(source, name, how many homes at most, point)])"""
    outlines, points = [], []
    for x in overture(cache, "land_use", "base", "land_use", ["geometry", "names", "source_tags"], pc.field("class") == "residential"):
        tags = dict(x["source_tags"] or [])
        name = (x["names"] or {}).get("primary") or ""
        if (tags.get("residential") in ("trailer_park", "mobile") or IS_PARK.search(name)) and not re.search("golf", name, re.I):
            g = to_meters(shapely.from_wkb(x["geometry"]))
            for p in shapely.get_parts(g):
                if p.geom_type == "Polygon" and p.area > 1500:
                    outlines.append((name, shapely.make_valid(p)))
    path = cache / "trailer_hifld.json"
    if not path.exists():
        q = urllib.parse.urlencode({"where": "STATE='MI'", "outFields": "NAME,SIZE,TYPE,STATUS", "outSR": 4326, "f": "json", "resultRecordCount": 2000})
        path.write_bytes(urllib.request.urlopen(f"{HIFLD}?{q}", timeout=60).read())
    for f in json.loads(path.read_text())["features"]:
        a = f["attributes"]
        if a["TYPE"] != "RECREATIONAL VEHICLE PARK":
            points.append(("h", a["NAME"], MOST.get(a["SIZE"], 28), to_meters(shapely.Point(f["geometry"]["x"], f["geometry"]["y"]))))
    for x in overture(cache, "places", "places", "place", ["geometry", "names", "taxonomy", "confidence", "operating_status"]):
        name = (x["names"] or {}).get("primary") or ""
        listed = (x["taxonomy"] or {}).get("primary") == "mobile_home_park"
        if (listed or IS_PARK.search(name)) and not NO_PARK.search(name) and x["operating_status"] != "permanently_closed" and (x["confidence"] or 0) >= 0.5:
            points.append(("p", name, 28 if listed and x["confidence"] > 0.8 else 0, to_meters(shapely.from_wkb(x["geometry"]))))
    return outlines, points


SMALL = {"Of", "The", "And", "At", "On", "In"}


def said(name):
    """A name as people write it."""
    name = re.sub(r"\s+", " ", re.sub(r"\b(MHP|MHC|LLC|INC|L\.L\.C\.)\b\.?,?", "", name, flags=re.I)).strip(" ,-")
    if name.isupper():
        name = " ".join(w.capitalize() if w.capitalize() not in SMALL or k == 0 else w.lower() for k, w in enumerate(name.split()))
        name = re.sub(r"'S\b", "'s", re.sub(r"\bMc([a-z])", lambda m: "Mc" + m[1].upper(), name))
    return "" if name.lower() in ("mobile home park", "trailer park", "not available", "unnamed", "") or IS_PARK.fullmatch(name) else name[:46]


# ------------------------------------------------------------------ the map

def read_region(a):
    packs, r, tiles = a
    path = Path(packs) / f"r{r[0]}_{r[1]}.zip"
    if not path.exists():
        return [], [], []
    z = zipfile.ZipFile(path)
    there = set(z.namelist())
    b, l, on = [], [], []
    for i, j in tiles:
        if f"tiles/{i}_{j}.json" not in there:
            continue
        on.append((i, j))
        d = json.loads(z.read(f"tiles/{i}_{j}.json"))
        x0, y0 = i * 1000, (j + 1) * 1000
        for q in d.get("buildings", []):
            o = np.array(q["o"], float).reshape(-1, 2)
            if len(o) >= 3:
                b.append((q["c"], np.c_[x0 + o[:, 0], y0 - o[:, 1]]))
        for q in d.get("roads", []):
            p = np.array(q["p"], float).reshape(-1, 3)
            if len(p) > 1 and not q["c"].startswith("water"):
                l.append((q["c"], q["w"], "br" in q, np.c_[x0 + p[:, 0], y0 - p[:, 1]]))
    return b, l, on


class Map:
    """Buildings and roads near the parks, as the game has them."""

    def __init__(self, packs, tiles):
        by = defaultdict(list)
        for i, j in tiles:
            by[i // 32, j // 32].append((i, j))
        b, l, self.tiles = [], [], set()
        with ProcessPoolExecutor(4) as ex:
            for q in ex.map(read_region, [(str(packs), r, t) for r, t in sorted(by.items(), key=lambda a: (-len(a[1]), a[0]))]):
                b += q[0]
                l += q[1]
                self.tiles |= set(q[2])
        self.g = shapely.make_valid(np.array([shapely.Polygon(o) for _, o in b], dtype=object))
        self.cls = np.array([c for c, _ in b])
        self.area = shapely.area(self.g)
        self.tree = shapely.STRtree(self.g)
        box = shapely.oriented_envelope(self.g)
        ok = shapely.get_type_id(box) == 3
        c = np.zeros((len(box), 3, 2))
        c[ok] = shapely.get_coordinates(shapely.get_exterior_ring(box[ok])).reshape(-1, 5, 2)[:, :3]
        a, d = c[:, 1] - c[:, 0], c[:, 2] - c[:, 1]
        la, ld = np.hypot(*a.T), np.hypot(*d.T)
        far = np.where((la >= ld)[:, None], a, d)
        self.long, self.wide = np.maximum(la, ld), np.minimum(la, ld)
        self.way = np.degrees(np.arctan2(far[:, 1], far[:, 0])) % 180
        self.mid = shapely.get_coordinates(shapely.centroid(box))
        self.mids = shapely.STRtree(shapely.points(self.mid))
        named = np.isin(self.cls, list(HOMES))
        # What could be a mobile home, alone; and what looks like one for sure if others stand beside it the same way.
        self.home = ok & named & (self.area > 26) & (self.area < 300) & (self.long > 8.4) & (self.long < 31) & (self.wide > 2.6) & (self.wide < 13.5)
        self.slim = self.home & (self.long > 1.35 * self.wide) & (self.wide < 10.4) | ok & (self.cls == "static_caravan")
        self.lines = np.array([shapely.LineString(p) for *_, p in l], dtype=object)
        self.road = np.array([c for c, *_ in l])
        self.half = np.array([w / 2 for _, w, *_ in l])
        self.minor = np.isin(self.road, list(MINOR)) & ~np.array([br for _, _, br, _ in l])
        self.major = np.isin(self.road, list(MAJOR))
        self.drive = self.minor | self.major & (self.road != "rail")
        self.road_tree = shapely.STRtree(self.lines)

    def cut_off(self, a, b):
        """Is a main road (or a railway) between two places?"""
        return any(self.major[k] for k in self.road_tree.query(shapely.LineString([a, b]), "intersects"))


# ------------------------------------------------------------------ homes that belong together

def clusters(m):
    """Rows of mobile homes: [(numbers of the buildings, outline)]."""
    slim = np.flatnonzero(m.slim)
    a, b = m.mids.query(shapely.points(m.mid[slim]), "dwithin", 30.0)
    a = slim[a]
    keep = (a != b) & m.slim[b]
    a, b = a[keep], b[keep]
    d = np.hypot(*(m.mid[a] - m.mid[b]).T)
    turn = np.abs(m.way[a] - m.way[b]) % 180
    along = np.minimum(turn, 180 - turn) < 17
    # Side by side, not far apart.
    e = np.c_[np.cos(np.radians(m.way[a])), np.sin(np.radians(m.way[a]))]
    ahead = np.abs(((m.mid[b] - m.mid[a]) * e).sum(1))
    beside = along & (ahead < 0.6 * m.long[a]) & (d - (m.wide[a] + m.wide[b]) / 2 < 11.5)
    many = np.bincount(a[beside], minlength=len(m.g))
    sure = m.slim & ((many >= 1) | (m.cls == "static_caravan"))
    root = np.arange(len(m.g))

    def find(x):
        while root[x] != x:
            root[x] = root[root[x]]
            x = root[x]
        return x

    for p, q, k in zip(a, b, d):
        if p < q and sure[p] and sure[q] and find(p) != find(q) and (k < 13 or not m.cut_off(m.mid[p], m.mid[q])):
            root[find(p)] = find(q)
    groups = defaultdict(list)
    for k in np.flatnonzero(sure):
        groups[find(k)].append(int(k))
    out = []
    for g in groups.values():
        single = np.mean(m.wide[g] < 5.7)
        named = np.mean(m.cls[g] == "static_caravan")
        if len(g) < 4 or max(single, named) < 0.22 and np.mean(m.long[g] > 1.75 * m.wide[g]) < 0.45:
            continue
        out.append((g, zone_of(m.g[g]), named))
    return out


def zone_of(shapes, reach=17.0):
    z = shapely.buffer(shapely.union_all(shapely.buffer(shapes, reach, quad_segs=2)), -reach * 0.45, quad_segs=2)
    return shapely.union_all([shapely.Polygon(p.exterior) for p in shapely.get_parts(z)])


def network(m, pt, far=460.0):
    """The small roads one gets to from a place without using a main road, or [] if they go on and on."""
    near = [k for k in m.road_tree.query(pt, "dwithin", 75.0) if m.minor[k]]
    if not near:
        return []
    start = min(near, key=lambda k: shapely.distance(m.lines[k], pt))
    seen, look = {start}, [start]
    while look:
        k = look.pop()
        for q in m.road_tree.query(m.lines[k], "dwithin", 1.2):
            if q in seen or not m.minor[q]:
                continue
            if shapely.distance(m.lines[q], pt) > far:
                return []
            seen.add(q)
            look.append(q)
        if len(seen) > 160:
            return []
    return sorted(int(k) for k in seen)


# ------------------------------------------------------------------ homes

def rect(mid, way, long, wide):
    e = np.array([math.cos(math.radians(way)), math.sin(math.radians(way))])
    n = np.array([-e[1], e[0]])
    return shapely.Polygon([mid + e * a * long / 2 + n * b * wide / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])


def size_of(long, wide, area):
    """Length and width in feet, as they are made, of a home the map has measured from the air."""
    wide = min(wide, area / long / 0.96)
    w = next(f for most, f in WIDTHS if wide <= most)
    if w == 32 and long < 14:
        w = 28
    l = round(long / FOOT / 2) * 2
    lo, up = (32, 80) if w <= 16 else (max(36, w + 10), 80)
    return min(max(l, lo), up), w


def standing(m, g):
    """The homes the map has: [mid, way (long side), feet long, feet wide, number of the building]."""
    return [[m.mid[k], float(m.way[k]), *size_of(m.long[k], m.wide[k], m.area[k]), int(k)] for k in g]


def road_at(m, c, reach=45.0):
    """(where the nearest road is, its direction, its half width) seen from c, or None."""
    p = shapely.Point(c)
    best = None
    for k in m.road_tree.query(p, "dwithin", reach):
        if m.drive[k]:
            d = shapely.distance(m.lines[k], p) - m.half[k]
            if best is None or d < best[0]:
                best = (d, k)
    if best is None:
        return None
    line = m.lines[best[1]]
    s = shapely.line_locate_point(line, p)
    a, b = shapely.get_coordinates(shapely.line_interpolate_point(line, [max(s - 1.5, 0), min(s + 1.5, line.length)]))
    q = shapely.get_coordinates(shapely.line_interpolate_point(line, s))[0]
    return q, (b - a) / max(np.hypot(*(b - a)), 1e-6), m.half[best[1]]


def unit(deg):
    return np.array([math.cos(math.radians(deg)), math.sin(math.radians(deg))])


def turned(v, deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return np.array([v[0] * c - v[1] * s, v[0] * s + v[1] * c])


def habits(m, homes):
    """How the homes of a park stand to its road: (degrees between the road and their long side, from the road's edge to them)."""
    turn, back = [], []
    for c, way, l, w, _ in homes:
        r = road_at(m, c)
        if r is None:
            continue
        t = math.degrees(math.atan2(r[1][1], r[1][0]))
        a = (way - t) % 180
        turn.append(a)
        back.append(shapely.distance(rect(c, way, l * FOOT, w * FOOT), shapely.Point(r[0])) - r[2])
    if len(turn) < 5:
        return 90.0, SETBACK
    # Around 90: end on, maybe askew; around 0: along the road.
    askew = [a for a in turn if 50 < a < 130]
    way = 90.0 if len(askew) >= 0.35 * len(turn) else 0.0
    if way and np.std(askew) < 9:
        way = float(np.median(askew))
    return way, float(np.clip(np.median([b for b in back if b > 0] or [SETBACK]), 2.6, 7.5))


def filled(m, ground, zone, homes, roads, most, rng, keep_off):
    """Homes for the empty lots along the roads of a park."""
    way, back = habits(m, homes)
    sizes = [(h[2], h[3]) for h in homes if h[2] >= 40]
    if len(sizes) < 6:
        sizes = USUAL
    lines = shapely.get_parts(shapely.line_merge(shapely.union_all([shapely.intersection(m.lines[k], zone) for k in roads])))
    half = float(np.median(m.half[roads])) if roads else 3.0
    rects = [(rect(h[0], h[1], h[2] * FOOT, h[3] * FOOT), *h[0]) for h in homes]
    mine = {h[4] for h in homes}
    out = []
    shapely.prepare(zone)
    for line in sorted((q for q in lines if q.geom_type == "LineString" and q.length > 22), key=lambda q: -q.length):
        for side in (1, -1):
            s = 3.0
            size = rng.choice(sizes)
            misses = 0
            while s < line.length - 2 and len(out) < most:
                l, w = size[0] * FOOT, size[1] * FOOT
                a, b = shapely.get_coordinates(shapely.line_interpolate_point(line, [max(s - 2, 0), min(s + 2, line.length)]))
                t = (b - a) / max(np.hypot(*(b - a)), 1e-6)
                n = np.array([-t[1], t[0]]) * side
                deep = l if way > 45 else w
                lean = turned(t, way)
                if lean @ n < 0:
                    lean = -lean
                p = (a + b) / 2
                c = p + n * (half + back) + (lean if way > 45 else n) * deep / 2
                deg = math.degrees(math.atan2(lean[1], lean[0]))
                r = rect(c, deg, l, w)
                if stands_free(m, ground, zone, r, rect(c, deg, l + 2 * BEHIND, w + 2 * BESIDE), rects, mine, keep_off):
                    out.append([c, deg % 180, *size, -1])
                    rects.append((r, *c))
                    s += (w if way > 45 else l) + (BESIDE + 1.0 + 2.2 * rng.random() if way > 45 else BEHIND + 4)
                    size = rng.choice(sizes)
                    misses = 0
                else:
                    s += 1.2
                    misses += 1
                    if misses % 6 == 5:
                        size = min(rng.choice(sizes), rng.choice(sizes))
    return out


def stands_free(m, ground, zone, r, fat, rects, mine, keep_off):
    if not shapely.contains(zone, r):
        return False
    x, y = shapely.get_coordinates(r)[:4].mean(0)
    if any(abs(cx - x) < 30 and abs(cy - y) < 30 and shapely.intersects(q, fat) for q, cx, cy in rects):
        return False
    for k in m.tree.query(fat, "intersects"):
        if k not in mine:
            return False
    for k in m.road_tree.query(r, "dwithin", 9.0):
        if m.road[k] not in ("footway", "path", "sidewalk", "crosswalk", "steps", "cycleway") and shapely.distance(m.lines[k], r) < m.half[k] + 2.0:
            return False
        if shapely.distance(m.lines[k], r) < m.half[k] + 0.4:
            return False
    if len(keep_off.query(fat, "intersects")):
        return False
    pts = shapely.get_coordinates(r)[:4]
    pts = np.vstack([pts, pts.mean(0)])
    h = [ground.at(*p) for p in pts]
    if any(q is None for q in h) or max(h) - min(h) > 1.5:
        return False
    return all(ground.cover(*p) not in (land.WATER, land.WETLAND) for p in pts)


def facing(m, homes):
    """[x, y, degrees the front end looks, feet, feet, flags] of each home."""
    out = []
    rects = [rect(h[0], h[1], h[2] * FOOT, h[3] * FOOT) for h in homes]
    tree = shapely.STRtree(rects)
    for k, (c, way, l, w, own) in enumerate(homes):
        e = unit(way)
        flags = ADDED if own < 0 else 0
        r = road_at(m, c)
        to = (r[0] - c) if r is not None else e
        d = np.hypot(*to)
        to = to / d if d > 0.1 else e
        if abs(to @ e) >= 0.5:
            front = e if to @ e > 0 else -e
            # The door is on the left, where most homes are built to have it, unless there is no room for a car on that side.
            left = np.array([-front[1], front[0]])
            room = []
            for s in (left, -left):
                strip = rect(c + s * (w * FOOT / 2 + 3.2), way, l * FOOT * 0.8, 6.0)
                near = [shapely.distance(rects[q], rects[k]) for q in tree.query(strip, "intersects") if q != k]
                room.append(min(near, default=6.0))
            if room[0] < 3.0 and room[1] > room[0] + 0.8:
                flags |= RIGHT
        else:
            front = e
            flags |= SIDEWAYS
            if np.array([-e[1], e[0]]) @ to < 0:
                flags |= RIGHT
        out.append([c[0], c[1], math.degrees(math.atan2(front[1], front[0])) % 360, l, w, flags])
    return out


def entrance(m, zone, roads, homes):
    """The sign and the mailboxes, where a road of the park comes from a public one: ([x, y, degrees], [x, y, degrees]) or (0, 0)."""
    best, least = None, 1e9
    mine = set(roads)
    rects = shapely.STRtree([rect(h[0], h[1], h[2] * FOOT, h[3] * FOOT) for h in homes])
    middle = zone.centroid
    for k in roads:
        line = m.lines[k]
        for end, inward in ((0.0, 1.0), (line.length, -1.0)):
            p = shapely.line_interpolate_point(line, end)
            for q in m.road_tree.query(p, "dwithin", 1.5):
                if int(q) in mine or not m.drive[q] or m.minor[q] and m.road[q] == "service":
                    continue
                cost = shapely.distance(p, zone) + 0.05 * shapely.distance(p, middle) + (0 if m.major[q] else 60)
                if cost < least:
                    least, best = cost, (line, end, inward, m.half[q], m.half[k])
    if best is None or least > 330:
        return 0, 0
    line, end, inward, across, half = best

    def spot(ins, off, r):
        for along in ins:
            s = end + inward * (across + along)
            if not 1.0 < s < line.length - 1.0:
                continue
            a, b = shapely.get_coordinates(shapely.line_interpolate_point(line, [s - inward, s + inward]))
            t = (b - a) / max(np.hypot(*(b - a)), 1e-6)
            for side in (-1.0, 1.0):              # to the right of whoever drives in, first
                n = np.array([-t[1], t[0]]) * side
                c = (a + b) / 2 + n * (half + off)
                pt = shapely.Point(c)
                if len(m.tree.query(pt, "dwithin", r)) or len(rects.query(pt, "dwithin", r + 0.5)) or any(shapely.distance(m.lines[q], pt) < m.half[q] + r * 0.6 for q in m.road_tree.query(pt, "dwithin", 9.0)):
                    continue
                yield c, t, n
        return

    sign = next(spot((5, 7, 9, 12, 16, 21, 27), 3.0, 2.0), None)
    mail = next((q for q in spot((22, 26, 31, 37, 45, 55, 14), 2.3, 1.8) if sign is None or np.hypot(*(q[0] - sign[0])) > 7), None)
    out = []
    for q, v in ((sign, sign and -sign[1]), (mail, mail and -mail[2])):
        out.append(0 if q is None else [*q[0], math.degrees(math.atan2(v[1], v[0])) % 360])
    return tuple(out)


# ------------------------------------------------------------------ all of it

def taken(out_dir):
    """What other places of the game stand on: no homes there."""
    data = Path(__file__).resolve().parent.parent / "game/data"
    r = []
    for s in json.loads((data / "storage.json").read_text())["sites"]:
        r += [rect(np.array([s["x"] + b[0], s["y"] + b[1]]), b[2], b[3], b[4]) for b in s["b"]]
    return shapely.STRtree(r)


WORK = ()


def settle(n):
    """One park: (what goes into the file, what was counted)."""
    m, ground, keep_off, parks = WORK
    p, sums = parks[n], Counter()
    c = p["zone"].centroid
    rng = random.Random(f"{c.x:.0f} {c.y:.0f}")
    roads = sorted(int(k) for k in m.road_tree.query(p["zone"], "intersects") if m.minor[k] and shapely.intersection(m.lines[k], p["zone"]).length > 8)
    homes = standing(m, p["g"])
    # (Squared to the usual sizes, two may get in each other's way. Then the smaller one stays what it was.)
    homes.sort(key=lambda h: -h[2] * h[3])
    ok, rects = [], []
    for h in homes:
        r = rect(h[0], h[1], h[2] * FOOT, h[3] * FOOT)
        if not any(abs(cx - h[0][0]) < 30 and abs(cy - h[0][1]) < 30 and shapely.distance(q, r) < 0.9 for q, cx, cy in rects) and not len(keep_off.query(r, "intersects")):
            ok.append(h)
            rects.append((r, *h[0]))
    sums["left as they were"] += len(homes) - len(ok)
    zone = shapely.buffer(p["zone"], 1.0) if p["how"] == "outline" else p["zone"]
    added = filled(m, ground, zone, ok, roads, p["most"], rng, keep_off) if roads else []
    allof = ok + added
    if len(allof) < 3:
        return None, Counter({"parks left out": 1})
    x, y = round(c.x), round(c.y)
    names = sorted((q for q in p["names"] if said(q[2]) and not NO_PARK.search(q[2])))
    name = said(p["name"]) or (said(names[0][2]) if names else "")
    sign, mail = entrance(m, p["zone"], roads, allof)

    def rel(q):
        return 0 if q == 0 else [round(q[0] - x, 1), round(q[1] - y, 1), round(q[2])]

    flat = []
    for h in facing(m, allof):
        flat += [round((h[0] - x) * 10), round((h[1] - y) * 10), round(h[2]) % 360, h[3], h[4], h[5], rng.randrange(1000)]
    sums.update({"parks": 1, p["how"]: 1, "on the map": len(ok), "added": len(added), "signs": int(sign != 0)})
    return {"n": name, "x": x, "y": y, "s": rel(sign), "m": rel(mail), "h": flat, "how": p["how"], "was": len(ok), "new": len(added)}, sums


def make(packs, cache, only=None):
    t0 = time.time()
    outlines, points = parks_of_lists(cache)
    tiles = set()
    for box, more in [(p.bounds, 160) for _, p in outlines] + [(q[3].bounds, 620) for q in points]:
        tiles |= {(i, j) for i in range(int((box[0] - more) // 1000), int((box[2] + more) // 1000) + 1) for j in range(int((box[1] - more) // 1000), int((box[3] + more) // 1000) + 1)}
    m = Map(packs, tiles)
    log(f"{len(outlines)} outlines, {len(points)} listings, {len(m.g)} buildings on {len(m.tiles)} tiles, {time.time() - t0:.0f} s")
    here = lambda p: (int(p.x // 1000), int(p.y // 1000)) in m.tiles
    outlines = [o for o in outlines if here(o[1].centroid)]
    points = [p for p in points if here(p[3])]
    ground, keep_off = Land(packs), taken(packs)

    # An outline twice, or one in another?
    outlines.sort(key=lambda o: -o[1].area)
    kept = []
    for name, p in outlines:
        q = next((k for k in kept if shapely.intersection(k["zone"], p).area > 0.5 * p.area), None)
        if q is None:
            kept.append({"zone": p, "name": name, "most": 10 ** 6, "how": "outline", "g": [], "names": []})
        else:
            q["name"] = q["name"] or name
    parks = kept
    used = set()
    tree = shapely.STRtree([p["zone"] for p in parks])
    for p in parks:
        p["g"] = [int(k) for k in m.mids.query(p["zone"], "contains") if m.home[k]]
        used |= set(p["g"])

    groups = [(g, z, named) for g, z, named in clusters(m) if sum(k in used for k in g) < 0.3 * len(g)]
    log(f"{len(parks)} outlines in Michigan, {len(groups)} other groups of such homes, {time.time() - t0:.0f} s")
    gtree = shapely.STRtree([g[1] for g in groups])
    of_group, why = {}, Counter()
    for n, g in enumerate(groups):
        if g[2] > 0.3:
            of_group[n] = {"zone": g[1], "name": "", "most": 10 ** 6, "how": "group", "g": [k for k in g[0] if k not in used], "names": [], "up": {}}
    lost = []
    for src, name, most, pt in points:
        near = [(shapely.distance(parks[k]["zone"], pt), k) for k in tree.query(pt, "dwithin", 260.0)]
        found = [(shapely.distance(groups[k][1], pt), k) for k in gtree.query(pt, "dwithin", 330.0)]
        if near and (not found or min(near)[0] <= min(found)[0] + 15):
            parks[min(near)[1]]["names"].append((src != "p", min(near)[0], name))
            why["in an outline"] += 1
        elif found:
            n = min(found)[1]
            if n not in of_group:
                g = groups[n]
                of_group[n] = {"zone": g[1], "name": "", "most": 10 ** 6, "how": "group", "g": [k for k in g[0] if k not in used], "names": [], "up": {}}
            of_group[n]["names"].append((src != "p", min(found)[0], name))
            of_group[n]["up"][name] = max(of_group[n]["up"].get(name, 0), {28: 60, 80: 130, 190: 700}.get(most, 0) if src == "h" else 100)
            why["a group"] += 1
        else:
            lost.append((src, name, most, pt))
    # The rows over the next road of the park are often groups of their own.
    kin = [(np.median(m.long[g[0]]), np.median(m.wide[g[0]]), np.mean(m.wide[g[0]] < 5.7), g[2]) for g in groups]
    for n in sorted(of_group, key=lambda n: -len(groups[n][0])):
        p = of_group[n]
        most = max([p["up"].get(q[2], 0) for q in p["names"]] + [60])
        have, look = len(p["g"]), [n]
        while look:
            k = look.pop(0)
            for q in sorted(gtree.query(groups[k][1], "dwithin", 24.0), key=lambda q: shapely.distance(groups[k][1], groups[q][1])):
                a, b = kin[n], kin[q]
                if q in of_group or have + len(groups[q][0]) > most or abs(a[0] - b[0]) > 0.25 * a[0] or a[2] > 0.3 and b[2] < 0.12 and b[3] < 0.3:
                    continue
                near = shapely.shortest_line(groups[k][1], groups[q][1])
                if near.length > 0.1 and m.cut_off(*shapely.get_coordinates(near)):
                    continue
                of_group[q] = p
                p["zone"] = shapely.union_all([p["zone"], groups[q][1]])
                p["g"] += [x for x in groups[q][0] if x not in used]
                have += len(groups[q][0])
                why["rows over the road"] += 1
                look.append(q)
    whole = {id(p): p for p in of_group.values()}
    # And whoever stands askew or alone beside them, up to the size the park is said to have.
    full = m.area / np.maximum(m.long * m.wide, 1.0)
    for p in whole.values():
        g = list(p["g"])
        if len(g) < 6:
            continue
        most = max([p["up"].get(q[2], 0) for q in p["names"]] + [60])
        most = max(most, min(2 * len(g), 700))
        usual, mine, look = np.median(m.long[g]), set(g), list(g)
        while look and len(mine) < 1200:
            k = look.pop(0)
            tight = len(mine) >= most                  # (beyond that only long narrow ones close to one another: nobody builds houses so)
            for q in m.mids.query(shapely.Point(m.mid[k]), "dwithin", 36.0):
                if q in mine or q in used or not m.home[q] or full[q] < 0.84 or m.wide[q] > 10.4 or m.long[q] < 1.32 * m.wide[q] or abs(m.long[q] - usual) > 0.32 * usual:
                    continue
                far = np.hypot(*(m.mid[q] - m.mid[k]))
                if tight and (m.wide[q] > 9.0 or m.long[q] < 1.75 * m.wide[q] or far > 18 and abs(m.wide[q] - m.wide[k]) > 1.5):
                    continue
                if far > 17 and m.cut_off(m.mid[k], m.mid[q]):
                    continue
                mine.add(int(q))
                look.append(int(q))
        if len(mine) > len(g):
            why["beside them"] += len(mine) - len(g)
            p["g"] = sorted(mine)
            p["zone"] = shapely.union_all([p["zone"], zone_of(m.g[p["g"]])])
        used |= mine
    # One nobody has a name for that grew into another is a part of it.
    whose = {k: p for p in whole.values() for k in p["g"]}
    for p in sorted(whole.values(), key=lambda p: len(p["g"])):
        if p["names"]:
            continue
        beside = Counter()
        for k in p["g"]:
            for q in m.mids.query(shapely.Point(m.mid[k]), "dwithin", 30.0):
                o = whose.get(int(q))
                if o is not None and o is not p and not m.cut_off(m.mid[k], m.mid[q]):
                    beside[id(o)] += 1
        if beside and beside.most_common(1)[0][1] >= 4:
            o = whole[beside.most_common(1)[0][0]]
            if len(o["g"]) + len(p["g"]) > 1300:
                continue
            o["g"] = sorted(set(o["g"]) | set(p["g"]))
            o["zone"] = shapely.union_all([o["zone"], p["zone"]])
            whose.update({k: o for k in p["g"]})
            del whole[id(p)]
            why["parts of others"] += 1
    parks += whole.values()
    # What stands between the homes of a group belongs to it.
    for p in whole.values():
        p["g"] = sorted(set(p["g"]) | {int(k) for k in m.mids.query(p["zone"], "contains") if m.home[k] and m.wide[k] < (12.6 if len(p["g"]) > 9 else 10.4) and k not in used})
        used |= set(p["g"])

    # Those the map has only roads of.
    for src, name, most, pt in sorted(lost, key=lambda q: -q[2]):
        if most == 0:
            why["no sign of one"] += 1
            continue
        if any(shapely.distance(p["zone"], pt) < 150 for p in parks if p["how"] == "roads"):
            why["the same again"] += 1
            continue
        roads = network(m, pt)
        length = sum(m.lines[k].length for k in roads)
        if length < 60:
            why["no roads of its own"] += 1
            continue
        zone = shapely.union_all(shapely.buffer(m.lines[roads], 34.0, quad_segs=2))
        there = [k for k in m.mids.query(zone, "contains")]
        houses = [k for k in there if m.area[k] > 60]
        if len(houses) > 0.012 * length + 1:
            why["something else is there"] += 1
            continue
        parks.append({"zone": zone, "name": "", "most": most, "how": "roads", "g": [int(k) for k in there if m.slim[k] and k not in used], "names": [(src != "p", 0, name)]})
        used |= set(parks[-1]["g"])
        why["only roads"] += 1
    log("listings:", dict(why), f"{time.time() - t0:.0f} s")

    if only:
        parks = [p for p in parks if any(re.search(only, q or "", re.I) for q in [p["name"]] + [x[2] for x in p["names"]])]
    global WORK
    WORK = (m, ground, keep_off, parks)
    out, sums = [], Counter()
    order = sorted(range(len(parks)), key=lambda n: -parks[n]["zone"].area)
    with ProcessPoolExecutor(4, mp_context=multiprocessing.get_context("fork")) as ex:
        for q, more in ex.map(settle, order, chunksize=4):
            sums.update(more)
            if q:
                out.append(q)
    log(dict(sums), f"{time.time() - t0:.0f} s")
    return out, m


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", help="parks with this in their name, to try things out")
    ap.add_argument("--debug", type=Path, help="a pickle with everything, for pictures")
    a = ap.parse_args()
    a.cache.mkdir(parents=True, exist_ok=True)
    parks, m = make(a.packs, a.cache, a.only)
    if a.debug:
        a.debug.write_bytes(pickle.dumps(parks))
    by = defaultdict(list)
    for p in sorted(parks, key=lambda p: (p["x"], p["y"])):
        by[p["x"] // 32000, p["y"] // 32000].append({k: p[k] for k in ("n", "x", "y", "s", "m", "h")})
    if a.only:
        return
    a.out.mkdir(parents=True, exist_ok=True)
    for f in a.out.glob("*.json"):
        f.unlink()
    for (i, j), q in by.items():
        (a.out / f"{i}_{j}.json").write_text(json.dumps({"parks": q}, ensure_ascii=False, separators=(",", ":")))
    log(len(by), "files,", sum(f.stat().st_size for f in a.out.glob("*.json")) // 1000, "KB")


if __name__ == "__main__":
    main()
