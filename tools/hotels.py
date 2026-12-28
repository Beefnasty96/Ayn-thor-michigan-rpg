"""Every hotel, motel and inn in Michigan, for the game: game/data/hotels/{i}_{j}.json, one file for 32 by 32 tiles.

    python tools/hotels.py --cache cache --packs DIR --out game/data/hotels

--packs is the folder with the map packs (r9_5.zip ...). hotel_list.py says which hotels there are and which buildings they
stand in, hotel_brands.py what the chains are called here, hotel_facts.py what is known of the famous ones. As with the
hospitals (hospitals.py) each building is taken apart into wings (wings.py) with their real heights from public laser scans
(lidar.py), the wings are joined by openings, and the main door goes where the parking lot or the street is.

A site: {"n": name on the sign, "r": its real name, "k": kind, "br": number of the chain or -1, "l": walls (LOOKS in hotels.gd), "y": year, "x", "y0",
"main": [x, y, degrees], "sign": [x, y, degrees, tall], "links": as in hospitals.py, "bld": [{"at", "tile", "n", "main", "w": wings}]}.
A wing: "o" outline, "z" floor, "h" height over it, "f" storeys, "s" floor to floor, "d" the way it runs, "p" what stands on the roof, and
    "u": what is on each floor, "lobby,pool,king ..." or a hall ("casino", "ballroom", "water", "dining")
    "m": [[wall, rooms, which one is the office or -1], ...] of a motel, whose rooms have their doors outside
    "up": 1 if it stands on another wing (the upper floor of a motel, with a gallery along its doors)
    "g": 1 if it has a pitched roof.

Kinds: m motel, l low hotel with corridors, h full hotel, s suites with kitchens, i inn like a house, c casino, r resort, w water park."""
from __future__ import annotations

import argparse
import json
import math
import re
import traceback
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow as pa
import shapely

import hospitals as hp
import hotel_list as hl
import mcfatface as mf
import schools as sc
import wings as wg
from build_tiles import TILE, TO_LL
from hotel_brands import BRANDS

REGION = 32
STOREY = 3.0                   # floor to floor
MOTEL = 2.75                   # of a motel
SINGLE = 9.6                   # a motel wider than this has two rows of rooms, back to back
WIDEST = 19.0                  # and one that is wider than this a corridor
ROOM = 4.0                     # one motel room along the wall
HALL = {"c": "casino", "w": "water", "h": "ballroom", "r": "ballroom"}


def read_layers(cache: Path):
    """Buildings and roads near everything that is listed as a hotel."""
    inside = hl.boundary(cache)
    xy = np.array([c["xy"] for c in hl.listings(cache, inside)] + [m["g"].centroid.coords[0] for m in hl.on_map(cache, inside)])
    lonlat = np.c_[TO_LL.transform(*xy.T)]
    mf.NEAR_LAT = 0.003
    b = mf.cached(cache, "buildings", lambda: mf.near("buildings", "building", ["id", "geometry", "names", "class", "subtype", "height", "num_floors"], lonlat), "hotels")
    r = mf.cached(cache, "roads", lambda: mf.near("transportation", "segment", ["geometry", "names", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat), "hotels")
    return b, r


def parts_of(b):
    """[(building, polygon), ...] of a site's buildings."""
    return [(q, p) for q, x in enumerate(b) for p in wg.parts(shapely.make_valid(x[3].simplify(0.25))) if p.area > 40]


def scan_of(cache, s):
    todo = parts_of(s["b"])
    return sc.raster(Path(cache), s["b"][0][0], shapely.union_all([p for _, p in todo if p.area > 60] or [p for _, p in todo]).buffer(12))


# ------------------------------------------------------------------ one hotel

def frame(p):
    """(length, width, how full its rectangle is) and the unit vector along it."""
    r = np.array(shapely.minimum_rotated_rectangle(p).exterior.coords)[:3]
    a, b = r[1] - r[0], r[2] - r[1]
    if np.hypot(*a) < np.hypot(*b):
        a, b = b, a
    la, lb = np.hypot(*a), np.hypot(*b)
    return la, lb, p.area / max(la * lb, 1.0), a / max(la, 1e-6)


def is_row(p, h):
    """Could these be motel rooms with their doors outside?"""
    a, b, full, _ = frame(p)
    return 4.6 < b < WIDEST and a > 10.5 and a > 1.35 * b and full > 0.8 and h < 8.4


def kind_of(s, polys, tops):
    """What kind of hotel, from its name and its buildings."""
    k = s["kind"]
    if k in ("c", "w", "r", "i", "s"):
        return k
    name = s["real"].lower()
    if "casino" in name:
        return "c"
    if re.search(r"water ?park", name):
        return "w"
    area = sum(p.area for p in polys)
    most = max(tops)
    big = max(range(len(polys)), key=lambda i: polys[i].area)
    rows = sum(p.area for p, h in zip(polys, tops) if is_row(p, h))
    if k == "m":
        return "m" if rows > 0.45 * area or area < 500 and most < 7 else "l"
    if k in ("l", "h"):
        return k
    if s["tax"] == "bed_and_breakfast" or area < 420 and polys[big].area < 420 and not (rows > 0.6 * area and frame(polys[big])[0] > 24):
        return "i"
    if rows > 0.7 * area and most < 7 and not re.search(r"\bhotel\b", name):
        return "m"
    if most > 13 or area > 3600:
        return "h"
    return "l"


def floors(h, storey=STOREY):
    return min(max(1, math.floor((h + 0.55) / storey)), 60)


def main_door(s, kind, near, free, where, polys, tops, group, use):
    """The front door: [point, degrees, wing]."""
    size = Counter()
    for i, g in enumerate(group):
        size[g] += polys[i].area
    big = max(size, key=size.get)
    roads, tree = near["roads"], near["road_tree"]
    street = near["street"]
    pt = shapely.Point(s["xy"])

    def score(w):
        i, a, b, n, o = w
        m = (a + b) / 2
        front = shapely.Point(m + o * 7)
        k = tree.query_nearest(front, max_distance=90)
        d = roads[k[0]].distance(front) if len(k) else 90
        v = d * 0.55 + (0 if n > 7 else 9) + (0 if group[i] == big else 70) + (26 if use.get(i) else 0)
        if kind == "m":
            v += (0 if near["row"][i] else -14) + polys[i].distance(pt) * 0.05         # an office of its own
        elif kind in "lsh" and polys[i].area < 420 and tops[i] < 7:
            v -= 8                                                                    # a low part in front of a high one is the lobby
        if street is not None:
            v += min(street.distance(front), 200) * (0.3 if kind == "m" else 0.16)
        if any(polys[j].distance(shapely.Point(m + o * 9)) < 4 for j in near["index"].query(shapely.Point(m + o * 9), "dwithin", 4.0) if j != i):
            v += 22
        if near["others"].query(shapely.Point(m + o * 4), "dwithin", 1.5).size:
            v += 45
        return v

    fits = [w for w in free if w[3] > (3.4 if kind in "mi" else 4.6)] or [w for w in free if w[3] > 2.4]
    if not fits:
        return None
    i, a, b, n, o = min(fits, key=score)
    return [(a + b) / 2, round(math.degrees(math.atan2(o[1], o[0])), 1), i]


def rows_of(i, polys, rings, free, near, wide):
    """The walls of a motel wing that have doors: [[wall, rooms], ...]."""
    run = near["run"][i]
    e = np.array([math.cos(math.radians(run)), math.sin(math.radians(run))])
    side = {1: [], -1: []}
    n_ = np.array([-e[1], e[0]])
    r = rings[i]
    for q, (a, b, n, o) in enumerate(hp.walls_of(r)):
        if n > 3.3 and abs(o @ n_) > 0.96 and any(w[0] == i and np.allclose(w[1], a) for w in free):
            before = shapely.LineString([a + o * 1.3, b + o * 1.3])
            if sum(before.intersection(polys[int(j)]).length for j in near["index"].query(before, "intersects") if int(j) != i) > 0.35 * n:
                continue                                      # another wing stands before it
            side[1 if o @ n_ > 0 else -1].append((q, n, (a + b) / 2, o))

    def score(list_):
        """Small where one can park."""
        if not list_:
            return 1e9
        total = sum(w[1] for w in list_)
        v = 0.0
        for q, n, m, o in list_:
            p = shapely.Point(m + o * 9)
            k = near["road_tree"].query_nearest(p, max_distance=70)
            v += n / total * (near["roads"][k[0]].distance(p) if len(k) else 70)
            ray = shapely.LineString([m + o * 5, m + o * 42])
            if any(int(j) != i for j in near["index"].query(ray, "intersects")):
                v -= 14 * n / total                           # they face each other over a yard
            if near["others"].query(shapely.Point(m + o * 4), "dwithin", 2.0).size or any(int(j) != i for j in near["index"].query(shapely.Point(m + o * 4), "within")):
                v += 60 * n / total
        return v - 0.25 * total
    both = [s for s in side.values() if s]
    if not both:
        return []
    use = both if wide > SINGLE and len(both) == 2 else [min(both, key=score)]
    return [[q, max(1, round((n - 0.6) / ROOM))] for s in use for q, n, _, _ in s]


def plan(job):
    try:
        return _plan(*job)
    except Exception:  # noqa: BLE001
        return {"failed": f"{job[0]['real']} in {job[0]['town']}: {traceback.format_exc(limit=-3)}"}


def _plan(s, near, cache, packs):
    hp.STOREY = STOREY
    x0, y0 = map(round, s["xy"])
    new = not s["b"]
    if new:
        s = dict(s, b=[["new", "", "", near["pad"], None, None]])
    todo = parts_of(s["b"])
    if not todo:
        return None
    todo.sort(key=lambda t: -t[1].area)
    alone = []
    for t in todo:                                 # (some buildings are on the map twice)
        if not any(t[1].intersection(o[1]).area > 0.4 * t[1].area for o in alone):
            alone.append(t)
    todo = alone
    scan = None if new else scan_of(cache, s)
    heights = wg.Heights(scan, near["polygons"]) if scan else None
    whole_h = {}
    first = []
    for k, (q, p) in enumerate(todo):
        h0 = heights.of(p) if heights else None
        flat = h0 is None or h0 < 2.3
        if flat:
            known = s["b"][q][4], s["b"][q][5]
            h0 = known[1] * STOREY + 0.8 if known[1] else max(known[0] or 0, 0) or (BRANDS[s["br"]][3] * STOREY + 0.8 if s["br"] >= 0 and k == 0 else 3.8)
        whole_h[k] = (min(h0, 130.0), flat)
        first.append(h0)
    cut = [[p] if p.area < 170 or is_row(p, whole_h[k][0]) else sc.at_necks(wg.wings(p, None if whole_h[k][1] else heights)) for k, (_, p) in enumerate(todo)]
    kind = kind_of(s, [w for ps in cut for w in ps], [first[k] if len(ps) < 2 or whole_h[k][1] else heights.of(w) or first[k] for k, ps in enumerate(cut) for w in ps])

    out_b, rings, where, tops, plants, rowy = [], [], [], [], [], []
    for k, (q, p) in enumerate(todo):
        h0, flat = whole_h[k]
        ps = [p] if kind == "i" and p.area < 420 and frame(p)[2] > 0.7 else cut[k]
        c, ct = p.representative_point(), p.centroid
        name = re.sub(r"\s+", " ", s["b"][q][1])
        out_b.append({"at": [round(c.x - x0, 1), round(c.y - y0, 1)], "tile": [int(ct.x // TILE), int(ct.y // TILE)], "n": "", "main": int(k == 0), "w": []})
        if new:
            out_b[-1]["new"] = 1
        elif s["br"] < 0 and name and hl.key(name) - hl.key(s["real"]) and re.search(r"wing|building|annex|lodge|cottage|tower|house|conference|convention", name, re.I) and len(name) < 34:
            out_b[-1]["n"] = name
        for j, w in enumerate(ps):
            w = wg.without_fins(max(wg.parts(wg.snap(w, 0.01)), key=lambda x: x.area))
            h = h0 if flat else heights.of(w) or h0
            h = min(max(h, 3.2), 130.0)
            r = hp.corners(w)
            rings.append(r if shapely.Polygon(r).exterior.is_ccw else r[::-1])
            tops.append(h)
            plants.append(heights.plant(w, h) if not flat and h > 6 else None)
            out_b[-1]["w"].append({})
            where.append((len(out_b) - 1, j))
    rings = [np.round(r, 2) for r in hp.node(rings)]
    polys = [shapely.Polygon(r) for r in rings]
    n_w = len(rings)
    tree = shapely.STRtree(polys)
    free, meet = [], {}
    for i, r in enumerate(rings):
        for a, b, n, o in hp.walls_of(r):
            if n < 0.3:
                continue
            other = [int(j) for j in tree.query(shapely.Point((a + b) / 2 + o * 0.3), "within") if j != i]
            if other:
                if i < other[0] and n > 2.6:
                    meet.setdefault((i, other[0]), []).append((n, a, b, o))
            elif not any(j != i for j in tree.query(shapely.Point((a + b) / 2 + o * 1.2), "within")):
                free.append((i, a, b, n, o))
    near["roads"] = near["roads"] or [polys[0].exterior]
    near["road_tree"], near["index"] = shapely.STRtree(near["roads"]), tree
    near["others"] = shapely.STRtree([g for g in near["polygons"] if not any(g.intersection(p).area > 5 for p in polys)])
    near["row"] = [kind == "m" and is_row(p, h) for p, h in zip(polys, tops)]
    near["run"] = [math.degrees(math.atan2(*frame(p)[3][::-1])) % 180 if near["row"][i] else hp.run_of(rings[i]) for i, p in enumerate(polys)]
    if kind == "m" and not any(near["row"]) and sum(p.area for p in polys) > 500:
        kind = "l"

    # Halls: the largest low parts of a big place.
    use = {}
    low = sorted((i for i in range(n_w) if not near["row"][i] and tops[i] < 13.5 and polys[i].area > 260 and frame(polys[i])[1] > 11), key=lambda i: -polys[i].area)
    if kind in HALL and n_w > (0 if kind == "c" else 1):
        area = sum(p.area for p in polys)
        for what in [HALL[kind]] + (["dining", "ballroom"] if kind in "cw" else ["pool", "dining"]):
            i = next((i for i in low if i not in use and (tops[i] < 7.5 or what in ("casino", "water") or polys[i].area > 900 and tops[i] < 11)), None)
            if i is None or sum(polys[j].area for j in use) + polys[i].area > (0.8 if kind == "c" else 0.6) * area:
                continue
            use[i] = what
    group = hp.groups(n_w, list(meet))
    main = main_door(s, kind, near, free, where, polys, tops, group, use)

    motel = {}
    for i in range(n_w):
        k, j = where[i]
        w = out_b[k]["w"][j]
        w["d"] = round(near["run"][i], 2)
        w["h"], w["f"] = round(tops[i], 1), 1 if i in use else floors(tops[i], MOTEL if near["row"][i] else STOREY)
        if near["row"][i]:
            rows = rows_of(i, polys, rings, free, near, frame(polys[i])[1])
            if rows:
                motel[i] = rows
    links = []
    for (i, j), list_ in meet.items():
        if i in motel or j in motel:
            continue                               # (every room of a motel has its own door)
        n, a, b, o = max(list_, key=lambda t: t[0])
        links.append([*where[i], *where[j], *hp.place_link(rings, out_b, where, i, j, a, b, n, o)])
    map_ = hp.Ground(Path(packs))
    ground = [map_.under(r) for r in rings]
    if new and max(ground[0]) - min(ground[0]) > 2.5:
        return None
    links = levels(ground, out_b, where, links, main, polys, map_, use, tops, motel)
    office = None
    if main and main[2] in motel:
        # The office is the room at the end nearest to the street.
        rows = motel[main[2]]
        best = None
        walls = hp.walls_of(rings[main[2]])
        target = near["street"] or near["roads"][near["road_tree"].nearest(shapely.Point(main[0]))]
        for t, (q, n) in enumerate(rows):
            a, b, long_, o = walls[q]
            for at, r in ((a, 0), (b, n - 1)):
                d = target.distance(shapely.Point(at + o * 6))
                if best is None or d < best[0]:
                    best = (d, t, r, a + (b - a) / long_ * (0.5 + (r + 0.5) * (long_ - 1.0) / n), o)
        office = (main[2], best[1], best[2])
        main = [best[3], round(math.degrees(math.atan2(best[4][1], best[4][0])), 1), main[2]]
    uses(s, kind, out_b, where, polys, main, use, motel, office)
    rel = lambda p: [round(float(p[0]) - x0, 2), round(float(p[1]) - y0, 2)]  # noqa: E731
    for i, (k, j) in enumerate(where):
        w = out_b[k]["w"][j]
        w["o"] = [v for xy in rings[i] for v in rel(xy)]
        full = frame(polys[i])
        w["p"] = [round(v, 1) for xy in plants[i][0] for v in rel(xy)] + [round(plants[i][1], 1)] if plants[i] and i not in use and w["f"] > 1 else 0
        if full[2] > (0.93 if kind == "m" else 0.86) and full[1] < 16.5 and w["f"] <= 3 and i not in use and (kind == "i" or i in motel or kind == "m") or s["look"] in ("log", "alpine", "victorian") and full[2] > 0.93 and full[1] < 21 and i not in use:
            w["g"] = 1
        if i in motel and w["f"] > 1:
            # Each floor is a wing of its own, one on the other.
            w["f"], over = 1, w["f"]
            top = w["h"]
            w["h"] = round(MOTEL - 0.26, 2)
            pitched = w.pop("g", 0)
            ups = []
            for z in range(1, over):
                up = dict(w, z=round(w["z"] + MOTEL * z, 2), up=z, h=round(MOTEL - 0.26 if z < over - 1 else max(top - MOTEL * z, MOTEL + 0.3), 2), m=[[q, n, -1] for q, n, _ in w["m"]], p=0)
                if pitched and z == over - 1:
                    up["g"] = 1
                ups.append(up)
            w["ups"] = ups
    for b in out_b:
        for w in list(b["w"]):
            b["w"] += w.pop("ups", [])
    out = {"n": s["name"], "r": s["real"] if s["real"] != s["name"] else "", "k": kind, "br": s["br"], "l": s["look"], "y": s["year"], "x": x0, "y0": y0, "main": [*rel(main[0]), main[1]] if main else 0,
           "sign": near["sign"] and [*rel(near["sign"][:2]), *near["sign"][2:]], "links": [[*k[:4], *rel(k[4:6]), *k[6:]] for k in links], "bld": out_b}
    out["_"] = {"scan": bool(heights), "town": s["town"], "rooms": sum(sum(r[1] for r in w.get("m", [])) for b in out_b for w in b["w"])}
    return out


def levels(ground, out_b, where, links, main, polys, map_, use, tops, motel):
    """At what level each wing's floors are, as in schools.py. Returns the links with the floors they are on."""
    n = len(where)
    index = {w: i for i, w in enumerate(where)}
    group = hp.groups(n, [(index[k[0], k[1]], index[k[2], k[3]]) for k in links])
    for g in set(group):
        all_ = [i for i in range(n) if group[i] == g]
        front = main if main and main[2] in all_ else None
        if len(all_) == 1 and (all_[0] in motel or not front):
            i = all_[0]
            base = float(np.percentile(ground[i], 85 if i in motel else 100)) + 0.14
        elif front:
            o = np.array([math.cos(math.radians(front[1])), math.sin(math.radians(front[1]))])
            base = max((map_.at(*(front[0] + o * d)) or 0.0) for d in (0.5, 2.0)) + 0.14
        else:
            base = float(np.percentile(ground[max(all_, key=lambda i: polys[i].area)], 80)) + 0.14
        for i in all_:
            b, q = where[i]
            w = out_b[b]["w"][q]
            here = float(np.median(ground[i]))
            step = 0 if front and i == front[2] or len(all_) == 1 else math.ceil((here - base - 1.5) / STOREY)
            if i in use and step > 0 and tops[i] - step * STOREY < 4.4:
                step = 0
            z = base + step * STOREY
            top = here + tops[i]
            w["z"], w["k"] = round(z, 2), step
            if i in motel:
                w["f"] = min(floors(top - z, MOTEL), 3)
                w["s"] = MOTEL
                w["h"] = round(max(top - z, w["f"] * MOTEL + 0.3), 1)
            elif i in use:
                w["f"] = 1
                w["h"] = round(max(top - z, 4.2), 1)
                w["s"] = round(min(w["h"] - 0.45, 9.0), 2)
            else:
                w["f"] = floors(top - z)
                w["h"] = round(max(top - z, w["f"] * STOREY + 0.4), 1)
                w["s"] = STOREY if w["f"] > 1 else round(min(w["h"] - 0.35, 3.4), 2)
    out = []
    for k in links:
        a, b = (out_b[k[p]]["w"][k[p + 1]] for p in (0, 2))
        low, high = max(a["k"], b["k"]), min(a["k"] + a["f"], b["k"] + b["f"], a["k"] + 12, b["k"] + 12)
        if high > low:
            out.append([*k, low - a["k"], low - b["k"], high - low])
    for b, q in where:
        del out_b[b]["w"][q]["k"]
    return out


# ------------------------------------------------------------------ what is in it

PUBLIC = {
    "m": ["lobby", "linen", "laundry"],
    "l": ["lobby", "breakfast", "office", "rest", "pool", "gym", "laundry", "business", "linen", "meeting"],
    "s": ["lobby", "breakfast", "office", "rest", "gym", "laundry", "market", "pool", "linen"],
    "h": ["lobby", "bar", "restaurant", "kitchen", "office", "rest", "pool", "gym", "meeting", "business", "laundry", "linen", "meeting", "gift", "luggage"],
    "r": ["lobby", "bar", "restaurant", "kitchen", "office", "rest", "pool", "gym", "gift", "meeting", "laundry", "linen", "luggage"],
    "c": ["lobby", "bar", "restaurant", "kitchen", "office", "rest", "pool", "gym", "gift", "security", "laundry", "linen", "luggage"],
    "w": ["lobby", "restaurant", "kitchen", "office", "rest", "arcade", "gift", "gym", "laundry", "linen"],
    "i": ["parlor", "breakfast", "kitchen", "office"],
}
ROOMY = {"pool": 5, "restaurant": 3, "bar": 2, "breakfast": 2, "lobby": 2, "meeting": 2, "arcade": 2, "ballroom": 5}


def uses(s, kind, out_b, where, polys, main, use, motel, office):
    """What is on each floor of each wing ("u"), the rooms nearest to the main door first."""
    door = shapely.Point(main[0]) if main else polys[0].centroid
    order = sorted((i for i in range(len(polys)) if i not in motel and i not in use), key=lambda i: (main is None or i != main[2], polys[i].distance(door)))
    left = list(PUBLIC[kind])
    if kind == "m" and motel and order and not (main and main[2] in order):
        left = ["linen", "laundry"]
    if kind == "m" and main and main[2] in motel:
        left = ["laundry", "linen", "pool"]
    area = sum(p.area * out_b[where[i][0]]["w"][where[i][1]]["f"] for i, p in enumerate(polys))
    luck = sc.luck(s["real"], round(s["xy"][0]))
    if kind == "l" and (area < 1900 or luck < 0.35) or kind == "s" and luck < 0.5 or kind == "h" and area < 3000:
        left = [r for r in left if r != "pool"]
    has = set(use.values())
    left = [r for r in left if not (r == "pool" and has & {"pool", "water"} or r == "restaurant" and "dining" in has)]
    for i in range(len(polys)):
        k, j = where[i]
        w = out_b[k]["w"][j]
        if i in use:
            w["u"] = [use[i]]
        elif i in motel:
            w["m"] = [[q, n, office[2] if office and office[:2] == (i, t) else -1] for t, (q, n) in enumerate(motel[i])]
            w["u"] = ["motel"]
        else:
            w["u"] = [""] * w["f"]
    for i in order:
        k, j = where[i]
        w = out_b[k]["w"][j]
        fit = polys[i].area * 0.78 / 27.0          # how many guest rooms would fit
        share = 1.0 if kind != "i" and polys[i].area < 260 and len(order) > 1 else 0.9 if fit < 8 else 0.7
        got, room = [], fit * share
        while left and (room >= ROOMY.get(left[0], 1) or not got):
            room -= ROOMY.get(left[0], 1)
            got.append(left.pop(0))
        w["u"][0] = ",".join(got)
        if not left:
            break


NAMELESS = {"m": "Motel", "l": "Hotel", "h": "Hotel", "i": "Guest House", "s": "Suites", "r": "Resort", "c": "Casino Hotel", "w": "Water Park Hotel"}


def off_the_line(at, side=3.0):
    """A road sign's place moved so far from the edge of its map tile that all of it is on one tile."""
    move = lambda v: v + max(side - v % TILE, 0.0) - max(v % TILE - (TILE - side), 0.0)  # noqa: E731
    return [move(at[0]), move(at[1]), *at[2:]] if at else at


def same_brands(script: Path):
    """The game's list of chains has to be in the order of the numbers in the data."""
    theirs = re.findall(r'^\t\["([^"]+)", "[0-9a-f]{6}"', script.read_text().split("const BRANDS := [")[1].split("\n]")[0], re.M)
    ours = [b[0] for b in BRANDS]
    if theirs != ours:
        raise SystemExit(f"hotels.gd and hotel_brands.py have other chains: {[p for p in zip(ours, theirs) if p[0] != p[1]][:3]} ({len(ours)}, {len(theirs)})")


def look_of(s, kind, area):
    if s["br"] >= 0:
        return BRANDS[s["br"]][4]
    t = sc.luck(s["real"], "look", round(s["xy"][0]))
    return {"m": ["white", "cream", "knotty", "brick", "block", "tan", "white", "cream"], "i": ["victorian", "shingle", "brick", "log", "cream", "stone", "victorian", "white"], "c": ["sand"], "w": ["log"], "r": ["log", "shingle", "stone"],
            "h": ["brick", "sand", "stone", "tan"], "s": ["beige", "tan"], "l": ["cream", "brick", "beige", "white", "shingle", "stucco", "tan"]}[kind][int(t * [8, 8, 1, 1, 3, 4, 2, 7]["micwrhsl".index(kind)])]


# ------------------------------------------------------------------ all of them

def pad(town, xy, br):
    """The outline of a new building with room around it, long side to the street. None if there is no room."""
    pt = shapely.Point(xy)
    k = town.main_road(pt, 260.0)
    if k < 0:
        return None
    line = town.lines[k]
    a, b = shapely.line_interpolate_point(line, np.clip(shapely.line_locate_point(line, pt) + np.array([-2, 2]), 0, line.length))
    t = np.array([b.x - a.x, b.y - a.y]) / max(a.distance(b), 1e-6)
    n = np.array([-t[1], t[0]])
    if n @ (np.array(xy) - np.array([a.x, a.y])) < 0:
        n = -n
    half = (24.0, 4.2) if BRANDS[br][2] == "m" else (29.0, 9.2)
    steps = [(u, v) for u in range(-120, 121, 10) for v in range(-90, 91, 10)]
    for u, v in sorted(steps, key=lambda s: math.hypot(*s)):
        c = np.array(xy) + t * u + n * v
        for x, y in (half, half[::-1]):
            box = lambda d: shapely.Polygon([c + t * i * (x + d) + n * j * (y + d) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))])  # noqa: E731, B023
            if town.clear(box(9.0), 1.0):
                return box(0.0)
    return None


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", help="part of a name or town: shows what comes out, writes nothing")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    same_brands(Path(__file__).resolve().parents[1] / "game/scripts/hotels.gd")
    b, r = read_layers(a.cache)
    sites = hl.hotels(a.cache, Path(__file__).resolve().parents[1] / "game/data", b)
    lines = shapely.from_wkb(r["geometry"].to_numpy(zero_copy_only=False))
    cls, sub = (np.array([c or "" for c in r[k].to_pylist()], dtype=object) for k in ("class", "subtype"))
    keep = np.flatnonzero((sub == "road") & ~np.isin(cls, ["footway", "path", "steps", "cycleway", "bridleway", "track"]))
    town = mf.Town(b.slice(0, 0), r.take(pa.array(keep)), [])
    road_name = [((n or {}).get("primary") or "") for n in r["names"].take(pa.array(keep)).to_pylist()]
    town.g = sc.to_meters_all(shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False)))
    town.tree = shapely.STRtree(town.g)
    del lines
    if a.only:
        sites = [s for s in sites if re.search(a.only, f"{s['real']} {s['name']} {s['town']}", re.I)]
    jobs = []
    for s in sites:
        near = {}
        if not s["b"]:
            near["pad"] = pad(town, s["xy"], s["br"])
            if near["pad"] is None:
                mf.log("no room for", s["real"], s["town"])
                continue
        whole = shapely.union_all([x[3] for x in s["b"]]) if s["b"] else near["pad"]
        c = whole.representative_point()
        s["xy"] = (c.x, c.y)
        close = [int(k) for k in town.road_tree.query(whole.buffer(85), "intersects")]
        mine = sc.spot(None, s["street"])
        street = [k for k in (int(k) for k in town.road_tree.query(whole.buffer(220), "intersects")) if mine and mine & sc.spot(None, road_name[k]) == mine]
        if not street:
            k = town.main_road(whole.centroid, 200.0)
            street = [k] if k >= 0 else []
        near |= {"polygons": [town.g[int(k)] for k in town.tree.query(whole.buffer(40), "intersects")], "roads": [town.lines[k] for k in close],
                 "street": shapely.union_all([town.lines[k] for k in street]) if street else None, "sign": off_the_line(town.sign(whole.convex_hull, -1, 300.0))}
        jobs.append((s, near, str(a.cache), str(a.packs)))
    mf.log(f"{len(jobs)} to plan")
    jobs.sort(key=lambda j: -sum(x[3].area for x in j[0]["b"]))
    out, failed = [], 0
    with ProcessPoolExecutor(a.jobs) as ex:
        for n, (j, f) in enumerate(zip(jobs, ex.map(plan, jobs, chunksize=4)), 1):
            if f and "failed" in f:
                failed += 1
                mf.log("FAILED", f["failed"])
            elif f:
                f["n"] = f["n"] or NAMELESS[f["k"]]
                f["l"] = f["l"] or look_of(j[0], f["k"], 0)
                out.append(f)
            if n % 500 == 0:
                mf.log(f"{n} done, {failed} failed")
    report(out)
    if a.only:
        for f in out:
            print(json.dumps(f, ensure_ascii=False))
    else:
        write(out, a.out)


def report(out):
    w = [x for f in out for b in f["bld"] for x in b["w"]]
    mf.log(f"{len(out)} hotels {dict(Counter(f['k'] for f in out))}, {sum(len(f['bld']) for f in out)} buildings, {len(w)} wings, storeys {sorted(Counter(x['f'] for x in w).items())}, motel rooms {sum(f['_']['rooms'] for f in out)}, "
           f"not scanned {sum(not f['_']['scan'] for f in out)}, without a door {sum(not f['main'] for f in out)}, without a sign {sum(not f['sign'] for f in out)}")
    mf.log("halls:", dict(Counter(x["u"][0] for x in w if x["u"][0] in ("casino", "water", "ballroom", "dining", "pool"))), "walls:", dict(Counter(f["l"] for f in out)), "motel wings", sum("m" in x for x in w), "upstairs", sum("up" in x for x in w))


def write(out, folder: Path):
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("*.json"):
        old.unlink()
    regions = defaultdict(list)
    for f in sorted(out, key=lambda f: (f["x"], f["y0"], f["n"])):
        f.pop("_")
        regions[f["x"] // TILE // REGION, f["y0"] // TILE // REGION].append(f)
    total = 0
    for (i, j), list_ in regions.items():
        text = '{"sites": [\n' + ",\n".join(json.dumps(f, separators=(",", ":"), ensure_ascii=False) for f in list_) + "\n]}\n"
        (folder / f"{int(i)}_{int(j)}.json").write_text(text)
        total += len(text.encode())
    mf.log(f"{len(out)} hotels in {len(regions)} files, {total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
