"""Every fire station in Michigan, for the game: game/data/fire/{i}_{j}.json, one file for 32 by 32 tiles.

    python tools/fire_stations.py --cache cache --packs DIR --out game/data/fire --justice game/data/justice

--packs is the folder with the map packs (r9_5.zip ...). fire_list.py says which stations there are and which buildings they stand
in. As with the hospitals (hospitals.py) each building is taken apart into wings (wings.py) with their real heights from public
laser scans (lidar.py). The wing with the longest front to the street is the hall for the engines; a building that is one plain
block is cut in two: the hall and the crew's rooms. --justice gives a hall to the police stations that a fire department shares
(run it again after tools/justice.py; those that have one are left alone).

A site: {"n": name, "k": kind, "l": walls (LOOKS in firehouse.gd), "num": number of the station or 0, "x", "y0", "main": [x, y, degrees],
"bays": the same, before the middle of the engine doors, "sign": [x, y, degrees, tall], "links": as in hospitals.py,
"bld": [{"at", "tile", "n", "main", "w": wings}]}.
A wing: "o" outline, "z" floor, "h" height over it, "f" storeys, "s" floor to floor, "d" the way it runs, "p" what stands on the roof, and
    "u": what is on each floor, "front,living ..." (UNITS in fire_rooms.gd), or "bay": the hall for the engines
    "e": [[wall, doors], ...] where the engines come out
    "g": 1 if it has a pitched roof, "gr": over this rectangle instead of its own (a building cut in two has one roof), "eave": how high it starts
    "under": 1 if it is under the pitched roof of the other half.

Kinds: c a city's, t a township's or a village's, a an airport's."""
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
import shapely.ops

import fire_list as fl
import hospitals as hp
import hotel_list as hl
import hotels as ht
import mcfatface as mf
import schools as sc
import wings as wg
from build_tiles import TILE, TO_LL, TO_M

REGION = 32
STOREY = 3.3                   # floor to floor in the crew's rooms
BAY = 4.4                      # of a hall with rooms over it
LOWEST = 4.7                   # an engine needs a door of three and a half meters
DOOR = 4.7                     # one engine door along the wall, with the post beside it
MOST_DOORS = 8


def read_layers(cache: Path):
    """Buildings and roads near everything that may be a fire station."""
    inside = hl.boundary(cache)
    xy = np.array([TO_M.transform(u["x"], u["y"]) for u in fl.usgs(cache)] + [tuple(c["xy"]) for c in fl.listings(cache, inside)] + [m["g"].centroid.coords[0] for m in fl.on_map(cache, inside)])
    lonlat = np.c_[TO_LL.transform(*xy.T)]
    mf.NEAR_LAT = 0.003
    b = mf.cached(cache, "buildings", lambda: mf.near("buildings", "building", ["id", "geometry", "names", "class", "subtype", "height", "num_floors"], lonlat), "fire")
    r = mf.cached(cache, "roads", lambda: mf.near("transportation", "segment", ["geometry", "names", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat), "fire")
    return b, r


def ccw(p):
    r = hp.corners(p)
    return r if shapely.Polygon(r).exterior.is_ccw else r[::-1]


# ------------------------------------------------------------------ the hall for the engines

def front_of(polys, tops, near, avoid=(), before=9.0):
    """The wall the engines come out of: (score, wing, a, b, length, outward) of the best, or None."""
    tree, roads, road_tree = shapely.STRtree(polys), near["roads"], near["road_tree"]
    best = None
    for i, p in enumerate(polys):
        if p.area < 62 or i in avoid:
            continue
        r = ccw(p)
        for a, b, n, o in hp.walls_of(r):
            if n < 4.8:
                continue
            m = (a + b) / 2
            lane = shapely.Polygon([a + o * 0.4, b + o * 0.4, b + o * before, a + o * before])
            if any(int(j) != i and polys[int(j)].intersection(lane).area > (4 if before > 5 else 25) for j in tree.query(lane, "intersects")):
                continue
            deep = max(0.0, *((a - c) @ o for c in r))
            out = shapely.Point(m + o * 10)
            k = road_tree.query_nearest(out, max_distance=120)
            v = (roads[k[0]].distance(out) if len(k) else 120) * 0.55 - min(n, 26) * 0.9 - min(p.area, 700) * 0.012 - (5 if tops[i] > 4.4 else 0)
            v += (14 if deep < 8.5 else 0) + 3.0 * near["others"].query(lane, "intersects").size * 6
            if near["street"] is not None:
                v += min(near["street"].distance(out), 120) * 0.35
                # Straight out to the street.
                q = shapely.ops.nearest_points(near["street"], shapely.Point(m))[0]
                w = np.array([q.x, q.y]) - m
                v -= 22 * float(w @ o) / max(np.hypot(*w), 1.0)
            if best is None or v < best[0]:
                best = (v, i, a, b, n, o)
    return best


def cut(p, a, b, o, share, luck):
    """One plain block in two: (hall, rooms), or None. a, b: its front, o: outward."""
    e = (b - a) / np.hypot(*(b - a))
    r = hp.corners(p)
    along, deep = (r - a) @ e, (a - r) @ o
    x0, x1, d1 = along.min(), along.max(), deep.max()
    wide = x1 - x0
    if wide >= 13.5 or wide > 10.5 and d1 < 17:
        n = max(1, min(MOST_DOORS, round(wide * share / DOOR)))
        w = n * DOOR + 0.6
        while n > 1 and wide - w < 5.0:
            n -= 1
            w = n * DOOR + 0.6
        if wide - w < 4.4:
            return None
        x = x0 + w if luck < 0.5 else x1 - w
        line = [a + e * x + o * 99, a + e * x - o * 99]
    elif d1 > 16.5:
        d = max(10.8, d1 * share)
        if d1 - d < 4.4:
            return None
        line = [a - o * d - e * 99, a - o * d + e * 99]
    else:
        return None
    pieces = [q for q in shapely.ops.split(p, shapely.LineString(line)).geoms if q.geom_type == "Polygon"]
    if len(pieces) != 2 or min(q.area for q in pieces) < 34:
        return None
    if wide >= 13.5 or wide > 10.5 and d1 < 17:
        side = lambda q: ((np.array(q.centroid.coords[0]) - a) @ e < x) == (luck < 0.5)  # noqa: E731
    else:
        side = lambda q: (a - np.array(q.centroid.coords[0])) @ o < d  # noqa: E731
    pieces.sort(key=lambda q: not side(q))
    return pieces if side(pieces[0]) and not side(pieces[1]) else None


def rect_of(p):
    return [tuple(c) for c in shapely.minimum_rotated_rectangle(p).exterior.coords][:4]


def doors_on(r, a, b, o, off=0.8):
    """[wall, how many engine doors] for the wall of a ring that lies on the line from a to b."""
    best, most = None, 4.3
    for q, (c, d, n, w) in enumerate(hp.walls_of(r)):
        if w @ o > 0.97 and abs(((c + d) / 2 - a) @ o) < off and n > most:
            best, most = q, n
    return [best, max(1, min(MOST_DOORS, math.floor((most - 0.5) / DOOR)))] if best is not None else None


# ------------------------------------------------------------------ one station

def kind_of(s, area, floors):
    n = s["name"].lower()
    if re.search(r"airport|aircraft|national guard|arff|air base", n):
        return "a"
    if re.search(r"township|volunteer|village|rural|community|area\b|district", n):
        return "t"
    return "c" if area > 420 or floors > 1 else "t"


def plan(job):
    try:
        return _plan(*job)
    except Exception:  # noqa: BLE001
        return {"failed": f"{job[0]['name']} in {job[0]['town']}: {traceback.format_exc(limit=-3)}"}


def _plan(s, near, cache, packs):
    x0, y0 = map(round, s["xy"])
    new = not s["b"]
    if new:
        s = dict(s, b=[["new", "", "", near["pad"], None, None]])
    todo = sorted(ht.parts_of(s["b"]), key=lambda t: -t[1].area)
    if not todo:
        return None
    alone = []
    for t in todo:                                 # (some buildings are on the map twice)
        if not any(t[1].intersection(o[1]).area > 0.4 * t[1].area for o in alone):
            alone.append(t)
    todo = alone
    scan = None if new else ht.scan_of(cache, s)
    heights = wg.Heights(scan, near["polygons"]) if scan else None
    luck = sc.luck(s["name"], x0)
    whole = [p for _, p in todo]
    near["roads"] = near["roads"] or [whole[0].exterior]
    near["road_tree"] = shapely.STRtree(near["roads"])
    near["others"] = shapely.STRtree([g for g in near["polygons"] if not any(g.intersection(p).area > 5 for p in whole)])

    pieces, tops, of, flat_ = [], [], [], []
    for k, (q, p) in enumerate(todo):
        h0 = heights.of(p) if heights else None
        flat = h0 is None or h0 < 2.3
        if flat:
            known = s["b"][q][4], s["b"][q][5]
            h0 = known[1] * 3.6 + 0.8 if known[1] else max(known[0] or 0, 0) or 5.4
        h0 = min(h0, 30.0)
        for w in ([p] if p.area < 240 or flat else sc.at_necks(wg.wings(p, heights))):
            pieces.append(w)
            tops.append(h0 if flat else min(heights.of(w) or h0, 30.0))
            of.append(k)
            flat_.append(flat)
    front = front_of(pieces, tops, near) or front_of(pieces, tops, near, (), 4.0)
    if front is None:
        return {"none": s["name"]}
    _, hall, a, b, n, o = front
    area = sum(p.area for p in pieces)
    rest = sum(p.area for i, p in enumerate(pieces) if of[i] == of[hall] and i != hall)
    p = pieces[hall]
    full = ht.frame(p)
    pitched = full[2] > 0.92 and full[1] < 23 and tops[hall] < 8.6 and (full[1] < 15 or kind_of(s, area, 1) == "t") and luck * 7.7 % 1 < (0.85 if kind_of(s, area, 1) == "t" else 0.4)
    one_roof, twin = None, -1
    if rest < 0.32 * p.area and p.area > 128:
        two = cut(p, a, b, o, 0.56 if rest < 0.1 * p.area else 0.72, luck * 3.3 % 1)
        if two and not doors_on(ccw(two[0]), a, b, o, 7.0):      # (a front with corners in it: the other half, or all of it)
            two = cut(p, a, b, o, 0.62, (luck * 3.3 + 0.5) % 1)
            two = two if two and doors_on(ccw(two[0]), a, b, o, 7.0) else None
        if two:
            if pitched:
                one_roof = rect_of(p)
            pieces[hall] = two[0]
            pieces.append(two[1])
            tops.append(tops[hall])
            of.append(of[hall])
            flat_.append(flat_[hall])
            twin = len(pieces) - 1

    out_b, rings, where, plants = [], [], [], []
    for k, (q, w) in enumerate(todo):
        c, ct = w.representative_point(), w.centroid
        out_b.append({"at": [round(c.x - x0, 1), round(c.y - y0, 1)], "tile": [int(ct.x // TILE), int(ct.y // TILE)], "n": "", "main": int(k == of[hall]), "w": []})
        if new:
            out_b[-1]["new"] = 1
    for i, w in enumerate(pieces):
        w = wg.without_fins(max(wg.parts(wg.snap(w, 0.01)), key=lambda x: x.area))
        rings.append(ccw(w))
        plants.append(heights.plant(w, tops[i]) if heights and not flat_[i] and tops[i] > 5 and i not in (hall, twin) else None)
        out_b[of[i]]["w"].append({})
        where.append((of[i], len(out_b[of[i]]["w"]) - 1))
    rings = [np.round(r, 2) for r in hp.node(rings)]
    polys = [shapely.Polygon(r) for r in rings]
    count = len(rings)
    tree = shapely.STRtree(polys)
    free, meet = [], {}
    for i, r in enumerate(rings):
        for c, d, n, w in hp.walls_of(r):
            if n < 0.3:
                continue
            other = [int(j) for j in tree.query(shapely.Point((c + d) / 2 + w * 0.3), "within") if j != i]
            if other:
                if i < other[0] and n > 2.0:
                    meet.setdefault((i, other[0]), []).append((n, c, d, w))
            elif not any(j != i for j in tree.query(shapely.Point((c + d) / 2 + w * 1.2), "within")):
                free.append((i, c, d, n, w))
    doors = doors_on(rings[hall], a, b, o) or doors_on(rings[hall], a, b, o, 7.0)
    if not doors:
        return {"none": s["name"]}
    q0, q1, long_, _ = hp.walls_of(rings[hall])[doors[0]]
    engines = [doors]
    # Some can drive through.
    deep = max((a - c) @ o for c in rings[hall])
    if deep > 17.5 and luck * 11.3 % 1 < 0.45:
        for i, c, d, n, w in free:
            if i == hall and w @ o < -0.97 and n > 5 and not near["others"].query(shapely.Polygon([c + w, d + w, d + w * 13, c + w * 13]), "intersects").size \
                    and not any(polys[int(j)].intersects(shapely.LineString([(c + d) / 2 + w * 2, (c + d) / 2 + w * 11])) for j in range(count) if j != i):
                back = doors_on(rings[hall], c, d, w)
                if back:
                    engines.append(back)
                break
    bays = [(q0 + q1) / 2, round(math.degrees(math.atan2(o[1], o[0])), 1)]

    # The way in for people: beside the hall, to the street.
    def score(w):
        i, c, d, n, t = w
        m = (c + d) / 2
        pt = shapely.Point(m + t * 6)
        k = near["road_tree"].query_nearest(pt, max_distance=90)
        v = (near["roads"][k[0]].distance(pt) if len(k) else 90) * 0.55 - 11 * float(t @ o) + (26 if i == hall else 0) + (0 if of[i] == of[hall] else 45) + (0 if n > 4 else 5)
        v += np.hypot(*(m - bays[0])) * 0.12 + (40 if near["others"].query(shapely.Point(m + t * 3), "dwithin", 1.5).size else 0)
        return v

    fits = [w for w in free if w[3] > 2.6 and not any(w[0] == hall and np.allclose(w[1], hp.walls_of(rings[hall])[e[0]][0]) for e in engines)]
    main = min(fits, key=score) if fits else None
    links = []
    near["index"] = tree
    for i, r in enumerate(rings):
        k, j = where[i]
        w = out_b[k]["w"][j]
        w["d"] = round(hp.run_of(r), 2)
    for (i, j), list_ in meet.items():
        n, c, d, t = max(list_, key=lambda x: x[0])
        links.append([*where[i], *where[j], *hp.place_link(rings, out_b, where, i, j, c, d, n, t)])

    # Heights: everything stands on the level of the engine doors.
    map_ = hp.Ground(Path(packs))
    ground = [map_.under(r) for r in rings]
    if new and max(ground[0]) - min(ground[0]) > 3.0:
        return {"none": s["name"]}
    index = {w: i for i, w in enumerate(where)}
    group = hp.groups(count, [(index[k[0], k[1]], index[k[2], k[3]]) for k in links])
    level = max((map_.at(*(q0 + (q1 - q0) * f + o * d)) or 0.0) for f in (0.2, 0.5, 0.8) for d in (0.5, 2.5)) + 0.13
    over = tops[hall] > 7.7 and not (pitched and twin >= 0) and polys[hall].area < 700 and not kind_of(s, area, 1) == "a"      # rooms over the hall
    for i in range(count):
        k, j = where[i]
        w = out_b[k]["w"][j]
        if group[i] == group[hall]:
            z = level
        else:
            z = float(np.percentile(ground[i], 88)) + 0.13
        top = float(np.median(ground[i])) + tops[i] - z
        w["z"] = round(z, 2)
        if i == hall:
            if over and top > 7.4:
                w["f"] = 2
                w["s"] = round(min(max((top - 0.4) / 2, 3.9), BAY), 2)
                w["h"] = round(max(top, 2 * w["s"] + 0.4), 1)
            else:
                w["f"] = 1
                w["h"] = round(max(top, LOWEST), 1)
                w["s"] = round(min(w["h"] - 0.4, 6.2), 2)
        else:
            # (A small high piece is the tower where the hoses dry.)
            tower = polys[i].area < 46 and tops[i] > 7.5 and tops[i] > tops[hall] + 2.2
            w["f"] = 1 if tower else min(max(1, math.floor((top + 0.5) / STOREY)), 6)
            w["h"] = round(max(top, w["f"] * STOREY + 0.4 if w["f"] > 1 else 3.2), 1)
            w["s"] = STOREY if w["f"] > 1 else round(min(w["h"] - 0.35, 9.0 if tower else 3.2), 2)
            if tower:
                w["u"] = ["tower"]
            if over and group[i] == group[hall] and w["f"] > 1:
                w["s"] = out_b[where[hall][0]]["w"][where[hall][1]].get("s", BAY)
    hw = out_b[where[hall][0]]["w"][where[hall][1]]
    for i in range(count):                          # the floors go on into the rooms beside a hall with rooms over it
        w = out_b[where[i][0]]["w"][where[i][1]]
        if i != hall and hw["f"] == 2 and group[i] == group[hall] and w["f"] > 1:
            w["s"] = hw["s"]
            w["f"] = max(2, min(w["f"], math.floor((w["h"] + 0.8) / hw["s"])))
            w["h"] = round(max(w["h"], w["f"] * w["s"] + 0.4), 1)
    done = []
    for k in links:
        c, d = (out_b[k[p]]["w"][k[p + 1]] for p in (0, 2))
        step = abs(c["s"] - d["s"]) < 0.02
        done.append([*k, 0, 0, min(c["f"], d["f"]) if step else 1])

    # Roofs.
    if pitched:
        w = hw
        narrow = min(np.hypot(*np.subtract(one_roof[0], one_roof[1])), np.hypot(*np.subtract(one_roof[1], one_roof[2]))) if one_roof else full[1]
        rise = min(max(narrow * 0.21, 1.0), 3.4)
        eave = round(max(tops[hall] + float(np.median(ground[hall])) - w["z"] - rise * 0.5, LOWEST - 0.1), 2)
        w["g"], w["f"], w["eave"], w["h"], w["s"] = 1, 1, eave, round(eave + 0.1, 2), round(min(eave - 0.3, 6.2), 2)
        if one_roof and twin >= 0:
            t = out_b[where[twin][0]]["w"][where[twin][1]]
            w["gr"] = one_roof
            t["under"], t["h"] = 1, round(eave - 0.06, 2)
            t["f"] = max(1, math.floor((eave - 0.2) / STOREY))
            t["s"] = STOREY if t["f"] > 1 else round(min(eave - 0.5, 3.2), 2)
            t["f"] = 1 if t["h"] < t["f"] * t["s"] + 0.2 else t["f"]
            for k in done:
                if where[hall] in (tuple(k[:2]), tuple(k[2:4])) and where[twin] in (tuple(k[:2]), tuple(k[2:4])):
                    k[-1] = 1
    kind = kind_of(s, area, hw["f"])
    hw["e"] = engines
    use(kind, out_b, where, polys, hall, main, area, luck)
    rel = lambda p: [round(float(p[0]) - x0, 2), round(float(p[1]) - y0, 2)]  # noqa: E731
    for i, (k, j) in enumerate(where):
        w = out_b[k]["w"][j]
        w["o"] = [v for xy in rings[i] for v in rel(xy)]
        w["p"] = [round(v, 1) for xy in plants[i][0] for v in rel(xy)] + [round(plants[i][1], 1)] if plants[i] else 0
        if "gr" in w:
            w["gr"] = [v for xy in w["gr"] for v in rel(xy)]
        r = ht.frame(polys[i])
        if i != hall and "under" not in w and pitched and r[2] > 0.93 and r[1] < 16 and w["f"] == 1 and w["u"] != ["tower"]:
            w["g"] = 1
    out = {"n": s["name"] if re.search(r"fire|safety|rescue|emergency|ems\b", s["name"], re.I) else s["name"] + " Fire Department", "k": kind, "l": "", "num": fl.number(s["name"]), "x": x0, "y0": y0, "main": [*rel((main[1] + main[2]) / 2), round(math.degrees(math.atan2(main[4][1], main[4][0])), 1)] if main else 0,
           "bays": [*rel(bays[0]), bays[1]], "sign": near["sign"] and [*rel(near["sign"][:2]), *near["sign"][2:]], "links": [[*k[:4], *rel(k[4:6]), *k[6:]] for k in done], "bld": out_b}
    out["l"] = walls(out, s, pitched, hw, luck)
    out["_"] = {"scan": bool(heights), "town": s["town"], "hall": polys[hall].area, "rest": area - polys[hall].area}
    return out


def use(kind, out_b, where, polys, hall, main, area, luck):
    """What is on each floor of each wing ("u"), the rooms nearest to the hall first."""
    order = sorted((i for i in range(len(polys)) if i != hall), key=lambda i: (main is None or i != main[0], polys[i].distance(polys[hall]), -polys[i].area))
    room = sum(polys[i].area for i in order)
    w = out_b[where[hall][0]]["w"][where[hall][1]]
    w["u"] = ["bay"] + ["quarters"] * (w["f"] - 1)
    ground = ["front", "living"] if room > 95 else ["small"]
    later = {"c": ["gear", "bunks", "training", "bunks", "offices"], "t": ["meeting", "gear", "bunks", "offices"], "a": ["gear", "bunks", "training", "offices"]}[kind]
    if room > 230:
        ground += later[:2]
        later = later[2:]
    if room > 420:
        ground += later[:1]
        later = later[1:]
    left = list(ground)
    for n, i in enumerate(order):
        w = out_b[where[i][0]]["w"][where[i][1]]
        if w.get("u") == ["tower"]:
            continue
        share = max(1, round(len(ground) * polys[i].area / max(room, 1.0)))
        here, left = left[:share], left[share:]
        if not here:
            here = ["store" if polys[i].area < 60 or polys[i].distance(polys[hall]) > 6 else "gear"]
        if polys[i].distance(polys[hall]) > 6 and n > 0 and not (main and main[0] == i):
            here = ["store"]
        w["u"] = [",".join(here)] + [["quarters", "offices", "store"][min(k, 2)] for k in range(w["f"] - 1)]


BIG = re.compile(r"^(Detroit|Engine Number|Highland Park|Hamtramck|Grand Rapids|Flint|Saginaw|Bay City|Lansing|Jackson|Kalamazoo|Battle Creek|Muskegon|Pontiac|Port Huron|Marquette|Calumet|Houghton|Hancock|Ishpeming|Negaunee|Iron|Bessemer|Manistee|Ludington)")


def walls(out, s, pitched, hall, luck):
    """What the walls are made of: a guess from the kind of place, its roof and its storeys."""
    t = luck * 5.1 % 1
    if hall["f"] > 1:
        return "oldred" if BIG.search(s["name"]) or t < 0.5 else ["red", "brown", "cream", "stone"][int(t * 7.99) - 4]
    if pitched and out["k"] == "t":
        return ["metal", "metal", "metalred", "metalwhite", "metal", "block", "red", "tan"][int(t * 7.99)]
    if out["k"] == "t":
        return ["block", "red", "tan", "metal", "brown", "white", "red", "metalwhite"][int(t * 7.99)]
    if out["k"] == "a":
        return ["panel", "metalwhite", "white"][int(t * 2.99)]
    return ["red", "red", "brown", "tan", "stone", "block", "white", "oldred" if BIG.search(s["name"]) else "red"][int(t * 7.99)]


# ------------------------------------------------------------------ stations that the police have too

def share(site, near, luck):
    """Gives one wing of a police station engine doors: a low one with a long front to the street, or a part of it. True if it did."""
    wings = [(b, w) for b, x in enumerate(site["bld"]) for w in range(len(x["w"]))]
    if any("e" in site["bld"][b]["w"][w] for b, w in wings):
        return None
    at = np.array([site["x"], site["y0"]], dtype=float)
    line = lambda w: at + np.array(w["o"], dtype=float).reshape(-1, 2)  # noqa: E731
    get = lambda i: site["bld"][wings[i][0]]["w"][wings[i][1]]  # noqa: E731
    polys = [shapely.Polygon(line(get(i))) for i in range(len(wings))]
    if not all(p.is_valid for p in polys):
        return False
    near["others"] = shapely.STRtree([g for g in near["polygons"] if not any(g.intersection(p).area > 5 for p in polys)])
    near["roads"] = near["roads"] or [polys[0].exterior]
    near["road_tree"] = shapely.STRtree(near["roads"])
    ways = [shapely.Point(at + np.array(site[k][:2])) for k in ("main", "er") if site.get(k)]
    avoid = {i for i in range(len(wings)) if get(i).get("b") or get(i)["u"][0] in ("gym", "dorm", "pods", "chapel") or get(i)["f"] > 1 and polys[i].area < 130 or polys[i].area < 75}
    usual = [get(i)["h"] for i in range(len(wings))]
    order = [i for i in range(len(wings)) if i not in avoid]
    mains = {i for i in order if any(polys[i].exterior.distance(w) < 0.5 for w in ways)}
    front = front_of(polys, usual, near, avoid | (mains if set(order) - mains and max(polys[i].area for i in set(order) - mains) > 150 and len(wings) > 2 else set())) or front_of(polys, usual, near, avoid) or front_of(polys, usual, near, avoid, 4.0)
    if front is None:
        return False
    _, i, a, b, n, o = front
    old = get(i)
    hall, rooms = polys[i], None
    if i in mains or polys[i].area > 420 or old["f"] > 1:
        hit = lambda two: any(two[0].exterior.distance(w) < 1.6 for w in ways)  # noqa: E731
        both = [t for t in (cut(polys[i], a, b, o, c, (luck * 3.3 + d) % 1) for c in (0.45, 0.6) for d in (0, 0.5)) if t and doors_on(ccw(t[0]), a, b, o, 7.0)]
        if not both:
            return False
        two = next((t for t in both if not hit(t)), both[0])
        if hit(two):                                # people come in beside the engines now
            r = ccw(two[1])
            fits = [(n - 4 * abs(t @ o - 1), c, d, t) for c, d, n, t in hp.walls_of(r) if n > 2.6 and two[0].distance(shapely.Point((c + d) / 2 + t * 0.3)) > 0.4
                    and not any(p.distance(shapely.Point((c + d) / 2 + t * 1.2)) < 0.5 for j, p in enumerate(polys) if j != i)]
            if not fits:
                return False
            _, c, d, t = max(fits, key=lambda x: x[0])
            for k in ("main", "er"):
                if site.get(k) and two[0].exterior.distance(shapely.Point(at + np.array(site[k][:2]))) < 1.6:
                    if k == "er":
                        site[k] = 0                 # (cars go into the hall)
                    else:
                        site[k] = [*(round(float(v), 2) for v in (c + d) / 2 - at), round(math.degrees(math.atan2(t[1], t[0])), 1)]
        hall, rooms = two
    r = np.round(ccw(wg.snap(hall, 0.01)), 2)
    e = doors_on(r, a, b, o) or doors_on(r, a, b, o, 7.0)
    if e is None:
        return False
    b_, w_ = wings[i]
    new = dict(old, u=["fsbay"], e=[e], f=1, p=0)
    for k in ("g", "b"):
        new.pop(k, None)
    new["h"] = round(max(old["h"], LOWEST), 1)
    new["s"] = round(min(new["h"] - 0.4, 6.2), 2)
    new["o"] = [round(float(v), 2) for v in (r - at).ravel()]
    if rooms is None:
        site["bld"][b_]["w"][w_] = new
        for k in site["links"]:                     # (upstairs is nothing any more)
            if (k[0], k[1]) == (b_, w_) or (k[2], k[3]) == (b_, w_):
                k[9] = 1
        site["links"] = [k for k in site["links"] if not ((k[0], k[1]) == (b_, w_) and k[7] > 0 or (k[2], k[3]) == (b_, w_) and k[8] > 0)]
    else:
        q = np.round(ccw(wg.snap(rooms, 0.01)), 2)
        r, q = (np.round(x, 2) for x in hp.node([r, q]))
        e = doors_on(r, a, b, o) or doors_on(r, a, b, o, 7.0)
        if e is None:
            return False
        new["o"], new["e"] = [round(float(v), 2) for v in (r - at).ravel()], [e]
        old["o"] = [round(float(v), 2) for v in (q - at).ravel()]
        old["p"] = 0
        n_ = len(site["bld"][b_]["w"])
        site["bld"][b_]["w"].append(new)
        ph, pr = shapely.Polygon(r), shapely.Polygon(q)
        for k in list(site["links"]):
            pt = shapely.Point(at + np.array(k[4:6]))
            for m in (0, 2):
                if (k[m], k[m + 1]) == (b_, w_) and ph.distance(pt) < pr.distance(pt):
                    k[m + 1] = n_
                    if k[7 + m // 2] > 0:
                        if k in site["links"]:
                            site["links"].remove(k)
                    else:
                        k[9] = 1
        best = None
        for c, d, n, t in hp.walls_of(q):
            if n > 2.0 and ph.distance(shapely.Point((c + d) / 2 + t * 0.2)) < 0.05 and (best is None or n > best[0]):
                best = (n, (c + d) / 2)
        if best:
            m = best[1] - at
            site["links"].append([b_, w_, b_, n_, round(float(m[0]), 2), round(float(m[1]), 2), 1.8 if best[0] > 3.4 else 1.3, 0, 0, 1])
    c, d, _, _ = hp.walls_of(r)[e[0]]
    m = (c + d) / 2 - at
    site["bays"] = [round(float(m[0]), 2), round(float(m[1]), 2), round(math.degrees(math.atan2(o[1], o[0])), 1)]
    return True


# ------------------------------------------------------------------ all of them

def pad(town, xy):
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
    for u, v in sorted(((u, v) for u in range(-90, 91, 6) for v in range(-60, 61, 6)), key=lambda s: math.hypot(*s)):
        c = np.array(xy) + t * u + n * v
        box = lambda d: shapely.Polygon([c + t * i * (13.0 + d) + n * j * (9.0 + d) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))])  # noqa: E731, B023
        if town.clear(box(5.0), 1.0):
            return box(0.0)
    return None


def around(town, road_name, whole, street_name=""):
    """What is near a building, for _plan() and share()."""
    close = [int(k) for k in town.road_tree.query(whole.buffer(85), "intersects")]
    mine = sc.spot(None, street_name) if street_name else None
    street = [k for k in (int(k) for k in town.road_tree.query(whole.buffer(150), "intersects")) if mine and mine & sc.spot(None, road_name[k]) == mine]
    if not street:
        k = town.main_road(whole.centroid, 200.0)
        street = [k] if k >= 0 else []
    return {"polygons": [town.g[int(k)] for k in town.tree.query(whole.buffer(40), "intersects")], "roads": [town.lines[k] for k in close],
            "street": shapely.union_all([town.lines[k] for k in street]) if street else None, "sign": ht.off_the_line(town.sign(whole.convex_hull, -1, 300.0))}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--justice", type=Path, help="folder with the police stations: gives those that are fire stations too a hall for the engines")
    ap.add_argument("--only", help="part of a name or town: shows what comes out, writes nothing")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    b, r = read_layers(a.cache)
    sites, shared = fl.stations(a.cache, Path(__file__).resolve().parents[1] / "game/data", b)
    cls, sub = (np.array([c or "" for c in r[k].to_pylist()], dtype=object) for k in ("class", "subtype"))
    keep = np.flatnonzero((sub == "road") & ~np.isin(cls, ["footway", "path", "steps", "cycleway", "bridleway", "track"]))
    town = mf.Town(b.slice(0, 0), r.take(pa.array(keep)), [])
    road_name = [((n or {}).get("primary") or "") for n in r["names"].take(pa.array(keep)).to_pylist()]
    town.g = sc.to_meters_all(shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False)))
    town.tree = shapely.STRtree(town.g)
    if a.only:
        sites = [s for s in sites if re.search(a.only, f"{s['name']} {s['town']}", re.I)]
    jobs = []
    for s in sites:
        near = {}
        if not s["b"]:
            near["pad"] = pad(town, s["xy"])
            if near["pad"] is None:
                mf.log("no room for", s["name"], s["town"])
                continue
        whole = shapely.union_all([x[3] for x in s["b"]]) if s["b"] else near["pad"]
        c = whole.representative_point()
        s["xy"] = (c.x, c.y)
        jobs.append((s, near | around(town, road_name, whole, s["street"]), str(a.cache), str(a.packs)))
    mf.log(f"{len(jobs)} to plan")
    out, failed, none = [], 0, []
    with ProcessPoolExecutor(a.jobs) as ex:
        for f in ex.map(plan, jobs, chunksize=4):
            if f and "failed" in f:
                failed += 1
                mf.log("FAILED", f["failed"])
            elif f and "none" in f:
                none.append(f["none"])
            elif f:
                f["n"] = f["n"] or "Fire Station"
                out.append(f)
    mf.log(f"{failed} failed, no place for an engine: {len(none)}", none[:30])
    report(out)
    if a.only:
        for f in out:
            print(json.dumps(f, ensure_ascii=False))
        return
    write(out, a.out)
    if a.justice:
        give_halls(a.justice, shared, town, road_name)


def give_halls(folder: Path, shared, town, road_name):
    """The police stations that are fire stations too get a hall for the engines."""
    done, points = Counter(), shapely.points(np.array([p for _, p in shared]))
    tree, no = shapely.STRtree(points), []
    for path in sorted(folder.glob("*.json")):
        data = json.loads(path.read_text())
        changed = False
        for site in data["sites"]:
            whole = shapely.union_all([shapely.make_valid(shapely.Polygon(np.array(w["o"], dtype=float).reshape(-1, 2) + [site["x"], site["y0"]])) for b in site["bld"] for w in b["w"]])
            units = {u for b in site["bld"] for w in b["w"] for f in w["u"] for u in f.split(",")}
            if site["k"] in "xcyhal" or not ("fire" in units or len(tree.query(whole, "dwithin", 12.0))):
                continue
            got = share(site, around(town, road_name, whole), sc.luck(site["n"], site["x"]))
            done[{None: "had one", True: "new", False: "no place"}[got]] += 1
            changed |= bool(got)
            if got is False:
                no.append(site["n"])
        if changed:
            path.write_text('{"sites": [\n' + ",\n".join(json.dumps(f, separators=(",", ":"), ensure_ascii=False) for f in data["sites"]) + "\n]}\n")
    mf.log("halls in police stations:", dict(done), no)


def report(out):
    w = [x for f in out for b in f["bld"] for x in b["w"]]
    halls = [x for x in w if x["u"][0] == "bay"]
    mf.log(f"{len(out)} fire stations {dict(Counter(f['k'] for f in out))}, {len(w)} wings, engine doors {sorted(Counter(sum(e[1] for e in x['e']) for x in halls).items())}, two storeys {sum(x['f'] > 1 for x in halls)}, "
           f"pitched {sum('g' in x for x in halls)}, towers {sum(x['u'] == ['tower'] for x in w)}, not scanned {sum(not f['_']['scan'] for f in out)}, only a hall {sum(f['_']['rest'] < 5 for f in out)}, "
           f"without a door {sum(not f['main'] for f in out)}, without a sign {sum(not f['sign'] for f in out)}")
    mf.log("walls:", dict(Counter(f["l"] for f in out)), "units:", dict(Counter(u for x in w for f in x["u"] for u in f.split(","))))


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
    mf.log(f"{len(out)} fire stations in {len(regions)} files, {total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
