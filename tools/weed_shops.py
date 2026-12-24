#!/usr/bin/env python3
"""Finds every cannabis shop in Michigan, so that the game can turn it into a 420 Blaze It or a
Pothead Express: half of them each.

  python3 -I tools/weed_shops.py --out game/data/weed_shops.json

Like tools/mcfatface.py, from Overture's places (businesses, from Meta, Microsoft, Foursquare and
others), matched to the footprints they are in. Old and new names at one address are one shop. Left
out: shops that closed, weak listings, and what only has to do with cannabis (doctors who certify
patients, laboratories, growers' suppliers).

The names take turns along a line that winds through the whole state (a Hilbert curve). So exactly
half of the shops have each, and a town with two shops has both.

  {"stores": [[x, y, share, sign, build, brand], ...]}
    x, y   a point in the building (EPSG:3078, meters)
    share  1 if it is one of several businesses in the building (a strip mall)
    sign   [x, y, direction of the road there in degrees, 1 if tall for a highway] or 0
    build  0, or the corners [x0, y0, x1, y1, ...] of a building the map lacks (front edge first)
    brand  0: 420 Blaze It, 1: Pothead Express
"""
from __future__ import annotations

import argparse
import json
import re
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import shapely

import mcfatface as mf
import sources
from build_tiles import TO_LL, TO_M, to_meters

KINDS = {"cannabis_dispensary", "cannabis_clinic", "cannabis_collective"}
# In a name it says enough by itself, whatever the listing is filed under.
SHOP = re.compile(r"cannabis|marijuana|marihuana|dispensar|provisioning|recreational weed|\bweed (shop|store)|\blume cann|skymint|joyology|"
                  r"house of dank|stiiizy|quality roots", re.I)
NOT = re.compile(r"certif|consult|refer|doctor|physician|med card|medical card|marijuana card|compassionate care clinic|\blabs?\b(?! prov)|laborator|"
                 r"complian|safety board|hydropon|equipment|packag|software|\bforms\b|training|academy|college|universit|associat|coalition|norml|"
                 r"event|festival|reform|\blaw\b|attorney|insurance|wholesale|patient advocate|seed club|soccer|\bmedia\b|marketing|media works|"
                 r"communicat|capital|investment|real estate|construction|staffing|network|alternative care$|cultivation$|thrift|lawn|"
                 r"clothing|apparel|security operations|commission|agency|^dispensary tulsa|^holly dispensary|^everlasting dispensary", re.I)
# Listed inside a building without being a neighbor to share it with.
NOBODY = re.compile(r"^atm|charging|parking|bus_stop|historic|landmark|home_service|contractor|landscap|real_estate_agent|real_estate_service|"
                    r"structure|building|monument|^park$|money_transfer|notary", re.I)
NO_HOME = {"roof", "carport", "garage", "garages", "shed", "parking", "church", "school", "university", "hospital", "silo", "storage_tank"}
LIVED_IN = {"house", "detached", "residential", "apartments", "semidetached_house", "terrace", "bungalow", "farm"}
CHAINS = ["allmart", "weijer", "speedball", "mcfatface"]          # these keep their buildings
SURE = 0.5                   # Overture's confidence that a place is there
SMALLEST = 60.0              # m2


def kind(p):
    return (p["taxonomy"] or {}).get("primary") or ""


def address(p):
    a = (p["addresses"] or [{}])[0].get("freeform") or ""
    number = re.match(r"\W*[a-z]?(\d+)", a, re.I)
    words = set(re.findall(r"[a-z]{3,}|\d+", a[number.end():].lower())) - {"ste", "suite", "unit", "ave", "avenue", "road", "street", "hwy", "highway",
                                                                           "west", "east", "north", "south", "blvd", "drive", "the"} if number else set()
    return a, (number.group(1) if number else ""), words


def listings(places, inside):
    """Shops in Michigan, best evidence first."""
    out, why = [], Counter()
    for p in places.to_pylist():
        name = p["names"]["primary"].strip()
        if not (kind(p) in KINDS or SHOP.search(name)):
            continue
        g = shapely.from_wkb(p["geometry"])
        xy = np.array(TO_M.transform(g.x, g.y))
        if not shapely.contains_xy(inside, *xy):
            continue
        sure = p["confidence"]
        if NOT.search(name):
            why["not a shop"] += 1
        elif p["operating_status"] == "permanently_closed":
            why["closed for good"] += 1
        elif sure < (SURE if kind(p) in KINDS else 0.65):
            why["weak listing"] += 1
        else:
            a, number, words = address(p)
            out.append({"xy": xy, "name": name, "conf": sure, "at": a + ", " + ((p["addresses"] or [{}])[0].get("locality") or ""), "number": number, "words": words})
    mf.log("listings left out:", dict(why))
    return sorted(out, key=lambda c: -c["conf"])


def same_shop(a, b):
    far = np.hypot(*(a["xy"] - b["xy"]))
    if a["number"] and a["number"] == b["number"] and (a["words"] & b["words"] or not a["words"] or not b["words"]):
        return far < 500.0
    return far < (12.0 if a["number"] and b["number"] else 30.0)


def grouped(cands):
    """One entry per shop, with the places all its listings are at."""
    out = []
    for c in cands:
        for g in out:
            if any(same_shop(c, o) for o in g):
                g.append(c)
                break
        else:
            out.append([c])
    return out


def home(town, group):
    """The building a shop is in: (index or -1, the point it is listed at)."""
    best, least, at = -1, 1e9, group[0]["xy"]
    for n, c in enumerate(group):
        pt = shapely.Point(c["xy"])
        for i in town.tree.query(pt, "dwithin", 45.0):
            if town.cls[i] in NO_HOME or town.area[i] < SMALLEST:
                continue
            d = shapely.distance(town.g[i], pt)
            score = d + (18.0 if d > 0 and (town.cls[i] in LIVED_IN or town.area[i] < 90) else 0.0) + (12.0 if d > 0 and town.name[i] else 0.0) + 2.0 * min(n, 5) + 12.0 * (1.0 - c["conf"])
            if score < least:
                best, least, at = i, score, c["xy"]
    return best, at


def neighbors(town, i, others, tree):
    """Other businesses in building i: their names."""
    out = set()
    for k in tree.query(town.g[i], "intersects"):
        out.add(others[k])
    return out


def winding(xy, order=12):
    """How far along a Hilbert curve through the state each point is."""
    lo, size = xy.min(0), np.ptp(xy, 0).max() + 1.0
    out = []
    for x, y in ((xy - lo) / size * (1 << order)).astype(int):
        d, s = 0, 1 << (order - 1)
        while s:
            rx, ry = int(bool(x & s)), int(bool(y & s))
            d += s * s * ((3 * rx) ^ ry)
            if not ry:
                if rx:
                    x, y = s - 1 - (x & (s - 1)), s - 1 - (y & (s - 1))
                x, y = y, x
            s >>= 1
        out.append(d)
    return np.array(out)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    cols = ["geometry", "names", "basic_category", "taxonomy", "confidence", "addresses", "operating_status"]

    def shops():
        hit = pc.match_substring_regex(pc.field("taxonomy", "primary"), "cannabis") | pc.match_substring_regex(pc.field("names", "primary"), "(?i)" + SHOP.pattern)
        return mf.dataset("places", "place").to_table(columns=cols, filter=mf.in_bbox() & hit)

    def cached(name, make):
        return mf.cached(a.cache, name, make, "weed")

    inside = sources.michigan_boundary(to_meters)
    shapely.prepare(inside)
    cands = listings(cached("places", shops), inside)
    groups = grouped(cands)
    mf.log(f"{len(cands)} listings of {len(groups)} shops in Michigan")
    lonlat = np.array([TO_LL.transform(*c["xy"]) for c in cands])
    with ThreadPoolExecutor(3) as ex:
        buildings = ex.submit(cached, "buildings", lambda: mf.near("buildings", "building", ["geometry", "class", "names"], lonlat))
        roads = ex.submit(cached, "roads", lambda: mf.near("transportation", "segment", [
            "geometry", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat))
        around = ex.submit(cached, "around", lambda: mf.near("places", "place", cols, lonlat))
        town = mf.Town(buildings.result(), roads.result())
        around = around.result().to_pylist()
    mf.log(f"{len(town.g)} buildings, {len(town.lines)} roads, {len(around)} places around them")

    others = [p for p in around if p["confidence"] >= 0.6 and p["operating_status"] != "permanently_closed" and not kind(p) in KINDS
              and not SHOP.search(p["names"]["primary"]) and not NOBODY.search(p["basic_category"] or "atm")]
    tree = shapely.STRtree([shapely.Point(TO_M.transform(g.x, g.y)) for g in (shapely.from_wkb(p["geometry"]) for p in others)])
    others = [p["names"]["primary"] for p in others]
    chains = []
    for chain in CHAINS:
        file = a.out.with_name(chain + ".json")
        if file.exists():
            chains += [shapely.Point(s[0], s[1]) for s in json.loads(file.read_text())["stores"]]
    chains = shapely.STRtree(chains)

    count, homes, homeless = Counter(), defaultdict(list), []
    for g in groups:
        i, at = home(town, g)
        (homes[i] if i >= 0 else homeless).append({"at": at, "g": g})
    stores = []
    for i, list_ in homes.items():
        if len(chains.query(town.g[i], "intersects")):
            count["in a store of another chain"] += 1
            mf.log("  another chain has the building of", list_[0]["g"][0]["name"], list_[0]["g"][0]["at"])
            continue
        near = neighbors(town, i, others, tree)
        area = town.area[i]
        share = len(near) >= (1 if area > 700 else 2) and area > 320
        kept = []
        for s in sorted(list_, key=lambda s: -s["g"][0]["conf"]):
            if kept and (not area > 450 or any(np.hypot(*(s["at"] - k["at"])) < 9.0 for k in kept)):
                count["same building twice"] += 1
            else:
                kept.append(s)
        for s in kept:
            stores.append((s["at"], i, town.g[i], share or len(kept) > 1, s["g"][0]))
        if share and area > 4000:
            mf.log("  in a big building:", kept[0]["g"][0]["name"], kept[0]["g"][0]["at"], round(area), "m2 with", len(near), "others", town.name[i])
    for s in homeless:
        c = s["g"][0]
        far = min(np.hypot(*(o[0] - s["at"])) for o in stores)
        if far < 150 or c["conf"] < 0.7:
            count["no building, close to another or weak"] += 1
            continue
        g = town.lay_out(s["at"])
        mf.log("  no building at", c["name"], c["at"], "-> new one" if g else "-> no room")
        count["new building" if g else "no room"] += 1
        if g:
            stores.append((s["at"], -1, g, False, c))
    mf.log(dict(count))

    out = []
    for at, i, g, share, c in stores:
        p = shapely.Point(at)
        if not g.contains(p):
            p = shapely.ops.nearest_points(g.buffer(-1.0) if not g.buffer(-1.0).is_empty else g, p)[0] if share else g.representative_point()
        ring = [round(float(v), 1) for q in list(g.exterior.coords)[:4] for v in q] if i < 0 else 0
        sign = town.sign(g, i)
        if sign and share:
            sign[3] = 0
        out.append([round(p.x, 1), round(p.y, 1), int(share), sign, ring])
    order = np.argsort(winding(np.array([s[:2] for s in out])), kind="stable")
    for n, k in enumerate(order):
        out[k].append(n % 2)
    # Two signs of shops side by side must not stand in one place.
    taken = []
    for s in out:
        if s[3]:
            if any(np.hypot(s[3][0] - x, s[3][1] - y) < 6.0 for x, y in taken):
                s[3] = 0
            else:
                taken.append(s[3][:2])
    out.sort()
    a.out.write_text('{"stores": [\n' + ",\n".join(json.dumps(s, separators=(",", ":")) for s in out) + "\n]}\n")
    area = [town.area[i] for _, i, _, share, _ in stores if i >= 0 and not share]
    mf.log("areas of whole buildings:", np.percentile(area, [0, 5, 25, 50, 75, 95, 100]).round())
    mf.log(f"{len(out)} shops: {sum(s[5] == 0 for s in out)} are 420 Blaze It, {sum(s[5] == 1 for s in out)} Pothead Express; {sum(s[2] for s in out)} share a building, "
           f"{sum(s[4] != 0 for s in out)} new buildings, {sum(s[3] != 0 for s in out)} with a sign at the road ({sum(s[3][3] for s in out if s[3])} tall)")


if __name__ == "__main__":
    main()
