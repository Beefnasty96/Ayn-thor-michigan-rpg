#!/usr/bin/env python3
"""Describes every real hospital in Michigan, so that the game can build it like the real one.

  python3 -I tools/hospitals.py --packs "<app data>/Michigan 1-1/map4/packs" --out game/data/hospitals.json

What is known by name (owner, beds, trauma level, what it is known for) is in hospital_facts.py. The rest is
measured here: which buildings on its grounds are the hospital (Overture / OpenStreetMap), what wings and
towers those are made of and how high they really are (USGS laser scans, see lidar.py and wings.py; the map
has one often wrong height for a whole hospital), where people and ambulances go in, where helicopters
land, and what is on which floor.

The result ships with the game and is used on top of the map packs, which don't change:
  {"hospitals": [{
     "n": name, "o": owner, "k": type, "b": beds, "t": trauma level, "y": year it opened,
     "l": [walls of the wings, walls of the towers], "x", "y0": where the numbers below count from (EPSG:3078),
     "main", "er": [x, y, direction it faces in degrees], where the entrances are; 0: none
     "pads": [[x, y, 1 if on a roof], ...], "sign": [x, y, degrees] by the road or 0,
     "bld": [{"at": [x, y] a point in it on the map, "tile": [i, j], "n": its own name, "new": 1 if the map lacks it,
        "w": [{"o": [x, y, ...] outline, "z": level of its lowest floor in meters above the sea, "h": height above that,
               "f": floors, "d": degrees its corridors run, "u": [units per floor],
               "p": [x0, y0, ... corners of the machine room on the roof, height] or 0}, ...]}, ...],
     "ramps": [[x, y, height, i, j], ...] parking garages with their real height,
     "links": [[building, wing, building, wing, x, y, width, floor of the first, floor of the second, how many
        floors from there up], ...] where wings are open to each other}]}

Wings that are open to each other have their floors at the same levels, STOREY apart; on a slope one may begin a
floor lower. That takes the ground of the game: --packs is the directory with the downloaded map packs.
"""
from __future__ import annotations

import argparse
import json
import math
import re
import struct
import sys
import zipfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import shapely

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hospital_facts  # noqa: E402
import justice_facts  # noqa: E402
import mcfatface as mf  # noqa: E402
import sources  # noqa: E402
import wings as wg  # noqa: E402
from build_tiles import TO_LL, to_meters  # noqa: E402
from lidar import Scans  # noqa: E402

TILE = 1000
STOREY = 4.1                 # floor to floor, as in game/scripts/hospital.gd
JAILS = [q for f in justice_facts.sites() for q in f["use"]]        # the county's jail beside the hospital is not a part of it
NOT_ONE = {"house", "detached", "semidetached_house", "residential", "terrace", "apartments", "dormitory", "school", "kindergarten", "church",
           "chapel", "roof", "carport", "garage", "garages", "shed", "hotel", "retail", "bridge", "library", "greenhouse", "stadium",
           "fire_station", "supermarket", "college", "barn", "service", "static_caravan"}
RAMP = re.compile(r"\b(ramp|deck|parking|garage)\b", re.I)
OTHER = re.compile(r"court ?house|medical care facilit|suites|\binn\b|child ?care|convent|apartments|library|nursing|market|church|school|museum|"
                   r"science unit|research|markley|energy|power|plant\b|fieldhouse|institute of|hospitality|ronald|dialysis|materials|towsley", re.I)
OFFICE = re.compile(r"professional|physician|medical office|office building|family practice|outpatient|eye center|orthop|wellness|health center|"
                    r"cancer|administra|\bmob\b|clinic\b", re.I)
KIND_NAME = {"m": "clinic"}
# What people list as a business of its own inside -> our unit.
LISTED = [("cancer", r"cancer|oncolog|infusion|radiation"), ("heart", r"cardi|heart|vascular"), ("birth", r"birth|obstet|midwi|labor and"),
          ("dialysis", r"dialysis|nephro|kidney"), ("rehab", r"rehab|physical therap|sports med"), ("imaging", r"radiolog|imaging|mammogra"),
          ("lab", r"laborator|\blab\b|patholog"), ("pharmacy", r"pharmac"), ("ortho", r"orthop|joint|spine"), ("neuro", r"neuro|stroke"),
          ("peds", r"pediatric|children"), ("sleep", r"sleep"), ("endoscopy", r"endoscop|gastro|digest"), ("psych", r"behavioral|psychiatr"),
          ("eye", r"eye|ophthal"), ("surgery", r"surg|anesth"), ("wound", r"wound|hyperbaric")]
_scans = None


def read_layers(cache: Path, facts):
    lonlat = np.array([TO_LL.transform(*f["xy"]) for f in facts])
    mf.NEAR_LAT = 0.009
    get = lambda name, make: mf.cached(cache, name, make, "hospitals")  # noqa: E731
    b = get("buildings", lambda: mf.near("buildings", "building", ["id", "geometry", "names", "class", "subtype", "height", "num_floors"], lonlat))
    r = get("roads", lambda: mf.near("transportation", "segment", ["geometry", "names", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat))
    p = get("places", lambda: mf.near("places", "place", ["geometry", "names", "basic_category", "confidence"], lonlat))
    i = get("infra", lambda: mf.near("base", "infrastructure", ["geometry", "names", "class"], lonlat))
    u = get("grounds", lambda: mf.near("base", "land_use", ["geometry", "names", "class"], lonlat))
    return b, r, p, i, u


def shapes(table):
    return [to_meters(g) for g in shapely.from_wkb(table["geometry"].to_numpy(zero_copy_only=False))]


def name_of(row):
    return ((row["names"] or {}).get("primary") or "").strip()


# ------------------------------------------------------------------ one hospital

def raster(cache: Path, key, area):
    """The scan around a hospital, kept in the cache."""
    global _scans
    path = cache / "scans" / f"{key}.npz"
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        _scans = _scans or Scans()
        s = _scans.raster(area)
        np.savez_compressed(path, **(s or {"none": 1}))
    s = np.load(path)
    return None if "none" in s else {"x0": int(s["x0"]), "y0": int(s["y0"]), "top": s["top"], "ground": s["ground"]}


class Ground:
    """The ground as the game has it, from its map packs."""

    def __init__(self, packs: Path):
        self.packs, self.tiles = packs, {}

    def tile(self, i, j):
        if (i, j) not in self.tiles:
            with zipfile.ZipFile(self.packs / f"r{i // 32}_{j // 32}.zip") as z:
                try:
                    raw = z.read(f"tiles/{i}_{j}.bin")
                except KeyError:            # open water
                    self.tiles[i, j] = None
                    return None
            n = struct.unpack_from("<H", raw, 4)[0]
            self.tiles[i, j] = np.frombuffer(raw, "<u2", (n + 1) ** 2, 16).reshape(n + 1, n + 1) * 0.01
        return self.tiles[i, j]

    def at(self, x, y):
        i, j = int(x // TILE), int(y // TILE)
        h = self.tile(i, j)
        if h is None:
            return None
        n = len(h) - 1
        c, r = (x / TILE - i) * n, (j + 1 - y / TILE) * n
        c0, r0 = min(int(c), n - 1), min(int(r), n - 1)
        c, r = c - c0, r - r0
        # The two triangles of MapTileBuilder.height_at.
        if c + r <= 1:
            return h[r0, c0] + (h[r0, c0 + 1] - h[r0, c0]) * c + (h[r0 + 1, c0] - h[r0, c0]) * r
        e = h[r0 + 1, c0 + 1]
        return e + (h[r0 + 1, c0] - e) * (1 - c) + (h[r0, c0 + 1] - e) * (1 - r)

    def under(self, r):
        """Heights along and inside an outline."""
        p = shapely.Polygon(r)
        line = p.exterior
        pts = [line.interpolate(d) for d in np.arange(0, line.length, 6.0)] + [p.representative_point()]
        return [g for q in pts if (g := self.at(q.x, q.y)) is not None] or [0.0]


def corners(p):
    return np.array(p.exterior.coords)[:-1]


def node(rings, gap=0.32):
    """Gives each outline a corner wherever one of another begins or ends along its walls."""
    points = np.vstack(rings)
    tree = shapely.STRtree(shapely.points(points))
    out = []
    for r in rings:
        new = []
        for a, b in zip(r, np.roll(r, -1, axis=0)):
            new.append(a)
            length = np.hypot(*(b - a))
            if length < 0.5:
                continue
            e = (b - a) / length
            ts = sorted({round(float(t), 2) for k in tree.query(shapely.LineString([a, b]), "dwithin", gap) if 0.25 < (t := (points[k] - a) @ e) < length - 0.25})
            last = 0.0
            for t in ts:
                if t - last > 0.25:
                    new.append(a + e * t)
                    last = t
        out.append(np.array(new))
    return out


def walls_of(ring):
    """[start, end, length, unit vector out] of each wall."""
    area = shapely.Polygon(ring).exterior.is_ccw
    out = []
    for a, b in zip(ring, np.roll(ring, -1, axis=0)):
        n = np.hypot(*(b - a))
        e = (b - a) / max(n, 1e-9)
        out.append((a, b, n, np.array([e[1], -e[0]]) * (1 if area else -1)))
    return out


def sign_name(n, hospital):
    """What a building's own sign says today: OpenStreetMap still has the names of former owners and a few typos."""
    if not n or re.fullmatch(r"hospital|administration area|EMS|emergency", n, re.I) or re.search(r"old hospital|^VA hospital|^Veterans Admin|Spectrum Health|^Spectrum L", n, re.I):
        return ""
    for old, new in (("Apirus", "Aspirus"), ("Pyschiatry", "Psychiatry"), ("Pavillion", "Pavilion"), ("Clinic Bldg", "Clinic Building"), (" (AGC)", ""), ("Old Education", "Education"),
                     ("Beaumont Cancer Center / Breast Center", "Cancer and Breast Center"), ("Saint Josephs Mercy (Brighton)", "")):
        n = n.replace(old, new)
    # A hospital that has another name now.
    if re.search(r"^(Ascension|Beaumont|Lakeland|Providence Park|Otsego|Dickinson County|Aspirus Hospital|McLaren Northern|UP Health)\b.*", n) and "Eye" not in n:
        return ""
    return "" if n in hospital else n


def plan(job):
    f, near, cache, packs = job
    x0, y0 = map(round, f["xy"])
    pt = shapely.Point(f["xy"])
    grounds = near["grounds"]
    todo = []               # [building row, polygon, on its own?]
    for row, g in near["buildings"]:
        for p in wg.parts(shapely.make_valid(g.simplify(0.25))):
            if p.area > 60:
                todo.append((row, p))
    if not todo:
        todo = []
    todo = [(row, p) for row, p in todo if not any(p.contains(shapely.Point(q)) for q in JAILS)]
    ramps = [(row, p) for row, p in todo if row["class"] == "parking" or RAMP.search(name_of(row))]
    is_ramp = {id(p) for _, p in ramps}
    sure, maybe = [], []
    for row, p in todo:
        n = name_of(row)
        if id(p) in is_ramp or OTHER.search(n):
            continue
        hold = p.contains(pt) or row["class"] == "hospital" or (re.search(r"hospital|tower|pavilion", n, re.I) and row["class"] not in NOT_ONE)
        if hold:
            sure.append((row, p))
        elif row["class"] not in NOT_ONE and row["class"] != "university" and p.area > 180:
            maybe.append((row, p))
    if not sure and maybe:
        big = max(maybe, key=lambda m: m[1].area - 25 * m[1].distance(pt))
        sure.append(big)
        maybe = [m for m in maybe if m is not big]
    # What is built onto the hospital is part of it.
    while True:
        more = [m for m in maybe if any(m[1].distance(s[1]) < 0.35 for s in sure)]
        if not more:
            break
        sure += more
        maybe = [m for m in maybe if not any(m is x for x in more)]
    # The other buildings on its own grounds: offices and clinics of the hospital.
    apart = [m for m in maybe if m[1].area > 350 and grounds.buffer(3).contains(m[1].representative_point())] if near["own"] else []
    new = False
    if not sure:
        box = shapely.box(-30, -14, 30, 14)
        sure = [({"names": None, "class": "", "height": 5.0, "num_floors": 1, "subtype": ""}, shapely.transform(box, lambda c: c + np.array(f["xy"])))]
        new = True
    everything = sure + apart
    area = shapely.union_all([p for _, p in everything + ramps]).buffer(12)
    scan = raster(Path(cache), f"{x0}_{y0}", area)
    heights = wg.Heights(scan, [p for _, p in near["polygons"]]) if scan else None
    out_b, rings, where, tops = [], [], [], []
    for row, p in everything:
        n = name_of(row)
        main = any(p is s[1] for s in sure)
        told = next((v for k, v in hospital_facts.FLOORS.items() if p.contains(shapely.Point(k)) or p.distance(shapely.Point(k)) < 2), None)
        h0 = heights.of(p) if heights else None
        flat = told is not None or h0 is None or h0 < 2.6        # not there yet when it was scanned
        if flat:
            guess = told * STOREY + 1.0 if told else (row["num_floors"] or 0) * STOREY + 1.0 if (row["num_floors"] or 0) else max(row["height"] or 0, 5.0)
        ps = wg.wings(p, None if flat else heights)
        k = len(out_b)
        c = p.representative_point()
        ct = p.centroid
        out_b.append({"at": [round(c.x - x0, 1), round(c.y - y0, 1)], "tile": [int(ct.x // TILE), int(ct.y // TILE)], "n": sign_name(n, f["n"]),
                      "main": int(main), "w": [], "office": int(not main or bool(OFFICE.search(n)) and not re.search("hospital", n, re.I))})
        if new:
            out_b[-1]["new"] = 1
        if told and told > 4 and len(ps) > 2:
            # A new hospital: a tower on a lower part.
            order = sorted(range(len(ps)), key=lambda q: -ps[q].distance(pt) - ps[q].area * 0.02)
            low = set(order[:len(ps) * 2 // 5])
        else:
            low = set()
        for q, w in enumerate(ps):
            w = shapely.set_precision(w, 0.01)
            w = wg.without_fins(max(wg.parts(w), key=lambda x: x.area))
            h = guess if flat else heights.of(w) or h0
            if q in low:
                h = min(guess, 4 * STOREY + 1)
            h = max(h, 3.4)
            r = corners(w)
            rings.append(r if shapely.Polygon(r).exterior.is_ccw else r[::-1])
            tops.append(h)
            plant = heights.plant(w, h) if not flat else None
            out_b[k]["w"].append({"h": round(h, 1), "f": floors(h), "p": plant})
            where.append((k, q))
    rings = [np.round(r, 2) for r in node(rings)]
    polys = [shapely.Polygon(r) for r in rings]
    tree = shapely.STRtree(polys)
    # Which walls are free, and which wings meet.
    free, meet = [], {}
    for i, r in enumerate(rings):
        for a, b, n, o in walls_of(r):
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
    for i, (k, q) in enumerate(where):
        w = out_b[k]["w"][q]
        w["d"] = run_of(rings[i])
    links = []
    for (i, j), list_ in meet.items():
        if out_b[where[i][0]]["main"] != out_b[where[j][0]]["main"]:
            continue
        n, a, b, o = max(list_, key=lambda s: s[0])
        links.append([*where[i], *where[j], *place_link(rings, out_b, where, i, j, a, b, n, o)])
    group = groups(len(rings), [(i, j) for i, j in meet])
    f_out = {"n": f["name"], "o": f["owner"], "k": f["kind"], "b": f["beds"], "t": f["trauma"], "y": f["opened"], "l": f["look"], "x": x0, "y0": y0}
    main, er, known = entrances(f, near, free, where, out_b, polys, group)
    ground = [Ground(Path(packs)).under(r) for r in rings]
    links = levels(ground, out_b, where, links, main, er, polys, Ground(Path(packs)))
    units(f, near, out_b, where, polys, main, er)
    rel = lambda p: [round(float(p[0]) - x0, 2), round(float(p[1]) - y0, 2)]  # noqa: E731
    for i, (k, q) in enumerate(where):
        w = out_b[k]["w"][q]
        w["o"] = [round(float(v) - (x0, y0)[c], 2) for xy in rings[i] for c, v in enumerate(xy)]
        w["p"] = [round(float(v) - (x0, y0)[c], 1) for xy in w["p"][0] for c, v in enumerate(xy)] + [round(w["p"][1], 1)] if w["p"] else 0
    f_out["main"] = [*rel(main[0]), main[1]] if main else 0
    f_out["er"] = [*rel(er[0]), er[1]] if er else 0
    f_out["guess"] = known
    f_out["pads"] = [[*rel(p), int(any(q.contains(shapely.Point(p)) for q in polys))] for p in near["pads"]]
    f_out["ramps"] = []
    for _, p in ramps:
        h = heights.of(p) if heights else None
        if h and h > 2.5 and p.area > 400:
            c = p.representative_point()
            f_out["ramps"].append([*rel((c.x, c.y)), round(h, 1), int(p.centroid.x // TILE), int(p.centroid.y // TILE)])
    f_out["sign"] = near["sign"] and [*rel(near["sign"][:2]), near["sign"][2]]
    f_out["links"] = [[*k[:4], *rel(k[4:6]), *k[6:]] for k in links]
    f_out["bld"] = out_b
    f_out["scan"] = bool(heights)
    return f_out


def floors(h):
    return max(1, math.floor((h + 0.9) / STOREY))


def levels(ground, out_b, where, links, main, er, polys, map_):
    """At what level each wing's floors are. Returns the links with the floors they are on."""
    n = len(where)
    index = {w: i for i, w in enumerate(where)}
    pairs = [(index[k[0], k[1]], index[k[2], k[3]]) for k in links]
    group = groups(n, pairs)
    front = {}
    for e in (er, main):
        if e:
            i = min(range(n), key=lambda i: polys[i].distance(shapely.Point(e[0])))
            front[group[i]] = (i, e)
    for g in set(group):
        all_ = [i for i in range(n) if group[i] == g]
        if g in front:
            i, e = front[g]
            o = np.array([math.cos(math.radians(e[1])), math.sin(math.radians(e[1]))])
            base = max((map_.at(*(e[0] + o * d)) or 0.0) for d in (0.5, 2.0))
        else:
            i = max(all_, key=lambda i: polys[i].area)
            base = float(np.percentile(ground[i], 80))
        base += 0.14
        for i in all_:
            b, q = where[i]
            w = out_b[b]["w"][q]
            here = float(np.median(ground[i]))
            step = 0 if g in front and i == front[g][0] else math.ceil((here - base - 1.5) / STOREY)
            if len(all_) == 1 and g not in front:
                base = max(ground[i]) + 0.12
                step = 0
            z = base + step * STOREY
            top = here + w["h"]
            w["z"] = round(z, 2)
            w["f"] = floors(top - z)
            w["h"] = round(max(top - z, 3.4 if w["f"] == 1 else w["f"] * STOREY + 0.5), 1)
            w["s"] = step
    out = []
    for k in links:
        a, b = (out_b[k[p]]["w"][k[p + 1]] for p in (0, 2))
        low, high = max(a["s"], b["s"]), min(a["s"] + a["f"], b["s"] + b["f"], a["s"] + 12, b["s"] + 12)
        if high > low:
            out.append([*k, low - a["s"], low - b["s"], high - low])
    for b, q in where:
        del out_b[b]["w"][q]["s"]
    return out


def run_of(r):
    """Which way the corridors run: along the longer side, square to most of its walls. Degrees, map angle."""
    p = shapely.Polygon(r)
    d = wg.directions(p)[0]
    n = np.array([math.cos(math.radians(d)), math.sin(math.radians(d))])
    along, across = np.ptp(r @ n), np.ptp(r @ np.array([-n[1], n[0]]))
    return round(float(d if along >= across else d + 90), 2)


def corridors(r, d):
    """The middles of a wing's corridors, as FloorPlanner.corridor_layout lays them: [(point, direction), ...] endpoints."""
    e = np.array([math.cos(math.radians(d)), math.sin(math.radians(d))])
    n = np.array([-e[1], e[0]])
    s = r @ n
    size = np.ptp(s)
    bands = max(1, round(size / (2 * 5.5 + 2.6)))
    return e, n, [s.min() + size * (k + 0.5) / bands for k in range(bands)]


def place_link(rings, out_b, where, i, j, a, b, n, o):
    """Where the opening between two wings is: at the end of a corridor of one, if it can be."""
    want = []
    for q in (i, j):
        e, side, mids = corridors(rings[q], out_b[where[q][0]]["w"][where[q][1]]["d"])
        if abs(e @ o) > 0.9:                 # its corridors run into this wall
            for m in mids:
                t = (m - a @ side) / ((b - a) @ side) * n
                if 1.4 < t < n - 1.4:
                    want.append(t)
    t = min(want, key=lambda t: abs(t - n / 2)) if want else n / 2
    p = a + (b - a) / n * t
    return [float(p[0]), float(p[1]), 1.8 if n > 3.4 else 1.3]


def groups(n, pairs):
    g = list(range(n))

    def find(a):
        while g[a] != a:
            a = g[a]
        return a

    for i, j in pairs:
        g[find(i)] = find(j)
    return [find(i) for i in range(n)]


def entrances(f, near, free, where, out_b, polys, group):
    """Main and emergency entrance: [point, degrees] each, and which of them is a guess."""
    if not free:
        return None, None, "me"
    size = {}
    for i, g in enumerate(group):
        size[g] = size.get(g, 0) + polys[i].area
    big = max(size, key=size.get)
    pt = shapely.Point(f["xy"])
    roads, tree = near["roads"], near["road_tree"]

    def score(w, targets):
        i, a, b, n, o = w
        m = (a + b) / 2
        k = tree.query_nearest(shapely.Point(m + o * 6), max_distance=70)
        d = roads[k[0]].distance(shapely.Point(m + o * 6)) if len(k) else 70
        s = d * 1.0 + (0 if n > 7 else 14) + (0 if group[i] == big else 90)
        # open ground in front of it
        if any(polys[j].distance(shapely.Point(m + o * 9)) < 4 for j in range(len(polys)) if j != i):
            s += 25
        if targets:
            s += min(t.distance(shapely.Point(m)) for t in targets) * 0.9
        return s

    def at(w):
        i, a, b, n, o = w
        return [(a + b) / 2, round(math.degrees(math.atan2(o[1], o[0])), 1)]

    fits = [w for w in free if w[3] > 4.2 and out_b[where[w[0]][0]]["main"]] or free
    main = min(fits, key=lambda w: score(w, near["front"]) + 0.15 * polys[w[0]].distance(pt))
    er, known = None, "" if near["front"] else "m"
    if f["trauma"] or f["kind"] in ("e",) or (f["kind"] in ("g", "c", "v") and f["beds"] or f["kind"] == "g"):
        c = np.array(at(main)[0])
        rest = [w for w in fits if np.hypot(*((w[1] + w[2]) / 2 - c)) > 22] or fits
        if near["er"]:
            er = min(rest, key=lambda w: score(w, near["er"]) * 1.0)
        else:
            known += "e"
            er = min(rest, key=lambda w: score(w, []) - 0.12 * min(np.hypot(*((w[1] + w[2]) / 2 - c)), 120) + out_b[where[w[0]][0]]["w"][where[w[0]][1]]["f"] * 2)
    return at(main), at(er) if er else None, known


FIRST = ["imaging", "lab", "cafeteria", "pharmacy", "clinic", "endoscopy", "rehab", "chapel", "offices", "supply"]
UPPER = ["surgery", "icu"]
LAST = ["ward", "ward", "ward", "clinic", "ward", "offices"]


def units(f, near, out_b, where, polys, main, er):
    """What is on each floor of each wing."""
    listed = {}
    for name, p in near["places"]:
        for u, what in LISTED:
            if re.search(what, name, re.I):
                listed[u] = listed.get(u, 0) + 1
    known = [u for u in f["units"]]
    inside = [u for u, _ in sorted(listed.items(), key=lambda s: -s[1])]
    kind = f["kind"]
    near_ = lambda e: min(range(len(polys)), key=lambda i: polys[i].distance(shapely.Point(e[0]))) if e else -1  # noqa: E731
    im, ie = near_(main), near_(er)
    slots = []
    for i, (k, q) in enumerate(where):
        w = out_b[k]["w"][q]
        w["u"] = [[] for _ in range(min(w["f"], 12))]
        room = max(1, min(3, round(polys[i].area / 800)))
        slots += [(i, z, room) for z in range(len(w["u"]))]
    put = lambda i, z, u: out_b[where[i][0]]["w"][where[i][1]]["u"][z].append(u)  # noqa: E731
    office = {i for i, (k, _) in enumerate(where) if out_b[k]["office"]}
    ground = sorted([s for s in slots if s[1] == 0 and s[0] not in office], key=lambda s: polys[s[0]].distance(shapely.Point((main or er)[0])) if main or er else 0)
    upper = sorted([s for s in slots if s[1] > 0 and s[0] not in office], key=lambda s: (s[1], -polys[s[0]].area))
    if kind == "m":
        first, then, last = ["clinic", "imaging", "lab", "pharmacy", "rehab"] + inside, known, ["clinic", "clinic", "offices"]
    elif kind == "p":
        first, then, last = ["psych", "cafeteria", "offices", "psych", "gym", "psych", "chapel"], ["psych"], ["psych", "psych", "psych", "offices"]
    elif kind == "e":
        first, then, last = ["imaging", "lab"], known, ["clinic", "offices"]
    elif kind == "s":
        first, then, last = ["surgery", "imaging", "lab", "cafeteria", "pharmacy", "clinic"], known, ["ward", "clinic", "offices"]
    else:
        first = list(FIRST)
        first[5:5] = [u for u in inside if u in ("cancer", "dialysis", "sleep", "wound", "eye")]
        then = UPPER + known + (["psych"] if "psych" in inside and "psych" not in known else [])
        last = LAST
        if kind == "c":
            then = ["surgery", "icu", "nicu", *known]
            last = ["peds", "peds", "peds", "clinic", "peds", "offices"]
        if kind == "v":
            last = ["ward", "clinic", "offices", "ward", "rehab"]
    first = list(dict.fromkeys(first)) if kind != "p" else first
    then = list(dict.fromkeys(then))
    if main:
        put(im, 0, "lobby")
    if er:
        put(ie, 0, "er")
    left = [(i, z) for i, z, room in ground for r in range(room) if not (r == 0 and i in (im, ie))]
    if len(upper) < len(then) + 1 and kind not in ("p", "m", "e"):
        # A low hospital: what others have upstairs comes first here.
        head = [u for u in then if u not in ("icu",)] + (["ward"] if kind in ("g", "v", "c") else [])
        first = [first[0], *head[:2], *first[1:3], *head[2:], *first[3:]]
        first = list(dict.fromkeys(first))
        then = []
        last = ["ward", "clinic", "ward", "offices"] if kind == "g" else last
    left.sort(key=lambda s: s[0] == im)
    if left and len(left) < 4 and kind in ("g", "c", "v"):
        left = left * 2
    for n, (i, z) in enumerate(left):
        put(i, z, first[n] if n < len(first) else last[(n - len(first)) % len(last)])
    big = [s for s in upper if polys[s[0]].area > 500] or upper
    order = big + [s for s in upper if s not in big]
    for n, (i, z, _) in enumerate(order):
        put(i, z, then[n] if n < len(then) else last[(n - len(then) + i) % len(last)])
    for i in office:
        w = out_b[where[i][0]]["w"][where[i][1]]
        n = out_b[where[i][0]]["n"].lower()
        own = next((u for u, what in LISTED if re.search(what, n)), None)
        for z in range(len(w["u"])):
            w["u"][z] = [own or "clinic"] if z == 0 else [["clinic", "offices"][(z + i) % 2]]
    for b in out_b:
        for w in b["w"]:
            w["u"] = [",".join(dict.fromkeys(u)) or "offices" for u in w["u"]]


# ------------------------------------------------------------------ all of them

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", help="part of a name")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    facts = hospital_facts.hospitals()
    b, r, p, inf, use = read_layers(a.cache, facts)
    mf.log(f"{b.num_rows} buildings, {r.num_rows} roads, {p.num_rows} places around {len(facts)} hospitals")
    bg, pg, ig, ug = shapes(b), shapes(p), shapes(inf), shapes(use)
    bl, pl, il, ul = (t.drop(["geometry"]).to_pylist() for t in (b, p, inf, use))
    bt, pt, it, ut = (shapely.STRtree(g) for g in (bg, pg, ig, ug))
    town = mf.Town(b, r, [])
    rows = [x for x in r.to_pylist() if x["subtype"] == "road" and x["class"] not in ("footway", "path", "steps", "cycleway", "bridleway")]
    all_pts = shapely.points([f["xy"] for f in facts])
    jobs = []
    for q, f in enumerate(facts):
        at = shapely.Point(f["xy"])
        g = [k for k in ut.query(at, "dwithin", 90) if ul[k]["class"] in ("hospital", "clinic", "medical")]
        g = min(g, key=lambda k: (ug[k].distance(at), ug[k].area), default=None)
        grounds = ug[g] if g is not None else at.buffer(130)
        hit = [k for k in bt.query(grounds, "dwithin", 1.0) if bg[k].representative_point().distance(grounds) < 6]
        for k in bt.query(at, "within"):
            hit.append(k)
        # Hospitals that share their grounds: each building is of the one it is nearest to.
        mates = [m for m in range(len(facts)) if m == q or grounds.distance(all_pts[m]) < 90]
        mine = []
        for k in dict.fromkeys(int(k) for k in hit):
            d = {m: (bg[k].distance(all_pts[m]), m != q) for m in mates}
            named = [m for m in mates if name_of(bl[k]) and name_of(bl[k]).lower() in facts[m]["name"].lower()]
            if (named and named[0] == q) or (not named and min(d, key=d.get) == q):
                mine.append(k)
        whole = shapely.union_all([bg[k] for k in mine]) if mine else at.buffer(20)
        close = [int(k) for k in rtree_near(town.road_tree, grounds.union(whole), 60)]
        places = [k for k in pt.query(whole.buffer(12), "intersects")]
        er = [pg[k] for k in pt.query(whole.buffer(40), "intersects") if re.search(r"emergency", name_of(pl[k]), re.I)
              and not re.search(r"physic|residen|veterin|medicine|associat", name_of(pl[k]), re.I)]
        for k in close:
            if re.search(r"emergency", name_of(rows[k]), re.I):
                er.append(shapely.Point(min(town.lines[k].coords, key=lambda c: whole.distance(shapely.Point(c)))))
        front = [pg[k] for k in places if name_of(pl[k]).lower() == f["name"].lower() and pl[k]["confidence"] > 0.8]
        pads = []
        for k in it.query(grounds.union(whole).buffer(25), "intersects"):
            if il[k]["class"] == "helipad":
                c = ig[k].centroid
                if min(range(len(facts)), key=lambda m: c.distance(all_pts[m])) == q or len(mates) == 1:
                    if all(math.hypot(c.x - o[0], c.y - o[1]) > 15 for o in pads):
                        pads.append((c.x, c.y))
        sign = town.sign(whole.convex_hull, -1, 420.0)
        near = {"buildings": [(bl[k], bg[k]) for k in mine], "polygons": [(0, bg[int(k)]) for k in bt.query(grounds.union(whole).buffer(40))],
                "grounds": grounds, "own": g is not None, "roads": [town.lines[k] for k in close] or [at.buffer(1)],
                "er": er, "front": front, "pads": pads, "sign": sign, "places": [(name_of(pl[k]), pg[k]) for k in places]}
        near["road_tree"] = shapely.STRtree(near["roads"])
        if not a.only or a.only.lower() in f["name"].lower():
            jobs.append((f, near, str(a.cache), str(a.packs)))
    mf.log(f"{len(jobs)} to plan")
    jobs.sort(key=lambda j: -sum(g.area for _, g in j[1]["buildings"]))
    with ProcessPoolExecutor(a.jobs) as ex:
        out = []
        for f in ex.map(plan, jobs):
            out.append(f)
            n = [w for x in f["bld"] for w in x["w"]]
            mf.log(f'{f["n"]}: {len(f["bld"])} buildings, {len(n)} wings, up to {max(w["f"] for w in n)} floors, {len(f["links"])} links, '
                   f'{len(f["pads"])} helipads{"" if f["scan"] else ", NOT SCANNED"}{", entrances guessed: " + f["guess"] if f["guess"] else ""}')
    for f in out:
        del f["guess"], f["scan"]
    out.sort(key=lambda f: (f["x"], f["y0"]))
    a.out.write_text('{"hospitals": [\n' + ",\n".join(json.dumps(f, separators=(",", ":"), ensure_ascii=False) for f in out) + "\n]}\n")
    mf.log(f"{len(out)} hospitals, {sum(len(f['bld']) for f in out)} buildings, {sum(len(b['w']) for f in out for b in f['bld'])} wings")


def rtree_near(tree, g, d):
    return tree.query(g, "dwithin", d)


if __name__ == "__main__":
    main()
