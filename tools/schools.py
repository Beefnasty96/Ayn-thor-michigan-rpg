#!/usr/bin/env python3
"""Describes every real school in Michigan, elementary through high school, so that the game can build it like the real one.

  python3 -I tools/schools.py --cache cache --packs "<app data>/Michigan 1-1/map4/packs" --out game/data/schools

Which schools there are, their names, grades and teams comes from school_list.py. The rest is measured here, as
hospitals.py does it: which buildings are the school's (Overture / OpenStreetMap), what wings those are made of
and how high they really are (USGS laser scans: a gym is the high, wide piece), where the front door is, which
playing fields belong to it, and what is on which floor. The rooms inside are made up from the school's grades
and size.

The result ships with the game, a file "{ri}_{rj}.json" for each region of 32 x 32 tiles that has schools, and is
used on top of the map packs, which don't change (game/scripts/hospital.gd reads it, schools.gd says what is
different from a hospital):
  {"sites": [{
     "n": name, "o": district or "", "k": kind (e elementary, m middle, h high school, c all grades, t career center,
     s special education, a alternative), "g": [lowest, highest grade] (-1 pre-kindergarten, 0 kindergarten),
     "c": students or 0, "y": year it opened or 0, "pr": 1 private, "sh": 1 closed for good,
     "t": team name or "", "tc": [color, color] or 0, "also": [other schools in it],
     "l": how it is built (LOOKS in schools.gd), "x", "y0": where the numbers below count from (EPSG:3078),
     "main": [x, y, direction it faces in degrees] or 0, "gym": the same for the gym's own doors,
     "sign": [x, y, degrees] by the road or 0,
     "bld": [{"at", "tile", "n", "main", "new"?, "w": [{"o", "z", "h", "f", "d", "u", "s", "p"}, ...]}, ...] as in hospitals.py;
        "u" is what is on each floor: "lowest:highest grade,room,room,..." or the one big room of a hall
        (gym, aud, cafe, pool), "s" from floor to floor in this wing,
     "links": as in hospitals.py,
     "f": [[kind, x, y, degrees, length, width, 1 if it has lights], ...] playing fields and playgrounds}]}
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import re
import sys
import traceback
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow as pa
import pyarrow.compute as pc
import shapely

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hospitals as hp  # noqa: E402
import mcfatface as mf  # noqa: E402
import school_list as sl  # noqa: E402
import wings as wg  # noqa: E402
from build_tiles import TO_LL, to_meters  # noqa: E402
from lidar import Scans  # noqa: E402

TILE, REGION = 1000, 32
STOREY = 3.9                 # floor to floor in the wings with classrooms, as in game/scripts/schools.gd
NOT_ONE = {"house", "detached", "semidetached_house", "residential", "terrace", "apartments", "dormitory", "roof", "carport", "garage", "garages", "shed", "hotel", "bridge", "greenhouse",
           "stadium", "grandstand", "fire_station", "supermarket", "barn", "service", "static_caravan", "hospital", "parking", "bungalow", "cabin", "farm_auxiliary", "hangar", "silo", "storage_tank", "transportation", "train_station", "pavilion"}
GUEST = {"church", "chapel", "religious", "retail", "commercial", "office", "industrial", "warehouse", "public", "civic", "government", "library", "university", "college", "mosque", "synagogue", "cathedral", "monastery"}    # only with a school in it
NOT_NAMED = re.compile(r"administ|\boffice|transport|\bbus |maintenance|garage|storage|warehouse|museum|library|church|ice arena|arena\b|stadium|press ?box|conces|dugout|pool house|head ?start|residence|rectory|convent|parish|dorm|hall of|boiler|"
                       r"power|ticket|field ?house|barn|greenhouse|community center|senior|ymca|clinic|hospital", re.I)
GYM = re.compile(r"\bgym|field ?house|athletic|recreation", re.I)
AUDITORIUM = re.compile(r"auditorium|theat|performing|fine arts", re.I)
_scans = None


def luck(*what):
    """0 to 1, the same every time."""
    return int.from_bytes(hashlib.md5("|".join(map(str, what)).encode()).digest()[:4], "big") / 2 ** 32


# ------------------------------------------------------------------ which buildings are whose

def read_layers(cache: Path, xy):
    lonlat = np.c_[TO_LL.transform(*xy.T)]
    mf.NEAR_LAT = 0.0055
    get = lambda name, make: mf.cached(cache, name, make, "schools")  # noqa: E731
    b = get("buildings", lambda: mf.near("buildings", "building", ["id", "geometry", "names", "class", "height", "num_floors"], lonlat))
    r = get("roads", lambda: mf.near("transportation", "segment", ["geometry", "names", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat))
    return b, r


def taken(root: Path):
    """Buildings that other real places of the game stand in: hospitals, and police stations, jails and youth homes where there
    is data of them (some have a school inside)."""
    out = []
    d = json.loads((root / "hospitals.json").read_text())
    for h in d["hospitals"]:
        for b in h["bld"]:
            out.append((h["x"] + b["at"][0], h["y0"] + b["at"][1]))
    for path in sorted((root / "justice").glob("*.json")):
        for s in json.loads(path.read_text())["sites"]:
            for b in s["bld"]:
                out.append((s["x"] + b["at"][0], s["y0"] + b["at"][1]))
    return shapely.points(np.array(out))


def assign(schools, grounds, b, root):
    """[{"schools": [...], "b": [building numbers], "ground": shape or None}, ...] and why others have no building."""
    cls = np.array([c or "" for c in b["class"].to_pylist()], dtype=object)
    raw = shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False))
    spots = np.array([s["xy"] for s in schools])
    plots = [(q, g["g"]) for q, g in enumerate(grounds) if g["class"] in ("school", "schoolyard", "kindergarten", "education") and g["g"].geom_type != "Point" and g["g"].area > 400]
    # Only what comes near: most of 1.7 million buildings are houses.
    ok = ~np.isin(cls, list(NOT_ONE - {"residential", "house"}))
    raw, idx = raw[ok], np.flatnonzero(ok)
    c = shapely.centroid(raw)
    m = np.c_[mf.TO_M.transform(shapely.get_x(c), shapely.get_y(c))]
    near = np.zeros(len(m), bool)
    tree = sl.cKDTree(m)
    for k in tree.query_ball_point(spots, 75.0):
        near[k] = True
    middle = shapely.points(m)
    st = shapely.STRtree(middle)
    a, k = st.query(np.array([shapely.buffer(g, 4) for _, g in plots], dtype=object), "contains")
    near[k] = True
    raw, idx = raw[near], idx[near]
    big = shapely.area(raw) * 111000 ** 2 * 0.73 > 55
    raw, idx = raw[big], idx[big]
    g = np.array([shapely.make_valid(x) for x in to_meters_all(raw)], dtype=object)
    area = shapely.area(g)
    cls = cls[idx]
    name = [((n or {}).get("primary") or "").strip() for n in b["names"].take(pa.array(idx)).to_pylist()]
    mf.log(f"{len(g)} buildings near {len(schools)} schools")
    tree = shapely.STRtree(g)
    closed = {int(i) for i in tree.query(taken(root), "within")[1]}

    # Buildings that touch are one.
    group = np.arange(len(g))

    def find(i):
        while group[i] != i:
            group[i] = group[group[i]]
            i = group[i]
        return i

    home = ~np.isin(cls, ["house", "residential"]) | np.array([bool(n) for n in name])
    solid = np.flatnonzero((area > 55) & home)
    p, q = tree.query(g[solid], "dwithin", 0.35)
    for i, j in zip(solid[p], q):
        if i != j and home[j]:
            guest = (cls[i] in GUEST) != (cls[j] in GUEST)       # a school beside its church: apart
            if not guest:
                group[find(i)] = find(j)
    root_of = np.array([find(i) for i in range(len(g))])
    members = defaultdict(list)
    for i in np.flatnonzero(home):
        members[root_of[i]].append(int(i))

    # The grounds each school stands on.
    pt = shapely.STRtree([x for _, x in plots])
    keys = [sl.key(s["name"]) for s in schools]
    gkeys = [sl.key(grounds[q]["name"]) for q, _ in plots]
    ground_of, on = [], defaultdict(list)
    for s, k in zip(schools, keys):
        at = shapely.Point(s["xy"])
        hit = [int(i) for i in pt.query(at, "dwithin", 220.0) if plots[i][1].contains(at) or sl.alike(k, gkeys[i]) > 0.75 or plots[i][1].distance(at) < 12.0]
        best = min(hit, key=lambda i: (plots[i][1].distance(at) / 60.0 - sl.alike(k, gkeys[i]), plots[i][1].area), default=None)
        ground_of.append(best)
        if best is not None:
            on[best].append(len(ground_of) - 1)
    why = Counter()
    owner = defaultdict(list)                                   # group of buildings -> schools in it
    pts = [shapely.Point(s["xy"]) for s in schools]

    def worth(i):
        return area[i] > 180 and i not in closed and not (cls[i] in GUEST and area[i] < 260)

    alone = []
    for q, s in enumerate(schools):
        inside = [int(i) for i in tree.query(pts[q], "within") if home[i]]
        if any(i in closed for i in inside):
            why["in a hospital or police building"] += 1
            continue
        named = [int(i) for i in tree.query(pts[q], "dwithin", 260.0) if name[i] and worth(i) and sl.alike(keys[q], sl.key(name[i])) > 0.8 and not NOT_NAMED.search(name[i])]
        if ground_of[q] is not None:
            on_it = [int(i) for i in tree.query(plots[ground_of[q]][1], "intersects") if worth(i) and home[i] and plots[ground_of[q]][1].buffer(3).contains(g[i].representative_point())]
        else:
            on_it = []
        close = [int(i) for i in tree.query(pts[q], "dwithin", 60.0) if worth(i) and home[i]]
        pick = None
        if named:
            pick = max(named, key=lambda i: area[i])
        elif inside and worth(inside[0]):
            pick = inside[0]
            # A small one beside a big school building: the point was put down roughly.
            if area[pick] < 400 and s["n"] > 90:
                pick = max([i for i in on_it + close if cls[i] not in GUEST] or [pick], key=lambda i: area[i])
        elif on_it:
            total = {r: sum(area[i] for i in members[r]) for r in {root_of[i] for i in on_it}}
            pick = max(on_it, key=lambda i: math.sqrt(total[root_of[i]]) - g[i].distance(pts[q]) * 0.7)
        elif close:
            pick = max(close, key=lambda i: math.sqrt(area[i]) * (0.6 if cls[i] in GUEST else 1.0) + (20 if cls[i] == "school" else 0) - g[i].distance(pts[q]) * 0.8)
        if pick is None:
            why["no building there"] += 1
            alone.append(q)
            continue
        if area[pick] > 60000 or cls[pick] in ("church", "cathedral", "mosque", "synagogue", "chapel") and s["n"] < 60:
            why["in a church, or in a huge building of others"] += 1
            continue
        owner[root_of[pick]].append(q)
    # Whatever else stands on its grounds.
    sites = []
    mine = set(owner)
    extra = defaultdict(list)
    for ground, who in on.items():
        here = {root_of[i] for i in tree.query(plots[ground][1], "intersects") if home[i] and plots[ground][1].buffer(3).contains(g[i].representative_point())}
        own = [r for r in here if r in mine]
        if not own:
            continue
        for r in here - mine:
            i = max(members[r], key=lambda i: area[i])
            total = sum(area[j] for j in members[r])
            if total < 320 or cls[i] in GUEST or any(j in closed for j in members[r]) or NOT_NAMED.search(name[i]) and not GYM.search(name[i]) and not AUDITORIUM.search(name[i]):
                continue
            whole = shapely.union_all([g[j] for j in members[r]])
            to = min(own, key=lambda o: min(whole.distance(g[j]) for j in members[o]))
            d = min(whole.distance(g[j]) for j in members[to])
            if d > 140 or total < 700 and cls[i] != "school" and not name[i]:
                continue
            extra[to].append(r)
    for r, who in owner.items():
        who.sort(key=lambda q: (schools[q]["g"][1] >= 9 and schools[q]["kind"] == "", schools[q]["n"]), reverse=True)
        first = who[0]
        ground = plots[ground_of[first]][1] if ground_of[first] is not None else None
        sites.append({"schools": [schools[q] for q in who], "ground": ground, "b": [[(idx[i], name[i], cls[i], g[i], None) for i in members[r2]] for r2 in [r, *extra[r]]]})
    mf.log(f"{len(sites)} sites, {sum(len(s['b']) for s in sites)} buildings; schools without: {dict(why)}")
    return sites, [schools[q] for q in alone]


def to_meters_all(raw):
    return shapely.transform(raw, lambda c: np.c_[mf.TO_M.transform(c[:, 0], c[:, 1])])


# ------------------------------------------------------------------ playing fields

FIELD = {"baseball": "ball", "softball": "ball", "baseball;softball": "ball", "american_football": "foot", "american_football;soccer": "foot", "soccer": "soc", "tennis": "ten", "pickleball": "ten", "basketball": "bas", "beachvolleyball": "vol",
         "volleyball": "vol", "running": "track", "athletics": "track", "lacrosse": "soc", "field_hockey": "soc", "four_square": "four", "gaga": "gaga"}


def fields(sports, tree, ground, whole, other_grounds):
    """What there is to play on around a school."""
    out = []
    reach = ground.buffer(12) if ground is not None else whole.buffer(110)
    for q in tree.query(reach.union(whole.buffer(60)), "intersects"):
        s = sports[q]
        g = s["g"]
        kind = "play" if s["class"] == "playground" else "stand" if s["class"] == "stadium" else FIELD.get(s["tags"].get("sport"), "track" if s["class"] == "track" else "")
        if not kind or kind == "stand":
            continue
        c = g.centroid if g.geom_type != "LineString" else shapely.Polygon(g).centroid if len(g.coords) > 3 else g.centroid
        if other_grounds is not None and not (ground is not None and ground.buffer(12).contains(c)) and any(o.contains(c) for o in other_grounds):
            continue
        if kind == "track" and g.geom_type == "LineString" and (not g.is_ring or g.length < 150):
            continue
        r = shapely.minimum_rotated_rectangle(g)
        if r.geom_type != "Polygon":
            continue
        p = np.array(r.exterior.coords)[:3]
        a, b = p[1] - p[0], p[2] - p[1]
        if np.hypot(*a) < np.hypot(*b):
            a, b = b, a
        size = (float(np.hypot(*a)), float(np.hypot(*b)))
        lo, hi = {"ball": (14, 170), "foot": (60, 135), "soc": (22, 135), "ten": (9, 140), "bas": (6, 70), "vol": (8, 60), "track": (55, 230), "play": (4, 120), "four": (3, 40), "gaga": (3, 14)}[kind]
        if not lo <= size[0] <= hi:
            continue
        if kind == "ball":
            # Home plate is in the corner that the grass opens from: where the outline is sharpest.
            h = np.array(shapely.convex_hull(g).exterior.coords)[:-1]
            far = [np.hypot(*(h - v).T) for v in h]
            corner = min(range(len(h)), key=lambda k: abs(_turn(h, k) - 90) + 0.25 * np.std(far[k][far[k] > size[0] * 0.6]))
            v = np.array([c.x, c.y]) - h[corner]
            n = np.hypot(*v)
            out.append([kind, float(h[corner][0]), float(h[corner][1]), math.degrees(math.atan2(v[1], v[0])), float(max(far[corner])), n * 1.4, int(s["tags"].get("lit") == "yes")])
            continue
        r = r.centroid
        out.append([kind, r.x, r.y, math.degrees(math.atan2(a[1], a[0])), *size, int(s["tags"].get("lit") == "yes")])
    return out


def _turn(h, k):
    a, b = h[k - 1] - h[k], h[(k + 1) % len(h)] - h[k]
    return math.degrees(math.acos(np.clip(a @ b / max(np.hypot(*a) * np.hypot(*b), 1e-9), -1, 1)))


# ------------------------------------------------------------------ one school

def raster(cache: Path, name, area):
    """The scan around a school, kept in the cache."""
    global _scans
    b = "_".join(str(round(v / 4)) for v in area.bounds)
    path = cache / "scans" / f"{name}_{hashlib.md5(b.encode()).hexdigest()[:6]}.npz"
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        _scans = _scans or Scans()
        s = _scans.raster(area, 1.15)
        if s:                              # to the half meter: a sixth of the size
            s["top"], s["ground"] = (np.where(np.isfinite(s[k]), np.round(s[k] * 4) / 4, np.nan).astype("f4") for k in ("top", "ground"))
        np.savez_compressed(path, **(s or {"none": 1}))
    s = np.load(path)
    return None if "none" in s else {"x0": int(s["x0"]), "y0": int(s["y0"]), "top": s["top"], "ground": s["ground"]}


def floors(h):
    return max(1, math.floor((h + 0.75) / STOREY))


def level_of(s):
    """What kind of school, from its grades."""
    if s["kind"] in ("s", "t", "a"):
        return s["kind"]
    lo, hi = s["g"]
    return "h" if lo >= 8 or lo == 7 and hi >= 12 else "c" if hi >= 10 else "m" if lo >= 5 else "e"


def breadth(p):
    """(length, width, how full its rectangle is)."""
    r = np.array(shapely.minimum_rotated_rectangle(p).exterior.coords)[:3]
    a, b = np.hypot(*(r[1] - r[0])), np.hypot(*(r[2] - r[1]))
    return max(a, b), min(a, b), p.area / max(a * b, 1.0)


def halls(kind, n, polys, tops, names, main_group):
    """{wing: "gym", "aud", "cafe" or "pool"}: the high, wide pieces."""
    size = np.array([p.area for p in polys])
    order = np.argsort(tops)
    usual = float(np.array(tops)[order][np.searchsorted(np.cumsum(size[order]), size.sum() * 0.4)])
    out, points = {}, []
    for i, p in enumerate(polys):
        h = tops[i]
        if GYM.search(names[i]) and h > 4.4 and p.area < 4200 and p.area > 250:
            out[i] = "gym"
            continue
        if AUDITORIUM.search(names[i]) and h > 5.0 and 300 < p.area < 3500 and sum(1 for m in names if m == names[i]) == 1:
            out[i] = "aud"
            continue
        long, wide, full = breadth(p)
        if not (4.9 <= h <= 17.0 and p.area >= 250 and p.area <= 3600 and wide >= 13.0 and full > 0.7):
            continue
        s = min(max(h - usual, -3.0), 4.5) * 0.55 + (1.0 if long < wide * 1.75 else -0.6 if long > wide * 2.3 else 0.2) + (0.5 if wide >= 20 else -0.3 if wide < 16 else 0.0) \
            + (0.4 if 450 < p.area < 1900 else -0.2) + (0.5 if full > 0.9 else 0.0)
        # As high as two floors with nothing to tell it from classrooms.
        if h - usual < 0.8 and h > 7.0 and h < 8.6:
            s -= 0.5
        points.append((s, i))
    points.sort(reverse=True)
    want = {"h": 4 if n > 900 else 3 if n > 350 else 2, "c": 2, "m": 3 if n > 550 else 2, "e": 2, "t": 1, "s": 1, "a": 1}[kind]
    room = size.sum()
    for s, i in points:
        if len(out) >= want or s < (0.9 if out else 0.35):
            break
        if size[i] > room * (0.62 if room < 1500 else 0.5) or len(polys) == 1:
            continue
        out[i] = "?"
    open_ = [i for i in out if out[i] == "?"]
    has = set(out.values())
    if open_ and "gym" not in has:
        g = max(open_, key=lambda i: (min(size[i], 2600.0) * (1.0 if breadth(polys[i])[1] > 17 else 0.5)) * min(tops[i], 11.0))
        out[g] = "gym"
        open_.remove(g)
    open_.sort(key=lambda i: -tops[i])
    for i in open_:
        if kind in ("h", "c", "m") and "aud" not in has and tops[i] >= 7.4 and size[i] > 380 and (kind != "m" or n > 400):
            out[i] = "aud"
        elif "cafe" not in has and tops[i] < 9.0:
            out[i] = "cafe"
        elif kind == "h" and "pool" not in has and n > 1000 and size[i] > 480:
            out[i] = "pool"
        elif kind in ("h", "m", "c") and list(out.values()).count("gym") < 2:
            out[i] = "gym"
        else:
            del out[i]
            continue
        has.add(out[i])
    return out


def more_halls(kind, n, polys, tops, use):
    """What stands out above a school is no block of classrooms on five floors but the tower over a stage ("stage"), another gym
    or an auditorium. Adds them to use."""
    rest = [i for i in range(len(polys)) if i not in use]
    if not rest:
        return
    size = np.array([p.area for p in polys])
    order = sorted(rest, key=lambda i: tops[i])
    usual = tops[order[int(np.searchsorted(np.cumsum(size[order]), size[order].sum() * 0.5))]]
    if usual > 10.8:
        return
    for i in sorted(rest, key=lambda i: -tops[i]):
        h, p = tops[i], polys[i]
        if floors(h) < 2 or h < usual + 2.5:
            continue
        long, wide, full = breadth(p)
        has = Counter(use.values())
        beside = {use[j] for j in use if polys[j].distance(p) < 0.4}
        square = long < wide * 1.65 and full > 0.68
        if "aud" in beside and size[i] < 900 and h > max(tops[j] for j in use if use[j] == "aud") - 1.0:
            use[i] = "stage"
        elif h < 10.9 and not (square and wide >= 15.0 and 380 < size[i] < 2300) or h < 14.9 and usual > 7.4 and not square and size[i] > 700:
            continue                           # two floors on a school of one, three on one of two
        elif size[i] > 3000:
            continue
        elif size[i] < 330 or wide < 13.0 or h > 17.0:
            use[i] = "stage"
        elif kind in ("h", "c") and not has["aud"] and size[i] > 450 and h > 8.4:
            use[i] = "aud"
        elif kind == "h" and n > 1000 and not has["pool"] and size[i] > 480 and h < 11.0:
            use[i] = "pool"
        elif kind in ("e", "a", "s") and not has["cafe"] and h < 10.0:
            use[i] = "cafe"
        elif has["gym"] < (4 if kind == "h" else 2):
            use[i] = "gym"
        elif h > 10.9:
            use[i] = "stage"


def at_necks(wings):
    """Wings that are two pieces with a strip between them narrower than a corridor become two. The strip goes to its neighbor."""
    out, strips = [], []
    for w in wings:
        parts = [q for q in wg.parts(w.buffer(-1.25, join_style="mitre").buffer(1.25, join_style="mitre").intersection(w)) if q.area > 40]
        if len(parts) < 2:
            out.append(w)
            continue
        out += parts
        strips += [q for q in wg.parts(w.difference(shapely.union_all(parts))) if q.area > 1.0]
    for q in strips:
        i = max(range(len(out)), key=lambda i: out[i].buffer(0.05).intersection(q.exterior).length)
        both = shapely.union_all([out[i].buffer(0.02, join_style="mitre"), q.buffer(0.02, join_style="mitre")]).buffer(-0.02, join_style="mitre")
        if both.geom_type == "Polygon" and not both.interiors:
            out[i] = both
    return out


def spot(road_names, street):
    """Words that tell a street from others."""
    t = [w for w in sl.tokens(street) if not w.isdigit()]
    return {w for w in t if len(w) > 2 or re.match(r"\d", w)}


def entrance(s, near, free, where, out_b, polys, group, use):
    """The front door: [point, degrees]. Where the wall is close to a road or drive, on the side of the street of its address."""
    size = Counter()
    for i, g in enumerate(group):
        size[g] += polys[i].area
    big = max(size, key=size.get)
    roads, tree = near["roads"], near["road_tree"]
    street = near["street"]
    gym_side = near["gym"]

    def score(w):
        i, a, b, n, o = w
        m = (a + b) / 2
        front = shapely.Point(m + o * 6)
        k = tree.query_nearest(front, max_distance=90)
        d = roads[k[0]].distance(front) if len(k) else 90
        v = d * 0.6 + (0 if n > 8 else 10) + (0 if group[i] == big else 80) + (22 if i in use else 0)
        if street is not None:
            v += min(street.distance(front), 260) * 0.22
        if any(polys[j].distance(shapely.Point(m + o * 9)) < 4 for j in near["index"].query(shapely.Point(m + o * 9), "dwithin", 4.0) if j != i):
            v += 25
        if gym_side is not None:
            v += 0.05 * np.hypot(*(m - gym_side))
        return v

    fits = [w for w in free if w[3] > 4.2 and out_b[where[w[0]][0]]["main"]] or [w for w in free if w[3] > 2.6]
    if not fits:
        return None
    i, a, b, n, o = min(fits, key=score)
    return [(a + b) / 2, round(math.degrees(math.atan2(o[1], o[0])), 1), i]


def plan(job):
    try:
        return _plan(job)
    except Exception:  # noqa: BLE001
        return {"failed": f"{job[0]['name']} in {job[0]['city']}: {traceback.format_exc(limit=-2)}"}      # the others go on, see main()


def _plan(job):
    s, near, cache, packs = job
    x0, y0 = map(round, s["xy"])
    kind = level_of(s)
    todo = []                                  # [building, its name, main?, polygon]
    for q, bunch in enumerate(near["b"]):
        for _, name, cls, g, _ in bunch:
            for p in wg.parts(shapely.make_valid(g.simplify(0.25))):
                if p.area > 60:
                    todo.append((q, name, q == 0, p))
    if not todo:
        return None
    area = shapely.union_all([t[3] for t in todo]).buffer(12)
    scan = raster(Path(cache), s["id"], area)
    heights = wg.Heights(scan, near["polygons"]) if scan else None
    out_b, rings, where, tops, plants, names, flats = [], [], [], [], [], [], []
    for q, name, main, p in todo:
        h0 = heights.of(p) if heights else None
        flat = h0 is None or h0 < 2.4              # not there yet when it was scanned
        ps = at_necks(wg.wings(p, None if flat else heights))
        k = len(out_b)
        c, ct = p.representative_point(), p.centroid
        out_b.append({"at": [round(c.x - x0, 1), round(c.y - y0, 1)], "tile": [int(ct.x // TILE), int(ct.y // TILE)], "n": name, "main": int(main), "w": []})
        for j, w in enumerate(ps):
            w = wg.snap(w, 0.01)
            w = wg.without_fins(max(wg.parts(w), key=lambda x: x.area))
            h = (4.6 if kind in ("e", "a", "s") or p.area > 4000 else 8.2) if flat else heights.of(w) or h0
            h = min(max(h, 3.6), 24.0)
            r = hp.corners(w)
            rings.append(r if shapely.Polygon(r).exterior.is_ccw else r[::-1])
            tops.append(h)
            plants.append(heights.plant(w, h) if not flat else None)
            names.append(name)
            flats.append(flat)
            out_b[k]["w"].append({})
            where.append((k, j))
    rings = [np.round(r, 2) for r in hp.node(rings)]
    polys = [shapely.Polygon(r) for r in rings]
    tree = shapely.STRtree(polys)
    free, meet = [], {}
    for i, r in enumerate(rings):
        for a, b, n, o in hp.walls_of(r):
            if n < 0.3:
                continue
            m = (a + b) / 2 + o * 0.3
            other = [int(j) for j in tree.query(shapely.Point(m), "within") if j != i]
            if other:
                j = other[0]
                if i < j and n > 2.6:
                    meet.setdefault((i, j), []).append((n, a, b, o))
            elif not any(shapely.Point((a + b) / 2 + o * 1.2).within(polys[j]) for j in tree.query(shapely.Point((a + b) / 2 + o * 1.2)) if j != i):
                free.append((i, a, b, n, o))
    group = hp.groups(len(rings), list(meet))
    use = halls(kind, s["n"] or 300, polys, tops, names, None)
    more_halls(kind, s["n"] or 300, polys, tops, use)
    for i, (k, j) in enumerate(where):
        w = out_b[k]["w"][j]
        w["d"] = hp.run_of(rings[i])
        w["h"], w["f"] = tops[i], 1 if i in use else floors(tops[i])
        w["s"] = STOREY
    links = []
    for (i, j), list_ in meet.items():
        n, a, b, o = max(list_, key=lambda t: t[0])
        links.append([*where[i], *where[j], *hp.place_link(rings, out_b, where, i, j, a, b, n, o)])
    near["roads"] = near["roads"] or [polys[0].exterior]
    near["road_tree"], near["index"] = shapely.STRtree(near["roads"]), tree
    near["gym"] = None
    main = entrance(s, near, free, where, out_b, polys, group, use)
    gym = None
    big = [i for i in use if use[i] == "gym"]
    if big and kind in ("h", "m", "c"):
        g = max(big, key=lambda i: polys[i].area)
        walls = [w for w in free if w[0] == g and w[3] > 5.0 and (main is None or np.hypot(*((w[1] + w[2]) / 2 - main[0])) > 18)]
        if walls:
            i, a, b, n, o = min(walls, key=lambda w: min(r.distance(shapely.Point((w[1] + w[2]) / 2 + w[4] * 5)) for r in near["roads"]) - min(w[3], 25))
            gym = [(a + b) / 2, round(math.degrees(math.atan2(o[1], o[0])), 1), i]
    map_ = hp.Ground(Path(packs))
    ground = [map_.under(r) for r in rings]
    links = levels(ground, out_b, where, links, main, gym, polys, map_, use, tops)
    rooms(s, kind, out_b, where, polys, main, use, links)
    rel = lambda p: [round(float(p[0]) - x0, 2), round(float(p[1]) - y0, 2)]  # noqa: E731
    for i, (k, j) in enumerate(where):
        w = out_b[k]["w"][j]
        w["o"] = [round(float(v) - (x0, y0)[c], 2) for xy in rings[i] for c, v in enumerate(xy)]
        w["p"] = [round(float(v) - (x0, y0)[c], 1) for xy in plants[i][0] for c, v in enumerate(xy)] + [round(plants[i][1], 1)] if plants[i] and i not in use else 0
    also = []
    for o in near["also"]:
        if o["name"] not in also and o["name"] != s["name"]:
            also.append(o["name"])
    out = {"n": s["name"], "o": s["district"] if not s["private"] else "", "k": kind, "g": s["g"], "c": s["n"], "y": s["since"] or near["since"], "pr": int(s["private"] and s["id"][0] != "M"), "sh": int(bool(s.get("shut"))),
           "t": s.get("team") or "", "tc": s.get("colors") or 0, "also": also, "l": "metal" if s.get("place") == "shop" else "", "x": x0, "y0": y0,
           "main": [*rel(main[0]), main[1]] if main else 0, "gym": [*rel(gym[0]), gym[1]] if gym else 0,
           "sign": near["sign"] and [*rel(near["sign"][:2]), near["sign"][2]], "links": [[*k[:4], *rel(k[4:6]), *k[6:]] for k in links], "bld": out_b,
           "f": [[f[0], *rel(f[1:3]), round(f[3], 1), round(f[4], 1), round(f[5], 1), f[6]] for f in near["fields"]]}
    out["_"] = {"scan": bool(heights), "flat": sum(flats), "id": s["id"], "xy": s["xy"]}
    return out


def levels(ground, out_b, where, links, main, gym, polys, map_, use, tops):
    """At what level each wing's floors are, as in hospitals.py. Returns the links with the floors they are on."""
    n = len(where)
    index = {w: i for i, w in enumerate(where)}
    group = hp.groups(n, [(index[k[0], k[1]], index[k[2], k[3]]) for k in links])
    for g in set(group):
        all_ = [i for i in range(n) if group[i] == g]
        front = main if main and main[2] in all_ else None
        if front:
            o = np.array([math.cos(math.radians(front[1])), math.sin(math.radians(front[1]))])
            base = max((map_.at(*(front[0] + o * d)) or 0.0) for d in (0.5, 2.0)) + 0.14
        elif len(all_) == 1:
            base = max(ground[all_[0]]) + 0.12
        else:
            base = float(np.percentile(ground[max(all_, key=lambda i: polys[i].area)], 80)) + 0.14
        for i in all_:
            b, q = where[i]
            w = out_b[b]["w"][q]
            here = float(np.median(ground[i]))
            step = 0 if front and i == front[2] or len(all_) == 1 else math.ceil((here - base - 1.7) / STOREY)
            if i in use and step > 0 and tops[i] - step * STOREY < 4.6:
                step = 0
            z = base + step * STOREY
            top = here + tops[i]
            w["z"], w["k"] = round(z, 2), step
            if i in use:
                w["f"] = 1
                w["h"] = round(max(top - z, 5.2), 1)
                w["s"] = round(w["h"] - 0.45, 2)
            else:
                w["f"] = min(floors(top - z), 6)
                w["h"] = round(max(top - z, 3.7 if w["f"] == 1 else w["f"] * STOREY + 0.45), 1)
                if w["f"] == 1:
                    w["s"] = round(min(w["h"] - 0.35, STOREY), 2)
    out = []
    for k in links:
        a, b = (out_b[k[p]]["w"][k[p + 1]] for p in (0, 2))
        low, high = max(a["k"], b["k"]), min(a["k"] + a["f"], b["k"] + b["f"])
        if high > low:
            out.append([*k, low - a["k"], low - b["k"], high - low])
    for b, q in where:
        del out_b[b]["w"][q]["k"]
    return out


# ------------------------------------------------------------------ what is in it

def rooms(s, kind, out_b, where, polys, main, use, links):
    """What is on each floor of each wing: "lo-hi,room,room"."""
    lo, hi = s["g"]
    n = s["n"] or {"e": 330, "m": 480, "h": 640, "c": 350}.get(kind, 90)
    door = shapely.Point(main[0]) if main else polys[0].centroid
    index = {w: i for i, w in enumerate(where)}
    slots = []                                 # (wing, floor, how many rooms fit)
    for i, (k, j) in enumerate(where):
        w = out_b[k]["w"][j]
        if i in use:
            w["u"] = [use[i]]
        else:
            fit = max(1, round(polys[i].area * 0.74 / 66.0))
            w["u"] = None
            slots += [[i, z, fit, []] for z in range(w["f"])]
    if not slots:
        return
    total = sum(t[2] for t in slots)
    near_ = lambda t: polys[t[0]].distance(door) + 40 * t[1] + (60 if not out_b[where[t[0]][0]]["main"] else 0)  # noqa: E731
    halls_ = [polys[i] for i in use]
    by_hall = lambda t: (min(polys[t[0]].distance(h) for h in halls_) if halls_ else 0) + 60 * t[1] + (60 if not out_b[where[t[0]][0]]["main"] else 0)  # noqa: E731
    has = set(use.values())

    def put(what, order, room=1):
        for t in sorted(slots, key=order):
            if sum(ROOMY.get(r, 1) for r in t[3]) + room <= max(t[2] * 0.8, 1) or total <= 6 and len(t[3]) < 3:
                t[3].append(what)
                return True
        return False

    if main and main[2] not in use:
        first = next(t for t in slots if t[0] == main[2] and t[1] == 0)
    else:
        first = min(slots, key=near_)
    first[3].append("office")
    small = total < 9
    if not small:
        put("nurse", near_)
    high = kind in ("h", "t") or kind == "c" and hi >= 11
    middle = kind == "m" or kind in ("c", "a") or hi >= 7
    if "cafe" not in has and total > 5:
        put("cafe", by_hall, 2)
    put("kitchen", by_hall if "cafe" in has or halls_ else near_)
    put("library", near_, 2 if total > 18 else 1)
    if high or middle:
        for r in range(2 if n > 900 else 1):
            put("lockers", by_hall)
    list_ = []
    if total > 12:
        list_ += ["art", "music", "computer", "lounge"]
    elif total > 7:
        list_ += ["art", "computer"]
    if high and kind != "t":
        list_ += ["science"] * max(1, min(6, round(n / 260))) + ["band", "shop", "homeec", "weights"][:4 if total > 26 else 2] + (["computer", "art"] if n > 900 else [])
    elif middle:
        list_ += ["science"] * max(1, min(4, round(n / 300))) + (["band", "homeec", "shop"] if total > 22 else [])
    if kind == "t":
        list_ += ["shop", "auto", "computer", "homeec", "salon", "nursing", "shop", "computer", "auto", "weld"]
    if kind == "e" and lo <= 0:
        list_ = ["kinder"] * max(1, min(4, round(n / 130))) + list_
    elif kind == "c" and lo <= 0:
        list_ = ["kinder"] * max(1, min(3, round(n / 260))) + list_
    if kind == "s":
        list_ += ["therapy", "sensory", "therapy", "kinder"]
    if total > 30:
        list_ += ["lounge", "store"]
    for r in list_:
        if sum(len(t[3]) for t in slots) > total * 0.62:
            break
        if r == "kinder":
            put(r, lambda t: near_(t) + 200 * t[1])
        elif r in ("art", "music", "band", "shop", "homeec", "weights", "auto", "weld", "store"):
            put(r, lambda t: by_hall(t) + 25 * (len(t[3]) / max(t[2], 1)))
        elif r in ("science", "computer"):
            put(r, lambda t: -near_(t) * 0.3 - 30 * t[1] + 120 * (len(t[3]) / max(t[2], 1)) + (200 if not out_b[where[t[0]][0]]["main"] else 0))
        else:
            put(r, near_)
    # The younger ones near the front door, the older ones farther away and upstairs.
    order = sorted(slots, key=lambda t: near_(t) + 90 * t[1])
    done = 0
    for t in order:
        a = lo + (hi - lo + 1) * done / max(total, 1)
        done += t[2]
        b = lo + (hi - lo + 1) * done / max(total, 1)
        g0 = min(max(math.floor(a), lo), hi)
        g1 = min(max(math.ceil(b) - 1, g0), hi)
        t.append(f"{g0}:{g1}")
    for k, j in where:
        w = out_b[k]["w"][j]
        if w["u"] is None:
            w["u"] = [",".join([t[4], *t[3]]) for t in sorted((t for t in slots if t[0] == index[k, j]), key=lambda t: t[1])]


HALLS = ("gym", "aud", "cafe", "pool", "stage")
ROOMY = {"cafe": 2, "library": 2}


# When a building was built, where the year in the data is that of the school's first one: (name, district) -> year, by hand.
BUILT = {("Pioneer High School", "Ann Arbor"): 1956, ("Cass Technical High School", "Detroit"): 2005, ("Martin Luther King Junior Senior High School", "Detroit"): 2011, ("Fordson High School", "Dearborn"): 1928,
         ("Muskegon High School", "Muskegon"): 1926, ("Western International High School", "Detroit"): 1937, ("East Lansing High School", "East Lansing"): 1956, ("Marquette Senior High School", "Marquette"): 1964,
         ("Central High School", "Traverse City"): 1959, ("Farmington High School", "Farmington"): 1953, ("Dearborn High School", "Dearborn"): 1957}


def look(f):
    """How it is built. The year if it is known, else what its shape tells: until the war schools were compact
    and had several floors, after it low and wide."""
    if f["l"] == "metal" and f["k"] != "t":
        return "metal"                         # a school in a shop
    y = next((y for (n, o), y in BUILT.items() if n == f["n"] and f["o"].startswith(o)), f["y"])
    polys = [(w, shapely.Polygon(np.array(w["o"]).reshape(-1, 2)).buffer(0)) for b in f["bld"] for w in b["w"]]
    rest = [w["h"] for w, _ in polys if w["u"][0] not in HALLS]
    r = luck("look", f["n"], f["x"], f["y0"])
    size = sum(p.area for _, p in polys)
    # As high as most of its classrooms.
    high = float(np.percentile(rest, 70)) if rest else 4.0
    foot = shapely.union_all([p for _, p in polys])
    dense = foot.area / max(shapely.convex_hull(foot).area, 1.0)
    old = y < 1945 and high > 7.0 and size < 21000 if y > 1905 else high >= 10.5 and size < 12000 or high >= 8 and dense > 0.72 and size < 3500
    if old:
        return "old" if r < 0.72 else "stone" if r < 0.84 else "gothic"
    if f["k"] == "t":
        return "metal" if r < 0.6 else "new"
    if high >= 6.9:
        return ["new", "red", "band", "tan", "glass", "brown"][min(int(r * 6), 5)]
    return ["mid", "red", "tan", "brown", "band", "orange", "new", "mid", "white"][min(int(r * 9), 8)]


# ------------------------------------------------------------------ all of them

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", help="part of a name or city")
    ap.add_argument("--sample", type=int, default=1, help="only every n-th")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--resume", action="store_true", help="take what an earlier run that was cut short had finished (planned.jsonl in the cache)")
    a = ap.parse_args()
    list_, _, grounds, sports, _, _ = sl.schools(a.cache)
    list_ = [s for s in list_ if s["xy"]]
    b, r = read_layers(a.cache, np.array([s["xy"] for s in list_]))
    sites, alone = assign(list_, grounds, b, Path(__file__).resolve().parents[1] / "game/data")
    if a.only:
        sites = [t for t in sites if any(a.only.lower() in f"{s['name']} {s['city']}".lower() for s in t["schools"])]
    sites = sites[::a.sample]
    lines = shapely.from_wkb(r["geometry"].to_numpy(zero_copy_only=False))
    cls, sub = (np.array([c or "" for c in r[k].to_pylist()], dtype=object) for k in ("class", "subtype"))
    keep = np.flatnonzero((sub == "road") & ~np.isin(cls, ["footway", "path", "steps", "cycleway", "bridleway", "track"]))
    wanted = shapely.STRtree(to_meters_all(lines[keep]))
    town = mf.Town(b.slice(0, 0), r.take(pa.array(keep)), [])
    road_name = [((n or {}).get("primary") or "") for n in r["names"].take(pa.array(keep)).to_pylist()]
    allg = to_meters_all(shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False)))
    town.g, town.tree = allg, shapely.STRtree(allg)
    ftree = shapely.STRtree([f["g"] for f in sports])
    gt = shapely.STRtree([t["ground"] for t in sites if t["ground"] is not None])
    gl = [t["ground"] for t in sites if t["ground"] is not None]
    jobs = []
    for t in sites:
        s = t["schools"][0]
        whole = shapely.union_all([x[3] for bunch in t["b"] for x in bunch])
        first = shapely.union_all([x[3] for x in t["b"][0]])
        close = [int(k) for k in wanted.query(whole.buffer(75), "intersects")]
        mine = spot(None, s["street"])
        street = [k for k in (int(k) for k in wanted.query(whole.buffer(320), "intersects")) if mine and mine & spot(None, road_name[k]) == mine]
        about = [gl[k] for k in gt.query(whole.buffer(130), "intersects") if gl[k] is not t["ground"]]
        f = fields(sports, ftree, t["ground"], whole, about)
        year = 0
        for g in grounds:
            if g["g"] is t["ground"] and re.match(r"\d{4}", g["tags"].get("start_date", "")):
                year = int(g["tags"]["start_date"][:4])
        c = first.representative_point()
        s = dict(s, xy=s["xy"] if first.distance(shapely.Point(s["xy"])) < 150 else (c.x, c.y))
        near = {"b": t["b"], "polygons": [allg[int(k)] for k in town.tree.query(whole.buffer(40), "intersects")], "roads": [town.lines[k] for k in close],
                "street": shapely.union_all([town.lines[k] for k in street]) if street else None, "also": t["schools"][1:], "since": year,
                "sign": town.sign(whole.convex_hull, -1, 420.0), "fields": f}
        jobs.append((s, near, str(a.cache), str(a.packs)))
    mf.log(f"{len(jobs)} to plan")
    jobs.sort(key=lambda j: -sum(g[3].area for x in j[1]["b"] for g in x))
    done = a.cache / "planned.jsonl"
    before = dict(json.loads(line) for line in done.read_text().splitlines() if line.endswith("]")) if a.resume and done.exists() else {}
    out, failed = [f for f in before.values() if f], 0
    jobs = [j for j in jobs if str(j[0]["id"]) not in before]
    with ProcessPoolExecutor(a.jobs) as ex, done.open("a" if before else "w") as log:
        for n, (j, f) in enumerate(zip(jobs, ex.map(plan, jobs, chunksize=2)), 1):
            if f and "failed" in f:
                failed += 1
                mf.log("FAILED", f["failed"])
                continue
            if f:
                out.append(f)
            log.write(json.dumps([str(j[0]["id"]), f]) + "\n")
            log.flush()
            if n % 200 == 0:
                mf.log(f"{n} done, {failed} failed")
    share(out)
    for f in out:
        f["l"] = look(f)
    report(out)
    write(out, a.out)


# Whose a field is where several schools share their grounds: these come first, then the nearest.
FIRST = {"foot": "hcm", "track": "hcm", "ball": "hcm", "ten": "hcm", "soc": "", "bas": "", "vol": "h", "play": "ec", "four": "ec", "gaga": "em"}


def share(out):
    """Each field belongs to one school, and is there once."""
    found = defaultdict(list)                # 40 m cell -> [[kind, x, y, field, [schools], number]]
    every = []
    for f in out:
        for q in f["f"]:
            half = q[4] / 2 if q[0] == "ball" else 0         # (its x, y is home plate)
            x = f["x"] + q[1] + half * math.cos(math.radians(q[3]))
            y = f["y0"] + q[2] + half * math.sin(math.radians(q[3]))
            near = 16 if q[0] in ("foot", "soc", "track", "ball") else 5
            i, j = int(x // 40), int(y // 40)
            same = next((o for a in (i - 1, i, i + 1) for b in (j - 1, j, j + 1) for o in found[a, b] if o[0] == q[0] and math.hypot(o[1] - x, o[2] - y) < near), None)
            if same is None:
                same = [q[0], x, y, []]
                found[i, j].append(same)
                every.append(same)
            same[3].append((f, q))
        f["f"] = []
    for kind, x, y, of in every:
        def far(f):
            return min(math.hypot(f["x"] + w["o"][k] - x, f["y0"] + w["o"][k + 1] - y) for b in f["bld"] for w in b["w"] for k in range(0, len(w["o"]), 2))
        schools = {id(f): f for f, _ in of}.values()
        if len(schools) > 1:
            first = FIRST[kind]
            best = min(schools, key=lambda f: (first.index(f["k"]) if f["k"] in first else 9, far(f), f["n"]))
        else:
            best = of[0][0]
        q = max((q for f, q in of if f is best), key=lambda q: (q[6], q[4] * q[5]))
        best["f"].append(q)


def report(out):
    use, kinds = Counter(), Counter(f["k"] for f in out)
    for f in out:
        have = {w["u"][0] for b in f["bld"] for w in b["w"] if w["u"] and w["u"][0] in ("gym", "aud", "cafe", "pool")}
        for h in have or {"no hall"}:
            use[f["k"], h] += 1
    w = [x for f in out for b in f["bld"] for x in b["w"]]
    mf.log(f"{len(out)} schools {dict(kinds)}, {sum(len(f['bld']) for f in out)} buildings, {len(w)} wings, floors {sorted(Counter(x['f'] for x in w).items())}, "
           f"not scanned {sum(not f['_']['scan'] for f in out)}, without a door {sum(not f['main'] for f in out)}, without a sign {sum(not f['sign'] for f in out)}")
    mf.log("halls:", {f"{k[0]} {k[1]}": n for k, n in sorted(use.items())}, "looks:", dict(Counter(f["l"] for f in out)), "fields:", dict(Counter(x[0] for f in out for x in f["f"])))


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
        (folder / f"{i}_{j}.json").write_text(text)
        total += len(text.encode())
    mf.log(f"{len(out)} schools in {len(regions)} files, {total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
