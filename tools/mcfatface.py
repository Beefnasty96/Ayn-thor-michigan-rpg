#!/usr/bin/env python3
"""Finds every McDonald's in Michigan, so that the game can turn it into a McFatface restaurant,
every Wendy's, which becomes a Clown Bitch, every Taco Bell, which becomes a Taco Shell, and every
Burger King, which becomes a Burger Queen.

  python3 -I tools/mcfatface.py --out game/data/mcfatface.json
  python3 -I tools/mcfatface.py --chain clownbitch --out game/data/clownbitch.json
  python3 -I tools/mcfatface.py --chain tacoshell --out game/data/tacoshell.json
  python3 -I tools/mcfatface.py --chain burgerqueen --out game/data/burgerqueen.json

Two independent open sources are put together: Overture's places (businesses, from Meta, Microsoft,
Foursquare and AllThePlaces) and the buildings that carry the name in OpenStreetMap. Each
restaurant is matched to the footprint it is in. Where the map has no building yet, a new one is
laid out beside the road. For each restaurant the place of the tall sign is worked out too: at the
edge of the main road, clear of buildings and other roads.

The result ships with the game and is used on top of the map packs, which don't change:
  {"stores": [[x, y, share, sign, build], ...]}
    x, y   a point in the building (EPSG:3078, meters)
    share  1 if it shares the building with another business (petrol station, supermarket)
    sign   [x, y, direction of the road there in degrees, 1 if tall for a highway] or 0
    build  0, or the corners [x0, y0, x1, y1, ...] of a building the map lacks (front edge first)
"""
from __future__ import annotations

import argparse
import json
import math
import re
import sys
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow as pa
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.parquet as pq
import shapely
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402
from build_tiles import TO_LL, TO_M, one_way, road_width, to_meters  # noqa: E402

BBOX = (-90.45, 41.69, -82.4, 48.3)
# Who a Taco Bell shares its kitchen with.
PARTNERS = r"(kfc|kentucky fried chicken|pizza hut|long john silver[’'`]?s|a ?& ?w)"
# Our name -> (its real name exactly, what to look for)
CHAINS = {"mcfatface": (r"^mc ?donald[’'`]?s?( restaurants?)?$", "(?i)mc ?donald"),
          "clownbitch": (r"^wendy[’'`]?s( restaurants?| old fashioned hamburgers)?$", "(?i)wendy"),
          "tacoshell": (r"^(" + PARTNERS + r"\W+(and )?)?taco ?bell( express| cantina| restaurants?)?(\W+(and )?" + PARTNERS + r")?$", "(?i)taco ?bell"),
          "burgerqueen": (r"^burger ?king[’'`]?s?( restaurants?)?$", "(?i)burger ?king")}
# Listed in one source only: how sure that one has to be, and how far from a certain one (meters).
STRICT = {"tacoshell": (0.92, 700.0)}
CHAIN = "mcfatface"
NAME = re.compile(CHAINS[CHAIN][0], re.I)
FOOD = re.compile(r"food|restaurant|burger|coffee|cafe|eat")
NO_HOME = {"roof", "carport", "house", "detached", "residential", "garage", "garages", "shed", "apartments",
           "church", "parking", "university", "school", "hospital", "semidetached_house", "terrace"}
NEAR_LAT = 0.0022            # degrees around a restaurant that buildings and roads are read in
MAIN = {"trunk": 6, "primary": 5, "secondary": 4, "tertiary": 3, "unclassified": 1.5, "residential": 1}
T0 = time.time()


def log(*a):
    print(f"[{time.time() - T0:5.0f} s]", *a, flush=True)


def in_bbox():
    return ((pc.field("bbox", "xmin") < BBOX[2]) & (pc.field("bbox", "xmax") > BBOX[0])
            & (pc.field("bbox", "ymin") < BBOX[3]) & (pc.field("bbox", "ymax") > BBOX[1]))


def dataset(theme, typ):
    return ds.dataset(f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}/theme={theme}/type={typ}/",
                      filesystem=sources._s3(), format="parquet")


def cached(cache: Path, name, make, chain=None):
    path = cache / f"{chain or CHAIN}_{name}_{sources.OVERTURE_RELEASE}.parquet"
    if not path.exists():
        cache.mkdir(parents=True, exist_ok=True)
        pq.write_table(make(), path)
    return pq.read_table(path)


def by_name(theme, typ, cols, name=None):
    """Everything of a layer with the chain's name (or of that brand)."""
    name = name or CHAINS[CHAIN][1]
    d = dataset(theme, typ)
    hit = pc.match_substring_regex(pc.field("names", "primary"), name)
    if "brand" in d.schema.names:
        hit = hit | pc.match_substring_regex(pc.field("brand", "names", "primary"), name)
    return d.to_table(columns=cols, filter=in_bbox() & hit)


def near(theme, typ, cols, lonlat):
    """The part of a layer whose boxes come close to one of the points."""
    d = dataset(theme, typ)
    f = in_bbox()
    groups = [g for fr in d.get_fragments(filter=f) for g in fr.split_by_row_group(f)]
    scale = np.array([0.73, 1.0])
    tree = cKDTree(lonlat * scale)

    def read(g):
        t = g.to_table(columns=cols + ["bbox"], filter=f, use_threads=False)
        b = t["bbox"].combine_chunks()
        lo = np.c_[b.field("xmin").to_numpy(), b.field("ymin").to_numpy()] * scale
        hi = np.c_[b.field("xmax").to_numpy(), b.field("ymax").to_numpy()] * scale
        far, _ = tree.query((lo + hi) / 2)
        return t.filter(pa.array(far < NEAR_LAT + np.hypot(*(hi - lo).T) / 2)).drop(["bbox"])

    with ThreadPoolExecutor(12) as ex:
        return pa.concat_tables([t for t in ex.map(read, groups) if t.num_rows])


# ------------------------------------------------------------------ which ones are real

def candidates(places, named, inside):
    """[{"xy", "sure", "place"}]: restaurants of both sources in Michigan, best evidence first."""
    out, why = [], Counter()
    for p in places.to_pylist():
        name = p["names"]["primary"].strip()
        brand = ((p["brand"] or {}).get("names") or {}).get("primary") or ""
        food = FOOD.search(p["basic_category"] or "")
        # (anybody can be called Wendy: a hairdresser is no restaurant)
        if not (NAME.match(name) and (CHAIN == "mcfatface" or food or NAME.match(brand)) or (NAME.match(brand) and food)):
            why["another business"] += 1
            continue
        if p["operating_status"] == "permanently_closed":
            why["closed for good"] += 1
            continue
        g = shapely.from_wkb(p["geometry"])
        xy = TO_M.transform(g.x, g.y)
        if not shapely.contains_xy(inside, *xy):
            why["outside Michigan"] += 1
            continue
        from_site = any(s["dataset"] == "AllThePlaces" for s in p["sources"])
        out.append({"xy": np.array(xy), "place": True, "conf": 1.5 if from_site else p["confidence"],
                    "sure": from_site or p["confidence"] >= 0.85,
                    "at": ((p["addresses"] or [{}])[0].get("freeform") or "") + ", "
                    + ((p["addresses"] or [{}])[0].get("locality") or "")})
    for b in named.to_pylist():
        if NAME.match(b["names"]["primary"].strip()):
            c = to_meters(shapely.from_wkb(b["geometry"])).representative_point()
            if shapely.contains_xy(inside, c.x, c.y):
                out.append({"xy": np.array([c.x, c.y]), "place": False, "conf": 2.0, "sure": True, "at": "OpenStreetMap"})
    log("left out:", dict(why))
    out.sort(key=lambda c: -c["conf"])
    return out


class Town:
    """Buildings and roads around the restaurants."""

    def __init__(self, buildings, roads, others):
        g = [to_meters(x) for x in shapely.from_wkb(buildings["geometry"].to_numpy(zero_copy_only=False))]
        self.g = np.array(g, dtype=object)
        self.area = shapely.area(self.g)
        self.cls = [c or "" for c in buildings["class"].to_pylist()]
        self.name = [(n or {}).get("primary") or "" for n in buildings["names"].to_pylist()]
        self.tree = shapely.STRtree(self.g)
        self.gone = {int(i) for p in others for i in self.tree.query(shapely.Point(p), "within")}     # to other chains
        self.roads, self.lines, self.half = [], [], []
        for r in roads.to_pylist():
            if r["subtype"] != "road" or r["class"] in ("footway", "path", "steps", "cycleway", "bridleway"):
                continue
            link = r["subclass"] == "link"
            way = one_way(r["access_restrictions"])
            self.roads.append((r["class"], link))
            self.lines.append(to_meters(shapely.from_wkb(r["geometry"])))
            self.half.append(road_width(r["class"], link, way != 0, r["width_rules"]) / 2)
        self.lines = np.array(self.lines, dtype=object)
        self.half = np.array(self.half)
        self.road_tree = shapely.STRtree(self.lines)

    def home(self, c):
        """The building of a candidate: (index or -1, why not)."""
        pt = shapely.Point(c["xy"])
        best, least = -1, 1e9
        for i in self.tree.query(pt, "dwithin", 45.0):
            if int(i) in self.gone:
                continue
            d = shapely.distance(self.g[i], pt)
            mine = bool(NAME.match(self.name[i]))
            other = self.name[i] != "" and not mine
            if not mine and self.cls[i] in NO_HOME or self.area[i] < 110 or (d > 0 and (other or self.area[i] > 1300)):
                continue
            score = d + (0 if 200 < self.area[i] < 1000 else 12) - (60 if mine else 0)
            if score < least:
                best, least = i, score
        if best >= 0 and self.name[best] and not NAME.match(self.name[best]):
            if self.area[best] < 1000 or c["conf"] < 0.9:
                return -1, "another business is there now"
        if best >= 0 and not c["sure"] and (shapely.distance(self.g[best], pt) > 0 or self.area[best] > 1300):
            return -1, "old entry, no building fits"
        if best >= 0 and self.area[best] > 1300 and not self.name[best] and c["conf"] < 0.95:
            return -1, "in a large building of something else"
        return best, "no building there"

    def shares(self, i):
        """True if the restaurant is one of several businesses in building i."""
        if NAME.match(self.name[i]):
            return False
        if self.area[i] > 1300 or self.name[i]:
            return True
        # The canopy over the pumps of a petrol station, close to a building too big for one.
        return self.area[i] > 640 and any(self.cls[k] == "roof" and self.area[k] > 140
                                          for k in self.tree.query(self.g[i], "dwithin", 30.0))

    def clear(self, shape, gap, own=-1):
        """No building within `gap` meters of shape and no road on it."""
        if any(k != own for k in self.tree.query(shape, "dwithin", gap)):
            return False
        for k in self.road_tree.query(shape, "dwithin", 25.0):
            if shapely.distance(self.lines[k], shape) < self.half[k] + 0.8:
                return False
        return True

    def main_road(self, pt, within=130.0):
        """The road the restaurant is on: big and close."""
        best, most = -1, 0.0
        for k in self.road_tree.query(pt, "dwithin", within):
            cls, link = self.roads[k]
            if cls not in MAIN or link:
                continue
            worth = MAIN[cls] ** 0.5 / (25.0 + shapely.distance(self.lines[k], pt))
            if worth > most:
                best, most = k, worth
        return best

    def sign(self, shape, own, within=130.0):
        """Where the tall sign stands: [x, y, degrees, tall]."""
        pt = shape.centroid
        k = self.main_road(pt, within)
        if k < 0:
            return 0
        line = self.lines[k]
        s0 = shapely.line_locate_point(line, pt)
        tall = any(self.roads[q][0] in ("motorway", "trunk") for q in self.road_tree.query(pt, "dwithin", 230.0))
        for off in (3.4, 5.5, 8.0, 11.0, 15.0):
            for ds_ in (12, -12, 20, -20, 5, -5, 28, -28, 38, -38):
                s = s0 + ds_
                if not 0 < s < line.length:
                    continue
                a, b = shapely.line_interpolate_point(line, [max(s - 1, 0), min(s + 1, line.length)])
                t = np.array([b.x - a.x, b.y - a.y]) / max(a.distance(b), 1e-6)
                n = np.array([-t[1], t[0]])
                m = np.array([(a.x + b.x) / 2, (a.y + b.y) / 2])
                if n @ (np.array([pt.x, pt.y]) - m) < 0:
                    n = -n
                q = m + n * (self.half[k] + off)
                if self.clear(shapely.Point(q).buffer(1.9), 0.8):
                    return [round(q[0], 1), round(q[1], 1), round(math.degrees(math.atan2(t[1], t[0])), 1), int(tall)]
        return 0

    def lay_out(self, xy):
        """A new building near xy, its short front to the main road. None if there is no room."""
        pt = shapely.Point(xy)
        k = self.main_road(pt, 200.0)
        if k < 0:
            return None
        line = self.lines[k]
        a, b = shapely.line_interpolate_point(line, np.clip(shapely.line_locate_point(line, pt) + np.array([-2, 2]), 0, line.length))
        t = np.array([b.x - a.x, b.y - a.y]) / a.distance(b)
        n = np.array([-t[1], t[0]])
        if n @ (xy - np.array([a.x, a.y])) < 0:
            n = -n
        steps = [(u, v) for u in range(-60, 61, 6) for v in range(-48, 49, 6)]
        for u, v in sorted(steps, key=lambda s: math.hypot(*s)):
            c = xy + t * u + n * v
            ring = [c + t * x + n * y for x, y in ((-6.5, -14), (6.5, -14), (6.5, 14), (-6.5, 14))]
            room = shapely.Polygon([c + t * x + n * y for x, y in ((-12, -18), (12, -18), (12, 18), (-12, 18))])
            if self.clear(room, 1.0):
                return shapely.Polygon(ring)
        return None


def main():
    global CHAIN, NAME
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--chain", choices=CHAINS, default=CHAIN)
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    CHAIN = a.chain
    NAME = re.compile(CHAINS[CHAIN][0], re.I)
    with ThreadPoolExecutor(3) as ex:
        places = ex.submit(cached, a.cache, "places", lambda: by_name("places", "place", [
            "geometry", "names", "basic_category", "confidence", "brand", "addresses", "operating_status", "sources"]))
        named = ex.submit(cached, a.cache, "named", lambda: by_name("buildings", "building", ["geometry", "names"]))
        inside = ex.submit(sources.michigan_boundary, to_meters)
        places, named, inside = places.result(), named.result(), inside.result()
    shapely.prepare(inside)
    cands = candidates(places, named, inside)
    log(f"{sum(c['place'] for c in cands)} places, {sum(not c['place'] for c in cands)} named buildings in Michigan")
    lonlat = np.array([TO_LL.transform(*c["xy"]) for c in cands])
    buildings = cached(a.cache, "buildings", lambda: near("buildings", "building", ["geometry", "class", "names"], lonlat))
    log(f"{buildings.num_rows} buildings around them")
    roads = cached(a.cache, "roads", lambda: near("transportation", "segment", [
        "geometry", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat))
    # What the chains before this one have is taken: two in one building would be one too many for the game.
    others = [s[:2] for name in list(CHAINS)[:list(CHAINS).index(CHAIN)] if (a.out.parent / f"{name}.json").exists()
              for s in json.loads((a.out.parent / f"{name}.json").read_text())["stores"]]
    town = Town(buildings, roads, others)
    log(f"{len(town.lines)} roads around them")

    stores, taken, count, both = [], {}, Counter(), Counter()
    homeless = []
    for c in cands:
        i, why = town.home(c)
        if i < 0:
            homeless.append((c, why))
        elif i in taken:
            taken[i].add(c["place"])
            count["same building twice"] += 1
        else:
            taken[i] = {c["place"]}
            stores.append((c, i, town.g[i], town.shares(i)))
    for c, why in homeless:
        far = min(shapely.distance(s[2], shapely.Point(c["xy"])) for s in stores)
        if far < 250:
            count["near one that is already in"] += 1
            continue
        if not c["sure"] or why != "no building there":
            count[why] += 1
            continue
        g = town.lay_out(c["xy"])
        log("no building at", c["at"], "-> new one" if g else "-> no room")
        if g:
            stores.append((c, -1, g, False))
    for s in taken.values():
        both["both sources" if len(s) == 2 else "places only" if True in s else "OpenStreetMap only"] += 1
    if CHAIN in STRICT:
        least, apart = STRICT[CHAIN]
        certain = shapely.MultiPoint([shapely.Point(c["xy"]) for c in cands if c["conf"] > 1.0])
        firm = []
        for s in stores:
            alone = s[0]["conf"] <= 1.0 and shapely.distance(certain, s[2]) > 25.0
            if alone and (s[0]["conf"] < least or shapely.distance(certain, s[2]) < apart):
                log("weak listing:", s[0]["at"], round(s[0]["conf"], 2))
                count["weak listing"] += 1
            else:
                firm.append(s)
        stores = firm
    log("dropped:", dict(count))
    log("evidence:", dict(both))
    for c, i, g, share in stores:
        if share:
            log("  shared building:", c["at"], town.name[i], round(town.area[i]), "m2")
    out = []
    for c, i, g, share in stores:
        p = shapely.Point(c["xy"])
        p = p if g.contains(p) else g.representative_point()
        ring = [round(float(v), 1) for q in list(g.exterior.coords)[:4] for v in q] if i < 0 else 0
        out.append([round(p.x, 1), round(p.y, 1), int(share), town.sign(g, i), ring])
    out.sort()
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text('{"stores": [\n' + ",\n".join(json.dumps(s, separators=(",", ":")) for s in out) + "\n]}\n")
    log(f"{len(out)} restaurants, {sum(s[2] for s in out)} in shared buildings, {sum(s[4] != 0 for s in out)} new buildings, "
        f"{sum(s[3] != 0 for s in out)} with a tall sign ({sum(s[3][3] for s in out if s[3])} by a highway)")


if __name__ == "__main__":
    main()
