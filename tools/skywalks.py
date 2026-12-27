#!/usr/bin/env python3
"""Skywalks over streets, and the real shape of tall buildings: game/data/skywalks.json.

    python3 -I tools/skywalks.py --cache DIR [--packs DIR] [--jobs 8]

The map has every building as one outline that goes from the ground to one height. That goes wrong in two ways:
  * A skywalk between two buildings stands on the street like a house. Here every building that a street, a railway or a
    service road runs through is looked up in the USGS's laser scans (lidar.py): with a flat roof well above the street and
    laser points on the street below it, it is a skywalk.
  * A whole block has the height of its tower (or a tower that of its low part). Large buildings over HIGH meters and those a
    skywalk leads to are cut into their towers and low parts (wings.py).

Reads the finished map packs, one by one (missing ones are downloaded and deleted again); what it finds is kept in --cache.
The game (skywalks.gd) puts it in the place of the map's buildings.
  {"tiles": {"i_j": [{"at": [u, v] in the building it replaces, "decks": [{"o": outline, "z0": underside, "z1": roof, "k": "walk",
   "plain" (no windows) or "canopy"}], "new": [{"o": outline, "t": roof}],
   "ways": [[piece, piece, u, v, width] openings between two of "new", for towers that have no wall at the street]}, ...]}}, in the coordinates of the tile (build_tiles.py)."""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import zipfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import shapely
from shapely.geometry import LineString, Point, Polygon

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lidar  # noqa: E402
import wings as wg  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
PACKS = "https://github.com/Beefnasty96/Ayn-thor-michigan-rpg/releases/download/map-data-v4/"
STREET = {"motorway", "trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street"}
SMALL = {"service", "unknown", "rail"}
NOT_ONE = {"roof", "carport", "gas_station", "greenhouse"}
BLANK = {"silo", "storage_tank", "tank", "water_tower", "transformer_tower", "parking", "roof"}
HIGH = 38.0            # meters: from here on large buildings are cut into towers
LARGE = 2400.0         # m2
MOST = 60000.0         # m2 of all floors together: larger pieces stay apart also if they are of one height
CLEAR = 4.4            # meters between street and skywalk, at least
# Streets that run through a building, seen in the scans and checked by hand: (tile, number of the building).
THROUGH = {(739, 201, 598), (742, 202, 153), (645, 341, 56), (533, 264, 85), (728, 225, 442), (305, 733, 64), (718, 189, 8), (306, 732, 203)}
# Roofs over border crossings and the like.
CANOPY = {(625, 661, 5), (790, 278, 627), (790, 278, 605), (790, 278, 603)}
_scans = None


# ------------------------------------------------------------------ the map

def polygon(b):
    o = np.array(b["o"]).reshape(-1, 2)
    if len(o) < 3:
        return Polygon()
    p = Polygon(o, [np.array(h).reshape(-1, 2) for h in b["i"] if len(h) >= 6])
    return p if p.is_valid else p.buffer(0)


def look(path):
    """What there is to measure in a map pack."""
    out = []
    with zipfile.ZipFile(path) as z:
        for n in z.namelist():
            if not n.startswith("tiles/") or not n.endswith(".json"):
                continue
            t = json.loads(z.read(n))
            blds = t.get("buildings") or []
            if not blds:
                continue
            i, j = map(int, n[6:-5].split("_"))
            polys = [polygon(b) for b in blds]
            tree = shapely.STRtree(polys)
            hits = {}
            for r in t["roads"]:
                p = np.array(r["p"]).reshape(-1, 3)
                if r["c"] not in STREET | SMALL or r.get("br") or len(p) < 2:
                    continue
                line = LineString(p[:, :2])
                for k in tree.query(line, "intersects"):
                    if line.intersection(polys[k]).length >= 1.5 and blds[k]["c"] not in NOT_ONE:
                        hits.setdefault(int(k), []).append({"c": r["c"], "w": r["w"], "p": r["p"]})
            slim = lambda b: {a: v for a, v in b.items() if a != "r"}  # noqa: E731
            for k, roads in hits.items():
                e = np.array(polys[k].minimum_rotated_rectangle.exterior.coords) if polys[k].area > 6 else None
                if e is None:
                    continue
                short, long = sorted([np.hypot(*(e[1] - e[0])), np.hypot(*(e[2] - e[1]))])
                near = [int(m) for m in tree.query(polys[k].buffer(2.5), "intersects") if m != k and polys[m].area > 30]
                key = (i, j, k)
                if key not in THROUGH | CANOPY and not (short < 14 and long < 140 and (len(near) > 1 or near and long / short > 1.8)):
                    continue
                out.append({"tile": [i, j], "bi": k, "b": slim(blds[k]), "wide": short, "long": long, "roads": roads,
                            "near": [{"bi": m, "b": slim(blds[m])} for m in near]})
            for k, b in enumerate(blds):
                if b["t"] - b["b"] > HIGH and polys[k].area > LARGE and b["c"] not in BLANK:
                    out.append({"tile": [i, j], "bi": k, "b": slim(b), "tall": 1})
    return out


def find(job):
    name, cache, packs = job
    dst = cache / "found" / (name + ".json")
    if not dst.exists():
        dst.parent.mkdir(parents=True, exist_ok=True)
        own = packs / name if packs else None
        path = own if own and own.exists() else cache / name
        if path != own:
            subprocess.run(["curl", "-sfL", "--retry", "4", "-o", path, PACKS + name], check=True)
        dst.write_text(json.dumps(look(path)))
        if path != own:
            path.unlink()
    return json.loads(dst.read_text())


# ------------------------------------------------------------------ the scans

def world(tile, p):
    """From a tile's coordinates to EPSG:3078, or back: both ways are the same but for the offset."""
    return shapely.transform(p, lambda c: np.c_[tile[0] * 1000 + c[:, 0], (tile[1] + 1) * 1000 - c[:, 1]])


def local(tile, p):
    c = np.array(p.exterior.coords)[:-1]
    c = np.c_[c[:, 0] - tile[0] * 1000, (tile[1] + 1) * 1000 - c[:, 1]]
    return [round(float(v), 2) for v in c.ravel()]


def scans():
    global _scans
    _scans = _scans or lidar.Scans()
    return _scans


def measure(job):
    c, cache = job
    dst = cache / "measured" / ("%d_%d_%d%s.json" % (*c["tile"], c["bi"], "t" if "tall" in c else ""))
    if not dst.exists():
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_text(json.dumps(towers(c["tile"], c["b"]) if "tall" in c else deck(c)))
    return json.loads(dst.read_text())


def deck(c):
    """The skywalk that a building really is, or None."""
    key = (*c["tile"], c["bi"])
    g = world(c["tile"], polygon(c["b"]))
    lines = [world(c["tile"], LineString(np.array(r["p"]).reshape(-1, 3)[:, :2])).buffer(r["w"] / 2) for r in c["roads"]]
    road = shapely.union_all(lines)
    rest = []
    if key in THROUGH:
        strip = shapely.union_all([s.buffer(1.4) for s in lines])
        rest = [p for p in wg.parts(g.difference(strip)) if p.area > 25]
        part = max(wg.parts(g.intersection(strip)), key=lambda p: p.area)
    else:
        part = g
    name, p = scans().points(part.buffer(10), 0.6)
    if name is None:
        return None
    inner = part.buffer(-0.7) if part.buffer(-0.7).area > 8 else part
    z = p[shapely.contains_xy(inner, p[:, 0], p[:, 1]), 2]
    beside = p[shapely.contains_xy(road.intersection(part.buffer(15)).difference(g.buffer(1)), p[:, 0], p[:, 1]), 2]
    ground = np.percentile(beside, 15) if len(beside) > 5 else np.percentile(p[p[:, 3] == lidar.GROUND, 2], 30)
    up, below = z[z > ground + 2.2], int((z < ground + 1.2).sum())
    if len(up) < 25:
        return None
    q = dict(zip((2, 5, 10, 25, 50, 75, 95), np.percentile(up, (2, 5, 10, 25, 50, 75, 95)) - ground))
    if key not in THROUGH | CANOPY:
        if q[50] < 5.4 or not (q[50] - q[10] < 1.1 or q[75] - q[25] < 0.7):
            return None                       # not a flat roof, or too low for anything to pass under it
        if below < 2 and len(c["near"]) < 2 or len(c["near"]) < 2 and c["wide"] > 6.5:
            return None
        if len(c["near"]) > 1 and c["long"] / c["wide"] < 1.25 and c["wide"] > 7:
            return None
    # The street as the game has it.
    pts = np.vstack([np.array(r["p"]).reshape(-1, 3) for r in c["roads"]])
    centre = polygon(c["b"]).centroid
    street = pts[np.argmin(np.hypot(pts[:, 0] - centre.x, pts[:, 1] - centre.y)), 2]
    z1 = max(street + q[50 if q[75] - q[50] > 3 else 75], street + CLEAR + 2.7)
    kind = "canopy" if key in CANOPY else "plain" if "industrial" in [c["b"]["c"], *[m["b"]["c"] for m in c["near"]]] else "walk"
    z0 = z1 - 1.0 if kind == "canopy" else max(z1 - 3.8, street + CLEAR)
    out = {"decks": [{"o": local(c["tile"], shapely.set_precision(part.simplify(0.1), 0.01)), "z0": round(z0, 2), "z1": round(z1, 2), "k": kind}],
           "new": [{"o": local(c["tile"], shapely.set_precision(r, 0.01)), "t": round(z1, 2)} for r in rest], "over": round(float(q[50]), 1)}
    if kind == "walk" and not rest:
        out["ends"] = [e for m in c["near"] if m["b"]["c"] != "parking" and (e := towers(c["tile"], m["b"], z1))]
    return out


def towers(tile, b, least=-1e9):
    """The towers and low parts of a building, if it isn't one block of the height it has. `least`: a skywalk's roof."""
    g = world(tile, polygon(b))
    if g.geom_type != "Polygon" or g.area < 60:
        return None
    scan = scans().raster(g.buffer(15))
    if scan is None:
        return None
    heights = wg.Heights(scan, [g])
    now = b["t"] - b["b"] - 0.3
    pieces = [g] if g.interiors and g.area < LARGE else wg.wings(g, heights)
    pieces = [wg.without_fins(max(wg.parts(shapely.set_precision(p, 0.01)), key=lambda x: x.area)) for p in pieces]
    tops = [max(heights.of(p) or now, 3.4) for p in pieces]
    # wings() also cuts up what is only large: together again, up to a point.
    while True:
        best = None
        for i in range(len(pieces)):
            for j in range(i + 1, len(pieces)):
                p, q = pieces[i], pieces[j]
                if abs(tops[i] - tops[j]) > 3.2 or (p.area + q.area) * max(tops[i], tops[j]) / 3.3 > MOST or wg._touch(p, q) < 4:
                    continue
                u = wg._join(p, q)
                if not u.interiors and u.area > p.area + q.area - 3 and (best is None or abs(tops[i] - tops[j]) < best[0]):
                    best = (abs(tops[i] - tops[j]), i, j, u)
        if best is None:
            break
        _, i, j, u = best
        a, c = pieces[i].area, pieces[j].area
        pieces[i], tops[i] = u, (tops[i] * a + tops[j] * c) / (a + c)
        del pieces[j], tops[j]
    if max(tops) < 0.6 * now and now > HIGH and max(tops) < 12:
        return None                           # not there yet when it was scanned
    if len(pieces) == 1 and abs(tops[0] - now) < 2.5 and b["t"] >= least - 0.5:
        return None
    base = b["b"] + 0.3
    c = polygon(b).representative_point()
    return {"at": [round(c.x, 1), round(c.y, 1)], "new": [{"o": local(tile, p), "t": round(base + h, 2)} for p, h in zip(pieces, tops)]}


def openings(new):
    """Towers with other pieces on all sides have no door: [[piece, piece, u, v, width], ...], openings that lead out of them."""
    polys = [Polygon(np.array(n["o"]).reshape(-1, 2)) for n in new]
    edges = [list(zip(c, np.roll(c, -1, axis=0))) for c in (np.array(n["o"]).reshape(-1, 2) for n in new)]

    def free(k):
        rest = p.exterior.difference(shapely.union_all([q for j, q in enumerate(polys) if j != k]).buffer(0.3)) if len(polys) > 1 else p.exterior
        return max((g.length for g in getattr(rest, "geoms", [rest])), default=0) > 2.5

    out, open_ = [], set()
    for k, p in enumerate(polys):
        if free(k):
            open_.add(k)
    while True:
        best = None
        for a in set(range(len(polys))) - open_:
            for b in open_:
                if polys[a].distance(polys[b]) > 0.1:
                    continue
                for a0, a1 in edges[a]:
                    e = (a1 - a0) / max(np.hypot(*(a1 - a0)), 1e-6)
                    for b0, b1 in edges[b]:
                        off = [abs(e[0] * (x - a0)[1] - e[1] * (x - a0)[0]) for x in (b0, b1)]
                        if max(off) > 0.08:
                            continue
                        s = sorted([np.dot(b0 - a0, e), np.dot(b1 - a0, e)])
                        lo, hi = max(s[0], 0), min(s[1], np.dot(a1 - a0, e))
                        if hi - lo > 1.8 and (best is None or hi - lo > best[0]):
                            best = (hi - lo, a, b, a0 + e * (lo + hi) / 2)
        if best is None:
            break
        long, a, b, at = best
        out.append([a, b, round(float(at[0]), 2), round(float(at[1]), 2), round(min(2.4, long - 0.6), 2)])
        open_.add(a)
    if len(open_) < len(polys):
        print("no way into", len(polys) - len(open_), "pieces at", new[0]["o"][:2])
    return out


# ------------------------------------------------------------------ all together

def main():
    a = argparse.ArgumentParser()
    a.add_argument("--cache", type=Path, required=True)
    a.add_argument("--packs", type=Path)
    a.add_argument("--jobs", type=int, default=8)
    a = a.parse_args()
    a.cache.mkdir(parents=True, exist_ok=True)
    index = a.cache / "index.json"
    if not index.exists():
        subprocess.run(["curl", "-sfL", "-o", index, PACKS + "index.json"], check=True)
    names = [p["file"] for p in sorted(json.loads(index.read_text())["packs"], key=lambda p: -p["bytes"])]
    # Hospitals have their own wings (hospitals.py).
    wards = {}
    for h in json.loads((ROOT / "game/data/hospitals.json").read_text())["hospitals"]:
        for b in h["bld"]:
            wards.setdefault(tuple(b["tile"]), []).append(Point(h["x"] + b["at"][0] - b["tile"][0] * 1000, (b["tile"][1] + 1) * 1000 - h["y0"] - b["at"][1]))
    with ProcessPoolExecutor(a.jobs) as ex:
        todo = [c for found in ex.map(find, [(n, a.cache, a.packs) for n in names]) for c in found]
        ward = lambda tile, b: any(polygon(b).distance(p) < 1.0 for p in wards.get(tuple(tile), []))  # noqa: E731
        todo = [c for c in todo if not ward(c["tile"], c["b"])]
        print(len(todo), "to measure", flush=True)
        done = list(ex.map(measure, [(c, a.cache) for c in todo], chunksize=1))
    tiles = {}
    walks = cut = 0
    seen = set()
    for c, m in sorted(zip(todo, done), key=lambda e: "tall" in e[0]):
        if not m:
            continue
        here = tiles.setdefault("%d_%d" % tuple(c["tile"]), [])
        if "decks" in m:
            walks += 1
            q = polygon(c["b"]).representative_point()
            here.append({"at": [round(q.x, 1), round(q.y, 1)], "decks": m["decks"], "new": m["new"]})
            print(c["tile"], c["bi"], m["decks"][0]["k"], "roof %.1f m over the street, %.1f x %.1f m" % (m["over"], c["wide"], c["long"]))
        for e, b in [(m, c["b"])] if "tall" in c else [(e, None) for e in m.get("ends", [])]:
            at = (*c["tile"], *e["at"])
            if at in seen or ward(c["tile"], {"o": e["new"][0]["o"], "i": []}) or b is None and any(ward(c["tile"], {"o": n["o"], "i": []}) for n in e["new"]):
                continue
            seen.add(at)
            cut += 1
            here.append({"at": e["at"], "decks": [], "new": e["new"]})
            if ways := openings(e["new"]):
                here[-1]["ways"] = ways
    tiles = {k: v for k, v in sorted(tiles.items()) if v}
    path = ROOT / "game/data/skywalks.json"
    path.write_text(json.dumps({"tiles": tiles}, separators=(",", ":")) + "\n")
    print(f"{walks} skywalks, {cut} buildings with new heights, {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
