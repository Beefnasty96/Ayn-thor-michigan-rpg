"""Which fire stations there are in Michigan, what they are called and which buildings they stand in.

stations() puts together, for tools/fire_stations.py:
  * the fire stations of The National Map (U.S. Geological Survey, public domain), each placed by hand on its building;
  * the buildings that are a fire station in OpenStreetMap, or are named like one;
  * Overture's places that are listed as a fire station (Meta, Microsoft, Foursquare and others).
All keep their real names, only tidied up. Stations that share a building with the police stand in the game already
(justice.py): shared() tells which, so that they get bays for their engines too.

Left out: companies that sell fire protection, unions, museums, restaurants, training towers, offices without engines, and stations that closed."""
from __future__ import annotations

import json
import re
import urllib.parse
import urllib.request
from collections import Counter
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import shapely

import hotel_list as hl
import mcfatface as mf
from build_tiles import TO_M, to_meters

USGS = "https://services2.arcgis.com/FiaPA4ga0iQKduv3/arcgis/rest/services/Structures_Medical_Emergency_Response_v1/FeatureServer/2/query"

IS = re.compile(r"\bfire\b.*(dep|dpt|station|sta\b|stn|hall|house|rescue|auth|district|dist\b|ems|emer|company|\bco\b|barn|service|div|#|no\b|operations|garage)|\bfd\b|\bvfd\b|fire ?(house|hall|station|dept)|(dep|department) of fire|"
                r"\bfire$|\bfire (and|&|/)|emergency services|(engine|ladder|squad)( house| number| co\w*\.?)? \d|^station (no|#|\d)|\bpublic safety\b|emergency authority|township rescue|fire,? ?(ems|rescue|ambulance)", re.I)
NOT = re.compile(r"protection(?! dist)|\bllc\b|\binc\b|\bltd\b|\bcorp|union\b|local \d|\bassoc|auxiliary|museum|\bsubs\b|cannabis|training|academy|tower\b|restaurant|\bbar\b|grill|pizza|pub\b|brew|lounge|chapel|church|"
                 r"credit union|benevolent|fighters?\b|fire ?(wood|works|place|side|pit|arm|fly|bowl|creek|stone|lake|alarm|extinguish|sprinkler|prevention|marshal|investig|equipment|apparatus|truck|safety|academy|science)|haunted|"
                 r"\bold\b|former|historic|abandon|closed|vacant|demolish|brigade|administration|\bclub\b|chaplain|memorial|monument|pavilion|\bmedic \d|collective|ministr|sauce|\bbbq\b|smoke ?house|loft|apartment|provision|"
                 r"camp ?fire|under fire|on fire|water|damage|restor|clean|insur|equip|supply|hydrant|smart|dog\b|yoga|fitness|boxing|gallery|studio|pottery|glass|bistro|caf|coffee|dispatch|\bdnr\b|forest fire|field office|"
                 r"storage|shed\b|learning|child|daycare|school|college(?! (ave|st))|foundation|festival|airsoft|hockey|soccer|baseball|parking|helipad|radio|burn building|props|cadet|explorers", re.I)
WORDS = {"fire", "department", "dept", "dep", "station", "sta", "stn", "township", "twp", "charter", "city", "of", "the", "village", "volunteer", "and", "rescue", "ems", "emergency", "medical", "services", "service", "hall", "house",
         "no", "number", "headquarters", "main", "authority", "community", "area", "public", "safety", "division", "district", "county", "michigan", "mi", "company", "co", "firehouse", "building", "a", "at", "operations", "hq", "engine", "ladder", "squad"}
# Known by hand to be something else, or gone: latitude, longitude.
NOT_THESE = [(42.29607, -85.58424)]
# Corrected names: part of the name we get, the name on the building.
CALLED = {"Manistee Count Blacker": "Manistee County Blacker Airport Fire Department", "^Drummond Township Fire and Rescue Fire": "Drummond Township Fire and Rescue", "^Acw-Unionville": "ACW-Unionville Fire Department"}
# Those without a name on the map: latitude, longitude, name.
NAMED = [(42.88598, -85.52413, "Gerald R. Ford International Airport Fire Department"), (46.34006, -87.38911, "Sawyer International Airport Fire Department")]


def usgs(cache: Path):
    """The National Map's list: [{"NAME", "ADDRESS", "CITY", "x", "y"}, ...]."""
    path = cache / "usgs_fire.json"
    if not path.exists():
        out = []
        while True:
            q = {"where": "STATE='MI'", "outFields": "*", "outSR": 4326, "f": "json", "resultOffset": len(out), "resultRecordCount": 1000, "orderByFields": "OBJECTID"}
            with urllib.request.urlopen(USGS + "?" + urllib.parse.urlencode(q), timeout=60) as r:
                got = json.load(r)["features"]
            out += got
            if len(got) < 1000:
                break
        path.write_text(json.dumps(out))
    return [dict(f["attributes"], x=f["geometry"]["x"], y=f["geometry"]["y"]) for f in json.loads(path.read_text())]


def tidy(n):
    """A name as it stands on the building."""
    n = re.sub(r"\s+", " ", n.replace("’", "'")).strip(" -,.")
    if n.upper() == n and len(n) > 6 or n.lower() == n:
        n = " ".join(w if w in ("VFD", "EMS", "FD", "DPS") else w.capitalize() for w in n.split())
    n = re.sub(r"\bFIre\b", "Fire", n)
    n = re.sub(r"\bTwp\b\.?", "Township", n)
    n = re.sub(r"\bDep(t|artmen)\b\.?|\bDpt\b\.?", "Department", n)
    n = re.sub(r"\bCharter Township of (\w+(?: \w+)?)(?= Fire)|\bTownship of (\w+(?: \w+)?)(?= Fire)", lambda m: f"{m[1] or m[2]} Township", n)
    n = re.sub(r"^City of (?=\w+( \w+)? (Fire|Public))|\bCharter (?=Township)|, (MI|Michigan)\b\.?|\s*\([^)]*\)$", "", n)
    n = re.sub(r"\b(Station|Sta|Stn|Department)\b\.?[ :,-]*(?:#|No\.?|Number) ?(\d+)", lambda m: ("Station" if m[1].startswith("S") else "Department Station") + " " + m[2], n)
    n = re.sub(r"\bFire (#|No\.?) ?(\d+)", r"Fire Station \2", n)
    n = re.sub(r"\s+(-+|:|,)\s*(Station)\b", r" \2", n)
    n = re.sub(r"\bVillage Of\b", "Village of", n)
    n = re.sub(r"\band Emergency Medical Services\b", "and EMS", n)
    n = re.sub(r"\b(Station \d+) (Headquarters|Main Station)$", r"\1", n)
    n = re.sub(r"(\w) - (?=\w)", r"\1-", re.sub(r" / .*$", "", n))
    return n.strip(" -,.")


def number(n):
    """The number of the station in a name, or 0."""
    m = re.search(r"\b(?:station|sta|stn|precinct|engine|ladder|squad|house|no|number|department|dept)\b\.?[ -]*(?:number |no\.? ?|# ?)?(\d{1,3})\b(?!-\d{3})|# ?(\d{1,3})\b", n, re.I)
    return int(m[1] or m[2]) if m else 0


def key(n):
    return {w for w in re.sub(r"[^a-z ]", " ", n.lower()).split() if w not in WORDS and len(w) > 1}


def alike(a, b):
    p, q = key(a), key(b)
    return bool(p & q) and len(p & q) >= 0.5 * min(len(p), len(q))


def says(n):
    return bool(IS.search(n)) and not NOT.search(n)


def listings(cache: Path, inside):
    def read():
        n, t = pc.field("names", "primary"), pc.field("taxonomy", "primary")
        words = r"(?i)\bfire\b|firehouse|\bvfd\b|public safety|\bengine (house|co)"
        return mf.dataset("places", "place").to_table(columns=["id", "geometry", "names", "basic_category", "taxonomy", "confidence", "brand", "addresses", "operating_status", "sources"],
                                                      filter=mf.in_bbox() & (pc.match_substring_regex(n, words) | pc.match_substring_regex(t, "fire") | pc.match_substring_regex(pc.field("basic_category"), "fire")))
    out = []
    for p in mf.cached(cache, "places", read, "fire").to_pylist():
        name = ((p["names"] or {}).get("primary") or "").strip()
        tax = (p["taxonomy"] or {}).get("primary") or ""
        if tax not in ("fire_station", "fire_protection_service", "", "government_office", "community_and_government") or not says(name) or "public safety" in name.lower() and "fire" not in name.lower() and tax != "fire_station":
            continue
        g = shapely.from_wkb(p["geometry"])
        xy = TO_M.transform(g.x, g.y)
        if shapely.contains_xy(inside, *xy) and p["operating_status"] != "permanently_closed":
            a = (p["addresses"] or [{}])[0]
            out.append({"name": tidy(name), "xy": np.array(xy), "conf": float(p["confidence"] or 0) - (0 if tax == "fire_station" else 0.2), "street": a.get("freeform") or "", "town": a.get("locality") or ""})
    return sorted(out, key=lambda c: -c["conf"])


def on_map(cache: Path, inside):
    def read():
        return mf.dataset("buildings", "building").to_table(columns=["id", "geometry", "names", "class", "subtype", "height", "num_floors"],
                                                            filter=mf.in_bbox() & ((pc.field("class") == "fire_station") | pc.match_substring_regex(pc.field("names", "primary"), r"(?i)\bfire\b|firehouse|\bvfd\b")))
    out = []
    for b in mf.cached(cache, "named", read, "fire").to_pylist():
        name = ((b["names"] or {}).get("primary") or "").strip()
        ours = b["class"] == "fire_station"
        if NOT.search(name) or not ours and (not says(name) or b["class"] not in (None, "civic", "government", "public", "service", "garage", "office", "commercial", "industrial")):
            continue
        g = to_meters(shapely.from_wkb(b["geometry"]))
        c = g.representative_point()
        if shapely.contains_xy(inside, c.x, c.y):
            out.append({"id": b["id"], "g": g, "name": tidy(name)})
    return out


NO_STATION = {"roof", "carport", "church", "chapel", "school", "hospital", "barn", "farm_auxiliary", "static_caravan", "cathedral", "house", "detached", "residential", "apartments", "terrace", "semidetached_house", "hotel", "motel",
              "greenhouse", "supermarket", "library", "stadium", "university", "college", "museum", "kindergarten"}


def stations(cache: Path, root: Path, b, inside=None, log=True):
    """[{"name", "xy", "street", "town", "b": [[id, name, class, polygon, height, floors], ...]}, ...], and the points of those in buildings
    that the game has already. b: buildings near them all."""
    inside = inside if inside is not None else hl.boundary(cache)
    ids = b["id"].to_pylist()
    at_id = {k: i for i, k in enumerate(ids)}
    g = shapely.make_valid(shapely.transform(shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False)), lambda c: np.c_[TO_M.transform(c[:, 0], c[:, 1])]))
    area = shapely.area(g)
    cls = [c or "" for c in b["class"].to_pylist()]
    names = [((n or {}).get("primary") or "").strip() for n in b["names"].to_pylist()]
    tall, levels = b["height"].to_pylist(), b["num_floors"].to_pylist()
    tree = shapely.STRtree(g)
    taken = hl.taken(root)
    others = {int(i) for i in tree.query(taken, "within")[1]}
    no = {int(i) for y, x in NOT_THESE for i in tree.query(shapely.Point(TO_M.transform(x, y)), "dwithin", 4.0)}
    mapped = {at_id[m["id"]]: m for m in on_map(cache, inside) if m["id"] in at_id}
    why, shared, lost = Counter(), [], []

    sites = {}                                       # building -> site
    for i, m in mapped.items():
        if i in others:
            shared.append((m["name"], g[i].representative_point().coords[0]))
        elif i not in no and area[i] > 75:
            sites[i] = {"map": m["name"], "us": None, "list": [], "b": [i]}
    # Parts of one station that touch, or stand beside each other under one name.
    for i in sorted(sites, key=lambda i: -area[i]):
        for j in tree.query(g[i], "dwithin", 45.0):
            j = int(j)
            if j != i and j in sites and i in sites and area[j] <= area[i] and (g[i].distance(g[j]) < 1.0 or not sites[j]["map"] or sites[j]["map"] == sites[i]["map"]):
                sites[i]["b"] += sites.pop(j)["b"]
    of = {k: i for i, s in sites.items() for k in s["b"]}

    def building(pt, far, strict):
        """The building a point means."""
        best, least = -1, 1e9
        for i in tree.query(pt, "dwithin", far):
            i = int(i)
            if i in no:
                continue
            d = g[i].distance(pt)
            if i in of:
                v = d - 60
            elif i in others:
                v = d + 12 if d > 0 else 0
            elif cls[i] in NO_STATION and not (cls[i] in ("roof", "house", "residential", "detached") and d == 0 and area[i] > 220) or area[i] < 75 or names[i] and not says(names[i]) and not re.search(r"hall|township|village|city|municipal|safety|govern|community|civic", names[i], re.I):
                continue
            elif strict and d > 8 or area[i] > 4000:
                continue
            else:
                v = d - min(area[i], 700) / 25
            if v < least:
                best, least = i, v
        return best

    def put(c, i, which):
        if i in others:
            shared.append((c["name"], tuple(c["xy"])))
            return
        r = of.get(i)
        if r is None:
            r = of[i] = i
            sites[i] = {"map": "", "us": None, "list": [], "b": [i]}
        if which == "us" and sites[r]["us"] is None:
            sites[r]["us"] = c
        else:
            sites[r]["list"].append(c)

    for u in usgs(cache):
        name = tidy(u["NAME"] or "")
        xy = TO_M.transform(u["x"], u["y"])
        if not shapely.contains_xy(inside, *xy) or re.search(r"iosco county emerg|training|administration", name, re.I):
            continue
        c = {"name": name, "xy": np.array(xy), "street": u["ADDRESS"] or "", "town": u["CITY"] or "", "conf": 2.0}
        i = building(shapely.Point(xy), 70.0, False)
        if i < 0:
            lost.append(c)
            continue
        put(c, i, "us")
    for c in listings(cache, inside):
        pt = shapely.Point(c["xy"])
        # One of those we have, by its name and number.
        n = number(c["name"])
        near = [(g[i].distance(pt), i) for i, s in sites.items() if abs(g[i].centroid.x - pt.x) < 4000 and abs(g[i].centroid.y - pt.y) < 4000]
        same = [(d, i) for d, i in near if d < 130 or d < 4000 and any(alike(c["name"], x) and (not n or not number(x) or n == number(x)) for x in [sites[i]["map"]] + [o["name"] for o in [sites[i]["us"]] if o])]
        if same:
            sites[min(same)[1]]["list"].append(c)
            continue
        if len(taken) and shapely.distance(taken, pt).min() < 60:
            shared.append((c["name"], tuple(c["xy"])))
            continue
        i = building(pt, 25.0, True)
        if i < 0 or c["conf"] < (0.6 if says(names[i]) else 0.72) or area[i] < 110 or area[i] > 4500:
            why["listed only, nothing sure there"] += 1
            continue
        why["listed only, taken"] += 1
        put(c, i, "list")

    out = []
    for r, s in sites.items():
        us, li = s["us"], s["list"]
        said = [n for n in [us["name"] if us else "", s["map"]] + [c["name"] for c in li] if n]
        if not said and area[r] < 130:
            why["no name, small"] += 1
            continue
        # The federal name is the full one; the map's knows new numbers.
        name = said[0] if said else ""
        if us and s["map"] and number(s["map"]) and not number(name) and alike(name, s["map"]):
            name = s["map"]
        if name and not key(name) and len(said) > 1:
            name = next((x for x in said if key(x)), name)
        for a, c in CALLED.items():
            name = c if re.search(a, name) else name
        name = next((n for y, x, n in NAMED if g[r].distance(shapely.Point(TO_M.transform(x, y))) < 60), name)
        whole = shapely.union_all([g[i] for i in s["b"]])
        src = us or (li[0] if li else {})
        out.append({"name": name, "xy": tuple(whole.representative_point().coords[0]), "street": src.get("street", ""), "town": src.get("town", ""), "from": ("U" if us else "") + ("M" if any(i in mapped for i in s["b"]) else "") + ("L" if li else ""),
                    "b": [[ids[i], names[i], cls[i], g[i], tall[i], levels[i]] for i in sorted(s["b"], key=lambda i: -area[i])]})
    # One station under two names, or with two buildings.
    plain = lambda n: re.sub(r"[^a-z0-9]", "", re.sub(r"department|dept|fire|station|volunteer|rescue|hall|area", "", n.lower()))  # noqa: E731
    out.sort(key=lambda s: ("M" in s["from"]) + ("L" in s["from"]) + ("U" in s["from"]), reverse=True)
    kept = []
    for s in out:
        same = [o for o in kept if (d := np.hypot(*np.subtract(o["xy"], s["xy"]))) < 130 and (alike(o["name"], s["name"]) or not s["name"])
                or d < 3000 and s["name"] and plain(o["name"]) == plain(s["name"]) and len(s["from"]) < 3]
        if same and np.hypot(*np.subtract(same[0]["xy"], s["xy"])) < 130:
            same[0]["b"] = sorted(same[0]["b"] + s["b"], key=lambda x: -x[3].area)
            why["second building"] += 1
        elif same:
            why["moved or listed twice"] += 1
        else:
            kept.append(s)
    out = kept
    # On the federal list, but the map has no building: tools/fire_stations.py puts one up.
    for c in lost:
        if min(np.hypot(*np.subtract(o["xy"], c["xy"])) for o in out) > (3000 if any(plain(o["name"]) == plain(c["name"]) for o in out) else 250):
            out.append({"name": c["name"], "xy": tuple(c["xy"]), "street": c["street"], "town": c["town"], "from": "U", "b": []})
            why["no building on the map"] += 1
    if log:
        mf.log(len(out), "fire stations,", dict(Counter(s["from"] for s in out)), dict(why), len(shared), "in buildings of the game")
    return out, shared
