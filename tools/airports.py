"""Every terminal, hangar and control tower at Michigan's airports, for the game: game/data/airports/{i}_{j}.json, one file for 32 by 32 tiles.

    python tools/airports.py --cache cache --packs DIR --fields game/data/airfields --out game/data/airports [--only TVC]

--packs is the folder with the map packs (r9_5.zip ...), --fields what airfields.py wrote (run it first: its airliners say where the
gates are). airport_list.py says which airports there are. As with the hospitals (hospitals.py) each building is taken apart into wings
(wings.py) with their real heights from public laser scans (lidar.py). Left out: what stands on military ground, and buildings that
other places of the game have (fire stations, schools, hotels ...).

A site is one building, or several that touch: {"n": name, "a": airport, "c": its code, "k": kind, "l": walls (LOOKS in airports.gd),
"no": number of the hangar or 0, "x", "y0", "main": [x, y, degrees] the door for people or 0, "bays": before the big doors, "back": the
same on the other side, "apron": the door to the planes, "sign": 0, "links": as in hospitals.py, "gates": [[building, wing, x, y,
degrees out, floor, kind of plane or -1, its x, y, degrees, name of the gate], ...], "in": [[kind of plane, x, y, degrees, look, floor],
...] planes in a hangar, "bld": [{"at", "tile", "n", "main", "w": wings}]}.
A wing: "o" outline, "z" floor, "h" height over it, "f" storeys, "s" floor to floor, "d" the way it runs, "p" what stands on the roof, and
    "u": what is on each floor: a hall (HALLS in airport_rooms.gd) or units "fbo,planning" (UNITS there)
    "e": [[wall, doors, width, height, [meters along the wall, ...]], ...] the big doors
    "nu": hangars in a row (kind n)
    "g": 1 if it has a pitched roof, "eave": how high that starts

Kinds: t terminal for airlines, g for everybody else (FBO), h hangar, n row of small hangars, x freight, m museum, o office.
towers.json: [[x, y, degrees, height, width, 1 if a building of the map stood there, airport], ...]: control towers."""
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

import airfields as af
import airport_list as al
import hospitals as hp
import hotels as ht
import mcfatface as mf
import schools as sc
import wings as wg
from build_tiles import TILE, TO_M

REGION = 32
STOREY = 4.6                   # floor to floor in a terminal
OFFICE = 3.4
LONGEST = 78.0                 # of one wing: an inside is built as a whole
UNIT = 12.6                    # one hangar of a row along the wall
TALL = [2.95, 2.57, 2.4, 3.4, 2.5, 2.27, 3.0, 4.4, 4.65, 4.7, 7.6, 6.9, 9.3, 11.0, 15.9, 14.2, 4.0, 5.6, 3.64]          # of af.PLANES
SMALL, MIDDLE, LARGE = ["trainer", "lowwing", "trainer", "cub", "lowwing", "twin", "ultralight"], ["twin", "kingair", "trainer", "feeder", "heli", "lowwing"], ["jet", "kingair", "bigjet", "jet", "twin"]
AVIATION = re.compile(r"hangar|aviation|avflight|\baero|\bair\b|airport|flight|\bfbo\b|^delta|skywest|envoy|^GA$|KRMY|SMAT|civil air|airlines|\bjet|pentastar|duncan|terminal|control tower|cargo|fedex|ups$|museum|customs and gen", re.I)
NOT_OURS = re.compile(r"fire|ARFF|rescue|academy|school|college of|localizer|VOR|antenna|parking|shuttle|car rental|hotel|westin|weather|administration building|FSDO|bank|brewing|restaurant|wind tunnel|conference|national guard|army|bomber plant|"
                      r"services center|technical education|maintenance$|federal aviation administration$|dollar|church|repair|collision", re.I)
TERMINAL = re.compile(r"terminal|concourse", re.I)
GENERAL = re.compile(r"\bfbo\b|general aviation|aviation center|eagle flight|airport \(|airport$|airport terminal|terminal", re.I)
MUSEUM = re.compile(r"museum|air zoo|discovery center", re.I)
FREIGHT = re.compile(r"fedex|\bups\b|cargo|freight|dhl", re.I)
TOWERED = {"DTW", "GRR", "FNT", "LAN", "MBS", "TVC", "AZO", "BTL", "MKG", "PTK", "YIP", "ARB", "DET", "JXN", "SAW", "APN"}
SKIP = {"house", "detached", "garage", "garages", "parking", "roof", "church", "hotel", "school", "residential", "apartments", "static_caravan", "shed", "greenhouse", "barn", "cabin", "retail", "carport", "pavilion", "shelter", "storage_tank",
        "semidetached_house", "terrace", "grandstand", "hospital", "bridge", "fire_station", "farm", "farm_auxiliary", "sports_centre", "public", "college", "university"}
# Towers that don't show by themselves: seen in the scans, next to other buildings or among trees.
TOWER_AT = {"AZO": (537230.2, 187609.2), "BTL": (561739.4, 195272.6), "MKG": (480898.7, 290648.4), "MBS": (654806.5, 332407.8), "JXN": (626910.0, 190735.0), "ARB": (685854.9, 188643.5), "APN": (691414.0, 505968.2),
            "LAN": (615258.0, 248140.0)}
# The building at these places is the terminal (it has no name on the map).
IS_TERMINAL = {"IWD": (-90.1349, 46.5250)}


def taken(root: Path):
    out = list(sc.taken(root))
    for name in ("schools", "hotels", "fire"):
        for path in sorted((root / name).glob("*.json")):
            for s in json.loads(path.read_text())["sites"]:
                out += [shapely.Point(s["x"] + b["at"][0], s["y0"] + b["at"][1]) for b in s["bld"]]
    return shapely.STRtree(out)


def gates_of(fields: Path, a):
    """The airliners airfields.py put before a wall: [{"wall", "out", "kind", "xy", "deg", "ref", "way"}, ...], in map coordinates."""
    out = []
    b = a["part"].bounds
    for i in range(int(b[0] // TILE), int(b[2] // TILE) + 1):
        for j in range(int(b[1] // TILE), int(b[3] // TILE) + 1):
            path = fields / f"{i // af.REGION}_{j // af.REGION}.json"
            if path not in _files:
                _files[path] = json.loads(path.read_text())["tiles"] if path.exists() else {}
            for t in _files[path].get(f"{i}_{j}", {}).get("t", []):
                if t[0] not in ("gate", "plane") or t[0] == "plane" and len(t) < 7:
                    continue
                p = np.array([i * TILE + t[1] / 100, (j + 1) * TILE - t[2] / 100])
                f = np.array([math.cos(math.radians(t[3])), -math.sin(math.radians(t[3]))])
                if t[0] == "gate":
                    out.append({"wall": p, "out": f, "kind": -1, "xy": p, "deg": 0.0, "ref": t[4] or "", "way": 1})
                else:
                    side = t[8] / 100
                    wall = p + f * math.sqrt(max((t[7] / 100) ** 2 - side ** 2, 0.0)) + np.array([-f[1], f[0]]) * side
                    out.append({"wall": wall, "out": -f, "kind": t[4], "xy": p, "deg": round(math.degrees(math.atan2(f[1], f[0])), 1), "ref": str(t[9]), "way": t[6]})
    return out


_files = {}


# ------------------------------------------------------------------ which buildings

def buildings(a, world, used, gates):
    """[(number, polygon, name, class, distance to pavement, guess of the kind), ...] of one airport."""
    pave = [r["g"].buffer(3) for r in a["aprons"]] + [r["g"].buffer(6) for r in a["taxi"]] + [r.box() for r in a["runways"]]
    pave = shapely.union_all(pave)
    zone = a["part"].union(a["ground"]) if a["ground"] is not None else a["part"]
    ground = a["ground"] if a["ground"] is not None else shapely.Polygon()
    terminals = {int(world.tree.query_nearest(shapely.Point(g["wall"]))[0]) for g in gates} if a["kind"] == "c" else set()
    if a["code"] in IS_TERMINAL:
        terminals = {int(world.tree.query_nearest(shapely.Point(TO_M.transform(*IS_TERMINAL[a["code"]])))[0])}
    out = []
    for k in map(int, world.tree.query(zone.buffer(30), "intersects")):
        p, name, cls = world.g[k], world.name[k], world.cls[k]
        if p.area < 60 or p.geom_type != "Polygon" or world.mil is not None and world.mil.contains(p.centroid) or len(used.query(p.buffer(1), "intersects")):
            continue
        d = p.distance(pave)
        within = ground.contains(p.centroid)
        kind = ""
        if k in terminals or a["kind"] == "c" and TERMINAL.search(name) and not GENERAL.search(name.replace("Terminal", "")) and p.area > 700:
            kind = "t"
        elif cls in SKIP or NOT_OURS.search(name) and not MUSEUM.search(name) or name and not AVIATION.search(name):
            continue
        elif re.search(r"control tower", name, re.I):
            kind = "c"
        elif MUSEUM.search(name):
            kind = "m"
        elif FREIGHT.search(name):
            kind = "x"
        elif name and GENERAL.search(name) and p.area < 2200 and not re.search(r"hangar", name, re.I):
            kind = "g"
        elif cls == "hangar" or name:
            kind = "h" if d < 250 else ""
        elif a["kind"] != "s" and (d < 45 and within or d < 9) and p.area > 75:
            kind = "?"
        elif a["code"] in TOWERED and within and p.area < 1500:
            kind = "tower?"
        if kind:
            out.append((k, p, name, cls, d, kind))
    return out, pave


# ------------------------------------------------------------------ one building

def cut_long(p, most):
    """A long building in pieces no longer than that."""
    a, b, _, e = ht.frame(p)
    n = math.ceil(a / most)
    if n < 2:
        return [p]
    c = np.array(shapely.minimum_rotated_rectangle(p).centroid.coords[0])
    side = np.array([-e[1], e[0]])
    out = []
    for q in range(n):
        lo, hi = -a / 2 + a * q / n - (5 if q == 0 else 0), -a / 2 + a * (q + 1) / n + (5 if q == n - 1 else 0)
        box = shapely.Polygon([c + e * lo - side * (b + 5), c + e * hi - side * (b + 5), c + e * hi + side * (b + 5), c + e * lo + side * (b + 5)])
        out += [x for x in wg.parts(p.intersection(box)) if x.area > 6]
    small = [x for x in out if x.area < 40]
    out = [x for x in out if x.area >= 40]
    for x in small:
        i = max(range(len(out)), key=lambda i: out[i].buffer(0.05).intersection(x.exterior).length)
        both = shapely.union_all([out[i].buffer(0.02, join_style="mitre"), x.buffer(0.02, join_style="mitre")]).buffer(-0.02, join_style="mitre")
        if both.geom_type == "Polygon" and not both.interiors:
            out[i] = both
    return out


def no_holes(p):
    """A building round a yard is cut open: a wing has one outline."""
    if not any(shapely.Polygon(r).area > 12 for r in p.interiors):
        return [shapely.Polygon(p.exterior)]
    e = ht.frame(p)[3]
    c = np.array(shapely.Polygon(max(p.interiors, key=lambda r: shapely.Polygon(r).area)).centroid.coords[0])
    line = shapely.LineString([c - e * 3000, c + e * 3000])
    return [y for x in shapely.ops.split(p, line).geoms if x.geom_type == "Polygon" and x.area > 20 for y in no_holes(x)]


def ccw(p):
    r = hp.corners(p)
    return r if shapely.Polygon(r).exterior.is_ccw else r[::-1]


def plan(job):
    try:
        return _plan(*job)
    except Exception:  # noqa: BLE001
        return {"failed": f"{job[0]['a']} {job[0]['name']}: {traceback.format_exc(limit=-3)}"}


def find_tower(heights, p, rest):
    """A small high piece of a building: (center, height), or None."""
    xy, h = heights.inside(p)
    ok = np.isfinite(h)
    xy, h = xy[ok], h[ok]
    if len(h) < 8:
        return None
    top = float(np.percentile(h, 99.5))
    low = float(np.percentile(h, 45))
    if top < 13.5 or p.area > 220 and top < low + 7.5:
        return None
    high = xy[h > max(top * 0.72, 11.0)]
    if len(high) < 6 or len(high) > 420:
        return None
    return np.median(high, axis=0), top


def lone_tower(cache, world, f):
    """The line for towers.json of one that stands by itself (TOWER_AT)."""
    c = np.array(TOWER_AT[f["code"]])
    at = shapely.Point(c)
    scan = sc.raster(Path(cache), "ap", at.buffer(25))
    heights = wg.Heights(scan, list(world.houses(at, 45.0)))
    high = float(np.nanpercentile(heights.rough[np.hypot(heights.x - c[0], heights.y - c[1]) < 3.0], 90))
    under = [k for k in map(int, world.tree.query(at.buffer(2.0), "intersects")) if world.g[k].area < 320]
    r = world.rt.query(at, "dwithin", 300.0)
    lines = [y for y in list(world.r[r])]
    road = min(lines, key=lambda y: y.distance(at)) if lines else shapely.Point(c + [0, -9])
    q = shapely.ops.nearest_points(road, at)[0]
    way = np.array([q.x, q.y]) - c
    if under:
        d = wg.directions(world.g[under[0]])[0]
        way = max((np.array([math.cos(math.radians(d + t)), math.sin(math.radians(d + t))]) for t in (0, 90, 180, 270)), key=lambda o: o @ way)
    return [round(float(c[0]), 2), round(float(c[1]), 2), round(math.degrees(math.atan2(way[1], way[0])), 1), round(high, 1), 7.6 if high < 26 else 8.6 if high < 45 else 9.6, int(bool(under)), f["name"], f["code"]]


def _plan(s, near, cache, packs):
    kind = s["kind"]
    x0, y0 = map(round, s["xy"])
    luck = sc.luck(s["a"], s["name"], x0, y0)
    parts = [(q, y) for q, (_, p, *_) in enumerate(s["b"]) for x in wg.parts(shapely.make_valid(p.simplify(0.25))) if x.area > 40 for y in no_holes(x)]
    if not parts:
        return None
    scan = sc.raster(Path(cache), "ap", shapely.union_all([p for _, p in parts]).buffer(12))
    if scan is not None and not np.isfinite(scan["ground"]).any():
        scan = None
    heights = wg.Heights(scan, near["polygons"]) if scan else None
    tower = None
    if s.get("tower_at"):
        c = np.array(s["tower_at"])
        q, p = min(parts, key=lambda x: x[1].distance(shapely.Point(c)))
        x_, y_ = heights.x - c[0], heights.y - c[1]
        tower = (c, float(np.nanpercentile(heights.rough[np.hypot(x_, y_) < 3.0], 90)), q, p)
    elif s["code"] in TOWERED and s["code"] not in TOWER_AT and heights and kind in ("c", "tower?", "?", "h", "g"):
        for q, p in parts:
            t = find_tower(heights, p, parts) if p.area < 2300 else None
            if t and (tower is None or t[1] > tower[1]):
                tower = (*t, q, p)
    map_ = hp.Ground(Path(packs))
    out_t = None
    if tower and (kind in ("c", "tower?") or tower[3].area < 260 or s.get("tower_at")):
        c, high, q, p = tower
        alone = p.area < 230
        wide = 7.6 if high < 26 else 8.6 if high < 45 else 9.6
        # Its door looks away from what it stands in, or to the nearest road.
        k = near["road_tree"].query_nearest(shapely.Point(c))
        q_ = shapely.ops.nearest_points(near["roads"][k[0]], shapely.Point(c))[0] if len(k) else shapely.Point(c + [0, -1])
        way = np.array([q_.x, q_.y]) - c
        if not alone:
            r = ccw(p)
            lines = sorted(((abs((c - a) @ o), a, o, e_) for a, b, n, o in hp.walls_of(r) if n > wide for e_ in [(b - a) / n]), key=lambda w: w[0])
            if lines:
                off, a, o, e_ = lines[0]
                c = c + o * (off - wide / 2 + 0.0) if off < 25 else c
                way = o
        else:
            d = wg.directions(p)[0]
            opts = [np.array([math.cos(math.radians(d + t)), math.sin(math.radians(d + t))]) for t in (0, 90, 180, 270)]
            way = max(opts, key=lambda o: o @ way)
        way = way / max(np.hypot(*way), 1e-6)
        out_t = [round(float(c[0]), 2), round(float(c[1]), 2), round(math.degrees(math.atan2(way[1], way[0])), 1), round(high, 1), wide, int(alone), s["a"], s["code"]]
        if alone:
            parts = [x for x in parts if x[1] is not p]
            if not parts:
                return {"tower": out_t}
        else:
            hole = shapely.Polygon([c + way * u + np.array([-way[1], way[0]]) * v for u, v in ((-wide / 2 - 0.2, -wide / 2 - 0.2), (30, -wide / 2 - 0.2), (30, wide / 2 + 0.2), (-wide / 2 - 0.2, wide / 2 + 0.2))])
            left = [x for x in wg.parts(p.difference(hole)) if x.area > 30]
            parts = [x for x in parts if x[1] is not p] + [(q, x) for x in left]
        kind = "o" if kind in ("c", "tower?") else kind
    if kind == "tower?":
        return None
    if kind == "c":
        kind = "o"

    # ---- wings and their heights
    pieces, tops, of, flat = [], [], [], []
    for q, p in parts:
        h0 = heights.of(p) if heights else None
        guess = h0 is None or h0 < 2.4
        if guess:
            h0 = {"t": 6.4, "g": 4.4, "h": 6.5, "n": 4.2, "x": 8.0, "m": 9.0}.get(kind, 5.5)
        most = LONGEST if kind == "t" else 90.0
        ws = [p] if guess or p.area < 260 else sc.at_necks(wg.wings(p, None if kind == "t" else heights))
        for w in [y for x in ws for y in cut_long(x, most)]:
            pieces.append(w)
            top = h0 if guess else heights.of(w) or h0
            if top < 2.6:                           # not there yet when it was scanned
                top = max(h0, 6.2 if kind == "t" else 3.6)
            tops.append(min(max(top, 5.2) if kind == "t" and w.area > 200 else top, 36.0))
            of.append(q)
            flat.append(guess)
    area = sum(p.area for p in pieces)
    if kind == "?":
        # Something without a name by the apron: a hangar if it is high enough for one.
        big = max(range(len(pieces)), key=lambda i: pieces[i].area)
        if tops[big] >= 4.1 and flat[big] is False:
            kind = "h"
        elif s["d"] < 40 and 85 < area < 1500:
            kind = "o"
        else:
            return {"tower": out_t} if out_t else None
    if kind == "h":
        a, b, full, _ = ht.frame(shapely.union_all([p for _, p in parts]))
        if len(parts) == 1 and a > 2.55 * b and 8.5 < b < 21 and a > 31 and full > 0.8 and max(tops) < 8.2:
            kind = "n"
            pieces = cut_long(parts[0][1], 78.0)
            tops, of, flat = [max(tops)] * len(pieces), [parts[0][0]] * len(pieces), [flat[0]] * len(pieces)

    rings, plants = [], []
    for i, w in enumerate(pieces):
        w = wg.without_fins(max(wg.parts(wg.snap(w, 0.01)), key=lambda x: x.area))
        w = shapely.Polygon(w.exterior)
        rings.append(ccw(w))
        plants.append(heights.plant(w, tops[i]) if heights and not flat[i] and tops[i] > 5 and kind in "tgxo" else None)
    rings = [np.round(r, 2) for r in hp.node(rings)]
    polys = [shapely.Polygon(r) for r in rings]
    if not all(p.is_valid for p in polys):
        polys = [p if p.is_valid else p.buffer(0) for p in polys]
    count = len(rings)
    tree = shapely.STRtree(polys)
    others = shapely.STRtree([g for g in near["polygons"] if not any(g.intersection(p).area > 5 for _, p in parts)])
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

    # ---- buildings of the map: each wing on the tile its middle is on
    out_b, where, wings = [], [None] * count, [{} for _ in range(count)]
    homes = {}
    for q in sorted(set(of)):
        p = max((x for u, x in parts if u == q), key=lambda x: x.area)
        whole = s["b"][q][1]
        c, ct = p.representative_point(), whole.centroid
        home = (int(ct.x // TILE), int(ct.y // TILE))
        mine = [i for i in range(count) if of[i] == q]
        tile = {i: (int(polys[i].centroid.x // TILE), int(polys[i].centroid.y // TILE)) for i in mine}
        if home not in tile.values():
            tile[min(mine, key=lambda i: polys[i].distance(ct))] = home
        for t in sorted(set(tile.values()), key=lambda t: t != home):
            b = {"at": [round(c.x - x0, 1), round(c.y - y0, 1)], "tile": list(t), "n": parody(s["b"][q][2]), "main": 0, "w": []}
            if t != home:
                b["new"] = 1
            homes[q, t] = len(out_b)
            for i in mine:
                if tile[i] == t:
                    where[i] = (len(out_b), len(b["w"]))
                    b["w"].append(wings[i])
            out_b.append(b)
    for i, r in enumerate(rings):
        wings[i]["d"] = hp.run_of(r)
    links = []
    for (i, j), list_ in meet.items():
        n, c, d, t = max(list_, key=lambda x: x[0])
        at = hp.place_link(rings, out_b, where, i, j, c, d, n, t)
        if kind == "t" and n > 5:
            at[2] = min(n - 1.4, 5.0)
        links.append([i, j, *at])
    group = hp.groups(count, [(k[0], k[1]) for k in links])
    ground = [map_.under(r) for r in rings]

    # ---- where what is
    ctx = {"s": s, "near": near, "pieces": polys, "rings": rings, "tops": tops, "free": free, "wings": wings, "group": group, "others": others, "ground": ground, "map": map_, "luck": luck, "links": links, "flat": flat, "area": area, "of": of}
    site = {"main": None, "bays": None, "back": None, "apron": None, "gates": [], "in": []}
    if kind == "t":
        terminal(ctx, site)
    elif kind in ("h", "n", "x", "m"):
        kind = hangar(ctx, site, kind)
    if kind in ("g", "o"):
        office(ctx, site, kind)
    if kind == "":
        return {"tower": out_t} if out_t else None
    done = []
    for i, j, x, y, wide in links:
        a, b = wings[i], wings[j]
        u, v = a.get("step", 0), b.get("step", 0)
        if abs(a["z"] - u * STOREY - b["z"] + v * STOREY) > 0.05:
            continue
        low, high = max(u, v), min(u + a["f"], v + b["f"])
        if abs(a["s"] - b["s"]) > 0.02:
            high = min(high, low + 1) if low - u == 0 and low - v == 0 or a["f"] > 1 and b["f"] == 1 and low == v or b["f"] > 1 and a["f"] == 1 and low == u else low
        if high > low:
            done.append([*where[i], *where[j], round(x - x0, 2), round(y - y0, 2), round(wide, 2), low - u, low - v, high - low])
    rel = lambda p: [round(float(p[0]) - x0, 2), round(float(p[1]) - y0, 2)]  # noqa: E731
    way = lambda e: [*rel(e[0]), round(math.degrees(math.atan2(e[1][1], e[1][0])), 1)] if e else 0  # noqa: E731
    for i, w in enumerate(wings):
        w.pop("step", None)
        w["o"] = [v for xy in rings[i] for v in rel(xy)]
        w["p"] = [round(v, 1) for xy in plants[i][0] for v in rel(xy)] + [round(plants[i][1], 1)] if plants[i] else 0
    big = max(range(count), key=lambda i: polys[i].area)
    for i in range(count):
        out_b[where[i][0]]["main"] = 1
    name = s["name"] if s["name"] not in ("GA", "Hangar", "Aircraft Hangar", "Aircraft Hangars") else ""
    out = {"n": parody(name), "a": s["a"], "c": s["code"], "k": kind, "l": walls(kind, wings[big], polys[big].area, luck, s), "no": 0, "x": x0, "y0": y0, "main": way(site["main"]), "bays": way(site["bays"]), "back": way(site["back"]), "apron": way(site["apron"]),
           "sign": 0, "links": done, "gates": [[*where[g[0]], *rel(g[1]), g[2], g[3], g[4], *rel(g[5]), g[6], g[7]] for g in site["gates"]], "in": [[p[0], *rel(p[1]), *p[2:]] for p in site["in"]], "bld": out_b}
    out["_"] = {"scan": bool(heights), "area": area, "mil": 0}
    return {"site": out, "tower": out_t}


def best_wall(ctx, walls, want, away=None):
    """The free wall for a door: `want(point, outward)` says how bad a place is."""
    best = None
    for w in walls:
        i, c, d, n, t = w
        m = (c + d) / 2
        if n < 1.9 or ctx["others"].query(shapely.Point(m + t * 2.5), "dwithin", 1.2).size:
            continue
        v = want(m, t) + (6 if n < 4 else 0) + (0 if away is None else away(w))
        if best is None or v < best[0]:
            best = (v, w)
    return best[1] if best else None


def to_road(ctx):
    near = ctx["near"]

    def f(m, t):
        p = shapely.Point(m + t * 6)
        k = near["road_tree"].query_nearest(p, max_distance=200)
        return (near["roads"][k[0]].distance(p) if len(k) else 200) * 0.7 + 14 * bool(near["pave"].distance(p) < 2)
    return f


def floors_of(w, high, s, most):
    w["f"] = max(1, min(most, math.floor((high + 0.7) / s)))
    w["s"] = s if w["f"] > 1 else round(min(high - 0.35, 6.4 if high > 7 else 4.6), 2)
    w["h"] = round(max(high, w["f"] * s + 0.45 if w["f"] > 1 else 3.3), 1)


# ------------------------------------------------------------------ a terminal

def terminal(ctx, site):
    wings, polys, s, near = ctx["wings"], ctx["pieces"], ctx["s"], ctx["near"]
    n = len(wings)
    gates = [g for g in s["gates"] if min(p.distance(shapely.Point(g["wall"])) for p in polys) < 6.0]
    # The street is on the other side than the planes.
    to_gates = np.mean([g["wall"] for g in gates], axis=0) - np.array(shapely.union_all(polys).centroid.coords[0]) if gates else np.zeros(2)
    to_gates = to_gates / max(np.hypot(*to_gates), 12.0)
    named = [i for i in range(n) if re.search("terminal", s["b"][ctx["of"][i]][2], re.I)]
    main = best_wall(ctx, [w for w in ctx["free"] if not named or w[0] in named], to_road(ctx), lambda w: 34 * float(w[4] @ to_gates) + 30 * float(((w[1] + w[2]) / 2 - np.mean([g["wall"] for g in gates], axis=0)) @ to_gates > -10) * bool(gates) - min(w[3], 40) * 0.5 - min(polys[w[0]].area, 4000) * 0.004 + 25 * any(np.hypot(*(g["wall"] - (w[1] + w[2]) / 2)) < 12 for g in gates))
    i0 = main[0]
    m, o = (main[1] + main[2]) / 2, main[4]
    site["main"] = (m, o)
    base = max([ctx["map"].at(*(m + o * d)) or 0.0 for d in (0.5, 2.0)]) + 0.14
    if len({g for g in ctx["group"]}) == 1 and max(map(np.median, ctx["ground"])) - base < 2.0:
        base = max(base, float(np.percentile(np.concatenate([np.asarray(g) for g in ctx["ground"]]), 60)) + 0.10)
    for i, w in enumerate(wings):
        # Where the ground falls away behind the entrance there is a floor more below.
        here = float(np.median(ctx["ground"][i]))
        w["step"] = 0 if i == i0 or abs(here - base) < 2.3 else round((here - base) / STOREY)
        w["z"] = round(base + w["step"] * STOREY, 2)
        high = max(ctx["tops"][i] + here - w["z"], 3.4)
        if w["step"] < 0:
            high = max(high, (1 - w["step"]) * STOREY + 0.5)
        floors_of(w, high, STOREY, 4)
        w["u"] = []
    # Gates: the wing behind the wall an airliner stands at.
    at_gate = Counter()
    for g in gates:
        best = None
        for w in ctx["free"]:
            i, c, d, L, t = w
            if L < 3.4 or t @ g["out"] < 0.7:
                continue
            e = (d - c) / L
            x = float(np.clip((g["wall"] - c) @ e, 1.5, L - 1.5))
            far = float(np.hypot(*(c + e * x - g["wall"])))
            if far < 9 and (best is None or far < best[0]):
                best = (far, i, c + e * x, t)
        if best is None or any(h[0] == best[1] and np.hypot(*(h[1] - best[2])) < 3.4 for h in site["gates"]):
            continue
        _, i, p, t = best
        k = 1 if wings[i]["f"] > 1 and g["way"] == 1 else 0
        at_gate[i] += 1
        if g["way"] == 1:
            site["gates"].append((i, p, round(math.degrees(math.atan2(t[1], t[0])), 1), k, g["kind"], g["xy"], g["deg"], g["ref"]))
        elif site["apron"] is None:
            site["apron"] = (p, t)
    order = sorted(range(n), key=lambda i: polys[i].distance(shapely.Point(m)))
    if not at_gate:
        side = best_wall(ctx, [w for w in ctx["free"] if w[4] @ o < 0.5], lambda p, t: near["pave"].distance(shapely.Point(p + t * 6)) - 8 * (t @ -o))
        if side is not None:
            site["apron"] = ((side[1] + side[2]) / 2, side[4])
            at_gate[side[0]] += 1
        else:
            at_gate[order[-1]] += 1
    many = [i for i in order if polys[i].area > 150]
    if len(many) < 2 or sum(polys[i].area for i in many) < 1500:
        # A small one: all of it in one hall.
        big = i0 if polys[i0].area > 0.45 * ctx["area"] else max(range(n), key=lambda i: polys[i].area)
        for i, w in enumerate(wings):
            w["u"] = ["whole" if i == big else "ap_offices"] + ["ap_offices"] * (w["f"] - 1)
    else:
        rooms = {}
        rest = [i for i in many if i != i0 and not at_gate[i]]
        rooms[i0] = "whole" if at_gate[i0] and not rest else "front"
        for i, u in zip(rest, ["claim", "security", "food", "front", "claim", "lounge"] * 4):
            rooms[i] = u
        two = wings[i0]["f"] > 1
        if rooms[i0] == "front" and not rest:
            rooms[i0] = "land"                      # tickets and suitcases in the same hall
        for i, w in enumerate(wings):
            u = rooms.get(i, "gates" if at_gate[i] else "ap_offices")
            if at_gate[i] and i != i0:
                w["u"] = ["gates"] if w["f"] == 1 else ["ramp", "gates"]
            elif two and i in rooms:
                w["u"] = [u, {"front": "security", "land": "security", "claim": "food", "security": "food", "food": "lounge", "whole": "food"}.get(u, "food")]
            else:
                w["u"] = [u]
            w["u"] = (w["u"] + ["ap_offices"] * 4)[:w["f"]]
        # Nobody gets to the planes without being looked at.
        if not two and "security" not in rooms.values() and rooms[i0] in ("front", "land"):
            rooms[i0] = "land"
            wings[i0]["u"][0] = "whole" if len(rest) == 0 else "land"


# ------------------------------------------------------------------ hangars

def front(ctx, i):
    """The wall of a wing for its big doors: (wall number, a, b, length, outward), the best first."""
    near, polys = ctx["near"], ctx["pieces"]
    out = []
    for q, (a, b, n, o) in enumerate(hp.walls_of(ctx["rings"][i])):
        if n < 5.4 or not any(w[0] == i and np.allclose(w[1], a) for w in ctx["free"]):
            continue
        e = (b - a) / n
        lane = shapely.Polygon([a + o * 0.6 + e, b + o * 0.6 - e, b + o * 16 - e, a + o * 16 + e])
        block = sum(ctx["others"].geometries[int(k)].intersection(lane).area for k in ctx["others"].query(lane, "intersects")) + sum(polys[j].intersection(lane).area for j in range(len(polys)) if j != i)
        paved = near["pave"].intersection(lane).area / max(lane.area, 1)
        gap = near["pave"].distance(shapely.Point((a + b) / 2 + o * 8))
        out.append((min(n, 60) * 0.5 + 34 * paved - min(gap, 90) * 0.35 - 50 * min(block / lane.area, 1.0), q, a, b, n, o, paved))
    return sorted(out, key=lambda x: -x[0])


def hangar(ctx, site, kind):
    wings, polys, s, luck = ctx["wings"], ctx["pieces"], ctx["s"], ctx["luck"]
    n = len(wings)
    fronts = {}
    for i in range(n):
        high = ctx["tops"][i]
        if high >= 3.4 and polys[i].area > 75:
            f = front(ctx, i)
            if f and f[0][0] > (-6 if s["cls"] == "hangar" or s["name"] else 6):
                fronts[i] = f
    if not fronts:
        return "o" if ctx["area"] < 1500 and s["d"] < 60 else ""
    lead = max(fronts, key=lambda i: polys[i].area + 12 * fronts[i][0][0])
    mids = {}
    for i, f in fronts.items():
        m = (f[0][2] + f[0][3]) / 2
        mids[i] = max([ctx["map"].at(*(m + f[0][5] * d)) or 0.0 for d in (0.5, 3.0)]) + 0.10
    for i, w in enumerate(wings):
        g = [j for j in fronts if ctx["group"][j] == ctx["group"][i]]
        z = mids[max(g, key=lambda j: polys[j].area)] if g else float(np.percentile(ctx["ground"][i], 85)) + 0.12
        w["z"] = round(z, 2)
        high = max(ctx["tops"][i] + float(np.median(ctx["ground"][i])) - z, 3.4)
        if i not in fronts or kind == "m" and i != lead and polys[i].area < 500:
            floors_of(w, high, OFFICE, 3)
            w["u"] = ["pilots" if polys[i].area > 60 else "ap_store"] + ["ap_offices"] * (w["f"] - 1)
            continue
        a, b, full, _ = ht.frame(polys[i])
        pitched = full > 0.93 and b < 34 and high < 11 and (kind == "n" or b < 27 or luck < 0.5)
        rise = min(max(b * 0.21, 1.0), 3.4) if pitched else 0.0
        eave = round(max(high - rise * 0.5, 3.3 if kind == "n" else 3.7), 2) if pitched else high
        w["f"], w["h"], w["s"] = 1, round(eave + 0.1 if pitched else max(high, 3.8), 1), round(max(eave - (0.25 if pitched else 0.5), 3.1), 2)
        if pitched:
            w["g"], w["eave"] = 1, eave
        w["u"] = [{"h": "hangar", "n": "row", "x": "freight", "m": "museum"}[kind]]
        w["e"] = []
        (row if kind == "n" else doors)(ctx, site, i, fronts[i], w, kind)
        if not w["e"]:
            return ""
    f = wings[lead]["e"][0]
    walls_ = hp.walls_of(ctx["rings"][lead])
    a, b, L, o = walls_[f[0]]
    site["bays"] = ((a + b) / 2, o)
    if len(wings[lead]["e"]) > 1:
        a, b, L, o = walls_[wings[lead]["e"][1][0]]
        site["back"] = ((a + b) / 2, o)
    # People come in at the side.
    big = {(i, e[0]) for i in fronts for e in wings[i].get("e", [])}
    at = lambda w: next(q for q, (a, *_) in enumerate(hp.walls_of(ctx["rings"][w[0]])) if np.allclose(a, w[1]))  # noqa: E731
    sides = [w for w in ctx["free"] if (w[0], at(w)) not in big and w[3] > 2.4]
    if kind != "n":
        main = best_wall(ctx, sides, to_road(ctx), lambda w: (0 if w[0] not in fronts else 25 if kind == "m" and len(fronts) < n else 5) + (30 if ctx["group"][w[0]] != ctx["group"][lead] else 0))
        if main:
            site["main"] = ((main[1] + main[2]) / 2, main[4])
    return kind


def doors(ctx, site, i, f, w, kind):
    """One wide opening in the front of a hangar, closed by one or more doors that roll up, and the planes behind it."""
    _, q, a, b, L, o, _ = f[0]
    e = (b - a) / L
    high = round(min(w["s"] - 0.45, 4.2 if L < 15 else 5.6 if L < 28 else 8.4 if L < 42 else 12.6), 2)
    if kind == "x":
        n = max(1, min(8, int((L - 2) / 5.2)))
        wide = 3.6
        high = min(high, 4.0)
        s_ = [round((L - 1.0) * (k + 0.5) / n + 0.5 - wide / 2, 2) for k in range(n)]
        w["e"].append([q, n, wide, round(high, 2), s_])
        return
    total = min(L - (1.5 if L < 20 else 3.0), high * 5.2, 62.0)
    if kind == "m":
        total = min(total, 22.0)
    n = max(1, math.ceil(total / 15.5))
    wide = round((total - 0.3 * (n - 1)) / n, 2)
    from_ = (L - total) / 2
    w["e"].append([q, n, wide, high, [round(from_ + k * (wide + 0.3), 2) for k in range(n)]])
    if kind == "m":
        show(ctx, site, i, a, b, L, e, o, w)
    else:
        park(ctx, site, i, a + e * from_, total, e, o, high, w, 0.8)


def depth(p, a, e, o, x0, x1):
    """How far a room goes back from its front between two places along it."""
    out = 1e9
    for x in np.linspace(x0 + 0.3, x1 - 0.3, 5):
        line = shapely.LineString([a + e * x - o * 0.1, a + e * x - o * 200])
        cut = line.intersection(p.exterior)
        ds = [(a + e * x - np.array(c.coords[0])) @ o for c in shapely.get_parts(cut) if c.geom_type == "Point"]
        ds = [d for d in ds if d > 0.5]
        out = min(out, min(ds) if ds else 0.0)
    return out


def park(ctx, site, i, a, total, e, o, high, w, share):
    """Planes side by side behind an opening that starts at a, the largest that fit first."""
    p, s = ctx["pieces"][i], ctx["s"]
    key = (s["a"], *map(round, a))
    big = total > 26
    names = (["narrow", "ejet", "crj"] if s["code"] == "DTW" and high > 9.4 and sc.luck(*key, "big") < 0.8 else ["crj"] if s["code"] == "SAW" and high > 7 else []) + (LARGE if big or high > 5.4 else MIDDLE if total > 15.5 else SMALL)
    first = 0 if names[0] in ("narrow", "ejet", "crj") else int(sc.luck(*key, "first") * 7)
    names = names[first % len(names):] + names[:first % len(names)] + (MIDDLE if big else []) + SMALL
    x, row, had = 0.0, 0, 0
    while x < total - 8.5 and had < 6:
        for name in names:
            span, long = af.PLANES[af.KIND[name]][1:]
            if name == "heli":
                span = 4.0
            if x + span + 0.7 > total + 0.6 or TALL[af.KIND[name]] > high - 0.12:
                continue
            deep = depth(p, a, e, o, x, min(x + span + 0.7, total))
            if deep < long + 1.4:
                continue
            y = 0.8
            while y + long + 0.6 < deep and had < 6:
                if sc.luck(*key, round(x), round(y)) < share:
                    c = a + e * (x + (span + 0.7) / 2) - o * (y + long / 2)
                    site["in"].append((af.KIND[name], c, round(math.degrees(math.atan2(o[1], o[0])) + (sc.luck(*key, x, y) - 0.5) * 5, 1), int(sc.luck(*key, x, y, "look") * 1000), w["z"]))
                had += 1
                y += long + 1.6
            x += span + 1.0
            names = names[1:] + names[:1]
            break
        else:
            break


def show(ctx, site, i, a, b, L, e, o, w):
    """A museum's planes, turned a little, in rows with room to walk round them."""
    p = ctx["pieces"][i].buffer(-1.6)
    key = ctx["s"]["a"] + "museum"
    deep = depth(ctx["pieces"][i], a, e, o, 1.0, L - 1.0)
    names = ["bomber", "warbird", "trainer", "warbird", "cub", "heli", "warbird", "glider", "twin", "ultralight", "warbird", "jet", "lowwing"]
    used = []
    # One after the other, each where there is room for it first: the big ones get theirs before small ones fill the hall.
    spots = [(x, y) for y in np.arange(2.0, deep - 6, 1.5) for x in np.arange(3.0, L - 3, 1.5)]
    for k, name in enumerate(names + names[1:]):
        span, long = af.PLANES[af.KIND[name]][1:]
        if name == "heli":
            span = 4.0
        if TALL[af.KIND[name]] > w["s"] - 0.3 or len(used) >= 10:
            continue
        for x, y in spots:
            c = a + e * x - o * (y + long / 2)
            r = af.rect(c, o, long + 2.4, span + 2.4)
            if p.contains(af.rect(c, o, long, span)) and not any(r.intersects(q) for q in used):
                used.append(r)
                site["in"].append((af.KIND[name], c, round(math.degrees(math.atan2(o[1], o[0])) + (sc.luck(key, k) - 0.5) * 14, 1), int(sc.luck(key, k, "look") * 1000), w["z"]))
                break


def row(ctx, site, i, f, w, _):
    """Small hangars side by side, each as deep as the building, with its door to one side or the other."""
    p, s = ctx["pieces"][i], ctx["s"]
    long_ = [x for x in f if x[4] > 0.6 * f[0][4] and x[4] > 10]
    _, q, a, b, L, o, paved = max(long_, key=lambda x: x[0]) if long_ else f[0]
    back = next((x for x in long_ if x[5] @ o < -0.97 and x[0] > 6 and abs(x[4] - L) < 2.5), None)
    n = max(1, round(L / UNIT))
    bw = L / n
    high = round(min(w["s"] - 0.35, 3.75), 2)
    wide = round(min(bw - 1.0, 11.8), 2)
    e = (b - a) / L
    side = [0] * n if back is None else [(k + int(ctx["luck"] * 2)) % 2 for k in range(n)]
    w["nu"] = n
    for which, wall in ((0, (q, a, b, L, o)), (1, back[1:6] if back else None)):
        mine = [k for k in range(n) if side[k] == which]
        if wall is None or not mine:
            continue
        q_, a_, b_, L_, o_ = wall
        spots = []
        for k in mine:
            c = a + e * (k + 0.5) * bw                              # the middle of the unit, on the first wall
            spots.append(round(float((c - a_) @ ((b_ - a_) / L_)) - wide / 2, 2))
        spots = sorted(min(max(x, 0.35), L_ - wide - 0.35) for x in spots)
        w["e"].append([q_, len(spots), wide, high, [round(x, 2) for x in spots]])
        for x in spots:
            e_ = (b_ - a_) / L_
            park(ctx, site, i, a_ + e_ * x, wide, e_, o_, high, w, 0.62)


# ------------------------------------------------------------------ everything else

def office(ctx, site, kind):
    wings, polys = ctx["wings"], ctx["pieces"]
    main = best_wall(ctx, ctx["free"], to_road(ctx), lambda w: -min(polys[w[0]].area, 900) * 0.01)
    if main is None:
        main = max(ctx["free"], key=lambda w: w[3])
    m, o = (main[1] + main[2]) / 2, main[4]
    site["main"] = (m, o)
    base = max([ctx["map"].at(*(m + o * d)) or 0.0 for d in (0.5, 2.0)]) + 0.14
    big = max(range(len(wings)), key=lambda i: polys[i].area)
    for i, w in enumerate(wings):
        w["z"] = round(base if ctx["group"][i] == ctx["group"][main[0]] else float(np.percentile(ctx["ground"][i], 85)) + 0.13, 2)
        floors_of(w, max(ctx["tops"][i] + float(np.median(ctx["ground"][i])) - w["z"], 3.2), OFFICE, 4)
        a, b, full, _ = ht.frame(polys[i])
        if full > 0.92 and b < 17 and w["f"] < 3 and len(wings) < 3 and ctx["luck"] < 0.7:
            w["g"] = 1
            w["eave"] = round(max(w["h"] - min(max(b * 0.21, 1.0), 3.4) * 0.5, w["f"] * w["s"] + 0.25), 2)
            w["h"] = round(w["eave"] + 0.1, 2)
        first = "ap_front" if kind == "g" and i == main[0] else "pilots" if kind == "g" and i == big else "ap_offices" if i != main[0] else "ap_front"
        if kind == "g" and first == "ap_front" and polys[i].area > 260:
            first += ",pilots"
        w["u"] = [first] + ["ap_offices" if k else "school" if ctx["luck"] < 0.6 else "ap_offices" for k in range(w["f"] - 1)]
    if kind == "g":
        side = best_wall(ctx, [w for w in ctx["free"] if w[4] @ o < 0.5], lambda p, t: ctx["near"]["pave"].distance(shapely.Point(p + t * 5)) - 6 * (t @ -o))
        if side is not None and ctx["group"][side[0]] == ctx["group"][main[0]]:
            site["apron"] = ((side[1] + side[2]) / 2, side[4])


# Companies have the names that their planes have in the game (tools/airport_prints.py). Airports, museums and flying schools keep their own.
PARODY = [(r"\bdelta\b", "Dulltah"), (r"\bfedex\b( ship center)?", "FedUp"), (r"\bups\b", "UpSet"), (r"\bskywest\b", "SkyWorst"), (r"\benvoy\b", "Annoy")]


def parody(name):
    for what, better in PARODY:
        name = re.sub(what, better, name, flags=re.I)
    return name


def walls(kind, w, area, luck, s):
    """What the walls are made of: a guess from the kind of building, its size and its roof."""
    t = luck * 7.3 % 1
    if kind == "t":
        return "glass" if area > 2500 or s["code"] in ("DTW", "GRR") else ["panel", "stone", "brick", "wood"][int(t * 3.99)]
    if kind == "n":
        return ["metalwhite", "metaltan", "metalwhite", "metalgray", "metalgreen", "metalblue"][int(t * 5.99)]
    if kind in ("h", "x", "m"):
        if s["code"] == "SAW" and area > 1500:
            return "block"
        return ["metalwhite", "metaltan", "metalblue", "metalgray", "metalwhite", "metalred", "block", "metalgreen", "brickhangar"][int(t * 8.99)]
    return ["brick", "panel", "metaltan", "stone", "wood", "metalwhite"][int(t * 5.99)]


# ------------------------------------------------------------------ all of them

def clusters(list_):
    """Buildings that touch belong together, but a terminal takes only what is built onto it."""
    g = [x[1] for x in list_]
    tree = shapely.STRtree(g)
    a, b = tree.query(g, "dwithin", 0.35)
    group = hp.groups(len(g), [(i, j) for i, j in zip(a.tolist(), b.tolist()) if i < j])
    out = defaultdict(list)
    for i, k in enumerate(group):
        out[k].append(list_[i])
    return list(out.values())


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--fields", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", help="codes of airports: shows what comes out, writes nothing")
    ap.add_argument("--preview", type=Path, help="with --only: a picture of it")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    found, _, _ = al.airports(a.cache)
    if a.only:
        found = [f for f in found if f["code"] in a.only.split(",")]
    world = af.World(a.cache, a.packs)
    used = taken(Path(__file__).resolve().parents[1] / "game/data")
    jobs, seen = [], set()
    rank = "tmxghcno"
    for f in found:
        gates = gates_of(a.fields, f)
        list_, pave = buildings(f, world, used, gates)
        list_ = [x for x in list_ if x[0] not in seen]
        seen |= {x[0] for x in list_}
        for c in clusters(list_) if list_ else []:
            whole = shapely.union_all([x[1] for x in c])
            kinds = sorted({x[5] for x in c}, key=lambda k: rank.find(k) if k in rank else 99)
            lead = max(c, key=lambda x: (x[5] == kinds[0], bool(re.search("terminal", x[2], re.I)), bool(x[2]), x[1].area))
            mid = whole.centroid
            r = world.rt.query(whole, "dwithin", 220.0)
            s = {"a": f["name"], "code": f["code"], "name": lead[2], "cls": lead[3], "kind": kinds[0], "d": min(x[4] for x in c), "xy": (mid.x, mid.y), "b": [(x[0], x[1], x[2]) for x in c],
                 "gates": [g for g in gates if whole.distance(shapely.Point(g["wall"])) < 8] if kinds[0] == "t" else []}
            roads = list(world.r[r]) or [whole.exterior]
            if f["code"] in TOWER_AT and whole.distance(shapely.Point(TOWER_AT[f["code"]])) < 8 and not any(j[0].get("tower_at") == TOWER_AT[f["code"]] for j in jobs):
                s["tower_at"] = TOWER_AT[f["code"]]
            jobs.append((s, {"polygons": list(world.houses(whole, 45.0)), "roads": roads, "road_tree": shapely.STRtree(roads), "pave": pave.intersection(whole.buffer(120))}, str(a.cache), str(a.packs)))
    mf.log(f"{len(jobs)} to plan", dict(Counter(j[0]["kind"] for j in jobs)))
    out, failed = [], 0
    towers = [lone_tower(a.cache, world, f) for f in found if f["code"] in TOWER_AT and not any(j[0].get("tower_at") == TOWER_AT[f["code"]] for j in jobs)]
    with ProcessPoolExecutor(a.jobs) as ex:
        for n, f in enumerate(ex.map(plan_near, jobs, chunksize=2)):
            if n % 200 == 199:
                mf.log(n + 1)
            if f and "failed" in f:
                failed += 1
                mf.log("FAILED", f["failed"])
            elif f:
                if f.get("site"):
                    out.append(f["site"])
                if f.get("tower"):
                    towers.append(f["tower"])
    by = defaultdict(list)
    for t in towers:
        by[t[7]].append(t)
    towers = [max(list_, key=lambda t: t[3]) for list_ in by.values()]
    number(out)
    mf.log(f"{failed} failed")
    report(out, towers)
    if a.only:
        for f in out:
            print(json.dumps(f, ensure_ascii=False))
        print(towers)
        if a.preview:
            preview(out, towers, a.preview)
        return
    write(out, towers, a.out)


def plan_near(job):
    job[1]["road_tree"] = shapely.STRtree(job[1]["roads"])
    return plan(job)


def number(out):
    """Hangars have numbers, from one end of the airport to the other."""
    by = defaultdict(list)
    for f in out:
        if f["k"] in "hn" and not f["n"]:
            by[f["a"], f["c"]].append(f)
    for list_ in by.values():
        xy = np.array([[f["x"], f["y0"]] for f in list_], dtype=float)
        e = np.linalg.svd(xy - xy.mean(axis=0))[2][0] if len(xy) > 2 else np.array([1.0, 0.0])
        for k, q in enumerate(np.argsort(xy @ e)):
            list_[int(q)]["no"] = k + 1


def preview(out, towers, path):
    """Draws what came out: wings with their use, doors, gates and planes."""
    from PIL import Image, ImageDraw
    pts = np.array([[f["x"] + w["o"][q], f["y0"] + w["o"][q + 1]] for f in out for b in f["bld"] for w in b["w"] for q in range(0, len(w["o"]), 2)])
    lo, hi = pts.min(0) - 20, pts.max(0) + 20
    k = min(1900 / (hi - lo).max(), 6.0)
    im = Image.new("RGB", tuple(int(v) for v in (hi - lo) * k), "white")
    d = ImageDraw.Draw(im)
    at = lambda f, x, y: ((f["x"] + x - lo[0]) * k, (hi[1] - f["y0"] - y) * k)  # noqa: E731
    fill = {"t": (170, 200, 240), "g": (180, 230, 180), "h": (240, 220, 160), "n": (240, 200, 140), "x": (220, 180, 220), "m": (240, 170, 170), "o": (210, 210, 210)}
    for f in out:
        for b in f["bld"]:
            for w in b["w"]:
                ring = [at(f, w["o"][q], w["o"][q + 1]) for q in range(0, len(w["o"]), 2)]
                d.polygon(ring, fill=fill[f["k"]], outline=(60, 60, 60))
                c = np.mean(ring, axis=0)
                for e in w.get("e", []):
                    p, q = (np.array(ring[(e[0] + u) % len(ring)]) for u in (0, 1))
                    u = (q - p) / max(np.hypot(*(q - p)), 1e-6)
                    for s in e[4]:
                        d.line([tuple(p + u * s * k), tuple(p + u * (s + e[2]) * k)], fill=(220, 40, 30), width=4)
                d.text(tuple(c - [20, 8]), f'{w["f"]}x{w["s"]:.1f} h{w["h"]:.0f} {"/".join(w["u"])[:26]}', fill=(0, 0, 0))
        for l in f["links"]:
            x, y = at(f, l[4], l[5])
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(0, 140, 0))
        for g in f["gates"]:
            d.line([at(f, g[2], g[3]), at(f, g[7], g[8])], fill=(0, 0, 255), width=2)
        for key, c in (("main", (255, 0, 255)), ("apron", (0, 160, 200))):
            if f[key]:
                x, y = at(f, *f[key][:2])
                d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=c)
        for p in f["in"]:
            x, y = at(f, p[1], p[2])
            d.ellipse([x - 4, y - 4, x + 4, y + 4], outline=(0, 0, 0), width=2)
    for t in towers:
        x, y = (t[0] - lo[0]) * k, (hi[1] - t[1]) * k
        d.rectangle([x - 6, y - 6, x + 6, y + 6], fill=(255, 0, 0))
        d.text((x + 8, y - 6), f"{t[3]:.0f} m", fill=(255, 0, 0))
    im.save(path)


def report(out, towers):
    w = [x for f in out for b in f["bld"] for x in b["w"]]
    mf.log(f"{len(out)} buildings {dict(Counter(f['k'] for f in out))} at {len({f['a'] for f in out})} airports, {len(w)} wings, floors {sorted(Counter(x['f'] for x in w).items())}, big doors {sum(e[1] for x in w for e in x.get('e', []))}, "
           f"planes inside {sum(len(f['in']) for f in out)}, gates {sum(len(f['gates']) for f in out)}, pitched {sum('g' in x for x in w)}, not scanned {sum(not f['_']['scan'] for f in out)}, without a door {sum(not f['main'] and f['k'] != 'n' for f in out)}")
    mf.log("units:", dict(Counter(u for x in w for f in x["u"] for u in f.split(","))))
    mf.log(f"{len(towers)} towers:", [(t[7], t[3], t[5]) for t in towers], "none at", sorted(TOWERED - {t[7] for t in towers}))


def write(out, towers, folder: Path):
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
    (folder / "towers.json").write_text("[\n" + ",\n".join(json.dumps(t, separators=(",", ":"), ensure_ascii=False) for t in sorted(towers)) + "\n]\n")
    mf.log(f"{len(out)} buildings in {len(regions)} files, {total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
