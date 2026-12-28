#!/usr/bin/env python3
"""Every farm field in Michigan and what grows on it, for the game (game/scripts/farm_data.gd).

The U.S. Department of Agriculture draws the fields of the whole country from eight years of satellite
pictures (Crop Sequence Boundaries, public domain): one outline per field with the crop of 2023.
This takes Michigan's 430,000, leaves out what isn't farmed, straightens the outlines (they come in steps
of 30 m), finds out which way the rows of each field run, and writes one small file per 32 km region:

  python3 tools/farms.py --cache cache/ --out game/data/farms

The fields come from the copy at Source Cooperative (about 60 MB for Michigan). It takes two minutes.
"""
from __future__ import annotations

import argparse
import gzip
import os
import struct
import sys
import time
from collections import Counter
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow as pa
import pyarrow.compute as pc
import pyarrow.fs as pafs
import pyarrow.parquet as pq
import shapely
from pyproj import Transformer

SOURCE = "us-west-2.opendata.source.coop/fiboa/us-usda-cropland/us_usda_cropland.parquet"
STATE = "26"                    # Michigan
REGION = 32000.0                # meters along one side of a file
STEP = 4.0                      # meters: how exact the corners are stored
LOOSE = 45.0                    # meters an outline may move when it is straightened
TURNED = 128                    # added to a crop whose rows run east to west

# The crops of the game, as in game/scripts/farm_data.gd, and the USDA's numbers that become each.
CROPS = {
    "CORN": (1, [1, 12, 13, 225, 228]), "SOY": (2, [5]), "WHEAT": (3, [22, 23, 24, 26, 30, 205, 236, 31]),
    "OATS": (4, [28, 21, 29, 39]), "RYE": (5, [27]), "ALFALFA": (6, [36]), "HAY": (7, [37]), "PASTURE": (8, [176]),
    "BEANS": (9, [42, 53]), "BEETS": (10, [41, 247, 206]), "POTATOES": (11, [43]), "VINES": (12, [50, 48, 209]),
    "CABBAGE": (13, [243, 245, 49, 54, 216, 248, 47, 57, 14, 207, 44]), "BLUEBERRIES": (14, [242]), "GRAPES": (15, [69, 56]),
    "APPLES": (16, [68, 71]), "CHERRIES": (17, [66]), "PEACHES": (18, [67, 220]), "PEARS": (19, [77]), "CHRISTMAS": (20, [70]),
    "SUNFLOWERS": (21, [6]), "SORGHUM": (22, [4]), "FALLOW": (23, [61]), "CLOVER": (24, [58]), "SOD": (25, [59]),
    "PUMPKINS": (26, [229, 222]),
}
# It is the end of July in the game. What has become of some fields by then: (share, crop) ...
STUBBLE, STRAW, CUT, BALED = 27, 28, 29, 30
SEASON = {
    "WHEAT": [(0.40, 3), (0.25, STUBBLE), (0.35, STRAW)], "RYE": [(0.2, 5), (0.3, STUBBLE), (0.5, STRAW)],
    "OATS": [(0.8, 4), (0.2, STRAW)], "ALFALFA": [(0.55, 6), (0.20, CUT), (0.25, BALED)],
    "HAY": [(0.45, 7), (0.20, CUT), (0.35, BALED)], "CLOVER": [(0.7, 24), (0.3, BALED)],
}


def log(*a):
    print(f"[{time.strftime('%H:%M:%S')}]", *a, file=sys.stderr, flush=True)


def fetch(cache: Path) -> pa.Table:
    """Michigan's fields; only the parts of the big file that hold them are read."""
    path = cache / "fields_mi.parquet"
    if path.exists():
        return pq.read_table(path)
    s3 = pafs.S3FileSystem(anonymous=True, region="us-west-2", proxy_options=os.environ.get("HTTPS_PROXY"))
    meta = pq.ParquetFile(s3.open_input_file(SOURCE)).metadata
    names = [meta.row_group(0).column(c).path_in_schema for c in range(meta.num_columns)]
    # The first two digits of an id are the state, the next two the year from which the fields are.
    want = [g for g in range(meta.num_row_groups)
            if (s := meta.row_group(g).column(names.index("id")).statistics).min <= STATE + "99" and s.max >= STATE + "16"]

    def part(g):
        t = pq.ParquetFile(s3.open_input_file(SOURCE), metadata=meta).read_row_group(g, columns=["geometry", "id", "crop:code"])
        return t.filter(pc.starts_with(t["id"], STATE))

    with ThreadPoolExecutor(8) as ex:
        t = pa.concat_tables(list(ex.map(part, want)))
    cache.mkdir(parents=True, exist_ok=True)
    pq.write_table(t, path)
    return t


def survey_angle(ri: int, rj: int) -> float:
    """Roads and fields follow true north; the map's grid leans against it, a bit more the farther east or
    west. The angle in the middle of a region, in radians, counterclockwise."""
    back = Transformer.from_crs(3078, 4326, always_xy=True)
    to = Transformer.from_crs(4326, 3078, always_xy=True)
    lon, lat = back.transform((ri + 0.5) * REGION, (rj + 0.5) * REGION)
    x0, y0 = to.transform(lon, lat - 0.05)
    x1, y1 = to.transform(lon, lat + 0.05)
    return float(np.arctan2(-(x1 - x0), y1 - y0))


def rows_turned(ring: np.ndarray, angle: float) -> bool:
    """Whether the long way through a field is east to west."""
    c, s = np.cos(-angle), np.sin(-angle)
    d = np.diff(ring, axis=0)
    e = np.abs(d[:, 0] * c - d[:, 1] * s)
    n = np.abs(d[:, 0] * s + d[:, 1] * c)
    along = np.hypot(e, n) + 1e-6
    # Every side votes for the direction it runs in, the long ones more.
    w = along ** 2
    return bool((w * (e > n)).sum() > (w * (e <= n)).sum())


def region(job):
    """(region, outlines as WKB, crops) -> the file's content and how many corners it has."""
    (ri, rj), wkb, crops = job
    g = shapely.coverage_simplify(shapely.from_wkb(wkb), LOOSE)
    angle = survey_angle(ri, rj)
    org = np.array([ri, rj]) * REGION
    order = np.argsort(-shapely.area(g), kind="stable")          # small ones lie on top of big ones
    kinds, counts, firsts, steps = [], [], [], []
    for k in order:
        ring = shapely.get_coordinates(shapely.get_exterior_ring(g[k]))
        loose = LOOSE
        while len(ring) > 250:
            loose *= 1.5
            ring = shapely.get_coordinates(shapely.simplify(shapely.linestrings(ring), loose))
        turned = rows_turned(ring, angle)
        q = np.rint((ring[:-1] - org) / STEP).astype(int)
        q = q[np.any(q != np.roll(q, 1, axis=0), axis=1)]
        if len(q) < 3:
            continue
        kinds.append(crops[k] + (TURNED if turned else 0))
        counts.append(len(q))
        firsts.append(q[0])
        steps.append(np.diff(q, axis=0))
    if not kinds:
        return (ri, rj), None, 0
    steps = np.concatenate(steps).astype("<i2")
    raw = b"MIA1" + struct.pack("<fI", angle, len(kinds)) + bytes(kinds) + bytes(counts) \
        + np.array(firsts, "<i2").T.tobytes() + steps.T.tobytes()
    return (ri, rj), gzip.compress(raw, 9, mtime=0), len(steps) + len(kinds)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, default=Path("game/data/farms"))
    a = ap.parse_args()
    t = fetch(a.cache)
    code = np.array([int(c) for c in t["crop:code"].to_pylist()])
    game = np.zeros(256, int)
    for number, codes in CROPS.values():
        game[codes] = number
    crop = game[code]
    log(f"{len(code)} fields, {np.count_nonzero(crop)} of them farmed")
    g = shapely.from_wkb(t["geometry"].combine_chunks().to_numpy(zero_copy_only=False)[crop > 0])
    crop = crop[crop > 0]
    to = Transformer.from_crs(5070, 3078, always_xy=True)
    g = shapely.transform(g, lambda p: np.stack(to.transform(p[:, 0], p[:, 1]), 1))
    parts, home = shapely.get_parts(g, return_index=True)
    names = {number: name for name, (number, _) in CROPS.items()}
    for number, n in Counter(crop.tolist()).most_common():
        log(f"  {names[number].lower():12} {n:7}  {shapely.area(g[crop == number]).sum() / 1e6:8.0f} km2")
    luck = np.random.default_rng(1).random(len(crop))
    for name, states in SEASON.items():
        those = np.flatnonzero(crop == CROPS[name][0])
        sums = np.cumsum([share for share, _ in states])
        crop[those] = np.array([to for _, to in states])[np.minimum(np.searchsorted(sums, luck[those]), len(states) - 1)]
    crop = crop[home]
    log("sorting them into regions")
    b = np.floor(shapely.bounds(parts) / REGION).astype(int)
    jobs: dict = {}
    for k in range(len(parts)):                                  # a field across a border is in both files
        for ri in range(b[k, 0], b[k, 2] + 1):
            for rj in range(b[k, 1], b[k, 3] + 1):
                jobs.setdefault((ri, rj), []).append(k)
    todo = [(r, shapely.to_wkb(parts[ks]), crop[ks].tolist()) for r, ks in sorted(jobs.items())]
    a.out.mkdir(parents=True, exist_ok=True)
    for old in a.out.glob("*.bin"):
        old.unlink()
    size = corners = 0
    with ProcessPoolExecutor() as ex:
        for (ri, rj), data, n in ex.map(region, todo):
            if data:
                (a.out / f"{ri}_{rj}.bin").write_bytes(data)
                size += len(data)
                corners += n
    log(f"{len(jobs)} regions, {corners / max(len(parts), 1):.1f} corners a field, {size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
