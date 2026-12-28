#!/usr/bin/env python3
"""Finds every gun store and every pawn shop in Michigan, so that the game can turn each into a store of
one of its eight made-up chains (four of either kind, see game/scripts/gun_pawn.gd).

  python3 -I tools/gun_pawn.py --out game/data/gun_pawn.json      (after the other chains' files are there)

Like tools/weed_shops.py, from Overture's places (businesses, from Meta, Microsoft, Foursquare and
others), matched to the footprints they are in. Old and new names at one address are one shop; one that
sells guns and takes pawns is a pawn shop. Left out: shops that closed, weak listings, dealers who work from
home, gun clubs, shooting ranges and classes without a shop, makers of holsters and sights, sporting goods
chains that also have a gun counter, and pure gold buyers. The few big hunting stores (Cabela's, Bass Pro
Shops, Sportsman's Warehouse, Jay's) are gun stores here, of the chain with the log cabins.

The chains take turns along a line that winds through the whole state (a Hilbert curve). So each has about
a quarter of the shops of its kind, and a town with four of them has all four.

  {"stores": [[x, y, share, sign, build, brand], ...]}: as in weed_shops.json, but
    brand  0 Right to Bare Arms, 1 Granny Get Your Gun, 2 The Second Amendmint, 3 The Compensator,
           4 The Prawn Shop, 5 Pawn of the Dead, 6 Pawnography, 7 Hock-a-Loogie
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
import mcfatface as mf  # noqa: E402
import sources  # noqa: E402
import weed_shops as ws  # noqa: E402
from build_tiles import TO_LL, TO_M, to_meters  # noqa: E402

GUNS, PAWN = range(2)
BARE_ARMS = 0
# In a name these say enough, if what is listed sells things at all.
PAWN_NAME = re.compile(r"(?<!s)pawn(?!guru|ee\b)|\bhock shop|jewelry (&|and|n) loans?\b", re.I)
GUN_NAME = re.compile(r"\bguns?\b|gunsmith|gunsmoke|gunworks|\bfirearms?\b|\bammo\b|ammunition|armory|armament|munitions?\b|\barms\b|tactical|\brifles?\b|\bfiring line\b", re.I)
BIG_NAME = re.compile(r"^(cabela[’'`]?s|bass pro shops?|sportsman[’'`]?s warehouse|jay[’'`]?s sporting goods)\b", re.I)
# What a listing found by its name alone may be filed under.
SELLS = re.compile(r"^(sporting_goods_store|hunting_and_fishing_store|outdoor_store|shopping|shooting_range|gunsmith|firearm_training|gold_buyer|jewelry_store|"
                   r"manufacturer|key_and_locksmith|machine_shop|auction_house|hardware_store|antique_store|fireworks_store|second_hand_store|thrift_store|"
                   r"electronics_store|security_service|professional_service|musical_instrument_store|video_game_store|grocery_store|sports_and_recreation|"
                   r"sport_league|discount_store|retail|b2b_service|business_management_service|specialty_store|financial_service)$")
# Not a shop, whatever else the name says.
NOT = re.compile(r"\bclub\b|association|\bleague|rod (&|and|n) gun|rifle (&|and) pistol|pistol (&|and) rifle|\bskeet\b|\btrap\b(?! (&|and) tactical)|sporting clays|conservation|collectors|"
                 r"holster|cerakote|cerakoting|engraving|kydex|\bgrips?\b|gunsight|\bsling|triggershims|\btargets\d|suppressor cover|police (?!equip)|\bdnr\b|national guard|"
                 r"apartment|condo|airsoft|air rifles|laser tag|paintball|tattoo|roofing|liquor|printing|\bdogs?\b|kennel|propeller|insurance|\blaw\b|attorney|rentals?\b|"
                 r"apparel|clothing|\bevents?\b|between friends|check cashing|consignment|storage$|auto pawn|processing|promotions|investigation|cleaning products|muzzleload|"
                 r"cell phone repair|\bcoffee|taco|pizza|\bspawn|gun lake|rifle river|gun river|marketing|property|bed (&|and) breakfast|shooting society|\bmobile\b|"
                 r"gander (mountain|outdoors)|of love|photograph|\bgarage door|township|kent city|twice is nice|body shop|jeep|fitness|\bgym\b|archery park|warfighter|engineering|safety|arts?\b(?! & )|airguns?|scouts?|pneumatics|bookstore|charters?|surplus store online|\.com", re.I)
CLASSES = re.compile(r"training|academy|\bcpl\b|\bccw\b|classes|instruct|school|\brange\b|\bshoots\b|\bshooting\b", re.I)
SHOP_TOO = re.compile(r"\bshop\b|\bstore\b|\bsales\b|\bsupply\b|\bguns\b|\bammo|\barms\b|armory|gun range|indoor|equipment|sports\b", re.I)
# What somebody calls a shop, rather than a business he has at home.
SHOP_NAME = re.compile(r"\bshop\b|\bstore\b|\bguns\b|\bammo|\bsales\b|supply|outfitters|trading|\bsports?\b|sporting|\brange\b|outlet|exchange|surplus|vault|equipment", re.I)
BUSY = {"trunk", "primary", "secondary", "tertiary"}
SURE = 0.5
SMALLEST = 60.0              # m2
LIVED_IN = ws.LIVED_IN | {"cabin", "static_caravan", "houseboat", "semidetached_house", "dormitory"}
NO_HOME = ws.NO_HOME | {"barn", "farm_auxiliary", "stable", "greenhouse"}
CHAINS = ["mcfatface", "clownbitch", "tacoshell", "burgerqueen", "allmart", "weijer", "speedball", "weed_shops"]          # these keep their buildings


def what(p):
    """GUNS, PAWN or a word for why it is neither."""
    name = p["names"]["primary"].strip()
    kind = ws.kind(p)
    if BIG_NAME.search(name):
        return GUNS if not re.search(r"optic|boat|marine|restaurant|islamorada|catering", name, re.I) else "part of a big store"
    if NOT.search(name):
        return "not a shop"
    if kind == "pawn_shop" or (PAWN_NAME.search(name) and (kind == "" or SELLS.search(kind))):
        return PAWN
    if kind == "gun_and_ammo_store":
        return "classes or a range" if CLASSES.search(name) and not SHOP_TOO.search(name) else ("sporting goods chain" if re.match(r"dunham|dick[’'`]?s\b", name, re.I) else GUNS)
    if GUN_NAME.search(name) and (kind == "" or SELLS.search(kind)):
        return "classes or a range" if CLASSES.search(name) and not SHOP_TOO.search(name) else GUNS
    return "another business"


def listings(places, inside):
    """Shops in Michigan, best evidence first."""
    out, why = [], Counter()
    for p in places.to_pylist():
        w = what(p)
        g = shapely.from_wkb(p["geometry"])
        xy = np.array(TO_M.transform(g.x, g.y))
        if not shapely.contains_xy(inside, *xy):
            continue
        by_name = ws.kind(p) not in ("pawn_shop", "gun_and_ammo_store")
        if isinstance(w, str):
            why[w] += 1
        elif p["operating_status"] == "permanently_closed":
            why["closed for good"] += 1
        elif p["confidence"] < (SURE if not by_name else 0.65):
            why["weak listing"] += 1
        else:
            a, number, words = ws.address(p)
            out.append({"xy": xy, "name": p["names"]["primary"].strip(), "conf": p["confidence"], "at": a + ", " + ((p["addresses"] or [{}])[0].get("locality") or ""),
                        "number": number, "words": words, "what": w})
    mf.log("listings left out:", dict(why))
    return sorted(out, key=lambda c: -c["conf"])


def from_home(town, i, near, tree, name):
    """Is building i the house of a gun dealer without a shop? Those are listed where they live."""
    busy = any(town.roads[k][0] in BUSY for k in town.road_tree.query(town.g[i], "dwithin", 60.0))
    shop = busy and SHOP_NAME.search(name)
    if town.cls[i] in LIVED_IN:
        return not shop
    if town.cls[i] or town.name[i] or near or town.area[i] > 340.0 or shop:
        return False
    # Homes stand among homes, and shops among shops.
    around = len(tree.query(town.g[i], "dwithin", 60.0))
    return not (around >= 2 or busy and (around or town.area[i] > 260.0))


def once(cands):
    """Without a shop's second listing somewhere else in the state (one of the two is on the wrong spot)."""
    out, seen = [], {}
    for c in cands:
        name = re.sub(r"\W|\b(llc|inc|the)\b", "", c["name"].lower())
        if c["number"] and (name, c["number"]) in seen and np.hypot(*(seen[name, c["number"]] - c["xy"])) > 500.0:
            mf.log("  listed twice:", c["name"], "|", c["at"])
            continue
        seen.setdefault((name, c["number"]), c["xy"])
        out.append(c)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    cols = ["geometry", "names", "basic_category", "taxonomy", "confidence", "addresses", "operating_status"]

    def shops():
        name = pc.field("names", "primary")
        hit = pc.match_substring_regex(pc.field("taxonomy", "primary"), "^(pawn_shop|gun_and_ammo_store)$")
        # (Arrow's patterns know no look-behind: what() looks closer.)
        for pattern in ("(?i)pawn|hock shop|jewelry (&|and|n) loan", "(?i)" + GUN_NAME.pattern, "(?i)" + BIG_NAME.pattern):
            hit = hit | pc.match_substring_regex(name, pattern)
        return mf.dataset("places", "place").to_table(columns=cols, filter=mf.in_bbox() & hit)

    def cached(name, make):
        return mf.cached(a.cache, name, make, "gun_pawn")

    inside = sources.michigan_boundary(to_meters)
    shapely.prepare(inside)
    cands = listings(cached("places", shops), inside)
    cands = once(cands)
    groups = ws.grouped(cands)
    mf.log(f"{len(cands)} listings of {len(groups)} shops in Michigan")
    lonlat = np.array([TO_LL.transform(*c["xy"]) for c in cands])
    with ThreadPoolExecutor(3) as ex:
        buildings = ex.submit(cached, "buildings", lambda: mf.near("buildings", "building", ["geometry", "class", "names"], lonlat))
        roads = ex.submit(cached, "roads", lambda: mf.near("transportation", "segment", [
            "geometry", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat))
        around = ex.submit(cached, "around", lambda: mf.near("places", "place", cols, lonlat))
        town = mf.Town(buildings.result(), roads.result(), [])
        around = around.result().to_pylist()
    town.cls = ["roof" if c in NO_HOME else c for c in town.cls]        # (ws.home() passes over roofs)
    mf.log(f"{len(town.g)} buildings, {len(town.lines)} roads, {len(around)} places around them")

    others = [p for p in around if p["confidence"] >= 0.6 and p["operating_status"] != "permanently_closed" and isinstance(what(p), str)
              and not ws.NOBODY.search(p["basic_category"] or "atm") and not GUN_NAME.search(p["names"]["primary"])]
    tree = shapely.STRtree([shapely.Point(TO_M.transform(g.x, g.y)) for g in (shapely.from_wkb(p["geometry"]) for p in others)])
    others = [p["names"]["primary"] for p in others]
    chains = []
    for chain in CHAINS:
        file = a.out.with_name(chain + ".json")
        chains += [shapely.Point(s[0], s[1]) for s in json.loads(file.read_text())["stores"]]
    chains = shapely.STRtree(chains)

    count, homes, homeless = Counter(), defaultdict(list), []
    for g in groups:
        # Whoever takes pawns is a pawn shop, guns or not.
        kind = PAWN if any(c["what"] == PAWN for c in g) else GUNS
        big = any(BIG_NAME.search(c["name"]) for c in g)
        i, at = ws.home(town, g)
        (homes[i] if i >= 0 else homeless).append({"at": at, "g": g, "kind": kind, "big": big})
    stores = []
    for i, list_ in homes.items():
        first = list_[0]["g"][0]
        if len(chains.query(town.g[i], "intersects")):
            count["in a store of another chain"] += 1
            mf.log("  another chain has the building of", first["name"], first["at"])
            continue
        near = ws.neighbors(town, i, others, tree)
        area = town.area[i]
        if all(s["kind"] == GUNS and not s["big"] for s in list_) and from_home(town, i, near, tree, first["name"]):
            count["works from home"] += 1
            mf.log("  at home:", first["name"], "|", first["at"], round(area), town.cls[i])
            continue
        share = len(near) >= (1 if area > 700 else 2) and area > 320 and (len(near) > 3 or not list_[0]["big"])
        list_.sort(key=lambda s: -s["g"][0]["conf"])
        count["same building twice"] += len(list_) - 1           # the game has room for one
        s = max(list_, key=lambda s: s["kind"])
        stores.append((s["at"], i, town.g[i], share, s["g"][0], s["kind"], s["big"]))
        if share and area > 4000 or area > 2500:
            mf.log("  in a big building:", s["g"][0]["name"], "|", s["g"][0]["at"], round(area), "m2 with", len(near), "others", town.name[i], town.cls[i])
    for s in homeless:
        c = s["g"][0]
        far = min(np.hypot(*(o[0] - s["at"])) for o in stores)
        if far < 150 or c["conf"] < 0.7:
            count["no building, close to another or weak"] += 1
            continue
        k = town.main_road(shapely.Point(s["at"]), 90.0)
        if k < 0 or town.roads[k][0] in ("residential", "unclassified") and s["kind"] == GUNS:
            count["no building, not on a business street"] += 1
            continue
        g = town.lay_out(s["at"])
        mf.log("  no building at", c["name"], "|", c["at"], "-> new one" if g else "-> no room")
        count["new building" if g else "no room"] += 1
        if g:
            stores.append((s["at"], -1, g, False, c, s["kind"], s["big"]))
    mf.log(dict(count))

    out = []
    for at, i, g, share, c, kind, big in stores:
        p = shapely.Point(at)
        if not g.contains(p):
            p = shapely.ops.nearest_points(g.buffer(-1.0) if not g.buffer(-1.0).is_empty else g, p)[0] if share else g.representative_point()
        ring = [round(float(v), 1) for q in list(g.exterior.coords)[:4] for v in q] if i < 0 else 0
        sign = town.sign(g, i)
        if sign and share:
            sign[3] = 0
        out.append([round(p.x, 1), round(p.y, 1), int(share), sign, ring, kind, big])
    # Each kind on its own line through the state.
    for kind in (GUNS, PAWN):
        some = [s for s in out if s[5] == kind]
        n = 0
        for k in np.argsort(ws.winding(np.array([s[:2] for s in some])), kind="stable"):
            some[k][5] = [kind, BARE_ARMS if some[k][6] else n % 4]
            n += not some[k][6]
    for s in out:
        s[5] = s[5][0] * 4 + s[5][1]
        s.pop()
    # Two signs of shops side by side must not stand in one place, nor on another chain's.
    taken = []
    for chain in CHAINS:
        for s in json.loads(a.out.with_name(chain + ".json").read_text())["stores"]:
            taken += [v[:2] for v in s if isinstance(v, list) and len(v) == 4]
    for s in out:
        if s[3]:
            if any(np.hypot(s[3][0] - x, s[3][1] - y) < 6.0 for x, y in taken):
                s[3] = 0
            else:
                taken.append(s[3][:2])
    out.sort()
    a.out.write_text('{"stores": [\n' + ",\n".join(json.dumps(s, separators=(",", ":")) for s in out) + "\n]}\n")
    area = [town.area[s[1]] for s in stores if s[1] >= 0 and not s[3]]
    mf.log("areas of whole buildings:", np.percentile(area, [0, 5, 25, 50, 75, 95, 100]).round())
    mf.log(f"{len(out)} shops: {sum(s[5] < 4 for s in out)} gun stores, {sum(s[5] >= 4 for s in out)} pawn shops; of each chain {[sum(s[5] == b for s in out) for b in range(8)]}; "
           f"{sum(s[2] for s in out)} share a building, {sum(s[4] != 0 for s in out)} new buildings, {sum(s[3] != 0 for s in out)} with a sign at the road "
           f"({sum(s[3][3] for s in out if s[3])} tall)")


if __name__ == "__main__":
    main()
