#!/usr/bin/env python3
"""Finds the street address of every building in Michigan.

Best source first; what one doesn't know the next may:

  1. Address points of the counties and cities that publish them (Overture's `addresses`, and the files in
     --points).
     Detroit's are those of its lots ("Parcels (Current)" of the city's open data): the biggest building on a lot has it.
  2. Addresses mapped in OpenStreetMap (--osm, Geofabrik's michigan-latest.osm.pbf or another extract).
  3. The addresses of businesses and public places (Overture's `places`).
  4. For the rest an estimate: the street, ZIP code and range of house numbers are the real ones of that side of
     that block (U.S. Census Bureau, TIGER/Line address ranges, --tiger), the number is where the building stands
     in it. Those are marked, see ESTIMATED.

Garages, sheds and barns have no address of their own, as in real life.

The whole state takes about ten minutes and ships inside the game: `streets.gz`, every street with the tiles it is
in, for typing in an address, and one file per 32 km region with the house numbers (see `pack_tile`).

  python3 tools/addresses.py --cache cache/ --osm michigan-latest.osm.pbf --tiger tiger/ --out game/data/addresses
"""
from __future__ import annotations

import argparse
import collections
import gzip
import re
import struct
import sys
import time
from pathlib import Path

import numpy as np
import pyarrow as pa
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.parquet as pq
import shapely

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402
from build_tiles import TILE, TO_M, to_meters  # noqa: E402
from signs import BBOX, COMPASS, REGION, SHORT, short_name  # noqa: E402

ESTIMATED, NO_BUILDING, SUFFIX, ALSO = 1, 2, 4, 8      # flags of an address in the files

OUTBUILDINGS = {"garage", "garages", "carport", "shed", "hut", "allotment_house", "barn", "stable", "cowshed", "sty",
                "chicken_coop", "farm_auxiliary", "greenhouse", "glasshouse", "silo", "storage_tank", "tank", "bunker",
                "transformer_tower", "water_tower", "roof", "bridge", "grandstand", "service", "agricultural", "outbuilding"}
SMALL = 45.0          # square meters: with nothing else known the game makes it a garage (building_kinds.gd)
MOST_IN_ONE = 40      # addresses of one building that are kept
T0 = time.time()


def log(*a):
    print(f"[{time.time() - T0:6.1f}s]", *a, flush=True)


# ---------------------------------------------------------------- source data

def overture(cache: Path, theme, typ, columns, extra=None):
    """A layer of Overture for the box around Michigan, kept as parquet."""
    path = cache / f"{typ}_{sources.OVERTURE_RELEASE}.parquet"
    if not path.exists():
        cache.mkdir(parents=True, exist_ok=True)
        lon0, lat0, lon1, lat1 = BBOX
        f = ((pc.field("bbox", "xmin") < lon1) & (pc.field("bbox", "xmax") > lon0)
             & (pc.field("bbox", "ymin") < lat1) & (pc.field("bbox", "ymax") > lat0))
        if extra is not None:
            f = f & extra
        d = ds.dataset(f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}/theme={theme}/type={typ}/",
                       filesystem=sources._s3(), format="parquet")
        part, out = path.with_suffix(".part"), None
        for b in d.to_batches(columns=columns, filter=f):
            if b.num_rows:
                out = out or pq.ParquetWriter(part, b.schema, compression="zstd")
                out.write_batch(b)
        out.close()
        part.rename(path)
        log(typ, "downloaded")
    return path


class Buildings:
    """Footprints in map meters, and which of them can have an address."""

    def __init__(self, path, inside):
        geo, area, cls, mapped = [], [], [], []
        for b in pq.ParquetFile(path).iter_batches(262144, columns=["geometry", "class", "subtype"]):
            g = shapely.from_wkb(b["geometry"].to_numpy(zero_copy_only=False))
            box = shapely.bounds(g)
            x, y = TO_M.transform((box[:, 0] + box[:, 2]) / 2, (box[:, 1] + box[:, 3]) / 2)
            ok = shapely.contains_xy(inside, x, y)
            if not ok.any():
                continue
            g = shapely.transform(g[ok], lambda c: np.column_stack(TO_M.transform(c[:, 0], c[:, 1])))
            geo.append(shapely.make_valid(g))
            area.append(shapely.area(geo[-1]))
            c = pc.coalesce(b["class"], b["subtype"], pa.scalar("")).to_numpy(zero_copy_only=False)[ok]
            cls.append(c.astype("U20"))
        self.g, self.area, self.cls = np.concatenate(geo), np.concatenate(area), np.concatenate(cls)
        c = shapely.centroid(self.g)
        out = ~shapely.contains(self.g, c)
        c[out] = shapely.point_on_surface(self.g[out])
        self.xy = shapely.get_coordinates(c)
        self.outbuilding = np.isin(self.cls, list(OUTBUILDINGS)) | (self.cls == "") & (self.area < SMALL) | (self.area < 14.0)
        self.tree = shapely.STRtree(self.g)


class Points:
    """Addresses from one source: number, street and ZIP code as text, and where."""

    def __init__(self, name, number, street, zips, city, xy):
        self.name = name
        self.number, self.street, self.zip, self.city = (np.asarray(a, object) for a in (number, street, zips, city))
        self.xy = np.asarray(xy, float).reshape(-1, 2)
        self.lot = None                                  # outlines of the lots, if they are known

    def __len__(self):
        return len(self.number)

    def take(self, k):
        P = Points(self.name, self.number[k], self.street[k], self.zip[k], self.city[k], self.xy[k])
        P.lot = self.lot[k] if self.lot is not None else None
        return P


# USPS spellings that short_name() doesn't know, and long words within one.
MORE = {"Av": "Ave", "Bl": "Blvd", "Bvd": "Blvd", "Crt": "Ct", "Tr": "Trl", "Trail": "Trl", "Cove": "Cv", "Point": "Pt", "Terr": "Ter",
        "Pky": "Pkwy", "Wy": "Way", "Heights": "Hts", "Ridge": "Rdg", "Estates": "Ests", "Alley": "Aly", "Plaza": "Plz",
        "No": "N", "So": "S", "Hiway": "Hwy", "Hgwy": "Hwy"}
KINDS = sorted(({k for k, v in SHORT.items() if v not in COMPASS} | {v for v in SHORT.values() if v not in COMPASS} | {"Way"}), key=len, reverse=True)
MAIN = "St|Street|Ave|Avenue|Rd|Road|Dr|Drive|Blvd|Boulevard|Ln|Lane|Ct|Court|Hwy|Highway|Pkwy|Parkway"
_street = {}


def tidy_street(s):
    """"WEST FRONT STREET", "W. Front St" -> "W Front St"; "" if it isn't a street."""
    if s in _street:
        return _street[s]
    t = re.sub(r"\s+", " ", (s or "").replace(".", " ").replace(",", " ").replace("|", " ")).strip()
    if re.search(r" (mi|michigan)( \d{5}.*)?$", t, re.I):
        # "Woodward Ave Detroit MI": without the city.
        m = re.match(rf"^(.+? (?:{'|'.join(KINDS)})(?: (?:N|S|E|W|NE|NW|SE|SW))?) .*$", t, re.I)
        t = m[1] if m else re.sub(r" (mi|michigan)( \d{5}.*)?$", "", t, flags=re.I)
    # "Apple Ave Muskegon", "Airline Rd Unit 8": without what comes after the street.
    m = re.match(rf"^((?:(?:N|S|E|W|North|South|East|West) )?\S+(?: \S+)*? (?:{MAIN})(?: (?:N|S|E|W|NE|NW|SE|SW))?) "
                 r"(?:[a-z]{4,}|lot|apt|ste|fl|unit)\b.*$", t, re.I)
    if m and not re.search(rf" (?:{'|'.join(KINDS)}|North|South|East|West|Northeast|Northwest|Southeast|Southwest|Extension|Ext)$", t, re.I):
        t = m[1]
    words = []
    for w in t.split(" "):
        if w.isupper() and len(w) > 1 or w.islower() or re.match(r"^\d+(ST|ND|RD|TH|St|Nd|Rd|Th)$", w):
            if re.match(r"^\d", w):
                w = w.lower() if re.match(r"^\d+(st|nd|rd|th)$", w, re.I) else w.upper()
            elif w.upper() in COMPASS or w.upper() in ("US", "CR", "II", "III", "IV", "PVT"):
                w = w.upper()
            else:
                w = "-".join(p[:1].upper() + p[1:].lower() for p in w.split("-"))
                w = re.sub(r"^(Mc|O')([a-z])", lambda m: m[1] + m[2].upper(), w)
        words.append(w)
    if len(words) > 1:
        last = -2 if words[-1].upper() in COMPASS and len(words) > 2 else -1
        words[last] = MORE.get(words[last], words[last])
    t = short_name(" ".join(words))
    t = re.sub(r"\b(US|M|I)(?: |-|(?<=M)|(?<=US))(\d+)\b", lambda m: f"{m[1].upper()}-{m[2]}", t, flags=re.I)
    if not re.search(r"[A-Za-z]", t) or len(t) < 2:
        t = ""
    _street[s] = t
    return t


NUMBER = re.compile(r"^\s*(\d{1,6})\s*(1/2|[A-Za-z](?![A-Za-z]))?\b")


def tidy_number(s):
    """(number, what follows it: "A", "1/2" or "") or None."""
    m = NUMBER.match(str(s or ""))
    if not m or int(m[1]) == 0 or int(m[1]) > 99999:
        return None
    return int(m[1]), (m[2] or "").upper()


def split_line(s):
    """"4735 Lake Michigan Dr NW Ste 5" -> ("4735", "Lake Michigan Dr NW")."""
    m = re.match(r"^\s*(\d{1,6}(?: 1/2|[A-Za-z](?= ))?)\s+(.+)$", s or "")
    if not m:
        return None
    street = re.split(r"\s*(?:#|,|\b(?:ste|suite|unit|apt|bldg|building|fl|floor|rm|room|lot|po box|p\.? ?o\.? box)\b)", m[2], maxsplit=1, flags=re.I)[0]
    return (m[1], street) if len(street) > 2 else None


def meters(geometry):
    g = shapely.from_wkb(geometry.to_numpy(zero_copy_only=False))
    g = np.where(shapely.get_type_id(g) == 0, g, shapely.centroid(g))
    return np.column_stack(TO_M.transform(shapely.get_x(g), shapely.get_y(g)))


def county_points(cache):
    path = overture(cache, "addresses", "address", ["geometry", "number", "street", "postcode", "postal_city", "address_levels"],
                    pc.field("country") == "US")
    t = pq.read_table(path)
    lev = t["address_levels"].combine_chunks()
    n = pc.list_value_length(lev).to_numpy(zero_copy_only=False)
    first = lev.offsets.to_numpy()[:-1]
    val = pc.struct_field(lev.values, "value")
    ok = np.flatnonzero((np.nan_to_num(n) > 0))
    ok = ok[pc.equal(val.take(pa.array(first[ok])), "MI").to_numpy(zero_copy_only=False)]
    city = val.take(pa.array(np.where(n[ok] > 1, first[ok] + 1, first[ok]))).to_pylist()
    t = t.take(pa.array(ok))
    return Points("county", t["number"].to_pylist(), t["street"].to_pylist(), t["postcode"].to_pylist(), city, meters(t["geometry"]))


LOTS = "https://services2.arcgis.com/qvkbeam7Wirps6zC/arcgis/rest/services/parcel_file_current/FeatureServer/0/query"


def detroit_lots(cache):
    """(addresses at the middle of their lots, the lots). Only where they are is asked for, not whose."""
    import json
    import urllib.parse
    import urllib.request
    from concurrent.futures import ThreadPoolExecutor

    path = cache / "detroit_lots.parquet"
    if not path.exists():
        def ask(**q):
            url = LOTS + "?" + urllib.parse.urlencode(dict(where="1=1", **q))
            for wait in (1, 5, 20, 0):
                try:
                    d = json.load(urllib.request.urlopen(url, timeout=90))
                    if "error" in d:
                        raise OSError(d["error"])
                    return d
                except OSError:
                    if not wait:
                        raise
                    time.sleep(wait)

        n = ask(returnCountOnly="true", f="json")["count"]
        page = lambda k: ask(outFields="street_number,street_prefix,street_name,zip_code", orderByFields="ObjectId", resultOffset=k, resultRecordCount=1000,
                             outSR=4326, geometryPrecision=6, f="geojson")["features"]
        with ThreadPoolExecutor(4) as pool:
            rows = [f for part in pool.map(page, range(0, n, 1000)) for f in part if f["geometry"]]
        pq.write_table(pa.table({
            "number": [str(f["properties"]["street_number"] or "") for f in rows],
            "street": [" ".join(w for w in (f["properties"]["street_prefix"], f["properties"]["street_name"]) if w) for f in rows],
            "zip": [f["properties"]["zip_code"] for f in rows],
            "geometry": [shapely.to_wkb(shapely.make_valid(shapely.geometry.shape(f["geometry"]))) for f in rows]}), path, compression="zstd")
        log(len(rows), "lots in Detroit downloaded")
    t = pq.read_table(path)
    g = shapely.from_wkb(t["geometry"].to_numpy(zero_copy_only=False))
    g = shapely.transform(g, lambda c: np.column_stack(TO_M.transform(c[:, 0], c[:, 1])))
    P = Points("detroit", t["number"].to_pylist(), t["street"].to_pylist(), t["zip"].to_pylist(), ["Detroit"] * len(g),
               shapely.get_coordinates(shapely.point_on_surface(g)))
    P.lot = g
    return P


def street_kinds(P, R):
    """The city's list says "Nebraska" for Nebraska St: the full name is that of the street nearby that is called so."""
    kinds = set(SHORT.values()) | set(MORE.values())

    def root(n):
        w = n.split(" ")
        w = [q for k, q in enumerate(w) if not (len(w) > 1 and (q in COMPASS and k in (0, len(w) - 1)))]
        return " ".join(w[:-1] if len(w) > 1 and w[-1] in kinds else w).lower()

    tree = shapely.STRtree(R["g"])
    roots = np.array([root(n) for n in R["street"]], object)
    own = np.array([root(n) for n in P.street], object)
    pts = shapely.points(P.xy)
    p, r = tree.query(pts, predicate="dwithin", distance=250.0)
    ok = own[p] == roots[r]
    p, r = p[ok], r[ok]
    d = shapely.distance(pts[p], R["g"][r])
    o = np.lexsort((d, p))
    p, r = p[o], r[o]
    first = np.flatnonzero(np.diff(p, prepend=-1))
    P.street[p[first]] = R["street"][r[first]]
    log(f"{P.name}: {len(first)} of {len(P)} streets found nearby")


def place_points(cache):
    path = overture(cache, "places", "place", ["geometry", "names", "addresses", "basic_category", "confidence"])
    t = pq.read_table(path, columns=["geometry", "addresses", "confidence"])
    t = t.filter(pc.greater(pc.field("confidence"), 0.35))
    keep, num, st, zp, city = [], [], [], [], []
    for k, a in enumerate(t["addresses"].to_pylist()):
        a = a[0] if a else {}
        if a.get("region") not in ("US-MI", "MI"):
            continue
        s = split_line(a.get("freeform"))
        if s:
            keep.append(k), num.append(s[0]), st.append(s[1]), zp.append(a.get("postcode")), city.append(a.get("locality"))
    return Points("place", num, st, zp, city, meters(t["geometry"].take(pa.array(keep)).combine_chunks()))


def osm_points(path):
    """Everything with addr:housenumber and addr:street; buildings and areas at their middle."""
    import osmium

    num, st, zp, city, ll = [], [], [], [], []
    for o in osmium.FileProcessor(str(path)).with_locations().with_filter(osmium.filter.KeyFilter("addr:housenumber")):
        street = o.tags.get("addr:street")
        if not street:
            continue
        if o.is_node():
            at = (o.location.lon, o.location.lat)
        elif o.is_way():
            p = [(n.lon, n.lat) for n in o.nodes if n.location.valid()]
            if not p:
                continue
            p = np.array(p)
            at = (p.min(0) + p.max(0)) / 2
        else:
            continue
        ll.append(at)
        num.append(o.tags["addr:housenumber"]), st.append(street)
        zp.append(o.tags.get("addr:postcode")), city.append(o.tags.get("addr:city"))
    ll = np.array(ll).reshape(-1, 2)
    return Points("osm", num, st, zp, city, np.column_stack(TO_M.transform(ll[:, 0], ll[:, 1])))


def clean(P, inside):
    """Numbers, streets and ZIP codes in one spelling; without what is no address."""
    num = [tidy_number(n) for n in P.number]
    street = [tidy_street(s) for s in P.street]
    ok = np.array([bool(n and s) for n, s in zip(num, street)], bool) & shapely.contains_xy(inside, *P.xy.T)
    k = np.flatnonzero(ok)
    out = P.take(k)
    out.number = np.array([num[q] for q in k] + [None], object)[:-1]
    out.street = np.array([street[q] for q in k], object)
    out.zip = np.array([z[:5] if z and re.match(r"^4[89]\d{3}", z) else "" for z in out.zip], object)
    out.city = np.array([re.sub(r"\s+", " ", str(c or "")).strip().title() for c in out.city], object)
    return out


# ---------------------------------------------------------------- which building

class Book:
    """The addresses found so far."""

    def __init__(self, B):
        self.B = B
        self.rows = []                                   # (building or -1, number, suffix, street, zip, x, y, flags)
        self.of = collections.defaultdict(set)           # building -> {(number, suffix, street)}
        self.known = set()

    def add(self, b, number, street, zp, xy, flags=0):
        key = (number, street)
        if b >= 0:
            if key in self.of[b] or len(self.of[b]) >= MOST_IN_ONE:
                return False
            self.of[b].add(key)
        self.rows.append((b, number[0], number[1], street, zp, float(xy[0]), float(xy[1]), flags))
        self.known.add((key, zp))
        return True

    def has(self):
        out = np.zeros(len(self.B.g), bool)
        out[[b for b, v in self.of.items() if v]] = True
        return out


def match(book, P, reach, only_free, keep_rest):
    """Give the addresses of a source to buildings: to the one a point is in, or else to the nearest that has none.
    only_free: a building that has an address from a better source keeps just that."""
    B = book.B
    count = collections.Counter()
    pts = shapely.points(P.xy)
    before = book.has()
    pi, bi = B.tree.query(pts, predicate="within")
    # A garage is on the lot of the house next to it: look for that.
    good = ~B.outbuilding[bi] | (B.area[bi] > 150.0)
    pi, bi = pi[good], bi[good]
    done = np.zeros(len(P), bool)
    if P.lot is not None:
        # The biggest building that stands on the lot.
        q, m = shapely.STRtree(shapely.points(B.xy)).query(P.lot, predicate="intersects")
        good = ~B.outbuilding[m] | (B.area[m] > 150.0)
        q, m = q[good], m[good]
        o = np.lexsort((-B.area[m], q))
        q, m = q[o], m[o]
        first = np.flatnonzero(np.diff(q, prepend=-1))
        pi, bi, reach = np.concatenate([q[first], pi]), np.concatenate([m[first], bi]), 0.0
    for p, b in zip(pi.tolist(), bi.tolist()):
        if done[p]:
            continue
        done[p] = True
        if only_free and before[b]:
            count["had one"] += 1
            if ((P.number[p], P.street[p]), P.zip[p]) not in book.known:
                # Not the number on the door, but somebody may look for it.
                book.add(-1, P.number[p], P.street[p], P.zip[p], P.xy[p], ALSO)
                count["of those another one, only to be found"] += 1
        elif book.add(b, P.number[p], P.street[p], P.zip[p], P.xy[p]):
            count["inside"] += 1
    if reach > 0:
        rest = np.flatnonzero(~done)
        rest = rest[[((P.number[p], P.street[p]), P.zip[p]) not in book.known for p in rest]] if len(rest) else rest
        free = np.flatnonzero(~book.has() & ~B.outbuilding)
        tree = shapely.STRtree(B.g[free])
        a, b = tree.query(pts[rest], predicate="dwithin", distance=reach)
        d = shapely.distance(pts[rest[a]], B.g[free[b]])
        # A big building a little farther away is more likely the house than a small one.
        d = d + np.where(B.area[free[b]] < 75.0, 12.0, 0.0)
        taken = set()
        for q in np.argsort(d, kind="stable"):
            p, f = int(rest[a[q]]), int(free[b[q]])
            if done[p] or f in taken:
                continue
            taken.add(f)
            done[p] = True
            book.add(f, P.number[p], P.street[p], P.zip[p], B.xy[f])
            count["beside"] += 1
    if keep_rest:
        for p in np.flatnonzero(~done):
            if ((P.number[p], P.street[p]), P.zip[p]) not in book.known:
                book.add(-1, P.number[p], P.street[p], P.zip[p], P.xy[p], NO_BUILDING)
                count["no building"] += 1
    log(f"{P.name}: {len(P)} addresses,", dict(count))


# ---------------------------------------------------------------- estimates from the ranges of house numbers

def read_ranges(folder: Path):
    """The Census Bureau's address ranges: one row per side of a block that has one."""
    import pyogrio

    geo, street, a, b, zp, side = [], [], [], [], [], []
    for f in sorted(folder.glob("*addrfeat.zip")):
        meta, _, g, col = pyogrio.raw.read(f"/vsizip/{f.resolve()}", columns=["FULLNAME", "LFROMHN", "LTOHN", "RFROMHN", "RTOHN", "ZIPL", "ZIPR"])
        col = dict(zip(meta["fields"], col))
        g = shapely.from_wkb(g)
        g = shapely.transform(g, lambda c: np.column_stack(TO_M.transform(c[:, 0], c[:, 1])))
        names = [tidy_street(n) for n in col["FULLNAME"]]
        for s, lo, hi, z in ((1, "LFROMHN", "LTOHN", "ZIPL"), (-1, "RFROMHN", "RTOHN", "ZIPR")):
            for k, (n, p, q, zz) in enumerate(zip(names, col[lo], col[hi], col[z])):
                p, q = tidy_number(p), tidy_number(q)
                if n and p and q:
                    geo.append(g[k]), street.append(n), a.append(p[0]), b.append(q[0]), zp.append(str(zz or "")), side.append(s)
    log(len(geo), "sides of blocks with house numbers")
    return dict(g=np.array(geo, object), street=np.array(street, object), a=np.array(a), b=np.array(b),
                zip=np.array(zp, object), side=np.array(side))


def left_of(line_g, along, xy):
    """1 where points are left of their line, -1 right."""
    p = shapely.get_coordinates(shapely.line_interpolate_point(line_g, np.maximum(along - 1.0, 0.0)))
    q = shapely.get_coordinates(shapely.line_interpolate_point(line_g, along + 1.0))
    d, e = q - p, xy - p
    return np.where(d[:, 0] * e[:, 1] - d[:, 1] * e[:, 0] >= 0, 1, -1)


def pick_side(R, tree, xy, reach, names=None):
    """The side of a block each point belongs to (-1: none), and how far along it is (0 to 1). names: only streets of that name."""
    pts = shapely.points(xy)
    best, score, at = np.full(len(xy), -1), np.full(len(xy), np.inf), np.zeros(len(xy))
    for lo in range(0, len(xy), 100000):
        p, r = tree.query(pts[lo:lo + 100000], predicate="dwithin", distance=reach)
        p = p + lo
        if names is not None:
            ok = R["street"][r] == names[p]
            p, r = p[ok], r[ok]
        along = shapely.line_locate_point(R["g"][r], pts[p])
        d = shapely.distance(pts[p], R["g"][r])
        d = d + np.where(left_of(R["g"][r], along, xy[p]) == R["side"][r], 0.0, 1e6)
        ok = d < 1e5
        p, r, d, along = p[ok], r[ok], d[ok], along[ok]
        o = np.lexsort((d, p))
        p, r, d, along = p[o], r[o], d[o], along[o]
        first = np.flatnonzero(np.diff(p, prepend=-1))
        best[p[first]], score[p[first]] = r[first], d[first]
        at[p[first]] = along[first] / np.maximum(shapely.length(R["g"][r[first]]), 1.0)
    return best, at, score


def estimate(book, R):
    """An address for every building without one, from where it stands along its block."""
    B = book.B
    tree = shapely.STRtree(R["g"])
    todo = np.flatnonzero(~book.has() & ~B.outbuilding)
    side, at, dist = pick_side(R, tree, B.xy[todo], 150.0)
    far = np.flatnonzero(side < 0)
    s2, a2, d2 = pick_side(R, tree, B.xy[todo[far]], 700.0)
    side[far], at[far], dist[far] = s2, a2, d2
    # What stands behind a bigger building on the same lot is its garage or shed.
    small = np.flatnonzero((B.area[todo] < 110.0) & (side >= 0))
    house = np.flatnonzero(~B.outbuilding & (B.area > 60.0))
    ht = shapely.STRtree(shapely.points(B.xy[house]))
    p, h = ht.query(shapely.points(B.xy[todo[small]]), predicate="dwithin", distance=32.0)
    bigger = B.area[house[h]] > B.area[todo[small[p]]] * 1.25
    p, h = p[bigger], h[bigger]
    line = R["g"][side[small[p]]]
    closer = shapely.distance(shapely.points(B.xy[house[h]]), line) < dist[small[p]] - 6.0
    behind = np.zeros(len(todo), bool)
    behind[small[p[closer]]] = True
    ok = (side >= 0) & ~behind
    log(f"{len(todo)} buildings without an address: {behind.sum()} stand behind another, {(side < 0).sum()} are far from any street with numbers")
    # Real numbers on the same side of the same block say more than its range.
    real = [r for r in book.rows if r[0] >= 0]
    rs, ra, _ = pick_side(R, tree, np.array([(r[5], r[6]) for r in real]).reshape(-1, 2), 200.0, np.array([r[3] for r in real], object))
    anchors = collections.defaultdict(list)
    for r, s, t in zip(real, rs.tolist(), ra.tolist()):
        if s >= 0 and min(R["a"][s], R["b"][s]) <= r[1] <= max(R["a"][s], R["b"][s]) and r[1] % 2 == R["a"][s] % 2:
            anchors[s].append((t, r[1]))
    used = collections.defaultdict(set)
    for r in book.rows:
        used[r[3], r[4]].add(r[1])
    by_side = collections.defaultdict(list)
    for k in np.flatnonzero(ok):
        by_side[int(side[k])].append((float(at[k]), int(todo[k])))
    n = 0
    for s, items in by_side.items():
        a, b = int(R["a"][s]), int(R["b"][s])
        up = b >= a
        curve = {0.0: a, 1.0: b}
        last = None
        for t, v in sorted(anchors.get(s, [])):
            if last is None or (v > last) == up and v != last:
                curve[min(max(t, 0.001), 0.999)] = v
                last = v
        ts = sorted(curve)
        both = a % 2 == b % 2
        taken = used[R["street"][s], R["zip"][s]]
        lo, hi = min(a, b), max(a, b)
        for t, bld in sorted(items):
            v = float(np.interp(t, ts, [curve[q] for q in ts]))
            v = a + 2 * round((v - a) / 2) if both else round(v)
            step = 2 if both else 1
            found = None
            for e in range(0, 60):
                for w in (v + e * step, v - e * step):
                    if lo <= w <= hi and w not in taken:
                        found = w
                        break
                if found is not None:
                    break
            if found is None:
                # The block has more buildings than numbers.
                found = v
                while found in taken:
                    found += step
            taken.add(found)
            book.add(bld, (found, ""), R["street"][s], R["zip"][s], B.xy[bld], ESTIMATED)
            n += 1
    log(n, "addresses estimated from the range of their block")


def check(book, R, every=20):
    """How good are estimates? Estimate buildings whose address is known, as if no address near them was."""
    B = book.B
    rows = [r for r in book.rows if r[0] >= 0][::every]
    xy = B.xy[[r[0] for r in rows]]
    side, at, _ = pick_side(R, shapely.STRtree(R["g"]), xy, 150.0)
    ok = side >= 0
    same = np.array([bool(o) and R["street"][s].lower() == r[3].lower() for r, s, o in zip(rows, side, ok)])
    v = R["a"][side] + (R["b"][side] - R["a"][side]) * at
    off = np.abs(v - np.array([r[1] for r in rows]))[same]
    log(f"check: {len(rows)} known addresses, {same.mean():.0%} on the street the estimate gives; there the number is off by {np.median(off):.0f} (half of them), {np.percentile(off, 80):.0f} (80%)")


# ---------------------------------------------------------------- ZIP codes and cities

def fill_zips(book):
    """Addresses without a ZIP code get the one of the nearest address that has one."""
    from scipy.spatial import cKDTree

    have = [r for r in book.rows if r[4]]
    lack = [k for k, r in enumerate(book.rows) if not r[4]]
    if not lack or not have:
        return
    tree = cKDTree(np.array([(r[5], r[6]) for r in have]))
    _, near = tree.query(np.array([(book.rows[k][5], book.rows[k][6]) for k in lack]))
    for k, q in zip(lack, near):
        r = book.rows[k]
        book.rows[k] = r[:4] + (have[q][4],) + r[5:]
    log(len(lack), "ZIP codes filled in from the neighbors")


def cities(all_points):
    """What people call the place of each ZIP code: the most common name, then others that are in use."""
    votes = collections.defaultdict(collections.Counter)
    for P in all_points:
        for z, c in zip(P.zip, P.city):
            if z and c and re.match(r"^[A-Za-z .'-]{3,30}$", c) and c.upper() not in ("MI", "MICHIGAN"):
                votes[z][re.sub(r"\bSt\b\.?", "Saint", re.sub(r"\s+(Twp|Township|Charter Township)\.?$", "", c, flags=re.I))] += 1
    return {z: [c for c, n in v.most_common(6) if n >= max(3, 0.03 * v.total()) or c == v.most_common(1)[0][0]] for z, v in votes.items()}


# ---------------------------------------------------------------- files for the game

def varint(v):
    out = bytearray()
    while v > 127:
        out.append(v & 127 | 128)
        v >>= 7
    out.append(v)
    return bytes(out)


def pack_tile(rows) -> bytes:
    """One tile. Whole numbers are 7 bits a byte, lowest first, the top bit says that more follow.

      number of streets, then for each: its line in streets.gz (from the one before it), number of bytes that follow,
      then addresses in the order of their numbers: the number (from the one before it),
      3 bytes: 12 bits east and 12 bits south in 1/4 m from the tile's north-west corner (in the building),
      1 byte: 1 estimated, 2 no building there on the map, 8 another address of a
      building whose number is a different one, 4 has a suffix: 1 byte length, ASCII
    """
    by = collections.defaultdict(list)
    for r in rows:
        by[r[0]].append(r[1:])
    out, last = [varint(len(by))], 0
    for street in sorted(by):
        body, n = [], 0
        for num, suf, u, v, flags in sorted(by[street]):
            p = min(max(int(u * 4), 0), 3999) | min(max(int(v * 4), 0), 3999) << 12
            body.append(varint(num - n) + p.to_bytes(3, "little") + bytes([flags | (SUFFIX if suf else 0)]))
            if suf:
                body.append(bytes([len(suf)]) + suf.encode("ascii"))
            n = num
        body = b"".join(body)
        out.append(varint(street - last) + varint(len(body)) + body)
        last = street
    return b"".join(out)


def write(book, city, out: Path):
    """streets.gz: a line "name|ZIP|tiles" per street, in ABC order, the tiles as i_j; after an empty line "ZIP|city|other
    names" per ZIP code. {ri}_{rj}.bin per region, gzipped: "MIA1", uint16 tiles, then for each uint8 i, uint8 j in the
    region, uint32 offset of its data (pack_tile)."""
    tiles = collections.defaultdict(set)
    for r in book.rows:
        tiles[r[3], r[4]].add((int(r[5] // TILE), int(r[6] // TILE)))
    names = sorted(tiles, key=lambda s: f"{s[0]}|{s[1]}".lower())      # as the game sorts text
    line = {s: k for k, s in enumerate(names)}
    by = collections.defaultdict(list)
    for _, num, suf, street, zp, x, y, flags in book.rows:
        i, j = int(x // TILE), int(y // TILE)
        by[i, j].append((line[street, zp], num, suf, x - i * TILE, (j + 1) * TILE - y, flags))
    regions = collections.defaultdict(list)
    for (i, j), rows in sorted(by.items()):
        regions[i // REGION, j // REGION].append((i % REGION, j % REGION, pack_tile(rows)))
    out.mkdir(parents=True, exist_ok=True)
    for old in list(out.glob("*.bin")) + list(out.glob("*.gz")):
        old.unlink()
    total = 0
    for (ri, rj), items in regions.items():
        at = 6 + 6 * len(items)
        head = [b"MIA1", struct.pack("<H", len(items))]
        for i, j, data in items:
            head.append(struct.pack("<BBI", i, j, at))
            at += len(data)
        blob = gzip.compress(b"".join(head + [d for _, _, d in items]), 9, mtime=0)
        (out / f"{ri}_{rj}.bin").write_bytes(blob)
        total += len(blob)
    text = "".join(f"{n}|{z}|{','.join(f'{i}_{j}' for i, j in sorted(tiles[n, z]))}\n" for n, z in names)
    text += "\n" + "".join(f"{z}|{'|'.join(c)}\n" for z, c in sorted(city.items()))
    blob = gzip.compress(text.encode("ascii", "ignore"), 9, mtime=0)
    (out / "streets.gz").write_bytes(blob)
    log(f"{len(book.rows)} addresses, {len(names)} streets, {len(regions) + 1} files, {(total + len(blob)) / 1e6:.1f} MB")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--osm", type=Path)
    ap.add_argument("--tiger", type=Path)
    ap.add_argument("--points", type=Path, nargs="*", default=[], help="more address points: parquet with number, street, zip, city, lon, lat")
    ap.add_argument("--check", action="store_true", help="also say how far estimates are from real addresses")
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    inside = sources.michigan_boundary(to_meters).buffer(200.0).simplify(50.0)
    shapely.prepare(inside)
    B = Buildings(overture(a.cache, "buildings", "building", ["id", "geometry", "class", "subtype"]), inside)
    log(f"{len(B.g)} buildings, {B.outbuilding.sum()} garages, sheds and the like")
    book = Book(B)
    R = read_ranges(a.tiger) if a.tiger else None
    county = [clean(county_points(a.cache), inside), clean(detroit_lots(a.cache), inside)]
    if R:
        street_kinds(county[1], R)
    for f in a.points:
        t = pq.read_table(f)
        xy = np.column_stack(TO_M.transform(t["lon"].to_numpy(), t["lat"].to_numpy()))
        county.append(clean(Points(f.stem, *(t[c].to_pylist() for c in ("number", "street", "zip", "city")), xy), inside))
    osm = clean(osm_points(a.osm), inside) if a.osm else None
    places = clean(place_points(a.cache), inside)
    for P in county:
        match(book, P, 60.0, False, True)
    if osm:
        match(book, osm, 30.0, True, True)
    match(book, places, 8.0, True, False)
    fill_zips(book)
    if a.check:
        check(book, R)
    if R:
        estimate(book, R)
        fill_zips(book)
    n = np.zeros(len(B.g), np.int8)
    for r in book.rows:
        if r[0] >= 0:
            n[r[0]] = 2 if not r[7] & ESTIMATED else max(n[r[0]], 1)
    main_ = ~B.outbuilding
    log(f"of {main_.sum()} buildings that can have one: {(n[main_] == 2).mean():.1%} real, {(n[main_] == 1).mean():.1%} estimated, {(n[main_] == 0).mean():.1%} none")
    write(book, cities(county + ([osm] if osm else []) + [places]), a.out)


if __name__ == "__main__":
    main()
