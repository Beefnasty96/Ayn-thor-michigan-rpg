"""Every military base, armory, reserve center and Coast Guard station in Michigan, for the game: game/data/base/{i}_{j}.json, one file for
32 by 32 tiles.

    python tools/military.py --cache cache --packs DIR --out game/data/base

--packs is the folder with the map packs (r9_5.zip ...). military_list.py says which there are and which buildings they have. As with the
hospitals (hospitals.py) each building is taken apart into wings (wings.py) with their real heights from public laser scans (lidar.py). On a
base every building is a site of its own, with its own door and number. What each one is used for the map seldom knows: roles() guesses it from
its name, its size, its height, whether many are alike and whether it stands at the apron.

A site: {"n": name, "base": the base it is on or "", "num": its number or "", "k": what it is (ROLES), "a": branch, see military_list.py,
"l": walls (LOOKS in military.gd), "x", "y0", "main": [x, y, degrees], "bays": the same, before the middle of the big doors, "sign": [x, y,
degrees, tall] or 0, "links": as in hospitals.py, "bld": [{"at", "tile", "n", "main", "w": wings}]}.
A wing is like that of a fire station (fire_stations.py): "u" what is on each floor (UNITS in military_rooms.gd), "e" [[wall, doors], ...] with
"dw" and "dh": how wide and high the doors are.

What stands on the ground between them has sites without buildings, one for each tile, "k": "g":
  {"n", "a", "k": "g", "x", "y0", "bld": [], "links": [], "main": 0, "bays": 0, "sign": 0,
   "fence": [[what: 0 chain-link with razor wire, 1 a wall, x, y, ...], ...], "gates": [[x, y, degrees, width], ...],
   "cars": [[kind, x, y, degrees], ...] rows of vehicles, "things": [[kind, x, y, degrees], ...] aircraft, tanks (MilitaryThings)}"""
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
import shapely
import shapely.ops

import fire_stations as fs
import hospitals as hp
import hotels as ht
import justice as ju
import mcfatface as mf
import military_list as ml
import schools as sc
import wings as wg
from build_tiles import TILE

REGION = 32
STOREY = 3.3
# How wide and how high the big doors are at most, with what is between two of them.
DOORS = {"hangar": (7.8, 7.6, 1.0), "motor": (4.3, 4.2, 0.9), "boats": (4.2, 4.0, 0.9), "drill": (3.9, 3.9, 0.9), "warehouse": (3.4, 3.6, 1.6)}
MOST_DOORS = {"hangar": 5, "motor": 8, "boats": 4, "drill": 1, "warehouse": 4}

# What buildings are used for: (area it should have, what it is called).
ROLES = {"hq": "Headquarters", "barracks": "Barracks", "hut": "Barracks", "mess": "Dining Facility", "gym": "Fitness Center", "chapel": "Chapel", "clinic": "Medical Clinic", "exchange": "Base Exchange",
         "school": "Training Center", "motor": "Vehicle Maintenance", "hangar": "Hangar", "warehouse": "Warehouse", "ammo": "Munitions Storage", "tower": "Control Tower", "guard": "Visitor Control",
         "club": "All Ranks Club", "ops": "Operations", "office": "Administration", "shed": "Storage", "armory": "Armory", "reserve": "Reserve Center", "station": "Station", "terminal": "Air Terminal", "boats": "Boat House", "lab": "Research and Engineering"}
NAMED = [("tower", r"control tower"), ("terminal", r"terminal"), ("warehouse", r"parachute|warehouse|supply"), ("gym", r"\bgym\b|fitness"), ("club", r"vandenberg|collins|\bclub\b"), ("exchange", r"exchange|aafes"),
         ("school", r"child|starbase|education|classroom|training facility"), ("mess", r"dining"), ("barracks", r"quarters|lodging|barracks"), ("guard", r"checkpoint|gate"), ("chapel", r"chapel|church"),
         ("hangar", r"hangar|cgas|air station"), ("hq", r"headquarters")]
# One of each on a larger base: how big it is best.
WANTED = [("hq", 1700), ("mess", 1000), ("gym", 1000), ("clinic", 700), ("chapel", 420), ("exchange", 900), ("club", 800), ("ops", 900)]
# Munitions: latitude, longitude, radius.
AMMO = [(42.6207, -82.8303, 125), (45.0880, -83.5712, 75)]
# Where nothing sleeps: offices and laboratories of the army, the state's headquarters.
OFFICES = {"Detroit Arsenal", "Michigan National Guard Joint Force Headquarters"}
WAYS = ("footway", "path", "steps", "cycleway", "bridleway", "pedestrian")


# ------------------------------------------------------------------ what each building of a base is

def round_(p):
    """Tanks and silos."""
    r = shapely.minimum_rotated_rectangle(p)
    return len(p.exterior.coords) > 9 and 0.72 < p.area / r.area < 0.83 and p.area > 0.9 * math.pi * (p.length / 2 / math.pi) ** 2


def roles(list_, polys, names, classes, tops, ramps, base):
    """{building: role} of one base."""
    out = {}
    shape = {k: ht.frame(polys[k]) for k in list_}
    alike = {k: sum(abs(polys[k].area - polys[o].area) < 0.035 * polys[k].area + 1 and abs(shape[k][0] - shape[o][0]) < 1.2 and polys[k].distance(polys[o]) < 260 for o in list_) for k in list_}
    luck = {k: sc.luck("role", round(polys[k].centroid.x)) for k in list_}
    ammo = [ml.m(a, b).buffer(r) for a, b, r in AMMO]
    offices = base in OFFICES
    for k in list_:
        long_, wide, full, _ = shape[k]
        area, h = polys[k].area, tops[k]
        named = next((r for r, w in NAMED if re.search(w, names[k], re.I)), None)
        far = ramps.distance(polys[k]) if ramps is not None else 1e9
        if named:
            out[k] = named
        elif any(a.intersects(polys[k]) for a in ammo):
            out[k] = "ammo" if area > 130 else "shed"
        elif classes[k] == "hangar" or far < 120 and wide > 20 and h > 6.4 and area > 650:
            out[k] = "hangar"
        elif classes[k] == "dormitory" or alike[k] >= 4 and 130 < area < 950 and h < 11 and not offices:
            out[k] = "barracks"
        elif alike[k] >= 4 and area <= 130 and wide > 4.6 and not offices:
            out[k] = "hut"
        elif area < 130:
            out[k] = "shed"
        elif classes[k] in ("industrial", "warehouse"):
            out[k] = "warehouse"
        elif h > 5.2 and wide > 12.5 and area < 9000:
            out[k] = "motor" if luck[k] < (0.35 if offices else 0.55) else "warehouse"
        elif offices and area > 5000:
            out[k] = "lab"
        else:
            out[k] = "office" if area > 260 or luck[k] < 0.4 else "shed" if luck[k] < 0.8 else "school"
    if len(list_) > 25:
        # What every base has.
        for role, best in WANTED:
            free = [k for k in list_ if out[k] in ("office", "warehouse", "school") and not names[k] and polys[k].area > 0.45 * best and shape[k][1] > 8]
            if role not in out.values() and free and not (offices and role in ("chapel", "club")):
                out[min(free, key=lambda k: abs(math.log(polys[k].area / best)) + 0.15 * (out[k] != "office"))] = role
        # (Not a repair hall in every second building.)
        motor = sorted((k for k in list_ if out[k] == "motor"), key=lambda k: luck[k])
        for n, k in enumerate(motor[max(2, len(list_) // 9):]):
            out[k] = ["warehouse", "ops", "warehouse", "school"][n % 4] if polys[k].area < 2500 else "warehouse"
        rest = [k for k in list_ if out[k] == "office" and not names[k]]
        for n, k in enumerate(sorted(rest, key=lambda k: polys[k].centroid.x)):
            out[k] = ["office", "school", "ops", "office", "school", "barracks" if not offices else "office"][n % 6]
    return out


# ------------------------------------------------------------------ one building, or one small post

def halve(p, a, b, o, share, luck, least=5.0):
    """One plain block in two: (the hall, rooms), cut across its longer side. a, b, o: the front of the hall, or None. None if it is too small."""
    long_, wide, full, e = ht.frame(p)
    if long_ < 2 * least + 2 or wide < 5 or full < 0.75:
        return None
    r = hp.corners(p)
    t = r @ e
    if o is not None and abs(e @ o) > 0.7:                 # the front is at one end: rooms at the other
        first = (np.asarray(a) @ e) < t.mean()
    else:
        first = luck < 0.5
    n = np.array([-e[1], e[0]])
    rest = max(least, (t.max() - t.min()) * (1 - share))
    x = t.max() - rest if first else t.min() + rest
    c = e * x + n * (r @ n).mean()
    two = [q for q in shapely.ops.split(p, shapely.LineString([c - n * 400, c + n * 400])).geoms if q.geom_type == "Polygon" and q.area > 1]
    if len(two) != 2:
        return None
    two.sort(key=lambda q: (np.array(q.centroid.coords[0]) @ e) * (1 if first else -1))
    return two if min(q.area for q in two) > 30 else None


def straight(pieces, far=0.45, crooked=2.5):
    """The same outlines with every wall that is nearly square to the longest ones exactly so (rooms and furniture need straight walls),
    unless that would move a corner more than `far`. Pieces that touch stay together."""
    todo, out = set(range(len(pieces))), list(pieces)
    while todo:
        group, front_ = set(), [todo.pop()]
        while front_:
            i = front_.pop()
            group.add(i)
            for j in [j for j in todo if pieces[i].distance(pieces[j]) < 0.06]:
                todo.discard(j)
                front_.append(j)
        ids = sorted(group)
        rings = [np.array(shapely.remove_repeated_points(pieces[i].exterior, 0.02).coords)[:-1, :2] for i in ids]
        ways = [(math.degrees(math.atan2(d[1], d[0])), math.hypot(*d)) for r in rings for d in np.roll(r, -1, 0) - r]
        ways = [w for w in ways if w[1] > 1] or ways
        off = np.array([[(d - e + 45) % 90 - 45 for d, _ in ways] for e, _ in ways])                 # how far each wall is from square to each
        long_ = np.array([n for _, n in ways])
        q = int(np.argmax((np.abs(off) < 1) @ long_))
        near = np.abs(off[q]) < 1
        base = math.radians(ways[q][0] + np.average(off[q][near], weights=long_[near]))
        turn = np.array([[math.cos(base), -math.sin(base)], [math.sin(base), math.cos(base)]])       # p @ turn: into the frame of the walls
        at = np.vstack(rings).mean(0)
        flat = [(r - at) @ turn for r in rings]
        p = np.vstack(flat)
        first = np.cumsum([0] + [len(r) for r in flat])
        tie = [list(range(len(p))), list(range(len(p)))]

        def root(t, q):
            while t[q] != q:
                q = t[q]
            return q

        for a in range(len(p)):                                      # corners that are the same
            for b in range(a + 1, len(p)):
                if np.hypot(*(p[a] - p[b])) < 0.06:
                    for t in tie:
                        t[root(t, a)] = root(t, b)
        for k, r in enumerate(flat):
            for q in range(len(r)):
                a, b = first[k] + q, first[k] + (q + 1) % len(r)
                d = p[b] - p[a]
                n = math.hypot(*d)
                for x in (0, 1):                                     # a wall along the other axis has one x for both its ends
                    if abs(d[x]) < n * math.sin(math.radians(crooked)) or abs(d[x]) < 0.12 and n > 0.6:
                        tie[x][root(tie[x], a)] = root(tie[x], b)
                        e = d / n
                        for c in range(len(p)):                      # and so has a corner of a neighbor that lies on it
                            v = p[c] - p[a]
                            if not first[k] <= c < first[k + 1] and 0 < v @ e < n and abs(v[0] * e[1] - v[1] * e[0]) < 0.06:
                                tie[x][root(tie[x], c)] = root(tie[x], a)
        new = p.copy()
        for x in (0, 1):
            sets = {}
            for q in range(len(p)):
                sets.setdefault(root(tie[x], q), []).append(q)
            for list_ in sets.values():
                new[list_, x] = p[list_, x].mean()
        if np.hypot(*(new - p).T).max() > far:
            continue
        polys = [shapely.Polygon(new[first[k]:first[k + 1]] @ turn.T + at) for k in range(len(ids))]
        if all(w.is_valid and abs(w.area - pieces[i].area) < 0.04 * pieces[i].area + 1 for w, i in zip(polys, ids)):
            for w, i in zip(polys, ids):
                out[i] = w
    return out


def doors_on(r, a, b, o, what, off=0.8):
    """[wall, how many doors] for the wall of a ring on the line from a to b."""
    w, _, post = DOORS[what]
    best, most = None, w + 0.5
    for q, (c, d, n, t) in enumerate(hp.walls_of(r)):
        if t @ o > 0.97 and abs(((c + d) / 2 - a) @ o) < off and n > most:
            best, most = q, n
    return [best, max(1, min(MOST_DOORS[what], math.floor((most - 0.6) / (w + post))))] if best is not None else None


def plan(job):
    try:
        return _plan(*job)
    except Exception:  # noqa: BLE001
        return {"failed": f"{job[0]['name']} {job[0]['num']}: {traceback.format_exc(limit=-3)}"}


def height_of(job):
    """The height of a building that isn't in the list of roles yet."""
    s, near, cache = job
    todo = ht.parts_of(s["b"])
    if not todo:
        return None
    scan = ht.scan_of(cache, s)
    return wg.Heights(scan, near).of(max((p for _, p in todo), key=lambda p: p.area)) if scan else None


def hall_unit(role):
    """What the big room of a building is."""
    return {"armory": "drill", "reserve": "drill", "motor": "motor", "hangar": "hangar", "gym": "gym", "warehouse": "warehouse", "station": "boats", "boats": "boats", "mess": "messhall", "chapel": "chapel",
            "exchange": "exchange", "ammo": "ammo", "hut": "openbay", "shed": "storage", "club": "clubhall", "guard": ""}.get(role, "")


def _plan(s, near, cache, packs):
    x0, y0 = map(round, s["xy"])
    role, luck = s["role"], sc.luck(s["name"] + s["num"], round(s["xy"][0]))
    todo = sorted(ht.parts_of(s["b"]), key=lambda t: (t[0] != 0, -t[1].area))
    if not todo:
        return None
    alone = []
    for t in todo:
        if not any(t[1].intersection(o[1]).area > 0.4 * t[1].area for o in alone):
            alone.append(t)
    todo = alone
    scan = ht.scan_of(cache, s)
    heights = wg.Heights(scan, near["polygons"]) if scan else None
    whole = [p for _, p in todo]
    near["roads"] = near["roads"] or [whole[0].exterior]
    near["road_tree"] = shapely.STRtree(near["roads"])
    near["others"] = shapely.STRtree([g for g in near["polygons"] if not any(g.intersection(p).area > 5 for p in whole)])

    pieces, tops, of, flat_ = [], [], [], []
    plain = role in ("hut", "shed", "ammo", "hangar", "tower") or s["area"] < 260
    for k, (q, p) in enumerate(todo):
        h0 = heights.of(p) if heights else None
        flat = h0 is None or h0 < 2.3
        if flat:
            known = s["b"][q][4], s["b"][q][5]
            h0 = known[1] * STOREY + 0.8 if known[1] else max(known[0] or 0, 0) or (7.0 if role in ("hangar", "armory", "motor", "warehouse") else 4.2)
        h0 = min(h0, 45.0)
        for w in ([p] if p.area < 240 or flat or plain and ht.frame(p)[2] > 0.6 else sc.at_necks(wg.wings(p, heights))):
            pieces.append(w)
            tops.append(h0 if flat else min(heights.of(w) or h0, 45.0))
            of.append(k)
            flat_.append(flat)

    # The hall: the largest low part of the main building. Small posts of the Coast Guard have their boats in a building of their own.
    unit = hall_unit(role)
    hall, twin, front = None, -1, None
    big = role in ("hangar", "motor", "station", "boats", "warehouse", "armory", "reserve")
    extra = {}
    if unit:
        fits = [i for i in range(len(pieces)) if ht.frame(pieces[i])[1] > (6.4 if big else 4.4) and tops[i] < 26]
        if role == "station":
            other = [i for i in fits if of[i] != 0]
            fits = other or [i for i in fits if pieces[i].area > 90 and (len(fits) > 1 or pieces[i].area > 260)]
        else:
            fits = [i for i in fits if of[i] == 0]
        if fits:
            hall = max(fits, key=lambda i: pieces[i].area * (1.25 if tops[i] > 5.4 else 1.0) * (1.0 if ht.frame(pieces[i])[2] > 0.75 else 0.6))
    if hall is not None and big:
        # Where the big doors are: to the apron, to the water, to the street.
        avoid = {i for i in range(len(pieces)) if i != hall}
        look = dict(near)
        if role in ("hangar",) and near["ramp"] is not None:
            look["street"] = near["ramp"]
        front = fs.front_of(pieces, tops, look, avoid, 6.0) or fs.front_of(pieces, tops, look, avoid, 2.5)
    if hall is not None:
        p = pieces[hall]
        rest = sum(q.area for i, q in enumerate(pieces) if of[i] == of[hall] and i != hall)
        share = {"drill": 0.52, "hangar": 0.82, "motor": 0.72, "warehouse": 0.86, "gym": 0.74, "boats": 0.55, "messhall": 0.60, "chapel": 0.72, "exchange": 0.80, "clubhall": 0.55}.get(unit)
        if share and rest < (0.5 if unit == "drill" else 0.2) * p.area and p.area > 190 and (role != "station" or of[hall] == 0):
            two = halve(p, front[2] if front else None, front[3] if front else None, front[5] if front else None, share, luck)
            if two and front and not doors_on(fs.ccw(two[0]), front[2], front[3], front[5], unit, 7.0):
                two = halve(p, front[2], front[3], front[5], share, 1 - luck)
                two = two if two and doors_on(fs.ccw(two[0]), front[2], front[3], front[5], unit, 7.0) else None
            if two:
                pieces[hall] = two[0]
                pieces.append(two[1])
                tops.append(tops[hall])
                of.append(of[hall])
                flat_.append(flat_[hall])
                twin = len(pieces) - 1
        extra[hall] = unit
    if role == "station":                    # more garages of a station
        for i in range(len(pieces)):
            if i != hall and of[i] != 0 and pieces[i].area > 85 and ht.frame(pieces[i])[1] > 6.4:
                extra[i] = "storage"

    pieces = straight(pieces)
    out_b, rings, where, plants = [], [], [], []
    for k, (q, w) in enumerate(todo):
        c, ct = w.representative_point(), w.centroid
        name = s["names"][q]
        out_b.append({"at": [round(c.x - x0, 1), round(c.y - y0, 1)], "tile": [int(ct.x // TILE), int(ct.y // TILE)], "n": name if k and name and len(name) < 40 and name != s["name"] else "", "main": int(k == 0), "w": []})
    for i, w in enumerate(pieces):
        w = wg.without_fins(max(wg.parts(wg.snap(w, 0.01)), key=lambda x: x.area))
        rings.append(fs.ccw(w))
        plants.append(heights.plant(w, tops[i]) if heights and not flat_[i] and tops[i] > 6 and i not in extra and i != twin else None)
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
    engines, bays, o = [], None, None
    if hall is not None and front and tops[hall] > 3.9:
        _, _, a, b, _, o = front
        doors = doors_on(rings[hall], a, b, o, unit) or doors_on(rings[hall], a, b, o, unit, 7.0)
        if doors:
            q0, q1, _, _ = hp.walls_of(rings[hall])[doors[0]]
            engines = [doors]
            bays = [(q0 + q1) / 2, round(math.degrees(math.atan2(o[1], o[0])), 1)]

    def score(w):
        i, c, d, n, t = w
        m = (c + d) / 2
        pt = shapely.Point(m + t * 6)
        k = near["road_tree"].query_nearest(pt, max_distance=90)
        v = (near["roads"][k[0]].distance(pt) if len(k) else 90) * 0.55 + (0 if of[i] == 0 else 60) + (0 if n > 4 else 5)
        if near["street"] is not None:
            v += min(near["street"].distance(pt), 150) * 0.3
        if hall is not None and i == hall and count > 1:
            v += 24
        v += 40 if near["others"].query(shapely.Point(m + t * 3), "dwithin", 1.5).size else 0
        return v

    big_walls = [hp.walls_of(rings[hall])[e[0]][0] for e in engines]
    fits = [w for w in free if w[3] > 2.6 and not (w[0] == hall and any(np.allclose(w[1], q) for q in big_walls))]
    main = min(fits, key=score) if fits else None
    links = []
    for i, r in enumerate(rings):
        k, j = where[i]
        out_b[k]["w"][j]["d"] = round(hp.run_of(r), 2)
    for (i, j), list_ in meet.items():
        n, c, d, t = max(list_, key=lambda x: x[0])
        links.append([*where[i], *where[j], *hp.place_link(rings, out_b, where, i, j, c, d, n, t)])

    # Heights: each building on the level of its door.
    map_ = hp.Ground(Path(packs))
    ground = [map_.under(r) for r in rings]
    index = {w: i for i, w in enumerate(where)}
    group = hp.groups(count, [(index[k[0], k[1]], index[k[2], k[3]]) for k in links])
    level = {}
    for g in set(group):
        mine = [i for i in range(count) if group[i] == g]
        if engines and hall in mine:
            level[g] = max((map_.at(*(q0 + (q1 - q0) * f + o * d)) or 0.0) for f in (0.2, 0.5, 0.8) for d in (0.5, 2.5)) + 0.13
        elif main and main[0] in mine:
            m = (main[1] + main[2]) / 2
            level[g] = max((map_.at(*(m + main[4] * d)) or 0.0) for d in (0.5, 2.0)) + 0.14
        else:
            level[g] = float(np.percentile(ground[max(mine, key=lambda i: polys[i].area)], 88)) + 0.13
    for i in range(count):
        k, j = where[i]
        w = out_b[k]["w"][j]
        z = level[group[i]]
        top = float(np.median(ground[i])) + tops[i] - z
        w["z"] = round(z, 2)
        if i in extra:
            least = {"hangar": 6.4, "drill": 5.2, "motor": 4.8, "boats": 4.6, "warehouse": 4.2, "gym": 5.0}.get(extra[i], 3.1)
            w["f"] = 1
            w["h"] = round(max(top, least), 1)
            w["s"] = round(min(w["h"] - 0.4, {"drill": 9.0, "hangar": 11.0}.get(extra[i], 7.0)), 2)
            if extra[i] in ("openbay", "ammo", "storage", "messhall", "exchange", "clubhall"):
                w["s"] = round(min(w["s"], 4.4), 2)
        else:
            tower = role == "tower" and polys[i].area < 160 and top > 9
            w["f"] = min(max(1, math.floor((top + 0.5) / STOREY)), 9)
            w["h"] = round(max(top, w["f"] * STOREY + 0.4 if w["f"] > 1 else 3.2), 1)
            w["s"] = STOREY if w["f"] > 1 else round(min(w["h"] - 0.35, 3.2), 2)
            if tower:
                w["u"] = ["tower"]
    done = []
    for k in links:
        c, d = (out_b[k[p]]["w"][k[p + 1]] for p in (0, 2))
        step = abs(c["s"] - d["s"]) < 0.02
        done.append([*k, 0, 0, min(c["f"], d["f"]) if step else 1])
    if engines:
        w = out_b[where[hall][0]]["w"][where[hall][1]]
        w["e"] = engines
        w["dw"], w["dh"] = DOORS[unit][0], round(min(DOORS[unit][1], w["s"] - 0.45), 2)
    use(s, out_b, where, polys, hall, main, extra, of)
    rel = lambda p: [round(float(p[0]) - x0, 2), round(float(p[1]) - y0, 2)]  # noqa: E731
    for i, (k, j) in enumerate(where):
        w = out_b[k]["w"][j]
        w["o"] = [v for xy in rings[i] for v in rel(xy)]
        w["p"] = [round(v, 1) for xy in plants[i][0] for v in rel(xy)] + [round(plants[i][1], 1)] if plants[i] else 0
        r = ht.frame(polys[i])
        lone = sum(of[q] == of[i] for q in range(count)) == 1
        if lone and r[2] > 0.93 and r[1] < 15.5 and w["f"] <= 2 and role in ("hut", "barracks", "shed", "station", "office", "school", "chapel", "mess", "club", "guard"):
            w["g"] = 1
    out = {"n": s["title"], "base": s["base"], "num": s["num"], "k": role, "a": s["a"], "l": walls(s, tops[0], luck), "x": x0, "y0": y0,
           "main": [*rel((main[1] + main[2]) / 2), round(math.degrees(math.atan2(main[4][1], main[4][0])), 1)] if main else 0, "bays": [*rel(bays[0]), bays[1]] if bays else 0,
           "sign": [*rel(near["sign"][:2]), *near["sign"][2:]] if near["sign"] else 0, "links": [[*k[:4], *rel(k[4:6]), *k[6:]] for k in done], "bld": out_b}
    out["_"] = {"scan": bool(heights), "doors": sum(e[1] for e in engines), "area": sum(p.area for p in polys)}
    return out


# What is in the rooms: on the lowest floor in turn, and above.
INSIDE = {
    "armory": (["front", "supply", "arms", "classes", "offices", "lockers", "kitchen"], ["offices", "classes"]), "reserve": (["front", "classes", "supply", "arms", "offices", "lockers"], ["offices", "classes"]),
    "station": (["watch", "galley", "gear", "crew"], ["crew", "offices"]), "hq": (["front", "ops", "offices", "classes"], ["offices", "ops", "offices"]), "office": (["front", "offices", "classes"], ["offices"]),
    "barracks": (["barfront", "rooms", "rooms"], ["rooms"]), "hut": (["openbay"], ["rooms"]), "mess": (["messfront", "kitchen"], ["offices"]), "gym": (["lockers", "weights"], ["weights"]), "chapel": (["chaplain"], ["offices"]),
    "clinic": (["medfront", "medic", "medic"], ["medic"]), "exchange": (["stock"], ["offices"]), "school": (["front", "classes", "classes"], ["classes"]), "motor": (["shopfront", "supply"], ["offices"]),
    "hangar": (["shopfront", "gear", "ops"], ["offices"]), "warehouse": (["shopfront"], ["offices"]), "ammo": (["storage"], ["offices"]), "shed": (["storage"], ["offices"]), "tower": (["front", "ops", "radio"], ["offices", "radio"]),
    "guard": (["guard"], ["offices"]), "club": (["messfront", "galley"], ["offices"]), "ops": (["front", "ops", "radio", "offices"], ["offices", "ops"]), "terminal": (["front", "ops", "offices"], ["offices"]), "boats": (["gear"], ["offices"]),
    "lab": (["front", "lab", "offices", "lab", "classes"], ["offices", "lab", "offices"])}


def use(s, out_b, where, polys, hall, main, extra, of):
    """What is on each floor of each wing ("u"), beginning where people come in."""
    first, above = INSIDE[s["role"]]
    at = polys[main[0]] if main else polys[0]
    order = sorted((i for i in range(len(polys)) if i not in extra), key=lambda i: (not main or i != main[0], of[i], polys[i].distance(at), -polys[i].area))
    room = sum(polys[i].area for i in order if of[i] == 0)
    left = list(first) if room > 260 or len(first) < 3 else first[:2] if room > 110 else first[:1]
    many = len(left)
    n = 0
    for i, u in extra.items():
        out_b[where[i][0]]["w"][where[i][1]]["u"] = [u]
    for i in order:
        w = out_b[where[i][0]]["w"][where[i][1]]
        if "u" in w:
            continue
        share = max(1, round(many * polys[i].area / max(room, 1.0)))
        here, left = left[:share], left[share:]
        if of[i] != 0:
            here = ["storage"] if polys[i].area < 120 else ["supply", "offices"]
        elif not here:
            here = [first[(1 + n) % len(first)] if len(first) > 1 else first[0]]
            n += 1
        w["u"] = [",".join(here)] + [above[k % len(above)] for k in range(w["f"] - 1)]


def walls(s, top, luck):
    """What the walls are made of: a guess."""
    t = luck * 5.1 % 1
    role, a = s["role"], s["a"]
    pick = lambda *l: l[int(t * (len(l) - 0.01))]  # noqa: E731
    if role == "ammo":
        return "bunker"
    if role in ("hangar", "motor", "warehouse", "boats"):
        return pick("metaltan", "metaltan", "metalgray", "metalwhite", "block") if a != "c" else pick("metalwhite", "metalwhite", "metalgray")
    if role == "hut":
        return pick("hut", "hut", "block")
    if a == "c":
        return pick("coast", "coast", "coast", "red")
    if role == "armory":
        return pick("oldred", "red", "red", "brown", "tan") if s["area"] < 2600 else pick("red", "brown", "tan", "block", "oldred")
    if role == "tower":
        return "panel"
    if s["base"] in OFFICES:
        return pick("red", "panel", "brown", "panel")
    if role == "shed":
        return pick("metaltan", "block", "metalgray")
    return pick("tan", "tan", "block", "brown", "red", "panel") if a == "f" else pick("tan", "block", "white", "brown", "tan")


# ------------------------------------------------------------------ what stands outside

AIRCRAFT = {"warthog": (17.5, 16.3), "tanker": (39.9, 41.5), "hawk": (16.4, 19.8), "rescue": (16.4, 19.8)}
# What stands on the apron of which base: kind, how many.
# Few: Chris wants about a fifth of what would stand on a full one.
FEW = 0.16
ON_APRON = {"Selfridge Air National Guard Base": [("warthog", 2), ("tanker", 1), ("hawk", 1)], "Alpena Combat Readiness Training Center": [("warthog", 1)], "Battle Creek Air National Guard Base": [("hawk", 1)],
            "Grayling Army Airfield": [("hawk", 1)], "Grand Ledge Army Aviation Support Facility": [("hawk", 1)], "Coast Guard Air Station Traverse City": [("rescue", 1)], "Coast Guard Air Station Detroit": [("rescue", 1)],
            "Coast Guard Air Facility Muskegon": [("rescue", 1)]}


def turn_of(v):
    return round(math.degrees(math.atan2(v[1], v[0])), 1)


def on_apron(aprons, blocked, what, luck):
    """Aircraft in rows on the aprons: [[kind, x, y, degrees], ...], nose across the longer side."""
    out, taken = [], []
    for kind, many in what:
        span, deep = AIRCRAFT[kind]
        spots = []
        for g in aprons:
            for p in wg.parts(g):
                long_, wide, _, e = ht.frame(p)
                n = np.array([-e[1], e[0]])
                r = hp.corners(p)
                s, t = r @ e, r @ n
                rows = max(1, int((wide - 14) // (deep + 14)))
                for row in range(min(rows, 3)):
                    y = t.min() + (t.max() - t.min()) * (row + 0.5) / min(rows, 3)
                    for x in np.arange(s.min() + span * 0.5 + 10, s.max() - span * 0.5 - 10, span + 7.0):
                        c = e * x + n * y
                        box = shapely.Polygon([c + e * a * (span / 2 + 2) + n * b * (deep / 2 + 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
                        if p.contains(box) and not blocked.intersects(box) and not any(box.intersects(q) for q in taken):
                            spots.append((c, n, box))
        # (Together, not all over the place.)
        for c, n, box in spots[int(len(spots) * 0.12):][:many]:
            out.append([kind, float(c[0]), float(c[1]), turn_of(n)])
            taken.append(box)
    return out


def row_of_cars(lots, blocked, polys, kinds, many, luck, reach=70.0):
    """Vehicles side by side, near one of the polygons: on a parking lot of theirs, else on free ground. [[kind, x, y, degrees], ...], and what they cover."""
    pitch, deep = 3.6, 8.2
    for p in polys:
        best = None
        e0 = ht.frame(p)[3]
        lot = [q for g in lots if g.distance(p) < reach for q in wg.parts(g) if q.area > 350]
        for q in lot + [None]:
            e = ht.frame(q)[3] if q is not None else e0
            for e in (e, np.array([-e[1], e[0]])):
                n = np.array([-e[1], e[0]])
                for want in (many,):
                    long_ = want * pitch + 1
                    area = q if q is not None else p.buffer(34)
                    x0, y0, x1, y1 = area.bounds
                    for x in np.arange(x0 + 3, x1 - 2, 7.0):
                        for y in np.arange(y0 + 3, y1 - 2, 7.0):
                            c = np.array([x, y])
                            box = shapely.Polygon([c + e * a * long_ / 2 + n * b * deep / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
                            if not area.contains(box) or blocked.intersects(box):
                                continue
                            v = box.distance(p) - 3 * want
                            if best is None or v < best[0]:
                                best = (v, c, e, n, want, box)
                    if best:
                        break
            if best:
                break
        if best:
            _, c, e, n, want, box = best
            return [[kinds[int((luck * 97 + k * 7.13) % len(kinds))], *map(float, c + e * ((k - (want - 1) / 2) * pitch)), turn_of(n)] for k in range(want)], box
    return [], None


def outside(places, sites, polys, fences, gates, roads, aprons, taxi, lots, water, base_name, a, ground, luck):
    """The sites without buildings of one base or one post."""
    mine = [polys[k] for p in places for k in p["b"]]
    body = shapely.union_all(mine).buffer(0.4)
    drive = shapely.union_all([r.buffer(3.6) for r in roads]) if roads else shapely.Point()
    walls_ = shapely.union_all([shapely.LineString(q).buffer(1.5) for _, q in fences]) if fences else shapely.Point()
    doors = []
    for s in sites:                          # nothing stands before a door
        for key, wide, deep in (("bays", 24, 26), ("main", 5, 9)):
            if s[key]:
                o = np.array([math.cos(math.radians(s[key][2])), math.sin(math.radians(s[key][2]))])
                e = np.array([-o[1], o[0]])
                c = np.array([s["x"] + s[key][0], s["y0"] + s[key][1]])
                doors.append(shapely.Polygon([c + e * i * wide / 2 + o * j * deep for i, j in ((-1, 0), (1, 0), (1, 1), (-1, 1))]))
    signs = [shapely.Point(s["x"] + s["sign"][0], s["y0"] + s["sign"][1]).buffer(3.5) for s in sites if s["sign"]]
    blocked = shapely.union_all([body.buffer(2.0), drive, walls_, *doors, *signs, *water])
    around = [g.buffer(0.5) for g in near_others(polys, mine)]
    blocked = shapely.union_all([blocked, *around]) if around else blocked
    shapely.prepare(blocked)
    cars, things = [], []
    # Aircraft.
    hard = shapely.union_all([body.buffer(4.0), *doors[:0]])
    for p in {p["name"] for p in places}:
        if p in ON_APRON:
            here = shapely.union_all([polys[k] for q in places if q["name"] == p for k in q["b"]])
            mine_ = [g for g in aprons if g.distance(here) < 260]
            if mine_:
                things += on_apron(mine_, hard, ON_APRON[p], luck)
            elif sites:
                hangar = next((s for s in sites if s["k"] == "hangar" and s["bays"]), None)
                if hangar:
                    o = np.array([math.cos(math.radians(hangar["bays"][2])), math.sin(math.radians(hangar["bays"][2]))])
                    e = np.array([-o[1], o[0]])
                    c = np.array([hangar["x"] + hangar["bays"][0], hangar["y0"] + hangar["bays"][1]]) + o * 26
                    for k, (kind, many) in enumerate(ON_APRON[p]):
                        for q in range(min(many, 3)):
                            c2 = c + e * (q - (min(many, 3) - 1) / 2) * 21 + o * 24 * k
                            if not hard.intersects(shapely.Point(c2).buffer(10)) and not near_road(c2, roads, 11):
                                things.append([kind, *map(float, c2), hangar["bays"][2]])
    taken = [shapely.Point(t[1], t[2]).buffer(AIRCRAFT[t[0]][1] * 0.6) for t in things]
    # Vehicles beside those who repair them, the armories, and some on every base.
    if a in "afn" or a == "c":
        green = {"a": ["bumvee", "bumvee_cargo", "bumvee", "bumvee_gun", "oshgosh", "oshgosh", "blast_buggy"], "f": ["bumvee", "bumvee_cargo", "oshgosh", "bumvee"], "n": ["bumvee_gun", "bumvee", "bumvee_cargo", "oshgosh"], "c": ["silveradont_wt", "silveradont_wt", "f_minus"]}[a]
        for s in sorted(sites, key=lambda s: ({"motor": 0, "armory": 0, "reserve": 0, "station": 0, "hq": 1}.get(s["k"], 2), sc.luck("cars", s["x"]))):
            if len(cars) >= 13:
                break
            many = {"motor": 9, "armory": 7, "reserve": 6, "warehouse": 4, "barracks": 0, "hq": 3, "station": 2, "ops": 3}.get(s["k"], 0) * FEW
            many = int(many + sc.luck("few", s["x"]))
            p = [polys[k] for q in places if q.get("site") is s for k in q["b"][:1]]
            if not many or not p or s["k"] in ("warehouse",) and sc.luck("cars", s["x"]) < 0.55:
                continue
            row, box = row_of_cars([g for g in lots if g.intersects(ground)] if ground is not None else lots, shapely.union_all([blocked, *taken]), p, green, many, sc.luck("cars", s["x"]))
            if row:
                cars += row
                taken.append(box.buffer(2.5))
    # Something old on a slab of concrete before the armories and headquarters.
    for s in sites:
        kind = {"armory": "tank", "reserve": "howitzer", "hq": {"a": "tank", "f": "warthog"}.get(a, "anchor"), "station": "anchor"}.get(s["k"])
        if not kind or not s["main"] or s["k"] in ("armory", "reserve") and sc.luck("tank", s["x"]) > 0.72:
            continue
        o = np.array([math.cos(math.radians(s["main"][2])), math.sin(math.radians(s["main"][2]))])
        e = np.array([-o[1], o[0]])
        c = np.array([s["x"] + s["main"][0], s["y0"] + s["main"][1]])
        size = {"tank": 5.2, "howitzer": 4.0, "anchor": 1.8, "warthog": 10.5}[kind]
        no = shapely.union_all([blocked, *taken])
        for d in range(int(size) + 6, 48, 4):
            spot = next((c + o * d + e * t for t in (9, -9, 14, -14, 20, -20, 27, -27) if not no.intersects(shapely.Point(c + o * d + e * t).buffer(size)) and (ground is None or ground.contains(shapely.Point(c + o * d + e * t)))), None)
            if spot is not None:
                things.append([kind, *map(float, spot), round(s["main"][2] + (0 if kind == "anchor" else 55), 1)])
                taken.append(shapely.Point(spot).buffer(size))
                break
    # By tile.
    tile = lambda x, y: (int(x // TILE), int(y // TILE))  # noqa: E731
    out = defaultdict(lambda: {"fence": [], "gates": [], "cars": [], "things": []})
    for kind, q in fences:
        line = shapely.LineString(q)
        x0, y0, x1, y1 = line.bounds
        for i in range(int(x0 // TILE), int(x1 // TILE) + 1):
            for j in range(int(y0 // TILE), int(y1 // TILE) + 1):
                hit = line.intersection(shapely.box(i * TILE, j * TILE, (i + 1) * TILE, (j + 1) * TILE))
                hit = shapely.line_merge(hit) if hit.geom_type == "MultiLineString" else hit
                for part in getattr(hit, "geoms", [hit]):
                    if part.geom_type == "LineString" and part.length > 0.4:
                        out[i, j]["fence"].append((kind, list(part.coords)))
    for g in gates:
        out[tile(*g[:2])]["gates"].append(g)
    for c in cars:
        out[tile(*c[1:3])]["cars"].append(c)
    for c in things:
        out[tile(*c[1:3])]["things"].append(c)
    result = []
    for (i, j), d in out.items():
        x0, y0 = i * TILE + TILE // 2, j * TILE + TILE // 2
        r = lambda x, y: [round(x - x0, 2), round(y - y0, 2)]  # noqa: E731, B023
        result.append({"n": base_name, "base": base_name, "num": "", "k": "g", "a": a, "l": "tan", "x": x0, "y0": y0, "main": 0, "bays": 0, "sign": 0, "links": [], "bld": [],
                       "fence": [[k, *(v for q in pts for v in r(*q))] for k, pts in d["fence"]], "gates": [[*r(*g[:2]), *g[2:]] for g in d["gates"]],
                       "cars": [[c[0], *r(*c[1:3]), c[3]] for c in d["cars"]], "things": [[c[0], *r(*c[1:3]), c[3]] for c in d["things"]]})
    return result


def near_road(c, roads, far):
    return any(r.distance(shapely.Point(c)) < far for r in roads)


def near_others(polys, mine):
    """The other buildings near them."""
    tree = near_others.tree
    ids = {int(k) for p in mine for k in tree.query(p.buffer(75), "intersects")}
    return [polys[k] for k in ids]


# ------------------------------------------------------------------ all of them

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", help="part of a name: shows what comes out, writes nothing")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    root = Path(__file__).resolve().parents[1] / "game/data"
    land = ml.grounds(a.cache)
    bt, rt, it = ml.layers(a.cache, land)
    places, g, rows = ml.places(a.cache, root, land, bt)
    if a.only:
        places = [p for p in places if a.only.lower() in p["name"].lower()]
    names, classes = [hp.name_of(r) for r in rows], [r["class"] or "" for r in rows]
    town = mf.Town(bt, rt, [])
    road_rows = [x for x in rt.drop(["geometry"]).to_pylist() if x["subtype"] == "road" and x["class"] not in WAYS]
    road_name = [hp.name_of(x) for x in road_rows]
    infra = list(zip(hp.shapes(it), it.drop(["geometry"]).to_pylist()))
    of_class = lambda *c: [q for q, x in infra if x["class"] in c and not q.is_empty]  # noqa: E731
    aprons = [q for q in of_class("apron") if q.geom_type in ("Polygon", "MultiPolygon")]
    taxi, lots = of_class("taxiway", "runway"), [q for q in of_class("parking") if q.geom_type in ("Polygon", "MultiPolygon")]
    ramp_tree = shapely.STRtree(aprons + taxi)
    lines = [(p if p.geom_type == "LineString" else shapely.LineString(p.exterior.coords), x["class"]) for q, x in infra if x["class"] in ("fence", "wall") for p in getattr(q, "geoms", [q]) if p.geom_type in ("LineString", "Polygon")]
    tree = shapely.STRtree(g)
    near_others.tree = tree
    body = lambda k: [rows[k]["id"], names[k], classes[k], g[k], rows[k]["height"], rows[k]["num_floors"]]  # noqa: E731
    mf.log(len(places), "places,", sum(len(p["b"]) for p in places), "buildings")

    # What each building of the bases is.
    base = [p for p in places if p["base"] >= 0]
    with ProcessPoolExecutor(a.jobs) as ex:
        got = list(ex.map(height_of, [({"b": [body(p["b"][0])]}, [g[int(k)] for k in tree.query(g[p["b"][0]].buffer(40), "intersects")], str(a.cache)) for p in base], chunksize=4))
    tops = {p["b"][0]: h if h and h > 2.3 else rows[p["b"][0]]["height"] or 4.0 for p, h in zip(base, got)}
    mf.log("heights known of", sum(h is not None for h in got), "of", len(got))
    base = [p for p in base if not round_(wg.parts(g[p["b"][0]])[0])]
    places = [p for p in places if p["base"] < 0] + base
    for n, b in enumerate(ml.BASES):
        mine = [p for p in base if p["base"] == n]
        if not mine:
            continue
        ids = [p["b"][0] for p in mine]
        ramp = [(aprons + taxi)[int(k)] for k in ramp_tree.query(shapely.union_all([g[k] for k in ids]).buffer(200), "intersects")]
        role = roles(ids, g, names, classes, tops, shapely.union_all(ramp) if ramp else None, b[0])
        for q, p in enumerate(sorted(mine, key=lambda p: (-round(g[p["b"][0]].centroid.y / 220), g[p["b"][0]].centroid.x))):
            k = p["b"][0]
            p["role"] = role[k]
            real = re.search(r"building (\d+)", names[k], re.I)
            p["num"] = real[1] if real else f"{b[4]}{100 + q * 3 + int(sc.luck(q, k) * 3)}"
    jobs = []
    for p in places:
        k0 = p["b"][0]
        p.setdefault("role", p["post"])
        whole = shapely.union_all([g[k] for k in p["b"]])
        label = names[k0] if p["base"] >= 0 and names[k0] and len(names[k0]) < 44 and not re.match(r"USCG$|CGAS$|CG$|AAFES$|building \d", names[k0], re.I) else ""
        c = g[k0].representative_point()
        s = {"name": p["name"], "title": label or (p["name"] if p["base"] < 0 else ROLES[p["role"]]), "base": p["name"] if p["base"] >= 0 else "", "num": p.get("num", ""), "role": p["role"], "a": p["a"], "xy": (c.x, c.y), "area": g[k0].area,
             "b": [body(k) for k in p["b"]], "names": [names[k] for k in p["b"]]}
        near = fs.around(town, road_name, whole)
        ramp = [(aprons + taxi)[int(k)] for k in ramp_tree.query(whole.buffer(160), "intersects")]
        near["ramp"] = shapely.union_all(ramp) if ramp else None
        if near["sign"] and math.dist(near["sign"][:2], (c.x, c.y)) > 70 + 0.7 * math.sqrt(g[k0].area):
            near["sign"] = None
        if p["base"] >= 0 and (g[k0].area < 200 or p["role"] in ("hut", "shed", "ammo", "barracks")):
            near["sign"] = None              # (its number is on the wall)
        jobs.append((s, near, str(a.cache), str(a.packs)))
    mf.log(f"{len(jobs)} to plan")
    out, failed = [], 0
    with ProcessPoolExecutor(a.jobs) as ex:
        for p, f in zip(places, ex.map(plan, jobs, chunksize=4)):
            if f and "failed" in f:
                failed += 1
                mf.log("FAILED", f["failed"])
            elif f:
                p["site"] = f
                out.append(f)
    mf.log(f"{failed} failed")
    # The ground between them.
    groups = defaultdict(list)
    for n, p in enumerate(places):
        groups[ml.BASES[p["base"]][0] + ml.BASES[p["base"]][4] if p["base"] >= 0 else f"post {n}"].append(p)
    outer = []
    for key, list_ in groups.items():
        whole = shapely.union_all([g[k] for p in list_ for k in p["b"]])
        ground = list_[0]["ground"]
        inside = ground.buffer(12) if ground is not None else whole.buffer(45)
        close = [town.lines[int(k)] for k in town.road_tree.query(inside, "intersects")]
        f = {"walls": [], "fences": [], "box": inside.bounds}
        fences, gates, _ = ju.fences(f, [(line, what) for line, what in lines if inside.contains(line.centroid)], close, [g[k] for p in list_ for k in p["b"]])
        if ground is not None and len(fences) > 0:
            drive = shapely.union_all(close) if close else whole.exterior if whole.geom_type == "Polygon" else whole.convex_hull.exterior
            ju.let_in(fences, gates, shapely.union_all([whole, *near_others(g, [ground] if ground.area < 3e6 else [whole])]).buffer(0.4), drive)
        name = ml.BASES[list_[0]["base"]][0] if list_[0]["base"] >= 0 else list_[0]["name"]
        br = ml.BASES[list_[0]["base"]][1] if list_[0]["base"] >= 0 else list_[0]["a"]
        got = outside(list_, [p["site"] for p in list_ if "site" in p], g, fences, gates, close, [q for q in aprons if q.intersects(inside)], taxi, [q for q in lots if q.intersects(inside)], [], name, br, ground, sc.luck(name, 1))
        outer += got
        mf.log(name, f"{len(list_)} sites, {sum(len(q['fence']) for q in got)} fences, {sum(len(q['gates']) for q in got)} gates, {sum(len(q['cars']) for q in got)} vehicles,", dict(Counter(t[0] for q in got for t in q["things"])),
               dict(Counter(p["role"] for p in list_)) if len(list_) > 1 else "")
    report(out)
    if a.only:
        for f in out + outer:
            print(json.dumps(f, ensure_ascii=False))
        return
    write(out + outer, a.out)


def report(out):
    w = [x for f in out for b in f["bld"] for x in b["w"]]
    mf.log(f"{len(out)} sites {dict(Counter(f['k'] for f in out))}, {len(w)} wings, big doors {sum(f['_']['doors'] for f in out)}, not scanned {sum(not f['_']['scan'] for f in out)}, without a door {sum(not f['main'] for f in out)}, "
           f"floors {sorted(Counter(x['f'] for x in w).items())}")
    mf.log("walls:", dict(Counter(f["l"] for f in out)), "units:", dict(Counter(u for x in w for f in x["u"] for u in f.split(","))))


def write(out, folder: Path):
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("*.json"):
        old.unlink()
    regions = defaultdict(list)
    for f in sorted(out, key=lambda f: (f["x"], f["y0"], f["n"], f["num"])):
        f.pop("_", None)
        regions[f["x"] // TILE // REGION, f["y0"] // TILE // REGION].append(f)
    total = 0
    for (i, j), list_ in regions.items():
        text = '{"sites": [\n' + ",\n".join(json.dumps(f, separators=(",", ":"), ensure_ascii=False) for f in list_) + "\n]}\n"
        (folder / f"{int(i)}_{int(j)}.json").write_text(text)
        total += len(text.encode())
    mf.log(f"{len(out)} sites in {len(regions)} files, {total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
