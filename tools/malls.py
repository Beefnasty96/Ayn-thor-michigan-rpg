#!/usr/bin/env python3
"""Floor plans of Michigan's malls for the game: game/data/malls.json.

    python tools/malls.py pull  CACHE            # Overture buildings and places, USGS laser scans round each mall
    python tools/malls.py build CACHE [--pictures DIR] [--only KEY]

tools/mall_plans.py says where each mall's concourses, courts and department stores are (read by hand from the laser
scans); here the space along the concourses is cut into single stores, the real tenants from Overture Places become
their parodies (tools/mall_brands.py), and upper floors, escalators, skylights and basements are laid out.
Sources: Overture Maps (buildings, places), USGS 3DEP lidar.
"""
import argparse, collections, json, math, os, pickle, random, sys, zlib

import numpy as np
import shapely
import shapely.ops
from shapely import affinity
from shapely.geometry import LineString, MultiLineString, Point, Polygon, box

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mall_brands
from mall_brands import BRANDS
from mall_plans import MALLS, WHERE

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
WALL = 0.08        # half a wall between two stores
OUTER = 0.25       # from the outline to the inside of an outside wall
STOREY = 5.2       # floor to floor in malls with several floors
CEILING = 4.0      # in the stores
FRONT = 3.0        # height of a store's opening
MIN_FRONT = 4.6
DEEP = 34.0
BASE = 4.4         # floor of the basement below the ground floor


# ------------------------------------------------------------------ geometry

def parts(g):
    return [p for p in shapely.get_parts(g) if p.geom_type == "Polygon" and p.area > 0.01]


def biggest(g):
    p = parts(g)
    return max(p, key=lambda q: q.area) if p else Polygon()


def clean(g, r):
    """Without slivers narrower than 2 r."""
    return g.buffer(-r, join_style="mitre").buffer(r, join_style="mitre").intersection(g)


def tidy(p, tol=0.05):
    """Without points in the middle of straight edges, counterclockwise."""
    p = p.simplify(tol)
    return shapely.geometry.polygon.orient(p) if p.geom_type == "Polygon" else p


def area_of(a):
    return box(a[0], a[2], a[1], a[3]) if not isinstance(a, list) else Polygon(a).convex_hull


def shape_of(c):
    kind, x, y, w, d, turn = c
    if kind == "rect":
        g = box(-w / 2, -d / 2, w / 2, d / 2)
    elif kind == "oct":
        k = min(w, d) * 0.28
        a, b = w / 2, d / 2
        g = Polygon([(-a, -b + k), (-a + k, -b), (a - k, -b), (a, -b + k), (a, b - k), (a - k, b), (-a + k, b), (-a, b - k)])
    else:
        g = Polygon([(w / 2 * math.cos(t), d / 2 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 17)[:-1]])
    return affinity.translate(affinity.rotate(g, turn, origin=(0, 0)), x, y)


def band(w, pts):
    return LineString(pts).buffer(w / 2, cap_style="flat", join_style="mitre", mitre_limit=2.0)


def simple(g):
    """Polygons without holes that together make up g."""
    out = []
    todo = parts(g)
    while todo:
        p = todo.pop()
        if not p.interiors:
            q = tidy(p, 0.02)
            if q.geom_type == "Polygon" and q.area > 0.05:
                out.append(q)
            continue
        h = max(p.interiors, key=lambda r: Polygon(r).area)
        c = Polygon(h).centroid
        b = p.bounds
        x_long = b[2] - b[0] > b[3] - b[1]
        a = [box(b[0] - 1, b[1] - 1, c.x, b[3] + 1), box(c.x, b[1] - 1, b[2] + 1, b[3] + 1)] if x_long else \
            [box(b[0] - 1, b[1] - 1, b[2] + 1, c.y), box(b[0] - 1, c.y, b[2] + 1, b[3] + 1)]
        for k in a:
            todo += parts(p.intersection(k))
    return out


def no_slivers(g, d=0.06):
    """Without strips narrower than 2 d: once rounded, they'd fold onto themselves and can't be cut into triangles."""
    return g.buffer(-d, join_style="mitre").buffer(d, join_style="mitre")


def ring_of(p):
    return [[round(x, 2), round(y, 2)] for x, y in list(tidy(p).exterior.coords)[:-1]]


def edges(ring):
    c = np.asarray(ring.coords)
    return [(c[i], c[i + 1]) for i in range(len(c) - 1)]


# ------------------------------------------------------------------ the mall

class Mall:
    def __init__(self, key, cache):
        self.key, self.s = key, MALLS[key]
        self.rng = random.Random(zlib.crc32(key.encode()))
        z = np.load(f"{cache}/l_{key}.npz")
        self.x0, self.y0 = float(z["x0"]), float(z["y0"])
        self.top, self.ground = z["top"].astype(float), z["ground"].astype(float)
        self.cache = cache
        self.notes = []

    def local(self, g):
        return affinity.translate(g, -self.x0, -self.y0)

    def grid(self, a, g):
        """Values of a 1 m raster inside a polygon."""
        if g.is_empty:
            return np.array([])
        x0, y0, x1, y1 = [int(v) for v in g.bounds]
        yy, xx = np.mgrid[max(0, y0):min(a.shape[0], y1 + 1), max(0, x0):min(a.shape[1], x1 + 1)]
        if xx.size == 0:
            return np.array([])
        m = shapely.contains_xy(g, xx.ravel() + 0.5, yy.ravel() + 0.5)
        v = a[yy.ravel()[m], xx.ravel()[m]]
        return v[np.isfinite(v)]

    # ---- outline
    def outline(self, buildings, tree):
        s = self.s
        want = [area_of(a[1]) for a in s["anchors"]]
        reach = shapely.union_all(want + [band(w, p) for w, p in s["halls"]])
        got = []
        self.cover = []
        for i in tree.query(shapely.box(self.x0, self.y0, self.x0 + self.top.shape[1], self.y0 + self.top.shape[0]), "intersects"):
            g = shapely.make_valid(self.local(buildings[i]["g"]))
            if any(g.contains(Point(p)) for p in s.get("leave", [])):
                continue
            if any(g.contains(Point(p)) for p in s["own"]) or g.intersection(reach).area > 0.45 * g.area:
                got.append(g)
        g = shapely.union_all(got + [area_of(a) for a in s.get("fill", [])])
        g = g.buffer(2.0, join_style="mitre").buffer(-2.0, join_style="mitre")
        if "cut" in s:
            g = g.difference(area_of(s["cut"]))
        g = biggest(g)
        g = Polygon(g.exterior)
        g = clean(g, 1.5)
        g = tidy(biggest(g), 0.7)
        self.out = g
        return g

    # ---- department stores, concourses
    def rooms(self):
        s = self.s
        left = self.out
        self.whole = shapely.union_all([band(w, p) for w, p in s["halls"] + s["ins"]])
        self.anchors = []
        for name, a, floors in s["anchors"]:
            g = biggest(clean(left.intersection(area_of(a)), 2.0))
            # Take along what is left over between the anchor and the outline.
            rest = [p for p in parts(left.difference(g)) if p.area < 260 and p.distance(g) < 0.1 and p.distance(self.whole) > 1.0]
            g = biggest(shapely.union_all([g] + rest).buffer(0.05).buffer(-0.05))
            if g.area < 200:
                self.notes.append(f"anchor {name} has no room")
                continue
            h = float(np.median(self.height(g.buffer(-3))))
            self.anchors.append({"real": name, "g": tidy(g, 0.1), "h": h, "lv": floors})
            left = left.difference(g)
        self.block = shapely.union_all([a["g"] for a in self.anchors])
        self.core = tidy(biggest(self.out.difference(self.block)), 0.1)
        lv = s["floors"]
        # A passage to each department store that the concourses don't reach.
        main = shapely.union_all([band(w, p) for w, p in s["halls"]])
        self.links = []
        for a in self.anchors:
            if main.intersection(a["g"].buffer(0.1)).area > 0.3:
                continue
            best = None
            for w, p in s["halls"]:
                g = LineString(p)
                for t in np.arange(0, g.length + 0.1, 3.0):
                    q = g.interpolate(t)
                    e = shapely.ops.nearest_points(q, a["g"])[1]
                    d = q.distance(e)
                    if d < 75 and (best is None or d < best[0]):
                        v = np.array([e.x - q.x, e.y - q.y]) / max(d, 0.1)
                        l = LineString([q, (e.x + v[0] * 3, e.y + v[1] * 3)])
                        if l.buffer(3.4, cap_style="flat").difference(shapely.union_all([self.core.buffer(0.1), a["g"]])).area < 4:
                            best = (d, l)
            if best:
                self.links.append((8, list(best[1].coords)))
        level = []
        for l in range(lv):
            top = l == lv - 1
            g = [band(w, p) for w, p in s["halls"]] + [shape_of(c) for c in s["courts"]]
            g += [band(w, p) for w, p in self.links]
            if l == 0:
                g += [band(w, p) for w, p in s["ins"]]
            if self.food_level() == l:
                g.append(shape_of(("oct", s["food"][1], s["food"][2], 27, 23, 0)))
            u = shapely.union_all(g).intersection(self.core if l == 0 else self.core.buffer(-1.0))
            u = clean(u.buffer(0.6, join_style="mitre").buffer(-0.6, join_style="mitre").intersection(self.core), 1.2)
            level.append(tidy(biggest(u), 0.25))
        self.hall = level

    def food_level(self):
        f = self.s.get("food")
        return None if not f else (self.s["floors"] - 1 if f[0] == "top" else 0)

    def height(self, g):
        v = self.grid(self.top, g)
        return v - self.z if len(v) else np.array([8.0])

    def floor(self):
        """The ground floor lies at the height of the ground at the entrances."""
        v = []
        for w, p in self.s["ins"]:
            x = LineString(p).intersection(self.out.exterior)
            for q in shapely.get_parts(x):
                v += list(self.grid(self.ground, q.buffer(9).difference(self.out.buffer(1.5))))
        ringv = self.grid(self.ground, self.out.buffer(8).difference(self.out.buffer(2)))
        self.z = float(np.median(v)) if len(v) > 20 else float(np.median(ringv))
        lo, hi = np.percentile(ringv, [10, 90])
        if self.s["floors"] > 1 and hi - lo > 3.0:
            self.z = float(lo) + 0.1             # built into a slope: the lower floor's entrances count
        self.zs = [round(float(q) - self.z, 1) for q in np.percentile(ringv, [2, 25, 50, 75, 98])]

    # ---- single stores
    def stores(self, l):
        H = self.hall[l]
        R = self.core.difference(H)
        left = R
        inlet = shapely.union_all([band(w + 1, p) for w, p in self.s["ins"]]) if l == 0 else Polygon()
        food = Point(self.s["food"][1:]).buffer(15) if self.food_level() == l else Polygon()
        no = shapely.union_all([self.core.exterior.buffer(0.7), self.block.buffer(0.7)])
        runs = []
        for ring in [H.exterior] + list(H.interiors):
            for p, q in edges(ring):
                line = LineString([p, q]).difference(no)
                for seg in shapely.get_parts(line):
                    if seg.geom_type != "LineString" or seg.length < MIN_FRONT:
                        continue
                    a, b = np.asarray(seg.coords[0]), np.asarray(seg.coords[-1])
                    e = (b - a) / seg.length
                    n = np.array([e[1], -e[0]])
                    if H.contains(Point((a + b) / 2 + n * 0.3)):
                        n = -n
                    runs.append((seg.length - (400 if inlet.contains(seg.interpolate(0.5, normalized=True)) else 0), a, b, e, n, seg.length))
        runs.sort(key=lambda r: -r[0])
        cuts = []
        small = self.out.area < 45000
        for _, a, b, e, n, L in runs:
            fd = food.contains(Point((a + b) / 2)) or food.exterior.distance(Point((a + b) / 2)) < 1.5 if not food.is_empty else False
            target = 6.6 if fd else self.rng.uniform(9.0, 12.5)
            k = max(1, round(L / target))
            w = np.array([1.0 if fd else self.rng.uniform(0.7, 1.45) for _ in range(k)])
            at = np.concatenate([[0], np.cumsum(w / w.sum() * L)])
            for i in range(k):
                cuts.append((a + e * at[i], a + e * at[i + 1], e, n, fd))
        out = []
        for a, b, e, n, fd in cuts:
            m = (a + b) / 2
            hits = []
            for f in (0.2, 0.5, 0.8):
                o = a + (b - a) * f
                ray = LineString([o + n * 0.2, o + n * 90]).intersection(R)
                first = min(shapely.get_parts(ray), key=lambda q: q.distance(Point(o)), default=None)
                hits.append((first.length + 0.2 if first is not None and first.distance(Point(o)) < 1 else 0.0, o))
            d, o = sorted(hits, key=lambda h: h[0])[1]
            if d < 5.0:
                continue
            if H.distance(Point(o + n * d)) < 0.6 and d > 17:
                d /= 2
            cap = 11.0 if fd else DEEP
            if d > cap + 4:
                d = cap
            w = float(np.hypot(*(b - a)))
            quad = Polygon([a, b, b + n * d, a + n * d])
            got = [p for p in parts(clean(quad.intersection(left), 1.3)) if p.distance(Point(m)) < w / 2 + 0.2]
            if not got:
                continue
            g = tidy(max(got, key=lambda q: q.area), 0.1)
            touch = LineString([a, b]).intersection(g.buffer(0.06))
            touch = max((q for q in shapely.get_parts(touch) if q.geom_type == "LineString"), key=lambda q: q.length, default=None)
            if touch is None or touch.length < MIN_FRONT - 0.2 or g.area < 28:
                continue
            c0, c1 = np.asarray(touch.coords[0]), np.asarray(touch.coords[-1])
            if np.dot(c1 - c0, e) < 0:
                c0, c1 = c1, c0
            out.append({"g": g, "a": c0, "b": c1, "e": e, "n": n, "food": fd, "l": l, "in": inlet.contains(Point(m - n * 0.5))})
            left = left.difference(g.buffer(0.001))
        # What is left over goes to a store beside it.
        for p in sorted(parts(clean(left, 0.8)), key=lambda q: -q.area):
            best = None
            for u in out:
                if u["food"]:
                    continue
                t = u["g"].buffer(0.05).intersection(p).area / 0.05
                if t > 3.0 and p.area < 1.2 * u["g"].area + 40:
                    j = biggest(shapely.union_all([u["g"], p.buffer(0.02)]).buffer(0.03, join_style="mitre").buffer(-0.03, join_style="mitre")).intersection(self.core).difference(H)
                    j = biggest(j)
                    if j.interiors or len(tidy(j).exterior.coords) > 11:
                        continue
                    ok = all(j.intersection(v["g"]).area < 0.5 for v in out if v is not u)
                    score = t - 0.02 * u["g"].area
                    if ok and (best is None or score > best[0]):
                        best = (score, u, j)
            if best and p.area > 6:
                best[1]["g"] = tidy(best[2], 0.05)
        self.waste = getattr(self, "waste", 0) + self.core.area - H.area - sum(u["g"].area for u in out)
        return out


    # ---- tenants
    def tenants(self, places, tree):
        s = self.s
        real = {}
        for i in tree.query(affinity.translate(self.out.buffer(15), self.x0, self.y0), "intersects"):
            r = places[i]
            b = mall_brands.find(r["names"]["primary"])
            if b is None or "a" in BRANDS[b][6] and any(mall_brands.find(a["real"]) == b for a in self.anchors):
                continue
            at = Point(r["g"].x - self.x0, r["g"].y - self.y0)
            c = r["confidence"] or 0
            if b not in real or c > real[b][0]:
                real[b] = (c, at)
        used = set()
        for a in self.anchors:
            a["b"] = mall_brands.find(a["real"])
            assert a["b"] is not None, a["real"]
            used.add(a["b"])
        free = [u for u in self.units]
        # Stairs to the basement, restrooms.
        for u in self.service:
            u["k"] = "service"
            free = [x for x in free if x is not u]
        f = Point(s["food"][1:]) if s.get("food") else self.out.centroid
        for l in range(s["floors"]):
            c = [u for u in free if u["l"] == l and not u["food"] and 45 < u["g"].area < 260 and self.front(u) < 13]
            if c:
                u = min(c, key=lambda u: u["g"].distance(f))
                u["k"] = "restroom"
                free = [x for x in free if x is not u]
        big = {"gym": 350, "cinema": 700, "bigbox": 250, "sports": 250, "electronics": 90, "arcade": 90, "toys": 60, "restaurant": 90, "crafts": 250, "homegoods": 200, "tools": 250, "department": 500, "furniture": 120, "outdoors": 300, "aquarium": 200, "cars": 90}
        kiosk = []
        known = 0
        for b, (c, at) in sorted(real.items(), key=lambda t: -t[1][0]):
            if b in used:
                continue
            kind = BRANDS[b][2]
            if "k" in BRANDS[b][6] and len(kiosk) < 8 and self.rng.random() < 0.5:
                kiosk.append(b)
                used.add(b)
                continue
            c = [u for u in free if u["food"] == (kind == "food") and u["g"].area >= big.get(kind, 0)]
            if not c:
                continue
            u = min(c, key=lambda u: u["g"].distance(at) + self.rng.random() * 6)
            u["b"] = b
            free = [x for x in free if x is not u]
            used.add(b)
            known += 1
        self.known = known
        # The rest as in malls of its kind.
        pool = [i for i, b in enumerate(BRANDS) if i not in used and ("m" in b[6] or s["tier"] in b[6]) and "a" not in b[6] and not (s["tier"] == "o" and "o" not in b[6] and self.rng.random() < 0.4)]
        if s["tier"] == "u":
            pool = [i for i in pool if "u" in BRANDS[i][6]] * 2 + pool
        self.rng.shuffle(pool)
        spare = [i for i, b in enumerate(BRANDS) if "a" not in b[6]]
        self.rng.shuffle(spare)
        self.rng.shuffle(free)
        n_vacant = round(s["vacant"] * len(self.units))
        for u in free:
            if u["food"]:
                c = [i for i in pool if BRANDS[i][2] == "food" and i not in used]
            else:
                c = [i for i in pool if BRANDS[i][2] != "food" and i not in used and u["g"].area >= big.get(BRANDS[i][2], 0)]
            if not c and s["tier"] != "m":
                c = [i for i in spare if (BRANDS[i][2] == "food") == u["food"] and i not in used and u["g"].area >= big.get(BRANDS[i][2], 0)]
            if n_vacant > 0 and (not u["food"] or self.rng.random() < s["vacant"] * 1.5) or not c:
                u["k"] = "vacant"
                n_vacant -= 1
                continue
            u["b"] = c[0]
            used.add(c[0])
        self.kiosks = kiosk + [i for i in pool if "k" in BRANDS[i][6] and i not in used][:max(0, 6 - len(kiosk))]

    @staticmethod
    def front(u):
        return float(np.hypot(*(u["b1"] - u["a"]))) if "b1" in u else float(np.hypot(*(u["b"] - u["a"])))

    # ---- basement
    def basement(self):
        """A service tunnel along the main concourse with rooms on both sides, two ways down from the stores' level."""
        best = None
        for w, p in self.s["halls"]:
            for a, b in zip(p, p[1:]):
                g = LineString([a, b])
                if best is None or g.length > best[0]:
                    best = (g.length, np.array(a, float), np.array(b, float))
        _, a, b = best
        ex = (b - a) / np.hypot(*(b - a))
        if ex[0] < 0:
            ex = -ex
        ey = np.array([-ex[1], ex[0]])
        o = (a + b) / 2
        W = lambda x, y: o + ex * x + ey * y
        L = lambda p: (float((np.asarray(p) - o) @ ex), float((np.asarray(p) - o) @ ey))
        rect = lambda x0, x1, y0, y1: Polygon([W(x0, y0), W(x1, y0), W(x1, y1), W(x0, y1)])
        room = self.core.buffer(-2.0)
        reach = []
        for d in (-1, 1):
            x = 0
            while x < 130 and room.contains(rect(*sorted((0, d * (x + 4))), -1.6, 1.6)):
                x += 4
            reach.append(d * x)
        run = 24 * 0.27
        ways = []
        for u in self.units:
            if u["l"] or u["food"]:
                continue
            m = (u["a"] + u["b"]) / 2
            w = float(np.hypot(*(u["b"] - u["a"])))
            R = lambda s0, s1, d0, d1: Polygon([m + u["e"] * s + u["n"] * d for s, d in ((s0, d0), (s1, d0), (s1, d1), (s0, d1))])
            if w < 5 or not u["g"].buffer(0.05).contains(R(-2.0, 2.0, 0.5, run + 6.6)):
                continue
            land = m + u["n"] * (run + 4.9)
            x, y = L(land)
            if not reach[0] + 2 < x < reach[1] - 2 or not 2.5 < abs(y) < 60:
                continue
            pit = R(-0.75, 0.75, 3.6, 3.6 + run)
            hole = R(-1.6, 1.6, 2.6, run + 6.3)
            link = rect(x - 1.3, x + 1.3, min(y, 0), max(y, 0))
            if not room.contains(hole) or not room.contains(link):
                continue
            ways.append((abs(y) + (30 if u["in"] else 0) + u["g"].area * 0.05, x, u, pit, hole, link, m + u["n"] * 3.6))
        ways.sort(key=lambda t: t[0])
        got = ways[:1]
        far = [t for t in ways if got and abs(t[1] - got[0][1]) > 35]
        got += far[:1]
        self.service = [t[2] for t in got]
        self.base = None
        if not got:
            self.notes.append("no way to the basement")
            return
        zero = shapely.union_all([rect(reach[0], reach[1], -1.6, 1.6)] + [t[4] for t in got] + [t[5] for t in got])
        zero = biggest(zero.buffer(0.02, join_style="mitre").buffer(-0.02, join_style="mitre"))
        kinds = ["loading", "storage", "boiler", "security", "holiday", "electric", "mannequins", "crew", "trash", "cage", "maintenance", "arcade", "archive", "storage", "cage", "storage"]
        rooms = []
        solid = zero.buffer(0.35, join_style="mitre")
        xs = [reach[0], reach[0]]
        for n, kind in enumerate(kinds):
            for side in sorted((0, 1), key=lambda k: xs[k]):
                sg = -1 if side == 0 else 1
                done = False
                for deep in (self.rng.uniform(9, 13), 7.5, 5.5):
                    wide = {"loading": 15, "crew": 8, "security": 6, "electric": 6}.get(kind, self.rng.uniform(7.5, 12))
                    x = xs[side]
                    while x + wide <= reach[1] + 0.1:
                        r = rect(x, x + wide, *sorted((sg * 1.76, sg * (1.76 + deep))))
                        if room.contains(r) and not r.buffer(-0.05).intersects(shapely.union_all([t[4] for t in got] + [t[5].buffer(0.3) for t in got])):
                            c = x + wide * self.rng.uniform(0.3, 0.7)
                            rooms.append([round(x, 2), round(x + wide, 2), *[round(v, 2) for v in sorted((sg * 1.76, sg * (1.76 + deep)))], kind, round(c, 2), 3.2 if kind == "loading" else 1.3])
                            xs[side] = x + wide + 0.16 + (self.rng.uniform(0, 5) if n > 4 else 0)
                            done = True
                            break
                        x += 1.0
                    if done:
                        break
                if done:
                    break
        cut = shapely.union_all([zero.buffer(0.05)] + [rect(*r[:4]).buffer(0.12, join_style="mitre") for r in rooms])
        self.base = {"o": [round(float(v), 2) for v in o], "x": [round(float(v), 5) for v in ex], "r0": [ring_of(p) for p in [zero]], "part": [ring_of(p) for p in simple(zero)],
            "rooms": rooms, "stairs": [{"p": [round(float(v), 2) for v in t[6]], "d": [round(float(v), 5) for v in t[2]["n"]], "l": round(run, 2)} for t in got],
            "cut": [ring_of(p) for p in simple(biggest(cut))], "len": [round(v, 1) for v in reach]}
        for t in got:
            t[2]["pit"] = t[3]

    # ---- upper floors: openings, escalators
    def wells(self):
        s = self.s
        n = s["floors"]
        self.hole = [[] for _ in range(n)]
        self.esc = []
        if n > 1:
            courts = [shape_of(c) for c in s["courts"]]
            around = shapely.union_all([c.buffer(3.5) for c in courts] + [self.block.buffer(7.0)])
            pieces = []
            for w, p in s["halls"]:
                other = shapely.union_all([band(q[0], q[1]).buffer(2.5) for q in s["halls"] if q[1] is not p] + [around])
                for a, b in zip(p, p[1:]):
                    a, b = np.array(a, float), np.array(b, float)
                    e = (b - a) / np.hypot(*(b - a))
                    free = LineString([a + e * 2, b - e * 2]).difference(other.buffer(-0.1)) if np.hypot(*(b - a)) > 6 else LineString()
                    for q in shapely.get_parts(free):
                        k = max(1, round(q.length / 21))
                        for i in range(k):
                            t0, t1 = q.length * i / k + (2.5 if i else 0), q.length * (i + 1) / k - (2.5 if i < k - 1 else 0)
                            if t1 - t0 > 6:
                                pieces.append((q.interpolate(t0), q.interpolate(t1), e, min(5.6, w - 8.0), t1 - t0))
            pieces.sort(key=lambda t: -t[4])
            lanes = [t for t in pieces if t[4] > 12.2]
            c0 = Point(s["courts"][0][1:3])
            lanes.sort(key=lambda t: t[0].distance(c0))
            for l in range(1, n):
                up = []
                for i, t in enumerate(lanes[:2 * (n - 1)]):
                    if i % (n - 1) == l - 1:
                        up.append(t)
                        self.esc.append({"l": l - 1, "p": [round(t[1].x - t[2][0] * 9.35, 2), round(t[1].y - t[2][1] * 9.35, 2)], "d": [round(float(v), 5) for v in t[2]], "w": 2.7})
                skip = [t for i, t in enumerate(lanes[:2 * (n - 1)]) if i % (n - 1) > l - 1]      # floor for the escalators to the next level
                for t in pieces:
                    if not any(t is x for x in skip):
                        self.hole[l].append(band(t[3], [(t[0].x, t[0].y), (t[1].x, t[1].y)]))
                for c in courts:
                    h = c.buffer(-4.6)
                    if not h.is_empty and h.area > 25:
                        self.hole[l].append(biggest(h))
                self.hole[l] = [h for h in self.hole[l] if self.hall[l].contains(h.buffer(1.5))]
            self.esc = [e for e in self.esc if any(h.buffer(0.5).contains(Point(e["p"][0] + e["d"][0] * 5, e["p"][1] + e["d"][1] * 5)) for h in self.hole[e["l"] + 1])]
            if len(self.esc) < n - 1:
                self.notes.append(f"{len(self.esc)} escalators")
        for a in self.anchors:
            tall = a["h"]
            f = a["lv"] or (1 if BRANDS[a["b"]][2] in ("cinema", "arcade", "gym", "aquarium", "tools", "crafts", "bigbox") else max(1, min(3, int((tall - 0.6) / 5.0))))
            a["n"] = f
            a["holes"] = [[] for _ in range(f)]
            a["esc"] = []
            if f == 1:
                continue
            r = a["g"].minimum_rotated_rectangle
            c = np.asarray(r.exterior.coords)
            e = c[1] - c[0] if np.hypot(*(c[1] - c[0])) > np.hypot(*(c[2] - c[1])) else c[2] - c[1]
            e = e / np.hypot(*e)
            n_ = np.array([-e[1], e[0]])
            m = np.asarray(a["g"].buffer(-9).representative_point().coords[0]) if not a["g"].buffer(-9).is_empty else np.asarray(a["g"].centroid.coords[0])
            cc = np.asarray(a["g"].centroid.coords[0])
            if a["g"].contains(Point(cc).buffer(10)):
                m = cc
            box_ = lambda s0, s1, t0, t1: Polygon([m + e * s + n_ * t for s, t in ((s0, t0), (s1, t0), (s1, t1), (s0, t1))])
            for l in range(1, f):
                side = 1 if l % 2 else -1
                a["holes"][l] = [box_(-6.4, 6.4, *sorted((0.0 if f > 2 else -1.8, side * 3.4 if f > 2 else 1.8)))]
                q = m + n_ * (side * 1.7 if f > 2 else 0.0) + e * side * (6.4 - 9.35)
                a["esc"].append({"l": l - 1, "p": [round(float(v), 2) for v in q], "d": [round(float(v) * side, 5) for v in e], "w": 2.7})

    # ---- the outline with its entrances, what stands in the concourses
    def outside(self):
        O = shapely.geometry.polygon.orient(self.out)
        marks = []
        H = self.hall[0]
        near = H.boundary.intersection(O.exterior.buffer(0.3))
        doors = []
        for q in shapely.get_parts(shapely.line_merge(near) if near.geom_type != "LineString" else near):
            if q.geom_type != "LineString" or q.length < 3.4:
                continue
            for a, b in edges(q):
                if np.hypot(*(b - a)) > 3.4 and O.exterior.distance(Point((a + b) / 2)) < 0.3:
                    doors.append(((a + b) / 2, min(np.hypot(*(b - a)) - 0.3, 10.0), -1))
        self.gates = len(doors)
        halls = shapely.union_all([band(w + 2, p) for w, p in self.s["ins"]])
        for i, a in enumerate(self.anchors):
            c = []
            for p, q in edges(O.exterior):
                L = np.hypot(*(q - p))
                m = (p + q) / 2
                if L < 9 or a["g"].distance(Point(m)) > 0.4:
                    continue
                e = (q - p) / L
                out = np.array([e[1], -e[0]])
                if LineString([m + out * 0.5, m + out * 26]).intersects(O):
                    continue
                c.append((L, m, out))
            c.sort(key=lambda t: -t[0])
            got = []
            for L, m, out in c:
                if len(got) < 2 and all(out @ g[1] < 0.5 for g in got):
                    got.append((m, out, L))
            for m, out, L in got:
                doors.append((m, min(9.6, L - 1.5), i))
        pts = []
        ext = O.exterior
        corner = [Point(c) for c in list(ext.coords)[:-1]]
        for m, w, who in doors:
            s0 = ext.project(Point(m))
            for k in (-1, 1):
                pts.append((s0 + k * w / 2) % ext.length)
            marks.append((s0, w, who))
        for a in self.anchors:
            x = a["g"].boundary.intersection(ext.buffer(0.15))
            for q in shapely.get_parts(shapely.line_merge(x) if x.geom_type != "LineString" else x):
                if q.geom_type == "LineString" and not q.is_empty:
                    for c in (q.coords[0], q.coords[-1]):
                        d = ext.project(Point(c))
                        if min(p.distance(Point(c)) for p in corner) > 0.4:
                            pts.append(d)
        for c in corner:
            pts.append(ext.project(c))
        pts = sorted(set(round(p, 2) for p in pts))
        keep = [pts[0]]
        for p in pts[1:]:
            if p - keep[-1] > 0.15:
                keep.append(p)
        ring = [ext.interpolate(p) for p in keep]
        who, glass = [], []
        for i, p in enumerate(keep):
            q = keep[(i + 1) % len(keep)]
            mid = ((p + (q if q > p else q + ext.length)) / 2) % ext.length
            at = ext.interpolate(mid)
            best = min(range(len(self.anchors)), key=lambda k: self.anchors[k]["g"].distance(at), default=-1)
            who.append(best if best >= 0 and self.anchors[best]["g"].distance(at) < 0.3 else -1)
            g = [m for m in marks if min(abs(m[0] - mid), ext.length - abs(m[0] - mid)) < m[1] / 2 - 0.3]
            glass.append(g[0][2] + 1 if g else -1)      # 0: the mall's, 1 + n: anchor n's
        self.ring = [[round(p.x, 2), round(p.y, 2)] for p in ring]
        self.who, self.glass = who, glass
        # Heights.
        self.roof = float(np.median(self.height(self.core.difference(H.buffer(2)).buffer(-2))))
        least = self.s["floors"] * STOREY + 0.4 if self.s["floors"] > 1 else 5.6
        self.roof = max(self.roof, least)
        mid = self.hall[-1].difference(halls).buffer(-3)
        self.high = max(self.roof, float(np.percentile(self.height(mid), 60))) if not mid.is_empty else self.roof
        if self.high < self.roof + 0.9 or self.s["glass"] == "none":
            self.high = self.roof
        self.high = min(self.high, self.roof + 6.0)

    def skylights(self):
        s = self.s
        self.sky = []
        style = s["glass"]
        H = self.hall[-1]
        if style != "none":
            courts = [shape_of(c) for c in s["courts"]]
            for c in courts:
                g = affinity.scale(c, 0.62, 0.62)
                if H.buffer(-1.5).contains(g):
                    self.sky.append(g)
            for w, p in s["halls"]:
                g = band(w * 0.36, p).difference(shapely.union_all([c.buffer(1.5) for c in courts] + [self.block.buffer(4)])).intersection(H.buffer(-2.5))
                for q in parts(g):
                    done = False
                    for a, b in zip(p, p[1:]):
                        a, b = np.array(a, float), np.array(b, float)
                        L = np.hypot(*(b - a))
                        e = (b - a) / L
                        k = max(1, int(L / 14))
                        for i in range(k):
                            r = band(w * 0.36, [a + e * (L * i / k + 1.2), a + e * (L * (i + 1) / k - 1.2)]) if L / k > 6 else Polygon()
                            if not r.is_empty and q.buffer(0.1).contains(r) and all(not r.intersects(o.buffer(1.0)) for o in self.sky):
                                self.sky.append(r)

    def furnish(self):
        """What stands in the concourses: [design, x, y, the way it faces in degrees, floor, more]."""
        rng = self.rng
        out = []
        s = self.s
        for l, H in enumerate(self.hall):
            taken = [h.buffer(1.5) for h in self.hole[l]]
            for e in self.esc:
                if e["l"] == l:
                    p, d = np.array(e["p"]), np.array(e["d"])
                    taken.append(band(4.6, [p - d * 3.5, p + d * 10]))
            inner = H.buffer(-3.2)
            fronts = [LineString([u["a"], u["b"]]).buffer(3.0, cap_style="flat") for u in self.units if u["l"] == l]
            def at_wall(g, x, y, turn, d):
                """Is there a wall right behind it, all along? (Its back is where it was moved to, off the middle.)"""
                a = math.radians(turn - 90)
                back = affinity.translate(g, math.cos(a) * 0.35, math.sin(a) * 0.35)
                return back.difference(H).area > 0.2 * (g.area / d) * 0.98
            def put(name, x, y, turn, w, d, more=None, room=1.6, edge=False):
                g = affinity.translate(affinity.rotate(box(-w / 2, -d / 2, w / 2, d / 2), turn, origin=(0, 0)), x, y)
                if not (H.buffer(-0.02) if edge else inner).contains(g) or any(g.buffer(room, join_style="mitre").intersects(t) for t in taken):
                    return False
                if edge and (any(g.intersects(t) for t in fronts) or not at_wall(g, x, y, turn, d)):
                    return False
                taken.append(g)
                out.append([name, round(x, 2), round(y, 2), round(turn % 360, 1), l] + ([more] if more is not None else []))
                return True
            if l == 0:
                for i, c in enumerate(s["courts"]):
                    turn = self.turn_at(c[1], c[2])
                    if i == 0:
                        if s.get("carousel"):
                            put("carousel", c[1], c[2], turn, 9.4, 9.4)
                        else:
                            put("fountain", c[1], c[2], turn, 6.4, 6.4) or put("fountain_s", c[1], c[2], turn, 3.6, 3.6)
                    elif i == 1:
                        put("santa", c[1], c[2], turn, 6.0, 5.0) or put("planter_big", c[1], c[2], turn, 3.0, 3.0)
                    else:
                        put(rng.choice(["planter_big", "fountain_s", "rides"]), c[1], c[2], turn, 3.6, 3.6)
                    for k in range(8):
                        t = math.radians(k * 45 + 22.5 + turn)
                        r = min(c[3], c[4]) / 2 - 4.6
                        x, y = c[1] + math.cos(t) * r, c[2] + math.sin(t) * r
                        put("bench" if k % 2 else "planter", x, y, math.degrees(t) - 90, 1.8, 0.8, room=1.2)
            # Tables of the food court.
            if self.food_level() == l:
                fx, fy = s["food"][1:]
                turn = self.turn_at(fx, fy)
                for i in range(-6, 7):
                    for j in range(-6, 7):
                        t = math.radians(turn)
                        x, y = i * 3.1, j * 3.1
                        if math.hypot(x, y) < 15:
                            put("table", fx + x * math.cos(t) - y * math.sin(t), fy + x * math.sin(t) + y * math.cos(t), turn + rng.uniform(-8, 8), 2.0, 2.0, rng.choice([2, 4, 4]), room=0.45)
                put("tray_bin", fx + 11, fy + 6, turn, 0.8, 0.8)
                put("tray_bin", fx - 11, fy - 6, turn, 0.8, 0.8)
            kiosks = list(self.kiosks[l::len(self.hall)])
            for w, p in s["halls"] + (s["ins"] if l == 0 else []):
                g = LineString(p)
                e_turn = lambda t: self.turn_on(g, t)
                t = rng.uniform(6, 9)
                n = 0
                while t < g.length - 5:
                    q = g.interpolate(t)
                    turn = e_turn(t)
                    if w > 9.5:
                        what = ["kiosk", "bench", "planter", "bench", "directory", "kiosk", "bench", "rides", "massage", "planter"][n % 10]
                        n += 1
                        if what == "kiosk":
                            if kiosks and put("kiosk", q.x, q.y, turn, 3.6, 2.4, kiosks[0], room=2.0):
                                kiosks.pop(0)
                            else:
                                put("planter", q.x, q.y, turn, 1.8, 0.8)
                        elif what == "bench":
                            put("bench", q.x, q.y, turn, 1.8, 1.4)
                        else:
                            ww, dd = {"planter": (1.8, 0.8), "directory": (1.2, 0.5), "rides": (3.4, 1.8), "massage": (3.2, 1.6)}[what]
                            put(what, q.x, q.y, turn + (90 if what == "directory" else 0), ww, dd)
                        t += rng.uniform(8, 12)
                    else:
                        t += 9
                    # Along the walls.
                for t in np.arange(4, g.length - 3, 5.5):
                    q = g.interpolate(t)
                    turn = e_turn(t)
                    for sd in (-1, 1):
                        a = math.radians(turn + 90 * sd)
                        what = rng.choice(["trash", "vending", "atm", "gumball", "planter_pot", "trash", "vending", "phone", "poster", "poster"])
                        ww, dd = {"trash": (0.7, 0.5), "vending": (1.9, 0.9), "atm": (0.6, 0.7), "gumball": (1.4, 0.5), "planter_pot": (0.7, 0.7), "phone": (0.8, 0.5), "poster": (1.2, 0.2)}[what]
                        off = w / 2 - dd / 2 - 0.12
                        put(what, q.x + math.cos(a) * off, q.y + math.sin(a) * off, turn + 90 * sd + 90, ww, dd, rng.randrange(1000), room=0.4, edge=True)
        self.things = out

    def turn_on(self, g, t):
        a, b = g.interpolate(max(0, t - 0.5)), g.interpolate(min(g.length, t + 0.5))
        return math.degrees(math.atan2(b.y - a.y, b.x - a.x))

    def turn_at(self, x, y):
        best = min((LineString(p) for w, p in self.s["halls"]), key=lambda g: g.distance(Point(x, y)))
        return self.turn_on(best, best.project(Point(x, y)))

    def roofs(self):
        """The roof over the stores and, where it is higher, the one over the concourses."""
        if self.high == self.roof:
            return {"low": [ring_of(p) for p in simple(no_slivers(self.core))]}
        H = self.hall[-1]
        return {"low": [ring_of(p) for p in simple(no_slivers(self.core.difference(H)))], "up": [ring_of(p) for p in simple(H)],
            "edge": [ring_of(H)] + [[[round(x, 2), round(y, 2)] for x, y in list(h.coords)[:-1]] for h in H.interiors]}

    # ---- everything for the game
    def data(self):
        s = self.s
        rooms, shapes = [], []
        inside = self.out.buffer(-OUTER, join_style="mitre")
        def room(g, k, l, **more):
            """A room's walls are drawn round its polygon; "o": openings [edge, from, to, height, kind, other]."""
            r = tidy(biggest(g.buffer(-WALL, join_style="mitre").intersection(inside)), 0.02)
            rooms.append({"k": k, "l": l, "r": ring_of(r), "o": [], **more})
            shapes.append(r)
            if r.interiors:                 # their edges are counted on
                rooms[-1]["i"] = [[[round(x, 2), round(y, 2)] for x, y in list(h.coords)[:-1]] for h in r.interiors]
            return len(rooms) - 1
        halls = [room(h, "hall", l) for l, h in enumerate(self.hall)]
        opens = []       # [a, b, height, kind, room, room or -1]
        def edge_of(n, a, b):
            m = (a + b) / 2
            e = (b - a) / np.hypot(*(b - a))
            best = None
            all_ = [(np.array(r[k]), np.array(r[(k + 1) % len(r)])) for r in [rooms[n]["r"]] + rooms[n].get("i", []) for k in range(len(r))]
            for q, (p0, p1) in enumerate(all_):
                L = np.hypot(*(p1 - p0))
                if L < 0.5:
                    continue
                d = (p1 - p0) / L
                if abs(d @ e) < 0.985:
                    continue
                off = abs((m - p0) @ np.array([-d[1], d[0]]))
                s0, s1 = sorted(((a - p0) @ d, (b - p0) @ d))
                if off < 0.8 and s0 > -0.4 and s1 < L + 0.4 and (best is None or off < best[0]):
                    best = (off, q, max(s0, 0.06), min(s1, L - 0.06))
            return best
        def open_(a, b, z, h, kind, n0, n1, need=1.0):
            e0 = edge_of(n0, a, b)
            e1 = edge_of(n1, a, b) if n1 >= 0 else None
            if e0 is None or n1 >= 0 and e1 is None or e0[3] - e0[2] < need:
                return False
            rooms[n0]["o"].append([e0[1], round(e0[2], 2), round(e0[3], 2), z, h, kind, n1])
            if n1 >= 0:
                rooms[n1]["o"].append([e1[1], round(e1[2], 2), round(e1[3], 2), z, h, kind, n0])
            return True
        shut = 0
        for u in self.units:
            k = u.get("k", "store")
            m = (u["a"] + u["b"]) / 2
            n = room(u["g"], k, u["l"], m=[round(float(v), 2) for v in m], d=[round(float(v), 5) for v in u["n"]], w=round(self.front(u), 2))
            if "tenant" in u and k == "store":
                rooms[n]["b"] = u["tenant"]
            if "pit" in u:
                rooms[n]["pit"] = ring_of(u["pit"])
                rooms[n]["floor"] = [ring_of(p) for p in simple(shapes[n].difference(u["pit"]))]
            if u["food"]:
                rooms[n]["food"] = 1
            pad = 0.35
            a, b = u["a"] + u["e"] * pad, u["b"] - u["e"] * pad
            h = FRONT
            if k in ("service", "restroom"):
                a, b, h = m - u["e"] * 0.6, m + u["e"] * 0.6, 2.2
            if not open_(a, b, 0.0, h, k, halls[u["l"]], n):
                rooms.pop()
                shapes.pop()
                shut += 1
        for i, a in enumerate(self.anchors):
            for l in range(a["n"]):
                n = room(a["g"], "anchor", l, b=a["b"], a=i)
                a.setdefault("rooms", []).append(n)
                floor = simple(shapes[n].difference(shapely.union_all(a["holes"][l])))
                if a["holes"][l]:
                    rooms[n]["floor"] = [ring_of(p) for p in floor]
                    rooms[n]["wells"] = [ring_of(h) for h in a["holes"][l]]
                if l < a["n"] - 1 and a["holes"][l + 1]:
                    rooms[n]["ceil"] = [ring_of(p) for p in simple(shapes[n].difference(shapely.union_all(a["holes"][l + 1])))]
                rooms[n]["top"] = 1 if l == a["n"] - 1 else 0
                if l < len(self.hall):
                    x = self.hall[l].boundary.intersection(a["g"].buffer(0.12))
                    best = 0
                    for q in shapely.get_parts(shapely.line_merge(x) if x.geom_type != "LineString" else x):
                        if q.geom_type != "LineString":
                            continue
                        for p0, p1 in edges(q):
                            L = np.hypot(*(p1 - p0))
                            if L > 4.0:
                                mm, e = (p0 + p1) / 2, (p1 - p0) / L
                                w = min(L - 0.8, 11.0)
                                best += open_(mm - e * w / 2, mm + e * w / 2, 0.0, 3.4, "anchor", halls[l], n)
                    if not best and l == 0:
                        self.notes.append(f"{a['real']} has no opening to the concourse")
        # Upper floors, ceilings, skylights of the concourses.
        for l, n in enumerate(halls):
            R = shapes[n]
            inlay = R.buffer(-1.7, join_style="mitre").difference(shapely.union_all(self.hole[l]).buffer(1.0, join_style="mitre")).buffer(-0.6).buffer(0.6, join_style="mitre")
            rooms[n]["inlay"] = [ring_of(p) for p in simple(inlay)]
            rooms[n]["floor"] = [ring_of(p) for p in simple(R.difference(shapely.union_all([*self.hole[l], inlay])))]
            if self.hole[l]:
                rooms[n]["wells"] = [ring_of(h) for h in self.hole[l]]
            top = l == len(halls) - 1
            rooms[n]["top"] = 1 if top else 0
            if top:
                c = shapely.union_all(self.sky) if self.sky else Polygon()
                rooms[n]["ceil"] = [ring_of(p) for p in simple(R.difference(c))]
            elif self.hole[l + 1]:
                rooms[n]["ceil"] = [ring_of(p) for p in simple(R.difference(shapely.union_all(self.hole[l + 1])))]
        # Entrances.
        ring = [np.array(p) for p in self.ring]
        for q, g in enumerate(self.glass):
            if g < 0:
                continue
            n = halls[0] if g == 0 else self.anchors[g - 1]["rooms"][0]
            if not open_(ring[q], ring[(q + 1) % len(ring)], 0.0, 4.3, "out", n, -1):
                self.notes.append(f"entrance {q} of {g} is closed")
                self.glass[q] = -1
            else:
                rooms[n]["o"][-1][6] = q
        self.shut = shut
        at = self.out.centroid
        out = {"key": self.key, "name": s["name"], "city": s["city"], "o": [self.x0, self.y0], "z": round(self.z, 2), "at": [round(self.x0 + at.x, 1), round(self.y0 + at.y, 1)],
            "floors": s["floors"], "tier": s["tier"], "wall": s["wall"], "glass": s["glass"], "ring": self.ring, "who": self.who, "ent": self.glass,
            "roof": round(self.roof, 1), "high": round(self.high, 1), **self.roofs(), "sky": [ring_of(g) for g in self.sky],
            "anchors": [{"b": a["b"], "r": ring_of(a["g"]), "h": round(max(a["h"], a["n"] * STOREY + 0.4 if a["n"] > 1 else 5.4), 1), "n": a["n"], "esc": a["esc"]} for a in self.anchors],
            "esc": self.esc, "rooms": rooms, "things": self.things, "food": [*s["food"][1:], self.food_level()] if s.get("food") else None}
        if self.base:
            out["base"] = self.base
        return out


def pull(cache, only=None):
    """Overture's buildings and places round every mall in D.pkl, the laser scans in l_KEY.npz (1 m rasters)."""
    import pyarrow.parquet as pq
    import lidar
    import mcfatface
    from build_tiles import TO_M, to_meters
    os.makedirs(cache, exist_ok=True)
    mcfatface.NEAR_LAT = 0.0055
    keys = [k for k in WHERE if not only or k in only]
    spots = np.array([(WHERE[k][1], WHERE[k][0]) for k in keys])
    D = {}
    for theme, kind, columns in (("buildings", "building", ["id", "geometry", "names"]), ("places", "place", ["id", "geometry", "names", "basic_category", "confidence", "operating_status"])):
        D[kind] = mcfatface.near(theme, kind, columns, spots).to_pylist()
        for r in D[kind]:
            r["g"] = to_meters(shapely.from_wkb(r["geometry"]))
    with open(f"{cache}/D.pkl", "wb") as f:
        pickle.dump(D, f)
    big = [b["g"] for b in D["building"] if b["g"].area > 700]
    tree = shapely.STRtree(big)
    scans = lidar.Scans()
    for key in keys:
        file = f"{cache}/l_{key}.npz"
        if os.path.exists(file):
            continue
        p = Point(TO_M.transform(WHERE[key][1], WHERE[key][0]))
        g = min((big[i] for i in tree.query(p, "dwithin", 260)), key=lambda b: (b.distance(p), -b.area))
        r = scans.raster(shapely.union_all([g] + [big[i] for i in tree.query(g, "dwithin", 3)]).envelope)
        if r is None:
            print(key, "has no laser scan", flush=True)
            continue
        np.savez(file, **r)
        print(key, r["top"].shape, flush=True)


def load(cache):
    D = pickle.load(open(f"{cache}/D.pkl", "rb"))
    b, p = D["building"], D["place"]
    return b, shapely.STRtree([r["g"] for r in b]), p, shapely.STRtree([r["g"] for r in p])


def plan(key, cache, data):
    b, bt, p, pt = data
    m = Mall(key, cache)
    m.outline(b, bt)
    m.floor()
    m.rooms()
    m.units = []
    for l in range(m.s["floors"]):
        m.units += m.stores(l)
    m.basement()
    for u in m.units:
        u["b1"] = u["b"]
    m.tenants(p, pt)
    for u in m.units:                 # ("b" is the front's other end until here)
        if u["b"] is not u["b1"]:
            u["tenant"], u["b"] = u["b"], u["b1"]
        elif "k" not in u:
            u["k"] = "vacant"
    m.wells()
    m.outside()
    m.skylights()
    m.furnish()
    return m


def picture(m, path):
    from PIL import Image, ImageDraw
    S = 2.0
    H, W = m.top.shape
    h = np.nan_to_num(m.top - m.z)
    gy, gx = np.gradient(np.clip(h, 0, 25))
    im = np.clip(70 + h * 7, 0, 200) - np.clip((gx + gy) * 14, -50, 50)
    base = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).transpose(Image.FLIP_TOP_BOTTOM).resize((int(W * S), int(H * S))).convert("RGB")
    out = Image.new("RGB", (base.width * len(m.hall), base.height))
    for l, hall in enumerate(m.hall):
        im = base.copy()
        d = ImageDraw.Draw(im, "RGBA")
        P = lambda c: [(x * S, (H - y) * S) for x, y in c]
        d.line(P(m.out.exterior.coords), fill=(255, 0, 0), width=2)
        for a in m.anchors:
            d.polygon(P(a["g"].exterior.coords), fill=(80, 80, 255, 90), outline=(255, 255, 255))
            c = a["g"].centroid
            d.text(P([(c.x - 20, c.y)])[0], f"{a['real'][:14]} {a['h']:.0f}m", fill=(255, 255, 0))
        for q in simple(hall):
            d.polygon(P(q.exterior.coords), fill=(255, 200, 60, 90))
        for u in m.units:
            if u["l"] == l:
                d.polygon(P(u["g"].exterior.coords), fill=(255, 90, 0, 80) if u["food"] else (0, 200, 120, 70), outline=(255, 255, 255))
                d.line(P([u["a"], u["b"]]), fill=(255, 0, 255), width=2)
                c = u["g"].centroid
                d.text(P([(c.x - 6, c.y + 3)])[0], BRANDS[u["tenant"]][1][:9] if "tenant" in u else u["k"][:4].upper(), fill=(255, 255, 255))
        for h in m.hole[l] + (m.sky if l == len(m.hall) - 1 else []):
            d.line(P(h.exterior.coords), fill=(0, 0, 0) if h in m.hole[l] else (120, 200, 255), width=2)
        if l == 0:
            for t in m.things:
                x, y = P([(t[1], t[2])])[0]
                d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(40, 40, 40))
            for i, g in enumerate(m.glass):
                if g >= 0:
                    d.line(P([m.ring[i], m.ring[(i + 1) % len(m.ring)]]), fill=(0, 255, 255), width=6)
            if m.base:
                o, ex = np.array(m.base["o"]), np.array(m.base["x"])
                ey = np.array([-ex[1], ex[0]])
                for r in m.base["part"]:
                    d.polygon(P(r), outline=(255, 0, 0))
                for r in m.base["rooms"]:
                    d.polygon(P([o + ex * x + ey * y for x, y in ((r[0], r[2]), (r[1], r[2]), (r[1], r[3]), (r[0], r[3]))]), outline=(255, 0, 0))
        out.paste(im, (l * base.width, 0))
    out.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("what")
    ap.add_argument("cache")
    ap.add_argument("--pictures")
    ap.add_argument("--only")
    a = ap.parse_args()
    if a.what == "pull":
        return pull(a.cache, a.only and a.only.split(","))
    data = load(a.cache)
    malls = []
    for key in MALLS:
        if a.only and key not in a.only.split(","):
            continue
        m = plan(key, a.cache, data)
        malls.append(m.data())
        k = collections.Counter(u.get("k", "store") for u in m.units)
        print(key, f"known {m.known} {dict(k)} shut {m.shut} gates {m.gates} roof {m.roof:.1f}/{m.high:.1f} sky {len(m.sky)} esc {len(m.esc)} base {len(m.base['rooms']) if m.base else 0} things {len(m.things)} "
            f"{m.out.area:.0f} m2 ring {len(m.out.exterior.coords)} core {m.core.area:.0f} hall {[round(h.area) for h in m.hall]} units {[sum(u['l'] == l for u in m.units) for l in range(len(m.hall))]} waste {m.waste / m.core.area / len(m.hall):.2f} z {m.z:.1f} {m.zs}", *m.notes)
        if a.pictures:
            picture(m, f"{a.pictures}/f_{key}.png")
    if not a.only:
        brands = [[b[1], b[2], b[4], b[5]] for b in BRANDS]
        with open(f"{ROOT}/game/data/malls.json", "w") as f:
            f.write('{"brands": ' + json.dumps(brands, separators=(",", ":")) + ',\n"malls": [\n' + ",\n".join(json.dumps(m, separators=(",", ":")) for m in malls) + "\n]}\n")


if __name__ == "__main__":
    main()
