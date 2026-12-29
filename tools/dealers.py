#!/usr/bin/env python3
"""Finds every car dealership in Michigan, so that the game can turn each into one of its made-up ones (see
game/scripts/dealer.gd).

  python3 -I tools/dealers.py --out game/data/dealers.json      (after the other chains' files are there)

Like tools/gun_pawn.py, from Overture's places (businesses, from Meta, Microsoft, Foursquare and others),
matched to the footprints they are in. Several listings at one address are one dealership. Left out: those that
closed, weak listings, people who sell cars from home, brokers, auctions, rentals, parts, repairs, and whoever
sells motorcycles, campers, boats, trailers or big trucks.

Who sells new cars is known by the make in the name (or by the listing's brand), and gets the parody of that
make. Everybody else sells used ones: those take turns along a line through the whole state, so that a town
with four of them has all four kinds. The used car superstores are all CarMess.

  {"stores": [[x, y, 0, sign, build, brand], ...]}: as in gun_pawn.json, but
    brand  as in Dealer: 0 Fjord, 1 Chevrolame, 2 Puick GMSick, 3 Cadaverlac, 4 Crisisler Dodgy Creep Ram-It, 5 Toyoyo, 6 Hondon't,
           7 Missan, 8 Hyundie, 9 Killa, 10 Volkswreck, 11 Subarude, 12 Mazdumb, 13 Snobworth Imports,
           14 Lemon Aid Motors, 15 Crooked Carl's, 16 Loan Shark Motors, 17 CarMess
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import shapely
import shapely.ops

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gun_pawn as gp  # noqa: E402
import mcfatface as mf  # noqa: E402
import sources  # noqa: E402
import weed_shops as ws  # noqa: E402
from build_tiles import TO_LL, TO_M, to_meters  # noqa: E402

NAMES = ["Fjord", "Chevrolame", "Puick GMSick", "Cadaverlac", "Crisisler Dodgy Creep Ram-It", "Toyoyo", "Hondon't", "Missan", "Hyundie", "Killa", "Volkswreck",
         "Subarude", "Mazdumb", "Snobworth Imports", "Lemon Aid Motors", "Crooked Carl's", "Loan Shark Motors", "CarMess"]
USED, CARMESS = 14, 17
# The make in the name says whose cars they are. With several the first in the name counts.
MAKES = [
    (0, r"\bford\b(?! rd| road)|\blincoln\b(?! park| ave| rd| road| street)"),
    (1, r"chevrolet|\bchevy\b"),
    (2, r"\bbuick\b|\bgmc\b|\bpontiac\b(?! (mi|auto|used|trail|rd))"),
    (3, r"cadillac"),
    (4, r"chrysler|\bdodge\b|\bjeep\b|\bram\b(?= truck|$| of)|\bcdjr\b|\bcdj\b"),
    (5, r"toyota|\bscion\b"),
    (6, r"\bhonda\b"),
    (7, r"\bnissan\b"),
    (8, r"hyundai"),
    (9, r"\bkia\b"),
    (10, r"volkswagen|\bvw\b"),
    (11, r"subaru"),
    (12, r"\bmazda\b"),
    (13, r"\bbmw\b|mercedes|\baudi\b|\blexus\b|\bvolvo\b|porsche|jaguar|land rover|\bacura\b|infiniti|\btesla\b|\bgenesis of|maserati|\bmini of|ferrari|lamborghini|bentley|rolls.royce|alfa romeo|"
         r"mclaren|aston martin|lotus|\blucid\b|\brivian\b|polestar"),
]
MAKES = [(b, re.compile(r, re.I)) for b, r in MAKES]
SUPER = re.compile(r"^(car ?max|carvana|drivetime|echopark|enterprise car sales|hertz car sales|byrider|j\.? ?d\.? byrider|carfect|rightway|driveway)\b", re.I)
SELLS = {"auto_dealer", "used_auto_dealer", "car_dealer", "used_car_dealer", "vehicle_dealer"}
NOT = re.compile(r"motorcycl|harley|\bbikes?\b|scooter|powersport|motorsports?\b|marine|\bboats?\b|\brvs?\b|camper|camping|trailers?\b|tractor|equipment|implement|golf|\bcarts?\b|"
                 r"truck (center|parts|equipment|accessor|bod)|freightliner|peterbilt|kenworth|mack trucks|international truck|\bsemi\b|forklift|crane|\bbus(es)?\b|"
                 r"\btires?\b|wheels? (&|and)|parts?\b(?! (&|and) sales)|salvage|junk|scrap|recycl|wreck|towing|glass|detail|car wash|wash\b|tint|audio|stereo|upholster|paint|"
                 r"collision|body shop|\bbody\b|repair|transmission|muffler|\bbrakes?\b|quick lane|\blube\b|\boil\b|mechanic|service center$|service department|service dept|express service|"
                 r"rent(al|als| a|-a)\b|\blimo|leasing|\blease\b|broker|auction|\biaa\b|copart|manheim|adesa|insurance|\bloans?\b|financ|credit union|\bbank\b|transport|shipping|logistic|"
                 r"wholesale|export|ebay|\bhobb|diecast|museum|mobility|wheelchair|ambulance|\bfire (truck|apparatus)|limousine|driving school|licens|secretary of state|warranty|"
                 r"headquarters|world hq|assembly|proving|engineering|technolog|consult|advertis|marketing|software|training|foundation|\bplant\b|stamping|\bclub\b|"
                 r"cash for|we buy|\bbuyers?\b|sell (my|your)|locksmith|\bkeys?\b(?! (auto|cars|motors))|apartment|restaurant|bar (&|and) grill|\bcafe\b|\.com|\bprep\b|remote start|"
                 r"motor company$(?<!ford motor company)|corporate|accessories|performance$|racing", re.I)
SURE = 0.6
SMALLEST = 45.0
CHAINS = ["mcfatface", "clownbitch", "tacoshell", "burgerqueen", "allmart", "weijer", "speedball", "weed_shops", "gun_pawn"]          # these keep their buildings


def brand(p):
    name = p["names"]["primary"]
    best = []
    for b, words in MAKES:
        m = words.search(name)
        if m:
            best.append((m.start(), b))
    if best:
        return min(best)[1]
    if SUPER.search(name):
        return CARMESS
    of = ((p["brand"] or {}).get("names") or {}).get("primary") or ""
    # (A lot named after whoever owns it may still say whose cars it sells.)
    for b, words in MAKES:
        if words.search(of):
            return b
    return -1


def listings(places, inside):
    out, why = [], Counter()
    for p in places.to_pylist():
        name = (p["names"]["primary"] or "").strip()
        g = shapely.from_wkb(p["geometry"])
        xy = np.array(TO_M.transform(g.x, g.y))
        if not shapely.contains_xy(inside, *xy):
            continue
        b = brand(p)
        if NOT.search(name):
            why["something else"] += 1
        elif p["operating_status"] == "permanently_closed":
            why["closed for good"] += 1
        elif p["confidence"] < SURE:
            why["weak listing"] += 1
        else:
            a, number, words = ws.address(p)
            out.append({"xy": xy, "name": name, "conf": p["confidence"], "at": a + ", " + ((p["addresses"] or [{}])[0].get("locality") or ""),
                        "number": number, "words": words, "brand": b})
    mf.log("listings left out:", dict(why))
    return sorted(out, key=lambda c: -c["conf"])


def whose(g):
    """Of all listings of one place, a make beats none, and the most frequent make the others."""
    makes = Counter(c["brand"] for c in g if 0 <= c["brand"] < USED)
    if makes:
        most = max(makes.values())
        return next(c["brand"] for c in g if makes.get(c["brand"]) == most)
    return CARMESS if any(c["brand"] == CARMESS for c in g) else -1


def showroom(town, i, at, new):
    """A dealer listed on a shed or a kiosk has the big building beside it, if nobody else is known to be there."""
    if i >= 0 and town.area[i] > (500.0 if new else 45.0):
        return i
    best, most = i, town.area[i] if i >= 0 else 0.0
    for k in town.tree.query(shapely.Point(at), "dwithin", 70.0 if new else 30.0):
        if town.cls[k] in ws.NO_HOME or town.cls[k] in ws.LIVED_IN or town.name[k] or town.area[k] > 14000:
            continue
        if town.area[k] > most * 1.5:
            best, most = int(k), town.area[k]
    return best


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    cols = ["geometry", "names", "brand", "basic_category", "taxonomy", "confidence", "addresses", "operating_status"]

    def shops():
        return mf.dataset("places", "place").to_table(columns=cols, filter=mf.in_bbox() & pc.field("taxonomy", "primary").isin(sorted(SELLS)))

    def cached(name, make):
        return mf.cached(a.cache, name, make, "dealers")

    inside = sources.michigan_boundary(to_meters)
    shapely.prepare(inside)
    cands = gp.once(listings(cached("places", shops), inside))
    groups = ws.grouped(cands)
    mf.log(f"{len(cands)} listings of {len(groups)} dealers in Michigan")
    lonlat = np.array([TO_LL.transform(*c["xy"]) for c in cands])
    with ThreadPoolExecutor(3) as ex:
        buildings = ex.submit(cached, "buildings", lambda: mf.near("buildings", "building", ["geometry", "class", "names"], lonlat))
        roads = ex.submit(cached, "roads", lambda: mf.near("transportation", "segment", [
            "geometry", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat))
        around = ex.submit(cached, "around", lambda: mf.near("places", "place", cols, lonlat))
        town = mf.Town(buildings.result(), roads.result(), [])
        around = around.result().to_pylist()
    town.cls = ["roof" if c in gp.NO_HOME else c for c in town.cls]
    mf.log(f"{len(town.g)} buildings, {len(town.lines)} roads, {len(around)} places around them")

    others = [p for p in around if p["confidence"] >= 0.7 and p["operating_status"] != "permanently_closed" and not re.search(r"auto|vehicle|car_|tire|dealer|motor", ws.kind(p) or "")
              and not ws.NOBODY.search(p["basic_category"] or "atm") and brand(p) < 0]
    tree = shapely.STRtree([shapely.Point(TO_M.transform(g.x, g.y)) for g in (shapely.from_wkb(p["geometry"]) for p in others)])
    others = [p["names"]["primary"] for p in others]
    chains = []
    for chain in CHAINS:
        chains += [shapely.Point(s[0], s[1]) for s in json.loads(a.out.with_name(chain + ".json").read_text())["stores"]]
    chains = shapely.STRtree(chains)

    count, homes, homeless = Counter(), defaultdict(list), []
    for g in groups:
        b = whose(g)
        i, at = ws.home(town, g)
        i = showroom(town, i, at, 0 <= b < USED)
        (homes[i] if i >= 0 else homeless).append({"at": at, "g": g, "brand": b})
    stores = []
    for i, list_ in homes.items():
        list_.sort(key=lambda s: (s["brand"] < 0, s["brand"] == CARMESS, -s["g"][0]["conf"]))
        s = list_[0]
        first = s["g"][0]
        count["same building twice"] += len(list_) - 1
        if len(chains.query(town.g[i], "intersects")):
            count["in a store of another chain"] += 1
            continue
        near = ws.neighbors(town, i, others, tree)
        area = town.area[i]
        if s["brand"] < 0 and gp.from_home(town, i, near, tree, re.sub(r"auto sales|motors?|cars", "shop", first["name"], flags=re.I)):
            count["works from home"] += 1
            continue
        if area < SMALLEST:
            count["too small"] += 1
            continue
        if len(near) >= (3 if 0 <= s["brand"] < USED else 2):
            count["one of many in a building"] += 1
            mf.log("  one of many:", first["name"], "|", first["at"], round(area), "m2 with", sorted(near)[:4])
            continue
        if area > 14000:
            count["far too big a building"] += 1
            mf.log("  too big:", first["name"], "|", first["at"], round(area))
            continue
        stores.append((s["at"], i, town.g[i], first, s["brand"]))
    for s in homeless:
        c = s["g"][0]
        far = min(np.hypot(*(o[0] - s["at"])) for o in stores)
        if far < 150 or c["conf"] < 0.8:
            count["no building, close to another or weak"] += 1
            continue
        k = town.main_road(shapely.Point(s["at"]), 90.0)
        if k < 0 or town.roads[k][0] in ("residential", "unclassified") and s["brand"] < 0:
            count["no building, not on a business street"] += 1
            continue
        g = town.lay_out(s["at"])
        count["new building" if g else "no room"] += 1
        if g:
            stores.append((s["at"], -1, g, c, s["brand"]))
    # A maker's used cars across the street are the same dealership: both keep their buildings, up to a point.
    stores.sort(key=lambda s: (s[4] < 0, -shapely.area(s[2])))
    kept = []
    for s in stores:
        c = np.array(s[2].centroid.coords[0])
        if any(np.hypot(*(np.array(o[2].centroid.coords[0]) - c)) < (110.0 if o[4] == s[4] >= 0 else 30.0) for o in kept):
            count["beside one of its own"] += 1
            continue
        kept.append(s)
    mf.log(dict(count))

    out, who = [], []
    for at, i, g, c, b in kept:
        p = shapely.Point(at)
        if not g.contains(p):
            p = g.representative_point()
        ring = [round(float(v), 1) for q in list(g.exterior.coords)[:4] for v in q] if i < 0 else 0
        out.append([round(p.x, 1), round(p.y, 1), 0, town.sign(g, i), ring, b])
        who.append((out[-1], c))
    some = [s for s in out if s[5] < 0]
    for n, k in enumerate(np.argsort(ws.winding(np.array([s[:2] for s in some])), kind="stable")):
        some[k][5] = USED + n % 4
    taken = []
    for chain in CHAINS:
        for s in json.loads(a.out.with_name(chain + ".json").read_text())["stores"]:
            taken += [v[:2] for v in s if isinstance(v, list) and len(v) == 4]
    for s in out:
        if s[3]:
            if any(np.hypot(s[3][0] - x, s[3][1] - y) < 7.0 for x, y in taken):
                s[3] = 0
            else:
                taken.append(s[3][:2])
    for s, c in sorted(who, key=lambda e: e[0][5]):
        if s[5] < USED or s[5] == CARMESS and SUPER.search(c["name"]):
            mf.log(f"  {NAMES[s[5]]}: {c['name']} | {c['at']}")
    out.sort()
    a.out.write_text('{"stores": [\n' + ",\n".join(json.dumps(s, separators=(",", ":")) for s in out) + "\n]}\n")
    area = [town.area[s[1]] for s in kept if s[1] >= 0]
    mf.log("areas of the buildings:", np.percentile(area, [0, 5, 25, 50, 75, 95, 100]).round())
    mf.log(f"{len(out)} dealerships:", {n: sum(s[5] == b for s in out) for b, n in enumerate(NAMES)}, f"; {sum(s[4] != 0 for s in out)} new buildings, "
           f"{sum(s[3] != 0 for s in out)} with a sign at the road")


if __name__ == "__main__":
    main()
