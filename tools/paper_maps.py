#!/usr/bin/env python3
"""Draws the folded paper maps of Michigan one can find and mark in the game (game/scripts/paper_maps.gd): the whole state, its
regions, metro Detroit, and one of the state's campgrounds and lighthouses. In the coordinates of the game (EPSG:3078), so what
is marked on them is where it is.

Land, counties, roads, lakes and towns: U.S. Census Bureau, TIGER/Line and cartographic boundary files 2023, population estimates
2023 (public domain). What lies around Michigan: Natural Earth (public domain). Campgrounds and lighthouses: game/data.

  python3 tools/paper_maps.py DIR [--only state,northwest] [--view DIR]
      DIR has the unpacked downloads: cb_2023_us_county_500k, cb_2023_26_place_500k, tl_2023_26_prisecroads (.shp in directories
      of that name), water/tl_2023_26*_areawater.shp, sub-est2023_26.csv, prov.geojson (ne_10m_admin_1_states_provinces_lakes)
Writes game/data/maps/*.bin (each a .webp picture) and game/data/maps.json.
"""
import argparse
import csv
import json
import math
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import pyproj
import shapefile
from PIL import Image, ImageDraw
from shapely.geometry import LineString, box, shape
from shapely.ops import linemerge, transform, unary_union

sys.path.insert(0, str(Path(__file__).parent))
from make_mall_signs import font

ROOT = Path(__file__).resolve().parent.parent
TO = pyproj.Transformer.from_crs(4326, 3078, always_xy=True).transform
UP = 2                               # drawn so many times larger
MARGIN = 46                          # of paper around the picture, pixels

# name: title, x0, y0, x1, y1 in kilometers, kilometers to a pixel, what it is for
SHEETS = {
    "state": ("Michigan", 135, 108, 806, 852, 0.262, "The whole state, both halves of it."),
    "west_up": ("Western Upper Peninsula", 150, 560, 455, 792, 0.112, "Ironwood to Marquette, and up the Keweenaw to Copper Harbor."),
    "east_up": ("Eastern Upper Peninsula", 420, 515, 745, 712, 0.112, "Escanaba to the Soo, and the bridge."),
    "northwest": ("Northwest Lower Michigan", 432, 398, 640, 612, 0.086, "Traverse City, Petoskey, Cadillac, the big dunes."),
    "northeast": ("Northeast Lower Michigan", 590, 385, 790, 612, 0.086, "Alpena, Gaylord, Grayling, the sunrise side."),
    "west": ("West Michigan", 412, 226, 612, 424, 0.080, "Grand Rapids, Muskegon, Ludington, Big Rapids."),
    "thumb": ("Mid-Michigan and the Thumb", 590, 222, 810, 420, 0.084, "Lansing, Flint, Saginaw, and all that sugar beet."),
    "southwest": ("Southwest Michigan", 410, 120, 625, 262, 0.082, "Kalamazoo, Battle Creek, St. Joseph, Jackson's edge."),
    "southeast": ("Southeast Michigan", 598, 120, 802, 290, 0.080, "Ann Arbor, Jackson, Monroe, Port Huron and the big one."),
    "detroit": ("Metro Detroit", 692, 170, 782, 254, 0.034, "Every freeway, and which way it was moving."),
    "trails": ("Michigan Outdoors", 135, 108, 806, 852, 0.262, "Campgrounds and lighthouses of both peninsulas."),
}
STATE = ("state", "trails")

PAPER = (244, 238, 220)
LAND = (250, 246, 228)
SEA = (182, 214, 228)
SHORE = (92, 142, 168)
OUT = (232, 226, 206)
COUNTY = (190, 168, 140)
INK = (52, 46, 44)
FREEWAY, FREEWAY_EDGE = (62, 104, 176), (30, 52, 100)
US = (206, 62, 48)
M = (150, 118, 84)
LOOP = (120, 150, 120)
GREEN = (62, 124, 70)


def polys(g):
    if g.is_empty:
        return []
    return [g] if g.geom_type == "Polygon" else [p for p in getattr(g, "geoms", []) if p.geom_type == "Polygon"]


def lines(g):
    if g.is_empty:
        return []
    return [g] if g.geom_type == "LineString" else [q for p in getattr(g, "geoms", []) for q in lines(p)]


def read(path):
    r = shapefile.Reader(str(path))
    for s in r.iterShapeRecords():
        if s.shape.points:
            yield s.record.as_dict(), transform(TO, shape(s.shape.__geo_interface__))


def road_name(full, kind):
    """("I", "75"), ("U", "131"), ("M", "22") or None for what has no shield. Business loops go by the thin line they are."""
    if re.search(r"Bus|Alt|Spr|Conn|Lp", full):
        return None
    m = re.match(r"(I-|US Hwy|State Rte|State Hwy|M-)\s*(\d+)", full)
    if not m:
        return None
    return {"I": "I", "U": "U"}.get(m.group(1)[0], "M"), m.group(2)


def load(src):
    src = Path(src)
    out = {}
    out["counties"] = [(r["NAME"], g) for r, g in read(src / "cb_2023_us_county_500k/cb_2023_us_county_500k.shp") if r["STATEFP"] == "26"]
    out["land"] = unary_union([g.buffer(20) for _, g in out["counties"]])
    prov = json.loads((src / "prov.geojson").read_text())
    near = box(-93, 40, -80, 50)
    around = []
    for f in prov["features"]:
        g = shape(f["geometry"]).buffer(0)
        if f["properties"]["admin"] in ("Canada", "United States of America") and f["properties"]["name"] != "Michigan" and g.intersects(near):
            around.append((f["properties"]["name"], transform(TO, g.intersection(near))))
    out["around"] = around
    roads = {}
    for r, g in read(src / "tl_2023_26_prisecroads/tl_2023_26_prisecroads.shp"):
        full = r["FULLNAME"] or ""
        name = road_name(full, r["RTTYP"])
        if name == ("U", "27"):
            # It has been US 127 since 2002, and nothing south of Lansing.
            name = ("U", "127") if g.bounds[1] > 300000 else None
        way = "F" if r["MTFCC"] == "S1100" else name[0] if name else "L"
        roads.setdefault((way, name), []).extend(lines(g))
    out["roads"] = [(w, n, linemerge(ls) if len(ls) > 1 else ls[0]) for (w, n), ls in roads.items()]
    water = {}
    for p in sorted((src / "water").glob("*_areawater.shp")):
        for r, g in read(p):
            # H2053 is the open water of the Great Lakes: that is what is not land.
            if r["MTFCC"] in ("H2030", "H2040", "H3010") and g.area > 6e4:
                water.setdefault((r["FULLNAME"], r["MTFCC"]), []).append(g)
    lakes = []
    for (name, kind), gs in water.items():
        for g in polys(unary_union([x.buffer(3) for x in gs])):
            if g.area > 2.5e5 and g.intersection(out["land"]).area > g.area * 0.5:
                lakes.append((name if kind != "H3010" else "", g))
    out["lakes"] = lakes
    pop = {}
    for r in csv.DictReader(open(src / "sub-est2023_26.csv", encoding="latin-1")):
        if r["SUMLEV"] == "162":
            pop[re.sub(r" (city|village|township)$", "", r["NAME"])] = int(r["POPESTIMATE2023"])
    towns = []
    for r, g in read(src / "cb_2023_26_place_500k/cb_2023_26_place_500k.shp"):
        n = r["NAME"]
        towns.append((pop.get(n, min(int(r["ALAND"] / 1e4), 3000)), n, g.representative_point().coords[0]))
    # Townships as large as cities, which the list of places leaves out.
    out["towns"] = sorted(towns, reverse=True)
    out["camps"] = [(c["n"], c["at"]) for c in json.loads((ROOT / "game/data/campgrounds.json").read_text())["camps"]]
    out["lights"] = [(c["n"], c["at"]) for c in json.loads((ROOT / "game/data/lighthouses.json").read_text())]
    return out


class Sheet:
    def __init__(self, key, data):
        self.key, self.data = key, data
        self.title, x0, y0, x1, y1, self.km, self.about = SHEETS[key]
        self.x0, self.y0, self.x1, self.y1 = (v * 1000.0 for v in (x0, y0, x1, y1))
        self.w, self.h = round((x1 - x0) / self.km), round((y1 - y0) / self.km)
        self.wide, self.tall = self.w + MARGIN * 2, self.h + MARGIN * 2
        self.im = Image.new("RGB", (self.w * UP, self.h * UP), SEA)
        self.d = ImageDraw.Draw(self.im)
        self.view = box(self.x0, self.y0, self.x1, self.y1)
        self.full = []                                    # what has letters on it already
        self.big = key in STATE

    def at(self, x, y):
        return (x - self.x0) / self.km / 1000 * UP, (self.y1 - y) / self.km / 1000 * UP

    def area(self, g, fill, edge=None, width=1, isles=SEA):
        g = g.intersection(self.view).simplify(self.km * 300)
        for p in polys(g):
            self.d.polygon([self.at(*q[:2]) for q in p.exterior.coords], fill=fill)
            for hole in p.interiors:
                self.d.polygon([self.at(*q[:2]) for q in hole.coords], fill=isles)
            if edge:
                for ring in [p.exterior, *p.interiors]:
                    self.d.line([self.at(*q[:2]) for q in ring.coords], fill=edge, width=width * UP // 2)

    def way(self, g, fill, width):
        q = width * UP
        for s in lines(g.intersection(self.view.buffer(2000)).simplify(self.km * 250)):
            pts = [self.at(*p[:2]) for p in s.coords]
            self.d.line(pts, fill=fill, width=max(1, round(q)), joint="curve")
            if q > 5:
                for x, y in (pts[0], pts[-1]):
                    self.d.ellipse([x - q / 2, y - q / 2, x + q / 2, y + q / 2], fill=fill)

    def free(self, b, grow=2):
        b = (b[0] - grow * UP, b[1] - grow * UP, b[2] + grow * UP, b[3] + grow * UP)
        if b[0] < 4 or b[1] < 4 or b[2] > self.im.width - 4 or b[3] > self.im.height - 4:
            return False
        return not any(b[0] < o[2] and b[2] > o[0] and b[1] < o[3] and b[3] > o[1] for o in self.full)

    def letters(self, x, y, text, face, size, fill, anchor="mm", halo=LAND, force=False, dry=False):
        f = font(face, round(size * UP))
        b = self.d.textbbox((x, y), text, font=f, anchor=anchor)
        if not force and not self.free(b):
            return False
        if not dry:
            self.d.text((x, y), text, font=f, fill=fill, anchor=anchor, stroke_width=round(size * UP * 0.11) if halo else 0, stroke_fill=halo)
            self.full.append(b)
        return True

    def spaced(self, x, y, text, face, size, fill, gap, turn=0.0):
        """Wide letters over a lake or a county, one after another."""
        f = font(face, round(size * UP))
        wide = sum(f.getlength(c) + gap * UP for c in text) - gap * UP
        im = Image.new("RGBA", (round(wide) + 8 * UP, round(size * UP * 1.6)), (*fill, 0))
        d = ImageDraw.Draw(im)
        q = 4 * UP
        for c in text:
            d.text((q, im.height / 2), c, font=f, fill=(*fill, 255), anchor="lm")
            q += f.getlength(c) + gap * UP
        im = im.rotate(turn, expand=True, resample=Image.BICUBIC)
        self.im.paste(im, (round(x - im.width / 2), round(y - im.height / 2)), im)
        self.full.append((x - im.width / 2, y - im.height / 2, x + im.width / 2, y + im.height / 2) if not turn else (x, y, x, y))

    def shield(self, x, y, kind, n):
        s = (11 if self.big else 13) * UP
        w = s * (1.0 if len(n) < 3 else 1.3)
        b = (x - w, y - s, x + w, y + s)
        if not self.free(b, 5):
            return False
        d = self.d
        size = {1: 1.25, 2: 1.2, 3: 1.0}[len(n)] * s / UP
        if kind == "I":
            d.polygon([(x - w, y - s * 0.75), (x - w * 0.5, y - s), (x, y - s * 0.8), (x + w * 0.5, y - s), (x + w, y - s * 0.75), (x + w * 0.95, y + s * 0.2), (x, y + s * 1.05), (x - w * 0.95, y + s * 0.2)], fill=FREEWAY_EDGE)
            d.polygon([(x - w, y - s * 0.75), (x - w * 0.5, y - s), (x, y - s * 0.8), (x + w * 0.5, y - s), (x + w, y - s * 0.75), (x + w, y - s * 0.42), (x - w, y - s * 0.42)], fill=(200, 50, 46))
            ink, dy = (255, 255, 255), 0.12
        elif kind == "U":
            d.polygon([(x - w, y - s * 0.7), (x - w * 0.6, y - s), (x, y - s * 0.85), (x + w * 0.6, y - s), (x + w, y - s * 0.7), (x + w * 0.9, y + s * 0.4), (x, y + s * 1.05), (x - w * 0.9, y + s * 0.4)], fill=(255, 255, 255), outline=INK, width=UP)
            ink, dy = INK, 0.0
        else:
            d.polygon([(x, y - s * 1.1), (x + w * 1.1, y), (x, y + s * 1.1), (x - w * 1.1, y)], fill=(255, 255, 255), outline=INK, width=UP)
            ink, dy, size = INK, 0.0, size * 0.85
        d.text((x, y + s * dy), n, font=font("cond", round(size * UP)), fill=ink, anchor="mm")
        self.full.append(b)
        return True

    # -------------------------------------------------------------- the picture

    def draw(self):
        data, d, big = self.data, self.d, self.big
        for k in range(3):
            # Lighter toward the shore.
            c = [(170, 205, 222), (190, 219, 231), (203, 227, 236)][k]
            self.area(data["land"].simplify(self.km * 700).buffer((12, 7, 3)[k] * self.km / 0.262 * 1000), c)
        for name, g in data["around"]:
            self.area(g, OUT, (170, 160, 140), 2)
        self.area(data["land"], LAND)
        tints = ((250, 244, 220), (245, 247, 224), (250, 238, 222), (241, 244, 230), (252, 248, 232))
        for k, (name, g) in enumerate(data["counties"]):
            self.area(g, tints[(k * 7 + len(name)) % 5])
        small = 9e5 if big else 2.5e5 if self.km > 0.06 else 1e5
        for name, g in data["lakes"]:
            if g.area > small and g.intersects(self.view):
                self.area(g, SEA, SHORE, 1, LAND)
        for name, g in data["counties"]:
            for p in polys(g):
                self.way(p.exterior, COUNTY, 0.8)
        self.shoreline()
        k = 0.72 if big else 1.0 if self.km > 0.06 else 1.5
        order = {"L": 0, "M": 1, "U": 2, "F": 3, "I": 3}
        roads = sorted(data["roads"], key=lambda r: order[r[0]])
        for way, name, g in roads:
            if way == "L" and not big:
                self.way(g, LOOP if self.km > 0.06 else (150, 140, 130), 1.2 * k)
            elif way == "M":
                self.way(g, M, 2.0 * k)
            elif way == "U":
                self.way(g, US, 3.0 * k)
        for way, name, g in roads:
            if order[way] == 3:
                self.way(g, FREEWAY_EDGE, 6.0 * k)
        for way, name, g in roads:
            if order[way] == 3:
                self.way(g, FREEWAY, 4.2 * k)
                self.way(g, (236, 226, 130), 0.9 * k)
        self.around_names()
        if self.key == "trails":
            self.outdoors()
        self.towns(1)
        self.shields(roads)
        self.towns(2)
        self.county_names()
        if not big:
            self.lake_names()
            self.lights()
        return self.finish()

    def shoreline(self):
        for p in polys(self.data["land"].intersection(self.view.buffer(3000))):
            for ring in [p.exterior, *p.interiors]:
                for s in lines(LineString(ring.coords).intersection(self.view)):
                    self.d.line([self.at(*q[:2]) for q in s.simplify(self.km * 250).coords], fill=SHORE, width=round(1.4 * UP))

    def around_names(self):
        for text, lon, lat, size, turn in (("LAKE MICHIGAN", -87.0, 43.6, 40, 80), ("LAKE SUPERIOR", -86.6, 47.35, 40, 4), ("LAKE HURON", -82.75, 44.75, 40, -62), ("LAKE ERIE", -83.0, 41.83, 24, 30), ("Saginaw Bay", -83.55, 43.88, 17, 40),
                                           ("Lake St. Clair", -82.72, 42.46, 15, 0), ("Grand Traverse Bay", -85.55, 45.02, 12, 70), ("Little Traverse Bay", -85.05, 45.40, 11, 0), ("Whitefish Bay", -84.85, 46.62, 13, 0), ("Keweenaw Bay", -88.32, 46.95, 12, 60),
                                           ("Straits of Mackinac", -84.95, 45.80, 11, 0), ("Green Bay", -87.35, 45.35, 15, 50), ("Thunder Bay", -83.33, 44.98, 11, 0), ("Big Bay de Noc", -86.75, 45.75, 11, 60)):
            x, y = self.at(*TO(lon, lat))
            if text[-1].isupper():
                # On the map of a region it is wherever there is room for it.
                if not self.big:
                    size *= 1.3
                if 0 < x < self.im.width and 0 < y < self.im.height:
                    self.spaced(x, y, text, "didone", size, (74, 124, 156), size * 0.45, turn)
            elif 0 < x < self.im.width and 0 < y < self.im.height and self.km < 0.2:
                self.spaced(x, y, text, "script" if False else "serif", size * 1.7, (74, 124, 156), 2, turn)
        for text, lon, lat in (("ONTARIO", -81.95, 43.2), ("ONTARIO", -83.6, 46.75), ("WISCONSIN", -89.6, 45.4), ("INDIANA", -85.7, 41.60), ("OHIO", -83.9, 41.58)):
            x, y = self.at(*TO(lon, lat))
            if 60 < x < self.im.width - 60 and 30 < y < self.im.height - 20:
                self.spaced(x, y, text, "didone", 22, (150, 138, 116), 9)

    def county_names(self):
        for name, g in self.data["counties"]:
            g = g.intersection(self.view)
            if g.is_empty or g.area < 2e8 and not self.km < 0.06:
                continue
            p = g.representative_point()
            x, y = self.at(p.x, p.y)
            size = 11 if self.big else 19
            for dx, dy in ((0, 0), (0, -26), (0, 26), (-40, 0), (40, 0), (0, -52), (0, 52), (-50, 30), (50, -30)):
                if self.letters(x + dx * UP, y + dy * UP, name.upper(), "sans", size, (186, 158, 126), halo=None):
                    break

    def lake_names(self):
        done = set()
        for name, g in sorted(self.data["lakes"], key=lambda e: -e[1].area):
            if not name or name in done or g.area < (3.5e6 if self.km > 0.06 else 8e5) or not g.intersects(self.view):
                continue
            p = g.representative_point()
            x, y = self.at(p.x, p.y)
            done.add(name)
            name = re.sub(r"\bLk\b", "Lake", name)
            for dx, dy in ((0, 0), (0, -16), (0, 16), (50, 0), (-50, 0)):
                if self.letters(x + dx * UP, y + dy * UP, name, "serif", 14, (58, 110, 146)):
                    break

    def dot(self, x, y, n):
        r = (2.4 if n < 2000 else 3.2 if n < 10000 else 4.4 if n < 50000 else 6.0) * UP * (0.85 if self.big else 1.1)
        self.d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255) if n < 200000 else INK, outline=INK, width=round(1.3 * UP))
        self.full.append((x - r, y - r, x + r, y + r))
        return r

    def towns(self, turn):
        """First the large ones, then, after the shields of the roads, as many as there is room for."""
        big = self.big
        for n, name, at in self.data["towns"]:
            large = n > (9000 if big else 4000)
            if large != (turn == 1) or n < (900 if big else 100) or not self.view.contains(box(*at, at[0] + 1, at[1] + 1)):
                continue
            x, y = self.at(*at)
            size = (10.5 if n < 5000 else 12.5 if n < 25000 else 16 if n < 80000 else 21 if n < 400000 else 28) * (1.0 if big else 1.42)
            if self.km < 0.06:
                size = 17 if n < 60000 else 22 if n < 400000 else 46
            face = "round" if n < 25000 else "sans"
            g = (5 if n < 10000 else 8) * UP
            f = font(face, round(size * UP))
            for ax, ay, anchor in ((g, 0, "lm"), (-g, 0, "rm"), (0, -g, "mb"), (0, g, "mt"), (g * 0.8, -g, "lb"), (g * 0.8, g, "lt"), (-g * 0.8, -g, "rb"), (-g * 0.8, g, "rt")):
                if self.free((x - 4, y - 4, x + 4, y + 4), 0) and self.free(self.d.textbbox((x + ax, y + ay), name, font=f, anchor=anchor), 1):
                    self.dot(x, y, n)
                    self.letters(x + ax, y + ay, name, face, size, INK, anchor, force=True)
                    break

    def shields(self, roads):
        for way, name, g in sorted(roads, key=lambda r: {"F": 0, "I": 0, "U": 1, "M": 2, "L": 3}[r[0]]):
            if not name or way == "F" and False:
                continue
            seen = []
            every = (95 if self.big else 34 if self.km > 0.06 else 11) * 1000 * (1.0 if name[0] != "M" else 1.2)
            if self.big and name[0] == "M" and g.length < 60000:
                continue
            for s in sorted(lines(g.intersection(self.view)), key=lambda q: -q.length):
                if s.length < every * 0.12:
                    break
                q = min(every * 0.5, s.length * 0.5)
                while q < s.length:
                    for off in (0, 0.12, -0.12, 0.25, -0.25):
                        p = s.interpolate(min(max(q + off * every, 0), s.length))
                        if all(math.dist((p.x, p.y), o) > every * 0.55 for o in seen) and self.shield(*self.at(p.x, p.y), *name):
                            seen.append((p.x, p.y))
                            break
                    q += every

    def lights(self):
        for name, at in self.data["lights"]:
            if self.x0 < at[0] < self.x1 and self.y0 < at[1] < self.y1:
                self.light(*self.at(*at), 8)

    def light(self, x, y, s):
        s *= UP
        d = self.d
        d.polygon([(x - s * 0.36, y + s), (x + s * 0.36, y + s), (x + s * 0.22, y - s * 0.3), (x - s * 0.22, y - s * 0.3)], fill=(255, 255, 255), outline=INK, width=UP)
        d.rectangle([x - s * 0.3, y - s * 0.75, x + s * 0.3, y - s * 0.3], fill=(250, 206, 60), outline=INK, width=UP)
        d.polygon([(x - s * 0.4, y - s * 0.72), (x + s * 0.4, y - s * 0.72), (x, y - s * 1.2)], fill=(206, 50, 44))
        self.full.append((x - s * 0.4, y - s, x + s * 0.4, y + s))

    def outdoors(self):
        done = []
        for name, at in self.data["camps"]:
            if any(math.dist(at, o) < 5500 for o in done):
                continue
            done.append(at)
            x, y = self.at(*at)
            s = 8.5 * UP
            self.d.polygon([(x, y - s), (x + s, y + s * 0.7), (x - s, y + s * 0.7)], fill=GREEN, outline=(24, 66, 38), width=UP)
            self.d.polygon([(x, y - s * 0.1), (x + s * 0.34, y + s * 0.7), (x - s * 0.34, y + s * 0.7)], fill=(244, 236, 200))
            self.full.append((x - s, y - s, x + s, y + s))
        for name, at in self.data["lights"]:
            if not any(math.dist(at, o) < 2500 for o in done):
                self.light(*self.at(*at), 9)

    # -------------------------------------------------------------- the sheet of paper

    def corner(self):
        """Where the title goes: the corner with the least on it."""
        w, h = (560, 262 if self.key == 'trails' else 228) if self.big else (560, 192)
        best = None
        for x, y in ((16, 16), (self.w - w - 16, 16), (16, self.h - h - 16), (self.w - w - 16, self.h - h - 16)):
            b = (x * UP, y * UP, (x + w) * UP, (y + h) * UP)
            land = self.data["land"].intersection(box(self.x0 + x * self.km * 1000, self.y1 - (y + h) * self.km * 1000, self.x0 + (x + w) * self.km * 1000, self.y1 - y * self.km * 1000)).area
            n = land / 1e6 / (w * h * self.km ** 2) * 40 + sum(1 for o in self.full if b[0] < o[2] and b[2] > o[0] and b[1] < o[3] and b[3] > o[1])
            if best is None or n < best[0]:
                best = (n, x, y, w, h)
        return best[1:]

    def finish(self):
        d = self.d
        x, y, w, h = (v * UP for v in self.corner())
        d.rectangle([x, y, x + w, y + h], fill=PAPER, outline=INK, width=2 * UP)
        d.rectangle([x + 5 * UP, y + 5 * UP, x + w - 5 * UP, y + h - 5 * UP], outline=INK, width=UP)
        top = y + 14 * UP
        size = 74 if len(self.title) < 12 else 42
        f = font("west" if self.key != "trails" else "west", size * UP)
        while f.getlength(self.title) > w - 40 * UP:
            size -= 1
            f = font("west", size * UP)
        d.text((x + w / 2, top), self.title, font=f, fill=(150, 44, 36) if self.key != "trails" else GREEN, anchor="ma")
        top += size * 1.3 * UP
        sub = {"trails": "Campgrounds and lighthouses", "state": "Official-ish highway map"}.get(self.key, "Rand McNotally road map")
        d.text((x + w / 2, top), sub, font=font("serif", 23 * UP), fill=INK, anchor="ma")
        top += 40 * UP
        # What the lines mean.
        keys = [("Freeway", FREEWAY, 5), ("US highway", US, 3), ("State road", M, 2)]
        for k, (text, c, wide) in enumerate(keys):
            q = x + (24 + k * 178) * UP
            if c == FREEWAY:
                d.line([q, top + 11 * UP, q + 36 * UP, top + 11 * UP], fill=FREEWAY_EDGE, width=7 * UP)
            d.line([q, top + 11 * UP, q + 36 * UP, top + 11 * UP], fill=c, width=wide * UP)
            d.text((q + 44 * UP, top + 11 * UP), text, font=font("round", 18 * UP), fill=INK, anchor="lm")
        top += 34 * UP
        if self.key == "trails":
            for k, text in enumerate(("Campground", "Lighthouse")):
                q = x + (110 + k * 210) * UP
                if k == 0:
                    s = 9 * UP
                    d.polygon([(q, top + 2 * UP), (q + s, top + 18 * UP), (q - s, top + 18 * UP)], fill=GREEN)
                else:
                    self.light(q, top + 11 * UP, 9)
                d.text((q + 18 * UP, top + 11 * UP), text, font=font("round", 18 * UP), fill=INK, anchor="lm")
            top += 34 * UP
        # Miles.
        miles = 50 if self.big else 20 if self.km > 0.06 else 5
        long = miles * 1.609344 / self.km * UP
        q = x + w / 2 - long / 2
        for k in range(4):
            d.rectangle([q + long * k / 4, top + 8 * UP, q + long * (k + 1) / 4, top + 15 * UP], fill=INK if k % 2 == 0 else (255, 255, 255), outline=INK, width=UP)
        d.text((q - 8 * UP, top + 11 * UP), "0", font=font("round", 17 * UP), fill=INK, anchor="rm")
        d.text((q + long + 8 * UP, top + 11 * UP), f"{miles} miles", font=font("round", 17 * UP), fill=INK, anchor="lm")
        # A square of the grid is a letter and a number, on the margin of the sheet.
        im = Image.new("RGB", (self.wide * UP, self.tall * UP), PAPER)
        im.paste(self.im, (MARGIN * UP, MARGIN * UP))
        e = ImageDraw.Draw(im)
        e.rectangle([MARGIN * UP - UP, MARGIN * UP - UP, (self.wide - MARGIN) * UP, (self.tall - MARGIN) * UP], outline=INK, width=2 * UP)
        nx, ny = max(4, round(self.w / 330)), max(4, round(self.h / 330))
        f = font("sans", 24 * UP)
        for k in range(nx):
            q = (MARGIN + self.w * (k + 0.5) / nx) * UP
            for r in (MARGIN / 2, self.tall - MARGIN / 2):
                e.text((q, r * UP), "ABCDEFGHIJKLMNOP"[k], font=f, fill=INK, anchor="mm")
        for k in range(ny):
            q = (MARGIN + self.h * (k + 0.5) / ny) * UP
            for r in (MARGIN / 2, self.wide - MARGIN / 2):
                e.text((r * UP, q), str(k + 1), font=f, fill=INK, anchor="mm")
        im = im.resize((self.wide, self.tall), Image.LANCZOS)
        px = im.load()
        # Where it was folded.
        for k in range(1, 4):
            c = self.wide * k // 4
            for dx, m in ((-2, 0.97), (-1, 0.90), (0, 0.86), (1, 0.96), (2, 1.02)):
                for yy in range(self.tall):
                    px[c + dx, yy] = tuple(min(255, int(v * m)) for v in px[c + dx, yy])
        for k in range(1, 3):
            c = self.tall * k // 3
            for dy, m in ((-2, 0.97), (-1, 0.90), (0, 0.86), (1, 0.96), (2, 1.02)):
                for xx in range(self.wide):
                    px[xx, c + dy] = tuple(min(255, int(v * m)) for v in px[xx, c + dy])
        return im


DATA = None


def make(key):
    s = Sheet(key, DATA)
    im = s.draw()
    path = ROOT / "game/data/maps" / f"{key}.bin"             # (.webp files Godot would make textures of)
    path.parent.mkdir(exist_ok=True)
    im.save(path, "WEBP", quality=78, method=6)
    # meters of the world at the left upper corner of the sheet, and how many go to a pixel
    m = s.km * 1000
    return key, {"n": s.title, "x": s.about, "w": s.wide, "h": s.tall, "at": [s.x0 - MARGIN * m, s.y1 + MARGIN * m], "m": m, "box": [s.x0, s.y0, s.x1, s.y1]}, path.stat().st_size


def main():
    global DATA
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("src", type=Path)
    ap.add_argument("--only")
    a = ap.parse_args()
    (ROOT / "game/data/maps").mkdir(exist_ok=True)
    DATA = load(a.src)
    keys = a.only.split(",") if a.only else list(SHEETS)
    with ProcessPoolExecutor(4) as ex:
        made = list(ex.map(make, keys))
    for k, i, size in made:
        print(k, i["w"], i["h"], size // 1024, "KB")
    if not a.only:
        (ROOT / "game/data/maps.json").write_text(json.dumps({k: i for k, i, _ in made}, separators=(",", ":")).replace("},", "},\n") + "\n")


if __name__ == "__main__":
    main()
