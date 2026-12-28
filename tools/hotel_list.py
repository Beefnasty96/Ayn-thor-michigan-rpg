"""Which hotels, motels and inns there are in Michigan, and what they are called in the game.

hotels() puts together, for tools/hotels.py:
  * Overture's places that are listed as a hotel, motel, inn or resort (businesses, from Meta, Microsoft, Foursquare and others);
  * the buildings that are a hotel in OpenStreetMap, with or without a name.
A place that had several names is one hotel, with the name that is listed best. Chains get the name of our chain
(hotel_brands.py); all others keep their own. FACTS has what is known of the famous ones.

Left out: cabins, cottages and homes for rent, camps, retirement homes, lodges of clubs, offices of hotel companies, and hotels that closed."""
from __future__ import annotations

import json
import re
from collections import Counter
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import shapely

import mcfatface as mf
import sources
from build_tiles import TO_M, to_meters
from hotel_brands import BRANDS, OWN_NAME, brand_of
from hotel_facts import FACTS, NOT_THESE

LODGING = {"hotel", "motel", "inn", "resort", "lodge", "lodging", "hostel", "bed_and_breakfast", "casino"}
# A name that says it is one.
SAYS = re.compile(r"\bhotels?\b|motel\b|\binns?\b|\bmotor (lodge|court|inn)|\bsuites\b|\btravel(ers|odge)|\bhostel\b|\blodge\b|\bresort\b", re.I)
SAYS_WELL = re.compile(r"\bhotel\b|motel\b|\binn\b|\bmotor (lodge|court|inn)|\btravelers lodge", re.I)
# Resorts and lodges are mostly cabins at a lake; these have a hotel.
BIG = re.compile(r"grand traverse resort|boyne mountain|boyne highlands|^the highlands|crystal mountain|shanty creek|treetops|garland (lodge|resort)|inn at bay harbor|mission point|bavarian inn|"
                 r"zehnder|great wolf|soaring eagle|little river casino|odawa|fire ?keepers|four winds|island resort|kewadin|northern waters|ojibwa casino|turtle creek|bay mills|gun lake casino|"
                 r"double jj|grand hotel|mgm grand|motor ?city casino|greektown|sugar loaf|the homestead|evergreen resort|terry peak|indianhead|big powderhorn|marywood|kettunen|mccamly|"
                 r"shorelin|water ?street inn|drummond island resort|lakewood shores|tamarack lodge|otsego (club|resort)|schuss|bear river|the henry\b|townsend|daxton|book cadillac|shinola|atheneum|siren|foundation hotel", re.I)
NOT = re.compile(r"\bmoose\b|\belks?\b(?! (inn|motel|lodge motel))|\beagles?\b.*(aerie|club)|mason(ic|s)|\bvfw\b|legion|f\.? ?& ?a\.? ?m|cox.s bazar|odd ?fellow|knights of|\biota\b|\bfop\b|fraternal|sorority|\blocal \d|police|"
                 r"\bllc\b|\binc\b\.?|\bcorp|\bltd\b|\bl\.?p\.?$|hospitality|management|associates|properties|investment|holdings|\bgroup\b|supply|furniture|"
                 r"apartment|senior|manor\b|village (of|green|apart)|condo|\brentals?\b|\bcabins?\b|cottages?\b|chalets?|\bcamp|\brv\b|trailer|mobile home|airbnb|vrbo|vacation|getaway|\bhome\b|\bhouse on\b|"
                 r"\bhall\b|\bbar\b|grill|restaurant|\bpub\b|tavern|bistro|saloon|brew|pizza|caf[eé]|coffee|diner|lounge|kitchen|steak|sushi|bakery|\bfood|catering|banquet|salon\b|\bspa\b|barber|nails|"
                 r"\bpets?\b|\bdogs?\b|\bk-?9\b|kennel|\bcats?\b|kitty|canine|paws?\b|animal|\bhorse|equine|stable|golf (course|club)$|ski area|township|church|chapel|ministr|school|college|universit|dorm|"
                 r"fitness|\bgym\b|\bpool\b|parking|valet|shuttle|gift|store|market|pharmacy|clinic|hospital|recovery|rehab|treatment|sober|shelter|rescue|\bvet|museum|historic site|site of|"
                 r"wedding|event (center|venue)|conference cent(er|re)$|meeting|theat|bowling|arcade|sportsbook|marina$|charter|snowmobile|\bboats?\b|storage|auto|repair|pro shop|swim|water ?park$|"
                 r"trail(s|head)?$|\btrout lodge|hunt(ing)? (club|lodge)|youth|\bscout|\bymca|girl scout|realty|real estate|law\b|bank\b|insurance|fort worth|st\. louis|hocking|holtvluwer|on tilton|"
                 r"innovat|inner|winn|\bfirst inn|adult foster|assisted|nursing|living|retirement|\bcourt ?house|comedy|tent|yurt|treehouse|glamp|hideaway|fun ?plex", re.I)
SHUT = re.compile(r"\b(closed|former(ly)?|demolished|abandoned|vacant|old)\b", re.I)
AGENT = re.compile(r"(?i)hotel (reservation|booking)|booking\.com|travel agen|convention (and|&) visitors")
# No hotels, or listed far from where they are (offices, travel agents and jokes): name, and the town it is listed in if only there.
GONE = [("grand hotel,? mackina[cw] island", "southfield"), ("grand hotel mackina[cw] island", "grand blanc"), ("grand hotel,? mackina[cw]", "sterling heights"), ("estelar", ""), ("buenos aires", ""), ("panama", ""), ("gatsby athens", ""),
        ("royal olympic", ""), ("^acc health", ""), ("^hertz", ""), ("love hotels", ""), ("yo hotel", ""), ("taxidermy", ""), ("american hotel & lodging", ""), ("learning center", ""), ("city express by marriott", ""), ("las vegas", ""),
        ("happy hooker", ""), ("roach motel", ""), ("bates motel", ""), ("homely hostel", ""), ("holliday inn", ""), ("^stay at$", ""), ("inn our gardens", ""), ("pawz", ""), ("^the resort$", ""), ("clothing optional", ""), ("lodge 55", ""),
        ("^a victory suites", "nowhere"), ("chateau marmont", ""), ("the finnley hotel", "nowhere"), ("community center", ""), ("pavilion", ""), ("brikcrete", "nowhere")]


# What a hotel has besides its rooms says nothing against it.
MORE = re.compile(r"\([^)]*\)|,? *(&|and|\+) (the )?(day )?(spa|casino|marina|golf|water ?park|campground|rv park|cabins|cottages|condo\w*|restaurant|bar|grill|lounge|banquet|tavern|pub|event|conference|convention|meeting)\b.*$|"
                  r"\b(conference|convention|event|meeting) cent(er|re)$|,? llc\.?$|,? inc\.?$|(&|and) [\w' ]* ?restaurant$", re.I)


def tidy(n):
    """A name as it would be on the sign."""
    n = re.sub(r"\s+", " ", n.replace("®", "").replace("™", "")).strip(" -,.|")
    n = re.split(r"\s+[|•]\s+| \| ", n)[0]
    n = re.sub(r",? (an )?(ihg|ascend|by wyndham|bw|trademark|surestay|autograph|tapestry|curio|tribute|unbound)\b.*$| - .*(collection|portfolio).*$|, (an? )?.*(collection|portfolio).*$", "", n, flags=re.I)
    n = re.sub(r",? (michigan|mi|u\.?p\.?)\.?$|, [A-Z][a-z]+(?: [A-Z][a-z]+)?,? (michigan|mi)$|\s*\(.*\)$", "", n, flags=re.I)
    if n.upper() == n or n.lower() == n:
        n = re.sub(r"[A-Za-z][A-Za-z'’]*", lambda m: m[0].capitalize(), n)
    n = re.sub(r" (near|by|at|in|-)$| near .*$| *,? ?\b(assoc|association)$|^boyne usa resorts (?=\w)|^historic hotel(?= )|\bmackina[cw] island$(?<!^mackinac island)", lambda m: "Hotel" if m[0].lower() == "historic hotel" else "", n, flags=re.I)
    n = re.sub(r"(?<=[a-z])(inn|motel|hotel)$", lambda m: " " + m[0].capitalize(), n) if " " not in n and len(n) > 9 else n
    n = re.sub(r"\band\b(?= Suites?| Cottages?)", "&", n)
    n = re.sub(r",? (llc|inc)\.?$| (&|and) (the )?[\w' ]*(restaurant|lounge|tavern|grill)$", "", n, flags=re.I)
    n = re.sub(r"[ ,]+(l\.?l\.?c\.?|limited partnership)$| \d{3}-\d{3}-\d{4}$| by capital o\b.*$|, the$", "", n, flags=re.I)
    n = re.sub(r"(?<=\w)( -|,) [A-Z][\w.'-]*( [A-Z][\w.'-]*){0,2}$", lambda m: "" if m.start() > 10 and re.search(r"motel|hotel|\binn\b|lodge", n[:m.start()], re.I) and not re.search(r"motel|inn\b|mountain|creek|village|shop", m[0], re.I) else m[0], n)
    return n.strip(" -,.")


def sure(p, k):
    s = float(p["confidence"] or 0)
    s += 0.6 if any(x["dataset"] == "AllThePlaces" for x in p["sources"]) else 0
    s += 0.15 if p["operating_status"] == "open" else 0
    s += 0.12 if k >= 0 else 0
    return s


def kind_word(name, tax):
    if re.search(r"motel|motor (lodge|court|inn)|\bcourt\b|budget|economy|travelers|value (host|inn)", name, re.I) or tax == "motel":
        return "m"
    return ""


def listings(cache: Path, inside):
    """[{"name", "xy", "conf", "br", "tax"}, ...] of places in Michigan, best first, and why others are out."""
    cols = ["id", "geometry", "names", "basic_category", "taxonomy", "confidence", "brand", "addresses", "operating_status", "websites", "sources"]

    def read():
        n, t = pc.field("names", "primary"), pc.field("taxonomy", "primary")
        words = r"(?i)hotel|motel|\binns?\b|\blodge\b|resort|suites|bed (&|and|n) breakfast|\bb ?& ?b\b|hostel|cabins?\b|cottages?\b|\bcourts?\b|guest ?house|casino"
        what = r"hotel|motel|inn|lodg|resort|bed_and|hostel|accom|cabin|cottage"
        return mf.dataset("places", "place").to_table(columns=cols, filter=mf.in_bbox() & (pc.match_substring_regex(n, words) | pc.match_substring_regex(t, what)
                                                                                           | pc.match_substring_regex(pc.field("basic_category"), what)))

    out, why = [], Counter()
    for p in mf.cached(cache, "places", read, "hotels").to_pylist():
        g = shapely.from_wkb(p["geometry"])
        xy = TO_M.transform(g.x, g.y)
        if not shapely.contains_xy(inside, *xy):
            continue
        name = (p["names"]["primary"] or "").strip()
        tax = (p["taxonomy"] or {}).get("primary") or ""
        brand = ((p["brand"] or {}).get("names") or {}).get("primary") or ""
        br = brand_of(name, brand if tax in LODGING and brand not in ("Choice Hotels", "SureStay Hotels", "SureStay Collection", "Village Inn Restaurants", "OYO Rooms", "OYO") and not re.search("surestay collection", name, re.I) else None)
        big = bool(BIG.search(name))
        town = ((p["addresses"] or [{}])[0].get("locality") or "").lower()
        if any(re.search(n, name, re.I) and t in town for n, t in GONE):
            why["not there"] += 1
        elif tax not in LODGING and not (br >= 0 and tax in ("", "event_venue", "service_apartment", "party_and_event_planning", "travel_service")) and not (big and tax in ("", "ski_resort", "golf_course")):
            why["something else"] += 1
        elif NOT.search(MORE.sub("", name)) or AGENT.search(name) or not re.search(r"[A-Za-z]{3}", name):
            why["not a hotel"] += 1
        elif p["operating_status"] == "permanently_closed" or SHUT.search(name) and not re.search(r"old (mission|town)", name, re.I):
            why["closed"] += 1
        elif br < 0 and not big and not (SAYS_WELL.search(name) if tax in ("lodge", "resort", "bed_and_breakfast", "lodging", "casino") else SAYS.search(name) or tax in ("motel",) and p["confidence"] > 0.75):
            why["cabins and homes"] += 1
        elif p["confidence"] < (0.42 if br >= 0 or tax in ("hotel", "motel") else 0.6):
            why["weak listing"] += 1
        else:
            a = (p["addresses"] or [{}])[0]
            out.append({"name": name, "xy": np.array(xy), "conf": sure(p, br), "br": br, "tax": tax, "big": big, "street": a.get("freeform") or "", "town": a.get("locality") or ""})
    mf.log("listings left out:", dict(why))
    return sorted(out, key=lambda c: -c["conf"])


def on_map(cache: Path, inside):
    """Buildings that are a hotel on the map: [{"id", "g", "name"}, ...]."""
    def read():
        hit = pc.match_substring_regex(pc.field("names", "primary"), r"(?i)hotel|motel|\binns?\b|\blodge\b|resort|suites|hostel") | pc.field("class").isin(["hotel", "motel", "hostel"])
        return mf.dataset("buildings", "building").to_table(columns=["id", "geometry", "names", "class", "subtype", "height", "num_floors"], filter=mf.in_bbox() & hit)

    out = []
    for b in mf.cached(cache, "named", read, "hotels").to_pylist():
        name = ((b["names"] or {}).get("primary") or "").strip()
        ours = b["class"] in ("hotel", "motel", "hostel")
        if not ours and (b["class"] not in (None, "commercial", "retail") or NOT.search(name) or not (SAYS_WELL.search(name) or brand_of(name) >= 0)) or SHUT.search(name) or name and ours and NOT.search(name) and brand_of(name) < 0:
            continue
        g = to_meters(shapely.from_wkb(b["geometry"]))
        c = g.representative_point()
        if shapely.contains_xy(inside, c.x, c.y):
            out.append({"id": b["id"], "g": g, "name": name, "class": b["class"] or ""})
    return out


def boundary(cache: Path):
    path = cache / "michigan.wkb"
    if not path.exists():
        path.write_bytes(shapely.to_wkb(sources.michigan_boundary(to_meters)))
    g = shapely.from_wkb(path.read_bytes())
    shapely.prepare(g)
    return g


# ------------------------------------------------------------------ which buildings are whose

LODGE = ("hotel", "motel", "hostel")
# Buildings of these kinds are no hotel, whatever is listed there.
NO_HOTEL = {"roof", "carport", "garage", "garages", "shed", "church", "chapel", "parking", "university", "school", "hospital", "barn", "farm_auxiliary", "static_caravan", "cathedral", "mosque", "synagogue", "college",
            "warehouse", "industrial", "kindergarten", "fire_station", "stadium", "library", "museum", "greenhouse", "supermarket", "boathouse", "hangar", "transportation", "train_station"}
HOMES = {"house", "detached", "residential", "semidetached_house", "terrace", "cabin", "bungalow", "apartments", "allotment_house"}
NOT_THERE = re.compile(r"ronald mcdonald|luggage|maintenance|laundry|pool house", re.I)
OUTSIDE = re.compile(r"hotel|motel|\binn\b|lodge|resort|suites|hostel|casino|tower|annex|building \w+$|\bwing\b", re.I)


def taken(root: Path):
    """Points in buildings that other real places of the game stand in."""
    out = []
    sets = [json.loads((root / "hospitals.json").read_text())["hospitals"]]
    for folder in ("justice", "schools"):
        sets += [json.loads(p.read_text())["sites"] for p in sorted((root / folder).glob("*.json"))]
    for list_ in sets:
        out += [(s["x"] + b["at"][0], s["y0"] + b["at"][1]) for s in list_ for b in s["bld"]]
    for name in ("allmart", "burgerqueen", "clownbitch", "gun_pawn", "mcfatface", "speedball", "tacoshell", "weed_shops", "weijer"):
        out += [tuple(s[:2]) for s in json.loads((root / f"{name}.json").read_text())["stores"]]
    out += [tuple(s[:2]) for s in json.loads((root / "vulvalean.json").read_text())["shops"]]
    out += [m["at"] for m in json.loads((root / "malls.json").read_text())["malls"]]
    out += [p["at"] for p in json.loads((root / "stadiums.json").read_text())["places"]]
    return shapely.points(np.array(out, dtype=float))


def key(n):
    """What a name is about, to tell if two are the same."""
    return {w for w in re.sub(r"[^a-z0-9 ]", "", n.lower()).split() if w not in ("the", "a", "an", "of", "by", "and", "at", "inn", "hotel", "motel", "suites", "lodge", "resort", "mi", "michigan", "in")}


def alike(a, b):
    p, q = key(a), key(b)
    return bool(p & q) and len(p & q) >= 0.5 * min(len(p), len(q))


def width(p):
    r = np.asarray(p.minimum_rotated_rectangle.exterior.coords)
    d = sorted((np.hypot(*(r[1] - r[0])), np.hypot(*(r[2] - r[1]))))
    return d


def hotels(cache: Path, root: Path, b, inside=None):
    """[{"name", "real", "br", "kind", "xy", "street", "town", "conf", "b": [[id, name, class, polygon, height, floors], ...]}, ...]; b: buildings near them all (tools/hotels.py)."""
    inside = inside if inside is not None else boundary(cache)
    found, mapped = listings(cache, inside), on_map(cache, inside)
    ids = b["id"].to_pylist()
    number = {k: i for i, k in enumerate(ids)}
    g = shapely.transform(shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False)), lambda c: np.c_[TO_M.transform(c[:, 0], c[:, 1])])
    g = shapely.make_valid(g)
    area = shapely.area(g)
    cls = [c or "" for c in b["class"].to_pylist()]
    names = [((n or {}).get("primary") or "").strip() for n in b["names"].to_pylist()]
    tall = b["height"].to_pylist()
    levels = b["num_floors"].to_pylist()
    tree = shapely.STRtree(g)
    others = {int(i) for i in tree.query(taken(root), "within")[1]}
    others |= {int(i) for y, x in NOT_THESE for i in tree.query(shapely.Point(TO_M.transform(x, y)), "within")}
    hotel = {number[m["id"]] for m in mapped if m["id"] in number}
    # Named like a chain, but without a word that says hotel ("DoubleTree").
    hotel |= {i for i, n in enumerate(names) if n and i not in others and area[i] > 450 and cls[i] in ("", "commercial", "hotel") and not NOT.search(MORE.sub("", n)) and brand_of(n) >= 0}
    said = lambda i, c: bool(names[i]) and (alike(names[i], c["name"]) or c["br"] >= 0 and brand_of(names[i]) == c["br"])  # noqa: E731

    # Buildings that touch are one, unless they are somebody else's.
    group = list(range(len(g)))

    def find(i):
        while group[i] != i:
            group[i] = group[group[i]]
            i = group[i]
        return i

    def stranger(i):
        return i not in hotel and (cls[i] in NO_HOTEL or bool(names[i]) and not OUTSIDE.search(names[i]))

    for i in hotel:
        for j in tree.query(g[i], "dwithin", 0.35):
            j = int(j)
            if j != i and j not in others and i not in others and area[j] > 30 and not stranger(j) and (j in hotel or cls[j] not in HOMES and area[j] < 1.5 * area[i]):
                if names[i] and names[j] and not alike(names[i], names[j]) and brand_of(names[i]) != brand_of(names[j]):
                    continue
                group[find(j)] = find(i)
    members = {}
    for i in range(len(g)):
        if i in hotel or find(i) != i:
            members.setdefault(find(i), []).append(i)

    sites, why, lost = {}, Counter(), []
    # The ones known by hand, with their buildings.
    fact_of = {}
    for f in FACTS:
        if not f[6]:
            continue
        own = []
        for y, x in f[6]:
            pt = shapely.Point(TO_M.transform(x, y))
            hit = [int(i) for i in tree.query(pt, "dwithin", 6.0)]
            own += [min(hit, key=lambda i: (shapely.distance(g[i], pt), -area[i]))] if hit else []
        if not own:
            mf.log("NOT ON THE MAP:", f[0])
            continue
        for i in own:
            group[i] = own[0]
            hotel.add(i)
        others -= set(own)
        r = own[0]
        members[r] = list(dict.fromkeys(own))
        like = [c for c in found if re.search(f[0], tidy(c["name"]), re.I) and np.hypot(*(c["xy"] - shapely.get_coordinates(g[r].representative_point())[0])) < 700]
        sites[r] = {"list": like[0] if like else {"name": f[2].strip("+"), "br": -1, "street": "", "town": f[1], "conf": 1.5, "tax": "hotel"}, "also": like[1:], "b": members[r]}
        fact_of[r] = f
    known = shapely.STRtree([shapely.union_all([g[i] for i in t["b"]]) for t in sites.values()])
    owners = list(sites)
    for c in found:
        pt = shapely.Point(c["xy"])
        c["name"] = re.sub(r" (Development|Project)$", "", tidy(c["name"]))
        if any(c is sites[owners[k]]["list"] or re.search(fact_of[owners[k]][0], c["name"], re.I) for k in known.query(pt, "dwithin", 700.0)):
            continue
        near = [int(i) for i in tree.query(pt, "dwithin", 90.0)]
        if any(i in others and shapely.distance(g[i], pt) == 0 for i in near):
            why["in another place of the game"] += 1
            continue
        near = [i for i in near if i not in others]
        best, least = -1, 1e9
        for i in near:
            d = shapely.distance(g[i], pt)
            if i in hotel:
                same = said(i, c)
                if names[i] and not same and d > 8:
                    continue
                v = d - (70 if same else 45)
            else:
                if d > (40 if c["br"] >= 0 else 25) or stranger(i) and not (said(i, c) and cls[i] not in NO_HOTEL) or cls[i] in HOMES and (d > 6 or c["conf"] < 0.8 or c["br"] >= 0 and cls[i] != "apartments"):
                    continue
                if area[i] < ((250 if BRANDS[c["br"]][2] == "m" else 520) if c["br"] >= 0 else 130) or area[i] > 9000 and not c["big"]:
                    continue
                v = d - min(area[i], 1600) / 100
            if v < least:
                best, least = i, v
        if best < 0:
            why["no building there"] += 1
            lost.append(c)
            continue
        if best not in hotel and c["conf"] < (0.6 if c["br"] >= 0 else 0.85):
            why["old listing, nothing on the map"] += 1
            lost.append(c)
            continue
        r = find(best)
        if r in sites:
            sites[r]["also"].append(c)
        else:
            sites[r] = {"list": c, "also": [], "b": members.get(r, [best])}
    # Listed for sure, but the point is on the road or the parking lot: the nearest building that looks like one.
    used = shapely.STRtree([g[i] for t in sites.values() for i in t["b"]])
    for c in lost:
        chain = c["br"] >= 0
        pt = shapely.Point(c["xy"])
        if c["conf"] < (1.1 if chain else 1.05) or len(used.query(pt, "dwithin", 60.0)):
            continue
        best, least = -1, 1e9
        for i in tree.query(pt, "dwithin", 150.0 if chain else 90.0):
            i = int(i)
            if names[i] and i not in hotel or stranger(i) or i in others or cls[i] in HOMES or not (550 if chain else 180) < area[i] < (6500 if chain else 2500):
                continue
            a, l = width(g[i])
            if a > 45 or l < (1.5 if chain else 2.3) * a or find(i) in sites:
                continue
            d = shapely.distance(g[i], pt)
            v = d - 12 * min(l / a, 4) - (15 if 11 < a < 24 else 0)
            if v < least:
                best, least = i, v
        if best >= 0 and not any(find(int(i)) in sites and shapely.distance(g[int(i)], g[best]) < 12 for i in tree.query(g[best], "dwithin", 12.0)):
            sites[find(best)] = {"list": c, "also": [], "b": members.get(find(best), [best])}
            why["found further away"] += 1
    for r, m in members.items():                      # on the map but not listed
        said = [names[i] for i in m if names[i]]
        if r not in sites and not any(i in others for i in m) and not any(NOT_THERE.search(n) for n in said) \
                and (any(cls[i] in LODGE for i in m) or any(re.search("hotel|motel", n, re.I) or brand_of(n) >= 0 for n in said)):       # (country inns without a listing are mostly bars)
            sites[r] = {"list": None, "also": [], "b": m}

    out = []
    for r, s in sites.items():
        c = s["list"]
        on = [names[i] for i in sorted(s["b"], key=lambda i: -area[i]) if names[i] and i in hotel and r not in fact_of]
        said = on[0] if on else ""
        name, br = (c["name"], c["br"]) if c else (tidy(said), brand_of(said))
        if c and said and not alike(said, name) and brand_of(said) != br and c["conf"] < 0.9:
            name, br = tidy(said), brand_of(said)     # a weak listing against the map
        elif c and said and br < 0 and alike(said, name) and len(tidy(said)) < len(name):
            name = tidy(said)
        elif c and br >= 0 and OWN_NAME.search(name):
            br = -1
        whole = shapely.union_all([g[i] for i in s["b"]])
        out.append({"real": name, "br": br, "xy": tuple(whole.representative_point().coords[0]), "street": c["street"] if c else "", "town": c["town"] if c else "", "conf": c["conf"] if c else 0.0, "tax": c["tax"] if c else "",
                    "listed": bool(c), "on_map": any(i in hotel for i in s["b"]), "b": list(s["b"]), "whole": whole, "fact": fact_of.get(r)})
    # Several buildings of one hotel: the same name close by, or no name.
    at = shapely.STRtree([s["whole"] for s in out])
    order = sorted(range(len(out)), key=lambda k: (-bool(out[k]["real"]), -out[k]["listed"], -out[k]["whole"].area))
    into = {}
    for k in order:
        s = out[k]
        best, least = -1, 1e9
        for j in at.query(s["whole"], "dwithin", 260.0 if s["real"] else 110.0):
            j = int(j)
            if j == k or j in into or not out[j]["real"] or order.index(j) > order.index(k):
                continue
            d = s["whole"].distance(out[j]["whole"])
            same = s["real"] and (s["real"].lower() == out[j]["real"].lower() or s["br"] >= 0 and s["br"] == out[j]["br"] and d < 160 or s["br"] < 0 and out[j]["br"] < 0 and alike(s["real"], out[j]["real"]) and d < 200)
            if (same or not s["real"]) and d < least:
                best, least = j, d
        if best >= 0:
            into[k] = best
            out[best]["b"] += s["b"]
            out[best]["whole"] = shapely.union_all([out[best]["whole"], s["whole"]])
    out = [s for k, s in enumerate(out) if k not in into]
    # A resort that is listed in several places is where most of it stands.
    out.sort(key=lambda s: -s["whole"].area)
    seen = []
    for s in out:
        if s["br"] < 0 and s["real"] and any(o["br"] < 0 and alike(o["real"], s["real"]) and len(key(o["real"]) & key(s["real"])) == max(len(key(s["real"])), 1) and np.hypot(*np.subtract(o["xy"], s["xy"])) < 1500.0 for o in seen):
            why["again"] += 1
            continue
        seen.append(s)
    out = seen
    # Long narrow buildings beside a motel are more of its rooms.
    mine = {i for s in out for i in s["b"]}
    for s in out:
        if s["whole"].area > 2500 or not (kind_word(s["real"], s["tax"]) or s["br"] >= 0 and BRANDS[s["br"]][2] == "m"):
            continue
        for i in tree.query(s["whole"], "dwithin", 40.0):
            i = int(i)
            if i in mine or i in others or names[i] or stranger(i) or cls[i] in HOMES or not 150 < area[i] < 1500:
                continue
            a, l = width(g[i])
            if a < 17 and l > 2.4 * a and area[i] > 0.75 * a * l:
                s["b"].append(i)
                mine.add(i)
    for s in out:
        s["b"] = [[ids[i], names[i], cls[i], g[i], tall[i], levels[i]] for i in sorted(set(s["b"]), key=lambda i: -area[i])]
        s["kind"] = BRANDS[s["br"]][2] if s["br"] >= 0 else kind_word(s["real"], s["tax"])
        s["name"] = BRANDS[s["br"]][0] if s["br"] >= 0 else s["real"]
        s.pop("whole")
        f = s.pop("fact") or next((f for f in FACTS if not f[6] and re.search(f[0], s["real"], re.I) and (not f[1] or not s["town"] or f[1] in s["town"].lower())), None)
        s["year"], s["look"] = (f[3], f[5]) if f else (0, "")
        if f:
            s["known"] = f[0]
            s["kind"] = f[4] or s["kind"]
            if f[2][:1] == "+":
                s["name"] = f"{s['name'].split(' by ')[0]} {f[2][1:]}"
            elif s["br"] < 0 or f[2]:
                s["br"], s["name"] = -1, f[2] or s["real"]
    # Chains that are open for sure, with nothing on the map that could be them: tools/hotels.py puts up a new building.
    there = shapely.STRtree([shapely.union_all([x[3] for x in s["b"]]) for s in out])
    for c in sorted(lost, key=lambda c: -c["conf"]):
        pt = shapely.Point(c["xy"])
        if c["br"] < 0 or c["conf"] < 1.2 or len(there.query(pt, "dwithin", 150.0)) or any(np.hypot(*(c["xy"] - o["xy"])) < 1200 and c["br"] == o["br"] for o in out):
            continue
        out.append({"real": c["name"], "name": BRANDS[c["br"]][0], "br": c["br"], "xy": tuple(c["xy"]), "street": c["street"], "town": c["town"], "conf": c["conf"], "tax": c["tax"], "listed": True, "on_map": False,
                    "b": [], "kind": BRANDS[c["br"]][2], "year": 0, "look": ""})
    hit = {s.get("known") for s in out}
    mf.log("known by hand but not found:", [f[0] for f in FACTS if f[0] not in hit])
    mf.log(f"{len(out)} hotels, {sum(s['br'] >= 0 for s in out)} of chains, {sum(not s['real'] for s in out)} without a name; listings left out:", dict(why))
    return out
