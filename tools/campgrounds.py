#!/usr/bin/env python3
"""Every campground in Michigan's state parks, recreation areas and state forests, for the game.

  python3 tools/osm_pick.py michigan-latest.osm.pbf DIR/osm.jsonl        # once, see there
  python3 tools/campgrounds.py --work DIR --osm DIR/osm.jsonl --out game/data/campgrounds.json [--pictures DIR]

Which campgrounds there are, what they offer, how many sites a state forest campground has, and where cabins,
yurts, bathrooms and offices stand comes from the Michigan DNR's open data. Single campsites come from
OpenStreetMap where somebody mapped them (tourism=camp_pitch), those of the horse camps from the fire rings the DNR
measured. Everywhere else the campground's own loop roads (Overture) are lined with as many sites as it has;
their numbers are the ones printed on the DNR's campground maps (NUMBERS).

  {"camps": [{"n": name, "k": kind, "at": [x, y], "say": what the DNR says it has, "text": what it says of the pads (paved, gravel, sand, ...),
              "sites": [[x, y, way, width, depth, number], ...], "real": how many of them (the first ones) are mapped,
              "things": [[what, x, y, way], ...]}, ...],
   "buildings": [[what, x, y, way, name, 1 if it is on the map of the game, park], ...]}

  x, y      EPSG:3078 meters. Of a site: where it starts, at the edge of the road (or the middle of its front)
  way       degrees against the clock from east: into the site; for things and buildings: where their front looks
  kinds     modern, semi, rustic, horse, group, walk (on foot or by canoe)
  things    vault, pump, tap, dump, play, board, sign, bin, picket, hitch, manure
  buildings bath, cabin, mini, camper, yurt, lodge, office, pavilion, store
"""
from __future__ import annotations

import argparse
import json
import math
import multiprocessing
import re
import sys
import urllib.parse
import urllib.request
from collections import defaultdict
from pathlib import Path

import numpy as np
import pyarrow as pa
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.parquet as pq
import shapely
from pyproj import Transformer
from shapely.geometry import LineString, MultiLineString, Point, Polygon
from shapely.ops import linemerge

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402

TO_M = Transformer.from_crs(4326, 3078, always_xy=True)
DNR = "https://services3.arcgis.com/Jdnp1TjADvSDxMAX/arcgis/rest/services"
LAYERS = {
    "search": ("DNRRecreationSearchPointsOPENDATA", 0),
    "sfcg": ("State_Forest_Campground_Recreation_Search_Points", 0),
    "facilities": ("DNRFacilitiesOPENDATA", 0),
    "basefeatures": ("DNRRecreationBaseFeatures_ReadOnly", 0),
    "amenity": ("DNRReferenceAssetsOPENDATA", 7),
    "waterutil": ("DNRReferenceAssetsOPENDATA", 15),
    "unitpoly": ("DNRManagementBoundariesOPENDATA", 8),
}

# Site numbers as printed on the DNR's campground maps (michigan.gov/recsearch, December 2026), or as its text gives them.
NUMBERS = {
    "Algonac Modern Riverfront": "1-220", "Algonac Modern Wagon Wheel": "221-296", "Aloha Modern": "1-29,31-46,48-290",
    "Bay City Modern": "1-189", "Bewabic Modern": "1-134", "Brighton Appleton Lake": "1-24", "Brighton Bishop Lake": "1-144",
    "Brighton Murray Lake": "1-25", "Brighton Equestrian": "1-15",
    "Clear Lake Modern": "100-120,122,124-148,150-168,170,172,174-182,184-199,200-202,204,206,208-210,212,214-218,220-223,225,227,229-240,242-249,251,252,254-292,294-296,298",
    "Fayette Modern": "1-61", "Fisherman's Island": "1-80", "Fort Custer Equestrian": "1-7", "Fort Custer Modern": "1-219",
    "Fort Wilkins West and East": "1-81,101-179", "Grand Haven Modern": "1-44,46-144,146-161",
    "Harrisville Modern": "1-11,13-14,16-32,35,37-58,60-69,71,74,76-96,98,100,103-108,110-114,116-117,119-133,135-158,162-172,174,176,185-222,226",
    "Hartwick Pines Modern": "1-100", "Hayes Modern": "1-55,57-60,62-185", "Highland Rustic and Equestrian": "1-25",
    "Hoffmaster Modern": "1-293", "Holly McGinnis Lake": "1-144,147-161", "Indian Lake South": "1-143", "Indian Lake West": "1-3,5-8,10-72",
    "Interlochen Duck Lake": "300-310,313-315,317,319-392,395-414,416-424,426-427,429-489,491-492,494-495,497-508",
    "Interlochen Green Lake": "600,602-607,609,611-613,616-627,629,631,700-727", "Lake Gogebic Modern": "1-72,74,76,78,80,82,86-95,97,98,100,101",
    "Lake Gogebic Semi-Modern": "103-127", "Lakeport Modern North": "57-250", "Lakeport Modern South": "1-56", "Leelanau Rustic": "1-51",
    "Lime Island tent": "1-10", "Ludington Pines Modern": "1-97", "Ludington Cedar Modern": "98-211", "Ludington Beechwood Modern": "212-354",
    "Ludington Rustic, Walk-in": "1-10", "McLain Modern": "1-28,30-38,40-77,86-91,100-135", "Mears Modern": "1-175", "Metamora-Hadley Modern": "1-214",
    "Mitchell Modern": "1-221", "Muskallonge Lake Modern": "1-10,12-35,37,39,41,43,45,47,49-55,58,60-159", "Muskegon Channel": "1-92,101-147",
    "Muskegon Lake Michigan": "1-106", "Negwegon": "1-4", "Newaygo Poplar and Oak": "1-99", "North Higgins Lake Modern": "1-43,45-93,101-117,119-131,134,136-187",
    "Orchard Beach Modern": "1-26,28-45,47-48,50-60,62,64-110,112,114,116,118,120-138,140,142-168", "Orchard Beach Walk-in": "1-6",
    "Ortonville Equestrian": "1-21", "Otsego Lake Modern": "1-160", "Petoskey Dunes": "81-180", "Petoskey Tannery Creek": "1-30,32-33,35-80",
    "Pinckney Bruin Lake Modern": "1-84,90-135,163-173,175-185", "Pinckney Blind Lake": "1-10", "Pontiac Lake Modern": "1-176", "Pontiac Lake Equestrian": "1-25",
    "Porcupine Mountains Lost Creek": "1-3", "Porcupine Mountains Union River": "1-3", "Porcupine Mountains White Pine": "1-8", "Port Crescent Modern": "1-143",
    "Port Crescent Hammock": "1-2", "Proud Lake Modern": "1-130", "Seven Lakes Modern": "1-71", "Silver Lake Modern": "1-200", "Sleeper Modern": "1,6-7,9-163,165-226",
    "South Higgins Lake Modern": "1-162,200-257,301-386,400-492", "Sterling Modern": "1-256",
    "Straits Modern": "1-6,8-12,14-25,27,29-94,96,98-107,110-115,117-140,143-146,149-154,156-164,166-177,179-187,190-201,203,206-236,238,240-270",
    "Tahquamenon Falls Lower Falls": "1-82,101-188", "Tahquamenon Falls Rivermouth Modern": "1-44,46-72", "Tahquamenon Falls Rivermouth Pines Semi": "101-112,114-136",
    "Tahquamenon Falls Backcountry": "1-3", "Tawas Point Modern": "1-193", "Tippy Dam Rustic": "1-15,18-40",
    "Traverse City Modern": "2,4-167,201-265,301-363,402-450", "Van Buren Modern": "1-220", "Van Riper Modern": "1-83,85,87-124", "Van Riper Rustic": "125-147",
    "Warren Dunes Mt. Randall": "1-4,6-50,52-64,66-185", "Warren Dunes Hilldebrandt": "186-222", "Waterloo Green Lake": "1-9,11-25",
    "Waterloo Portage Lake": "1-16,19-136", "Waterloo Sugarloaf Lake": "1-110,112-113,115-164", "Waterloo Rustic Equestrian": "1-25", "Waterloo Rustic Hike-in": "1-5",
    "Wells Modern": "1-150", "Wilderness East Lakeshore": "301-365", "Wilderness West Lakeshore": "401-471", "Wilderness Pines": "501-599", "Wilderness Full-Hookup": "201-218",
    "Wilderness Rustic, Walk-in": "101-125", "Wilderness Backcountry": "1", "Wilson Modern": "1-12,14-16,19-38,40-110,112-160",
    "Yankee Springs Deep Lake": "1-78", "Yankee Springs Equestrian": "1-25", "Young Oak": "1-51", "Young Terrace": "52-92", "Young Spruce": "93-240",
    "Craig Lake Backcountry": "1-2,5-24", "Craig Lake Paddle": "3-4", "Island Lake Canoe": "1-2", "Ionia Equestrian": "101-146",
    # The DNR's table has no number for these.
    "Garnet Lake": "1-8", "Kingston Lake": "1-16",
}
# Group camps: how many places to camp, where the text says so.
GROUPS = {"Bay City Youth": 2, "Brighton Three Fires": 6, "Fort Wilkins Group": 4, "Hartwick Pines Group": 2, "Hoffmaster Group": 2, "Island Lake Group": 2,
          "Muskegon Group": 8, "Petoskey Group": 3, "Porcupine Mountains Group": 2, "Rifle River Group": 3, "Van Buren Youth": 2, "Warren Dunes Youth": 6,
          "Waterloo Group": 5, "Yankee Springs Group": 4, "Negwegon": 4}
# Where the DNR's point is off, at a gate or in the woods beside it (EPSG:3078).
PLACES = {"Proud Lake Modern": (702850, 226650), "Pinckney Bruin Lake Modern": (660850, 209850), "Holly McGinnis Lake": (702130, 255700)}
LODGING = re.compile(r"Cabin|Yurt|Lodge|Tiny Hous|Cottage|Bunkhouse|Villa|Dome|House$|Hybrid|Rent-A|Outdoor Center|Conference", re.I)
SMALL_ROADS = {"service", "track", "unclassified", "residential", "living_street", "unknown"}
# Of a site: narrowest and usual width, depth, how far it is turned from square to the road.
SIZE = {"modern": (7.2, 11.5, 14.0, 28.0), "semi": (8.0, 12.0, 14.0, 22.0), "rustic": (10.0, 24.0, 15.0, 12.0), "horse": (13.0, 20.0, 19.0, 12.0),
        "walk": (12.0, 30.0, 12.0, 0.0), "group": (20.0, 26.0, 24.0, 0.0)}
WIDEST = {"modern": 26.0, "semi": 30.0, "rustic": 60.0, "horse": 40.0, "walk": 60.0, "group": 60.0}
ROAD_EDGE = 2.6               # from the middle of a loop road to where a site begins


def log(*a):
    print(*a, file=sys.stderr, flush=True)


# ---------------------------------------------------------------- sources

def dnr(name: str, work: Path) -> list:
    """All features of a layer of the DNR's open data, kept in `work`."""
    file = work / "dnr" / f"{name}.json"
    if not file.exists():
        service, layer = LAYERS[name]
        out = []
        while True:
            q = urllib.parse.urlencode(dict(where="1=1", outFields="*", outSR=4326, f="geojson", resultOffset=len(out), resultRecordCount=1000))
            with urllib.request.urlopen(f"{DNR}/{urllib.parse.quote(service)}/FeatureServer/{layer}/query?{q}", timeout=180) as r:
                part = json.load(r)["features"]
            out += part
            if len(part) < 1000:
                break
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(json.dumps(out))
    return json.loads(file.read_text())


def close_by(layer: str, work: Path, centers: np.ndarray) -> pa.Table:
    """An Overture layer within about 1 km of the places in `centers` (lon, lat)."""
    file = work / f"near_{layer}.parquet"
    if not file.exists():
        theme, kind, _ = sources.OVERTURE_LAYERS[layer]
        d = ds.dataset(f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}/theme={theme}/type={kind}/", filesystem=sources._s3(), format="parquet")
        lo, hi = centers.min(0), centers.max(0)
        box = ((pc.field("bbox", "xmin") < hi[0] + 0.02) & (pc.field("bbox", "xmax") > lo[0] - 0.02) & (pc.field("bbox", "ymin") < hi[1] + 0.02) & (pc.field("bbox", "ymax") > lo[1] - 0.02))
        out = []
        for b in d.scanner(columns=[c for c in ("geometry", "subtype", "class", "subclass", "names", "bbox") if c in d.schema.names], filter=box).to_batches():
            bb = b.column("bbox")
            x0, x1, y0, y1 = (np.asarray(bb.field(k)) for k in ("xmin", "xmax", "ymin", "ymax"))
            keep = np.zeros(b.num_rows, bool)
            for lon, lat in centers:
                keep |= (x0 < lon + 0.013) & (x1 > lon - 0.013) & (y0 < lat + 0.0095) & (y1 > lat - 0.0095)
            if keep.any():
                out.append(b.filter(pa.array(keep)))
        pq.write_table(pa.Table.from_batches(out), file)
    return pq.read_table(file)


def meters(g):
    return shapely.transform(g, lambda c: np.stack(TO_M.transform(c[:, 0], c[:, 1]), 1))


class Near:
    """Shapes that can be asked for by place."""

    def __init__(self, shapes, tags=None):
        self.shapes = np.array(list(shapes), dtype=object)
        self.tags = tags
        self.tree = shapely.STRtree(self.shapes)

    def find(self, g):
        return self.tree.query(g, predicate="intersects")

    def at(self, g):
        return self.shapes[self.find(g)]


def numbers(spec: str) -> list:
    out = []
    for part in spec.split(","):
        a, _, b = part.partition("-")
        out += range(int(a), int(b or a) + 1)
    return out


def lookup(table: dict, title: str):
    best = max((k for k in table if title.startswith(k)), key=len, default=None)
    return None if best is None else table[best]


# ---------------------------------------------------------------- laying out sites

def unit(deg):
    return np.array([math.cos(math.radians(deg)), math.sin(math.radians(deg))])


def plot(p, way, w, d):
    """The rectangle of a site that starts at p."""
    f = unit(way)
    s = np.array([-f[1], f[0]]) * w / 2
    p = np.asarray(p)
    return Polygon([p - s, p + s, p + s + f * d, p - s + f * d])


def loops(lines):
    """The pieces between the crossings of these lines: [(line, is it part of a loop)]"""
    net = shapely.unary_union(lines)
    parts = [g for g in getattr(net, "geoms", [net]) if g.length > 0.5]
    ends = [(tuple(np.round(p.coords[0], 1)), tuple(np.round(p.coords[-1], 1))) for p in parts]
    at = defaultdict(list)
    for i, (a, b) in enumerate(ends):
        at[a].append((b, i))
        at[b].append((a, i))
    # Bridges of the graph (Tarjan, without recursion): what isn't one is part of a loop.
    low, num, bridge, n = {}, {}, set(), 0
    for root in at:
        if root in num:
            continue
        stack = [(root, -1, iter(at[root]))]
        num[root] = low[root] = n = n + 1
        while stack:
            v, by, it = stack[-1]
            for w, i in it:
                if i == by:
                    continue
                if w in num:
                    low[v] = min(low[v], num[w])
                else:
                    num[w] = low[w] = n = n + 1
                    stack.append((w, i, iter(at[w])))
                    break
            else:
                stack.pop()
                if stack:
                    u = stack[-1][0]
                    low[u] = min(low[u], low[v])
                    if low[v] > num[u]:
                        bridge.add(by)
    return [(p, i not in bridge) for i, p in enumerate(parts)]


def in_order(parts, start: Point):
    """Walks along lines from `start`, always on with the nearest, so that numbers follow the road."""
    left = [LineString(p.coords) for p in parts]
    out = []
    here = start
    while left:
        i = min(range(len(left)), key=lambda k: min(here.distance(Point(left[k].coords[0])), here.distance(Point(left[k].coords[-1])) + 0.01))
        p = left.pop(i)
        if here.distance(Point(p.coords[-1])) < here.distance(Point(p.coords[0])):
            p = p.reverse()
        out.append(p)
        here = Point(p.coords[-1])
    return out


def slots(parts, space, w, d, turn, blocked, own, sides=(1, -1)):
    """[(place, way, width, depth, order)] along the lines, on both sides, where nothing is in the way."""
    cand = []
    order = 0
    for part in parts:
        n = max(1, int(round(part.length / space)))
        step = part.length / n
        for q in range(n):
            s = (q + 0.5) * step
            a, b = part.interpolate(max(s - 1.5, 0)), part.interpolate(min(s + 1.5, part.length))
            f = np.array([b.x - a.x, b.y - a.y])
            f /= max(np.hypot(*f), 1e-6)
            m = part.interpolate(s)
            for side in sides:
                out = np.array([-f[1], f[0]]) * side
                way = math.degrees(math.atan2(out[1], out[0])) - turn * side
                v = unit(way)
                p = np.array([m.x, m.y]) + v * ROAD_EDGE / max(v @ out, 0.5)
                cand.append((p, way, order))
                order += 1
    if not cand:
        return []
    boxes = np.array([plot(p, way, w - 0.4, d) for p, way, _ in cand], dtype=object)
    clear = np.array([plot(p + unit(way) * 1.6, way, w - 0.4, d - 1.6) for p, way, _ in cand], dtype=object)
    bad = np.zeros(len(cand), bool)
    if blocked is not None:
        bad |= shapely.intersects(blocked, clear)
    bad |= shapely.intersects(own, clear)
    out, tree = [], []
    for i in np.nonzero(~bad)[0]:
        if tree and shapely.intersects(np.array(tree[-60:] if len(tree) < 60 else tree, dtype=object), boxes[i]).any():
            continue
        tree.append(boxes[i])
        out.append((cand[i][0], cand[i][1], w, d, cand[i][2]))
    return out


def lay_out(parts, spare, want, kind, blocked, start):
    """As many sites as wanted along `parts`, and along `spare` too if they don't fit there."""
    least, usual, deep, turn = SIZE[kind]
    best = []
    for tier in range(3):
        lines = parts if tier == 0 else parts + spare
        if not lines:
            continue
        lines = in_order(lines, start)
        own = shapely.union_all([p.buffer(ROAD_EDGE - 0.4) for p in lines])
        d = deep if tier < 2 else deep * 0.66
        lo, hi = (least * 1.12 if tier == 0 and spare else least) if tier < 2 else least * 0.68, WIDEST[kind]
        found = []
        for _ in range(11):
            mid = (lo + hi) / 2
            got = slots(lines, mid, min(mid, 14.0 if kind != "horse" else 20.0), d, turn if mid > least * 1.25 else 0.0, blocked, own)
            if len(got) >= want:
                found, lo = got, mid
            else:
                hi = mid
                if len(got) > len(best):
                    best = got
        if found:
            best = found
            break
    if len(best) > want:
        keep = np.linspace(0, len(best) - 1, want).round().astype(int)
        best = [best[i] for i in keep]
    return best


def scatter(at: Point, want, kind, blocked, area, lines, seed):
    """Sites without a road: around a place, each looking at it."""
    rng = np.random.default_rng(seed)
    _, w, d, _ = SIZE[kind]
    out, boxes = [], []
    for ring in range(1, 60):
        r = ring * 7.0 + (6.0 if want > 1 else -6.0)
        n = max(4, int(r * 2 * math.pi / 14.0))
        a0 = rng.random() * 360
        for q in range(n):
            if len(out) >= want:
                return out
            way = a0 + 360 * q / n
            p = np.array([at.x, at.y]) + unit(way) * r
            b = plot(p, way, min(w, 14.0), d)
            if (blocked is not None and blocked.intersects(b)) or any(x.distance(b) < (10.0 if kind != "group" else 4.0) for x in boxes) or any(l.distance(b) < 4 for l in lines):
                continue
            if area is not None and not area.buffer(20).contains(b):
                continue
            boxes.append(b)
            out.append((p, way, min(w, 14.0) if kind != "group" else w, d, len(out)))
    return out


# ---------------------------------------------------------------- the campgrounds

class Maker:
    def __init__(self, a):
        self.work = Path(a.work)
        self.pictures = Path(a.pictures) if a.pictures else None
        self.only = a.only
        self.dnr = {k: dnr(k, self.work) for k in LAYERS}
        self.entries = [f["properties"] for f in self.dnr["search"] if "campground" in (f["properties"]["LocationTypeTags"] or "") and "State park," not in f["properties"]["LocationTypeTags"]]
        for e in self.entries:
            e["Title"] = re.sub(r"\s+", " ", e["Title"].replace("’", "'").strip())
            e["p"] = Point(lookup(PLACES, e["Title"]) or TO_M.transform(e["Longitude"], e["Latitude"]))
        fac = [(f["properties"]["longitude"], f["properties"]["lattitude"]) for f in self.dnr["facilities"] if f["properties"]["facilitytype"] in ("Restroom", "Housing/Residential", "Shelter", "Visitor/Recreational") and f["properties"]["lattitude"]]
        centers = np.array(sorted({(round(x, 2), round(y, 2)) for x, y in [(e["Longitude"], e["Latitude"]) for e in self.entries] + fac}))
        log(len(self.entries), "entries,", len(centers), "places")
        t = close_by("segment", self.work, centers)
        g = meters(shapely.from_wkb(t["geometry"].to_pylist()))
        name = [(n or {}).get("primary") for n in t["names"].to_pylist()]
        self.roads = Near(g, list(zip(t["class"].to_pylist(), t["subclass"].to_pylist() if "subclass" in t.column_names else [None] * len(g), name)))
        t = close_by("building", self.work, centers)
        self.houses = Near(meters(shapely.from_wkb(t["geometry"].to_pylist())), t["class"].to_pylist())
        t = close_by("water", self.work, centers)
        g = meters(shapely.from_wkb(t["geometry"].to_pylist()))
        self.water = Near([w if w.area > 0 else w.buffer(3.0) for w in g if w.geom_type != "Point"])
        self.osm(a.osm)
        self.units = Near([meters(shapely.geometry.shape(f["geometry"])).buffer(0) for f in self.dnr["unitpoly"]], [f["properties"]["Facility"] for f in self.dnr["unitpoly"]])

    def osm(self, file):
        self.pitches, self.areas, self.points, self.back = [], [], defaultdict(list), []
        for line in open(file):
            o = json.loads(line)
            t = o["tags"]
            tour, am, lei = t.get("tourism"), t.get("amenity"), t.get("leisure")
            if "highway" in t and not am and not tour:
                continue
            if "building" in t and am not in ("toilets", "shower"):
                continue
            xy = np.stack(TO_M.transform(*np.array(o["xy"]).T), 1)
            g = Polygon(xy).buffer(0) if len(xy) > 3 and "w" in o else Point(*xy.mean(0))
            if tour == "camp_pitch":
                self.pitches.append((g, t.get("ref") or ""))
            elif tour in ("camp_site", "caravan_site"):
                if g.geom_type == "Point" and (t.get("backcountry") == "yes" or re.match(r"(back|camp)?\w*( site| camp)? ?#?\d+$", t.get("name", "-"), re.I)):
                    self.back.append((g, t))
                self.areas.append((g, t))
            else:
                what = {"toilets": "toilets", "shower": "toilets", "drinking_water": "tap", "water_point": "tap", "sanitary_dump_station": "dump", "waste_disposal": "bin"}.get(am) \
                    or {"playground": "play", "firepit": "ring", "picnic_table": "table"}.get(lei) or {"water_tap": "tap", "water_well": "pump"}.get(t.get("man_made"))
                if am == "drinking_water" and (t.get("man_made") == "water_well" or "pump" in t):
                    what = "pump"
                if what:
                    self.points[what].append(g.centroid if what != "toilets" else g)
        self.pitch_near = Near([p[0] for p in self.pitches])
        self.area_near = Near([a[0] for a in self.areas])
        self.point_near = {k: Near(v) for k, v in self.points.items()}

    # ---- one campground

    def kind(self, e):
        t, o = e["Title"], e["OvernightTags"] or ""
        if ("Group" in t or "Youth" in t) and "State Forest Campground and" not in t:
            return "group"
        if "Equestrian" in t or "Trail Camp" in t or t.startswith("Equestrian"):
            return "horse"
        if re.search(r"Walk-in|Hike-in|Backcountry|Paddle-In|Canoe Camp(ground)?$|tent camping", t) and "Campground and Canoe Camp" not in t:
            return "walk"
        if "Hammock" in t:
            return "walk"
        if "Semi-Modern" in t and "Modern and" not in t and "Modern/" not in t:
            return "semi"
        if "Modern campground" in o:
            return "modern"
        if "Semi-modern" in o:
            return "semi"
        return "rustic"

    def wanted(self, e, kind):
        t = e["Title"]
        n = lookup(NUMBERS, t)
        if n:
            return numbers(n)
        if kind == "group":
            return list(range(1, (lookup(GROUPS, t) or 1) + 1))
        for f in self.dnr["sfcg"]:
            p = f["properties"]
            same = re.sub(r"\W|’", "", p["UnitName"].lower()) == re.sub(r"\W|’", "", t.lower())
            if same or Point(TO_M.transform(p["Longitude"], p["Latitude"])).distance(e["p"]) < 40 and ("Trail Camp" in t) == ("Trail Camp" in p["UnitName"]):
                if p["TotalNumofSites"]:
                    return list(range(1, p["TotalNumofSites"] + 1))
        return list(range(1, 9 if kind != "horse" else 7))

    def prepare(self):
        """Areas, and which mapped pitches belong to which campground."""
        self.camps = []
        for e in self.entries:
            if LODGING.search(e["Title"]) and "Campground" not in e["Title"]:
                continue
            k = self.kind(e)
            self.camps.append({"e": e, "n": e["Title"], "k": k, "p": e["p"], "want": self.wanted(e, k), "area": None, "got": []})
        for c in self.camps:
            near = [int(i) for i in self.area_near.find(c["p"].buffer(70)) if self.area_near.shapes[i].area > 900]
            near = [i for i in near if self.area_near.shapes[i].area < 260000 or c["k"] != "group"]
            if not near:
                near = [int(i) for i in self.area_near.find(c["p"].buffer(260)) if self.area_near.shapes[i].area > 900 and self.alike(self.areas[i][1].get("name", ""), c)]
            if near:
                i = min(near, key=lambda i: (self.area_near.shapes[i].distance(c["p"]), self.area_near.shapes[i].area))
                name = self.areas[i][1].get("name")
                same = [i]
                if name:
                    same = [j for j in range(len(self.areas)) if self.areas[j][1].get("name") == name and self.areas[j][0].area > 900 and self.areas[j][0].distance(c["p"]) < 900]
                c["area"] = shapely.union_all([self.areas[j][0] for j in same])
        for c in self.camps:
            c["alone"] = c["area"] is not None and not any(o is not c and c["area"].buffer(5).contains(o["p"]) for o in self.camps)
        # Pitches go to the nearest campground whose area, or neighbourhood, they lie in.
        far = 700.0
        taken = 0
        for g, ref in self.pitches:
            p = g.centroid
            best, at = None, far
            for c in self.camps:
                if c["p"].distance(p) > 1500:
                    continue
                d = c["p"].distance(p) * 0.5
                if c["area"] is not None and c["alone"]:
                    d = c["area"].distance(p) * 1.5
                d += {"group": 250, "horse": 150}.get(c["k"], 0)
                if d < at:
                    best, at = c, d
            if best is not None and not self.private(p, best):
                best["got"].append((g, ref))
                taken += 1
        log("mapped pitches used:", taken, "of", len(self.pitches))

    @staticmethod
    def alike(name, c):
        a = set(re.findall(r"[a-z]+", name.lower())) - {"campground", "state", "park", "forest", "modern", "rustic", "camp", "lake", "area"}
        return bool(a & set(re.findall(r"[a-z]+", c["n"].lower())))

    def private(self, p, c):
        """Is this pitch on somebody else's campground?"""
        for i in self.area_near.find(p):
            g, t = self.areas[i]
            if c["area"] is not None and g.intersects(c["area"]):
                return False
            if g.area > 900 and not self.alike(t.get("name", ""), c) and t.get("name"):
                return True
        return False

    def lines(self, c):
        """(loops, other roads of the campground, all roads near it)"""
        p, area = c["p"], c["area"]
        # Campgrounds are marked in OpenStreetMap too, their parts sometimes one by one.
        spots = [p]
        unit = next((self.units.shapes[i] for i in self.units.find(p.buffer(60))), None) if "State Forest" not in c["n"] else None
        if area is None:
            for g, t in self.areas:
                if g.area == 0 and g.distance(p) < 900 and self.alike(t.get("name", ""), c) and (unit is None or unit.contains(g)) \
                        and min(self.camps, key=lambda o: o["p"].distance(g) + (500 if o["k"] in ("group", "horse", "walk") and o["k"] != c["k"] else 0)) is c:
                    spots.append(g)
        c["spots"] = spots
        reach = area.buffer(6) if area is not None and (c["alone"] or area.area < 200000) else shapely.union_all([q.buffer(260 if len(c["want"]) < 60 else 430) for q in spots])
        if unit is not None:
            reach = reach.intersection(unit.buffer(15))
        if area is not None and not c["alone"]:
            reach = reach.intersection(area.buffer(6))
        small, big = [], []
        for i in self.roads.find(reach.buffer(300)):
            g, (cls, sub, name) = self.roads.shapes[i], self.roads.tags[i]
            if g.geom_type != "LineString":
                continue
            if cls in SMALL_ROADS and sub not in ("parking_aisle", "crosswalk", "sidewalk"):
                small.append((g, cls, name))
            elif cls in ("motorway", "trunk", "primary", "secondary", "tertiary"):
                big.append((g, cls, name))
        every = [g for g, _, _ in small + big]
        inside = []
        for g, cls, name in small:
            if area is None and cls in ("residential", "unclassified") and name:
                continue
            x = g.intersection(reach)
            inside += [y for y in getattr(x, "geoms", [x]) if y.geom_type == "LineString" and y.length > 4]
        # Not where another campground's mapped sites are.
        theirs = [g.centroid.buffer(9.0) for o in self.camps if o is not c and o["p"].distance(p) < 2500 for g, _ in o["got"] if g.distance(p) < 1200]
        if theirs and len(c["got"]) < 0.45 * len(c["want"]):
            theirs = shapely.union_all(theirs)
            inside = [y for g in inside for x in [g.difference(theirs.buffer(8.0))] for y in getattr(x, "geoms", [x]) if y.geom_type == "LineString" and y.length > 25]
            c["theirs"] = theirs
        if not inside:
            return [], [], every
        parts = loops(inside)
        ring = [g for g, l in parts if l]
        other = [g for g, l in parts if not l]
        if area is None and ring:
            # Only loops around the DNR's point, not the next campground's: those within reach of each other.
            keep, grown = [], shapely.union_all([q.buffer(130) for q in spots])
            left = list(ring)
            while True:
                add = [g for g in left if g.distance(grown) < 25]
                if not add:
                    break
                keep += add
                left = [g for g in left if not any(g is x for x in add)]
                grown = shapely.union_all([grown] + add)
            ring = keep or ring
        if area is None:
            room = shapely.union_all([q.buffer(200 if len(c["want"]) < 60 or len(ring) > 3 else 560) for q in spots] + [g.buffer(50) for g in ring])
            other = [y for g in other for x in [g.intersection(room)] for y in getattr(x, "geoms", [x]) if y.geom_type == "LineString" and y.length > 6]
        others = [o for o in self.camps if o is not c and o["k"] not in ("group", "walk") and o["p"].distance(p) < 1200]
        if others and not c["alone"]:
            mine = lambda g: min(o["p"].distance(g.centroid) for o in others) > p.distance(g.centroid)
            ring, other = [g for g in ring if mine(g)] or ring, [g for g in other if mine(g)]
        return ring, other, every

    def wet(self, reach):
        """The water there, without the rest of Lake Superior."""
        x0, y0, x1, y1 = reach.bounds
        cut = [shapely.clip_by_rect(g, x0 - 9, y0 - 9, x1 + 9, y1 + 9) for g in self.water.at(reach)]
        return [g if g.is_valid else g.buffer(0) for g in cut if g.area > 0]

    def blocked(self, c, reach):
        shapes = [g.buffer(2.2) for g in self.houses.at(reach) if g.area > 0]
        shapes += [g.buffer(3.0).simplify(0.5) for g in self.wet(reach)]
        for k in ("play",):
            if k in self.point_near:
                shapes += [g.buffer(9.0) for g in self.point_near[k].at(reach)]
        if "theirs" in c:
            shapes.append(c["theirs"])
        if not shapes:
            return None
        b = shapely.union_all(shapely.intersection(np.array(shapes, dtype=object), reach))
        shapely.prepare(b)
        return b

    def make(self, c):
        ring, other, every = self.lines(c)
        reach = c["p"].buffer(900)
        if c["area"] is not None:
            reach = reach.union(c["area"].buffer(80))
        blocked = self.blocked(c, reach)
        k = c["k"]
        want = c["want"]
        big = shapely.union_all(every) if every else None
        start = self.entrance(c, ring + other, every)
        c["start"] = start
        rows = []
        # The horse camps' fire rings are measured.
        if k == "horse" and not c["got"]:
            rings = self.assets("Fire Ring", c)
            if len(rings) >= max(3, 0.4 * len(want)):
                c["got"] = [(g, "") for g in rings]
        real = 0
        if len(c["got"]) >= min(12, 0.45 * len(want)):
            rows = self.mapped(c, every, blocked)
            real = len(rows)
            lack = len(want) - real
            if lack > 0.12 * len(want) and lookup(NUMBERS, c["n"]) or lack > 0.3 * len(want):
                # Only some of its loops are mapped.
                done = shapely.union_all([plot(r[:2], *r[2:5]) for r in rows]).buffer(1.0)
                near = done.buffer(9.0)
                main, rest = [[y for g in part for x in [g.difference(near)] for y in getattr(x, "geoms", [x]) if y.length > 12] for part in (ring, other)]
                if main or rest:
                    got = lay_out(main, rest, lack, k, self.with_roads(done if blocked is None else blocked.union(done), big, main + rest), start)
                    rows += [[*p, way, w, d, 0, k] for p, way, w, d, _ in got]
            nums = [r[5] for r in rows]
            free = [n for n in want if n not in set(nums)]
            for r in rows:
                if r[5] == 0:
                    r[5] = free.pop(0) if free else max(nums + [r[5] for r in rows]) + 1
        else:
            if k in ("walk", "group") and not (c["area"] is not None and ring and k == "walk"):
                back = [g for g, t in self.back if g.distance(c["p"]) < 9000 and any(self.units.shapes[i].contains(g) for i in self.units.find(c["p"]))] if "Backcountry" in c["n"] or "Paddle-In" in c["n"] else []
                if back:
                    rows = [[g.x - 4, g.y, 0.0, 10.0, 9.0, 0, k] for g in back]
                    real = len(rows)
                    want = want + list(range(max(want) + 1, max(want) + 200))
                else:
                    got = scatter(c["p"], len(want), k, blocked, c["area"], every, len(c["n"]))
                    rows = [[*p, way, w, d, 0, k] for p, way, w, d, _ in got]
            else:
                main = [g for g in ring if g.length > 6]
                rest = [g for g in other if g.length > 6]
                got = lay_out(main, rest, len(want), k, self.with_roads(blocked, big, main + rest), start) if main or rest else []
                if len(got) < 0.5 * len(want) and len(want) < 40:
                    seen = [plot(*g[:4]) for g in got]
                    more = scatter(c["p"], len(want) - len(got), k, shapely.union_all(([blocked] if blocked is not None else []) + seen), None, every, len(c["n"]))
                    got += more
                rows = [[*p, way, w, d, 0, k] for p, way, w, d, _ in got]
            for r, n in zip(rows, want):
                r[5] = n
        c["rows"], c["real"] = rows, real
        c["blocked"], c["every"], c["ring"], c["other"] = blocked, every, ring, other
        c["things"] = self.things(c)

    @staticmethod
    def with_roads(blocked, big, own):
        """Roads that aren't the campground's own are in the way too."""
        if big is None:
            return blocked
        rest = big.difference(shapely.union_all(own).buffer(1.0)).buffer(4.5)
        out = rest if blocked is None else rest.union(blocked)
        shapely.prepare(out)
        return out

    def entrance(self, c, own, every):
        """Where one drives in: the end of its roads that is nearest to a road outside."""
        if not own:
            return c["p"]
        mine = shapely.union_all(own)
        rest = [g for g in every if g.difference(mine.buffer(1)).length > 5]
        if not rest:
            return Point(own[0].coords[0])
        outside = shapely.union_all(rest).difference(mine.buffer(1))
        ends = [Point(q) for g in own for q in (g.coords[0], g.coords[-1])]
        touch = [q for q in ends if q.distance(outside) < 2.5]
        if touch:
            big = [g for g in every if g.distance(c["p"]) < 1500 and g.length > 200]
            return min(touch, key=lambda q: min((g.distance(q) for g in big if g.difference(mine.buffer(1)).length > 100), default=0) - 0.05 * q.distance(c["p"]))
        return min(ends, key=lambda q: q.distance(outside))

    def assets(self, kind, c, reach=350):
        out = []
        for layer in ("amenity", "basefeatures", "waterutil"):
            for f in self.dnr[layer]:
                p = f["properties"]
                what = p.get("ASSETDETAILTYPE") or p.get("TypeDetail") or ""
                if kind in what and p.get("ESRIGNSS_LATITUDE") and abs(p["ESRIGNSS_LATITUDE"] - c["e"]["Latitude"]) < 0.012:
                    g = Point(TO_M.transform(p["ESRIGNSS_LONGITUDE"], p["ESRIGNSS_LATITUDE"]))
                    near = min((o for o in self.camps if o["k"] == c["k"] or kind not in ("Fire Ring", "Picket Post")), key=lambda o: o["p"].distance(g))
                    if g.distance(c["p"]) < reach and near is c and not any(g.distance(o) < 1.5 for o in out):
                        out.append(g)
        return out

    def mapped(self, c, every, blocked):
        """Rows of the sites somebody mapped: they begin at the road they belong to."""
        k = c["k"]
        _, usual, deep, _ = SIZE[k]
        small = [g for g in every if g.distance(c["p"]) < 2000]
        net = shapely.union_all(small) if small else None
        mids = np.array([g.centroid.coords[0] for g, _ in c["got"]])
        rows = []
        for n, (g, ref) in enumerate(c["got"]):
            m = Point(mids[n])
            away = np.sort(np.hypot(*(mids - mids[n]).T))
            room = away[1] if len(away) > 1 else 30.0
            w = float(np.clip(room * 0.95, 6.5, 14.0 if k != "horse" else 18.0))
            num = int(re.sub(r"\D", "", ref) or 0) if len(ref) < 6 else 0
            way, p, d = None, None, deep
            if net is not None:
                q = shapely.shortest_line(net, m)
                a = np.array(q.coords[0])
                v = mids[n] - a
                far = float(np.hypot(*v))
                if far > 0.6 and far < 45:
                    way = math.degrees(math.atan2(v[1], v[0]))
                    p = a + v / far * min(ROAD_EDGE, far * 0.5)
                    # The mark is somewhere in the site: often in its middle, sometimes at its post.
                    d = float(np.clip(far - ROAD_EDGE + 6.5, 9.0, deep + 3.0))
                    if far - ROAD_EDGE > deep:
                        p = mids[n] - v / far * 6.0
                        d = 12.0
            if g.geom_type == "Polygon" and g.area > 12:
                box = np.array(shapely.oriented_envelope(g).exterior.coords)[:4]
                e0, e1 = box[1] - box[0], box[2] - box[1]
                f = e0 if way is None and np.hypot(*e0) > np.hypot(*e1) or way is not None and abs(e0 @ unit(way)) / np.hypot(*e0) > abs(e1 @ unit(way)) / np.hypot(*e1) else e1
                f = f / np.hypot(*f)
                if way is not None and f @ unit(way) < 0:
                    f = -f
                way = math.degrees(math.atan2(f[1], f[0]))
                size = [abs(e @ f) for e in (e0, e1)], [abs(e @ np.array([-f[1], f[0]])) for e in (e0, e1)]
                d, w = float(np.clip(max(size[0]), 8.0, 24.0)), float(np.clip(max(size[1]), 5.0, 18.0))
                p = mids[n] - f * d / 2
            if way is None:
                way = float(n * 77 % 360)
                p = mids[n] - unit(way) * 5.0
                d = 11.0
            rows.append([*p, way, w, d, num, k])
        # Not two on one spot, and none in the water or in a house.
        out, boxes = [], []
        for r in rows:
            b = plot(r[:2], r[2], r[3] * 0.7, r[4] * 0.8)
            if any(b.intersection(x).area > 0.35 * b.area for x in boxes[-400:]):
                b = plot(r[:2], r[2], r[3] * 0.45, r[4] * 0.6)
                if any(b.intersection(x).area > 0.35 * b.area for x in boxes[-400:]):
                    continue
                r[3] = max(r[3] * 0.6, 5.0)
            if blocked is not None and blocked.intersection(b).area > 0.4 * b.area:
                continue
            boxes.append(b)
            out.append(r)
        return out

    # ---- what else there is

    def things(self, c):
        k, want = c["k"], len(c["rows"])
        tags = c["e"]["AmenitiesTags"] or ""
        out = []
        boxes = [plot(r[:2], *r[2:5]) for r in c["rows"]]
        mine = shapely.union_all(boxes).buffer(60) if boxes else c["p"].buffer(60)
        if c["area"] is not None and c["alone"]:
            mine = mine.union(c["area"])
        used = list(boxes)
        roads = [g for g in c["every"] if g.distance(mine) < 30]
        net = shapely.union_all(roads) if roads else None

        def face(p):
            """Towards the road."""
            if net is None:
                return 0.0
            q = shapely.shortest_line(p, net)
            v = np.array(q.coords[-1]) - np.array(q.coords[0])
            return math.degrees(math.atan2(v[1], v[0]))

        def put(what, p, r, way=None):
            if any(o["n"] != c["n"] and o["p"].distance(p) < c["p"].distance(p) * 0.4 for o in self.camps) and what not in ("sign", "board"):
                return False
            out.append([what, p.x, p.y, face(p) if way is None else way])
            used.append(p.buffer(r))
            return True

        def have(what, near=40.0, p=None):
            return any(t[0] == what and (p is None or math.hypot(t[1] - p.x, t[2] - p.y) < near) for t in out)

        for what, src in (("dump", "dump"), ("play", "play"), ("pump", "pump"), ("tap", "tap"), ("bin", "bin")):
            if src in self.point_near:
                for g in self.point_near[src].at(mine):
                    if not have(what, 6.0, g):
                        put(what, g, 2.0)
        for what, name in (("pump", "Hand Pump"), ("tap", "Spigot"), ("vault", "Vault Toilet"), ("manure", "Manure Pit"), ("picket", "Picket Post"), ("hitch", "Hitching Post")):
            for g in self.assets(name, c, 500):
                if g.distance(mine) < 25 and not have(what, 8.0 if what not in ("picket", "hitch") else 1.0, g) and not (what == "tap" and have("pump", 8.0, g)):
                    out.append([what, g.x, g.y, face(g)])
        houses = [self.houses.shapes[i] for i in self.houses.find(mine)]
        vault = k in ("rustic", "horse", "group", "walk") or k == "semi" or "Vault toilet" in tags
        if "toilets" in self.point_near:
            for g in self.point_near["toilets"].at(mine):
                if vault and g.area < 45 and not have("vault", 12.0, g.centroid) and not any(b["b"].distance(g) < 15 for b in self.baths):
                    # A house on the map there: the game puts the toilet in its place.
                    h = [x for x in houses if x.distance(g) < 3 and x.area < 60]
                    put("vault", h[0].centroid if h else g.centroid, 3.0)

        # Where there is still room beside the loop roads, spread over the campground.
        free = []
        lines = [g for g in c["ring"] + c["other"] if g.length > 6]
        if lines:
            block = self.with_roads(c["blocked"], shapely.union_all(c["every"]) if c["every"] else None, lines)
            own = shapely.union_all([p.buffer(ROAD_EDGE - 0.4) for p in lines])
            for p, way, _, _, order in slots(in_order(lines, c["start"]), 7.0, 5.0, 7.0, 0.0, block, own):
                q = plot(p, way, 5.0, 7.0)
                if not any(q.intersects(b) for b in used):
                    free.append((Point(*(np.asarray(p) + unit(way) * 3.6)), way + 180.0))
        elif c["rows"]:
            for p, way, _, _, _ in scatter(c["p"], 8, "walk", shapely.union_all(used + ([c["blocked"]] if c["blocked"] is not None else [])), None, c["every"], 3):
                free.append((Point(*(np.asarray(p) + unit(way) * 3.0)), way + 180.0))

        def spread(what, n, r, far=0.0):
            """n more of a thing, each where most sites are without one."""
            mids = np.array([[r_[0], r_[1]] for r_ in c["rows"]])
            for _ in range(n):
                there = np.array([[t[1], t[2]] for t in out if t[0] == what]).reshape(-1, 2)
                miss = np.min(np.hypot(mids[:, None, 0] - there[None, :, 0], mids[:, None, 1] - there[None, :, 1]), 1) if len(there) else np.full(len(mids), 1e3)
                best, score = None, 1e18
                for i, (p, way) in enumerate(free):
                    d = np.hypot(mids[:, 0] - p.x, mids[:, 1] - p.y)
                    s = float(np.minimum(d, miss).sum()) + (1e6 if d.min() < far else 0.0)
                    if s < score:
                        best, score = i, s
                if best is None:
                    return
                p, way = free.pop(best)
                out.append([what, p.x, p.y, way])
                free[:] = [f for f in free if f[0].distance(p) > 2 * r]

        if c["rows"]:
            nv = sum(1 for t in out if t[0] == "vault")
            if vault and k != "modern":
                if not (k == "walk" and "Backcountry" in c["n"]):
                    spread("vault", max(0, max(1, round(want / 22)) - nv), 4.0, 8.0)
            if k in ("rustic", "horse", "group", "semi") and not have("pump") and not have("tap"):
                spread("pump", max(1, round(want / 30)), 2.0, 4.0)
            if k == "modern" and sum(1 for t in out if t[0] == "tap") < want / 45:
                spread("tap", max(0, round(want / 35) - sum(1 for t in out if t[0] == "tap")), 2.0)
            if k == "modern" and not have("bin"):
                spread("bin", max(1, round(want / 110)), 3.0)
            if "Playground" in tags and not have("play"):
                spread("play", 1, 7.0)
            if ("Sanitation station" in tags or k == "modern") and not have("dump") and free and "Rustic" not in c["n"]:
                # Beside the way out.
                i = min(range(len(free)), key=lambda i: free[i][0].distance(c["start"]))
                p, way = free.pop(i)
                out.append(["dump", p.x, p.y, way])
        # Signs at the entrance: the name for those who come, and the rules and fees behind it.
        s = c["start"]
        if net is not None and k != "walk":
            inner = np.array(shapely.union_all(boxes).centroid.coords[0]) if boxes else np.array([c["p"].x, c["p"].y])
            seg = min(roads, key=lambda g: g.distance(s))
            at = seg.project(s)
            a, b = seg.interpolate(max(at - 4, 0)), seg.interpolate(min(at + 4, seg.length))
            f = np.array([b.x - a.x, b.y - a.y])
            f /= max(np.hypot(*f), 1e-6)
            if f @ (inner - np.array([s.x, s.y])) < 0:
                f = -f
            right = np.array([f[1], -f[0]])
            back = math.degrees(math.atan2(-f[1], -f[0]))
            for what, ahead, side in (("sign", 1.0, 5.2), ("board", 13.0, 5.4)):
                if what == "board" and k in ("group",):
                    continue
                for flip in (1, -1):
                    p = Point(*(np.array([s.x, s.y]) + f * ahead + right * side * flip))
                    if net.distance(p) > 3.4 and not any(b.buffer(0.6).contains(p) for b in boxes) and not any(h.distance(p) < 1.5 for h in houses):
                        way = back if what == "sign" else math.degrees(math.atan2(-right[1] * flip, -right[0] * flip))
                        out.append([what, p.x, p.y, way])
                        break
        return out

    # ---- houses

    USES = {"Toilet/Shower": "bath", "Beach House/Bath House": "bath", "Rustic Cabin": "cabin", "Cottage": "cabin", "Mini Cabin": "mini", "Camper Cabin": "camper", "Yurt": "yurt",
            "Lodge": "lodge", "Contact Station": "office", "Registration Station": "office", "Pavilion": "pavilion", "Concession/Store": "store"}

    def buildings(self):
        """What the DNR says its houses are. Which house of the map it is, the game finds out."""
        out, self.baths = [], []
        for f in self.dnr["facilities"]:
            p = f["properties"]
            k = self.USES.get(p["facilityuse"])
            if not k or not p["lattitude"]:
                continue
            g = Point(TO_M.transform(p["longitude"], p["lattitude"]))
            name = re.sub(r"\s+", " ", (p["buildingname"] or "").strip())
            if any(o[0] == k and math.hypot(o[1] - g.x, o[2] - g.y) < 4 for o in out):
                continue
            i = int(self.houses.tree.nearest(g))
            h = self.houses.shapes[i]
            on = h.distance(g) < 9 and 6 < h.area < 2500
            at = h.representative_point() if on else g
            near = [r for r in self.roads.at(at.buffer(120)) if r.geom_type == "LineString"]
            way = 0.0
            if near:
                q = shapely.shortest_line(at, min(near, key=at.distance))
                v = np.array(q.coords[-1]) - np.array(q.coords[0])
                way = math.degrees(math.atan2(v[1], v[0]))
            out.append([k, at.x, at.y, way, name, int(on), p["facilitylocation"]])
            if k == "bath":
                self.baths.append({"b": h if on else g.buffer(7)})
        return out

    # ---- all

    def run(self):
        self.camps = []
        houses = self.buildings()
        self.prepare()
        global MAKER
        MAKER = self
        with multiprocessing.get_context("fork").Pool() as pool:
            made = pool.map(_make, range(len(self.camps)), chunksize=4)
        for c, m in zip(self.camps, made):
            c.update(m)
            if not c["rows"] and self.only:
                continue
            log(f"{c['n'][:58]:58s} {c['k']:7s} wants {len(c['want']):3d} has {len(c['rows']):3d} mapped {c['real']:3d} loops {sum(g.length for g in c['ring']):5.0f} m area {'yes' if c['area'] is not None else 'no '} "
                + " ".join(f"{k}:{sum(1 for t in c['things'] if t[0] == k)}" for k in sorted({t[0] for t in c["things"]})))
        self.apart()
        camps = []
        for c in self.camps:
            if not c["rows"]:
                continue
            say = re.sub(r"\s+", " ", c["e"]["AmenitiesTags"] or "")
            camps.append({"n": c["n"], "k": c["k"], "at": [round(c["p"].x), round(c["p"].y)], "say": say, "real": c["real"],
                          "text": " ".join(re.findall(r"paved|gravel|asphalt|concrete|sand", re.sub("<[^>]+>", " ", c["e"]["Description2"] or "").lower())),
                          "sites": [[round(r[0], 1), round(r[1], 1), round(r[2]) % 360, round(r[3], 1), round(r[4], 1), r[5]] for r in c["rows"]],
                          "things": [[t[0], round(t[1], 1), round(t[2], 1), round(t[3]) % 360] for t in c["things"]]})
        log(len(camps), "campgrounds,", sum(len(c["sites"]) for c in camps), "sites,", sum(c["real"] for c in camps), "of them mapped;", len(houses), "buildings")
        if self.pictures:
            self.draw()
        return {"camps": camps, "buildings": [[h[0], round(h[1], 1), round(h[2], 1), round(h[3]) % 360, h[4], h[5], h[6]] for h in houses]}

    def apart(self):
        """No site stands on another campground's, and what two share is there once."""
        there = defaultdict(list)
        for c in self.camps:
            for t in list(c["things"]):
                near = 0.8 if t[0] in ("picket", "hitch") else 8.0
                if any(o is not c and math.hypot(t[1] - x, t[2] - y) < near for o, x, y in there[t[0]]):
                    c["things"].remove(t)
                else:
                    there[t[0]].append((c, t[1], t[2]))
        boxes, of = [], []
        for c in self.camps:
            for i, r in enumerate(c["rows"]):
                boxes.append(plot(r[:2], r[2], r[3] - 0.8, r[4] - 0.8))
                of.append((c, i))
        a, b = shapely.STRtree(boxes).query(np.array(boxes, dtype=object), predicate="intersects")
        drop = set()
        for i, j in zip(a, b):
            (c, m), (o, n) = of[i], of[j]
            if c is not o and i not in drop and j not in drop and boxes[i].intersection(boxes[j]).area > 4.0:
                drop.add(int(i) if m >= c["real"] and (n < o["real"] or len(c["rows"]) >= len(o["rows"])) else int(j))
        for i in sorted(drop, reverse=True):
            c, m = of[i]
            c["rows"].pop(m)
            c["real"] -= m < c["real"]
        log("sites dropped where campgrounds overlap:", len(drop))

    def draw(self):
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        self.pictures.mkdir(parents=True, exist_ok=True)
        shown = [c for c in self.camps if c["rows"]]
        for page in range(0, len(shown), 12):
            fig, axs = plt.subplots(3, 4, figsize=(24, 18))
            for ax in axs.flat:
                ax.axis("off")
            for ax, c in zip(axs.flat, shown[page:page + 12]):
                xy = np.array([r[:2] for r in c["rows"]])
                m = (xy.min(0) + xy.max(0)) / 2
                r = max((xy.max(0) - xy.min(0)).max() / 2 + 40, 90)
                box = shapely.box(*(m - r), *(m + r))
                if c["area"] is not None:
                    for g in getattr(c["area"], "geoms", [c["area"]]):
                        ax.fill(*g.exterior.xy, color="#e4f2d8", zorder=0)
                for g in self.wet(box):
                    for x in getattr(g, "geoms", [g]):
                        ax.fill(*x.exterior.xy, color="#a8d0f0", zorder=1)
                for g in c["every"]:
                    ax.plot(*g.xy, color="#999999", lw=2, zorder=2)
                for g in c["ring"]:
                    ax.plot(*g.xy, color="#cc7700", lw=2, zorder=3)
                for g in self.houses.at(box):
                    for x in getattr(g, "geoms", [g]):
                        ax.fill(*x.exterior.xy, color="#444444", zorder=4)
                for n, r_ in enumerate(c["rows"]):
                    ax.fill(*plot(r_[:2], *r_[2:5]).exterior.xy, facecolor="#7cc36a" if n < c["real"] else "#f0c060", edgecolor="k", lw=0.4, zorder=5)
                    if len(c["rows"]) < 60:
                        ax.text(*(np.array(r_[:2]) + unit(r_[2]) * r_[4] / 2), str(r_[5]), fontsize=6, ha="center", va="center", zorder=7)
                for t in c["things"]:
                    ax.plot(t[1], t[2], "o", ms=4, color={"vault": "brown", "pump": "blue", "tap": "cyan", "sign": "red", "board": "magenta", "dump": "black", "play": "orange", "picket": "#aa9977"}.get(t[0], "gray"), zorder=8)
                ax.plot(c["p"].x, c["p"].y, "r+", ms=10, zorder=9)
                ax.set_xlim(m[0] - r, m[0] + r)
                ax.set_ylim(m[1] - r, m[1] + r)
                ax.set_aspect("equal")
                ax.set_title(f"{c['n'][:46]} {c['k']} {len(c['rows'])}/{len(c['want'])}", fontsize=10)
            fig.tight_layout()
            fig.savefig(self.pictures / f"page{page // 12:02d}.jpg", dpi=60)
            plt.close(fig)


def _make(i: int) -> dict:
    c = MAKER.camps[i]
    if MAKER.only and not re.search(MAKER.only, c["n"]):
        return {"rows": [], "things": [], "real": 0, "ring": []}
    MAKER.make(c)
    return {k: c[k] for k in ("rows", "things", "real", "ring", "other", "every", "start")}


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--work", required=True)
    a.add_argument("--osm", required=True)
    a.add_argument("--out")
    a.add_argument("--pictures")
    a.add_argument("--only", help="campgrounds whose name has this")
    a = a.parse_args()
    out = Maker(a).run()
    if a.out:
        Path(a.out).write_text(json.dumps(out, separators=(",", ":"), ensure_ascii=False))
        log(Path(a.out).stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
