#!/usr/bin/env python3
"""Finds every Walmart in Michigan, so that the game can turn it into an All-Mart, or every Meijer,
which becomes a Weijer.

  python3 -I tools/allmart.py --out game/data/allmart.json
  python3 -I tools/allmart.py --chain weijer --out game/data/weijer.json

Like tools/mcfatface.py: Overture's places (the store and the counters listed inside it: pharmacy,
bakery, tire shop ...) and the buildings that carry the name in OpenStreetMap, matched to the
footprint they are in. Sam's Clubs, distribution centers, gas stations and closed stores are left out.

  {"stores": [[x, y, sign, front, cut], ...], "pads": [...]}
    x, y   a point in the building (EPSG:3078, meters)
    sign   [x, y, direction of the road there in degrees, 1 if tall for a highway] or 0
    front  direction the customers' side faces, in degrees: towards the parking lot
    cut    0, or for a store in a mall that is one single footprint: the corners of the store's part
           and of what is left of the mall, [[x0, y0, x1, y1, ...], ...]
    pads   where the ground has to go down so that it doesn't come through a floor, from
           tools/allmart_pads.json (weijer_pads.json): [highest it may be, meters around the outline, x0, y0, ...].
           Less than 0 meters: a store on a slope, filled up as well, with banks around it.
           The game writes that file, see game/scripts/allmart_test.gd
"""
from __future__ import annotations

import argparse
import json
import math
import re
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import shapely

import mcfatface as mf
import sources
from build_tiles import TO_LL, TO_M, to_meters

CHAINS = {     # name: [what to look for, a store and nothing else, all that belongs to one, what isn't a store]
    "allmart": [r"(?i)wal[- ]?mart", r"^wal[- ]?mart( super ?cent(er|re)| neighborhood market| discount store)?$",
                r"^wal[- ]?mart\b|wal[- ]?mart supercenter$", r"distribution|warehouse|academy|office|transport|former|^sam|fuel|gas station"],
    "weijer": [r"(?i)meijer", r"^meijer( super ?cent(er|re)| store| grocery)?( ?# ?\d+)?$",
               r"^meijer\b", r"distribution|warehouse|office|transport|former|fuel|gas|express|convenience|heart|garden(s| &)|park|trail|"
                              r"lifestyle|logistic|manufactur|production|dairy|campus|sculpture|foundation|properties|corporate|credit|car wash"],
}
STORE = OURS = NOT = None    # of the chain that is looked for
SMALLEST = 2500.0            # m2


def evidence(places, named, inside):
    """[{"xy", "worth", "at"}]: what speaks for a store near there."""
    out = []
    for p in places.to_pylist():
        name = p["names"]["primary"].strip()
        if not OURS.search(name) or NOT.search(name) or p["operating_status"] == "permanently_closed":
            continue
        g = shapely.from_wkb(p["geometry"])
        xy = TO_M.transform(g.x, g.y)
        if not shapely.contains_xy(inside, *xy):
            continue
        site = any(s["dataset"] == "AllThePlaces" for s in p["sources"])
        worth = (3.0 if site else p["confidence"]) if STORE.match(name) else 0.5 * p["confidence"]
        a = (p["addresses"] or [{}])[0]
        out.append({"xy": np.array(xy), "worth": worth, "at": f"{a.get('freeform')}, {a.get('locality')}", "id": -1, "name": name})
    for b in named.to_pylist():
        name = b["names"]["primary"].strip()
        g = to_meters(shapely.from_wkb(b["geometry"]))
        if OURS.search(name) and not NOT.search(name) and g.area > SMALLEST:
            c = g.representative_point()
            if shapely.contains_xy(inside, c.x, c.y):
                out.append({"xy": np.array([c.x, c.y]), "worth": 3.0, "at": "OpenStreetMap", "name": name})
    return out


def cut_out(mall, xy, area=14500.0):
    """A store's part of a mall, right across it: [store, rest, ...]."""
    c = np.array(list(shapely.oriented_envelope(mall).exterior.coords)[:4])
    a, b, d = c[0], c[1], c[3]
    if np.hypot(*(b - a)) < np.hypot(*(d - a)):
        b, d = d, b
    length, depth = np.hypot(*(b - a)), np.hypot(*(d - a))
    e, n = (b - a) / length, (d - a) / depth
    best = None
    for half in range(30, 110, 2):
        m = float(np.clip((xy - a) @ e, half, length - half))
        if m - half < 40:
            m = half
        if length - m - half < 40:
            m = length - half
        lo, hi = (m - half if m > half else -1.0), (m + half if m < length - half else length + 1.0)
        strip = shapely.Polygon([a + e * lo - n, a + e * hi - n, a + e * hi + n * (depth + 1), a + e * lo + n * (depth + 1)])
        best = shapely.intersection(mall, strip)
        if best.geom_type == "Polygon" and best.area >= area:
            break
    rest = shapely.difference(mall, best)
    return [best] + [g for g in getattr(rest, "geoms", [rest]) if g.area > 100]


def front(town, g, votes):
    """The way the customers' side faces: where the lanes of the parking lot are."""
    box = shapely.oriented_envelope(g)
    c = np.array(list(box.exterior.coords)[:4])
    best, most = 0.0, -1.0
    for q in range(4):
        a, b = c[q], c[(q + 1) % 4]
        seg = np.hypot(*(b - a))
        e = (b - a) / seg
        n = np.array([e[1], -e[0]])
        if n @ ((a + b) / 2 - c.mean(0)) < 0:
            n = -n
        lot = shapely.Polygon([a + n * 8, b + n * 8, b + n * 110, a + n * 110])
        lanes = 0.0
        for k in town.road_tree.query(lot, "intersects"):
            if town.roads[k][0] == "service":
                lanes += shapely.intersection(town.lines[k], lot).length
        # The longer sides, and the side the listings are nearest to.
        near = np.mean([1.0 / (1.0 + max(0.0, ((a + b) / 2 - v) @ n) / 40.0) for v in votes]) if votes else 0.5
        worth = lanes / seg ** 0.5 + 25.0 * near
        if worth > most:
            best, most = math.degrees(math.atan2(n[1], n[0])), worth
    return round(best, 1)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--chain", choices=CHAINS, default="allmart")
    a = ap.parse_args()
    global STORE, OURS, NOT
    chain = CHAINS[a.chain][0]
    STORE, OURS, NOT = (re.compile(p, re.I) for p in CHAINS[a.chain][1:])

    def cached(name, make):
        return mf.cached(a.cache, name, make, a.chain)

    with ThreadPoolExecutor(3) as ex:
        places = ex.submit(cached, "places", lambda: mf.by_name("places", "place", [
            "geometry", "names", "confidence", "addresses", "operating_status", "sources"], chain))
        named = ex.submit(cached, "named", lambda: mf.by_name("buildings", "building", ["geometry", "names"], chain))
        inside = ex.submit(sources.michigan_boundary, to_meters)
        places, named, inside = places.result(), named.result(), inside.result()
    shapely.prepare(inside)
    found = evidence(places, named, inside)
    mf.log(f"{len(found)} listings and named buildings in Michigan")
    lonlat = np.array([TO_LL.transform(*c["xy"]) for c in found])
    with ThreadPoolExecutor(2) as ex:
        buildings = ex.submit(cached, "buildings", lambda: mf.near("buildings", "building", ["geometry", "class", "names"], lonlat))
        roads = ex.submit(cached, "roads", lambda: mf.near("transportation", "segment", [
            "geometry", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat))
        town = mf.Town(buildings.result(), roads.result())
    mf.log(f"{len(town.g)} buildings, {len(town.lines)} roads around them")

    homes, lost = {}, []
    for c in found:
        pt = shapely.Point(c["xy"])
        best, least = -1, 1e9
        for i in town.tree.query(pt, "dwithin", 130.0):
            ours = bool(OURS.search(town.name[i])) and not NOT.search(town.name[i])
            if town.area[i] < SMALLEST or (town.name[i] and not ours):
                continue
            score = shapely.distance(town.g[i], pt) - (80 if ours else 0)
            if score < least:
                best, least = i, score
        (homes.setdefault(best, []) if best >= 0 else lost).append(c)
    # A listing beside the store got hold of a neighbor's building.
    for i in list(homes):
        if any(j != i and town.area[j] > town.area[i] * 2 and OURS.search(town.name[j]) and shapely.distance(town.g[i], town.g[j]) < 300 for j in homes):
            mf.log("  a neighbor of a store:", round(town.area[i]), "m2", town.name[i], [c["name"] for c in homes.pop(i)][:3])
    out, why = [], Counter()
    for i, list_ in homes.items():
        worth = sum(c["worth"] for c in list_)
        if worth < 2.0 or (worth == 3.0 and town.area[i] < 6000):         # (a small one that only one map knows)
            why["too little evidence"] += 1
            mf.log("  left out:", round(town.area[i]), "m2", [(c["name"], round(c["worth"], 2), c["at"]) for c in list_][:3])
            continue
        g = town.g[i]
        p = g.representative_point()
        out.append([round(p.x, 1), round(p.y, 1), town.sign(g, i, 380.0), front(town, g, [c["xy"] for c in list_ if c["at"] != "OpenStreetMap"]), 0])
        why["named in OpenStreetMap" if OURS.search(town.name[i]) else "places only"] += 1
        if not OURS.search(town.name[i]) or town.area[i] < 9000 or town.area[i] > 24000:
            mf.log("  ", round(town.area[i]), "m2", town.name[i], round(worth, 1), list_[0]["at"])
    for c in lost:
        far = min(math.hypot(s[0] - c["xy"][0], s[1] - c["xy"][1]) for s in out)
        malls = [i for i in town.tree.query(shapely.Point(c["xy"]), "intersects") if town.area[i] > 30000]
        if far > 400 and c["worth"] >= 3.0 and malls:
            parts = cut_out(town.g[malls[0]], c["xy"])
            p = parts[0].representative_point()
            rings = [[round(float(v), 1) for q in list(g.exterior.coords)[:-1] for v in q] for g in parts]
            out.append([round(p.x, 1), round(p.y, 1), town.sign(parts[0], malls[0], 380.0), front(town, parts[0], [c["xy"]]), rings])
            why["in a mall"] += 1
            mf.log("  in a mall:", c["at"], town.name[malls[0]], [round(g.area) for g in parts], "m2")
        elif far > 400 and c["worth"] >= 0.8:
            mf.log("  no building:", c["name"], c["at"], round(c["worth"], 2), f"{far:.0f} m from the next")
    out.sort()
    lines = lambda rows: "[\n" + ",\n".join(json.dumps(r, separators=(",", ":")) for r in rows) + "\n]"
    file = Path(__file__).with_name(a.chain + "_pads.json")
    pads = json.loads(file.read_text()) if file.exists() else []
    a.out.write_text('{"stores": ' + lines(out) + ',\n"pads": ' + lines(pads) + "}\n")
    mf.log(dict(why))
    mf.log(f"{len(out)} stores, {sum(s[2] != 0 for s in out)} with a sign at the road")


if __name__ == "__main__":
    main()
