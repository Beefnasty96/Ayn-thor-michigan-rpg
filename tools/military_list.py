"""Which military places there are in Michigan, what they are called and which buildings they have.

  BASES  whole bases: every building on their ground is a place of its own
  POSTS  armories, reserve centers and Coast Guard stations: a main building with what stands beside it

Checked by hand against OpenStreetMap / Overture (land use "military", names of buildings and places) on 2026-12-28. The names are the
real ones. Left out: museums and historic forts, recruiting offices, yards of the Corps of Engineers, and armories that are something
else today or nowhere to be found (South Haven, Holland, Owosso,
Litchfield, Ann Arbor, Saginaw, the Brodhead Naval Armory; the "Armada Armory" sells guns). Civil airports that once were bases belong
to nobody here.

Branches ("a"): a Army and Army National Guard, f Air National Guard, c Coast Guard, n Navy and Marines."""
from __future__ import annotations

import re
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import shapely

import hospitals as hp
import hotel_list as hl
import mcfatface as mf
from build_tiles import TO_LL, TO_M

# name, branch, latitude and longitude of the middle of its ground on the map, letters before the numbers on its buildings.
BASES = [
    ("Selfridge Air National Guard Base", "f", 42.61158, -82.83197, ""),
    ("Alpena Combat Readiness Training Center", "f", 45.08290, -83.57053, ""),
    ("Battle Creek Air National Guard Base", "f", 42.31428, -85.25643, ""),
    ("Fort Custer Training Center", "a", 42.29930, -85.31755, ""),
    ("Camp Grayling", "a", 44.61174, -84.86308, ""),
    ("Camp Grayling", "a", 44.77865, -84.56148, "N"),
    ("Grayling Army Airfield", "a", 44.68102, -84.72792, "A"),
    ("Camp Grayling MATES", "a", 44.68704, -84.66305, "M"),
    ("Detroit Arsenal", "a", 42.49687, -83.04100, ""),
    ("Michigan National Guard Joint Force Headquarters", "a", 42.76816, -84.57132, ""),
    ("Coast Guard Air Station Traverse City", "c", 44.74685, -85.57978, ""),
]
# Another branch inside of a base: name, branch, middle of its ground.
WITHIN = [("Coast Guard Air Station Detroit", "c", 42.62695, -82.84494)]

GUARD, RESERVE, STATION = "armory", "reserve", "station"
# name, branch, what it is, latitude, longitude of the main building.
POSTS = [
    ("Taylor Armory", "a", GUARD, 42.21436, -83.28961), ("Livonia Armory", "a", GUARD, 42.38139, -83.38668), ("Detroit Light Guard Armory", "a", GUARD, 42.44647, -83.06041),
    ("Detroit Armory", "a", GUARD, 42.35432, -83.10122), ("Pontiac Armory", "a", GUARD, 42.64232, -83.30857), ("Washtenaw Armory", "a", GUARD, 42.21112, -83.61254),
    ("Jackson Armory", "a", GUARD, 42.31786, -84.38699), ("Albion Armory", "a", GUARD, 42.25633, -84.73792), ("Dowagiac Armory", "a", GUARD, 41.99119, -86.11825),
    ("Howell Armory", "a", GUARD, 42.60281, -83.93808), ("Corunna Armory", "a", GUARD, 42.98117, -84.13016), ("Grand Valley Armory", "a", GUARD, 42.88357, -85.69308),
    ("Belmont Armory", "a", GUARD, 43.10196, -85.62588), ("Greenville Armory", "a", GUARD, 43.17804, -85.27134), ("Alma Armory", "a", GUARD, 43.36683, -84.66322),
    ("Montague Armory", "a", GUARD, 43.40456, -86.36712), ("Big Rapids Armory", "a", GUARD, 43.69813, -85.46274), ("Midland Armory", "a", GUARD, 43.65705, -84.25338),
    ("Bay City Armory", "a", GUARD, 43.62269, -83.95063), ("Port Huron Armory", "a", GUARD, 42.95235, -82.45412),
    ("Cadillac Armory", "a", GUARD, 44.25250, -85.41216), ("Manistee Armory", "a", GUARD, 44.24587, -86.33671),
    ("Traverse City Armory", "a", GUARD, 44.70708, -85.54516), ("Cheboygan Armory", "a", GUARD, 45.63601, -84.48576), ("Kingsford Armory", "a", GUARD, 45.80532, -88.06954),
    ("Iron River Armory", "a", GUARD, 46.09828, -88.63802), ("Sault Ste. Marie Armory", "a", GUARD, 46.48884, -84.31394), ("Ishpeming Armory", "a", GUARD, 46.50586, -87.65444),
    ("Marquette Armory", "a", GUARD, 46.56351, -87.41123), ("Calumet Armory", "a", GUARD, 47.25325, -88.46726), ("Charlotte Armory", "a", GUARD, 42.54588, -84.83662),
    ("Grand Ledge Armory", "a", GUARD, 42.77156, -84.73194), ("Grand Ledge Army Aviation Support Facility", "a", "hangar", 42.77219, -84.73389),
    ("Grand Ledge Field Maintenance Shop", "a", "motor", 42.77087, -84.73888),
    ("Inkster Army Reserve Center", "a", RESERVE, 42.28811, -83.29092), ("Poxon Army Reserve Center", "a", RESERVE, 42.48925, -83.30712), ("Fraser Army Reserve Center", "a", RESERVE, 42.53304, -82.94078),
    ("Schorling Army Reserve Center", "a", RESERVE, 42.25657, -83.73685), ("Kalamazoo Army Reserve Center", "a", RESERVE, 42.24019, -85.55871), ("Battle Creek Army Reserve Center", "a", RESERVE, 42.32670, -85.29109),
    ("Navy Reserve Center Battle Creek", "n", RESERVE, 42.32295, -85.26466), ("Lansing Army Reserve Center", "a", RESERVE, 42.74256, -84.52518), ("Walker Army Reserve Center", "a", RESERVE, 43.01529, -85.76533),
    ("Navy and Marine Corps Reserve Center Grand Rapids", "n", RESERVE, 42.99754, -85.67108), ("Muskegon Army Reserve Center", "a", RESERVE, 43.21595, -86.27849), ("Bay City Army Reserve Center", "a", RESERVE, 43.61942, -83.89961),
    ("Navy and Marine Corps Reserve Center Saginaw", "n", RESERVE, 43.39182, -83.96099), ("Traverse City Army Reserve Center", "a", RESERVE, 44.75133, -85.58389), ("Jackson Army Reserve Center", "a", RESERVE, 42.26150, -84.43106),
    ("Coast Guard Station St. Joseph", "c", STATION, 42.11374, -86.48548), ("Coast Guard Station Holland", "c", STATION, 42.77452, -86.20146), ("Coast Guard Station Grand Haven", "c", STATION, 43.06026, -86.23875),
    ("Coast Guard Field Office Grand Haven", "c", "hq", 43.05952, -86.24025), ("Coast Guard Station Muskegon", "c", STATION, 43.22692, -86.33844), ("Coast Guard Air Facility Muskegon", "c", "hangar", 43.16302, -86.24102),
    ("Coast Guard Station Ludington", "c", STATION, 43.95290, -86.45972), ("Coast Guard Station Manistee", "c", STATION, 44.25029, -86.34142), ("Coast Guard Station Frankfort", "c", STATION, 44.63003, -86.24425),
    ("Coast Guard Station Charlevoix", "c", STATION, 45.31631, -85.24568), ("Coast Guard Station St. Ignace", "c", STATION, 45.85501, -84.70359), ("Coast Guard Moorings Cheboygan", "c", STATION, 45.65233, -84.46648),
    ("Coast Guard Sector Sault Sainte Marie", "c", STATION, 46.50011, -84.33901), ("Coast Guard Aids to Navigation Team Sault", "c", STATION, 46.48469, -84.41181), ("Coast Guard Station Marquette", "c", STATION, 46.54500, -87.37941),
    ("Coast Guard Station Portage", "c", STATION, 47.11715, -88.51322), ("Coast Guard Station Alpena", "c", STATION, 45.06167, -83.43124), ("Coast Guard Station Tawas", "c", STATION, 44.26210, -83.44201),
    ("Coast Guard Station Harbor Beach", "c", STATION, 43.85631, -82.65162), ("Coast Guard Station Port Huron", "c", STATION, 43.00545, -82.42236), ("Coast Guard Moorings Port Huron", "c", STATION, 42.98633, -82.42480),
    ("Coast Guard Station St. Clair Shores", "c", STATION, 42.47304, -82.87910), ("Coast Guard Station Belle Isle", "c", STATION, 42.34014, -82.96040), ("Coast Guard Sector Detroit", "c", STATION, 42.34085, -83.00811),
    ("Coast Guard Station Saginaw River", "c", STATION, 43.62721, -83.83737),
]

SMALLEST = 60.0
# Buildings that stay what the map has: homes of families, roofs, what other lists build.
NO_BASE = {"house", "detached", "semidetached_house", "residential", "terrace", "apartments", "static_caravan", "roof", "carport", "fire_station", "hospital", "parking", "greenhouse", "stadium", "shed"}
NOT_NAMED = re.compile(r"\bfire station\b|lighthouse|museum|light ?keeper|light station|\bmarina\b|golf", re.I)
COLUMNS = ["id", "geometry", "names", "class", "subtype", "height", "num_floors"]


def m(lat, lon):
    return shapely.Point(TO_M.transform(lon, lat))


def grounds(cache: Path):
    """[(name or "", polygon), ...]: all military ground on the map."""
    def read():
        return mf.dataset("base", "land_use").to_table(columns=["id", "geometry", "names", "class", "subtype"], filter=mf.in_bbox() & (pc.field("subtype") == "military"))
    t = mf.cached(cache, "ground", read, "base")
    return [(hp.name_of(r), g) for r, g in zip(t.drop(["geometry"]).to_pylist(), hp.shapes(t))]


def layers(cache: Path, land):
    """Buildings, roads and what else is built on and around all of them."""
    xy = [m(p[3], p[4]).coords[0] for p in POSTS]
    for b in BASES:
        g = own_ground(land, m(b[2], b[3]))
        x0, y0, x1, y1 = g.bounds
        at = np.stack(np.meshgrid(np.arange(x0, x1 + 500, 500), np.arange(y0, y1 + 500, 500)), -1).reshape(-1, 2)
        xy += [tuple(q) for q in at[shapely.distance(shapely.points(at), g) < 500]]
    lonlat = np.c_[TO_LL.transform(*np.array(xy).T)]
    mf.NEAR_LAT = 0.005
    b = mf.cached(cache, "buildings", lambda: mf.near("buildings", "building", COLUMNS, lonlat), "base")
    r = mf.cached(cache, "roads", lambda: mf.near("transportation", "segment", ["geometry", "names", "subtype", "class", "subclass", "width_rules", "access_restrictions"], lonlat), "base")
    i = mf.cached(cache, "infra", lambda: mf.near("base", "infrastructure", ["geometry", "names", "class", "subtype"], lonlat), "base")
    return b, r, i


def own_ground(land, pt):
    """The military ground whose middle is at a point."""
    return min((g for _, g in land), key=lambda g: g.centroid.distance(pt))


def places(cache: Path, root: Path, land, b):
    """[{"name", "base": its number in BASES or -1, "post": what it is or "", "a": branch, "b": numbers of the buildings, main one first, "ground": polygon or None}, ...]"""
    g = hp.shapes(b)
    rows = b.drop(["geometry"]).to_pylist()
    cls = [r["class"] or "" for r in rows]
    names = [hp.name_of(r) for r in rows]
    area = shapely.area(g)
    tree = shapely.STRtree(g)
    # What is something else in the game already.
    others = {int(k) for k in tree.query(hl.taken(root), "within")[1]}
    for folder in ("fire", "hotels"):
        import json
        pts = [(s["x"] + x["at"][0], s["y0"] + x["at"][1]) for p in sorted((root / folder).glob("*.json")) for s in json.loads(p.read_text())["sites"] for x in s["bld"]]
        others |= {int(k) for k in tree.query(shapely.points(np.array(pts)), "within")[1]}
    out, used = [], set()

    def fits(k, least=SMALLEST):
        return k not in used and k not in others and area[k] >= least and cls[k] not in NO_BASE and not NOT_NAMED.search(names[k])

    def alone(list_):                       # (some buildings are on the map twice)
        kept = []
        for k in sorted(list_, key=lambda k: -area[k]):
            if not any(g[k].intersects(g[o]) and g[k].intersection(g[o]).area > 0.4 * area[k] for o in kept):
                kept.append(k)
        return kept

    for name, a, what, lat, lon in POSTS:
        pt = m(lat, lon)
        near = [int(k) for k in tree.query(pt, "dwithin", 90)]
        near = [k for k in near if fits(k, 110)] or [k for k in near if k not in used and k not in others and area[k] > 90]
        if not near:
            mf.log("no building:", name)
            continue
        main = min(near, key=lambda k: g[k].distance(pt) - min(area[k], 3000) / 60)
        lot = next((q for _, q in sorted(land, key=lambda q: q[1].area) if q.distance(pt) < 30 and q.area < 4e5), None)
        mine = [main]
        if what in (GUARD, RESERVE, STATION):
            for k in tree.query(lot if lot is not None else g[main].buffer(25), "intersects"):
                k = int(k)
                if k != main and fits(k) and (lot is None or lot.contains(g[k].representative_point())) and (lot is not None or re.search(r"guard|reserve|armory", names[k], re.I)):
                    mine.append(k)
        mine = [main] + [k for k in alone(mine) if k != main]
        used |= set(mine)
        out.append({"name": name, "base": -1, "post": what, "a": a, "b": mine, "ground": lot})
    for n, (name, a, lat, lon, _) in enumerate(BASES):
        lot = own_ground(land, m(lat, lon))
        inner = [(q[0], q[1], own_ground(land, m(q[2], q[3]))) for q in WITHIN]
        list_ = alone([int(k) for k in tree.query(lot, "intersects") if fits(int(k)) and lot.contains(g[int(k)].representative_point())])
        for k in list_:
            of = next((q for q in inner if q[2].contains(g[k].representative_point())), (name, a))
            used.add(k)
            out.append({"name": of[0], "base": n, "post": "", "a": of[1], "b": [k], "ground": lot})
    return out, g, rows
