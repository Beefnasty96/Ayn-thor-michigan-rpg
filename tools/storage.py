#!/usr/bin/env python3
"""Finds Michigan's self storage places and U-Haul stores, so that the game can turn them into parodies of themselves.

  python3 tools/storage.py --packs path/to/packs --out game/data/storage.json

From Overture's places (businesses, from Meta, Microsoft, Foursquare and AllThePlaces) and Overture's buildings. A listing is only a
point; what belongs to it are the long narrow buildings around it, side by side, or the large building it lies in. Movers, cold
stores, warehouses of companies and containers that are brought to people's homes are left out.

The result ships with the game and is used on top of the map packs, which don't change:
  {"sites": [{"x", "y"    where its buildings are measured from (EPSG:3078, meters, whole)
              "n"         which chain: number in NAMES of game/scripts/self_storage.gd
              "s"         [x, y, degrees, tall] of the sign by the road (from x, y of the place), or 0
              "d"         1: rents moving trucks as well (a U-Haul dealer)
              "b"         its buildings, each a rectangle: [x, y, degrees, length, width, floor, height, kind, unit, left, right, front, back]
                            x, y      its middle, from the site's; degrees: which way its front looks
                            floor     above the sea, height: from there to the eaves
                            kind      0 a row of units, 1 a row with the office at its front, 2 a hall with units inside, 3 one with an office,
                                      4 a store for movers with units behind it
                            unit      how wide its units are, about
                            left      the units along its left side as one sees it from the front, from the front to the back: "1" has a
                                      door to the outside, "0" has none (something stands there); "" if no units are along this side
                            front, back   for halls: the same for pieces of about 3 m of those walls, from the left to the right
              "o"         outlines of what stood there before, on the map: a point in each [x, y, ...]
              "f"         fences: [[x, y, x, y, ...], ...]
              "g"         gates in them: [[x, y, x, y], ...]}, ...],
   "dealers": [[x, y, degrees, tall, seed], ...]}    signs of the shops that rent out U-Haul's trucks on the side
"""
from __future__ import annotations

import argparse
import json
import math
import re
import struct
import zipfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import shapely
from scipy.spatial import cKDTree

import ground as land
import hotel_list
import mcfatface as mf
import wings
from build_tiles import TO_LL, to_meters
from hospitals import Ground
from weed_shops import winding

ROW, ROW_OFFICE, HALL, HALL_OFFICE, STORE = range(5)
UHOWL = 0
# The chains: number in the game, and the names of the real ones they are.
CHAINS = [(1, r"^(national )?public storage"), (2, r"extra ?space|life storage"), (3, r"cube ?smart"), (4, r"storage sense"), (5, r"national storage"),
          (6, r"simply self"), (7, r"storage ?mart|storage of america|storage rentals of america|\bsroa\b"), (8, r"store space|storage pros|smart ?stop|compass self|devon self|prime storage|istorage|safe ?guard|secur ?care|"
                                                                                                         r"five star store|my ?storage|u-store mi|stor ?smart|guardian storage|storage north|national mini")]
OWN = 9                      # from here on: the ones without a chain
OWN_NAMES = 14               # and how many names they share

SAYS = re.compile(r"storage|\bstor(e|)[- ]?(it|all|more|away|age|n|and|&)\b|\bu[- ]?stor|\bsto[- ]|\bstor\b|store ?(it|your|away|n|&|and)\b|storehaus|lock[- ]?(it|up|n|&)|\bstow|mini[- ]?(ware|stor)|self[- ]?stor|spare room|space (place|cubed)|"
                  r"place with space|your attic|personal vault|car cave|lockers\b|moo my stuff|safe[- ]t[- ]lock|lock and roll|\bbunkers\b|staylock", re.I)
SELF = re.compile(r"self[- ]?(storage|service storage|stor)|mini[- ]?(storage|warehouse)|\bstor[- ]|u[- ]?stor|storage (unit|center|place|depot|solutions)|store ?(it|n|&|and)", re.I)
NOT = re.compile(r"\bcold\b|fruit|apple|grain|frozen|\breefer|freez|record|document|shred|archive|data\b|cloud|energy|batter(y|ies)|pumped|basin|cord ?blood|\bwine\b(?! country)|\bgas storage|fuel|propane|tank|"
                 r"mov(ing|ers?)\b(?!.*(u-?haul|self))|two men|relocat|van lines|haul(ing|s)?\b(?<!u-haul)(?<!uhaul)|freight|logistic|distribut|warehousing|deliver|packing|pack[- ]rat|\bpods\b|zippy|smart ?box|units moving|portable|"
                 r"container|mobile storage|shelving|\brack|cabinet|closet|organiz|building supply|prefab|storage buildings|\bsheds?\b|barns?\b(?!.*storage)|seals\b|storage systems|control systems|"
                 r"1-?800|find local|\.com\b|sparefoot|consult|realty|bookkeep|church|for the table|apartment|estates\b|deposit|gun safe|evidence|salt|auction|township hall|water treatment|"
                 r"junk removal|dumpster|disposal|transfer|towing|cars? rent|collegeboxes|carshare|repair|car wash|hardware|bakery|museum|cemetery|memorial", re.I)
UHAUL = re.compile(r"\bu[- ]?haul", re.I)
STORE_NAME = re.compile(r"^u[- ]?haul ?(moving|storage|of|at|truck sales|trailer hitch|$)|^(truck sales|trailer hitches|propane refill) at u-haul|^collegeboxes at u-?haul", re.I)
TRADES = {"self_storage_facility", "storage_facility", "boat_storage_facility", "rv_storage_facility", "automotive_storage_facility", "b2b_transportation_and_storage_service"}
# Buildings that are no storage, whatever is listed there.
NEVER = {"house", "detached", "semidetached_house", "bungalow", "terrace", "cabin", "farm", "static_caravan", "houseboat", "residential", "apartments", "dormitory", "roof", "carport", "school", "university",
         "college", "hospital", "church", "chapel", "hotel", "parking", "stadium", "library", "fire_station", "supermarket", "greenhouse", "silo", "storage_tank", "government", "public", "civic", "hangar",
         "train_station", "kindergarten", "grandstand", "pavilion", "cowshed", "stable", "sty"}
PUBLIC = {"motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "residential", "living_street"}
WIDEST_ROW = 14.6            # wider ones have a way through the middle, with doors on both sides of it
UNIT = 3.05                  # ten feet
FREE = 3.2                   # this much room is before a door
STEP = 0.5                  # the ground under one building may be this uneven: long rows go down a slope in steps
LONGEST = 75.0
MOST_INSIDE = 9000.0         # m2; larger ones are warehouses with somebody's office


def listings(places, inside):
    out, dealers, why = [], [], Counter()
    for p in places.to_pylist():
        name = ((p["names"] or {}).get("primary") or "").strip()
        tax = (p["taxonomy"] or {}).get("primary") or ""
        g = shapely.from_wkb(p["geometry"])
        g = to_meters(g)
        if not name or not shapely.contains_xy(inside, g.x, g.y):
            continue
        brand = ((p["brand"] or {}).get("names") or {}).get("primary") or ""
        c = {"xy": np.array([g.x, g.y]), "name": name, "conf": float(p["confidence"] or 0), "sure": tax == "self_storage_facility" or bool(SELF.search(name)), "store": False, "dealer": False}
        if p["operating_status"] == "permanently_closed":
            why["closed for good"] += 1
        elif UHAUL.search(name) or brand == "U-Haul":
            c["store"] = bool(STORE_NAME.search(name)) and "neighborhood" not in name.lower()
            if c["store"] and c["conf"] >= 0.5:
                c["sure"] = True
                out.append(c)
            elif c["conf"] >= 0.5 and not re.search("kauhaula|carshare|car rent", name, re.I):
                c["dealer"] = True
                dealers.append(c)
                if re.search("stor", re.sub("(?i)neighborhood dealer", "", name), re.I):
                    out.append(c)
        elif NOT.search(name) and not re.search(r"self[- ]storage|mini[- ]storage|storage units", name, re.I):
            why["another trade"] += 1
        elif not (SAYS.search(name) or tax == "self_storage_facility"):
            why["does not say storage"] += 1
        elif tax not in TRADES and not SELF.search(name) and not (tax in ("", "warehouse") and SAYS.search(name)):
            why["listed as something else"] += 1
        elif c["conf"] < 0.4:
            why["weak listing"] += 1
        else:
            out.append(c)
    mf.log("listings left out:", dict(why))
    out.sort(key=lambda c: (-c["store"], -c["sure"], -c["conf"]))
    return out, dealers


# ------------------------------------------------------------------ the shapes of buildings

class Map:
    def __init__(self, cache, near):
        with ThreadPoolExecutor(2) as ex:
            b = ex.submit(mf.cached, cache, "buildings", lambda: mf.near("buildings", "building", ["id", "geometry", "class", "subtype", "names", "height", "num_floors"], near), "storage")
            r = ex.submit(mf.cached, cache, "roads", lambda: mf.near("transportation", "segment", ["geometry", "subtype", "class", "subclass", "width_rules", "access_restrictions", "names"], near), "storage")
            b, r = b.result(), r.result()
        # (All at once is many times faster than one by one.)
        self.g = to_meters(shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False)))
        self.g = np.array([max(shapely.get_parts(g), key=lambda q: q.area) if g.geom_type == "MultiPolygon" else g for g in self.g], dtype=object)
        self.area = shapely.area(self.g)
        self.cls = [c or "" for c in b["class"].to_pylist()]
        self.name = [(n or {}).get("primary") or "" for n in b["names"].to_pylist()]
        self.high = [h or (n or 0) * 3.2 for h, n in zip(b["height"].to_pylist(), b["num_floors"].to_pylist())]
        self.floors = b["num_floors"].to_pylist()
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
        self.full = self.area / np.maximum(shapely.area(box), 1e-3)
        never = np.array([k in NEVER for k in self.cls])
        self.row = ok & ~never & (self.full > 0.85) & (self.wide > 2.7) & (self.wide < 18.5) & (self.long > 13.5) & (self.long > 2.4 * self.wide)
        self.never = never
        r = r.filter(pc.equal(r["subtype"], "road"))
        kinds = r["class"].to_pylist()
        keep = np.array([k not in ("footway", "path", "steps", "cycleway", "bridleway", "sidewalk") for k in kinds])
        self.lines = to_meters(shapely.from_wkb(r["geometry"].to_numpy(zero_copy_only=False)[keep]))
        rows = [x for x, k in zip(r.to_pylist(), keep) if k]
        self.roads = [(x["class"], x["subclass"] == "link") for x in rows]
        self.half = np.array([mf.road_width(x["class"], x["subclass"] == "link", mf.one_way(x["access_restrictions"]) != 0, x["width_rules"]) / 2 for x in rows])
        self.public = np.array([k[0] in PUBLIC for k in self.roads])
        self.road_tree = shapely.STRtree(self.lines)

    clear, main_road, sign = mf.Town.clear, mf.Town.main_road, mf.Town.sign

    def cut_off(self, a, b):
        """Is a public road between two places? (Addresses often lie on the road itself.)"""
        line, here = shapely.LineString([a, b]), shapely.Point(a)
        return any(self.public[k] and shapely.distance(self.lines[k], here) > 6.0 for k in self.road_tree.query(line, "intersects"))

    def cluster(self, start, gone):
        """The rows that stand side by side with these."""
        found, look = set(start), list(start)
        while look:
            i = look.pop()
            reach = 22.0 if self.long[i] > 24 else 12.0
            for k in self.tree.query(self.g[i], "dwithin", reach):
                k = int(k)
                if k in found or k in gone or not self.row[k] or self.name[k] and not SAYS.search(self.name[k]):
                    continue
                turn = abs(self.way[i] - self.way[k]) % 90
                if min(turn, 90 - turn) > 5.0 or self.long[k] < 24 and self.long[i] < 24 and len(found) > 2 and max(self.long[list(found)]) < 24:
                    continue
                if self.cut_off(self.mid[i], self.mid[k]):
                    continue
                found.add(k)
                look.append(k)
        return found


def sites(cands, town, gone):
    """Which buildings each listing has. [{"rows": [...], "hall": index or -1, "at", "who": [listings]}, ...]"""
    out, owner, why = [], {}, Counter()
    for c in cands:
        pt = shapely.Point(c["xy"])
        near = [int(i) for i in town.tree.query(pt, "dwithin", 125.0)]
        in_ = [i for i in near if shapely.distance(town.g[i], pt) <= 4.0]
        mine = next((owner[i] for i in in_ if i in owner), None)
        if mine is None and not c["store"]:
            mine = min(((shapely.distance(town.g[i], pt), owner[i]) for i in near if i in owner), default=(1e9, None))
            mine = mine[1] if mine[0] < 40.0 else None
        if mine is not None:
            out[mine]["who"].append(c)
            why["same place"] += 1
            continue
        rows, hall = set(), -1
        # The big chains stand in what was a large store or a factory before.
        chain = c["store"] or c["conf"] > 0.9 and any(re.search(w, c["name"], re.I) for _, w in CHAINS)
        most = 3 * MOST_INSIDE if chain or c["sure"] and c["conf"] > 0.95 else MOST_INSIDE
        here = [i for i in in_ if i not in gone and not town.never[i] and 230 < town.area[i] < most and town.wide[i] > 9.0]
        if c["store"]:
            called = [(shapely.distance(town.g[i], pt), i) for i in near if UHAUL.search(town.name[i]) and i not in gone and town.area[i] > 230]
            if called and min(called)[1] in owner:
                out[owner[min(called)[1]]]["who"].append(c)
                why["same place"] += 1
                continue
            here = [min(called)[1]] if called else here
        if not c["store"]:
            seeds = [i for i in in_ if town.row[i] and i not in gone]
            if not seeds:
                far = [(shapely.distance(town.g[i], pt) - min(town.long[i], 60) * 0.5, i) for i in near if town.row[i] and i not in gone and i not in owner and town.long[i] > 17
                       and (town.long[i] > 24 or shapely.distance(town.g[i], pt) < 40) and (not town.name[i] or SAYS.search(town.name[i])) and not town.cut_off(c["xy"], town.mid[i])]
                seeds = [min(far)[1]] if far else []
            if seeds:
                rows = town.cluster(seeds, gone | set(owner))
                long = [i for i in rows if town.long[i] > 24]
                # Mobile homes also stand side by side.
                if len(rows) > 6 and len(long) < 0.4 * len(rows) or not long and not (len(rows) >= 2 and c["sure"]) and not (in_ and c["sure"]):
                    rows = set()
        big = max(here, key=lambda i: town.area[i], default=-1)
        if big >= 0 and big not in rows and (c["store"] or c["sure"] and c["conf"] > 0.55):
            other = town.name[big] and not SAYS.search(town.name[big]) and not UHAUL.search(town.name[big])
            if not other or c["store"] and c["conf"] > 0.9:
                hall = big
        if c["store"] and hall < 0:
            beside = [i for i in near if i in owner and out[owner[i]]["who"][0]["store"]]
            if beside:
                out[owner[beside[0]]]["who"].append(c)
                why["same place"] += 1
                continue
        if hall < 0 and not rows and (c["store"] or c["sure"] and c["conf"] > 0.8):
            close = [(shapely.distance(town.g[i], pt), i) for i in near if i not in gone and i not in owner and not town.never[i] and (230 if c["store"] else 330) < town.area[i] < most
                     and town.wide[i] > 9 and not town.name[i] and shapely.distance(town.g[i], pt) < (90 if chain else 30) and not town.cut_off(c["xy"], town.mid[i])]
            hall = min(close)[1] if close else -1
        if c["store"] and hall >= 0:
            # The rows behind the store belong to it.
            beside = [int(i) for i in town.tree.query(town.g[hall], "dwithin", 30.0) if town.row[i] and i != hall and i not in gone and i not in owner and town.long[i] > 24]
            rows = town.cluster(beside, gone | set(owner) | {hall}) - {hall} if beside else set()
        if not rows and hall < 0:
            why["no buildings that fit"] += 1
            c["lost"] = True
            continue
        n = len(out)
        # Large ones beside the rows are units too, with a way inside.
        if rows and not c["store"]:
            whole = shapely.union_all(town.g[list(rows)])
            for i in town.tree.query(whole, "dwithin", 16.0):
                i = int(i)
                if i not in rows and i != hall and i not in gone and i not in owner and not town.never[i] and not town.name[i] and town.full[i] > 0.9 and town.long[i] > 24 and 18.5 <= town.wide[i] < 46 \
                        and town.area[i] < 3500 and len(rows) >= 3 and min(abs(town.way[i] - town.way[j]) % 90 for j in rows) < 4:
                    rows.add(i)
        for i in rows | ({hall} if hall >= 0 else set()):
            owner[i] = n
        out.append({"rows": sorted(rows), "hall": hall, "who": [c]})
    mf.log("listings:", dict(why), "sites:", len(out))
    return out


# ------------------------------------------------------------------ rectangles

def rect(mid, way, long, wide):
    """A rectangle: `long` along `way` (degrees)."""
    e = np.array([math.cos(math.radians(way)), math.sin(math.radians(way))])
    n = np.array([-e[1], e[0]])
    return shapely.Polygon([mid + e * a * long / 2 + n * b * wide / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])


def boxed(p):
    """(middle, direction of the long side, long, wide, how full) of a shape."""
    c = np.asarray(shapely.oriented_envelope(p).exterior.coords)[:4]
    a, d = c[1] - c[0], c[2] - c[1]
    la, ld = np.hypot(*a), np.hypot(*d)
    e = a if la >= ld else d
    return c.mean(0), math.degrees(math.atan2(e[1], e[0])), max(la, ld), min(la, ld), p.area / max(la * ld, 1e-3)


def pieces(p):
    """A building as rectangles: [(middle, direction, long, wide), ...]."""
    b = boxed(p)
    if b[4] > 0.85:
        return [b[:4]]
    out = []
    for q in wings.wings(p):
        m, way, long, wide, full = boxed(q)
        if q.area < 30:
            continue
        k = 1.0 if full > 0.85 else math.sqrt(full / 0.95)
        out.append((m if k == 1.0 else np.array(q.centroid.coords[0]), way, long * k, wide * k))
    return out


def layout(town, f):
    """The rectangles of a place: what is a row, what a hall, which way they look."""
    lot = []                                          # [middle, way, long, wide, kind, height]
    for i in f["rows"]:
        for m, way, long, wide in pieces(town.g[i]):
            if long > 5.5 and wide > 2.7:
                lot.append([m, way, long, wide, ROW if wide < WIDEST_ROW else HALL, town.high[i]])
    if f["hall"] >= 0:
        i = f["hall"]
        p = sorted(pieces(town.g[i]), key=lambda q: -q[2] * q[3])
        for k, (m, way, long, wide) in enumerate(p):
            if long > 8 and wide > 5:
                kind = (STORE if f["store"] else HALL_OFFICE) if k == 0 else (HALL if wide >= WIDEST_ROW else ROW)
                lot.append([m, way, long, wide, kind, town.high[i]])
    return lot


def new_rows(town, c, blocked, ground):
    """A place that is on no map yet: a few rows on empty land next to the road."""
    pt = shapely.Point(c["xy"])
    k = town.main_road(pt, 90.0)
    if k < 0:
        return None
    line = town.lines[k]
    s = shapely.line_locate_point(line, pt)
    a, b = (np.array(q.coords[0]) for q in shapely.line_interpolate_point(line, [max(s - 5, 0), min(s + 5, line.length)]))
    t = (b - a) / max(np.hypot(*(b - a)), 1e-6)
    n = np.array([-t[1], t[0]])
    foot = (a + b) / 2
    side = 1.0 if n @ (c["xy"] - foot) >= 0 else -1.0
    order = [side, -side] if abs(n @ (c["xy"] - foot)) < 7 else [side]
    rows = 2 + int(c["conf"] > 0.9) + int(len(c["name"]) % 2)
    for sd in order:
        for rows_ in range(rows, 1, -1):
            for along in (0, 12, -12, 25, -25, 40, -40):
                deep = 45.0
                mid = foot + n * sd * (town.half[k] + 13 + deep / 2) + t * along
                wide = rows_ * 9.2 + (rows_ - 1) * 8.5
                room = rect(mid, math.degrees(math.atan2(n[1], n[0])), deep + 10, wide + 12)
                if any(True for _ in town.tree.query(room, "intersects")) or any(shapely.distance(town.lines[q], room) < town.half[q] + 1 for q in town.road_tree.query(room, "dwithin", 14.0)):
                    continue
                if any(True for _ in blocked.query(room, "intersects")):
                    continue
                h = ground.under(room.exterior.coords)
                if max(h) - min(h) > 3.0 or wet(ground, room):
                    continue
                way = math.degrees(math.atan2(-n[1] * sd, -n[0] * sd))
                return [[mid + t * ((r + 0.5) * 17.7 - rows_ * 17.7 / 2), way, deep, 9.2, ROW, 0] for r in range(rows_)]
    return None


def wet(ground, room):
    """Water, a wetland or thick woods: nobody built there."""
    n = 0
    p = [room.centroid] + [room.exterior.interpolate(d, normalized=True) for d in np.arange(0, 1, 0.125)]
    for q in p:
        c = ground.cover(q.x, q.y)
        if c in (land.WATER, land.WETLAND, 10):
            return True
        n += c == land.TREE
    return n > 5


class Land(Ground):
    """The ground, and what covers it (land cover as in ground.py)."""

    def __init__(self, packs):
        super().__init__(packs)
        self.covers = {}

    def tile(self, i, j):
        return super().tile(i, j) if (self.packs / f"r{i // 32}_{j // 32}.zip").exists() else None

    def cover(self, x, y):
        i, j = int(x // 1000), int(y // 1000)
        if self.tile(i, j) is None:
            return land.WATER
        if (i, j) not in self.covers:
            with zipfile.ZipFile(self.packs / f"r{i // 32}_{j // 32}.zip") as z:
                try:
                    raw = z.read(f"tiles/{i}_{j}.bin")
                except KeyError:
                    self.covers[i, j] = None
                    return land.WATER
            n, m = struct.unpack_from("<HH", raw, 4)
            self.covers[i, j] = np.frombuffer(raw, "u1", m * m, 16 + 2 * (n + 1) ** 2).reshape(m, m)
        c = self.covers[i, j]
        if c is None:
            return land.WATER
        m = len(c)
        return int(c[min(int((j + 1 - y / 1000) * m), m - 1), min(int((x / 1000 - i) * m), m - 1)]) & 127

# ------------------------------------------------------------------ floors, doors, fences

def unit_vector(way):
    return np.array([math.cos(math.radians(way)), math.sin(math.radians(way))])


def steps(ground, m, way, long, wide, unit):
    """A long row, cut where the ground falls away: [(middle, long, floor), ...], the front one first."""
    e = unit_vector(way)
    n = np.array([-e[1], e[0]])
    cells = max(1, round(long / unit))
    u = long / cells

    def under(a, b):
        c = m + e * (long / 2 - (a + b) / 2 * u)
        h = [ground.at(*(c + e * x * (b - a) * u / 2 + n * y * wide / 2)) for x in np.linspace(-1, 1, max(3, 2 * (b - a) // 3)) for y in (-1.0, 0.0, 1.0)]
        h = [q for q in h if q is not None]
        return (min(h), max(h)) if h else (0.0, 0.0)

    most = max(2, int(LONGEST / u))
    first = max(1, math.ceil(cells / most))
    for parts in range(first, max(first, cells // 3) + 1):
        cut = [round(cells * k / parts) for k in range(parts + 1)]
        h = [under(a, b) for a, b in zip(cut, cut[1:])]
        if max(b - a for a, b in h) <= STEP + 0.02 * wide:
            break
    return [(m + e * (long / 2 - (a + b) / 2 * u), (b - a) * u, hi + 0.12) for a, b, (_, hi) in zip(cut, cut[1:], h)]


def to_road(town, p, within=240.0):
    """The nearest place on the road a building is on, or None."""
    p = shapely.Point(p)
    k = town.main_road(p, within)
    if k < 0:
        return None
    line = town.lines[k]
    return np.array(shapely.line_interpolate_point(line, shapely.line_locate_point(line, p)).coords[0])


def sides_of(town, m, way, long, wide, own):
    """Which of a hall's four sides is its front: (degrees, long, wide)."""
    road = to_road(town, m)
    best = None
    for turn, a, b in ((0, long, wide), (90, wide, long), (180, long, wide), (270, wide, long)):
        d = way + turn
        e = unit_vector(d)
        before = rect(m + e * (a / 2 + 4.2), d, 7.5, min(b, 14.0))
        shut = any(int(i) not in own for i in town.tree.query(before, "intersects"))
        score = (0.0 if road is None else np.hypot(*(road - m - e * a / 2))) + (400 if shut else 0)
        if best is None or score < best[0]:
            best = (score, d, a, b)
    return best[1:]


def brand_of(who):
    if any(c["store"] for c in who):
        return UHOWL
    for c in who:
        for n, words in CHAINS:
            if re.search(words, c["name"], re.I):
                return n
    return -1


OFFICE = {HALL_OFFICE: 7.0, STORE: 13.0}


def office_depth(b):
    """How much of a building's length its office takes. As in SelfStorage.office_depth."""
    if b["kind"] == ROW_OFFICE:
        return 2 * b["unit"]
    return min(OFFICE[b["kind"]], b["long"] * 0.45) if b["kind"] in OFFICE else 0.0


def make(town, ground, n, f):
    """The buildings of a place, without their doors."""
    rng = np.random.default_rng([n, 5])
    big = any(re.search(r"\brv\b|boat|marine|motor|car cave|r\.v", c["name"], re.I) for c in f["who"])
    out, ends = [], []
    for m, way, long, wide, kind, high in f["lot"]:
        if kind == ROW:
            road = to_road(town, m)
            if road is not None and unit_vector(way) @ (road - m) < 0:
                way += 180.0
            tall = big or high >= 4.4 or wide > 11.5 and rng.random() < 0.4
            unit = float(rng.choice([4.3, 3.66])) if tall else UNIT
            z = steps(ground, m, way, long, wide, unit)
            high = min(max(high, 4.5), 5.2) if tall else 2.75
            if road is not None and z[0][1] > 14 and wide > 5.2:
                p = m + unit_vector(way) * (long / 2 + 3)
                if not any(True for _ in town.tree.query(shapely.Point(p).buffer(2.5), "intersects")):
                    ends.append((float(np.hypot(*(road - p))), len(out)))
            out += [{"m": c, "way": way, "long": l, "wide": wide, "z": fl, "high": high, "kind": ROW, "unit": unit} for c, l, fl in z]
        else:
            way, long, wide = sides_of(town, m, way, long, wide, f["own"])
            h = ground.under(rect(m, way, long, wide).exterior.coords)
            out.append({"m": m, "way": way, "long": long, "wide": wide, "z": max(h) + 0.12, "high": min(max(high, 3.7), 11.0), "kind": kind, "unit": UNIT if long * wide < 3000 else 3.66})
    if f["hall"] < 0 and ends and (len(f["lot"]) >= 4 or f["brand"] < OWN):
        out[min(ends)[1]]["kind"] = ROW_OFFICE
    for b in out:
        b["g"] = rect(b["m"], b["way"], b["long"], b["wide"])
    # Parts of one building may lie over each other a little; more than that is one too many.
    out.sort(key=lambda b: (b["kind"] in (ROW, HALL), -b["g"].area))
    keep = []
    for b in out:
        if all(shapely.intersection(b["g"], k["g"]).area < 0.12 * b["g"].area for k in keep):
            keep.append(b)
    return keep


def doors(town, things, b, ground, mine):
    """Along the left and the right side, seen from the road, and for halls along the front and the back: "1" where one gets to the wall from outside."""
    e = unit_vector(b["way"])
    left = np.array([-e[1], e[0]])               # (of somebody who looks out of the front)
    deep = office_depth(b)

    def free(c, way, wide):
        room = rect(c, way, wide, FREE)
        if any(int(i) != mine for i in things.query(room, "intersects")) or any(town.public[q] and shapely.distance(town.lines[q], room) < town.half[q] for q in town.road_tree.query(room, "dwithin", 9.0)):
            return "0"
        h = ground.at(*c)
        return "0" if h is None or not -1.0 < h - b["z"] < 0.2 else "1"

    n = max(1, round((b["long"] - deep) / b["unit"]))
    u = (b["long"] - deep) / n
    out = ["".join(free(b["m"] + e * (b["long"] / 2 - deep - (k + 0.5) * u) + left * side * (b["wide"] / 2 + 0.15 + FREE / 2), b["way"], u - 0.3) for k in range(n)) for side in (-1.0, 1.0)]
    row = b["kind"] in (ROW, ROW_OFFICE)
    if b["wide"] < 5.2 and row:
        out[0 if out[0].count("1") < out[1].count("1") else 1] = ""
    out = [s if s.count("1") * 3 >= len(s) or row and "1" in s else "" for s in out]
    if not row:
        n = max(1, round(b["wide"] / 3.0))
        out += ["".join(free(b["m"] + e * end * (b["long"] / 2 + 0.15 + FREE / 2) + left * ((k + 0.5) / n - 0.5) * b["wide"], b["way"] + 90, b["wide"] / n - 0.3) for k in range(n)) for end in (1.0, -1.0)]
    return out


def fence(town, things, f, rng):
    """A fence round a place, with gates where the lanes go through: (lines, gates)."""
    ours = f["b"]
    if len(ours) < 2 or f["brand"] >= OWN and rng.random() < 0.4:
        return [], []
    all_ = shapely.union_all([b["g"] for b in ours])
    hull = all_.convex_hull.buffer(7.5, join_style="mitre")
    if hull.area > 3.6 * all_.area + 3000:
        hull = all_.buffer(17, join_style="mitre").buffer(-9.5, join_style="mitre")
    no = [things.geometries[i].buffer(1.8, join_style="mitre") for i in things.query(hull, "intersects") if not f["first"] <= i < f["first"] + len(ours)]
    no += [town.lines[q].buffer(town.half[q] + 3.5, cap_style="flat") for q in town.road_tree.query(hull, "dwithin", 14.0) if town.public[q]]
    # Customers get to the office without the code of the gate.
    no += [rect(b["m"] + unit_vector(b["way"]) * (b["long"] / 2 - 1.2 + 15), b["way"], 30.0, b["wide"] + 0.1) for b in ours if b["kind"] in (ROW_OFFICE, HALL_OFFICE, STORE)]
    hull = hull.difference(shapely.union_all(no)) if no else hull
    parts = sorted((p for p in shapely.get_parts(hull) if p.geom_type == "Polygon" and p.area > 300), key=lambda q: -q.area)
    if not parts or shapely.intersection(parts[0], all_).area < 0.75 * all_.area or any(shapely.Polygon(h).area > 80 for h in parts[0].interiors):
        return [], []
    p = shapely.Polygon(parts[0].exterior).simplify(0.8)
    ring = p.exterior
    # The lanes that go out; without one, a gate where the road is nearest.
    ways = []
    for q in town.road_tree.query(ring, "intersects"):
        if not town.public[q]:
            ways += [(shapely.line_locate_point(ring, x), 2 * town.half[q] + 1.0) for x in shapely.get_parts(shapely.intersection(town.lines[q], ring)) if x.geom_type == "Point"]
    k = town.main_road(p.centroid, 260.0)
    far = lambda q: 0.0 if k < 0 else shapely.distance(town.lines[k], q)
    walls = shapely.union_all([b["g"] for b in ours])
    if not ways:
        spots = []
        for s in np.arange(4.0, ring.length - 4, 4.0):
            q, a, b = (shapely.line_interpolate_point(ring, s + d) for d in (0, -3.6, 3.6))
            if shapely.distance(shapely.LineString([a, b]), q) < 0.05 and walls.distance(q) > 4.5:
                spots.append((far(q), s))
        if not spots:
            return [], []
        ways = [(min(spots)[1], 6.4)]
    ways.sort(key=lambda w: far(shapely.line_interpolate_point(ring, w[0])))
    gates, holes = [], []
    for s, wide in ways:
        wide = min(max(wide, 5.0), 8.0)
        q, a, b = (np.array(shapely.line_interpolate_point(ring, (s + d) % ring.length).coords[0]) for d in (0, -0.6, 0.6))
        t = (b - a) / max(np.hypot(*(b - a)), 1e-6)
        a, b = q - t * wide / 2, q + t * wide / 2
        straight = all(shapely.distance(ring, shapely.Point(x)) < 0.3 for x in (a, b))
        if len(gates) < 2 and straight and all(np.hypot(*(q - g[0])) > 14 for g in gates):
            gates.append((q, a, b))
        holes.append(shapely.Point(q).buffer(wide / 2 + (0.0 if straight else 1.5)))
    # Where a building is in the way, it is the fence.
    line = ring.difference(shapely.union_all(holes + [b["g"].buffer(0.12) for b in ours]))
    if line.geom_type == "MultiLineString":
        line = shapely.line_merge(line)
    return [np.array(q.coords) for q in shapely.get_parts(line) if q.length > 1.2], [np.concatenate(g[1:]) for g in gates]


def everything(cands, dealers, town, found, packs, out_file):
    ground = Land(packs)
    for f in found:
        f["store"] = any(c["store"] for c in f["who"])
        f["lot"] = layout(town, f)
        f["own"] = set(f["rows"]) | ({f["hall"]} if f["hall"] >= 0 else set())
    placed, fresh = [], 0
    for c in cands:
        if c.get("lost") and not c["store"] and c["sure"] and c["conf"] >= 0.9:
            lot = new_rows(town, c, shapely.STRtree(placed), ground)
            if lot:
                fresh += 1
                placed += [rect(q[0], q[1], q[2] + 12, q[3] + 12) for q in lot]
                found.append({"rows": [], "hall": -1, "who": [c], "store": False, "lot": lot, "own": set()})
    mf.log(fresh, "places the map does not have yet;", sum(bool(c.get("lost")) for c in cands) - fresh, "listings without a place")
    found = [f for f in found if f["lot"]]
    # The chains, and for the others a name in turns from neighbor to neighbor.
    for f in found:
        f["at"] = np.round(np.mean([q[0] for q in f["lot"]], axis=0))
        f["brand"] = brand_of(f["who"])
    own = [f for f in found if f["brand"] < 0]
    for k, i in enumerate(np.argsort(winding(np.array([f["at"] for f in own])), kind="stable")):
        own[i]["brand"] = OWN + (k * 5) % OWN_NAMES
    blds = []
    for n, f in enumerate(found):
        f["b"], f["first"] = make(town, ground, n, f), len(blds)
        blds += f["b"]
    # What stands there when all of ours do.
    taken = set().union(*(f["own"] for f in found))
    rest = [i for i in range(len(town.g)) if i not in taken]
    things = shapely.STRtree(np.concatenate([np.array([b["g"] for b in blds], dtype=object), town.g[rest]]))
    for n, b in enumerate(blds):
        b["d"] = doors(town, things, b, ground, n)
    mf.log(len(blds), "buildings")
    out, with_trucks = [], set()
    dealt = cKDTree(np.array([d["xy"] for d in dealers]))
    for n, f in enumerate(found):
        ours = [b for b in f["b"] if b["d"][0] or b["d"][1] or b["kind"] in (ROW_OFFICE, HALL_OFFICE, STORE) or "1" in "".join(b["d"][2:])]
        if not ours:
            continue
        lines, gates = fence(town, things, f, np.random.default_rng([n, 9]))
        whole = shapely.union_all([b["g"] for b in f["b"]])
        trucks = [i for i in dealt.query_ball_point(f["at"], 170.0) if shapely.distance(whole, shapely.Point(dealers[i]["xy"])) < 70.0]
        with_trucks |= set(trucks)
        lead = min(f["b"], key=lambda b: b["kind"] in (ROW, HALL))
        s = town.sign(lead["g"], -1, 200.0)
        if s:
            s = [round(s[0] - int(f["at"][0]), 1), round(s[1] - int(f["at"][1]), 1), *s[2:]]
        if s and len(things.query(shapely.Point(s[:2]), "dwithin", 2.2)):
            s = 0
        r = lambda v, at=f["at"]: (np.round(np.asarray(v).reshape(-1, 2) - at, 1) + 0.0).ravel().tolist()
        out.append({"x": int(f["at"][0]), "y": int(f["at"][1]), "n": f["brand"], "s": s, "d": int(bool(trucks) or f["store"]),
                    "b": [[*r(b["m"]), round(b["way"] % 360, 2), round(b["long"], 2), round(b["wide"], 2), round(b["z"], 2), round(b["high"], 2), b["kind"], b["unit"], *b["d"]] for b in ours],
                    "o": [v for i in sorted(f["own"]) for v in r(town.g[i].representative_point().coords[0])], "f": [r(q) for q in lines], "g": [r(q) for q in gates]})
    signs = []
    for i, c in enumerate(dealers):
        if i in with_trucks:
            continue
        pt = shapely.Point(c["xy"])
        b = town.tree.query_nearest(pt, max_distance=60.0)
        s = town.sign(town.g[b[0]] if len(b) else pt.buffer(3), -1)
        if s and not any(abs(s[0] - q[0]) + abs(s[1] - q[1]) < 25 for q in signs):
            signs.append(s)
    out_file.write_text(json.dumps({"sites": out, "dealers": signs}, separators=(",", ":")))
    b_ = [b for s in out for b in s["b"]]
    mf.log(len(out), "places,", len(b_), "buildings", dict(Counter(b[7] for b in b_)), "chains", dict(sorted(Counter(s["n"] for s in out).items())))
    mf.log(sum(b[9].count("1") + b[10].count("1") for b in b_), "units with a door outside;", sum(bool(s["f"]) for s in out), "fenced;", sum(bool(s["s"]) for s in out), "signs;", len(signs), "of", len(dealers), "dealers with a sign of their own")
    mf.log(out_file, out_file.stat().st_size // 1024, "KB")
    return found, out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    root = Path(__file__).resolve().parent.parent / "game" / "data"
    inside = hotel_list.boundary(a.cache)

    def read():
        n, t = pc.field("names", "primary"), pc.field("taxonomy", "primary")
        return mf.dataset("places", "place").to_table(columns=["id", "geometry", "names", "basic_category", "taxonomy", "confidence", "brand", "addresses", "operating_status", "sources"],
                                                      filter=mf.in_bbox() & (pc.match_substring_regex(n, r"(?i)storage|u-?haul|warehous|mini ?stor|stor-|\bstor\b") | pc.match_substring_regex(t, "storage|truck_rental|moving")))

    cands, dealers = listings(mf.cached(a.cache, "places", read, "storage"), inside)
    mf.log(len(cands), "listings,", len(dealers), "dealers")
    lonlat = np.array([TO_LL.transform(*c["xy"]) for c in cands + dealers])
    town = Map(a.cache, lonlat)
    mf.log(len(town.g), "buildings,", int(town.row.sum()), "long and narrow")
    others = hotel_list.taken(root)
    gone = {int(i) for i in town.tree.query(others, "within")[1]}
    found = sites(cands, town, gone)
    return (*everything(cands, dealers, town, found, a.packs, a.out), town, cands)


if __name__ == "__main__":
    main()
