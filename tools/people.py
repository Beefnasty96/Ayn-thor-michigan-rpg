#!/usr/bin/env python3
"""Where the people of Michigan are: all of them, one by one. In the game each of them is a zombie.

  * How many live in every city, village and township: the Census Bureau's estimates for July 1, 2025 (sub-est2025).
  * Where in it: the 2020 census of every block (P.L. 94-171), brought up to 2025 with its town. Of each block: households,
    how many homes stand empty, and who lives in dormitories, prisons, nursing homes and barracks.
  * In which buildings of the block: Overture Maps, one household in a house, more in what is bigger.
  * Who is at work, in a shop or in a hospital: a part (CAUGHT) of the people who work in that city or township
    (American Community Survey 2020-2024, table B08604) are not at home but in its other buildings, by their floor and use.
    They are its own people, so that every city, village, township and county keeps exactly the number it has.

Writes to game/data/people: places.json (cities, villages and townships with their people) and one {ri}_{rj}.bin per
32 km region, see pack(). The numbers in the files add up to the state's population, which is checked.

  python3 tools/people.py --cache cache/ --out game/data/people        a few minutes, 1.3 GB of downloads the first time
"""
from __future__ import annotations

import argparse
import collections
import csv
import gzip
import io
import json
import multiprocessing as mp
import re
import struct
import sys
import time
import urllib.request
import zipfile
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.parquet as pq
import pyogrio
import shapely
from pyproj import Transformer
from rasterio.features import rasterize
from rasterio.transform import from_origin

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402

CENSUS = "https://www2.census.gov/"
FILES = {
    "estimates.csv": "programs-surveys/popest/datasets/2020-2025/cities/totals/sub-est2025_26.csv",
    "pl.zip": "programs-surveys/decennial/2020/data/01-Redistricting_File--PL_94-171/Michigan/mi2020.pl.zip",
    "blocks.zip": "geo/tiger/TIGER2020PL/STATE/26_MICHIGAN/26/tl_2020_26_tabblock20.zip",
    "workers.dat": "programs-surveys/acs/summary_file/2024/table-based-SF/data/5YRData/acsdt5y2024-b08604.dat",
}
YEAR = "POPESTIMATE2025"
BBOX = (-90.45, 41.69, -82.4, 48.3)
TILE, CELL, REGION = 1000, 50, 32
PER = TILE // CELL                   # cells along one side of a tile
CAUGHT = 0.25                        # of the people who work in a place: so many were there when it happened
CAUGHT_MOST = 0.45                   # but at most so many of a town's own people
HOME = 95.0                          # square meters of floor for each apartment, with its part of the halls
NOWHERE = 65535

HOUSES = {"house", "detached", "semidetached_house", "bungalow", "terrace", "cabin", "farm", "static_caravan", "houseboat"}
FLATS = {"apartments", "dormitory"}
NOBODY = {"garage", "garages", "carport", "shed", "hut", "allotment_house", "barn", "stable", "cowshed", "sty", "chicken_coop",
          "farm_auxiliary", "greenhouse", "glasshouse", "silo", "storage_tank", "tank", "bunker", "transformer_tower", "water_tower",
          "roof", "bridge", "grandstand", "service", "agricultural", "outbuilding"}
# People at a time on 100 square meters of floor. Rough: offices are fuller than warehouses.
FULL = {"office": 3.0, "hospital": 3.5, "clinic": 2.5, "restaurant": 4.0, "store": 1.5, "school": 1.0, "church": 0.4, "warehouse": 0.5,
        "hotel": 0.8, "police": 2.0, "flats": 0.05, "": 0.8}
OF_CLASS = {"retail": "store", "supermarket": "store", "kiosk": "store", "commercial": "", "industrial": "warehouse", "warehouse": "warehouse",
            "manufacture": "warehouse", "factory": "warehouse", "hangar": "warehouse", "office": "office", "school": "school",
            "kindergarten": "school", "college": "school", "university": "school", "education": "school", "hospital": "hospital",
            "medical": "clinic", "clinic": "clinic", "church": "church", "chapel": "church", "cathedral": "church", "religious": "church",
            "mosque": "church", "temple": "church", "synagogue": "church", "hotel": "hotel", "police": "police", "prison": "prison",
            "civic": "office", "government": "office", "public": "office", "post_office": "office", "courthouse": "office", "townhall": "office"}
# What the listings in a building say about it, most telling first.
OF_LISTING = [("prison", r"jail|prison|correction"), ("nursing", r"senior_care|nursing|assisted_living|hospice|retirement|memory_care"),
              ("dorm", r"dormitor|student_housing|fraternity|sorority"), ("hospital", r"hospital(?!ity)"),
              ("school", r"school|college|university|education|campus"), ("flats", r"apartment|condominium|senior_living|housing"),
              ("hotel", r"hotel|motel|inn$|lodging|resort"), ("restaurant", r"restaurant|food|pizza|cafe|coffee|bar$|pub$|brewery"),
              ("store", r"store|shop|market|retail|dealer|pharmacy|gas_station|grocery|mall|boutique"),
              ("clinic", r"clinic|dental|dentist|medical|health|doctor|veterinar"), ("church", r"church|worship|religious|mosque|synagogue|temple"),
              ("warehouse", r"warehouse|storage|manufactur|industrial|wholesal|supplier|distribut|factory"), ("office", r".")]
T0 = time.time()


def log(*a):
    print(f"[{time.time() - T0:6.1f}s]", *a, flush=True)


# ---------------------------------------------------------------- source data

def fetch(cache: Path):
    cache.mkdir(parents=True, exist_ok=True)
    for name, url in FILES.items():
        path = cache / ("people_" + name)
        if not path.exists():
            part = path.with_suffix(".part")
            with urllib.request.urlopen(CENSUS + url, timeout=300) as r, open(part, "wb") as f:
                while b := r.read(1 << 20):
                    f.write(b)
            part.rename(path)
            log(name, "downloaded")
    lon0, lat0, lon1, lat1 = BBOX
    f = ((pc.field("bbox", "xmin") < lon1) & (pc.field("bbox", "xmax") > lon0) & (pc.field("bbox", "ymin") < lat1) & (pc.field("bbox", "ymax") > lat0))
    for theme, typ, columns in (("places", "place", ["geometry", "basic_category", "confidence"]),
                                ("buildings", "building", ["geometry", "height", "num_floors", "class", "subtype"])):
        path = cache / f"people_{typ}_{sources.OVERTURE_RELEASE}.parquet"
        if path.exists():
            continue
        d = ds.dataset(f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}/theme={theme}/type={typ}/", filesystem=sources._s3(), format="parquet")
        part, out = path.with_suffix(".part"), None
        for b in d.to_batches(columns=columns, filter=f):
            if b.num_rows:
                out = out or pq.ParquetWriter(part, b.schema, compression="zstd")
                out.write_batch(b)
        out.close()
        part.rename(path)
        log(typ, "downloaded")


def read_places(path):
    """The cities, villages and what is left of the townships: {(county, township or city, village or ""): [name, kind, people]}.
    Also the people of each county and of the state."""
    whole, parts, counties, state = {}, {}, {}, 0
    for r in csv.DictReader(open(path, encoding="latin1")):
        n, co, sub, pl = int(r[YEAR]), r["COUNTY"], r["COUSUB"], r["PLACE"]
        if r["SUMLEV"] == "040":
            state = n
        elif r["SUMLEV"] == "050":
            counties[co] = [r["NAME"].removesuffix(" County"), n]
        elif r["SUMLEV"] == "061":
            whole[co, sub] = (r["NAME"], n)
        elif r["SUMLEV"] == "071":
            parts[co, sub, "" if pl in ("99990", "00000") else pl] = (r["NAME"], n)
    split = {k[:2] for k in parts}
    out = {(co, sub, ""): v for (co, sub), v in whole.items() if (co, sub) not in split} | parts
    for k, (name, n) in out.items():
        name = re.sub(r"\s*\(pt\.\)$", "", name).removeprefix("Balance of ")
        m = re.match(r"^(.*?) (charter township|township|city|village)$", name)
        out[k] = [m[1], m[2], n] if m else [name, "", n]
    assert sum(v[2] for v in out.values()) == state == sum(v[1] for v in counties.values()), "the estimates don't add up"
    return out, counties, state


def read_blocks(cache, places):
    """Every block: which of `places` it is in, who lives there in 2020, how many homes, and its outline in map meters."""
    z = zipfile.ZipFile(cache / "people_pl.zip")
    line = lambda name: (r.rstrip("\n").split("|") for r in io.TextIOWrapper(z.open(name), "latin1"))
    geo = [g for g in line("migeo2020.pl") if g[2] == "750"]
    want = {g[7]: k for k, g in enumerate(geo)}
    n = len(geo)
    B = dict(pop=np.zeros(n, int), homes=np.zeros(n, int), lived=np.zeros(n, int), prison=np.zeros(n, int), nursing=np.zeros(n, int),
             dorm=np.zeros(n, int), other=np.zeros(n, int))
    for r in line("mi000032020.pl"):                       # table P5: who doesn't live in a household
        k = want.get(r[4])
        if k is not None:
            v = [int(x) for x in r[5:15]]
            B["prison"][k], B["nursing"][k], B["dorm"][k], B["other"][k] = v[2] + v[3], v[4], v[7], v[5] + v[8] + v[9]
    for r in line("mi000022020.pl"):                       # table H1 is at its end
        k = want.get(r[4])
        if k is not None:
            B["homes"][k], B["lived"][k] = int(r[-3]), int(r[-2])
    B["pop"][:] = [int(g[90]) for g in geo]
    ids = list(places)
    index = {k: q for q, k in enumerate(ids)}
    lost = collections.Counter()
    at = np.full(n, -1)
    for k, g in enumerate(geo):
        key = (g[14], g[17], g[29] if g[29] != "99999" else "")
        # A place without a government of its own ("census designated") belongs to its township.
        q = index.get(key, index.get((g[14], g[17], ""), -1))
        if q < 0:
            lost[key[:2]] += int(g[90])
        at[k] = q
    B["place"] = at
    # Land that changed its township or was annexed since 2020 has no block of its own: its few people go with the rest of the place.
    have = set(at.tolist())
    for q, k in enumerate(ids):
        if q in have or places[k][2] == 0:
            continue
        near = [o for o in ids if index[o] in have and o[0] == k[0] and (k[2] and o[2] == k[2] or o[1] == k[1])]
        to_ = max(near, key=lambda o: (o[2] == k[2] != "", places[o][2]))
        log(f"no block: {places[k]} in {k}, with {places[to_]}")
        places[to_][2] += places[k][2]
        places[k][2] = 0
    log(f"{n} blocks, {B['pop'].sum()} people in 2020; not in any place: {sum(lost.values())} people {dict(lost.most_common(4))}")
    meta, _, wkb, col = pyogrio.raw.read(f"/vsizip/{(cache / 'people_blocks.zip').resolve()}", columns=["GEOID20"])
    order = {g: k for k, g in enumerate(col[0])}
    g = shapely.from_wkb(wkb[[order[r[9]] for r in geo]])
    to = Transformer.from_crs("EPSG:4269", "EPSG:3078", always_xy=True)
    B["g"] = shapely.make_valid(shapely.transform(g, lambda c: np.column_stack(to.transform(c[:, 0], c[:, 1]))))
    return B, ids


# ---------------------------------------------------------------- buildings

_blocks = _tree = _listed = _listed_tree = None


def _batch(job):
    """The buildings of some row groups that stand in Michigan: [block, x, y, area, floors, use]."""
    path, groups = job
    to = Transformer.from_crs("EPSG:4326", "EPSG:3078", always_xy=True)
    out = []
    f = pq.ParquetFile(path)
    for group in groups:
        b = f.read_row_group(group)
        g = shapely.from_wkb(b["geometry"].to_numpy())
        box = shapely.bounds(g)
        x, y = to.transform((box[:, 0] + box[:, 2]) / 2, (box[:, 1] + box[:, 3]) / 2)
        p, q = _tree.query(shapely.points(x, y), predicate="intersects")
        block = np.full(len(g), -1)
        block[p] = q
        k = np.flatnonzero(block >= 0)
        if not len(k):
            continue
        m = shapely.transform(g[k], lambda c: np.column_stack(to.transform(c[:, 0], c[:, 1])))
        area = shapely.area(m)
        c = shapely.get_coordinates(shapely.centroid(m))
        cls = pc.coalesce(b["class"], b["subtype"], "").to_numpy()[k]
        high = np.nan_to_num(b["height"].to_numpy().astype(float)[k])
        floors = np.nan_to_num(b["num_floors"].to_numpy().astype(float)[k])
        a, l = _listed_tree.query(m, predicate="contains")
        said = np.full(len(k), 99)
        np.minimum.at(said, a, _listed[l])
        use = np.array([_use(cl, OF_LISTING[s][0] if s < 99 else "", ar, hi or fl * 3.2) for cl, s, ar, hi, fl in zip(cls, said, area, high, floors)], "U10")
        floors = np.where(floors > 0, floors, np.where(high > 0, np.maximum(np.floor(high / 3.4), 1), np.where(use == "flats", 2, 1)))
        out.append((block[k], c[:, 0], c[:, 1], area, floors, use))
    return [np.concatenate(v) for v in zip(*out)] if out else None


def _use(cls, said, area, high):
    """What a building is used for; "home", "flats", "none" or one of FULL. As the game decides it (building_kinds.gd), roughly."""
    if cls in HOUSES:
        return "home"
    if cls in NOBODY or area < 14.0:
        return "none"
    if cls in FLATS:
        return "dorm" if cls == "dormitory" or said == "dorm" else "flats"
    if said:
        return said
    if cls == "residential":
        return "home" if area < 300.0 else "flats"
    if cls in OF_CLASS:
        return OF_CLASS[cls]
    if cls == "":
        return "none" if area < 45.0 else "home" if area < 260.0 else ("flats" if high >= 7.5 else "") if area < 1200.0 else "office" if high >= 9.0 else "warehouse"
    return ""


def read_buildings(cache, blocks):
    global _tree, _listed, _listed_tree
    _tree = shapely.STRtree(blocks)
    t = pq.read_table(cache / f"people_place_{sources.OVERTURE_RELEASE}.parquet")
    t = t.filter(pc.greater(pc.field("confidence"), 0.35))
    cat = t["basic_category"].to_pylist()
    rules = [re.compile(r) for _, r in OF_LISTING]
    kind = {c: next(k for k, r in enumerate(rules) if r.search(c)) for c in set(cat) if c}
    keep = np.array([bool(c) for c in cat])
    g = shapely.from_wkb(t["geometry"].to_numpy())[keep]
    to = Transformer.from_crs("EPSG:4326", "EPSG:3078", always_xy=True)
    _listed = np.array([kind[c] for c in cat if c])
    _listed_tree = shapely.STRtree(shapely.points(*to.transform(shapely.get_x(g), shapely.get_y(g))))
    path = cache / f"people_building_{sources.OVERTURE_RELEASE}.parquet"
    n = pq.ParquetFile(path).num_row_groups
    with mp.get_context("fork").Pool() as pool:
        got = [r for r in pool.imap_unordered(_batch, [(path, range(k, min(k + 8, n))) for k in range(0, n, 8)]) if r is not None]
    block, x, y, area, floors, use = (np.concatenate(v) for v in zip(*got))
    o = np.lexsort((y, x, block))                          # always the same order, whoever was finished first
    log(len(o), "buildings in Michigan:", dict(collections.Counter(use.tolist()).most_common()))
    return dict(block=block[o], xy=np.column_stack([x, y])[o], area=area[o], floors=floors[o], use=use[o])


# ---------------------------------------------------------------- everybody in their place

def share(total, weights):
    """Whole numbers in proportion to the weights that add up to the total."""
    w = np.asarray(weights, float)
    if total <= 0 or w.sum() <= 0:
        return np.zeros(len(w), int)
    exact = total * w / w.sum()
    out = np.floor(exact).astype(int)
    rest = total - out.sum()
    if rest > 0:
        out[np.argsort(out - exact, kind="stable")[:rest]] += 1
    return out


def bring_up_to_date(B, ids, places):
    """The people of each block in 2025: every place gets the number it has now."""
    now = {k: np.zeros(len(B["pop"]), int) for k in ("house", "prison", "nursing", "dorm", "other")}
    order = np.argsort(B["place"], kind="stable")
    cut = np.searchsorted(B["place"][order], np.arange(len(ids) + 1))
    for q, key in enumerate(ids):
        k = order[cut[q]:cut[q + 1]]
        n = places[key][2]
        if n == 0:
            continue
        assert len(k), f"no block in {key} {places[key]}"
        groups = [B[g][k] for g in ("prison", "nursing", "dorm", "other")]
        all_ = np.concatenate([np.maximum(B["pop"][k] - sum(groups), 0)] + groups)
        if all_.sum() == 0:
            all_[:len(k)] = np.maximum(B["homes"][k], 0) if B["homes"][k].any() else 1
        got = share(n, all_)
        for g, part in zip(now, np.split(got, 5)):
            now[g][k] = part
    log("in 2025:", {g: int(v.sum()) for g, v in now.items()})
    return now


def inside(g, n, rng):
    """n places in an outline."""
    x0, y0, x1, y1 = shapely.bounds(g)
    shapely.prepare(g)
    out = np.empty((0, 2))
    for _ in range(30):
        p = rng.uniform((x0, y0), (x1, y1), (max(n * 4, 16), 2))
        out = np.vstack([out, p[shapely.contains_xy(g, p[:, 0], p[:, 1])]])
        if len(out) >= n:
            return out[:n]
    c = shapely.get_coordinates(shapely.point_on_surface(g))
    return np.repeat(c, n, 0)


def settle(B, now, H, rng):
    """How many live in each building, and where those are whose block has none on the map: (people, [x, y] of the others)."""
    floor = H["area"] * H["floors"]
    people = np.zeros(len(floor), int)
    use = H["use"]
    cut = np.searchsorted(H["block"], np.arange(len(B["pop"]) + 1))
    is_home, is_flats, is_none = use == "home", np.isin(use, ["flats", "dorm"]), use == "none"
    places_for = {"prison": np.isin(use, ["prison", "police"]), "nursing": use == "nursing", "dorm": use == "dorm", "other": np.isin(use, ["hospital", "nursing", "church"])}
    open_ = []
    empty = 0
    for b in np.flatnonzero(sum(now.values())):
        k = np.arange(cut[b], cut[b + 1])
        big = k[~is_none[k]]
        # Those who don't live in a household: in a building of that kind, or in the largest ones that are no houses.
        for g, right in places_for.items():
            n = now[g][b]
            if n == 0:
                continue
            c = big[right[big]]
            if not len(c):
                c = big[~is_home[big]]
                c = c[np.argsort(-floor[c], kind="stable")[:4]]
            if not len(c):
                c = big
            if len(c):
                people[c] += share(n, floor[c])
            else:
                open_.append(inside(B["g"][b], n, rng))
        n = now["house"][b]
        if n == 0:
            continue
        houses, flats = k[is_home[k]], k[is_flats[k]]
        if not len(houses) and not len(flats):
            c = big if len(big) else k
            if not len(c):
                open_.append(inside(B["g"][b], n, rng))
                continue
            flats = c                                      # they live over the shop, or the map doesn't know better
        # One home in each house, the others where there is most floor.
        homes = max(int(B["homes"][b]), 1)
        most = np.concatenate([np.ones(len(houses), int), np.maximum(np.round(floor[flats] / HOME), 1).astype(int)])
        more = homes - most.sum()
        if more > 0:
            most += share(more, np.concatenate([floor[houses] * 0.15 if len(flats) else floor[houses], floor[flats]]))
        c = np.concatenate([houses, flats])
        unit = np.repeat(np.arange(len(c)), most)
        lived = int(round(B["lived"][b] * max(n / max(B["pop"][b] - B["prison"][b] - B["nursing"][b] - B["dorm"][b] - B["other"][b], 1), 0.0)))
        lived = min(max(lived, (n + 6) // 7), n, len(unit))
        lived = max(lived, 1)
        empty += len(unit) - lived
        full = rng.choice(unit, lived, replace=False) if lived < len(unit) else unit
        size = 1 + rng.multinomial(n - lived, np.full(lived, 1.0 / lived))
        np.add.at(people, c[full], size)
    log(f"{people.sum()} live in {np.count_nonzero(people)} buildings, {sum(map(len, open_))} where the map has none; {empty} homes are empty")
    return people, np.concatenate(open_) if open_ else np.empty((0, 2))


def go_to_work(H, B, ids, places, people, workers, rng):
    """Some of each place's people are in its shops, offices, plants and hospitals: how many in each building."""
    away = np.zeros(len(people), int)
    place = B["place"][H["block"]]
    use = H["use"]
    room = H["area"] * np.minimum(H["floors"], 60) / 100.0 * np.array([FULL.get(u, 0.0) for u in use])
    for u, like in (("nursing", "clinic"), ("prison", "police")):
        room[use == u] = H["area"][use == u] * H["floors"][use == u] / 100.0 * FULL[like]
    order = np.argsort(place, kind="stable")
    cut = np.searchsorted(place[order], np.arange(len(ids) + 1))
    rooms = np.array([room[order[cut[q]:cut[q + 1]]].sum() for q in range(len(ids))])
    whole = collections.defaultdict(float)
    for q, key in enumerate(ids):
        whole[key[:2]] += rooms[q]
    settled = np.isin(use, ["home", "flats"])              # whoever lives in a prison or nursing home stays there
    for q, key in enumerate(ids):
        k = order[cut[q]:cut[q + 1]]
        if rooms[q] <= 0:
            continue
        own = np.where(settled[k], people[k], 0)
        n = min(CAUGHT * workers.get(key[:2], 0) * rooms[q] / whole[key[:2]], CAUGHT_MOST * places[key][2], own.sum())
        n = int(n)
        if n == 0:
            continue
        gone = rng.multivariate_hypergeometric(own, n)
        people[k] -= gone
        away[k] += share(n, room[k] * rng.uniform(0.5, 1.5, len(k)))
    log(f"{away.sum()} of them are at work or in a shop, in {np.count_nonzero(away)} buildings")
    return away


def read_workers(path):
    out = {}
    for l in open(path):
        if l.startswith("0600000US26"):
            g, n, _ = l.split("|")
            out[g[11:14], g[14:19]] = int(n)
    return out


# ---------------------------------------------------------------- files for the game

def varint(v):
    out = bytearray()
    while v > 127:
        out.append(v & 127 | 128)
        v >>= 7
    out.append(v)
    return bytes(out)


def pack(places_here, tiles) -> bytes:
    """One region: "PPL1", number of places and each one's line in places.json (uint16), 1024 offsets (uint32, 0: nobody and
    nothing) of the tiles, row by row from the south-west, then for each tile
      1 byte      which of the region's places it is in, 255: none, 254: several, then 400 bytes, one per cell of 50 m, row 0 north
      twice       (at home, and at work or in a shop) the people in each of the 400 cells: 7 bits a byte, lowest first, the top bit
                  says that more follow. A 0 is followed by how many more cells have nobody."""
    head = b"PPL1" + struct.pack("<H", len(places_here)) + b"".join(struct.pack("<H", p) for p in places_here)
    body, at, start = [], [], len(head) + 4 * REGION * REGION
    for t in tiles:
        at.append(start if t else 0)
        body.append(t)
        start += len(t)
    return gzip.compress(head + struct.pack(f"<{REGION * REGION}I", *at) + b"".join(body), 9, mtime=0)


def runs(cells):
    out, k = bytearray(), 0
    cells = cells.tolist()
    while k < len(cells):
        if cells[k]:
            out += varint(cells[k])
            k += 1
            continue
        n = k
        while n < len(cells) and not cells[n]:
            n += 1
        out += b"\0" + varint(n - k - 1)
        k = n
    return bytes(out)


def write(out: Path, B, ids, layers):
    """`layers`: [(xy, people)] at home and elsewhere."""
    out.mkdir(parents=True, exist_ok=True)
    for f in out.glob("*.bin"):
        f.unlink()
    side = REGION * PER
    grids = []
    for xy, n in layers:
        c = np.floor(xy / CELL).astype(int)
        key, back = np.unique(c[:, 0] * 100000 + c[:, 1], return_inverse=True)
        grids.append((key // 100000, key % 100000, np.bincount(back, n).astype(int)))
    box = shapely.bounds(B["g"])
    tree = shapely.STRtree(B["g"])
    total = size = 0
    for ri in range(int(box[:, 0].min() // (REGION * TILE)), int(box[:, 2].max() // (REGION * TILE)) + 1):
        for rj in range(int(box[:, 1].min() // (REGION * TILE)), int(box[:, 3].max() // (REGION * TILE)) + 1):
            x0, y0 = ri * REGION * TILE, rj * REGION * TILE
            k = tree.query(shapely.box(x0, y0, x0 + REGION * TILE, y0 + REGION * TILE))
            k = k[B["place"][k] >= 0]
            if not len(k):
                continue
            place = rasterize(zip(B["g"][k], B["place"][k].tolist()), (side, side), fill=NOWHERE, dtype="uint16",
                              transform=from_origin(x0, y0 + REGION * TILE, CELL, CELL))
            here = [int(p) for p in np.unique(place) if p != NOWHERE]
            local = np.full(65536, 255, np.uint8)
            local[here] = np.arange(len(here))
            assert len(here) < 254
            where = local[place]
            count = []
            for cx, cy, n in grids:
                g = np.zeros((side, side), int)
                m = (cx // side == ri) & (cy // side == rj)
                g[side - 1 - cy[m] % side, cx[m] % side] = n[m]
                count.append(g)
            tiles = []
            for tj in range(REGION):
                for ti in range(REGION):
                    cut = np.s_[(REGION - 1 - tj) * PER:(REGION - tj) * PER, ti * PER:(ti + 1) * PER]
                    w = where[cut]
                    n = [g[cut].ravel() for g in count]
                    if w.min() == 255 and not n[0].any() and not n[1].any():
                        tiles.append(b"")
                        continue
                    one = w.min() == w.max()
                    tiles.append((bytes([w.flat[0]]) if one else b"\xfe" + w.tobytes()) + runs(n[0]) + runs(n[1]))
                    total += int(n[0].sum() + n[1].sum())
            data = pack(here, tiles)
            size += len(data)
            (out / f"{ri}_{rj}.bin").write_bytes(data)
    log(f"{total} people in the files, {size / 1e6:.1f} MB")
    return total


def write_places(out: Path, ids, places, counties, state):
    """places.json. The parts of a city or village in several counties or townships have the number of the first of them in common."""
    cos = sorted(counties)
    code = lambda k: k[2] or (k[1] if places[k][1] == "city" else "")
    first = {}
    for q, k in enumerate(ids):
        if code(k):
            first.setdefault(code(k), q)
    (out / "places.json").write_text(json.dumps({
        "state": state, "counties": [counties[c] for c in cos],
        "places": [places[k][:2] + [cos.index(k[0]), places[k][2], first.get(code(k), q)] for q, k in enumerate(ids)]}, separators=(",", ":")))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--cache", type=Path, default=Path("cache"))
    p.add_argument("--out", type=Path, default=Path("game/data/people"))
    a = p.parse_args()
    rng = np.random.default_rng(1)
    fetch(a.cache)
    places, counties, state = read_places(a.cache / "people_estimates.csv")
    B, ids = read_blocks(a.cache, places)
    log("outlines read")
    H = read_buildings(a.cache, B["g"])
    now = bring_up_to_date(B, ids, places)
    people, others = settle(B, now, H, rng)
    away = go_to_work(H, B, ids, places, people, read_workers(a.cache / "people_workers.dat"), rng)
    xy = np.vstack([H["xy"], others])
    n = np.concatenate([people, np.ones(len(others), int)])
    total = write(a.out, B, ids, [(xy, n), (H["xy"], away)])
    assert total == state, f"{total} people in the files, {state} in the state"
    write_places(a.out, ids, places, counties, state)
    log("done")


if __name__ == "__main__":
    main()
