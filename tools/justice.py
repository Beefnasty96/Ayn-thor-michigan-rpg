#!/usr/bin/env python3
"""Describes every real police station, sheriff's office, jail and prison in Michigan, so that the game can build it like the real one.

  python3 -I tools/justice.py --packs "<app data>/Michigan 1-1/map4/packs" --out game/data/justice

Which ones there are is in justice_facts.py. The rest is measured here, the same way as for the hospitals (hospitals.py): which
building it is (Overture / OpenStreetMap), the wings that building is made of and how high they really are (USGS laser scans),
where people go in and where prisoners are driven in, what is in which wing, and for the prisons the fences, walls and gun towers.

The result has the same form as hospitals.json, so that game/scripts/hospital.gd can build it as another set, one file for each
region of 32 x 32 tiles, "{ri}_{rj}.json", by the site's own x, y0:
  {"sites": [{"n": name, "k": kind, see justice_facts.py ("x": a prison), "c": 1 if closed, "also": who else is in there,
     "l": [walls of the wings, walls of the towers], see Justice.LOOKS, "x", "y0", "main": the entrance, "er": the way in for police
     cars and prisoners (both [x, y, direction in degrees] or 0), "sign", "links": as for hospitals,
     "bld": [{"at", "tile", "n", "new", "main": 1, "r": what a prison's building is (letters of justice_facts.PRISONS),
        "w": [{"o", "z", "h", "f", "d", "u", "p": as for hospitals, "s": from floor to floor,
           "b": 1 if it is one block of cells from the floor to the roof (CellBlock)}]}],
     "fence": [[what: 0 chain-link with razor wire, 1 a wall, 2 the same fence with a second one inside it, x, y, ...], ...],
     "gates": [[x, y, degrees, width], ...] where a road goes through a fence, "guns": [[x, y, degrees], ...] gun towers,
     "yards": [[x, y, degrees, radius], ...] open places inside,
     "others": [x, y, ...] a point in each of the other buildings within the fences: sheds and stores, nobody's home}]}
"""
from __future__ import annotations

import argparse
import json
import math
import re
import shutil
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import shapely
import shapely.ops as so

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hospitals as ho  # noqa: E402
import justice_facts  # noqa: E402
import mcfatface as mf  # noqa: E402
import wings as wg  # noqa: E402
from build_tiles import TO_LL  # noqa: E402

TILE = 1000
REGION = 32
STOREY = 3.7                 # floor to floor where a wing has more than one, as in game/scripts/justice.gd
HOUSES = {"house", "detached", "semidetached_house", "residential", "terrace", "apartments", "static_caravan", "garage", "garages", "carport", "shed",
          "roof", "church", "chapel", "barn", "greenhouse", "school", "hotel", "farm_auxiliary", "cabin", "bungalow", "houseboat"}
OURS = re.compile(r"police|sheriff|public safety|state patrol|jail|correction|detention|law enforcement|justice|juvenile|youth|border patrol|troop|precinct", re.I)
TOWN = re.compile(r"city hall|municipal|township|village|town hall|civic|court|county|government", re.I)
NOT_OURS = re.compile(r"hospital|church|school|library|museum|apartment|\binn\b|hotel|bank\b|pharmacy|restaurant|market|post office", re.I)
CELLS = "CS"                 # letters of buildings with cells
RANK = "xjscyhmlapb"         # of two in one building the first is the one it is built as


def layers(cache: Path, stations, prisons):
    at = lambda list_: np.array([TO_LL.transform(*f["xy"]) for f in list_])  # noqa: E731
    out = []
    for chain, list_, wide in (("justice", stations, 0.0024), ("prison", prisons, 0.0085)):
        mf.NEAR_LAT = wide
        out.append(mf.cached(cache, "buildings", lambda: mf.near("buildings", "building", ["id", "geometry", "names", "class", "subtype", "height", "num_floors"], at(list_)), chain))
        mf.NEAR_LAT = max(wide, 0.0030)
        out.append(mf.cached(cache, "roads", lambda: mf.near("transportation", "segment", ["geometry", "names", "subtype", "class", "subclass", "width_rules",
                                                                                           "access_restrictions"], at(list_)), chain))
    mf.NEAR_LAT = 0.0085
    out.append(mf.cached(cache, "infra", lambda: mf.near("base", "infrastructure", ["geometry", "names", "class"], at(prisons)), "prison"))
    return out


# ------------------------------------------------------------------ which building it is

def whole(g):
    """The parts of a building worth having."""
    return [p for p in wg.parts(shapely.make_valid(g.simplify(0.25))) if p.area > 45]


def choose(f, rows, shapes, tree, taken):
    """The buildings of a station: [row numbers], the one with the entrance first. Empty: the map has none."""
    if f["use"]:
        return [int(tree.query_nearest(shapely.Point(q))[0]) for q in f["use"]]
    if f["new"]:
        return []
    pt = shapely.Point(f["xy"])
    best, score = None, 62.0
    for k in tree.query(pt, "dwithin", 75):
        r, g = rows[k], shapes[k]
        n = ho.name_of(r)
        if g.area < 45 or k in taken["hospital"]:
            continue
        s = g.distance(pt)
        s += 34 if r["class"] in HOUSES else 0
        s += 30 if NOT_OURS.search(n) and not OURS.search(n) else 0
        s -= 45 if OURS.search(n) or r["class"] in ("police", "prison") else 25 if TOWN.search(n) or r["class"] in ("civic", "government", "public", "townhall") else 0
        s += 22 if g.area < 110 else 0
        if s < score:
            best, score = int(k), s
    if best is None:
        return []
    out, body = [best], shapes[best]
    jail = f["kind"] in "jcsy"
    for k in tree.query(body, "dwithin", 130 if jail else 0.35):
        r, g, n = rows[k], shapes[k], ho.name_of(rows[k])
        if k == best or k in taken["hospital"] or g.area < 45 or r["class"] in HOUSES and r["class"] != "garage":
            continue
        on = g.distance(body) < 0.35 and not (NOT_OURS.search(n) or re.search(r"court|hall|library", n, re.I) and jail)
        if on or jail and g.area > 250 and (OURS.search(n) or r["class"] in ("prison", "police")):
            out.append(int(k))
    return out


# ------------------------------------------------------------------ one place

def entrance(f, near, free, where, out_b, polys, taken=None):
    """Where people go in, or (taken: the first one) where the cars go in: [point, degrees]."""
    if not free:
        return None
    pt = shapely.Point(f["xy"])
    street = near["street"]

    def score(w):
        i, a, b, n, o = w
        m = (a + b) / 2
        s = 0 if n > 5.2 else 16
        if not taken:
            s += min(street.distance(shapely.Point(m + o * 5)), 90) * 0.8 + 0.12 * polys[i].distance(pt)
            s += 25 if out_b[where[i][0]]["w"][where[i][1]].get("b") else 0
            e = street.interpolate(street.project(shapely.Point(m)))
            v = np.array([e.x, e.y]) - m
            s -= 12 * float(v @ o) / max(np.hypot(*v), 1.0)
        else:
            away = np.hypot(*(m - taken[0]))
            s += 40 if away < 14 else -min(away, 60) * 0.25
            t = np.array([math.cos(math.radians(taken[1])), math.sin(math.radians(taken[1]))])
            s += 18 * float(t @ o)                          # round the corner or behind
            s += 8 if n < 7.5 else 0
            s += min(near["drive"].distance(shapely.Point(m + o * 8)), 60) * 0.5
        if any(polys[j].distance(shapely.Point(m + o * 8)) < 3 for j in range(len(polys)) if j != i):
            s += 25
        return s

    fits = [w for w in free if w[3] > 4.2] or free
    i, a, b, n, o = min(fits, key=score)
    return [(a + b) / 2, round(math.degrees(math.atan2(o[1], o[0])), 1)]


def plan(job):
    try:
        return _plan(*job)
    except Exception as e:
        raise RuntimeError(f'{job[0]["name"]}: {e!r}') from e


def _plan(f, near, cache, packs):
    ho.STOREY = STOREY
    x0, y0 = map(round, f["xy"])
    prison = f["kind"] == "x"
    todo = [(row, p, role) for row, g, role in near["buildings"] for p in whole(g)]
    new = not todo
    if new:
        size = (16, 9) if f["kind"] == "p" else (22, 12)
        box = shapely.Polygon(f["new"]) if f["new"] else shapely.transform(shapely.box(-size[0], -size[1], size[0], size[1]), lambda c: c + np.array(f["xy"]))
        todo = [({"names": None, "class": "", "height": 4.6, "num_floors": 1}, box, "")]
    area = shapely.union_all([p for _, p, _ in todo]).buffer(12)
    scan = ho.raster(Path(cache) / "justice", f'{f["kind"]}_{x0}_{y0}', area)
    heights = wg.Heights(scan, [g for g in near["polygons"]]) if scan else None
    out_b, rings, where = [], [], []
    for row, p, role in todo:
        h0 = heights.of(p) if heights else None
        flat = h0 is None or h0 < 2.4 or new and not f.get("new")
        guess = (f.get("floors") or row["num_floors"] or 0) * STOREY + 0.8 or max(row["height"] or 0, 4.6)
        if prison and flat:
            guess = {"C": 5.6, "S": 5.6, "D": 5.2, "G": 8.0, "I": 8.0}.get(role, 5.2)
        c, ct = p.representative_point(), p.centroid
        k = len(out_b)
        out_b.append({"at": [round(c.x - x0, 1), round(c.y - y0, 1)], "tile": [int(ct.x // TILE), int(ct.y // TILE)],
                      "n": "" if prison else own_name(ho.name_of(row), f["name"]), "main": 1, "w": []})
        if role:
            out_b[k]["r"] = role
        if new:
            out_b[k]["new"] = 1
        # The barns with dormitories, the gyms and the factories are one room from wall to wall.
        ps = [p] if role in ("D", "G", "I", "W") and p.area / shapely.oriented_envelope(p).area > 0.72 else pieces(p, None if flat else heights)
        ps = [wg.without_fins(max(wg.parts(shapely.set_precision(w, 0.01)), key=lambda x: x.area)) for w in ps]
        for q, w in enumerate([part for w in ps for part in no_necks(w)]):
            h = guess if flat else heights.of(w) or h0
            h = max(h if h == h else h0, 3.4)
            r = ho.corners(w)
            rings.append(r if shapely.Polygon(r).exterior.is_ccw else r[::-1])
            out_b[k]["w"].append({"h": round(h, 1), "f": ho.floors(h), "p": heights.plant(w, h) if not flat and not role else None})
            where.append((k, q))
    rings = [np.round(r, 2) for r in ho.node(rings)]
    polys = [shapely.Polygon(r) for r in rings]
    tree = shapely.STRtree(polys)
    free, meet = [], {}
    for i, r in enumerate(rings):
        for a, b, n, o in ho.walls_of(r):
            if n < 0.3:
                continue
            other = [int(j) for j in tree.query(shapely.Point((a + b) / 2 + o * 0.3), "within") if j != i]
            if other:
                if i < other[0] and n > 2.6:
                    meet.setdefault((i, other[0]), []).append((n, a, b, o))
            elif not any(j != i for j in tree.query(shapely.Point((a + b) / 2 + o * 1.2), "within")):
                free.append((i, a, b, n, o))
    for i, (k, q) in enumerate(where):
        out_b[k]["w"][q]["d"] = ho.run_of(rings[i])
    links = []
    for (i, j), list_ in meet.items():
        n, a, b, o = max(list_, key=lambda s: s[0])
        links.append([*where[i], *where[j], *ho.place_link(rings, out_b, where, i, j, a, b, n, o)])
    blocks(f, out_b, rings, where, polys)
    if prison:
        gate = [i for i, (k, _) in enumerate(where) if out_b[k].get("r") in ("A", "M")] or [i for i, (k, _) in enumerate(where) if out_b[k].get("r") == "B"]
        first = min(gate, key=lambda i: polys[i].distance(shapely.Point(f["xy"])))
        same = {i for i in range(len(polys)) if where[i][0] == where[first][0]}
        front = [w for w in free if w[0] in same]
        main = entrance(f, near, [w for w in front if not near["inside"].contains(shapely.Point((w[1] + w[2]) / 2 + w[4] * 5))] or front, where, out_b, polys)
        er = None
    else:
        main = entrance(f, near, [w for w in free if not out_b[where[w[0]][0]]["w"][where[w[0]][1]].get("b")] or free, where, out_b, polys)
        er = entrance(f, near, free, where, out_b, polys, main) if main and f["kind"] in "jcsmpyb" and sum(p.area for p in polys) > 420 else None
        i = er and min(range(len(polys)), key=lambda i: polys[i].distance(shapely.Point(er[0])))
        if er and out_b[where[i][0]]["w"][where[i][1]].get("b"):
            er = None
    map_ = ho.Ground(Path(packs))
    ground = [map_.under(r) for r in rings]
    links = ho.levels(ground, out_b, where, links, main, er, polys, map_)
    links = one_floor(out_b, where, links, rings)
    units(f, out_b, where, polys, main, er)
    rel = lambda p: [round(float(p[0]) - x0, 2), round(float(p[1]) - y0, 2)]  # noqa: E731
    for i, (k, q) in enumerate(where):
        w = out_b[k]["w"][q]
        w["o"] = [v for xy in rings[i] for v in rel(xy)]
        w["p"] = [round(v, 1) for xy in w["p"][0] for v in rel(xy)] + [round(w["p"][1], 1)] if w["p"] else 0
    out = {"n": f["name"], "k": f["kind"], "c": int(bool(f["closed"])), "also": f["also"], "l": look(f, near), "x": x0, "y0": y0,
           "main": [*rel(main[0]), main[1]] if main else 0, "er": [*rel(er[0]), er[1]] if er else 0,
           "sign": near["sign"] and [*rel(near["sign"][:2]), near["sign"][2]], "links": [[*k[:4], *rel(k[4:6]), *k[6:]] for k in links], "bld": out_b}
    if prison:
        body = shapely.union_all(polys)
        let_in(near["fences"], near["gates"], body.buffer(0.4), shapely.union_all(near["roads"]) if near["roads"] else body.centroid)
        near["yards"] = yards(near["fences"], near["inside"], polys, near["roads"])
        out |= {"fence": [[kind, *(v for xy in line for v in rel(xy))] for kind, line in near["fences"]],
                "gates": [[*rel(g[:2]), *g[2:]] for g in near["gates"]], "guns": [[*rel(t[:2]), t[2]] for t in near["guns"]],
                "yards": [[*rel(t[:2]), *t[2:]] for t in near["yards"]],
                "others": [v for q in near["others"] for v in rel(q)]}
    if new and prison:
        raise ValueError(f'{f["name"]}: no buildings')
    out["scan"], out["new"] = bool(heights), new
    return out


def pieces(p, heights):
    """wings.wings(), also for the odd outline that shapely trips over."""
    for q in (p, p.simplify(0.6).buffer(0)):
        try:
            return wg.wings(max(wg.parts(q), key=lambda x: x.area), heights)
        except shapely.errors.GEOSException:
            pass
    return [p]


def no_necks(p):
    """The parts of a wing, if it is so narrow between them that nobody gets from one to the other. What is too narrow for a room goes."""
    parts = sorted((q for q in wg.parts(p.buffer(-0.5, join_style="mitre")) if q.area > 6), key=lambda q: -q.area)
    if len(parts) < 2:
        return [p]
    out, rest = [], p
    for q in parts:
        q = shapely.set_precision(q.buffer(0.52, join_style="mitre").intersection(rest), 0.01)
        q = max(wg.parts(q), key=lambda x: x.area, default=None)
        if q and q.area > 20 and not q.buffer(-1).is_empty and not q.buffer(-1.5).is_empty:
            out.append(wg.without_fins(q))
            rest = shapely.make_valid(rest - q.buffer(0.01))
    return out or [p]


def own_name(n, site):
    """A building's own sign, if it says something else than the place's."""
    if not n or n.lower() in site.lower() or site.lower() in n.lower() or len(n) > 42:
        return ""
    return n if OURS.search(n) or TOWN.search(n) else ""


def blocks(f, out_b, rings, where, polys):
    """Which wings are one block of cells from the floor to the roof."""
    prison = f["kind"] == "x"
    many = {}
    for i, (k, q) in enumerate(where):
        many.setdefault(k, []).append(i)
    for k, list_ in many.items():
        role = out_b[k].get("r", "")
        for i in list_:
            w = out_b[where[i][0]]["w"][where[i][1]]
            r = shapely.oriented_envelope(polys[i])
            c = np.array(r.exterior.coords)
            wide, long_ = sorted(np.hypot(*(c[a + 1] - c[a])) for a in (0, 1))
            fits = wide > 8.6 and long_ > 14 and polys[i].area / r.area > 0.78 and w["h"] > 4.7
            if role in CELLS and role:
                # A unit in the form of a Y: the short thick part has the officers, the showers and the day rooms.
                core = len(list_) > 1 and i == max(list_, key=lambda j: compact(polys[j]) - (0.5 if polys[j].area < 200 else 0))
                w["b"] = int(fits and not core)
            elif role == "B" and polys[i].area > 500 or role == "M" and polys[i].area > 380 and 11 < wide < 34:
                w["b"] = int(fits)
    if prison or f["kind"] not in "jcy":
        return
    # A county's jail: the wings away from the street are blocks of cells, for at most three fifths of it all.
    all_ = sum(p.area * out_b[where[i][0]]["w"][where[i][1]]["f"] for i, p in enumerate(polys))
    used = 0.0
    pt = shapely.Point(f["xy"])
    for i in sorted(range(len(polys)), key=lambda i: -polys[i].centroid.distance(pt)):
        w = out_b[where[i][0]]["w"][where[i][1]]
        r = shapely.oriented_envelope(polys[i])
        c = np.array(r.exterior.coords)
        wide, long_ = sorted(np.hypot(*(c[a + 1] - c[a])) for a in (0, 1))
        if len(polys) > 1 and wide > 9.5 and long_ > 14 and wide < 46 and 5.0 < w["h"] < 9.0 and polys[i].area / r.area > 0.72 and used + polys[i].area < all_ * 0.6:
            w["b"] = 1
            used += polys[i].area
    for k, q in where:
        out_b[k]["w"][q].setdefault("b", 0)


def compact(p):
    return 4 * math.pi * p.area / p.length ** 2


def one_floor(out_b, where, links, rings):
    """Blocks of cells and halls have one floor, up to the roof."""
    for i, (k, q) in enumerate(where):
        w, role = out_b[k]["w"][q], out_b[k].get("r", "")
        w["s"] = STOREY
        if w.pop("b", 0):
            w["b"] = w["f"] = 1
            w["s"] = round(max(w["h"] - 0.4, 3.0), 2)
        elif role in ("G", "I", "D", "W"):
            w["f"] = 1
            w["s"] = round(min(max(w["h"] - 0.45, 3.0), {"D": 3.6, "W": 6.0}.get(role, 7.6)), 2)
        elif w["f"] == 1:
            w["s"] = round(min(max(w["h"] - 0.4, 2.9), STOREY), 2)
    out = []
    for l in links:
        a, b = (out_b[l[p]]["w"][l[p + 1]] for p in (0, 2))
        n = min(l[9], a["f"] - l[7], b["f"] - l[8])
        if n > 0:
            out.append([*l[:9], n])
    return out


# ------------------------------------------------------------------ what is in which wing

POLICE = ["patrol", "holding", "detective", "evidence", "chief", "support", "dispatch", "training"]
UNITS = {"p": POLICE, "m": ["patrol", "holding", "chief", "evidence", "support", "detective", "training"], "b": ["patrol", "holding", "evidence", "support", "chief", "training"],
         "s": ["patrol", "dispatch", "detective", "holding", "evidence", "chief", "support", "training"], "h": ["chief", "offices", "dispatch", "detective", "lab", "training", "offices"],
         "a": ["training", "gym", "bunks", "chow", "offices", "training"], "l": ["lab", "evidence", "lab", "offices"],
         "j": ["patrol", "booking", "dispatch", "visiting", "detective", "kitchen", "evidence", "clinic", "chief", "laundry", "support"],
         "c": ["booking", "visiting", "kitchen", "clinic", "laundry", "programs"], "y": ["booking", "school", "visiting", "kitchen", "gym", "clinic"]}
MORE = {"p": ["patrol", "detective", "offices", "support"], "m": ["patrol", "offices"], "b": ["patrol", "offices"], "s": ["detective", "offices", "patrol"], "h": ["offices", "offices", "lab"],
        "a": ["bunks", "training"], "l": ["lab", "offices"], "j": ["pods", "pods", "pods", "programs"], "c": ["pods", "pods", "pods", "programs"], "y": ["pods", "school", "pods"]}
# What else is in a building that has a station in it.
HOSTS = {"college": ["school", "offices", "library", "school", "chow", "programs", "school", "offices"], "airport": ["offices", "chow", "offices", "control"]}
# A prison's buildings: what is on the ground floor in turn, and above.
INSIDE = {"A": (["control", "visiting", "offices", "chief"], ["offices", "training"]), "C": (["unit"], ["pods"]), "S": (["unit"], ["pods"]), "D": (["dorm"], ["dorm"]), "B": (["unit", "booking"], ["pods"]),
          "F": (["chow", "kitchen", "clinic", "school"], ["school", "offices"]), "G": (["gym"], ["gym"]), "E": (["school", "library", "programs"], ["school", "programs"]), "I": (["factory"], ["factory"]),
          "H": (["clinic", "clinic", "clinic"], ["clinic"]), "L": (["laundry"], ["laundry"]), "R": (["booking", "clinic", "offices"], ["pods"]), "T": (["chapel"], ["chapel"]), "W": (["store"], ["store"]),
          "M": (["control", "visiting", "kitchen", "chow", "clinic", "school", "library", "booking", "laundry", "programs", "chapel", "gym"], ["pods", "offices"])}


def units(f, out_b, where, polys, main, er):
    """What is on each floor of each wing, the same way as in a hospital: "u"."""
    near_ = lambda e: min(range(len(polys)), key=lambda i: polys[i].distance(shapely.Point(e[0]))) if e else -1  # noqa: E731
    im, ie = near_(main), near_(er)
    at = shapely.Point(main[0]) if main else shapely.Point(f["xy"])
    kind = f["kind"]
    wing = lambda i: out_b[where[i][0]]["w"][where[i][1]]  # noqa: E731
    for i in range(len(polys)):
        wing(i)["u"] = [[] for _ in range(min(wing(i)["f"], 12))]
        if wing(i).get("b"):
            wing(i)["u"] = [["seg" if out_b[where[i][0]].get("r") == "S" else "block"]]
    if kind == "x":
        seen = {}
        for i in sorted(range(len(polys)), key=lambda i: (polys[i].distance(at), -polys[i].area)):
            role = out_b[where[i][0]]["r"]
            if wing(i).get("b"):
                continue
            first, above = INSIDE[role]
            for z, u in enumerate(wing(i)["u"]):
                if i == im and z == 0:
                    u.append("lobby")
                room = max(1, min(4, round(polys[i].area / 420))) if role in "AFEMR" and z == 0 else 1
                for _ in range(room):
                    n = seen[role, z > 0] = seen.get((role, z > 0), -1) + 1
                    list_ = first if z == 0 else above
                    u.append(list_[n % len(list_)])
    else:
        slots = []
        for i in range(len(polys)):
            if not wing(i).get("b"):
                slots += [(z, 0 if i == im else 1 + polys[i].distance(at), i, r) for z in range(len(wing(i)["u"])) for r in range(max(1, min(4, round(polys[i].area / 260))))]
        slots.sort()
        if im >= 0 and not wing(im).get("b"):
            wing(im)["u"][0].append("lobby")
        if er and not wing(ie).get("b"):
            wing(ie)["u"][0].append("garage")
        first = list(UNITS[kind]) if not f.get("in") else ["patrol", "holding"]
        if f.get("hall"):
            first = ["hall", "patrol", "council", "holding", "hall", *first[2:]]
        if f.get("fire"):
            first.insert(1, "fire")
        if f.get("in"):
            more = HOSTS[f["in"]]
        elif any(wing(i).get("b") for i in range(len(polys))) and kind in "jcy":
            more = ["programs", "offices", "clinic"]
        else:
            more = MORE[kind] if not f.get("hall") else ["hall", "offices"]
            if kind in "jcy" and len(slots) < 9:
                first = [*first[:2], "pods", *first[2:3], "pods", *first[3:]]
        # Little room: what matters most comes together.
        n = 0
        for z, _, i, r in slots:
            if i == im and z == 0 and r == 0 and polys[i].area > 520:
                continue
            wing(i)["u"][z].append(first[n] if n < len(first) else more[(n - len(first)) % len(more)])
            n += 1
        left = first[n:]
        want = {"p": 4, "m": 5, "s": 5, "j": 6, "b": 4}.get(kind, 3)
        low = [q for q in slots if q[0] == 0] or slots
        for q, u in enumerate(left[:max(0, want - n)] if low else []):
            z, _, i, _ = low[q % len(low)]
            if len(wing(i)["u"][z]) < 5:
                wing(i)["u"][z].append(u)
    for b in out_b:
        for w in b["w"]:
            w["u"] = [",".join(dict.fromkeys(u)) or "offices" for u in w["u"]]


LOOK = {"p": ["red", "brown", "tan", "stone", "block"], "m": ["tan", "brown", "tan"], "h": ["white", "glass"], "a": ["tan", "tan"], "l": ["tan", "white"], "s": ["red", "tan", "brown", "block"],
        "j": ["tan", "block", "red", "panel"], "c": ["panel", "block", "tan"], "y": ["brown", "red", "tan"], "b": ["panel", "tan"]}
PRISON_LOOK = {"Marquette": "sandstone", "Michigan Reformatory": "oldred", "Egeler": "oldred", "Milan": "oldred", "Handlon": "red", "Riverside": "oldred", "Newberry": "oldred", "Parnall": "oldred"}


def look(f, near):
    """Colours of the walls. (Nobody lists them; the oldest prisons are as they are known, the others by chance.)"""
    if f["kind"] == "x":
        a = next((v for k, v in PRISON_LOOK.items() if k in f["name"]), "block" if hash_(f["name"]) % 3 else "tan")
    elif re.search("Detroit Police", f["name"]):
        a = "brown"
    else:
        list_ = LOOK[f["kind"]]
        a = list_[hash_(f["name"]) % len(list_)]
    return [a, a]


def hash_(s):
    n = 7
    for c in s:
        n = (n * 31 + ord(c)) % 1000003
    return n


# ------------------------------------------------------------------ a prison's fences

def fences(f, lines, roads, polys):
    """[[kind, points], ...], gates where the drives go through, and whether each prison is inside: the ground within its fences."""
    out = [[1, q] for q in f["walls"]] + [[2, q] for q in f["fences"]]
    if f["box"]:
        box = shapely.box(*f["box"])
        for line, what in lines:
            if box.covers(line.centroid) and 8 < line.length < 2700:
                out.append([1 if what == "wall" and line.length > 60 else 0, list(line.simplify(0.4).coords)])
    keep, body = [], shapely.union_all(polys).buffer(0.4)
    for kind, q in out:
        rest = shapely.LineString(q).difference(body)
        for p in getattr(rest, "geoms", [rest]):
            if p.length > 3:
                keep.append([kind, list(p.coords)])
    # Nobody gets through between the end of a fence and the wall or the fence it is meant to end at.
    for n, (kind, q) in enumerate(keep):
        if math.dist(q[0], q[-1]) > 0.1:
            rest = shapely.union_all([body.buffer(-0.35), *(shapely.LineString(o) for m, (_, o) in enumerate(keep) if m != n)])
            for end in (0, -1):
                to = so.nearest_points(rest, shapely.Point(q[end]))[0]
                if 0.02 < to.distance(shapely.Point(q[end])) < 5:
                    q.insert(0 if end == 0 else len(q), (to.x, to.y))
    keep = [[kind, [(round(x, 2), round(y, 2)) for x, y in q]] for kind, q in keep]
    loops = [shapely.Polygon(q) for _, q in out if len(q) > 3 and np.hypot(q[0][0] - q[-1][0], q[0][1] - q[-1][1]) < 90]
    hull = [p for q in loops for p in wg.parts(shapely.make_valid(q))]
    inside = shapely.union_all(hull) if hull else shapely.union_all(polys).convex_hull
    gates = []
    for kind, q in keep:
        line = shapely.LineString(q)
        for r in roads:
            hit = r.intersection(line)
            for p in getattr(hit, "geoms", [hit]):
                if p.geom_type != "Point" or p.is_empty or any(math.hypot(p.x - g[0], p.y - g[1]) < 6 for g in gates):
                    continue
                s = line.project(p)
                a, b = line.interpolate(max(s - 1, 0)), line.interpolate(min(s + 1, line.length))
                if min(s, line.length - s) > 3.6:
                    gates.append([p.x, p.y, round(math.degrees(math.atan2(b.y - a.y, b.x - a.x)), 1), 5.6])
    return keep, gates, inside


def let_in(keep, gates, body, roads):
    """More gates, so that one can get from outside to every piece of ground between fences and buildings: nobody climbs over razor wire."""
    lines = [shapely.LineString(q) for _, q in keep]
    if not lines:
        return
    world = shapely.union_all([shapely.Polygon(p.exterior) for p in wg.parts(shapely.union_all([body, *lines]).buffer(30))])
    holes = shapely.union_all([shapely.Point(g[:2]).buffer(g[3] / 2) for g in gates]) if gates else shapely.Point()
    parts = [p for p in wg.parts(world - body - (shapely.union_all(lines) - holes).buffer(0.5)) if p.area > 60]
    reached = {k for k, p in enumerate(parts) if p.distance(world.boundary) < 0.01}
    tree, ways = shapely.STRtree(parts), []
    for line in lines:
        s = np.arange(2.0, line.length - 1.9, 3.0)
        at, a, b = (shapely.get_coordinates(line.interpolate(t)) for t in (s, s - 1, s + 1))
        e = b - a
        n = np.stack([-e[:, 1], e[:, 0]], 1) / 2 * 1.4
        side = []
        for q in (at + n, at - n):
            hit = np.full(len(q), -1)
            k, part = tree.query(shapely.points(q), "within")
            hit[k] = part
            side.append(hit)
        far = shapely.distance(shapely.points(at), roads)
        for k in range(len(s)):
            if side[0][k] >= 0 and side[1][k] >= 0 and side[0][k] != side[1][k] and np.hypot(*e[k]) > 1.99:
                big = min(parts[side[0][k]].area, parts[side[1][k]].area) > 2500
                wide = 5.6 if big and min(s[k], line.length - s[k]) > 3.6 else 1.3
                ways.append((far[k] + (40 if big and wide < 5 else 0), int(side[0][k]), int(side[1][k]), [*map(float, at[k]), round(math.degrees(math.atan2(e[k][1], e[k][0])), 1), wide]))
    ways.sort(key=lambda w: w[0])
    while True:
        way = next((w for w in ways if (w[1] in reached) != (w[2] in reached)), None)
        if way is None:
            break
        reached |= {way[1], way[2]}
        gates.append(way[3])
    left = sum(p.area for k, p in enumerate(parts) if k not in reached)
    if left > 0:
        print(f"   {left:.0f} m2 behind fences without a gate", file=sys.stderr)


def yards(keep, inside, polys, roads):
    """[[x, y, degrees, radius], ...]: up to two open places within a prison's fences, where people go for some air."""
    if not keep:
        return []
    free = inside - shapely.union_all(polys).buffer(5) - shapely.union_all([shapely.LineString(q) for _, q in keep]).buffer(7)
    if roads:
        free -= shapely.union_all(roads).buffer(6)
    out = []
    while len(out) < 2 and not free.is_empty:
        c = shapely.maximum_inscribed_circle(free, 0.5)
        if c.length < 15:
            break
        x, y = c.coords[0]
        wall = min(polys, key=lambda p: p.distance(shapely.Point(x, y))).minimum_rotated_rectangle.exterior.coords
        a, b = max(zip(wall, wall[1:]), key=lambda e: math.dist(*e))
        out.append([x, y, round(math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])), 1), round(min(c.length, 60.0), 1)])
        free -= shapely.Point(x, y).buffer(max(c.length, 45) + 20)
    return out


# ------------------------------------------------------------------ all of them

# These sit in the terminal of an airport, which is one of its own (tools/airports.py).
IN_TERMINALS = ("Capital Region Airport Authority Police", "Bishop International Airport Public Safety")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", help="part of a name: nothing is written, one line of data for each")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    stations, prisons = justice_facts.sites(), justice_facts.prisons()
    stations = [f for f in stations if f["name"] not in IN_TERMINALS]
    for f in stations:
        f["xy"] = f["use"][0] if f["use"] else f["xy"]
    b, r, pb, pr, pi = layers(a.cache, stations, prisons)
    mf.log(f"{b.num_rows} buildings around {len(stations)} stations and jails, {pb.num_rows} around {len(prisons)} prisons")
    hospitals = [shapely.Point(h["x"] + x["at"][0], h["y0"] + x["at"][1])
                 for h in json.loads((Path(__file__).resolve().parent.parent / "game/data/hospitals.json").read_text())["hospitals"] for x in h["bld"]]
    jobs = []
    used = {}
    for list_, bt, rt in ((sorted(stations, key=lambda f: (RANK.index(f["kind"]), bool(f.get("hall")))), b, r), (prisons, pb, pr)):
        g, rows = ho.shapes(bt), bt.drop(["geometry"]).to_pylist()
        tree = shapely.STRtree(g)
        town = mf.Town(bt, rt, [])
        taken = {"hospital": {int(k) for p in hospitals for k in tree.query(p, "within")}}
        ways = [x for x in rt.to_pylist() if x["subtype"] == "road" and x["class"] not in ("footway", "path", "steps", "cycleway", "bridleway")]
        fence = [(p if p.geom_type == "LineString" else shapely.LineString(p.exterior.coords), x["class"]) for q, x in zip(ho.shapes(pi), pi.drop(["geometry"]).to_pylist())
                 if x["class"] in ("fence", "wall") for p in getattr(q, "geoms", [q]) if p.geom_type in ("LineString", "Polygon")]
        for f in list_:
            pt = shapely.Point(f["xy"])
            if f["kind"] == "x":
                mine = [(int(tree.query_nearest(shapely.Point(q))[0]), role) for role, q in f["bld"]]
                mine = list(dict(mine).items())
            else:
                mine = [(k, "") for k in choose(f, rows, g, tree, taken)]
                own = mine and used.get(rows[mine[0][0]]["id"])
                if own:                         # two in one building
                    own["also"] = "; ".join(x for x in (own["also"], f["name"]) if x)
                    for what in ("hall", "fire"):
                        if f.get(what):
                            own[what] = 1
                    continue
                mine = [m for m in mine if rows[m[0]]["id"] not in used]
            for k, _ in mine:
                used[rows[k]["id"]] = f
            body = shapely.union_all([g[k] for k, _ in mine]) if mine else pt.buffer(15)
            close = [int(k) for k in town.road_tree.query(body, "dwithin", 160)]
            named = re.sub(r"^\S+\s+(?:[NSEW]\s+)?|\s+(St|Ave|Rd|Dr|Blvd|Hwy|Ln|Ct|Way|Pkwy|Pl)\b.*$", "", f["address"]).lower()
            street = [town.lines[k] for k in close if named and named in ho.name_of(ways[k]).lower()]
            street = street or [town.lines[k] for k in close if ways[k]["class"] not in ("service", "track", "unknown")] or [town.lines[k] for k in close] or [pt.buffer(1).exterior]
            near = {"buildings": [(rows[k], g[k], role) for k, role in mine], "polygons": [g[int(k)] for k in tree.query(body.buffer(25))],
                    "street": shapely.MultiLineString(street), "drive": shapely.MultiLineString([town.lines[k] for k in close] or street), "sign": town.sign(body.convex_hull, -1, 300.0)}
            if f["kind"] == "x":
                near["fences"], near["gates"], near["inside"] = fences(f, fence, [town.lines[k] for k in close], [g[k] for k, _ in mine])
                near["roads"] = [town.lines[k] for k in close]
                near["others"] = [g[int(k)].representative_point().coords[0] for k in tree.query(near["inside"], "intersects")
                                  if rows[int(k)]["id"] not in used and near["inside"].contains(g[int(k)].representative_point())]
                c = body.centroid
                near["guns"] = [[x, y, round(math.degrees(math.atan2(c.y - y, c.x - x)), 1)] for x, y in f["towers"]]
            if not a.only or a.only.lower() in f["name"].lower():
                jobs.append((f, near, str(a.cache), str(a.packs)))
    mf.log(f"{len(jobs)} to plan")
    jobs.sort(key=lambda j: -sum(g.area for _, g, _ in j[1]["buildings"]))
    with ProcessPoolExecutor(a.jobs) as ex:
        out = list(ex.map(plan, jobs, chunksize=1 if a.only else 4))
    for f in out:
        n = [w for x in f["bld"] for w in x["w"]]
        if f["k"] in "xjcy" or f["new"] or not f["scan"] or a.only or max(w["f"] for w in n) > 4:
            mf.log(f'{f["k"]} {f["n"]}: {len(f["bld"])} buildings, {len(n)} wings, {sum(w.get("b", 0) for w in n)} blocks, up to {max(w["f"] for w in n)} floors'
                   f'{"" if f["scan"] else ", NOT SCANNED"}{", NEW BUILDING" if f["new"] else ""}')
        del f["scan"], f["new"]
    if a.only:
        print("\n".join(json.dumps(f, separators=(",", ":"), ensure_ascii=False) for f in out))
        return
    regions = {}
    for f in sorted(out, key=lambda f: (f["x"], f["y0"])):
        regions.setdefault((f["x"] // TILE // REGION, f["y0"] // TILE // REGION), []).append(f)
    shutil.rmtree(a.out, ignore_errors=True)
    a.out.mkdir(parents=True)
    for (i, j), list_ in regions.items():
        (a.out / f"{i}_{j}.json").write_text('{"sites": [\n' + ",\n".join(json.dumps(f, separators=(",", ":"), ensure_ascii=False) for f in list_) + "\n]}\n")
    mf.log(f"{len(out)} sites in {len(regions)} files, {sum(len(f['bld']) for f in out)} buildings, {sum(len(b['w']) for f in out for b in f['bld'])} wings")


if __name__ == "__main__":
    main()
