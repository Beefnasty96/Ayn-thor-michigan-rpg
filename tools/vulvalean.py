#!/usr/bin/env python3
"""Finds the mechanics and body shops of Michigan, so that the game can turn them into Vulvaleans and
Family Steal Mechanics, half and half.

  python3 tools/vulvalean.py --out game/data/vulvalean.json

From Overture's places (businesses, from Meta, Microsoft, Foursquare and AllThePlaces): garages, body shops,
quick lubes and tire shops, but no car washes, glass, towing or detailing. Each is matched to the building it
is in; homes, dealerships and buildings that are something else altogether are left out.

The result ships with the game and is used on top of the map packs, which don't change:
  {"shops": [[x, y, type, brand], ...]}
    x, y   a point in the building (EPSG:3078, meters)
    type   0 repair, 1 body shop, 2 quick lube, 3 tires
    brand  0 Vulvalean, 1 The Family Steal Mechanic
"""
from __future__ import annotations

import argparse
import json
import re
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import shapely

import mcfatface as mf
import sources
from build_tiles import TO_LL, to_meters

REPAIR, BODY, LUBE, TIRES = range(4)
VULVALEAN, FAMILY_STEAL = range(2)
KINDS = {
    "automotive_repair": REPAIR, "brake_service_and_repair": REPAIR, "transmission_repair": REPAIR, "engine_repair_service": REPAIR,
    "truck_repair": REPAIR, "auto_electrical_repair": REPAIR, "exhaust_and_muffler_repair": REPAIR, "hybrid_car_repair": REPAIR,
    "wheel_and_rim_repair": REPAIR, "emissions_inspection": REPAIR, "car_inspection": REPAIR, "diy_auto_shop": REPAIR,
    "automotive_service": REPAIR, "auto_body_shop": BODY, "auto_restoration_service": BODY, "oil_change_station": LUBE,
    "tire_shop": TIRES, "tire_dealer_and_repair": TIRES,
}
BODY_NAME = re.compile(r"collision|\bbody\b|bodyshop|\bpaint|\bbump\b|\bdents?\b|restor", re.I)
LUBE_NAME = re.compile(r"\blube\b|\boil\b|valvoline", re.I)
TIRE_NAME = re.compile(r"\btires?\b", re.I)
SHOP_NAME = re.compile(r"\bauto|automotive|motor|garage|repair|mechanic|service cent|muffler|brake|transmission|tire|lube|oil change|collision|\bbody\b|car care", re.I)
OTHER_NAME = re.compile(r"glass|wash|detail|\btint|window|tow(ing)?\b|recovery|upholster|audio|stereo|\block|\bkeys?\b|boat|marine|appliance|"
                        r"mower|small engine|tractor|bicycle|\bbikes?\b|cycle|\bmobile|roadside|salvage|junk|scrap|interlock|insurance|\bparts\b|"
                        r"school|academy|college|rental|transport|trucking|walmart|meijer|sam's club|costco|aircraft|aviation|carpet|ceramic|\bwraps?\b|limo", re.I)
FOR_VULVALEAN = re.compile(r"valvoline", re.I)
FOR_FAMILY_STEAL = re.compile(r"\bfamily\b", re.I)
HOMES = {"house", "detached", "semidetached_house", "bungalow", "terrace", "cabin", "farm", "static_caravan", "houseboat", "residential", "apartments",
         "dormitory"}
NEVER = HOMES | {"roof", "carport", "school", "university", "college", "hospital", "church", "chapel", "hotel", "parking", "stadium", "library",
                 "fire_station", "supermarket", "greenhouse", "barn", "silo", "storage_tank", "government", "public", "civic"}
BUSY = {"trunk", "primary", "secondary", "tertiary", "unclassified"}


def shops(places, inside):
    out, why = [], Counter()
    for p in places.to_pylist():
        kind = KINDS.get((p["taxonomy"] or {}).get("primary"))
        name = ((p["names"] or {}).get("primary") or "").strip()
        if kind is None or not name:
            continue
        if p["operating_status"] == "permanently_closed":
            why["closed for good"] += 1
            continue
        if OTHER_NAME.search(name) or ((p["taxonomy"] or {}).get("primary") == "automotive_service" and not SHOP_NAME.search(name)):
            why["another trade"] += 1
            continue
        if p["confidence"] < 0.5:
            why["uncertain"] += 1
            continue
        g = shapely.from_wkb(p["geometry"])
        g = to_meters(g)
        x, y = g.x, g.y
        if not shapely.contains_xy(inside, x, y):
            continue
        if BODY_NAME.search(name):
            kind = BODY
        elif LUBE_NAME.search(name) and kind != BODY:
            kind = LUBE
        elif TIRE_NAME.search(name) and kind == REPAIR:
            kind = TIRES
        out.append({"xy": (x, y), "type": kind, "conf": p["confidence"], "name": name})
    out.sort(key=lambda c: -c["conf"])
    return out, why


def split_brands(found):
    """Half of the shops for each brand, of every type, and so that both turn up in every town: the shops are
    walked through from neighbor to neighbor, and take turns. A few names have a say in it."""
    brands = np.full(len(found), -1)
    for kind in range(4):
        mine = [i for i, s in enumerate(found) if s["type"] == kind]
        for i in mine:
            if FOR_VULVALEAN.search(found[i]["name"]):
                brands[i] = VULVALEAN
            elif FOR_FAMILY_STEAL.search(found[i]["name"]):
                brands[i] = FAMILY_STEAL
    # From one shop to the nearest one not walked to yet.
    xy = np.array([s["xy"] for s in found])
    left = np.ones(len(found), bool)
    here, walk = int(np.argmin(xy.sum(axis=1))), []
    while True:
        walk.append(here)
        left[here] = False
        if not left.any():
            break
        rest = np.flatnonzero(left)
        here = int(rest[np.argmin(((xy[rest] - xy[here]) ** 2).sum(axis=1))])
    for kind in range(4):
        mine = [i for i in walk if found[i]["type"] == kind]
        free = [i for i in mine if brands[i] < 0]
        want = len(mine) // 2 + (kind % 2) * (len(mine) % 2) - sum(brands[i] == FAMILY_STEAL for i in mine)
        want = min(max(want, 0), len(free))
        for n, i in enumerate(free):
            brands[i] = FAMILY_STEAL if (n + 1) * want // len(free) > n * want // len(free) else VULVALEAN
    return brands


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    trades = ["automotive_service", "vehicle_service"]
    with ThreadPoolExecutor(2) as ex:
        places = ex.submit(mf.cached, a.cache, "places", lambda: mf.dataset("places", "place").to_table(
            columns=["geometry", "names", "taxonomy", "confidence", "operating_status"],
            filter=mf.in_bbox() & pc.field("basic_category").isin(trades)), "vulvalean")
        inside = ex.submit(sources.michigan_boundary, to_meters)
        places, inside = places.result(), inside.result()
    shapely.prepare(inside)
    cands, why = shops(places, inside)
    mf.log(f"{len(cands)} listings in Michigan; dropped {dict(why)}")
    lonlat = np.array([TO_LL.transform(*c["xy"]) for c in cands])
    with ThreadPoolExecutor(3) as ex:
        buildings = ex.submit(mf.cached, a.cache, "buildings", lambda: mf.near("buildings", "building", ["geometry", "class", "names"], lonlat), "vulvalean")
        roads = ex.submit(mf.cached, a.cache, "roads", lambda: mf.near("transportation", "segment", ["geometry", "subtype", "class"], lonlat), "vulvalean")
        dealers = ex.submit(mf.cached, a.cache, "dealers", lambda: mf.dataset("places", "place").to_table(
            columns=["geometry"], filter=mf.in_bbox() & pc.field("basic_category").isin(["auto_dealer", "vehicle_dealer"])), "vulvalean")
        buildings, roads, dealers = buildings.result(), roads.result(), dealers.result()
    mf.log(f"{buildings.num_rows} buildings and {roads.num_rows} roads around them")

    def meters(col):
        return to_meters(shapely.from_wkb(col.to_numpy(zero_copy_only=False)))

    shapes = meters(buildings["geometry"])
    cls = buildings["class"].to_pylist()
    area = shapely.area(shapes)
    tree = shapely.STRtree(shapes)
    busy = np.array([c in BUSY for c in roads["class"].to_pylist()])
    road_tree = shapely.STRtree(meters(roads["geometry"].filter(busy)))
    sold = shapely.STRtree(meters(dealers["geometry"]))

    found, taken, count = [], {}, Counter()
    for c in cands:
        pt = shapely.Point(c["xy"])
        best, least, home = -1, 1e9, False
        for i in tree.query(pt, "dwithin", 25.0):
            d = shapely.distance(shapes[i], pt)
            if cls[i] in NEVER or area[i] < 45:
                home = home or (d == 0 and cls[i] in NEVER)
                continue
            # The building it is in, or else the likeliest one beside the point.
            score = d + (0 if 90 < area[i] < 2500 else 10)
            if score < least:
                best, least = i, score
        if home and c["conf"] < 0.9:
            count["in a home or something else"] += 1
            continue
        if best < 0:
            count["no building there"] += 1
            continue
        if best in taken:
            count["same building twice"] += 1
            continue
        if area[best] > 9000:
            count["in a very large building"] += 1
            continue
        if not cls[best] and area[best] < 200 and not len(road_tree.query(shapes[best], "dwithin", 45.0)):
            count["behind a house"] += 1
            continue
        if area[best] > 700 and len(sold.query(shapes[best], "intersects")):
            count["at a dealer"] += 1
            continue
        taken[best] = c
        p = pt if shapes[best].contains(pt) else shapes[best].representative_point()
        found.append({**c, "xy": (round(p.x, 1), round(p.y, 1))})
    out = sorted([*s["xy"], s["type"], int(b)] for s, b in zip(found, split_brands(found)))
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text('{"shops": [\n' + ",\n".join(json.dumps(s, separators=(",", ":")) for s in out) + "\n]}\n")
    mf.log("dropped:", dict(count))
    sizes = np.array([area[i] for i in taken])
    mf.log(f"brands: {dict(Counter(s[3] for s in out))}, by type {dict(Counter((s[2], s[3]) for s in out))}")
    mf.log(f"{len(out)} shops: {dict(Counter(s[2] for s in out))}, floor area {np.percentile(sizes, [5, 25, 50, 75, 95]).round()} m2")


if __name__ == "__main__":
    main()
