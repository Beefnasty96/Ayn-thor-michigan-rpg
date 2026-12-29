#!/usr/bin/env python3
"""Which apartment buildings of Michigan are shabby, which are ordinary and which are fancy.

Every building the game takes for apartments (the rules of building_kinds.gd, applied to Overture Maps) belongs to a
complex: buildings of about the same size that stand together. A complex has one level, one look and one name. Its level comes
from the neighborhood (American Community Survey 2020-2024, by block group: rent B25064, year built B25035, household income
B19013, home value B25077, share of renters B25003), from what its listings are called ("Lofts", "Housing Commission"), from
its height, and from some luck, so that no part of town is all of one kind. No real complex is judged by name: the game gives
all of them invented names.

Writes game/data/apartments/{ri}_{rj}.json, one per 32 km region (32 map tiles): {"c": [[level, year built, number], ...],
"b": [east, south, complex, ...]}: the middle of every building in meters from the region's northwest corner.

  python3 tools/apartments.py --cache cache/ --out game/data/apartments [--report]
"""
from __future__ import annotations

import argparse
import json
import re
import sys
import time
import urllib.request
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.parquet as pq
import pyogrio
import shapely
from pyproj import Transformer
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402

CENSUS = "https://www2.census.gov/"
ACS = "programs-surveys/acs/summary_file/2024/table-based-SF/data/5YRData/acsdt5y2024-{}.dat"
OUTLINES = "geo/tiger/TIGER2024/BG/tl_2024_26_bg.zip"
TABLES = ("b25064", "b25035", "b19013", "b25077", "b25003")
BBOX = (-90.45, 41.69, -82.4, 48.3)
REGION = 32000
SHABBY, NORMAL, FANCY = 0, 1, 2
SHARE = (0.32, 0.43, 0.25)              # of all complexes

HOUSES = {"house", "detached", "semidetached_house", "bungalow", "terrace", "cabin", "farm", "static_caravan", "houseboat"}
FLATS = r"apartment|condominium|senior_living|residential|housing"
# What a complex is called says more than its street: (words, how much it moves the level).
NAMES = [(r"\b(luxur|loft|penthouse|residences|lux|reserve|the .* at |harbou?r|yacht|club|grand|signature|tower)", 0.22),
         (r"\b(condo|condominium)", 0.18),
         (r"\b(housing commission|public housing|section 8|homes? authority|co-?op|projects?)\b", -0.40),
         (r"\b(motel|efficienc|rooming|weekly)", -0.35)]
T0 = time.time()


def log(*a):
    print(f"[{time.time() - T0:6.1f}s]", *a, flush=True)


def fetch(cache: Path):
    cache.mkdir(parents=True, exist_ok=True)
    for name, url in [(t + ".dat", ACS.format(t)) for t in TABLES] + [("bg.zip", OUTLINES)]:
        if not (cache / name).exists():
            urllib.request.urlretrieve(CENSUS + url, cache / (name + ".part"))
            (cache / (name + ".part")).rename(cache / name)
            log(name, "downloaded")
    lon0, lat0, lon1, lat1 = BBOX
    f = ((pc.field("bbox", "xmin") < lon1) & (pc.field("bbox", "xmax") > lon0) & (pc.field("bbox", "ymin") < lat1) & (pc.field("bbox", "ymax") > lat0))
    for theme, typ, start, columns in (("places", "place", "apartments", ["geometry", "basic_category", "confidence", "names"]),
                                       ("buildings", "building", "people", ["geometry", "height", "num_floors", "class", "subtype"])):
        path = cache / f"{start}_{typ}_{sources.OVERTURE_RELEASE}.parquet"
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


def block_groups(cache):
    """Outlines in map meters and, for each, the five numbers (nan: not known), filled in from the block groups around."""
    _, _, wkb, col = pyogrio.raw.read(f"/vsizip/{(cache / 'bg.zip').resolve()}", columns=["GEOID"])
    to = Transformer.from_crs("EPSG:4269", "EPSG:3078", always_xy=True)
    g = shapely.make_valid(shapely.transform(shapely.from_wkb(wkb), lambda c: np.column_stack(to.transform(c[:, 0], c[:, 1]))))
    index = {i: k for k, i in enumerate(col[0])}
    v = np.full((len(g), len(TABLES)), np.nan)
    for q, t in enumerate(TABLES):
        for line in open(cache / (t + ".dat")):
            if line.startswith("1500000US26"):
                p = line.rstrip("\n").split("|")
                k = index.get(p[0][9:])
                if k is None:
                    continue
                if t == "b25003":
                    v[k, q] = float(p[5]) / max(float(p[1]), 1)
                elif float(p[1]) > 0:
                    v[k, q] = float(p[1])
    c = shapely.get_coordinates(shapely.centroid(g))
    c[~np.isfinite(c)] = 0
    for q in range(len(TABLES)):
        have = np.isfinite(v[:, q])
        _, near = cKDTree(c[have]).query(c[~have], k=5)
        v[~have, q] = np.median(v[have, q][near], axis=1)
    return g, v


def buildings(cache, land):
    """The apartment buildings: outline, middle, area, height, storeys and the names listed in them."""
    to = Transformer.from_crs("EPSG:4326", "EPSG:3078", always_xy=True)
    pt = pq.read_table(cache / f"apartments_place_{sources.OVERTURE_RELEASE}.parquet")
    cat = np.array([c or "" for c in pt["basic_category"].to_pylist()])
    name = np.array([(n or {}).get("primary") or "" for n in pt["names"].to_pylist()], object)
    flat = np.array([bool(re.search(FLATS, c)) for c in cat])
    g = shapely.from_wkb(pt["geometry"].to_numpy(zero_copy_only=False))
    spots = shapely.points(np.column_stack(to.transform(shapely.get_x(g), shapely.get_y(g))))
    tree = shapely.STRtree(spots)
    log(len(spots), "listings,", int(flat.sum()), "of them homes")
    out = defaultdict(list)
    f = pq.ParquetFile(cache / f"people_building_{sources.OVERTURE_RELEASE}.parquet")
    for q in range(f.num_row_groups):
        t = f.read_row_group(q)
        cls = np.array([c or s or "" for c, s in zip(t["class"].to_pylist(), t["subtype"].to_pylist())])
        g = shapely.transform(shapely.from_wkb(t["geometry"].to_numpy(zero_copy_only=False)), lambda c: np.column_stack(to.transform(c[:, 0], c[:, 1])))
        area = shapely.area(g)
        floors = np.nan_to_num(t["num_floors"].to_numpy(zero_copy_only=False).astype(float))
        high = np.nan_to_num(t["height"].to_numpy(zero_copy_only=False).astype(float))
        high = np.where(high > 0, high, floors * 3.2)
        maybe = (area >= 60) & ~np.isin(cls, list(HOUSES))
        maybe &= np.isin(cls, ["apartments", "dormitory", "residential", ""]) | (area >= 120)
        k = np.flatnonzero(maybe)
        b, p = tree.query(g[k], predicate="contains")
        own, other = defaultdict(list), set()
        for bi, pi in zip(k[b], p):
            if flat[pi]:
                own[bi].append(name[pi])
            elif cat[pi]:
                other.add(bi)
        for i in k:
            c = cls[i]
            yes = c in ("apartments", "dormitory") or c == "residential" and area[i] >= 300 or i in own \
                or c == "" and 260 <= area[i] < 1200 and high[i] >= 7.5 and i not in other
            if yes and land.query(shapely.centroid(g[i]), predicate="intersects").size:
                out["g"].append(g[i])
                out["area"].append(area[i])
                out["high"].append(high[i])
                out["names"].append(own.get(i, []))
    return {k: np.array(v, object) if k == "names" else np.array(v) for k, v in out.items()}


def complexes(B):
    """Which buildings belong together: alike and close, or almost the same and a little further away."""
    n = len(B["g"])
    c = shapely.get_coordinates(shapely.centroid(B["g"]))
    tree = shapely.STRtree(B["g"])
    a, b = tree.query(B["g"], predicate="dwithin", distance=70.0)
    k = a < b
    a, b = a[k], b[k]
    d = shapely.distance(B["g"][a], B["g"][b])
    r = np.maximum(B["area"][a], B["area"][b]) / np.minimum(B["area"][a], B["area"][b])
    far = np.abs(B["high"][a] - B["high"][b])
    k = (far < 6) & ((d < 25) & (r < 3.0) | (r < 1.35))
    _, label = connected_components(coo_matrix((np.ones(k.sum()), (a[k], b[k])), (n, n)), directed=False)
    return c, label


def rank(v):
    """0 for the lowest, 1 for the highest."""
    o = np.empty(len(v))
    o[np.argsort(v, kind="stable")] = np.linspace(0, 1, len(v))
    return o


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, default=Path("game/data/apartments"))
    ap.add_argument("--report", action="store_true", help="only say what comes out")
    a = ap.parse_args()
    fetch(a.cache)
    land, facts = block_groups(a.cache)
    log(len(land), "block groups")
    land_tree = shapely.STRtree(land)
    B = buildings(a.cache, land_tree)
    c, label = complexes(B)
    n = label.max() + 1
    log(len(c), "apartment buildings in", n, "complexes")
    pts = shapely.points(c)
    of = np.zeros(len(c), int)
    i, k = land_tree.query(pts, predicate="intersects")
    of[i] = k
    size = np.bincount(label)
    mean = lambda v: np.bincount(label, v) / size
    f = np.column_stack([mean(facts[of, q]) for q in range(len(TABLES))])
    rent, year, income, value, renters = f.T
    score = 0.34 * rank(rent) + 0.24 * rank(value) + 0.20 * rank(income) + 0.16 * rank(year) + 0.06 * (1 - rank(renters))
    said = np.zeros(n)
    for q, names in enumerate(B["names"]):
        for words, by in NAMES:
            if any(re.search(words, s, re.I) for s in names):
                said[label[q]] = by
    high = np.zeros(n)
    np.maximum.at(high, label, B["high"])
    at = np.column_stack([np.bincount(label, c[:, 0]) / size, np.bincount(label, c[:, 1]) / size])
    # Luck that is always the same for the same place.
    seed = np.array([int(abs(x * 7.13 + y * 3.77) * 10) % 1000003 for x, y in at])
    luck = np.array([np.random.default_rng(s).normal() for s in seed])
    score += said + 0.15 * luck + 0.10 * (high > 30)
    o = np.sort(score)
    level = (score > o[int(n * SHARE[0])]).astype(int) + (score > o[int(n * (SHARE[0] + SHARE[1]))])
    log("complexes by level:", Counter(level.tolist()), "buildings:", Counter(level[label].tolist()))
    for q in range(3):
        k = level == q
        log(["shabby", "normal", "fancy"][q], "median rent", int(np.median(rent[k])), "built", int(np.median(year[k])), "home value", int(np.median(value[k])))
    log("area of a building, 5/25/50/75/95 %:", np.percentile(B["area"], [5, 25, 50, 75, 95]).round(), "height known:", (B["high"] > 0).mean().round(2),
        "over 12 m:", (B["high"] > 12).mean().round(3), "over 24 m:", (B["high"] > 24).mean().round(3))
    for town, x, y in (("Detroit", -83.05, 42.34), ("Birmingham", -83.215, 42.547), ("Ann Arbor", -83.745, 42.28), ("Flint", -83.69, 43.01), ("Lansing", -84.55, 42.73),
                       ("Grand Rapids", -85.67, 42.96), ("Saginaw", -83.95, 43.42), ("Novi", -83.47, 42.48), ("Traverse City", -85.62, 44.76), ("Marquette", -87.40, 46.54)):
        p = Transformer.from_crs("EPSG:4326", "EPSG:3078", always_xy=True).transform(x, y)
        k = np.hypot(*(at - p).T) < 4000
        log(f"{town:14}", "complexes within 4 km:", k.sum(), "shabby, normal, fancy:", np.bincount(level[k], minlength=3))
    if a.report:
        return
    out = defaultdict(lambda: ({}, {"c": [], "b": []}))
    for q in np.lexsort((c[:, 0], c[:, 1])):
        ri, rj = int(c[q, 0] // REGION), int(c[q, 1] // REGION)
        have, r = out[ri, rj]
        l = int(label[q])
        if l not in have:
            have[l] = len(r["c"])
            r["c"].append([int(level[l]), int(round(year[l])), int(seed[l] % 100000)])
        r["b"] += [round(c[q, 0] - ri * REGION), round((rj + 1) * REGION - c[q, 1]), have[l]]
    a.out.mkdir(parents=True, exist_ok=True)
    for p in a.out.glob("*.json"):
        p.unlink()
    for (ri, rj), (_, r) in out.items():
        (a.out / f"{ri}_{rj}.json").write_text(json.dumps(r, separators=(",", ":")) + "\n")
    log(len(out), "files,", sum(p.stat().st_size for p in a.out.glob("*.json")) // 1024, "KB")


if __name__ == "__main__":
    main()
