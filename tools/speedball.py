#!/usr/bin/env python3
"""Finds every Speedway in Michigan, so that the game can turn it into a Speedball gas station.

  python3 -I tools/speedball.py --out game/data/speedball.json

A station counts if the chain's own store list (AllThePlaces, by way of Overture's places) or a
building or canopy named in OpenStreetMap has it, or if a bank or Western Union lists a machine there
too: everything else called Speedway is an old listing or a racetrack. The building is the one a cashier could work in; the canopy over the pumps is taken
from the map if it is there and laid out between the building and the road if not.

  {"stores": [[x, y, sign, front, {"canopies": [...], "build": [...]}], ...], "pads": [...]}
    x, y      a point in the building (EPSG:3078, meters)
    sign      [x, y, direction of the road there in degrees, 1 if tall for a highway] or 0
    front     the way the front with the doors faces, degrees
    canopies  [[x, y, direction of the long side in degrees, length, width], ...]
    build     only if the map lacks the building: its corners [x0, y0, x1, y1, ...]
  pads as in tools/allmart.py, from tools/speedball_pads.json.
"""
from __future__ import annotations

import argparse
import json
import math
import re
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import shapely
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mcfatface as mf  # noqa: E402
import sources  # noqa: E402
from build_tiles import TO_LL, TO_M, to_meters  # noqa: E402

NAME = re.compile(r"^(7-eleven ?/ ?)?speedway( gas( station)?)?( ?#? ?\d+)?$", re.I)
MACHINE = re.compile(r"^atm speedway( ?#? ?\d+)?$", re.I)
ROOFS = {"roof", "canopy", "carport"}
APART = 110.0                 # listings closer together than this are one station
STORE = (75.0, 900.0)         # m2
CANOPY = (45.0, 900.0)
log = mf.log


def listings(places, named, inside):
    """[(x, y, "site" / "map" / "place" / "machine", address)]"""
    out = []
    for p in places.to_pylist():
        name = p["names"]["primary"].strip()
        machine = bool(MACHINE.match(name)) or p["basic_category"] in ("atm", "financial_service")
        if not (NAME.match(name) or machine) or p["operating_status"] == "permanently_closed":
            continue
        g = shapely.from_wkb(p["geometry"])
        xy = TO_M.transform(g.x, g.y)
        if shapely.contains_xy(inside, *xy):
            a = (p["addresses"] or [{}])[0]
            site = any(s["dataset"] == "AllThePlaces" for s in p["sources"])
            out.append((*xy, "machine" if machine else "site" if site else "place", f"{a.get('freeform')}, {a.get('locality')}"))
    for b in named.to_pylist():
        c = to_meters(shapely.from_wkb(b["geometry"])).representative_point()
        if NAME.match(b["names"]["primary"].strip()) and shapely.contains_xy(inside, c.x, c.y):
            out.append((c.x, c.y, "map", "OpenStreetMap"))
    return out


def box(g):
    """[middle, direction of the long side, length, width] of the rectangle round a shape."""
    c = np.array(list(shapely.oriented_envelope(g).exterior.coords)[:4])
    a, b = c[1] - c[0], c[2] - c[1]
    if np.hypot(*a) < np.hypot(*b):
        a, b = b, a
    return c.mean(0), a / np.hypot(*a), np.hypot(*a), np.hypot(*b)


def beside(canopy, g):
    """The rectangle of a canopy that is wider by the pumps than at the store, without what lies over the store."""
    m, e, long, wide = canopy
    n = np.array([-e[1], e[0]])
    x0, x1, y0, y1 = -long / 2, long / 2, -wide / 2, wide / 2
    c = np.array(shapely.centroid(g).coords[0]) - m
    wall = g.buffer(0.4)
    across = abs(c @ n) / wide >= abs(c @ e) / long
    while shapely.Polygon([m + e * x + n * y for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]).intersects(wall):
        if across and c @ n > 0:
            y1 -= 0.25
        elif across:
            y0 += 0.25
        elif c @ e > 0:
            x1 -= 0.25
        else:
            x0 += 0.25
        if x1 - x0 < 6 or y1 - y0 < 5:
            return None
    m = m + e * (x0 + x1) / 2 + n * (y0 + y1) / 2
    return (m, e, x1 - x0, y1 - y0) if x1 - x0 >= y1 - y0 else (m, n, y1 - y0, x1 - x0)


def nearest_road(town, pt):
    k = town.main_road(pt, 160.0)
    return k, (shapely.distance(town.lines[k], pt) if k >= 0 else 60.0)


def station(town, pt, used):
    """(index of the store's building or -1, indices of the canopies)"""
    near = [i for i in town.tree.query(pt, "dwithin", 75.0) if i not in used]
    ours = lambda i: bool(NAME.match(town.name[i]))
    roofs = [i for i in near if town.cls[i] in ROOFS and CANOPY[0] < town.area[i] < CANOPY[1]]
    best, least = -1, 1e9
    halls = []
    for i in near:
        if town.cls[i] in mf.NO_HOME | ROOFS or not STORE[0] < town.area[i] < STORE[1] or (town.name[i] and not ours(i)):
            continue
        d = shapely.distance(town.g[i], pt)
        halls.append(i)
        close = min((shapely.distance(town.g[i], town.g[r]) for r in roofs), default=20.0)
        score = d + 0.8 * max(0.0, close - 12.0) + (0 if 130 < town.area[i] < 520 else 12) - (70 if ours(i) else 0) \
            - (15 if town.cls[i] in ("retail", "commercial") else 0)
        if score < least and (d < 55 or ours(i)):
            best, least = i, score
    if best < 0:
        return -1, [r for r in roofs if shapely.distance(town.g[r], pt) < 45]
    # Seen from the air a canopy looks like a building: of two without a class the one by the road is it.
    if not roofs and not town.cls[best]:
        for i in halls:
            if i == best or town.cls[i] or town.name[i] or shapely.distance(town.g[i], town.g[best]) > 26 or shapely.distance(town.g[i], pt) > 40:
                continue
            if shapely.distance(town.g[i], town.g[best]) < 3:
                continue
            _, di = nearest_road(town, shapely.centroid(town.g[i]))
            _, db = nearest_road(town, shapely.centroid(town.g[best]))
            best, other = (best, i) if di < db else (i, best)
            roofs = [other]
            break
    return best, [r for r in roofs if r != best and shapely.distance(town.g[r], town.g[best]) < 45]


def lay_canopy(town, g, own, k):
    """A canopy between a store and the road: [x, y, degrees, length, width] or None."""
    mid, e, length, width = box(g)
    n = np.array([-e[1], e[0]])
    ways = [(n, length, width), (-n, length, width), (e, width, length), (-e, width, length)]
    c = np.array([mid[0], mid[1]])
    if k >= 0:
        q = town.lines[k].interpolate(town.lines[k].project(shapely.Point(c)))
        to = np.array([q.x, q.y]) - c
        to = to / max(np.hypot(*to), 1e-6)
    else:
        to = n
    best, most = None, -1e9
    for way, front, deep in ways:
        side = np.array([-way[1], way[0]])
        for long, wide in ((26.0, 8.0), (20.0, 7.5), (14.0, 7.0), (9.0, 7.0)):
            for gap in (11.0, 9.0, 13.0, 16.0, 20.0, 7.5):
                for off in (0.0, 5.0, -5.0, 11.0, -11.0):
                    m = c + way * (deep / 2 + gap + wide / 2) + side * off
                    r = shapely.Polygon([m + side * long / 2 + way * wide / 2, m - side * long / 2 + way * wide / 2,
                                         m - side * long / 2 - way * wide / 2, m + side * long / 2 - way * wide / 2])
                    if clear(town, r.buffer(2.2), own):
                        worth = 2.0 * way @ to + long / 14.0 + 0.3 * front / max(length, 1.0) - abs(gap - 11.0) / 14.0 - abs(off) / 30.0
                        if worth > most:
                            best, most = (m, side, long, wide), worth
    if best is None:
        return None
    m, side, long, wide = best
    return [round(float(m[0]), 1), round(float(m[1]), 1), round(math.degrees(math.atan2(side[1], side[0])), 1), long, wide]


def clear(town, shape, own):
    """No other building there and no road but the station's own lanes."""
    if any(i not in own for i in town.tree.query(shape, "intersects")):
        return False
    return not any(town.roads[k][0] != "service" and shapely.distance(town.lines[k], shape) < town.half[k] + 1.5
                   for k in town.road_tree.query(shape, "dwithin", 25.0))


def new_store(town, pt, roofs):
    """Where the map has no building: 16 x 11 m, away from the road, behind the canopy if there is one."""
    k = town.main_road(pt, 200.0)
    if k < 0:
        return None
    c = np.array([pt.x, pt.y])
    if roofs:
        mid, e, _, wide = box(town.g[roofs[0]])
        c = np.array(mid)
    q = town.lines[k].interpolate(town.lines[k].project(shapely.Point(c)))
    away = c - np.array([q.x, q.y])
    if roofs:
        n = np.array([-e[1], e[0]])
        n = n if n @ away > 0 else -n
        tries = [(e, n * s, wide / 2 + 5.5 + gap, off) for s in (1, -1) for gap in (10, 13, 8, 17) for off in (0, 6, -6, 12, -12)] + \
                [(n, e * s, box(town.g[roofs[0]])[2] / 2 + 5.5 + gap, off) for s in (1, -1) for gap in (8, 12) for off in (0, 6, -6)]
    else:
        n = away / max(np.hypot(*away), 1e-6)
        e = np.array([-n[1], n[0]])
        tries = [(e, n, float(v), float(u)) for u, v in sorted(((u, v) for u in range(-30, 31, 6) for v in range(-24, 31, 6)), key=lambda s: math.hypot(*s))]
    for e_, n_, far, off in tries:
        m = c + n_ * far + e_ * off
        r = shapely.Polygon([m + e_ * 8 - n_ * 5.5, m - e_ * 8 - n_ * 5.5, m - e_ * 8 + n_ * 5.5, m + e_ * 8 + n_ * 5.5])
        if town.clear(r.buffer(1.5), 0.5):
            return r
    return None


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()

    def cached(name, make):
        return mf.cached(a.cache, name, make, "speedball")

    with ThreadPoolExecutor(3) as ex:
        places = ex.submit(cached, "places", lambda: mf.by_name("places", "place", [
            "geometry", "names", "basic_category", "confidence", "brand", "addresses", "operating_status", "sources"], "(?i)speedway"))
        named = ex.submit(cached, "named", lambda: mf.by_name("buildings", "building", ["geometry", "names", "class"], "(?i)speedway"))
        inside = ex.submit(sources.michigan_boundary, to_meters)
        places, named, inside = places.result(), named.result(), inside.result()
    shapely.prepare(inside)
    found = listings(places, named, inside)
    at = np.array([f[:2] for f in found])
    tree = cKDTree(at)
    n, group = connected_components(tree.sparse_distance_matrix(tree, APART))
    stations = []
    old = []
    for g in range(n):
        list_ = [found[i] for i in np.flatnonzero(group == g)]
        kinds = {f[2] for f in list_}
        (stations if kinds & {"site", "map"} or {"place", "machine"} <= kinds else old).append(list_)
    log(f"{len(found)} listings: {len(stations)} stations, {len(old)} places only in old listings")
    for l in old:
        log("  old listing:", l[0][3])
    lonlat = np.array([TO_LL.transform(*l[0][:2]) for l in stations + old])
    with ThreadPoolExecutor(2) as ex:
        buildings = ex.submit(cached, "buildings", lambda: mf.near("buildings", "building", ["geometry", "class", "names"], lonlat))
        roads = ex.submit(cached, "roads", lambda: mf.near("transportation", "segment", [
            "geometry", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat))
        town = mf.Town(buildings.result(), roads.result())
    log(f"{len(town.g)} buildings, {len(town.lines)} roads around them")

    out, why, used = [], Counter(), set()
    for list_ in stations:
        # The listing nearest to a building of the map, else the chain's own.
        sure = sorted(list_, key=lambda f: ["map", "site", "place", "machine"].index(f[2]))
        pt = shapely.Point(sure[0][:2])
        where = next((f[3] for f in list_ if f[2] != "map"), "?")
        i, roofs = station(town, pt, used)
        extra = {}
        if i >= 0:
            g = town.g[i]
            used.add(i)
        else:
            g = new_store(town, pt, roofs)
            if g is None:
                why["no room for a building"] += 1
                log("  no building and no room:", where)
                continue
            extra["build"] = [round(float(v), 1) for q in list(g.exterior.coords)[:4] for v in q]
            why["new building"] += 1
            log("  new building:", where, "behind the canopy" if roofs else "")
        used.update(roofs)
        canopies = []
        for r in roofs:
            c = beside(box(town.g[r]), g)
            if c:
                mid, e, long, wide = c
                canopies.append([round(float(mid[0]), 1), round(float(mid[1]), 1), round(math.degrees(math.atan2(e[1], e[0])), 1), round(float(long), 1), round(float(wide), 1)])
        why["canopy from the map" if canopies else "canopy laid out"] += 1
        centre = shapely.centroid(g)
        k, _ = nearest_road(town, centre)
        if not canopies:
            c = lay_canopy(town, g, {i}, k)
            if c is None:
                why["no room for a canopy"] += 1
                log("  no room for a canopy:", where, round(shapely.area(g)), "m2")
            else:
                canopies = [c]
        extra["canopies"] = canopies
        if canopies:
            big = max(canopies, key=lambda c: c[3] * c[4])
            to = (big[0] - centre.x, big[1] - centre.y)
        elif k >= 0:
            q = town.lines[k].interpolate(town.lines[k].project(centre))
            to = (q.x - centre.x, q.y - centre.y)
        else:
            to = (1.0, 0.0)
        p = g.representative_point()
        out.append([round(p.x, 1), round(p.y, 1), town.sign(g, i, 160.0), round(math.degrees(math.atan2(to[1], to[0])), 1), extra])
        if shapely.area(g) > 520 or shapely.area(g) < 110:
            log("  ", round(shapely.area(g)), "m2", where, town.name[i] if i >= 0 else "")
    out.sort(key=lambda s: s[:2])
    file = Path(__file__).with_name("speedball_pads.json")
    pads = json.loads(file.read_text()) if file.exists() else []
    lines = lambda rows: "[\n" + ",\n".join(json.dumps(r, separators=(",", ":")) for r in rows) + "\n]"
    a.out.write_text('{"stores": ' + lines(out) + ',\n"pads": ' + lines(pads) + "}\n")
    log(dict(why))
    log(f"{len(out)} stations, {sum(s[2] != 0 for s in out)} with a sign at the road, {sum(len(s[4]['canopies']) for s in out)} canopies")


if __name__ == "__main__":
    main()
