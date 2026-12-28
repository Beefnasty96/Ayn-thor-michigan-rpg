#!/usr/bin/env python3
"""Stadiums, arenas and ballparks: game/data/stadiums.json out of stadium_facts.py and the USGS's laser scans.

    python3 tools/stadiums.py pull CACHE [keys]     fetch the scans, the outlines of the fields and the map packs
    python3 tools/stadiums.py build CACHE [keys]    measure, lay out the rooms, write the file (and CACHE/look/*.png)

The game (stadium.gd and what belongs to it) builds everything from this file. For each place, in meters east and north of "at":
  "stands"  rows of seats between a front and a back line: "p" per station [front x, y, back x, y, z at 0, 1/4, 1/2, 3/4 and all
            of the way back]; "n" rows; "seat", "base", "roof"; "gaps": ways in from below [station, first row, row after, z]
  "fields"  "k"ind, middle, direction, size; "pad": the level ground round it with its height
  "cut"     where the map's ground goes: everything inside is built here
  "rooms"   under the seats and in the arenas, see rooms()
  "hall"    walls and roof of an arena; "houses", "boxes" (press boxes), "boards", "lights", "fence"."""
from __future__ import annotations

import contextlib
import io
import json
import math
import sys
import traceback
import zipfile
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path

import numpy as np
import shapely
from pyproj import Transformer
from shapely import affinity
from shapely.geometry import LineString, MultiPolygon, Point, Polygon
from shapely.ops import unary_union

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stadium_facts import VENUES, rounded  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "game/data/stadiums.json"
PACKS = "https://github.com/Beefnasty96/Ayn-thor-michigan-rpg/releases/download/map-data-v4/"
LL = Transformer.from_crs(4326, 3078, always_xy=True)
TREAD = {"bench": 0.70, "chair": 0.84}       # meters from row to row
SECTION = 8.5                                # and from aisle to aisle
FT = 0.3048
HEAD = 2.6                                   # room to walk under the seats
CLEAR = 2.45                                 # ... and through a way in
CACHE = Path(".")

# How big a field is with its lines: (length, width), and the room round it that is still level: (behind the ends, beside).
SIZE = {"football": (109.73, 48.77), "soccer": (110.0, 68.6), "lacrosse": (100.6, 54.9), "fieldhockey": (91.4, 55.0),
        "hockey": (60.96, 25.9), "basketball": (28.65, 15.24), "volleyball": (18.0, 9.0)}
ROUND = {"football": (7.0, 7.0), "soccer": (5.0, 5.0), "lacrosse": (6.0, 6.0), "fieldhockey": (4.0, 4.0)}


# ------------------------------------------------------------------ what there is

@lru_cache(None)
def scans():
    from lidar import Scans
    return Scans()


def scan(v):
    f = CACHE / "scan" / f"{v['key']}.npz"
    x, y = LL.transform(v["lon"], v["lat"])
    if not f.exists() or np.hypot(*(np.load(f)["o"] - (x, y))) > 25:
        r = v["r"]
        name, p = scans().points(shapely.box(x - r, y - r, x + r, y + r), 0.35 if r < 500 else 0.7)
        if name is None:
            return None
        np.savez_compressed(f, name=name, p=p.astype("f8"), o=np.array([x, y]))
    d = np.load(f)
    p = d["p"].copy()
    p[:, 0] -= d["o"][0]
    p[:, 1] -= d["o"][1]
    # Some scans in the Upper Peninsula count from the ellipsoid, 35 m off.
    low = [np.percentile(q, 10) - map_height(x + a, y + b) for a in range(-60, 61, 20) for b in range(-60, 61, 20)
           for q in (p[np.hypot(p[:, 0] - a, p[:, 1] - b) < 3, 2],) if len(q)]
    if -45 < np.median(low) < -25:
        p[:, 2] -= np.median(low)
        print(f"    scan moved by {-np.median(low):.1f} m")
    return p


@lru_cache(None)
def pitches():
    import pyarrow.parquet as pq
    t = pq.read_table(CACHE / "land_use.parquet").to_pandas()
    t = t[t["class"].isin(["pitch", "track"])].reset_index(drop=True)
    g = shapely.transform(shapely.from_wkb(t.geometry.values), lambda a: np.column_stack(LL.transform(a[:, 0], a[:, 1])))
    sport = [dict(s).get("sport", "") if s is not None else "" for s in t.source_tags]
    return g, t["class"].values, sport, shapely.STRtree(g)


@lru_cache(None)
def lamps():
    import pyarrow.parquet as pq
    t = pq.read_table(CACHE / "infra.parquet").to_pandas()
    t = t[t["class"] == "lighting"]
    g = shapely.centroid(shapely.from_wkb(t.geometry.values))
    return np.column_stack(LL.transform(shapely.get_x(g), shapely.get_y(g)))


def near_pitch(x, y, what, cls="pitch", reach=60.0):
    g, c, sport, tree = pitches()
    best = None
    for i in tree.query(Point(x, y).buffer(reach)):
        if c[i] != cls or (what and what not in str(sport[i])):
            continue
        d = g[i].distance(Point(x, y)) + 0.05 * g[i].centroid.distance(Point(x, y))
        if d < reach and (best is None or d < best[0]):
            best = (d, g[i])
    return best[1] if best else None


@lru_cache(64)
def tile(i, j):
    f = CACHE / "packs" / f"r{i // 32}_{j // 32}.zip"
    if not f.exists():
        return None, None
    with zipfile.ZipFile(f) as z:
        if f"tiles/{i}_{j}.json" not in z.namelist():
            return None, None
        b = z.read(f"tiles/{i}_{j}.bin")
        n = int.from_bytes(b[4:6], "little")
        return json.loads(z.read(f"tiles/{i}_{j}.json")), np.frombuffer(b, "<u2", (n + 1) ** 2, 16).reshape(n + 1, n + 1) / 100.0


def map_height(x, y):
    """The map's ground: what the game shows there."""
    i, j = int(x // 1000), int(y // 1000)
    h = tile(i, j)[1]
    if h is None:
        return None
    n = h.shape[0] - 1
    c, r = min((x - i * 1000) / 1000 * n, n - 1e-6), min(((j + 1) * 1000 - y) / 1000 * n, n - 1e-6)
    c0, r0 = int(c), int(r)
    fc, fr = c - c0, r - r0
    if fc + fr <= 1:
        return h[r0, c0] + (h[r0, c0 + 1] - h[r0, c0]) * fc + (h[r0 + 1, c0] - h[r0, c0]) * fr
    return h[r0 + 1, c0 + 1] + (h[r0 + 1, c0] - h[r0 + 1, c0 + 1]) * (1 - fc) + (h[r0, c0 + 1] - h[r0 + 1, c0 + 1]) * (1 - fr)


def map_buildings(x, y, r):
    out = []
    for i in range(int((x - r) // 1000), int((x + r) // 1000) + 1):
        for j in range(int((y - r) // 1000), int((y + r) // 1000) + 1):
            t = tile(i, j)[0]
            for q, b in enumerate((t or {}).get("buildings") or []):
                o = np.array(b["o"]).reshape(-1, 2)
                if len(o) < 3:
                    continue
                p = Polygon(np.column_stack([o[:, 0] + i * 1000 - x, (j + 1) * 1000 - o[:, 1] - y])).buffer(0)
                if not p.is_empty and p.distance(Point(0, 0)) < r:
                    out.append((p, b, (i, j, q)))
    return out


class Heights:
    """Heights in a scan: at(x, y, r, q) the q-th part (0 lowest .. 1 highest) of the points within r."""

    def __init__(self, p):
        from scipy.spatial import cKDTree
        self.p, self.tree = p, cKDTree(p[:, :2])
        g = p[p[:, 3] == 2]
        self.g, self.gtree = g, cKDTree(g[:, :2])

    def at(self, x, y, r=0.9, q=0.5):
        k = self.tree.query_ball_point((x, y), r)
        if len(k) < 2:
            k = self.tree.query((x, y), 6)[1]
        return float(np.quantile(self.p[k, 2], q))

    def ground(self, x, y, r=1.5):
        k = self.gtree.query_ball_point((x, y), r)
        if len(k) < 2:
            k = self.gtree.query((x, y), 4)[1]
        return float(np.median(self.g[k, 2]))


# ------------------------------------------------------------------ stands

def unit(a):
    a = np.asarray(a, float)
    return a / max(np.hypot(*a), 1e-9)


def turned(turn):
    a = math.radians(turn)
    return np.array([math.sin(a), math.cos(a)])


def along(line, k):
    """k + 1 points at even distances on a line of points."""
    line = np.asarray(line, float)
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
    t = np.linspace(0, d[-1], k + 1)
    return np.column_stack([np.interp(t, d, line[:, 0]), np.interp(t, d, line[:, 1])])


def stations(f, b, closed=False):
    """[[front x, y, back x, y], ...]: a pair every SECTION meters or less, and at every corner of the lines."""
    f, b = np.asarray(f, float), np.asarray(b, float)
    if closed:
        f, b = np.vstack([f, f[:1]]), np.vstack([b, b[:1]])
    out = []
    for q in range(len(f) - 1):
        n = max(1, round(max(np.hypot(*(f[q + 1] - f[q])), 0.62 * np.hypot(*(b[q + 1] - b[q]))) / SECTION))
        for k in range(n):
            t = k / n
            out.append(np.r_[f[q] + (f[q + 1] - f[q]) * t, b[q] + (b[q + 1] - b[q]) * t])
    if not closed:
        out.append(np.r_[f[-1], b[-1]])
    return np.array(out)


def ring_pairs(front, back):
    """For a bowl: from every bit of the front line straight out to the back line."""
    front = Polygon(front)
    back = Polygon(back).exterior
    c = np.array(front.exterior.coords)[:-1]
    if front.exterior.is_ccw:
        c = c[::-1]                                  # clockwise seen from above: the seats lie on the left, looking along the line
    n = len(c)
    e = [unit(c[(q + 1) % n] - c[q]) for q in range(n)]
    f, b = [], []
    for q in range(n):
        m = unit(e[q - 1] + e[q])
        out = np.array([-m[1], m[0]])
        hit = LineString([c[q] + out * 0.5, c[q] + out * 160]).intersection(back)
        p = min(shapely.get_coordinates(hit), key=lambda a: np.hypot(*(a - c[q])))
        f.append(c[q])
        b.append(p)
    return f, b


AT = np.array([0.0, 0.25, 0.5, 0.75, 1.0])


def measure(st, hs, closed):
    """Heights of the seats at AT, for each station, from the scan: a smooth surface that never goes down."""
    g = np.array([0.04, 0.2, 0.36, 0.52, 0.68, 0.84, 0.95])
    z = np.array([[hs.at(*(s[:2] + (s[2:4] - s[:2]) * t), 1.1, 0.45) for t in g] for s in st])
    n = len(z)
    soft = np.empty_like(z)
    for k in range(n):
        idx = [(k + d) % n if closed else min(max(k + d, 0), n - 1) for d in (-2, -1, 0, 1, 2)]
        soft[k] = np.median(z[idx], axis=0)
    out = []
    for s in soft:
        # A parabola at most: rows get a little steeper toward the back.
        a, b, c = np.polyfit(g, s, 2)
        if a < 0 or b < 0:
            b, c = np.polyfit(g, s, 1)
            a = 0.0
        w = a * AT ** 2 + b * AT + c
        out.append(np.maximum.accumulate(w))
    return np.array(out)


STEEP = {"bench": (0.18, 0.52), "chair": (0.18, 0.60), "deck": (0.40, 0.72)}      # meters up per meter back: least, most


def tidy(st, z, kind):
    """One can sit and climb on what comes out: where the laser met a press box, a wall or a tree instead of the seats, the
    stand goes on as it does beside that."""
    d = np.hypot(*(st[:, 2:4] - st[:, :2]).T)
    least, most = STEEP[kind]
    up = (z[:, 4] - z[:, 0]) / d
    usual = float(np.median(up))
    usual = 0.43 if usual > 1.4 * most else float(np.clip(usual, least, most))
    good = np.abs(up - usual) < 0.3 * usual
    k = np.arange(len(z))
    front = np.array([np.median(z[max(q - 2, 0): q + 3, 0]) for q in k])
    if good.any():
        up, front = np.interp(k, k[good], up[good]), np.interp(k, k[good], front[good])
        part = np.median(np.diff(z[good], axis=1) / (z[good, 4] - z[good, 0])[:, None], axis=0) * 4
    else:
        up, part = np.full(len(z), usual), np.ones(4)
    part = np.clip(part, 0.7, 1.2)
    part /= part.mean()
    up = np.clip(up, least, most)
    out = front[:, None] + np.concatenate([[0.0], np.cumsum(part) / 4])[None, :] * (up * d)[:, None]
    if np.abs(out - z).max() > 1.0:
        print(f"    put right by up to {np.abs(out - z).max():.1f} m, {int((~good).sum())} of {len(z)} stations")
    return out


def stand(s, hs, field_z, name, closed=False):
    f, b = list(map(tuple, s["f"])), list(map(tuple, s["b"]))
    st = stations(f, b, closed)
    # Turn it so that the seats lie on the left, looking along the front line.
    e, o = st[1, :2] - st[0, :2], st[0, 2:4] - st[0, :2]
    if e[0] * o[1] - e[1] * o[0] < 0:
        st = st[::-1]
        if closed:
            st = np.roll(st, 1, axis=0)
    roof = s.get("roof") or 0
    depth = np.median(np.hypot(*(st[:, 2:4] - st[:, :2]).T))
    n = max(2, round(depth / TREAD[s["seat"]]))
    if roof is True and hs:
        roof = float(np.median([hs.at(*(q[:2] + (q[2:4] - q[:2]) * t), 0.9, 0.9) for q in st for t in (0.4, 0.6, 0.8)]))
    elif roof:
        roof = field_z + roof
    if "h" in s or hs is None or roof:
        lo, up = s.get("h") or (1.0, 1.0 + 0.3 * n)
        z = np.tile(field_z + lo + (up - lo) * AT, (len(st), 1))
    else:
        z = measure(st, hs, closed)
        # Bleachers one can look through: the laser mostly sees the ground.
        if np.median(z[:, 4] - z[:, 0]) / n < 0.12:
            low = float(np.clip(np.median(z[:, 0]) - field_z, 0.5, 1.2))
            z = np.tile(field_z + low + 0.26 * n * AT, (len(st), 1))
    if not closed:
        z = tidy(st, z, "deck" if s["base"] == "deck" else s["seat"])
    base = s["base"]
    if base == "open" and hs is not None:
        # On a hill the rows lie on the ground.
        behind = np.array([hs.ground(*(q[2:4] + unit(q[2:4] - q[:2]) * 1.5), 2.0) for q in st])
        if np.median(behind - z[:, 4]) > -0.6:
            base = "bank"
            up = np.clip((behind + 0.1 - z[:, 0]) / np.hypot(*(st[:, 2:4] - st[:, :2]).T), *STEEP[s["seat"]])
            z = z[:, :1] + (up * np.hypot(*(st[:, 2:4] - st[:, :2]).T))[:, None] * AT[None, :]
            print("    on a hill")
    rise = np.median(z[:, 4] - z[:, 0]) / n
    print(f"    {name:<12} {s['base']:<5} {s['seat']:<5} rows {n:3d}  {len(st):3d} stations  first +{np.median(z[:, 0]) - field_z:5.2f}"
          f"  last +{np.median(z[:, 4]) - field_z:5.2f}  rise {rise:.2f}" + (f"  roof +{roof - field_z:.1f}" if roof else ""))
    return {"p": [[*map(float, a), *map(float, h)] for a, h in zip(st, z)], "n": int(n), "seat": s["seat"], "base": base, "roof": roof,
            "closed": closed, "tunnels": s.get("tunnels", [])}


def outline(s):
    p = np.array(s["p"])
    if s["closed"]:
        a, b = Polygon(p[:, 2:4]).buffer(0), Polygon(p[:, :2]).buffer(0)
        return a.difference(b)
    return Polygon(np.vstack([p[:, :2], p[::-1, 2:4]])).buffer(0)


# ------------------------------------------------------------------ fields

def ball_field(v, f, x, y):
    """Home plate and the fence: [[x, y], ...] from the right field corner to the left one."""
    home = np.array([f["x"], f["y"]], float)
    soft = f["kind"] == "softball"
    if f.get("dims"):
        d = np.array(f["dims"][::-1]) * FT
        a = f["turn"] + np.array([45, 22.5, 0, -22.5, -45])
        t = np.linspace(0, 4, 25)
        fence = [home + turned(np.interp(k, range(5), a)) * np.interp(k, range(5), d) for k in t]
    else:
        g = near_pitch(x + f["x"] + turned(f["turn"])[0] * 25, y + f["y"] + turned(f["turn"])[1] * 25, "", reach=40)
        edge = shapely.affinity.translate(g, -x, -y).exterior if g is not None else None
        fence = []
        for a in np.linspace(45, -45, 25):
            d, far = turned(f["turn"] + a), (61.0 if soft else 100.0)
            hit = LineString([home, home + d * 170]).intersection(edge) if edge is not None else None
            r = max((np.hypot(*(p - home)) for p in shapely.get_coordinates(hit)), default=far) if hit is not None and not hit.is_empty else far
            fence.append(home + d * float(np.clip(r, far * 0.88, far * 1.25)))
        r = np.array([np.hypot(*(p - home)) for p in fence])
        r = np.convolve(np.pad(r, 2, "edge"), np.ones(5) / 5, "valid")
        fence = [home + turned(f["turn"] + a) * q for a, q in zip(np.linspace(45, -45, 25), r)]
    return home, fence


def field(v, f, x, y, hs):
    kind = f["kind"]
    if kind in ("baseball", "softball"):
        home, fence = ball_field(v, f, x, y)
        d = turned(f["turn"])
        s = np.array([d[1], -d[0]])
        back = 15.0 if kind == "baseball" else 8.0
        ring = [*fence]
        # Foul ground: narrower the farther out.
        l, r = fence[-1], fence[0]
        foul = back * 0.72
        ring += [l - s * 3.5, home + unit(l - home) * 28 + np.array([-unit(l - home)[1], unit(l - home)[0]]) * foul,
                 home - s * back * 0.95 - d * back * 0.15, home - s * back * 0.5 - d * back * 0.86, home + s * back * 0.5 - d * back * 0.86,
                 home + s * back * 0.95 - d * back * 0.15, home + unit(r - home) * 28 - np.array([-unit(r - home)[1], unit(r - home)[0]]) * foul, r + s * 3.5]
        pad = Polygon(ring).buffer(0)
        pad = max(shapely.get_parts(pad), key=lambda q: q.area)
        c, size = home, (90 * FT, 0) if kind == "baseball" else (60 * FT, 0)
        z = float(np.median([hs.ground(*(home + d * q)) for q in (5, 15, 30, 45)])) if hs else map_height(x + home[0], y + home[1])
        return {"k": kind, "c": c, "d": d, "l": size[0], "w": 0.0, "z": z, "pad": pad, "fence": fence}
    l, w = SIZE[kind]
    if f.get("turn") is None:
        what = {"football": "american_football", "soccer": "soccer", "lacrosse": "lacrosse", "fieldhockey": "hockey"}[kind]
        g = near_pitch(x + f["x"], y + f["y"], what) or near_pitch(x + f["x"], y + f["y"], "")
        if g is None:
            raise SystemExit(f"{v['key']}: no outline of a field near {f['x']}, {f['y']}")
        q = np.array(g.minimum_rotated_rectangle.exterior.coords)[:4] - (x, y)
        a, b = q[1] - q[0], q[2] - q[1]
        long_ = a if np.hypot(*a) > np.hypot(*b) else b
        d, c = unit(long_), q.mean(axis=0)
        if kind == "soccer":
            l, w = np.clip(max(np.hypot(*a), np.hypot(*b)) - 1, 98, 112), np.clip(min(np.hypot(*a), np.hypot(*b)) - 1, 60, 71)
    else:
        d, c = turned(f["turn"]), np.array([f["x"], f["y"]], float)
    if d[1] < 0:
        d = -d
    e, b = ROUND[kind]
    s = np.array([d[1], -d[0]])
    corner = [c + d * p * (l / 2 + e) + s * q * (w / 2 + b) for p, q in ((-1, -1), (-1, 1), (1, 1), (1, -1))]
    pad = Polygon(corner)
    z = float(np.median([hs.ground(*(c + d * p * l / 2 + s * q * w / 2), 2.5) for p in (-0.8, -0.4, 0, 0.4, 0.8) for q in (-0.8, 0, 0.8)])) if hs \
        else float(np.median([map_height(x + c[0] + d[0] * p, y + c[1] + d[1] * p) for p in (-40, -20, 0, 20, 40)]))
    out = {"k": kind, "c": c, "d": d, "l": float(l), "w": float(w), "z": z, "pad": pad}
    # A running track round it?
    t = near_pitch(x + c[0], y + c[1], "", "track", 55) if kind in ("football", "soccer") else None
    if t is not None:
        hull = t.convex_hull.minimum_rotated_rectangle
        q = np.array(hull.exterior.coords)[:4]
        a, b = sorted((np.hypot(*(q[1] - q[0])), np.hypot(*(q[2] - q[1]))))
        inside = Polygon(corner).buffer(-6).centroid.distance(shapely.affinity.translate(hull.centroid, -x, -y)) < 14
        if inside and 62 < a < 105 and 145 < b < 215:
            m = np.array(hull.centroid.coords[0]) - (x, y)
            m = c + d * np.dot(m - c, d) + s * np.dot(m - c, s)
            out["track"] = [float(m[0]), float(m[1]), 36.5, 84.4, 8 if a > 76 else 6]
            r = 36.5 + out["track"][4] * 1.22 + 0.8
            oval = LineString([m - d * 42.2, m + d * 42.2]).buffer(r, quad_segs=12)
            out["pad"] = unary_union([pad, oval])
    return out


# ------------------------------------------------------------------ arenas

def oval_ring(c, d, w, l, r, n=6):
    turn = math.degrees(math.atan2(d[0], d[1]))
    return rounded(c[0], c[1], w, l, min(r, w / 2 - 0.1), turn, n)


FLOOR = {   # room round the lines (sides, ends), corners, how high the first row is, tread, first guess
    "hockey": (2.0, 2.0, 10.0, 1.15), "basketball": (4.2, 5.0, 5.0, 0.75), "volleyball": (4.0, 6.0, 3.0, 0.75), "football": (9.0, 7.5, 11.0, 1.4)}


def arena(v, h, hs, x, y):
    """Floor and stands inside a hall: as many rows as fit between the floor and a way round behind them."""
    ring = h["ring"]
    kind, cx, cy, turn = h["floor"]
    if ring == "map":
        g = min(map_buildings(x, y, 60), key=lambda b: b[0].distance(Point(0, 0)) - 0.001 * b[0].area)[0]
        q = np.array(g.minimum_rotated_rectangle.exterior.coords)[:4]
        a, b = q[1] - q[0], q[2] - q[1]
        ring = [tuple(p) for p in np.array(g.simplify(0.4).exterior.coords)[:-1]]
        (cx, cy), l = q.mean(axis=0), a if np.hypot(*a) > np.hypot(*b) else b
        turn = math.degrees(math.atan2(l[0], l[1]))
    c, d = np.array([cx, cy], float), turned(turn)
    s = np.array([d[1], -d[0]])
    wall = Polygon(ring)
    if wall.exterior.is_ccw:
        wall = Polygon(wall.exterior.coords[::-1])
    inside = wall.buffer(-0.45, join_style="mitre")
    street = float(np.median([hs.ground(*p) for p in along(np.array(wall.buffer(4).exterior.coords), 24)])) if hs \
        else float(np.median([map_height(x + p[0], y + p[1]) for p in along(np.array(wall.buffer(4).exterior.coords), 24)]))
    side, end, r, first = FLOOR[kind]
    l, w = SIZE[kind]
    if kind == "basketball" and v["seats"] > 9000:
        side, end, r = 5.5, 9.0, 7.0
    fz = street - h["down"]
    down = h["down"]
    fw, fl = w + 2 * side, l + 2 * end
    front = oval_ring(c, d, fw, fl, r, 5)
    tread = TREAD["chair"]
    deck = h.get("deck")
    walk = 5.0 if v["seats"] > 9000 else (3.4 if v["seats"] > 4500 else 2.6)
    stands = []

    def fits(ds, de, rr, room):
        return inside.buffer(-room).contains(Polygon(oval_ring(c, d, fw + 2 * ds, fl + 2 * de, rr, 5)))

    def widest(room, most=40.0, tie=1.35):
        """Rows as deep as there is room for, at the sides and at the ends."""
        best = (0.0, 0.0)
        for ds in np.arange(1.6, most, 0.4):
            for de in np.arange(1.6, min(most, ds * tie + 0.1), 0.4):
                if ds <= de * tie and fits(ds, de, r + min(ds, de), room) and ds + de > sum(best):
                    best = (ds, de)
        return best

    if h["bowl"] == "round":
        ds, de = widest(walk)
        under = None
        if not deck:
            # Can the way round lie under the last rows? Then there is room for more of them.
            us, ue = widest(0.5, 40.0)
            if us < 11:
                us, ue = widest(0.5, 40.0, 2.2)              # short behind the ends
            n = int(us / tread)
            for low in (down, 0.0) if down <= 4.0 else (down,):
                need = (low - first + HEAD + 0.5) / max(n - 5.2, 1)
                if need <= 0.5 and n >= 9:
                    under = max(need, 0.36)
                    if low != down:
                        down, fz = 0.0, street
                    ds, de = us, ue
                    break
        if deck:
            low = min(17.5 if kind != "football" else 24.0, ds * 0.6)
            back = oval_ring(c, d, fw + 2 * low, fl + 2 * min(low * 1.15, de), r + low, 5)
        else:
            low = min(ds, 34.0 if under else 21.0)
            de = min(de, 34.0 if under else 21.0)
            back = oval_ring(c, d, fw + 2 * low, fl + 2 * de, r + min(low, de), 5)
        n = max(3, int(low / tread))
        if under:
            top = fz + first + under * n
        else:
            top = street if down > 0 else street + first + 0.36 * n
        if down > 0 and (top - fz - first) / n > 0.52:
            first = down - 0.5 * n
        fr, bk = front[::-1], back[::-1]
        st = stations(fr, bk, True)
        z = fz + first + (top - fz - first) * AT
        stands.append({"p": [[*map(float, q), *map(float, z)] for q in st], "n": n, "seat": "chair", "base": "bowl", "roof": 0, "closed": True, "tunnels": [], "under": bool(under)})
        if deck:
            us, ue = widest(0.6, 60.0)
            f0, f1 = low - 2.2, min(low * 1.15, de) - 2.2
            n2 = max(3, int((us - f0) / tread))
            z0 = street + 4.4
            z = z0 + 0.56 * n2 * AT
            fr = oval_ring(c, d, fw + 2 * f0, fl + 2 * f1, r + f0, 5)[::-1]
            bk = oval_ring(c, d, fw + 2 * us, fl + 2 * ue, r + min(us, ue), 5)[::-1]
            st = stations(fr, bk, True)
            stands.append({"p": [[*map(float, q), *map(float, z)] for q in st], "n": n2, "seat": "chair", "base": "deck", "roof": 0, "closed": True, "tunnels": []})
    else:
        # Straight rows along the sides and, where that isn't enough, behind the ends: from the floor to a way round behind them.
        used = []

        def block(o, half, dd):
            """Along the direction square to `o`, `half` to each side, from the edge of the floor `dd` deep."""
            e = np.array([o[1], -o[0]])
            m = c + o * ((w / 2 + side) if abs(np.dot(o, s)) > 0.5 else (l / 2 + end))
            return [m - e * half, m + e * half, m + e * half + o * dd, m - e * half + o * dd]

        def deepest(o, half, room):
            best = 0.0
            for dd in np.arange(2.0, 22.0, 0.4):
                q = Polygon(block(o, half, dd))
                if inside.buffer(-room).contains(q) and not any(q.buffer(1.4).intersects(u) for u in used):
                    best = dd
            return best

        def build(o, half):
            for room in (walk, 1.6, 0.5):
                best, h_ = deepest(o, half, room), half
                while best < 2.0 and h_ > 8.0:
                    h_ -= 1.0
                    best = deepest(o, h_, room)
                if best >= 4.0:
                    break
            if best < 2.0:
                return
            while h_ < l / 2 + 15 and abs(np.dot(o, s)) > 0.5 and seated() < v["seats"] and deepest(o, h_ + 1.0, room) >= best - 0.01:
                h_ += 1.0
            n = max(3, int(best / tread))
            a, b, bb, ab = block(o, h_, best)
            used.append(Polygon([a, b, bb, ab]))
            z = fz + first * 0.6 + 0.36 * n * AT
            st = stations([a, b], [ab, bb])
            e, q = st[1, :2] - st[0, :2], st[0, 2:4] - st[0, :2]
            if e[0] * q[1] - e[1] * q[0] < 0:
                st = st[::-1]
            stands.append({"p": [[*map(float, q), *map(float, z)] for q in st], "n": n, "seat": "bench" if v["seats"] < 3000 else "chair", "base": "solid", "roof": 0,
                           "closed": False, "tunnels": []})

        def seated():
            return sum(outline(q).area for q in stands) / tread / 0.52 * 0.9

        half = l / 2 + (2.0 if kind != "football" else 4.0)
        for k in ((1,) if h["bowl"] == "one" else (1, -1)):
            build(s * k, half)
        if h["bowl"] != "one":
            for k in (1, -1):
                if seated() < 0.8 * v["seats"]:
                    build(d * k, w / 2 + side - 1.0)
    seats = sum(outline(q).area for q in stands) / tread / 0.52 * 0.9
    print(f"    hall {wall.area:6.0f} m2  street {street:.1f}  floor {-down:+.1f}  " + "  ".join(f"{q['base']} {q['n']} rows to {q['p'][0][8] - street:+.1f}" for q in stands)
          + f"  seats {seats:.0f} of {v['seats']}")
    # The roof, from the scan: height at the walls and in the middle.
    if hs:
        rim = [hs.at(*p, 1.0, 0.6) for p in along(np.array(wall.buffer(-1.6).exterior.coords), 40)]
        mid = [hs.at(*(c + d * a * q + s * b_ * q), 1.2, 0.5) for q in (0, 4) for a, b_ in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        eave, ridge = float(np.quantile(rim, 0.4)), float(np.median(mid))
    else:
        eave, ridge = street + 10.0, street + 11.0
    need = max((q["p"][0][8] for q in stands), default=street) + 3.0
    eave, ridge = max(eave, street + 6.0), max(ridge, eave + 0.2, need)
    roof = {"k": h["roof"], "eave": round(eave, 2), "ridge": round(ridge, 2), "slope": h.get("slope", 0), "d": [round(float(q), 4) for q in turned(h.get("ridge", turn))]}
    if roof["k"] == "flat":
        roof["ridge"] = roof["eave"] = max(eave, ridge if ridge - eave < 3 else eave, need)
    print(f"    roof {roof['k']} eave {roof['eave'] - street:+.1f} ridge {roof['ridge'] - street:+.1f}")
    return {"ring": [list(map(float, p)) for p in wall.exterior.coords[:-1]], "street": street, "roof": roof,
            "floor": {"k": kind, "c": c, "d": d, "l": l, "w": w, "z": fz, "pad": Polygon(front), "ice": kind == "hockey"}}, stands


# ------------------------------------------------------------------ ways in, rooms

def rise_of(s):
    p = np.array(s["p"])
    return float(np.median(p[:, 8] - p[:, 4])) / s["n"]


def z_at(s, k, t):
    return float(np.interp(t, AT, s["p"][k][4:9]))


def spot(s, k, t):
    q = s["p"][k]
    return np.array([q[0] + (q[2] - q[0]) * t, q[1] + (q[3] - q[1]) * t])


def row_at(s, k, z):
    """The first row that is as high as z at station k (n: none)."""
    for r in range(s["n"] + 1):
        if z_at(s, k, r / s["n"]) >= z:
            return r
    return s["n"] + 1


def gap(s, k, z, width, clear=CLEAR + 0.35, low=None):
    """A way in from below at station k with its floor at z: [station, first row taken out, row after them, z, width]."""
    r0 = max(0, row_at(s, k, z + 0.02) - 1) if low is None else low
    r1 = row_at(s, k, z + clear)
    return None if r1 >= s["n"] else [int(k), int(r0), int(r1), round(float(z), 3), width]


def spread(count, every, first=None):
    """Numbers up to count, about `every` apart, evenly from both ends."""
    n = max(1, round(count / every))
    return sorted({int(round((q + 0.5) * count / n)) for q in range(n)})


def pods(line, inner, walk, kinds, z, h, taken, gates=(), most=8.0, least=3.2, widths=None):
    """Rooms along the inside of a wall `line` (a ring, clockwise): each as deep as the way round `inner` leaves it.
    -> [{"k", "p": [front left, front right, back right, back left], "z", "h"}, ...]; the door is in the front."""
    out, kinds, turn = [], list(kinds), 0
    keep = inner.buffer(walk)
    ring = np.array(line)
    free, fronts = Polygon(ring).buffer(0.05), []
    for q in range(len(ring)):
        a, b = ring[q], ring[(q + 1) % len(ring)]
        long_ = np.hypot(*(b - a))
        if long_ < 4.0:
            continue
        e = (b - a) / long_
        n = np.array([e[1], -e[0]])                          # inward, for a ring that runs clockwise
        at = 0.3
        while at < long_ - 3.0:
            kind = kinds[turn % len(kinds)]
            w = min((widths or {}).get(kind, 7.0), long_ - 0.3 - at)
            if w < 3.4:
                break
            done = False
            for deep in np.arange(most, least - 0.01, -0.4):
                p = [a + e * at + n * deep, a + e * (at + w) + n * deep, a + e * (at + w), a + e * at]
                poly = Polygon(p)
                if poly.intersection(keep).area > 0.05 or any(poly.intersection(o).area > 0.05 for o in taken):
                    continue
                if any(poly.buffer(1.0).intersects(g) for g in gates):
                    continue
                # Nobody's door opens into another room.
                m, half = a + e * (at + w / 2) + n * deep, min(w / 2 - 0.2, 1.3)
                door = Polygon([m - e * half + n * 0.05, m + e * half + n * 0.05, m + e * half + n * 1.5, m - e * half + n * 1.5])
                if any(door.intersection(o).area > 0.05 for o in taken) or any(poly.intersection(o).area > 0.05 for o in fronts) or not free.contains(door):
                    continue
                out.append({"k": kind, "p": [[float(c[0]), float(c[1])] for c in p], "z": z, "h": h})
                taken.append(poly)
                fronts.append(door)
                turn += 1
                at += w + 0.25
                done = True
                break
            if not done:
                at += 1.0
    return out


WIDE = {"concession": 9.0, "restroom": 7.5, "store": 11.0, "locker": 13.0, "zamboni": 9.0, "trainer": 8.0, "officials": 5.5, "firstaid": 5.5, "laundry": 6.0,
        "equipment": 7.0, "tickets": 5.5, "media": 9.0, "office": 5.0, "security": 4.5, "bar": 10.0, "janitor": 3.6, "weights": 11.0, "mascot": 5.0, "press": 8.0}
FRONT = ["concession", "restroom", "store", "concession", "restroom", "bar", "firstaid", "concession", "restroom", "tickets", "concession", "office", "restroom", "security", "concession", "janitor"]
BELOW = ["locker", "locker", "trainer", "officials", "equipment", "laundry", "media", "weights", "mascot", "locker", "office", "janitor"]


def stands_rooms(v, s, ground, z0, rooms, flights, shut=None):
    """Under a stand with walls: a way along its back with rooms between it and the seats, or rooms alone. Where something
    `shut`s its back there is no gate."""
    p = np.array(s["p"])
    count = len(p)
    n = s["n"]
    s["gaps"], s["gates"] = [], []
    top = float(np.median(p[:, 8]))
    if s["base"] == "deck":
        return
    if s["base"] != "solid" or top - ground < 3.4:
        return
    z = ground + 0.12
    if 0.0 < z0 - 0.12 - z < 1.0:
        z = z0 - 0.12                                        # level with the field, where the ways come out
    k = spread(count - 1, 3.2) if count > 3 else [count // 2]
    for q in k:
        g = gap(s, q, z, 2.0)
        if g and 0 < q < count - 1:
            s["gaps"].append(g)
    deep = np.median(np.hypot(p[:, 2] - p[:, 0], p[:, 3] - p[:, 1]))
    clear = max(row_at(s, q, z + HEAD + 0.35) for q in range(count))
    room = deep * (1 - clear / n)
    if room < 2.6:
        s["gaps"] = []
        return
    s["clear"] = clear / n
    s["floor"] = z
    hall = room >= 6.4                                       # there is a way along the back
    s["walk"] = 3.0 if hall else 0.0
    s["gates"] = [[g[0], 2.4] for g in s["gaps"]] or [[count // 2, 2.4]]
    if shut is not None:
        def is_open(q):
            a, o = p[q, 2:4], unit(p[q, 2:4] - p[q, :2])
            return not LineString([a + o * 0.3, a + o * 4.0]).buffer(1.1, cap_style="flat").intersects(shut)

        s["gates"] = [g for g in s["gates"] if is_open(g[0])]
        if hall and len(s["gates"]) < 2:
            have = {g[0] for g in s["gates"]}
            s["gates"] += [[q, 2.4] for q in spread(count - 2, 3.0) if q > 0 and q not in have and is_open(q)]
        if not s["gates"]:
            print("    ! no way under the seats")
            for k_ in ("clear", "floor", "walk"):
                del s[k_]
            s["gaps"] = []
            return
        if not hall:
            s["gaps"] = [g for g in s["gaps"] if g[0] in {q[0] for q in s["gates"]}]
    cut = {g[0] for g in s["gaps"]} | {g[0] for g in s["gates"]}
    t0, t1 = clear / n, 1 - (s["walk"] + 0.15) / deep if hall else 1 - 0.3 / deep
    kinds = (["restroom", "concession", "locker", "restroom", "concession", "locker", "equipment", "store", "firstaid", "concession", "janitor", "trainer", "tickets"])
    for q in range(count - 1):
        a0, a1, b0, b1 = spot(s, q, t0), spot(s, q, t1), spot(s, q + 1, t0), spot(s, q + 1, t1)
        e = unit(b1 - a1)
        la, lb = (1.35 if q in cut else 0.1), (1.35 if q + 1 in cut else 0.1)
        if np.hypot(*(b0 - a0)) - la - lb < 3.0:
            continue
        # The door is toward the back: seen from there the front goes from right to left.
        rooms.append({"k": kinds[(q + len(rooms)) % len(kinds)], "z": z, "h": HEAD,
                      "p": [list(map(float, c)) for c in (b1 - e * lb, a1 + e * la, a0 + e * la, b0 - e * lb)]})


def deck_ways(s, ground, flights, every=5):
    """Stairs from the ground up to ways into an upper deck."""
    p = np.array(s["p"])
    count, n, up = len(p), s["n"], rise_of(s)
    s["gaps"], s["gates"] = [], []
    last = count if s["closed"] else count - 1
    for q in spread(last, every):
        if not s["closed"] and not 0 < q < count - 1:
            continue
        deep = np.hypot(*(p[q, 2:4] - p[q, :2]))
        r0 = 1
        z = z_at(s, q, r0 / n)
        g = gap(s, q, z, 2.0, low=r0)
        if g is None or z - ground < 1.0:
            continue
        r1 = g[2]
        o = unit(p[q, 2:4] - p[q, :2])
        run = (z - ground) / 0.172 * 0.28
        d0 = deep * r1 / n + 0.35
        if d0 + 2.2 > deep:
            continue
        done = False
        for way in (1, -1):
            e = np.array([o[1], -o[0]]) * way
            mid = p[q, :2] + o * (d0 + 1.0)
            a, b = mid + e * (1.1 + run), mid + e * 1.1
            inside = outline(s).buffer(0.1)
            if not inside.contains(LineString([a + o * 0.9, a - o * 0.9, b - o * 0.9])):
                continue
            if any(LineString([a + e * 1.5, mid - e * 1.4]).buffer(1.3, cap_style="flat").intersects(LineString([f["a"], f["b"]]).buffer(1.0)) for f in flights):
                continue
            flights.append({"a": list(map(float, a)), "b": list(map(float, b)), "w": 1.8, "z0": ground, "z1": z,
                            "land": [list(map(float, c)) for c in (mid - o * 1.0 - e * 1.1, mid - o * 1.0 + e * 1.1, mid + o * 1.0 + e * 1.1, mid + o * 1.0 - e * 1.1)]})
            s["gaps"].append(g)
            done = True
            break
        if not done:
            continue


def entrances(v, ring, built):
    """Doors spread round a hall: [[side, meters along it, point], ...], where nothing is built outside, and else at the end of
    an alley through what is built there; and those alleys."""
    ring = np.array(ring)
    spots, far = [], []
    for q in range(len(ring)):
        a, b = ring[q], ring[(q + 1) % len(ring)]
        long_ = np.hypot(*(b - a))
        if long_ < 5.0:
            continue
        e = (b - a) / long_
        out = np.array([-e[1], e[0]])
        for t in np.arange(2.5, long_ - 2.4, 1.0):
            m = a + e * t
            spot_ = (q, float(t), m, -abs(t - long_ / 2) / long_)
            if all(not built.intersects(Point(m + e * w + out * o)) for w in (-2, 0, 2) for o in (0.8, 2.5, 5.0)):
                spots.append((*spot_, None))
                continue
            way = LineString([m + out * 0.05, m + out * 60]).buffer(4.0, cap_style="flat").intersection(built)
            deep = max((np.dot(p - m, out) for p in shapely.get_coordinates(way)), default=99)
            if deep < 36:
                far.append((q, float(t), m, -abs(t - long_ / 2) / long_ - deep / 12, LineString([m - out * 0.5, m + out * (deep + 1)]).buffer(4.2, cap_style="flat")))
    want = 2 if v["seats"] < 3000 else (4 if v["seats"] < 9000 else 8)
    doors = []
    for some, most in ((spots, want), (far, min(want, 4))):
        while some and len(doors) < most:
            away = [min((np.hypot(*(s[2] - d[2])) for d in doors), default=50.0) + 6.0 * s[3] for s in some]
            best = int(np.argmax(away))
            if doors and away[best] < 10:
                break
            doors.append(some[best])
    if not doors:
        raise ValueError("no wall for a door")
    return [d[:3] for d in doors], [d[4] for d in doors if d[4] is not None]


def hall_rooms(v, h, hall, stands, doors):
    """Everything in a hall but the seats: entrances, the way round, rooms, the level below."""
    wall = Polygon(hall["ring"])
    ring = np.array(hall["ring"])
    street, fz = hall["street"], hall["floor"]["z"]
    inside = wall.buffer(-0.4, join_style="mitre")
    line = np.array(inside.exterior.coords)[:-1]
    if inside.exterior.is_ccw:
        line = line[::-1]
    rooms, flights = [], []
    down = street - fz
    hall["doors"] = [[d[0], round(d[1], 2)] for d in doors]
    gates = []
    for q, t, m in doors:
        n = unit(ring[(q + 1) % len(ring)] - ring[q])
        n = np.array([n[1], -n[0]])
        gates.append(LineString([m, m + n * 9.0]).buffer(2.4))
    bowl = next((s for s in stands if s["closed"] and s["base"] == "bowl"), None)
    taken = []
    main = FRONT if down >= 2.9 else [k for pair in zip(FRONT, (BELOW * 2)[:len(FRONT)]) for k in pair]
    if bowl is not None:
        p = np.array(bowl["p"])
        count = len(p)
        bowl["gates"] = []
        bowl["gaps"] = []
        if down > 0 and not bowl["under"]:
            edge = Polygon(p[:, 2:4]).buffer(0)
            hall["way"] = {"z": street, "in": [list(map(float, c)) for c in p[:, 2:4]]}
        else:
            for q in spread(count, 5):
                g = gap(bowl, q, street + 0.02, 2.0)
                if g:
                    bowl["gaps"].append(g)
            clear = max(row_at(bowl, q, street + HEAD + 0.35) for q in range(count)) / bowl["n"]
            bowl["clear"] = min(clear, 1.0)
            edge = Polygon([spot(bowl, q, bowl["clear"]) for q in range(count)]).buffer(0)
            hall["way"] = {"z": street, "in": [list(map(float, spot(bowl, q, bowl["clear"]))) for q in range(count)]}
        walk = 3.4 if v["seats"] > 4500 and not bowl["under"] else 2.6
        if any(s["base"] == "deck" for s in stands):
            walk = 6.0
            deck = next(s for s in stands if s["base"] == "deck")
            deck_ways(deck, street, flights, 6)
            for f in flights:
                a, b = np.array(f["a"]), np.array(f["b"])
                e = unit(b - a)
                taken.append(LineString([a - e * 1.6, b + e * 2.4]).buffer(1.3, cap_style="flat"))
        rooms += pods(line, edge, walk, main, street, 3.0, taken, gates, widths=WIDE)
    else:
        block = unary_union([outline(s) for s in stands] + [Polygon(hall["floor"]["pad"])]) if stands else Polygon(hall["floor"]["pad"])
        for s in stands:
            s["gates"], s["gaps"] = [], []
            stands_rooms(v, s, street - 0.12, fz, rooms, flights)
            s["gates"] = []
            s["inside"] = True
        rooms += pods(line, block, 2.0, main, street, 3.0, taken, gates, widths=WIDE)
        hall["way"] = {"z": street, "in": []}
    # The level below the street: rooms between what is under the seats and the walls.
    if down >= 2.9 and bowl is not None:
        clear = max(row_at(bowl, q, fz + HEAD + 0.3) for q in range(len(bowl["p"])))
        t = min(clear / bowl["n"], 1.0)
        low = np.array([spot(bowl, q, t) for q in range(len(bowl["p"]))])
        edge = Polygon(low).buffer(0)
        # Stairs down: a straight flight along a wall, in the widest place.
        run = down / 0.172 * 0.28
        best = None
        for q in range(len(line)):
            a, b = line[q], line[(q + 1) % len(line)]
            long_ = np.hypot(*(b - a))
            e = (b - a) / max(long_, 1e-6)
            n = np.array([e[1], -e[0]])
            for t0 in np.arange(0.5, long_ - run - 3.5, 1.5):
                box = Polygon([a + e * t0 + n * 0.15, a + e * (t0 + run + 3.2) + n * 0.15, a + e * (t0 + run + 3.2) + n * 1.85, a + e * t0 + n * 1.85])
                if box.intersects(Polygon(hall["way"]["in"]).buffer(1.6)) or any(box.intersects(g) for g in gates):
                    continue
                hits = sum(box.intersection(Polygon(r["p"])).area for r in rooms)
                if any(box.intersects(LineString([f["a"], f["b"]]).buffer(1.4)) for f in flights):
                    continue
                if best is None or hits < best[0] - 0.1:
                    best = (hits, a + e * (t0 + 1.6) + n * 1.0, a + e * (t0 + 1.6 + run) + n * 1.0, box)
        if best is None:
            print("    ! no room for stairs down")
        else:
            rooms[:] = [r for r in rooms if Polygon(r["p"]).intersection(best[3]).area < 0.05]
            flights.append({"a": list(map(float, best[2])), "b": list(map(float, best[1])), "w": 1.5, "z0": fz, "z1": street, "well": True})
            below = [best[3].buffer(0.25)]
            door = [LineString([best[2], best[2] + unit(best[2] - best[1]) * 3.0]).buffer(1.0)]
            rooms += pods(line, edge, 2.6, BELOW + (["zamboni"] if hall["floor"]["ice"] else []), fz, min(2.75, down - 0.35), below + door, [], most=9.0, widths=WIDE)
            hall["below"] = {"z": fz, "in": [list(map(float, c)) for c in low]}
            # Ways from there out to the floor: at both ends.
            c, d = hall["floor"]["c"], hall["floor"]["d"]
            for way in (1, -1):
                far = c + d * way * 200
                k = int(np.argmin([np.hypot(*(np.array(q[:2]) - far)) for q in bowl["p"]]))
                g = gap(bowl, k, fz, 3.2, clear=2.75, low=0)
                if g:
                    bowl["gaps"].append(g)
    return rooms, flights


# ------------------------------------------------------------------ the whole place

def parts_of(g, least=1.0):
    return [p for p in shapely.get_parts(g) if p.geom_type == "Polygon" and p.area >= least]


def ringlist(p, tol=0.05):
    p = p.simplify(tol)
    c = np.array(p.exterior.coords)[:-1]
    return [[round(float(a), 2), round(float(b), 2)] for a, b in c]


def no_holes(p):
    """A polygon with holes in pieces without."""
    if not p.interiors:
        return [p]
    x0, y0, x1, y1 = p.bounds
    x = p.interiors[0].centroid.x
    out = []
    for half in (shapely.box(x0 - 1, y0 - 1, x, y1 + 1), shapely.box(x, y0 - 1, x1 + 1, y1 + 1)):
        for q in parts_of(p.intersection(half), 0.05):
            out += no_holes(q)
    return out


def lay_out(key):
    v = VENUES[key]
    print(f"{key}: {v['name']}")
    x, y = LL.transform(v["lon"], v["lat"])
    p = scan(v)
    hs = Heights(p) if p is not None else None
    out = {k: v[k] for k in ("key", "name", "team", "short", "city", "sport", "seats", "colors", "mascot")}
    out["at"] = [round(x, 2), round(y, 2)]
    ground = (lambda a, b: hs.ground(a, b, 2.0)) if hs else (lambda a, b: map_height(x + a, y + b))
    fields, stands, rooms, flights, houses, boxes = [], [], [], [], [], []
    mapped = map_buildings(x, y, v["r"] * 1.3)
    drops = [Point(q) for q in v.get("drop", [])]
    if "track" in v:
        out["track"] = race_track(v, hs)
        z = out["track"]["z"]
        for n, s in enumerate(v["stands"]):
            stands.append(stand(s, hs, z, f"stand {n}"))
    for f in v.get("fields", []):
        fields.append(field(v, f, x, y, hs))
        q = fields[-1]
        print(f"    field {q['k']} at {q['c'][0]:.1f}, {q['c'][1]:.1f} {q['l']:.0f} x {q['w']:.0f}  z {q['z']:.2f} (map {map_height(x + q['c'][0], y + q['c'][1]):.2f})" + ("  track" if "track" in q else ""))
    z = fields[0]["z"] if fields else out["track"]["z"] if "track" in out else None
    if v.get("stands") == "sides":
        # No scan: a stand on each side of the field.
        c, d = fields[0]["c"], fields[0]["d"]
        s = np.array([d[1], -d[0]])
        o = 24.4 + 7.5 + (13.0 if "track" in fields[0] else 4.0)
        v["stands"] = [dict(f=[c - s * o + d * 34, c - s * o - d * 34], b=[c - s * (o + 11) + d * 34, c - s * (o + 11) - d * 34], seat="bench", base="solid", h=(1.0, 6.4)),
                       dict(f=[c + s * o + d * 20, c + s * o - d * 20], b=[c + s * (o + 6) + d * 20, c + s * (o + 6) - d * 20], seat="bench", base="open", h=(0.7, 3.2))]
        v["boxes"] = [([tuple(c - s * (o + 9.0) + d * 9), tuple(c - s * (o + 9.0) - d * 9), tuple(c - s * (o + 13) - d * 9), tuple(c - s * (o + 13) + d * 9)], 1)]
        v["boards"] = [(*(c + d * 72), math.degrees(math.atan2(-d[0], -d[1])), 14)]
    elif v.get("stands") == "find":
        v["stands"] = []
    if "bowl" in v:
        b = v["bowl"]
        fr, bk = ring_pairs(b["front"], b["back"])
        stands.append(stand(dict(f=fr, b=bk, seat=b["seat"], base="bowl", tunnels=b.get("tunnels", [])), hs, z, "bowl", True))
    if "track" not in v:
        for n, s in enumerate(v.get("stands", [])):
            stands.append(stand(s, hs, z, f"stand {n}"))
    if "hall" in v:
        hall, seats = arena(v, v["hall"], hs, x, y)
        stands += seats
        wall = Polygon(hall["ring"])
        built = unary_union([g for g, _, _ in mapped]).difference(wall.buffer(0.12, join_style="mitre")).buffer(-1.6, join_style="mitre").buffer(1.6, join_style="mitre")
        doors, alleys = entrances(v, hall["ring"], built)
        edge = np.array(hall["ring"])
        for q, _, m in doors:
            e = unit(edge[(q + 1) % len(edge)] - edge[q])
            o = np.array([-e[1], e[0]])
            alleys.append(LineString([m - o * 0.5, m + o * 6.0]).buffer(3.4, cap_style="flat"))
        alleys = unary_union(alleys)
        for g, b, i in mapped:
            if g.intersection(wall).area < 3.0 and not g.intersects(alleys):
                continue
            q = g.representative_point()
            out.setdefault("drop", []).append([round(q.x, 2), round(q.y, 2)])
            left = g.difference(wall.buffer(0.12, join_style="mitre")).difference(alleys)
            for part in parts_of(left.buffer(-1.6, join_style="mitre").buffer(1.6, join_style="mitre"), 45.0):
                part = part.intersection(left)
                for one in parts_of(part, 45.0):
                    for piece in no_holes(one):
                        pts = piece.buffer(-1.0)
                        if pts.is_empty:
                            continue
                        rng = np.random.default_rng(1)
                        bx = pts.bounds
                        xy = [q for q in rng.uniform(bx[:2], bx[2:], (160, 2)) if pts.contains(Point(q))][:60]
                        low = float(np.median([ground(*q) for q in along(np.array(piece.buffer(3).exterior.coords), 14)]))
                        top = float(np.median([hs.at(*q, 1.0, 0.7) for q in xy])) if hs and xy else low + 6.0
                        top = max(low + 3.6, min(top, low + 60))
                        houses.append({"o": ringlist(piece, 0.3), "b": round(b["b"], 2), "t": round(top, 2), "k": "annex", "c": b["c"]})
        rooms, flights = hall_rooms(v, v["hall"], hall, stands, doors)
        out["hall"] = hall
        cut = [wall.buffer(-0.12, join_style="mitre")]
        pad = []
    else:
        solid = [outline(s) for s in stands if s["base"] in ("solid", "bank", "bowl")]
        level = [f["pad"] for f in fields]
        every = unary_union(solid + level)
        shut = every.buffer(4.0, join_style="mitre").buffer(-4.0, join_style="mitre") if "track" not in v else every
        cut = [Polygon(q.exterior) for q in parts_of(shut, 20)]
        flat = unary_union(cut).difference(unary_union(solid)) if solid else unary_union(cut)
        pad = [r for q in parts_of(flat, 0.5) for r in no_holes(q)]
        seated = unary_union([outline(s) for s in stands]) if stands else Polygon()
        all_ = unary_union([seated, *cut])
        shut = [Polygon(o).buffer(0) for o, _ in v.get("houses", [])]
        for g, _, _ in mapped:
            if any(g.contains(q) for q in drops):
                continue
            left = g.difference(all_.buffer(0.3))
            # (What is left of a building that reaches under the seats, see below.)
            shut.append(left if g.intersection(all_).area < min(max(6.0, 0.12 * g.area), 12.0) else unary_union(parts_of(left.buffer(-2.2, join_style="mitre").buffer(2.2, join_style="mitre"), 110.0)))
        shut = unary_union(shut).difference(all_.buffer(0.3))
        for s in stands:
            q = np.array(s["p"])
            back = [ground(*(np.array(a[2:4]) + unit(np.array(a[2:4]) - np.array(a[:2])) * 4.0)) for a in s["p"]]
            low = float(np.median(back))
            s["ground"] = round(low, 2)
            if s["base"] == "deck":
                deck_ways(s, low, flights)
            else:
                stands_rooms(v, s, low, z, rooms, flights, shut)
            if s["base"] == "bowl":
                s["gaps"], s["gates"] = [], []
            for t in s["tunnels"]:
                k = int(np.argmin([np.hypot(a[0] - t[0], a[1] - t[1]) for a in s["p"]]))
                g = gap(s, k, z, 4.4, clear=3.2, low=0)
                if g:
                    s["gaps"].append(g)
        # The map's own buildings where the seats are now.
        whole = unary_union([seated, *cut])
        fix = [(Polygon(o).buffer(0), k) for o, k in v.get("houses", [])]
        keep = [Point(q) for q in v.get("keep", [])]
        for g, b, i in mapped:
            over = g.intersection(whole).area
            if any(g.contains(q) for q in keep):
                continue
            hit = any(g.contains(q) for q in drops)
            if not hit and over < min(max(6.0, 0.12 * g.area), 12.0) and not any(g.intersection(h).area > 0.3 * g.area for h, _ in fix):
                if over > 4.0:
                    print(f"    ! {b['c'] or 'building'} at {g.centroid.x:.0f}, {g.centroid.y:.0f} reaches {over:.0f} m2 into the seats")
                continue
            q = g.representative_point()
            out.setdefault("drop", []).append([round(q.x, 2), round(q.y, 2)])
            left = g.difference(whole.buffer(0.3)).difference(unary_union([h for h, _ in fix])) if fix else g.difference(whole.buffer(0.3))
            for part in parts_of(left.buffer(-2.2, join_style="mitre").buffer(2.2, join_style="mitre"), 110.0):
                for piece in no_holes(part):
                    if hit and piece.area < 0.5 * g.area:
                        continue
                    if hit:
                        continue
                    fix.append((piece, "annex"))
        for g, k in fix:
            pts = g.buffer(-1.0)
            rng = np.random.default_rng(1)
            bx = pts.bounds
            xy = [q for q in rng.uniform(bx[:2], bx[2:], (260, 2)) if pts.contains(Point(q))][:80]
            low = float(np.median([ground(*q) for q in along(np.array(g.buffer(3).exterior.coords), 14)]))
            top = float(np.median([hs.at(*q, 1.0, 0.7) for q in xy])) if hs and xy else low + 6.0
            if top - low < 2.4:
                continue
            houses.append({"o": ringlist(g, 0.2), "b": round(low - 0.6, 2), "t": round(max(low + 3.4, top), 2), "k": k, "c": "stadium_house"})
            print(f"    house {k} {g.area:.0f} m2 at {g.centroid.x:.0f}, {g.centroid.y:.0f}  +{top - low:.1f}")
        for quad, floors in v.get("boxes", []):
            boxes.append(press_box(quad, floors, stands, fields, z))
            b = boxes[-1]
            up = max(map_height(x + a, y + o) or 0.0 for a, o in along(np.array(b["p"] + b["p"][:1]), 24))
            if up > b["z"] - 0.2:
                # Dug into the hill behind the seats.
                hollow = unary_union([Polygon(b["p"]).buffer(-0.05), LineString(b["p"][:2]).buffer(0.4), *cut])
                cut = [Polygon(q.exterior) for q in parts_of(hollow, 20)]
                print(f"    press box {up - b['z']:.1f} m in the ground")
            for h in houses:
                # A house that is higher than the box's floor leaves room for it.
                if h["t"] > boxes[-1]["z"] - 0.3:
                    left = max(parts_of(Polygon(h["o"]).buffer(0).difference(Polygon(boxes[-1]["p"]).buffer(0.25, join_style="mitre"))), key=lambda g: g.area, default=None)
                    if left is not None:
                        h["o"] = ringlist(left, 0.1)
        out["boards"] = [board(b, hs, ground, stands, fields) for b in v.get("boards", [])]
        out["lights"] = towers(v, x, y, fields, stands, houses, mapped, ground, whole)
    if not out.get("drop"):
        out["drop"] = []
    out["fields"] = [{"k": f["k"], "c": [round(float(q), 2) for q in f["c"]], "d": [round(float(q), 5) for q in f["d"]], "l": round(f["l"], 2), "w": round(f["w"], 2), "z": round(f["z"], 2),
                      **({"track": [round(q, 2) for q in f["track"]]} if "track" in f else {}),
                      **({"fence": [[round(float(a), 2), round(float(b), 2)] for a, b in f["fence"]]} if "fence" in f else {}),
                      "pad": ringlist(f["pad"], 0.1)} for f in fields]
    if "hall" in out:
        f = out["hall"].pop("floor")
        out["fields"] = [{"k": f["k"], "c": [round(float(q), 2) for q in f["c"]], "d": [round(float(q), 5) for q in f["d"]], "l": f["l"], "w": f["w"], "z": round(f["z"], 2),
                          "pad": ringlist(f["pad"], 0.02)}]
        pad = [f["pad"]]
        out["hall"]["street"] = round(out["hall"]["street"], 2)
        out["hall"]["ring"] = [[round(a, 2), round(b, 2)] for a, b in out["hall"]["ring"]]
        for w in ("way", "below"):
            if w in out["hall"]:
                out["hall"][w] = {"z": round(out["hall"][w]["z"], 2), "in": [[round(a, 2), round(b, 2)] for a, b in out["hall"][w]["in"]]}
    out["pads"] = [{"o": ringlist(q, 0.02), "z": out["fields"][0]["z"]} for q in pad if q.area > 0.5] if out["fields"] else []
    out["cut"] = [ringlist(q, 0.05) for q in cut]
    out["stands"] = [{**{k: w for k, w in s.items() if k not in ("tunnels", "p", "roof")}, "roof": round(float(s["roof"]), 2),
                      "p": [[round(float(q), 2) for q in a] for a in s["p"]]} for s in stands]
    for s in out["stands"]:
        for k in ("clear", "floor"):
            if k in s:
                s[k] = round(s[k], 3)
    out["rooms"] = [{**r, "z": round(r["z"], 2), "p": [[round(a, 2), round(b, 2)] for a, b in r["p"]]} for r in rooms]
    out["flights"] = [{**f, "a": [round(q, 2) for q in f["a"]], "b": [round(q, 2) for q in f["b"]], "z0": round(f["z0"], 2), "z1": round(f["z1"], 2),
                       **({"land": [[round(a, 2), round(b, 2)] for a, b in f["land"]]} if "land" in f else {})} for f in flights]
    out["houses"], out["boxes"] = houses, boxes
    kinds = {}
    for r in rooms:
        kinds[r["k"]] = kinds.get(r["k"], 0) + 1
    print(f"    rooms {len(rooms)} {kinds}  stairs {len(flights)}  gaps {[len(s.get('gaps', [])) for s in stands]}  drops {len(out['drop'])} houses {len(houses)}")
    return out, (p, z if z is not None else out["fields"][0]["z"] if out["fields"] else 0.0)


def press_box(quad, floors, stands, fields, z):
    """[corners, the first two toward the field], floor, floors: just over the last row it stands on."""
    q = np.array(quad, float)
    c = fields[0]["c"] if fields else np.zeros(2)
    if fields and fields[0]["k"] in ("baseball", "softball"):
        c = c + fields[0]["d"] * 25
    if not fields:
        c = np.zeros(2)
    e = [(np.hypot(*((q[k] + q[(k + 1) % 4]) / 2 - c)), k) for k in range(4)]
    long_ = sorted(range(4), key=lambda k: -np.hypot(*(q[(k + 1) % 4] - q[k])))[:2]
    k = min((a for a in e if a[1] in long_))[1]
    q = np.roll(q, -k, axis=0)
    m = q.mean(axis=0)
    top = max((float(np.interp(1.0, AT, a[4:9])) for s in stands for a in s["p"] if np.hypot(a[2] - m[0], a[3] - m[1]) < 26), default=z + 4.0)
    # It stands right behind the last row, so that one can walk in from there.
    e, out = unit(q[1] - q[0]), unit((q[0] + q[1]) / 2 - (q[2] + q[3]) / 2)
    wide = np.hypot(*(q[1] - q[0]))
    into = [-np.dot(np.array(a[2:4]) - q[0], out) for s in stands for a in s["p"] if -0.5 < np.dot(np.array(a[2:4]) - q[0], e) < wide + 0.5 and abs(a[8] - top) < 2.5]
    into = [d for d in into if -3 < d < 10]
    if into and max(into) > 0:
        print(f"    press box {max(into) + 0.05:.1f} m back")
        q = q - out * (max(into) + 0.05)
    front = [a[8] for s in stands for a in s["p"] if 0.9 < np.dot(np.array(a[2:4]) - q[0], e) < wide - 0.9 and abs(np.dot(np.array(a[2:4]) - q[0], out)) < 3 and abs(a[8] - top) < 2.5]
    if front:
        top = max(front)
    return {"p": [[round(float(a), 2), round(float(b), 2)] for a, b in q], "z": round(top + 0.15, 2), "n": floors}


def board(b, hs, ground, stands, fields):
    bx, by, turn, w = b
    if fields and "fence" in fields[0]:
        # Behind the fence, not in front of it.
        away = unit(np.array([bx, by]) - fields[0]["c"])
        while fields[0]["pad"].buffer(1.6).contains(Point(bx, by)):
            bx, by = bx + away[0], by + away[1]
    g = ground(bx, by)
    over = [a[8] for s in stands for a in s["p"] if np.hypot(a[2] - bx, a[3] - by) < 9]
    foot = max([g + 4.5, *[o + 2.5 for o in over]])
    return [round(float(bx), 2), round(float(by), 2), round(float(turn), 1), w, round(w * 0.38, 2), round(foot, 2), round(g, 2)]


def towers(v, x, y, fields, stands, houses, mapped, ground, whole):
    want = v.get("lights", 0)
    if not want or not fields:
        return []
    out = []
    if want == "rim":
        for s in stands:
            if s["base"] in ("bowl", "deck") and (s["base"] == "bowl" or len(stands) > 2):
                for q in s["p"][:: 4]:
                    o = unit(np.array(q[2:4]) - np.array(q[:2]))
                    a = np.array(q[2:4]) + o * 0.7
                    out.append([round(float(a[0]), 2), round(float(a[1]), 2), round(q[8] - 1.0, 2), 11.0, 1])
        return out
    f = fields[0]
    c, d = f["c"], f["d"]
    s = np.array([d[1], -d[0]])
    built = unary_union([whole, *[Polygon(h["o"]).buffer(0) for h in houses], *[g for g, _, _ in mapped]])
    if f["k"] in ("baseball", "softball"):
        r = np.hypot(*(np.array(f["fence"][12]) - c)) / 122.0
        guess = [(turned(math.degrees(math.atan2(*d)) + a), q * r) for a, q in ((62, 42), (-62, 42), (49, 88), (-49, 88), (22, 128), (-22, 128))][: want]
        guess = [(c + e * q, e) for e, q in guess]
    else:
        t = (-0.42, 0.0, 0.42) if want == 6 else (-0.3, 0.3)
        guess = [(c + s * k * (f["w"] / 2 + 12) + d * q * f["l"], s * k) for k in (1, -1) for q in t]
    lit = lamps() - (x, y)
    for a, e in guess:
        for q in np.arange(0, 60, 1.5):
            b = a + e * q
            if not built.intersects(Point(b).buffer(1.6)):
                break
        near = lit[np.hypot(*(lit - b).T) < 16]
        if len(near):
            m = near[np.argmin(np.hypot(*(near - b).T))]
            if not built.intersects(Point(m).buffer(1.2)):
                b = m
        h = 30.0 if v["seats"] > 9000 else (24.0 if v["seats"] > 2500 else 18.0)
        out.append([round(float(b[0]), 2), round(float(b[1]), 2), round(ground(*b), 2), h, 0])
    return out


def race_track(v, hs):
    """A banked oval between two lines: [[outer x, y, z, inner x, y, z], ...], from the scan."""
    line = np.array(v["track"], float)
    ring = np.vstack([line, line[:1]])
    n = 120
    c = along(ring, n)[:-1]
    # Round off the corners of what was written down.
    for _ in range(3):
        c = (np.roll(c, 1, axis=0) + 2 * c + np.roll(c, -1, axis=0)) / 4
    at = np.arange(-48, 10, 1.0)
    rows, wide = [], 22.0
    sides = []
    for k in range(n):
        e = unit(c[(k + 1) % n] - c[k - 1])
        m = np.array([e[1], -e[0]])
        sides.append(m if np.dot(m, c[k]) > 0 else -m)
    # The inner edge: where the ground starts to rise. The wall is as far from there as the track is wide.
    seen = np.array([[hs.at(*(p + m * q), 1.5, 0.4) for q in at] for p, m in zip(c, sides)])
    low = np.median(seen[:, :12], axis=1)
    inner = np.array([at[np.argmax(h[8:] > z + 0.35) + 8] for h, z in zip(seen, low)])
    tilt = np.array([np.degrees(np.arctan((np.interp(q + 15, at, h) - np.interp(q + 3, at, h)) / 12)) for q, h in zip(inner, seen)])

    def soft(a, r):
        a = np.median([np.roll(a, q) for q in range(-r, r + 1)], axis=0)
        return np.mean([np.roll(a, q) for q in range(-3, 4)], axis=0)

    low, inner, tilt = soft(low, 3), soft(inner, 5), np.clip(soft(tilt, 4), 4, 19)
    for p, m, z, q, t in zip(c, sides, low, inner, tilt):
        a, b = p + m * (q + wide), p + m * q
        rows.append([*a, z + wide * np.tan(np.radians(t)), *b, z])
    rows = np.array(rows)
    print(f"    track {np.hypot(*np.diff(rows[:, :2], axis=0).T).sum():.0f} m round, banked {tilt.round(0)[::8]}")
    return {"p": [[round(float(q), 2) for q in r[:6]] for r in rows], "z": round(float(np.median(rows[:, 5])), 2)}


# ------------------------------------------------------------------ to look at

COLORS = {"concession": "#e07b39", "restroom": "#4aa3df", "store": "#b05cc6", "locker": "#5cb85c", "bar": "#c0392b", "zamboni": "#17becf"}


def look(out, scan_, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import Polygon as Patch
    p, z = scan_
    fig, ax = plt.subplots(figsize=(11, 11))
    if p is not None:
        k = np.random.default_rng(0).permutation(len(p))[:260000]
        ax.scatter(p[k, 0], p[k, 1], c=p[k, 2] - z, s=0.25, cmap="turbo", vmin=-2, vmax=26, alpha=0.5)
    for q in out["cut"]:
        ax.add_patch(Patch(q, fill=False, ec="white", lw=1.0))
    way = np.array(out["track"]["p"]) if "track" in out else np.zeros((0, 6))
    for q in way:
        ax.plot(q[[0, 3]], q[[1, 4]], "k-", lw=1)
    for q in out["pads"]:
        ax.add_patch(Patch(q["o"], fc="#2e8b57", ec="none", alpha=0.35))
    for s in out["stands"]:
        for q in s["p"]:
            ax.plot([q[0], q[2]], [q[1], q[3]], color="k", lw=0.5)
        a = np.array(s["p"] + (s["p"][:1] if s["closed"] else []))
        ax.plot(a[:, 0], a[:, 1], "w-", lw=1.6)
        ax.plot(a[:, 2], a[:, 3], "k-", lw=1.6)
        for g in s.get("gaps", []):
            q = np.array(s["p"][g[0]])
            t0, t1 = g[1] / s["n"], g[2] / s["n"]
            ax.plot([q[0] + (q[2] - q[0]) * t0, q[0] + (q[2] - q[0]) * t1], [q[1] + (q[3] - q[1]) * t0, q[1] + (q[3] - q[1]) * t1], color="magenta", lw=4)
    for f in out["fields"]:
        ax.plot(*f["c"], "w+", ms=12)
        ax.plot([f["c"][0], f["c"][0] + f["d"][0] * 20], [f["c"][1], f["c"][1] + f["d"][1] * 20], "w-")
        if f["w"]:
            d = np.array(f["d"])
            s = np.array([d[1], -d[0]])
            ax.add_patch(Patch([np.array(f["c"]) + d * a * f["l"] / 2 + s * b * f["w"] / 2 for a, b in ((-1, -1), (-1, 1), (1, 1), (1, -1))], fill=False, ec="yellow"))
        if "fence" in f:
            a = np.array(f["fence"])
            ax.plot(a[:, 0], a[:, 1], "y-")
    for r in out["rooms"]:
        ax.add_patch(Patch(r["p"], fc=COLORS.get(r["k"], "#cccccc"), ec="k", lw=0.6, alpha=0.8 if r["z"] >= z + 2.5 or "hall" not in out else 0.45))
        a, b = np.array(r["p"][0]), np.array(r["p"][1])
        ax.plot(*((a + b) / 2), "k.", ms=3)
    for f in out["flights"]:
        ax.annotate("", f["b"], f["a"], arrowprops=dict(arrowstyle="->", color="red", lw=2))
    for h in out["houses"]:
        ax.add_patch(Patch(h["o"], fill=False, ec="orange", lw=1.5))
    for h in out["boxes"]:
        ax.add_patch(Patch(h["p"], fill=False, ec="red", lw=1.5))
    for b in out.get("boards", []):
        a = turned(b[2])
        s = np.array([a[1], -a[0]]) * b[3] / 2
        ax.plot([b[0] - s[0], b[0] + s[0]], [b[1] - s[1], b[1] + s[1]], color="red", lw=3)
    for l in out.get("lights", []):
        ax.plot(l[0], l[1], "o", color="yellow", mec="k", ms=5)
    if "hall" in out:
        r = np.array(out["hall"]["ring"])
        for q, t in out["hall"]["doors"]:
            e = unit(r[(q + 1) % len(r)] - r[q])
            ax.plot(*(r[q] + e * t), "s", color="cyan", mec="k", ms=9)
    every = np.vstack([np.array(q) for q in out["cut"]] + [np.array(s["p"])[:, 2:4] for s in out["stands"]] + [np.array(h["o"]) for h in out["houses"]] + [way[:, :2]])
    lo, up = every.min(axis=0) - 8, every.max(axis=0) + 8
    ax.set_xlim(lo[0], up[0])
    ax.set_ylim(lo[1], up[1])
    ax.set_aspect("equal")
    ax.set_facecolor("#444444")
    ax.set_title(f"{out['key']}: {out['name']}")
    fig.savefig(path, dpi=70, bbox_inches="tight")
    plt.close(fig)


def one(key):
    """Never stops the others: what went wrong is printed at the end."""
    said = io.StringIO()
    try:
        with contextlib.redirect_stdout(said):
            out, s = lay_out(key)
    except Exception:
        print(said.getvalue() + traceback.format_exc(), flush=True)
        return None
    print(said.getvalue(), end="", flush=True)
    (CACHE / "look").mkdir(exist_ok=True)
    look(out, s, CACHE / "look" / f"{key}.png")
    return out


def start(cache):
    global CACHE
    CACHE = Path(cache)


def share(places):
    """Two halls in one building of the map: what each made of the rest of it leaves out the other hall and is there once."""
    def there(v, ring):
        return Polygon([(a + v["at"][0], b + v["at"][1]) for a, b in ring]).buffer(0)

    halls = {v["key"]: there(v, v["hall"]["ring"]) for v in places if "hall" in v}
    done = []
    for v in places:
        near = [h for k, h in halls.items() if k != v["key"] and h.distance(Point(v["at"])) < 400]
        near += [h for k, h in done if k != v["key"] and h.distance(Point(v["at"])) < 400]
        houses = []
        for h in v["houses"]:
            g = there(v, h["o"])
            if h["k"] == "annex" and any(g.intersection(o).area > 1.0 for o in near):
                left = g.difference(unary_union(near).buffer(0.12, join_style="mitre"))
                for part in parts_of(left.buffer(-1.6, join_style="mitre").buffer(1.6, join_style="mitre").intersection(left), 45.0):
                    for one in no_holes(part):
                        houses.append({**h, "o": ringlist(affinity.translate(one, -v["at"][0], -v["at"][1]), 0.1)})
                        done.append((v["key"], one))
                print(f"{v['key']}: a house of {g.area:.0f} m2 now {sum(there(v, q['o']).area for q in houses):.0f} m2 in {len(houses)}")
            else:
                houses.append(h)
                done.append((v["key"], g))
        v["houses"] = houses


def main():
    what, cache, keys = sys.argv[1], sys.argv[2], sys.argv[3:]
    start(cache)
    if what == "pull":
        pull()
        return
    keys = keys or list(VENUES)
    with ProcessPoolExecutor(3, initializer=start, initargs=(cache,)) as ex:
        got = list(ex.map(one, keys))
    bad = [k for k, g in zip(keys, got) if g is None]
    got = [g for g in got if g is not None]
    if len(got) != len(VENUES) and OUT.exists():
        old = {q["key"]: q for q in json.loads(OUT.read_text())["places"]}
        got = [q for k, q in {**old, **{g["key"]: g for g in got}}.items() if k in VENUES]
        got.sort(key=lambda q: list(VENUES).index(q["key"]))
    share(got)
    OUT.write_text(json.dumps({"places": got}, separators=(",", ":")))
    print(len(got), "places", OUT.stat().st_size // 1024, "KB")
    if bad:
        raise SystemExit("went wrong: " + " ".join(bad))


def pull():
    """Scans, outlines of the fields (OpenStreetMap by way of Overture) and the map packs into CACHE."""
    import urllib.request
    import pyarrow.compute as pc
    import pyarrow.dataset as ds
    import pyarrow.parquet as pq
    from sources import OVERTURE_BUCKET, OVERTURE_RELEASE, _s3
    (CACHE / "scan").mkdir(parents=True, exist_ok=True)
    (CACHE / "packs").mkdir(exist_ok=True)
    box = (-90.5, 41.6, -82.3, 48.4)
    for name, kind, extra in (("land_use", "land_use", None), ("infra", "infrastructure", pc.field("class") == "lighting")):
        if not (CACHE / f"{name}.parquet").exists():
            d = ds.dataset(f"{OVERTURE_BUCKET}/release/{OVERTURE_RELEASE}/theme=base/type={kind}/", filesystem=_s3(), format="parquet")
            f = (pc.field("bbox", "xmin") < box[2]) & (pc.field("bbox", "xmax") > box[0]) & (pc.field("bbox", "ymin") < box[3]) & (pc.field("bbox", "ymax") > box[1])
            f = f & (extra if extra is not None else pc.field("class").isin(["pitch", "track"]))
            pq.write_table(d.to_table(columns=["id", "geometry", "class", "source_tags"], filter=f), CACHE / f"{name}.parquet")
    for v in VENUES.values():
        x, y = LL.transform(v["lon"], v["lat"])
        for a in (-1, 1):
            for b in (-1, 1):
                i, j = int((x + a * (v["r"] + 60)) // 1000) // 32, int((y + b * (v["r"] + 60)) // 1000) // 32
                f = CACHE / "packs" / f"r{i}_{j}.zip"
                if not f.exists():
                    urllib.request.urlretrieve(PACKS + f.name, f)
        print(v["key"], "no scan" if scan(v) is None else "")


if __name__ == "__main__":
    main()
