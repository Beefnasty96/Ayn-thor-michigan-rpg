"""The ground of every airport in Michigan, for the game: game/data/airfields/{i}_{j}.json, one file for 8 by 8 tiles.

    python tools/airfields.py --cache cache --packs DIR --out game/data/airfields [--only DTW --preview x.png]

Runways, taxiways and aprons are where airport_list.py finds them. What is painted on them follows the FAA's rules for markings
(AC 150/5340-1): numbers from the runway's name, threshold bars by its width, center lines, the blocks where planes touch down,
chevrons on the ground beyond the ends, yellow lines on taxiways and where a plane must stop before a runway. Lights, signs, antennas
and windsocks stand where the rules want them. Guessed: how wide some runways are, which planes are parked where.

A tile: {"p": pavement, "l": what the ground under it is, "m": paint, "t": things, "f": fences}, in centimeters from the tile's
north west corner, x to the east and y to the south. Angles are degrees in the same directions.
  p: [[surface, the way its slabs lie, [row, from, to, ...] cells of the ground's grid that are all paved, [outlines in the other cells]], ...]
     surface 0 runway of asphalt, 1 of concrete, 2 taxiway of asphalt, 3 taxiways and aprons of concrete, 4 apron of asphalt
  l: {what: [row, from, to, ...]} on the 256 x 256 grid of the land cover: "a" asphalt, "c" concrete, "g" mown grass, "u" mown grass
     also where the map has asphalt
  m: [[color, x, y, x, y, ..., width]]: lines. Colors: 0 white, 1 yellow, 2 rubber, 3 red, 4 blue
  t: [[kind, x, y, angle, more], ...], see Airfields.plan
  f: [[1 for barbed wire on top, x, y, ...]]: fences
index.json: [[code, name, city, kind, x, y, arrive x, arrive y, angle], ...] in map coordinates."""
from __future__ import annotations

import argparse
import json
import math
import re
import struct
import zipfile
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq
import shapely

import airport_list as al
from build_tiles import TILE, TO_M
from schools import luck

REGION = 8
N, M = 128, 256                # cells of the ground and of the land cover along a tile
WHITE, YELLOW, RUBBER, RED, BLUE = range(5)
DASH, GAP = 36.6, 24.4         # of a runway's center line
WATER = 8
WOODS = 1
CELLS = shapely.box(np.tile(np.arange(N), N) * TILE / N, TILE - (np.repeat(np.arange(N), N) + 1) * TILE / N, (np.tile(np.arange(N), N) + 1) * TILE / N, TILE - np.repeat(np.arange(N), N) * TILE / N)

# Strokes of the signs that are painted on runways, 6.1 m wide and 18.3 m tall: 0 to 1 across, 0 to 1 up.
GLYPHS = {
    "0": [[0, 0, 0, 1, 1, 1, 1, 0, 0, 0]], "1": [[0.5, 0, 0.5, 1, 0.12, 0.8]], "2": [[0, 1, 1, 1, 1, 0.55, 0, 0, 1, 0]], "3": [[0, 1, 1, 1, 0.4, 0.58, 1, 0.42, 1, 0, 0, 0]],
    "4": [[0.8, 0, 0.8, 1, 0, 0.32, 1, 0.32]], "5": [[1, 1, 0, 1, 0, 0.55, 1, 0.55, 1, 0, 0, 0]], "6": [[1, 1, 0, 0.55, 0, 0, 1, 0, 1, 0.5, 0, 0.5]], "7": [[0, 1, 1, 1, 0.3, 0]],
    "8": [[0, 0, 0, 1, 1, 1, 1, 0, 0, 0], [0, 0.52, 1, 0.52]], "9": [[0, 0, 1, 0.45, 1, 1, 0, 1, 0, 0.5, 1, 0.5]],
    "L": [[0, 1, 0, 0, 1, 0]], "R": [[0, 0, 0, 1, 1, 1, 1, 0.5, 0, 0.5], [0.4, 0.5, 1, 0]], "C": [[1, 1, 0, 1, 0, 0, 1, 0]]}

# Planes: name -> (span, length). The order is that of TYPES in plane_kit.gd.
PLANES = [("trainer", 11.0, 8.3), ("lowwing", 10.7, 7.3), ("cub", 10.7, 6.8), ("twin", 12.4, 9.8), ("ultralight", 9.4, 5.6), ("glider", 15.0, 6.8), ("heli", 10.8, 11.6), ("kingair", 16.6, 13.4), ("feeder", 15.9, 11.5),
          ("jet", 14.8, 14.6), ("bigjet", 23.0, 24.0), ("crj", 21.2, 26.8), ("ejet", 26.0, 31.7), ("narrow", 35.8, 38.0), ("wide", 60.0, 62.0), ("cargo", 47.6, 54.9), ("warbird", 11.3, 9.8), ("bomber", 31.6, 22.7), ("seaplane", 11.0, 9.0)]
KIND = {p[0]: k for k, p in enumerate(PLANES)}


class Cover:
    """The land cover of the map packs."""

    def __init__(self, packs: Path):
        self.packs, self.tiles = packs, {}

    def tile(self, i, j):
        if (i, j) not in self.tiles:
            raw = None
            path = self.packs / f"r{i // 32}_{j // 32}.zip"
            if path.exists():
                with zipfile.ZipFile(path) as z:
                    try:
                        raw = z.read(f"tiles/{i}_{j}.bin")
                    except KeyError:
                        pass
            if raw is not None:
                n, m = struct.unpack_from("<HH", raw, 4)
                raw = np.frombuffer(raw, "u1", m * m, 16 + (n + 1) ** 2 * 2).reshape(m, m) & 127
            self.tiles[i, j] = raw
        return self.tiles[i, j]

    def at(self, x, y):
        i, j = int(x // TILE), int(y // TILE)
        t = self.tile(i, j)
        if t is None:
            return WATER
        m = len(t)
        return int(t[min(int((j + 1 - y / TILE) * m), m - 1), min(int((x / TILE - i) * m), m - 1)])


def unit(deg):
    return np.array([math.cos(math.radians(deg)), math.sin(math.radians(deg))])


def left(e):
    return np.array([-e[1], e[0]])


def rect(p, e, long, wide):
    """A rectangle round p, `long` along e."""
    a, b = e * long / 2, left(e) * wide / 2
    return shapely.Polygon([p + a + b, p - a + b, p - a - b, p + a - b])


class Field:
    """All that one airport puts on the ground."""

    def __init__(self, a, world):
        self.a, self.w = a, world
        self.lines, self.things, self.fences = [], [], []
        self.solid, self.turf = [], []
        self.key = a["code"] or f"{a['xy'][0]:.0f}"

    def line(self, col, pts, wide):
        self.lines.append((col, np.array(pts, float), wide))

    def put(self, kind, p, e, *more):
        self.things.append((kind, np.array(p, float), math.degrees(math.atan2(e[1], e[0])), more))

    # .............................................................. pavement

    def lay(self):
        a, w = self.a, self.w
        self.solid = [r for r in a["runways"] if r.surf != "grass"]
        self.turf = [r for r in a["runways"] if r.surf == "grass"]
        grass = lambda r: bool(al.GRASS.search(r["surface"]))  # noqa: E731
        by = defaultdict(list)
        for r in self.solid:
            by[1 if r.surf == "concrete" else 0].append(r.box())
            for k, end in enumerate((r.a, r.b)):
                if r.stops[k] > 5:
                    e = r.e * (-1 if k == 0 else 1)
                    by[1 if r.surf == "concrete" else 0].append(rect(end + e * r.stops[k] / 2, e, r.stops[k], r.width))
        self.runway = shapely.union_all(by[0] + by[1]) if self.solid else shapely.Polygon()
        big = a["kind"] == "c" or any(r.width > 40 for r in self.solid)
        self.ways = []                       # yellow lines: (line, name)
        mown = [r.box(8.0, 15.0) for r in self.turf]
        near = shapely.union_all([r.box(60, 200) for r in self.solid]) if self.solid else shapely.Polygon()
        for t in a["taxi"]:
            g = t["g"]
            if g.length < 5:
                continue
            wide = 0.0
            m = re.match(r"[\d.]+", t["tags"].get("width", ""))
            if m:
                wide = float(m[0])
            lane = t["c"] == "taxilane" or not t["tags"].get("ref")
            if not 4 <= wide <= 40:
                wide = (15.0 if lane else 22.9) if big and near.intersects(g) else (12.2 if lane else 15.2) if big else 10.7
            if grass(t):
                mown.append(g.buffer(wide / 2 + 3, cap_style="flat"))
                continue
            by[3 if "concrete" in t["surface"] else 2].append(g.buffer(wide / 2, cap_style="round", quad_segs=3))
            self.ways.append((g, t["tags"].get("ref", ""), wide))
        for p in a["aprons"]:
            if grass(p):
                mown.append(p["g"].buffer(0))
            else:
                by[3 if "concrete" in p["surface"] or (big and "asphalt" not in p["surface"] and p["g"].area > 12000) else 4].append(p["g"].buffer(0))
        self.apron = shapely.union_all([g for k in (3, 4) for g in by[k]]) if by[3] or by[4] else shapely.Polygon()
        # Airliners at the gates. The map's aprons often end some meters before the building: they are drawn on to it.
        self.all = shapely.union_all([g for k in by for g in by[k]]) if by else shapely.Polygon()
        self.stands, self.used = [], []
        if a["gates"]:
            self.used += self.gates()
        elif a["kind"] == "c":
            self.used += self.at_terminal()
        by[3] += [u.buffer(14).buffer(-6) for u in self.used]
        self.apron = shapely.union_all([g for k in (3, 4) for g in by[k]]) if by[3] or by[4] else shapely.Polygon()
        # Every place is paved once: runways first, and nothing under buildings.
        done = shapely.Polygon()
        out = {}
        for k in (1, 0, 3, 2, 4):
            g = shapely.union_all(by[k]) if by[k] else shapely.Polygon()
            out[k] = g.difference(done)
            done = done.union(g)
        hit = w.houses(done, 0.0)
        if len(hit):
            under = shapely.union_all(hit)
            out = {k: g if g.is_empty else g.difference(under) for k, g in out.items()}
        self.paved = {k: shapely.set_precision(g, 0.01).buffer(0) for k, g in out.items()}
        self.all = done
        self.mown = shapely.union_all(mown + [r.box(25 if r.width < 35 else 45, 40) for r in self.solid]) if mown or self.solid else shapely.Polygon()
        # The map packs have a strip of asphalt, 40 m wide, on every runway, whatever it is made of, and 18 m on taxiways.
        self.undo = shapely.union_all([rect((r.a + r.b) / 2, r.e, r.length + 44, 47) for r in a["runways"]] + [t["g"].buffer(13) for t in a["taxi"] if grass(t)] or [shapely.Polygon()]).difference(w.lots(self.a["part"]))

    def slabs(self, surface, p):
        """The way concrete is laid here: along the next runway."""
        runs_ = self.solid or self.a["runways"]
        r = min(runs_, key=lambda r: r.box().distance(p)) if runs_ else None
        return math.degrees(math.atan2(r.e[1], r.e[0])) if r else 0.0

    # .............................................................. paint

    def paint(self):
        for r in self.solid:
            self.runway_paint(r)
        self.taxi_paint()

    def runway_paint(self, r):
        e, n, L, W = r.e, left(r.e), r.length, r.width
        at = lambda s, t: r.a + e * s + n * t  # noqa: E731
        if r.closed:
            for s in np.arange(min(60, L / 2), L, 300.0):
                for k in (1, -1):
                    d = np.array([1, k]) / math.sqrt(2) * min(18.0, W * 0.45)
                    self.line(YELLOW, [at(s - d[0], -d[1]), at(s + d[0], d[1])], 1.8)
                    self.line(YELLOW, [at(s - d[0], -d[1]) + e * 1.8, at(s + d[0], d[1]) + e * 1.8], 1.8)
            return
        others = [q for q in self.solid if q is not r and not q.closed and (q.width, q.length) > (W, L)]
        cross = shapely.union_all([q.box(1.0) for q in others]) if others else shapely.Polygon()
        num = r.numbers()
        level = 2 if self.a["kind"] == "c" and W > 29 or W > 40 and L > 1700 else 1 if L > 1100 and W > 17 else 0
        starts = []
        items = []
        for k in (0, 1):
            s0 = r.shift[k]
            o = lambda s, t, k=k, s0=s0: at(s0 + s, -t) if k == 0 else at(L - s0 - s, t)  # noqa: E731   (s: from the threshold on, t: to the right as one lands)
            s = 6.1
            if s0 > 20:
                # Planes may not land here: a white bar across, arrows that point to it.
                for t in np.arange(-W / 2 + 1.5, W / 2 - 1.4, 1.5):
                    pass
                items.append((WHITE, [o(-1.5, -W / 2), o(-1.5, W / 2)], 1.8))
                for q in np.arange(-24.0, -s0 + 12, -45.0):
                    items.append((WHITE, [o(q - 20, 0), o(q, 0)], 0.6))
                    for t in (-3.4, 3.4):
                        items.append((WHITE, [o(q - 7, t), o(q, 0)], 0.6))
            if level > 0:
                bars = {18: 4, 23: 6, 30: 8, 45: 12, 60: 16}[min((18, 23, 30, 45, 60), key=lambda w: abs(w - W))]
                step = min(3.5, (W / 2 - 1.8) / (bars / 2 + 0.3))
                for q in range(bars // 2):
                    for sg in (-1, 1):
                        t = sg * (step * (q + 0.9))
                        items.append((WHITE, [o(s, t), o(s + 45.7 * (1 if level == 2 else 0.7), t)], step * 0.5))
                s += 45.7 * (1 if level == 2 else 0.7) + 12.2
            small = min(1.0, W / 26)
            tall, wide = 18.3 * max(small, 0.6), 6.1 * small
            word = num[k]
            for part in ([word[-1]] if word[-1].isalpha() else []) + [re.match(r"\d+", word)[0]]:
                full = len(part) * wide + (len(part) - 1) * 3.6 * small
                for q, c in enumerate(part):
                    x0 = -full / 2 + q * (wide + 3.6 * small)
                    for g in GLYPHS[c]:
                        p = [o(s + g[z + 1] * tall, x0 + g[z] * wide) for z in range(0, len(g), 2)]
                        items += [(WHITE, [p[z] - (p[z + 1] - p[z]) / np.hypot(*(p[z + 1] - p[z])) * 0.6 * small, p[z + 1] + (p[z + 1] - p[z]) / np.hypot(*(p[z + 1] - p[z])) * 0.6 * small], 1.35 * small) for z in range(len(p) - 1)]
                s += tall + 6.1
            starts.append(s0 + s + 6)
            if level > 0 and L - r.shift[0] - r.shift[1] > 1000:
                x = 311.0 if L > 1270 else 200.0
                ew = min(9.1, W * 0.2)
                for sg in (-1, 1):
                    for q in range(5):
                        items.append((WHITE, [o(x, sg * (W * 0.24 + ew / 5 * (q + 0.5))), o(x + (45.7 if W > 29 else 30.5), sg * (W * 0.24 + ew / 5 * (q + 0.5)))], ew / 5 + 0.02))
                if level == 2 and L > 1600:
                    for x, many in ((152, 3), (457, 2), (610, 2), (762, 1), (914, 1)):
                        if x < L / 2 - 270:
                            for sg in (-1, 1):
                                for q in range(many):
                                    items.append((WHITE, [o(x, sg * (W * 0.24 + 0.9 + q * 3.4)), o(x + 22.9, sg * (W * 0.24 + 0.9 + q * 3.4))], 1.8))
                # Black rubber where wheels touch down.
                many = 26 if level == 2 else 7
                for q in range(many):
                    u = [luck(self.key, r.ref, k, q, z) for z in range(4)]
                    gear = 2.0 + 2.6 * u[3] if level == 2 else 1.3
                    t = (gear if u[0] < 0.5 else -gear) + (u[1] - 0.5) * 2.2
                    x = 190 + 430 * (u[2] + u[1]) / 2
                    items.append((RUBBER, [o(x, t), o(x + 30 + 90 * u[3], t + (u[0] - 0.5))], 0.45 + 0.5 * u[1]))
            if r.stops[k] > 15:
                for q in np.arange(8.0, r.stops[k] - W * 0.18, 15.2):
                    for sg in (-1, 1):
                        items.append((YELLOW, [o(-s0 - q, 0), o(-s0 - q - W * 0.42, sg * W * 0.42)], 0.9))
        run = L - starts[0] - starts[1]
        many = int((run + GAP) // (DASH + GAP))
        if many > 0:
            gap = (run - many * DASH) / max(many - 1, 1) if many > 1 else 0
            for q in range(many):
                s = starts[0] + q * (DASH + gap)
                items.append((WHITE, [at(s, 0), at(s + DASH, 0)], 0.9 if level == 2 else 0.6))
        if level == 2 or W > 29:
            for sg in (-1, 1):
                items.append((WHITE, [at(0, sg * (W / 2 - 0.9)), at(L, sg * (W / 2 - 0.9))], 0.9))
        for col, pts, wide in items:
            self.clipped(col, pts, wide, cross)

    def clipped(self, col, pts, wide, away):
        g = shapely.LineString(pts)
        if not away.is_empty and away.intersects(g):
            g = g.difference(away)
        for p in shapely.get_parts(g):
            if p.geom_type == "LineString" and p.length > 0.4:
                self.line(col, np.array(p.coords), wide)

    def taxi_paint(self):
        a = self.a
        runs = [r for r in self.solid if not r.closed]
        inner = shapely.union_all([r.box(1.5, 0.0) for r in runs]) if runs else shapely.Polygon()
        for g, ref, wide in self.ways:
            self.clipped(YELLOW, np.array(g.simplify(0.12).coords), 0.3, inner)
        holds = []
        for r in runs:
            want = 76.0 if r.width > 40 and r.length > 1500 else 61.0 if r.width > 29 else 38.0
            # Nearer where a taxiway runs beside it.
            for g, ref, wide in self.ways:
                p = np.array(g.coords)
                for u, v in zip(p, p[1:]):
                    d = v - u
                    if np.hypot(*d) > 60 and abs(d @ left(r.e)) / np.hypot(*d) < 0.1:
                        off = abs(((u + v) / 2 - r.a) @ left(r.e))
                        if r.width < off < want + wide / 2 + 8:
                            want = max(r.width / 2 + 9, off - wide / 2 - 7)
            for sg in (-1, 1):
                off = left(r.e) * sg * want
                cut = shapely.LineString([r.a + off - r.e * 40, r.b + off + r.e * 40])
                for g, ref, wide in self.ways:
                    for p in shapely.get_parts(cut.intersection(g)):
                        if p.geom_type != "Point":
                            continue
                        p = np.array(p.coords[0])
                        s = g.project(shapely.Point(p))
                        d = np.array(g.interpolate(min(s + 1, g.length)).coords[0]) - np.array(g.interpolate(max(s - 1, 0)).coords[0])
                        d /= max(np.hypot(*d), 1e-6)
                        toward = -left(r.e) * sg
                        if abs(d @ toward) < 0.55 or any(np.hypot(*(p - q)) < 16 for q in holds) or any(q is not r and q.box(25).contains(shapely.Point(p)) for q in runs):
                            continue
                        d = d if d @ toward > 0 else -d
                        holds.append(p)
                        half = wide / 2
                        for q, dashed in ((0.0, False), (0.6, False), (1.2, True), (1.8, True)):
                            c = p + d * q
                            if not dashed:
                                self.line(YELLOW, [c - left(d) * half, c + left(d) * half], 0.3)
                            else:
                                for t in np.arange(-half, half - 0.4, 1.8):
                                    self.line(YELLOW, [c + left(d) * t, c + left(d) * min(t + 0.9, half)], 0.3)
                        # Which end is to the left of who waits here?
                        num = r.numbers()
                        text = f"{num[0]}-{num[1]}" if (r.a - r.b) @ left(d) > 0 else f"{num[1]}-{num[0]}"
                        for sg2 in (1, -1) if a["kind"] == "c" else (1,):
                            c = p + left(d) * sg2 * (half + 5.0) - d * 0.5
                            self.sign(c, -d, ([[ref, "b"]] if re.fullmatch(r"[A-Z]{1,2}\d{0,2}", ref) else []) + [[text, "r"]])
                        if a["kind"] == "c":
                            for sg2 in (-1, 1):
                                self.put("guard", p + left(d) * sg2 * (half + 2.4), -d)
        self.holds = holds
        # Names of the taxiways where they meet.
        if a["kind"] == "c" or len(self.ways) > 30:
            seen = []
            named = [(g, ref, wide) for g, ref, wide in self.ways if re.fullmatch(r"[A-Z]{1,2}\d{0,2}", ref)]
            tree = shapely.STRtree([g for g, _, _ in named]) if named else None
            for k, (g, ref, wide) in enumerate(named):
                for end in (0, -1):
                    p = np.array(g.coords[end])
                    if any(np.hypot(*(p - q)) < 70 for q in seen + holds) or inner.distance(shapely.Point(p)) < 40:
                        continue
                    for z in tree.query(shapely.Point(p), "dwithin", 0.5):
                        if named[z][1] != ref:
                            q = np.array(g.interpolate(min(28.0, g.length)).coords[0]) if end == 0 else np.array(g.interpolate(max(g.length - 28.0, 0)).coords[0])
                            d = (p - q) / max(np.hypot(*(p - q)), 1e-6)
                            self.sign(q + left(d) * (wide / 2 + 5), -d, [[ref, "b"], [named[z][1], "y"]])
                            seen.append(p)
                            break

    def sign(self, p, face, panels):
        if not self.busy(p, 1.6):
            self.put("sign", p, face, panels)

    def busy(self, p, r, grass=True):
        """Is there pavement, a building, a road or water within r?"""
        g = shapely.Point(p)
        if grass and any(q.distance(g) < r for q in self.paved.values() if not q.is_empty):
            return True
        return self.w.blocked(g, r)

    # .............................................................. lights, antennas, windsocks

    def equip(self):
        a = self.a
        lit = [r for r in self.solid if not r.closed and r.length > (900 if a["kind"] != "s" else 1100)]
        for r in lit:
            e, n, L = r.e, left(r.e), r.length
            cross = shapely.union_all([q.box(2) for q in self.solid if q is not r] + [g.buffer(w / 2 + 1) for g, _, w in self.ways] or [shapely.Polygon()])
            many = max(2, round(L / 61))
            for q in range(1, many):
                for sg in (-1, 1):
                    p = r.a + e * L * q / many + n * sg * (r.width / 2 + 2.2)
                    if not cross.contains(shapely.Point(p)):
                        self.put("edge", p, e, 1 if L > 1500 and min(q, many - q) * L / many < 600 else 0)
            for k, (end, o) in enumerate(((r.a, e), (r.b, -e))):
                side = left(o)
                for t in np.linspace(-r.width / 2, r.width / 2, 8 if r.width > 25 else 6):
                    self.put("end", end - o * 1.6 + side * t, o)
                # Four boxes that show the glide path.
                if a["kind"] == "c" or L > 1200:
                    for sg in (1, -1):
                        row = [end + o * (r.shift[k] + min(300, L * 0.2)) + side * sg * (r.width / 2 + 15 + 9 * q) for q in range(4 if r.width > 25 else 2)]
                        if not any(self.busy(p, 1.2) for p in row):
                            for p in row:
                                self.put("papi", p, -o)
                            break
            if a["kind"] == "c" and r.length > 1700 or r.length > 2300:
                main = r is max(lit, key=lambda q: q.length)
                for k, (end, o) in enumerate(((r.a, e), (r.b, -e))):
                    if not (main or a["code"] in ("DTW", "GRR", "FNT")) and k:
                        continue
                    for q in range(1, 13):
                        p = end - o * (r.stops[k] + 61 * q if r.stops[k] < 61 else 61 * q)
                        if q * 61 < r.stops[k] or self.w.blocked(shapely.Point(p), 7.0, 6.0) or self.all.distance(shapely.Point(p)) < 3:
                            continue
                        self.put("bar", p, o, 5 if q < 8 else 1, 1 if q == 5 else 0)
                    # Radio beams: across the far end, and beside the place where planes touch down.
                    p = end - o * (max(r.stops[k], 0) + 300)
                    if not self.busy(p, 13, True) and not any(self.busy(p + left(o) * t, 2) for t in (-10, 10)):
                        self.put("localizer", p, o)
                    for sg in (1, -1):
                        p = end + o * 320 + left(o) * sg * (r.width / 2 + 95)
                        if not self.busy(p, 7):
                            self.put("glide", p, -o)
                            break
            if a["kind"] == "c" and L > 1700:
                feet = L / 0.3048
                for q in range(1, int(feet / 1000)):
                    p = r.a + e * 304.8 * q - n * (r.width / 2 + 17)
                    if not self.busy(p, 1.5):
                        self.put("sign", p, -e, [[str(int(feet / 1000) - q), "w"]])
        # Blue lights along the taxiways of the larger ones.
        if lit and (a["kind"] == "c" or max(r.length for r in lit) > 1150):
            every = 45.0 if a["kind"] == "c" else 60.0
            spots = []
            for g, ref, wide in self.ways:
                if g.length < 40 or (self.apron.contains(g.centroid) if not self.apron.is_empty else False):
                    continue
                for s in np.arange(every / 2, g.length, every):
                    p, q = (np.array(g.interpolate(z).coords[0]) for z in (s, min(s + 1, g.length)))
                    d = (q - p) / max(np.hypot(*(q - p)), 1e-6)
                    spots += [(p + left(d) * sg * (wide / 2 + 1.5), d) for sg in (-1, 1)]
            if spots:
                far = shapely.distance(self.all, shapely.points([p for p, _ in spots]))
                self.things += [("taxi", p, math.degrees(math.atan2(d[1], d[0])), ()) for (p, d), f in zip(spots, far) if f > 0.7]
        for r in self.turf:
            if r.closed:
                continue
            # White cones along a strip of grass.
            e, n = r.e, left(r.e)
            many = max(4, round(r.length / 90))
            for q in range(many + 1):
                for sg in (-1, 1):
                    p = r.a + e * r.length * q / many + n * sg * r.width / 2
                    if not self.busy(p, 1.0):
                        self.put("cone", p, e, 1 if q in (0, many) else 0)
        self.windsock()
        self.beacon()

    def free(self, spots, r):
        for p in spots:
            if not self.busy(p, r) and not any(q.box(6, 60).distance(shapely.Point(p)) < r for q in self.a["runways"]):
                return p
        return None

    def windsock(self):
        r = max(self.a["runways"], key=lambda q: (not q.closed, q.surf != "grass", q.length))
        n = left(r.e)
        small = self.a["kind"] == "s"
        spots = [r.a + r.e * r.length * f + n * sg * (r.width / 2 + d) for d in ((16, 24, 36) if small else (45, 60, 80, 32)) for f in ((0.12, 0.88, 0.3, 0.7, 0.5) if small else (0.45, 0.55, 0.35, 0.65, 0.25, 0.75)) for sg in (1, -1)]
        p = self.free(spots, 2.0 if small else 10.0)
        if p is not None:
            self.put("sock", p, r.e, 0 if small else 1, 1 if any(q.length > 900 and q.surf != "grass" for q in self.solid) else 0)
        if not small and r.length > 1000:
            q = self.free([s for s in spots[4:] if p is None or np.hypot(*(s - p)) > 60], 6.0)
            if q is not None:
                self.put("weather", q, r.e)

    # .............................................................. planes, on the aprons and at the gates

    def park(self):
        a, w = self.a, self.w
        used = self.used                   # what airliners stand on
        theirs = w.military(a["part"])
        if self.apron.is_empty:
            if a["kind"] != "w" and self.turf + self.solid:
                self.on_grass(theirs)
            return
        lanes = [g.buffer(9.5 if a["kind"] != "c" else 13) for g, _, _ in self.ways]
        # (No small planes among the airliners.)
        shut = shapely.union_all(lanes + [r.box(35, 60) for r in a["runways"]] + [shapely.buffer(g, 5.0) for g in w.houses(self.apron, 6.0)] + [u.buffer(5) for u in used] + [g["g"].centroid.buffer(95) for g in a["gates"]] + ([theirs] if theirs is not None else []) + w.ways_near(self.apron, 5.0))
        free = self.apron.buffer(-1.0).difference(shut)
        homes = [h for h in w.houses(self.apron, 60.0) if h.area > 90]
        by_house = free.intersection(shapely.union_all([h.buffer(75.0) for h in homes])) if homes else free
        if by_house.area > 1500:
            free = by_house                # nobody parks a long way from the buildings
        parts = [p for p in shapely.get_parts(free) if p.area > 150]
        room = sum(p.area for p in parts)
        longest = max((r.length for r in self.solid), default=0)
        name = a["code"]
        # Business jets and propeller planes first: they need more room.
        jets = 0 if longest < 1250 else min(int(room / 7000) + 1, 12 if name in ("PTK", "DET", "YIP", "GRR", "DTW", "TVC") else 5)
        placed = []

        def fill(kinds, many, box_, share):
            nonlocal free
            n = 0
            for part in sorted(shapely.get_parts(free), key=lambda p: -p.area):
                if n >= many or part.area < box_[0] * box_[1]:
                    continue
                q = np.array(part.minimum_rotated_rectangle.exterior.coords)
                s = [np.hypot(*(q[z + 1] - q[z])) for z in range(2)]
                e = (q[1] - q[0]) / s[0] if s[0] > s[1] else (q[2] - q[1]) / s[1]
                f = left(e)
                c = np.array(part.minimum_rotated_rectangle.centroid.coords[0])
                nu, nv = int(max(s) // box_[0]) + 1, int(min(s) // (box_[1] * 1.55)) + 1
                shapely.prepare(part)
                for v in range(nv):
                    for u in range(nu):
                        if n >= many:
                            break
                        p = c + e * (u - (nu - 1) / 2) * box_[0] + f * (v - (nv - 1) / 2) * box_[1] * 1.55
                        face = f if v % 2 == 0 else -f
                        if not part.contains(rect(p, e, box_[0] * 0.95, box_[1])):
                            continue
                        n += 1
                        self.stands.append((p, face, box_))
                        if box_[0] < 14:
                            self.line(YELLOW, [p - e * 3.2 + face * 1.6, p + e * 3.2 + face * 1.6], 0.15)      # tied down here: a T
                            self.line(YELLOW, [p + face * 1.6, p - face * 4.2], 0.15)
                        x = luck(self.key, "p", round(p[0]), round(p[1]))
                        if x < share:
                            t = kinds[int(luck(self.key, "k", round(p[0]), round(p[1])) * len(kinds))]
                            placed.append(rect(p, face, 12, 12))
                            self.plane(t, p, face)
                        if box_[0] > 14:
                            free = free.difference(rect(p, e, box_[0] + 4, box_[1] + 4))
            return n
        if jets:
            fill(["bigjet", "jet", "kingair"] if longest > 1700 else ["jet", "kingair"], max(1, jets // 3), (25.5, 25.5), 0.8)
            fill(["jet", "jet", "kingair", "kingair", "feeder"], jets, (18.0, 16.5), 0.8)
        if a["code"] in ("YIP", "LAN", "FNT", "DTW", "OSC"):
            fill(["cargo"], {"YIP": 3, "LAN": 2, "FNT": 1, "DTW": 3, "OSC": 2}[a["code"]], (52.0, 58.0), 1.0)
        if a["code"] in ("AZO", "YIP", "OSC"):
            fill(["warbird"], 2, (15.0, 13.0), 1.0)
        fill(["trainer"] * 6 + ["lowwing"] * 5 + ["twin"] * 2 + ["cub", "heli"], min(70, int(room / 260) + 3), (12.8, 10.2), 0.42 if a["kind"] == "c" else 0.5)

    def plane(self, kind, p, face, *more):
        self.put("plane", p, face, KIND[kind], int(luck(self.key, "c", round(p[0]), round(p[1])) * 1000), *more)

    def on_grass(self, theirs):
        """A strip that belongs to somebody: one or two planes near the house."""
        a = self.a
        r = max(a["runways"], key=lambda q: q.length)
        if theirs is not None and theirs.distance(shapely.Point(a["xy"])) < 5:
            return
        homes = self.w.houses(r.box(130, 100), 0.0)
        spots = []
        for h in homes:
            c = np.array(h.centroid.coords[0])
            for ang in range(0, 360, 45):
                d = unit(ang)
                p = c + d * (math.sqrt(h.area) * 0.6 + 11)
                spots.append((r.box().distance(shapely.Point(p)), tuple(p)))
        spots.sort()
        spots = [np.array(p) for _, p in spots[:60]] + [r.a + r.e * r.length * f + left(r.e) * sg * (r.width / 2 + 14) for f in (0.08, 0.92) for sg in (1, -1)]
        n = 0
        last = []
        for p in spots:
            x = luck(self.key, "g", n)
            if self.busy(p, 7.0) or r.box().distance(shapely.Point(p)) < 9 or any(np.hypot(*(p - q)) < 13 for q in last) or self.w.cover.at(*p) in (WOODS, WATER):
                continue
            kind = ["cub", "trainer", "cub", "ultralight", "lowwing", "trainer", "glider" if r.length > 700 else "ultralight"][int(x * 7)]
            self.plane(kind, p, unit(360 * luck(self.key, "a", n)))
            last.append(p)
            n += 1
            if n >= (2 if luck(self.key, "two") < 0.35 else 1):
                break

    def gates(self):
        """An airliner at a gate stands with its nose to the wall."""
        a = self.a
        houses = self.w.houses(self.a["part"], 0.0)
        big = [h for h in houses if h.area > 900]
        tree = shapely.STRtree(big)
        lanes = [g for g, _, _ in self.ways]
        used = []
        out = []
        for g in sorted(a["gates"], key=lambda g: g["tags"].get("ref", "")):
            c = g["g"].centroid
            hit = tree.query_nearest(c)
            if not len(hit) or big[hit[0]].distance(c) > 60:
                continue
            h = big[hit[0]]
            ring = h.simplify(1.0).exterior
            # The longest straight wall near it says which way is out.
            best = None
            q = np.array(ring.coords)
            ccw = ring.is_ccw
            for u, v in zip(q, q[1:]):
                d = v - u
                L = np.hypot(*d)
                if L < 6:
                    continue
                far = shapely.LineString([u, v]).distance(c)
                score = far - min(L, 40) * 0.25
                if best is None or score < best[0]:
                    o = np.array([d[1], -d[0]]) / L * (1 if ccw else -1)
                    t = np.clip((np.array(c.coords[0]) - u) @ d / L, 3, max(L - 3, 3)) if L > 6 else L / 2
                    best = (score, u + d / L * t, o)
            if best is None:
                continue
            wall, o = best[1], best[2]
            out.append((g["tags"].get("ref", ""), wall, o, h))
        code = a["code"]
        for ref, wall, o, h in out:
            room = ["narrow", "ejet", "crj"] if code in ("DTW", "GRR", "FNT") else ["ejet", "crj"]
            if code == "DTW" and ref[:1] in ("B", "C"):
                room = ["ejet", "crj"]
            if code == "DTW" and ref in ("A36", "A38", "A40", "A46", "A50", "A54", "A60"):
                room = ["wide"] + room
            if room[0] == "narrow" and luck(code, ref, "size") < 0.3:
                room = room[1:]
            for kind in room:
                span, long = PLANES[KIND[kind]][1:]
                for slide, more in [(s, m) for m in (0, 5) for s in (8, 5, 12, 16, 3, 20, 0, -6, -12, -18)]:
                    nose = {"wide": 16.0, "narrow": 13.0, "ejet": 12.0, "crj": 12.0}[kind] + more
                    p = wall + o * (nose + long / 2) + left(o) * slide
                    if not bridge_fits(kind, p, o, wall):
                        continue
                    foot = shapely.union_all([rect(p, o, long + 3, 8), rect(p - o * long * 0.02, o, long * 0.45, span + 3)])
                    if any(u.intersects(foot) for u in used) or any(x.intersects(foot) for x in houses) or foot.difference(self.all).area > 0.35 * foot.area or any(r.box(60).intersects(foot) for r in self.solid):
                        continue
                    if any(l.distance(shapely.Point(p + o * long * 0.3)) < 14 for l in lanes if l.length > 150 and abs(np.dot(np.array(l.coords[-1]) - np.array(l.coords[0]), o)) / l.length < 0.3):
                        continue
                    used.append(foot)
                    self.line(YELLOW, [p - o * (long / 2 - 2), p + o * (long / 2 + 12)], 0.3)
                    self.line(YELLOW, [p - o * (long / 2 - 2) - left(o) * 1.5, p - o * (long / 2 - 2) + left(o) * 1.5], 0.3)
                    for sg in (-1, 1):
                        self.line(RED, [p - o * (long / 2 + 2) + left(o) * sg * (span / 2 + 2), p + o * (long / 2) + left(o) * sg * (span / 2 + 2)], 0.15)
                    if luck(code, ref, "there") < 0.66:
                        self.plane(kind, p, -o, 1, round(float(np.hypot(*(wall - p))) * 100), round(float((wall - p) @ left(-o)) * 100), ref)
                    else:
                        self.put("gate", wall, o, ref)
                    break
                else:
                    continue
                break
        return used

    def beacon(self):
        """The light that turns, beside the apron."""
        if self.apron.is_empty or not any(q.length > 700 and q.surf != "grass" for q in self.solid):
            return
        rim = shapely.union_all([g.exterior for g in shapely.get_parts(self.apron.buffer(12.0)) if g.geom_type == "Polygon"])
        spots = [np.array(rim.interpolate(d).coords[0]) for d in np.arange(5.0, rim.length, 25.0)]
        p = self.free(spots, 4.0)
        if p is not None:
            self.put("beacon", p, np.array([1.0, 0.0]))

    def at_terminal(self):
        """Smaller airports have no gates on the map: one or two planes before the terminal."""
        a = self.a
        best = None
        for h, name in self.w.named(a["part"]):
            if h.area < 700 or self.apron.is_empty or self.apron.distance(h) > 30 or re.search(r"hangar", name, re.I):
                continue
            score = h.area * (6 if re.search(r"terminal|county airport|international|regional", name, re.I) else 1)
            if best is None or score > best[0]:
                best = (score, h)
        used = []
        if best is None:
            return used
        h = best[1]
        ring = h.simplify(1.0).exterior
        q = np.array(ring.coords)
        walls = []
        for u, v in zip(q, q[1:]):
            L = np.hypot(*(v - u))
            if L > 8:
                o = np.array([v[1] - u[1], u[0] - v[0]]) / L * (1 if ring.is_ccw else -1)
                walls.append((-L * (1 if self.all.contains(shapely.Point((u + v) / 2 + o * 25)) else 0.01), tuple(u), tuple(v), tuple(o)))
        walls.sort()
        kinds = ["crj", "ejet"]
        for _, u, v, o in walls[:3]:
            u, v, o = map(np.array, (u, v, o))
            L = np.hypot(*(v - u))
            for f in (0.5, 0.25, 0.75):
                if len(used) >= (2 if a["code"] in ("MBS", "TVC", "MKG", "SAW") else 1):
                    return used
                kind = kinds[len(used) % 2]
                span, long = PLANES[KIND[kind]][1:]
                p = u + (v - u) * f + o * (13 + long / 2) + left(o) * 6.0
                wall = u + (v - u) * f
                if not bridge_fits(kind, p, o, wall):
                    continue
                foot = shapely.union_all([rect(p, o, long + 3, 8), rect(p, o, long * 0.45, span + 3)])
                if any(x.intersects(foot) for x in used) or len(self.w.houses(foot, 0)) or foot.difference(self.all).area > 0.35 * foot.area:
                    continue
                used.append(foot)
                self.line(YELLOW, [p - o * (long / 2 - 2), p + o * (long / 2 + 12)], 0.3)
                self.plane(kind, p, -o, 1 if a["code"] in ("MBS", "TVC") else 2, round(float(np.hypot(*(wall - p))) * 100), round(float((wall - p) @ left(-o)) * 100), str(len(used)))
        return used


DOORS = {"crj": (1.48, 26.8 * 0.5 - 4.2 - 1.075), "ejet": (1.60, 31.7 * 0.5 - 4.6 - 1.075), "narrow": (1.98, 38.0 * 0.5 - 5.0 - 1.075), "wide": (2.88, 62.0 * 0.5 - 7.5 - 1.075)}


def bridge_fits(kind, p, o, wall):
    """Can a jet bridge go from the wall to the door on the left of a plane with its nose to the wall, without going through the nose?
    As in airport_exterior.gd."""
    r, front = DOORS[kind]
    long = PLANES[KIND[kind]][2]
    side = left(-o)
    door = p - o * front + side * (r + 1.75 * 0.874 + 0.38)
    a = wall + o * 2.3
    if np.hypot(*(door - a)) < 7.0:
        return False
    bridge = shapely.LineString([a, door])
    for x in np.arange(0.0, long * 0.5, 0.5):        # from the nose back
        if bridge.distance(shapely.Point(p - o * (long / 2 - x))) < r * min(1.0, math.sqrt(x / (2.6 * r))) + 1.18 - 0.45 * (x > 4.0):
            return False
    return True


class World:
    """What else is near: buildings, roads, water, military ground."""

    def __init__(self, cache: Path, packs: Path):
        b = pq.read_table(cache / "near_building.parquet")
        self.g = shapely.make_valid(shapely.transform(shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False)), TO_M.transform, interleaved=False))
        self.name = [((n or {}).get("primary") or "") for n in b["names"].to_pylist()]
        self.cls = [c or "" for c in b["class"].to_pylist()]
        keep = np.array([c not in ("roof", "bridge") for c in self.cls]) & (shapely.area(self.g) > 6)
        self.g = np.where(keep, self.g, shapely.Point(0, 0))
        self.tree = shapely.STRtree(self.g)
        s = pq.read_table(cache / "near_segment.parquet")
        cls = np.array([c or "" for c in s["class"].to_pylist()], dtype=object)
        sub = np.array([c or "" for c in s["subtype"].to_pylist()], dtype=object)
        ok = (sub == "rail") | ((sub == "road") & ~np.isin(cls, ["footway", "path", "steps", "sidewalk", "track", "cycleway", "pedestrian"]))
        self.r = shapely.transform(shapely.from_wkb(s["geometry"].to_numpy(zero_copy_only=False))[ok], TO_M.transform, interleaved=False)
        self.rcls = cls[ok]
        self.rt = shapely.STRtree(self.r)
        self.cover = Cover(packs)
        self.mil = military(cache)

    def houses(self, g, d):
        return self.g[self.tree.query(g, "dwithin", d)] if d else self.g[self.tree.query(g, "intersects")]

    def named(self, g):
        return [(self.g[k], self.name[k]) for k in self.tree.query(g, "intersects")]

    def ways_near(self, g, d):
        k = self.rt.query(g, "dwithin", d)
        return [shapely.buffer(self.r[k], d)] if False else [x.buffer(d) for x in self.r[k]]

    def lots(self, g):
        """Ground near an airport that is asphalt for another reason."""
        k = self.rt.query(g, "intersects")
        return shapely.union_all([x.buffer(6.0) for x in self.r[k]]) if len(k) else shapely.Polygon()

    def blocked(self, g, r, road=5.0):
        if len(self.tree.query(g, "dwithin", r)) or len(self.rt.query(g, "dwithin", r + road)):
            return True
        x, y = g.x, g.y
        return any(self.cover.at(x + dx, y + dy) == WATER for dx in (-r, r) for dy in (-r, r))

    def military(self, g):
        return self.mil.intersection(g) if self.mil is not None and self.mil.intersects(g) else None


def military(cache: Path):
    """Military ground: what stands on it is made elsewhere, and its aprons stay empty."""
    path = cache / "military.wkb"
    if not path.exists():
        import pyarrow as pa
        import pyarrow.compute as pc
        import pyarrow.dataset as ds

        import sources
        d = ds.dataset(f"overturemaps-us-west-2/release/{sources.OVERTURE_RELEASE}/theme=base/type=land_use/", filesystem=sources._s3(), format="parquet")
        b = lambda k: pc.field("bbox", k)  # noqa: E731
        t = pa.Table.from_batches(list(d.to_batches(columns=["geometry"], filter=(b("xmin") < -82.3) & (b("xmax") > -90.5) & (b("ymin") < 48.3) & (b("ymax") > 41.68) & (pc.field("subtype") == "military"))))
        g = shapely.transform(shapely.from_wkb(t["geometry"].to_numpy(zero_copy_only=False)), TO_M.transform, interleaved=False)
        path.write_bytes(shapely.to_wkb(shapely.union_all([shapely.make_valid(x) for x in g if x.geom_type != "Point"])))
    return shapely.from_wkb(path.read_bytes())


# ------------------------------------------------------------------ helipads, fences

def ring_of(g):
    return np.array(g.exterior.coords)[:-1]


def fences(f):
    """Chain link round an airport that has its outline on the map, with gaps where roads run in."""
    a = f.a
    if a["ground"] is None or a["kind"] == "s" or not f.solid:
        return
    for g in shapely.get_parts(a["ground"]):
        if g.geom_type != "Polygon" or g.area < 150000:
            continue
        line = g.buffer(-3.0)
        for part in shapely.get_parts(line):
            if part.geom_type != "Polygon":
                continue
            line = part.simplify(1.5).exterior
            k = f.w.rt.query(line, "dwithin", 9.0)
            away = [x.buffer(9.0) for x in f.w.r[k]] + [h.buffer(3.0) for h in f.w.houses(line, 4.0)] + [f.all.buffer(6)] + [r.box(20, 90) for r in f.turf]
            left_ = line.difference(shapely.union_all(away))
            for p in shapely.get_parts(shapely.line_merge(left_) if left_.geom_type == "MultiLineString" else left_):
                if p.length > 25:
                    f.fences.append(np.array(p.coords))


# ------------------------------------------------------------------ into tiles

def cm(v):
    return int(round(float(v) * 100))


def runs(mask):
    out = []
    for r in np.flatnonzero(mask.any(1)):
        d = np.flatnonzero(np.diff(np.r_[0, mask[r].astype(int), 0]))
        for a, b in zip(d[::2], d[1::2]):
            out += [int(r), int(a), int(b)]
    return out


def into_tiles(fields):
    tiles = defaultdict(lambda: {"p": {}, "l": {}, "m": [], "t": [], "f": []})
    cx = (np.arange(M) + 0.5) * TILE / M
    gx, gy = np.meshgrid(cx, TILE - cx)
    for f in fields:
        whole = shapely.union_all([f.all, f.mown, f.undo])
        x0, y0, x1, y1 = whole.bounds
        for i in range(int(x0 // TILE), int(x1 // TILE) + 1):
            for j in range(int(y0 // TILE), int(y1 // TILE) + 1):
                box = shapely.box(i * TILE, j * TILE, (i + 1) * TILE, (j + 1) * TILE)
                if not whole.intersects(box) or f.w.cover.tile(i, j) is None:
                    continue
                t = tiles[i, j]
                local = lambda g: shapely.transform(g, lambda p: p - [i * TILE, j * TILE])  # noqa: E731, B023
                for k, g in f.paved.items():
                    g = shapely.intersection(g, box)
                    if g.area < 0.5:
                        continue
                    g_mid = g.centroid
                    g = local(g)
                    shapely.prepare(g)
                    cov = shapely.covers(g, CELLS)
                    part = np.flatnonzero(shapely.intersects(g, CELLS) & ~cov)
                    pieces = []
                    for c, q in zip(part, shapely.intersection(g, CELLS[part])):
                        for p in shapely.get_parts(q):
                            if p.geom_type != "Polygon" or p.area < 0.02:
                                continue
                            todo = [p]
                            while todo:
                                p = todo.pop()
                                if p.interiors:
                                    m = p.interiors[0].centroid.x
                                    u0, v0, u1, v1 = p.bounds
                                    todo += [z for b in (shapely.box(u0 - 1, v0 - 1, m, v1 + 1), shapely.box(m, v0 - 1, u1 + 1, v1 + 1)) for z in shapely.get_parts(p.intersection(b)) if z.geom_type == "Polygon"]
                                    continue
                                r = ring_of(p.simplify(0.01))
                                if len(r) >= 3:
                                    pieces.append([v for u in r for v in (cm(u[0]), cm(TILE - u[1]))])
                    have = t["p"].setdefault(k, [round(-f.slabs(k, g_mid) % 90, 1), [], []])
                    have[1] += runs(cov.reshape(N, N))
                    have[2] += pieces
                hard = np.zeros((M, M), bool)
                for key, gs in (("a", (0, 2, 4)), ("c", (1, 3)), ("u", None), ("g", None)):
                    g = shapely.union_all([f.paved[k] for k in gs if k in f.paved]) if gs else f.undo if key == "u" else f.mown
                    g = shapely.intersection(g, box)
                    if g.is_empty:
                        continue
                    mask = shapely.contains_xy(local(g), gx, gy) & ~hard
                    hard |= mask
                    if mask.any():
                        t["l"].setdefault(key, []).extend(runs(mask))
        for col, pts, wide in f.lines:
            g = shapely.LineString(pts)
            u0, v0, u1, v1 = g.bounds
            for i in range(int(u0 // TILE), int(u1 // TILE) + 1):
                for j in range(int(v0 // TILE), int(v1 // TILE) + 1):
                    for p in shapely.get_parts(g.intersection(shapely.box(i * TILE, j * TILE, (i + 1) * TILE, (j + 1) * TILE))):
                        if p.geom_type == "LineString" and p.length > 0.1:
                            tiles[i, j]["m"].append([col] + [v for u in p.coords for v in (cm(u[0] - i * TILE), cm((j + 1) * TILE - u[1]))] + [cm(wide)])
        for kind, p, ang, more in f.things:
            i, j = int(p[0] // TILE), int(p[1] // TILE)
            tiles[i, j]["t"].append([kind, cm(p[0] - i * TILE), cm((j + 1) * TILE - p[1]), round(-ang % 360, 1), *more])
        for pts in f.fences:
            g = shapely.LineString(pts)
            u0, v0, u1, v1 = g.bounds
            for i in range(int(u0 // TILE), int(u1 // TILE) + 1):
                for j in range(int(v0 // TILE), int(v1 // TILE) + 1):
                    for p in shapely.get_parts(g.intersection(shapely.box(i * TILE + 0.3, j * TILE + 0.3, (i + 1) * TILE - 0.3, (j + 1) * TILE - 0.3))):
                        if p.geom_type == "LineString" and p.length > 3:
                            tiles[i, j]["f"].append([1 if f.a["kind"] == "c" else 0] + [v for u in p.coords for v in (cm(u[0] - i * TILE), cm((j + 1) * TILE - u[1]))])
    return tiles


def make(a, world):
    f = Field(a, world)
    f.lay()
    f.paint()
    f.equip()
    f.park()
    fences(f)
    return f


def pads(world, list_, fields, root):
    """Places for helicopters. Hospitals have their own, see hospitals.py."""
    hospitals = [(h["x"], h["y0"]) for h in json.loads((root / "hospitals.json").read_text())["hospitals"]]
    f = Field({"code": "pads", "name": "", "kind": "h", "xy": np.zeros(2), "runways": [], "part": shapely.Polygon()}, world)
    f.lay_nothing = True
    f.paved = {3: [], }
    out, seen = [], []
    for r in list_:
        g = r["g"]
        c = np.array(g.centroid.coords[0])
        if any(np.hypot(*(c - q)) < 14 for q in seen) or len(world.houses(shapely.Point(c), 0.0)) or min(math.hypot(c[0] - x, c[1] - y) for x, y in hospitals) < 450 or world.cover.at(*c) == WATER:
            continue
        seen.append(c)
        half = 6.5
        if g.geom_type == "Polygon" and 40 < g.area < 2500:
            half = math.sqrt(g.area) / 2
            q = np.array(g.minimum_rotated_rectangle.exterior.coords)
            e = (q[1] - q[0]) / max(np.hypot(*(q[1] - q[0])), 1e-6)
        else:
            e = np.array([1.0, 0.0])
        half = float(np.clip(half, 5.0, 12.0))
        out.append(rect(c, e, half * 2, half * 2))
        f.put("pad", c, left(e), cm(half), 1 if luck("pad", round(c[0])) < 0.2 else 0)
    done = shapely.union_all([x.all for x in fields]) if fields else shapely.Polygon()
    f.paved = {3: shapely.union_all(out).difference(done)}
    f.all = shapely.union_all(out)
    f.mown = f.all.buffer(4)
    f.undo = shapely.Polygon()
    return f


def guess_strip(f, world):
    """A field in the list of the FAA whose strip is not on the map: the longest free piece of ground near its place."""
    best = None
    for dx in range(-300, 301, 60):
        for dy in range(-300, 301, 60):
            for ang in range(0, 180, 15):
                e = unit(ang)
                p = f["xy"] + [dx, dy]
                long = 0
                bad = 0
                for s in range(-320, 321, 20):
                    q = p + e * s
                    c = world.cover.at(*q)
                    bad += c in (WATER, WOODS, 12, 20, 2, 9, 24)
                    if bad > 0:
                        break
                    long += 20
                if bad:
                    continue
                g = shapely.LineString([p - e * 320, p + e * 320])
                if len(world.tree.query(g, "dwithin", 24)) or len(world.rt.query(g, "dwithin", 14)):
                    continue
                score = math.hypot(dx, dy) + 200 * sum(world.cover.at(*(p + e * s)) == 4 for s in range(-300, 301, 60)) / 11
                if best is None or score < best[0]:
                    best = (score, p - e * 300, p + e * 300)
    if best is None:
        return None
    r = al.Runway(best[1], best[2], "", 23.0, "grass", False)
    return {"code": f["code"], "name": f["name"], "city": f["city"], "kind": "s", "xy": (best[1] + best[2]) / 2, "runways": [r], "rows": [], "part": r.box(60, 60), "taxi": [], "aprons": [], "gates": [], "ground": None, "guess": True}


def preview(fields, path, box=None):
    from PIL import Image, ImageDraw
    x0, y0, x1, y1 = box or shapely.union_all([f.all.union(f.undo) for f in fields]).buffer(60).bounds
    k = min(2400 / max(x1 - x0, y1 - y0), 6)
    im = Image.new("RGB", (int((x1 - x0) * k), int((y1 - y0) * k)), (120, 150, 90))
    d = ImageDraw.Draw(im)
    at = lambda p: [((q[0] - x0) * k, (y1 - q[1]) * k) for q in p]  # noqa: E731
    cols = {0: (70, 70, 74), 1: (150, 148, 142), 2: (90, 90, 94), 3: (170, 168, 160), 4: (110, 110, 112)}
    for f in fields:
        for h in f.w.houses(shapely.box(x0, y0, x1, y1), 0.0):
            for p in shapely.get_parts(h):
                if p.geom_type == "Polygon":
                    d.polygon(at(ring_of(p)), fill=(150, 90, 70))
        for c, p in sorted(((c, p) for c, g in f.paved.items() for p in shapely.get_parts(g)), key=lambda u: -shapely.Polygon(u[1].exterior).area if u[1].geom_type == "Polygon" else 0):
            if p.geom_type == "Polygon":
                if True:
                    if p.is_empty:
                        continue
                    d.polygon(at(ring_of(p)), fill=cols[c])
                    for q in p.interiors:
                        d.polygon(at(np.array(q.coords)), fill=(120, 150, 90))
        for c, p, w in f.lines:
            d.line(at(p), fill=[(240, 240, 240), (240, 200, 40), (40, 40, 40), (220, 40, 40), (40, 80, 220)][c], width=max(1, round(w * k)))
        for p in f.fences:
            d.line(at(p), fill=(200, 0, 200), width=1)
        for kind, p, ang, more in f.things:
            if kind == "plane":
                span, long = PLANES[more[0]][1:]
                e = unit(ang)
                d.polygon(at(ring_of(rect(p, e, long, long * 0.12 + 0.6))), fill=(250, 250, 255))
                d.polygon(at(ring_of(rect(p + e * long * 0.05, e, long * 0.15, span))), fill=(250, 250, 255))
                d.line(at([p, p + e * long / 2]), fill=(255, 0, 0), width=2)
            else:
                q = at([p])[0]
                col = {"edge": (255, 255, 160), "taxi": (60, 90, 255), "end": (0, 255, 0), "sign": (255, 60, 0), "sock": (255, 130, 0), "bar": (255, 255, 255), "cone": (255, 255, 255)}.get(kind, (0, 255, 255))
                d.ellipse([q[0] - 2, q[1] - 2, q[0] + 2, q[1] + 2], fill=col)
    im.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", type=Path, required=True)
    ap.add_argument("--packs", type=Path, required=True)
    ap.add_argument("--out", type=Path, default=Path(__file__).parents[1] / "game/data/airfields")
    ap.add_argument("--only", default="")
    ap.add_argument("--preview", type=Path)
    o = ap.parse_args()
    found, lost, pad_list = al.airports(o.cache)
    world = World(o.cache, o.packs)
    if o.only:
        found = [a for a in found if a["code"] in o.only.split(",")]
        lost = [a for a in lost if a["code"] in o.only.split(",")]
    guessed = [g for f in lost if (g := guess_strip(f, world))]
    fields = [make(a, world) for a in found + guessed]
    print(len(found), "airports,", len(guessed), "of", len(lost), "strips guessed;", Counter(t[0] for f in fields for t in f.things).most_common(), "; planes:", Counter(PLANES[t[3][0]][0] for f in fields for t in f.things if t[0] == "plane"),
          "; at gates", sum(t[0] == "plane" and len(t[3]) > 2 for f in fields for t in f.things), "fences %.0f km" % (sum(shapely.LineString(p).length for f in fields for p in f.fences) / 1000))
    if o.preview:
        preview(fields, o.preview)
        return
    root = o.out.parent
    tiles = into_tiles(fields + [pads(world, pad_list, fields, root)])
    o.out.mkdir(parents=True, exist_ok=True)
    for p in o.out.glob("*.json"):
        p.unlink()
    files = defaultdict(dict)
    for (i, j), t in sorted(tiles.items()):
        if world.cover.tile(i, j) is None or not any(t.values()):
            continue
        t["p"] = [[k, *v] for k, v in sorted(t["p"].items())]
        files[i // REGION, j // REGION][f"{i}_{j}"] = {k: v for k, v in t.items() if v}
    size = 0
    for (i, j), t in files.items():
        s = json.dumps({"tiles": t}, separators=(",", ":"), ensure_ascii=False)
        size += len(s)
        (o.out / f"{i}_{j}.json").write_text(s, encoding="utf-8")
    index = []
    for f in fields:
        a = f.a
        r = max(a["runways"], key=lambda q: (not q.closed, q.surf != "grass", q.length))
        p = r.a + r.e * 30
        index.append([a["code"], a["name"], a["city"], a["kind"], round(float(a["xy"][0]), 1), round(float(a["xy"][1]), 1), round(float(p[0]), 1), round(float(p[1]), 1), round(-math.degrees(math.atan2(r.e[1], r.e[0])) % 360, 1), "/".join(r.numbers())])
    (o.out / "index.json").write_text(json.dumps(sorted(index, key=lambda a: (a[1], a[0])), separators=(",", ":"), ensure_ascii=False) + "\n", encoding="utf-8")
    print(len(tiles), "tiles,", len(files), "files,", round(size / 1e6, 2), "MB")


if __name__ == "__main__":
    main()
