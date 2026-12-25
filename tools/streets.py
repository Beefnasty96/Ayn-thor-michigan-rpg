#!/usr/bin/env python3
"""How much of a town every place in Michigan is, and where its mapped fences stand.

  * Town: no public data says which streets have curbs, so the game puts them where towns are. For
    every 125 m of the state this gives a number that grows with the length of streets, the number of
    buildings and the length of mapped sidewalks around (within some 250 m). See STREETS below for what
    comes out in well-known places. The game (street_edges.gd) builds curbs from CURBS on, and sidewalks
    along streets that have none on the map from WALKS on.
  * Fences: every fence, wall, hedge and guard rail mapped in OpenStreetMap (Overture's `infrastructure`
    layer), with openings where a road or path goes through and at mapped gates. What it is made of comes
    from its tags; without any, from what it stands around (a ball field, a pasture, a pool ...).
    The fences round people's yards are hardly ever mapped: the game makes those (yard_fences.gd).

The whole state takes about two minutes and is written as one small file per 32 km region, which ships
inside the game (see `write` for the format):

  python3 tools/streets.py --cache cache/ --out game/data/streets
"""
from __future__ import annotations

import argparse
import gzip
import re
import struct
import sys
import time
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.parquet as pq
import shapely
from scipy.ndimage import gaussian_filter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402
from build_tiles import ROAD_WIDTH, TILE, TO_M, to_meters  # noqa: E402

BBOX = (-90.45, 41.69, -82.4, 48.3)
REGION = 32
CELL = 125.0
PER = int(REGION * TILE / CELL)          # cells along one side of a region
SIZE = 7424                              # cells along one side of the state (29 regions)
STREETS = ["trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street"]
STEP = 1 / 32                            # meters: how exact fences are stored
CURBS, WALKS = 0.80, 1.05                # what the game makes of it (only for the summary here)

# Kinds of fences, as in game/scripts/fence_kit.gd.
CHAIN, PRIVACY, PICKET, IRON, RAIL, WIRE, VINYL, WALL, STONE, HEDGE, GUARD, JERSEY = range(12)
HEIGHT = {CHAIN: 1.8, PRIVACY: 1.8, PICKET: 1.0, IRON: 1.4, RAIL: 1.1, WIRE: 1.2, VINYL: 1.8, WALL: 1.6, STONE: 1.0,
          HEDGE: 1.4, GUARD: 0.75, JERSEY: 0.85}
BY_TAG = [("chain", CHAIN), ("barbed", WIRE), ("electric", WIRE), ("split_rail", RAIL), ("post_and_rail", RAIL), ("wire", WIRE),
          ("net", CHAIN), ("picket", PICKET), ("paling", PICKET), ("railing", IRON), ("bars", IRON), ("vinyl", VINYL),
          ("plastic", VINYL), ("slatted", PRIVACY), ("panel", PRIVACY), ("wood", PRIVACY), ("pole", RAIL), ("brick", WALL),
          ("concrete", WALL), ("stone", STONE), ("metal", IRON), ("steel", IRON), ("iron", IRON)]
# What an untagged fence is, by what it stands around: (land use classes, kind, height).
AROUND = [({"swimming_pool", "cemetery", "garden", "memorial"}, IRON, 1.4),
          ({"dog_park"}, CHAIN, 1.5),
          ({"playground", "kindergarten"}, CHAIN, 1.2),
          ({"farmland", "farmyard", "meadow", "animal_keeping", "orchard", "vineyard"}, WIRE, 1.25),
          ({"industrial", "railway", "landfill", "works", "quarry", "airfield", "military", "depot"}, CHAIN, 2.4)]


def log(*a):
    print(f"[{time.time() - T0:6.1f}s]", *a, flush=True)


T0 = time.time()


def fetch(cache: Path, name: str, theme: str, columns, extra=None):
    """A layer of Overture for the whole state, cached as parquet."""
    cache.mkdir(parents=True, exist_ok=True)
    f = cache / f"streets_{name}_{sources.OVERTURE_RELEASE}.parquet"
    if not f.exists():
        lon0, lat0, lon1, lat1 = BBOX
        near = ((pc.field("bbox", "xmin") < lon1) & (pc.field("bbox", "xmax") > lon0)
                & (pc.field("bbox", "ymin") < lat1) & (pc.field("bbox", "ymax") > lat0))
        d = ds.dataset(f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}/{theme}/", filesystem=sources._s3(), format="parquet")
        pq.write_table(d.to_table(columns=columns, filter=near if extra is None else near & extra), f, compression="zstd")
        log(name, "downloaded")
    return pq.read_table(f)


def project(geoms):
    return shapely.transform(geoms, lambda xy: np.column_stack(TO_M.transform(xy[:, 0], xy[:, 1])))


# ---------------------------------------------------------------- towns

def cells(x, y, weight=None):
    i, j = (x / CELL).astype(int), (y / CELL).astype(int)
    ok = (i >= 0) & (i < SIZE) & (j >= 0) & (j < SIZE)
    n = np.bincount(j[ok] * SIZE + i[ok], None if weight is None else weight[ok], SIZE * SIZE)
    return n.reshape(SIZE, SIZE).astype(np.float32)


def length_per_cell(geoms):
    """Kilometers of the given lines per square kilometer, cell by cell."""
    xy, idx = shapely.get_coordinates(project(geoms), return_index=True)
    same = idx[1:] == idx[:-1]
    a, b = xy[:-1][same], xy[1:][same]
    size = np.hypot(*(b - a).T)
    n = np.maximum(1, np.ceil(size / 20.0).astype(int))
    rep = np.repeat(np.arange(len(size)), n)
    f = ((np.arange(len(rep)) - np.repeat(np.cumsum(n) - n, n) + 0.5) / n[rep])[:, None]
    p = a[rep] * (1 - f) + b[rep] * f
    return cells(p[:, 0], p[:, 1], (size / n)[rep]) / 1000.0


def towns(roads, buildings):
    """The town grid: 100 = streets, houses and sidewalks like in the older parts of a small city."""
    cls = roads["class"].to_numpy(zero_copy_only=False)
    sub = roads["subclass"].to_numpy(zero_copy_only=False)
    geo = roads["geometry"].to_numpy(zero_copy_only=False)
    street = length_per_cell(shapely.from_wkb(geo[np.isin(cls, STREETS) & (sub != "link")]))
    walk = length_per_cell(shapely.from_wkb(geo[(cls == "footway") & (sub == "sidewalk")]))
    box = buildings["bbox"].combine_chunks()
    mid = [(box.field(a).to_numpy(zero_copy_only=False).astype(float) + box.field(b).to_numpy(zero_copy_only=False)) / 2
           for a, b in (("xmin", "xmax"), ("ymin", "ymax"))]
    house = cells(*TO_M.transform(*mid))
    per_km2 = 1.0 / (CELL / 1000.0) ** 2
    street, walk, house = (gaussian_filter(g, 2.0) * per_km2 for g in (street, walk, house))
    q = 0.6 * street / 9.0 + 0.4 * np.minimum(house, 1000.0) / 500.0 + np.minimum(walk, 10.0) / 10.0
    return np.round(np.clip(q, 0.0, 2.55) * 100.0).astype(np.uint8)


# ---------------------------------------------------------------- fences

def meters(text):
    """'2', '1.5 m', '6 ft' or 6' as meters, or None."""
    m = re.match(r"\s*([0-9.]+)\s*(ft|feet|foot|')?", text or "")
    try:
        v = float(m.group(1)) * (0.3048 if m.group(2) else 1.0)
    except (AttributeError, ValueError):
        return None
    return v if 0.3 <= v <= 6.0 else None


def describe(cls, tags, around):
    """(kind, height) of a mapped fence."""
    kind, high = {"wall": WALL, "retaining_wall": STONE, "hedge": HEDGE, "guard_rail": GUARD, "jersey_barrier": JERSEY,
                  "city_wall": STONE}.get(cls), None
    if cls in ("fence", "wall", "retaining_wall"):
        what = " ".join(v.lower() for k, v in tags.items() if k in ("fence_type", "material", "wall"))
        for word, k in BY_TAG:
            if word in what and (cls == "fence" or k in (WALL, STONE)):
                kind = k
                break
    if kind is None:
        for classes, k, h in AROUND:
            if around & classes:
                kind, high = k, h
                break
        else:
            kind = CHAIN
    high = meters(tags.get("height")) or high or (0.8 if cls == "retaining_wall" else HEIGHT[kind])
    return kind, high


def openings(roads, gates, lines):
    """What to cut out of the fences: roads and paths that go through, and gates."""
    cls = roads["class"].to_numpy(zero_copy_only=False)
    ok = ~np.isin(cls, ["motorway", "unknown"])
    g = shapely.from_wkb(roads["geometry"].to_numpy(zero_copy_only=False)[ok])
    tree = shapely.STRtree(lines)
    got = np.unique(tree.query(g, predicate="intersects")[0])
    wide = np.array([ROAD_WIDTH.get(c, 5.0) for c in cls[ok][got]])
    holes = list(shapely.buffer(project(g[got]), wide / 2 + 0.5, cap_style="flat"))
    log(f"  {len(got)} roads and paths go through fences")
    return holes + list(shapely.buffer(project(gates), 0.75))


def fences(roads, barriers, uses, inside):
    cls = barriers["class"].to_numpy(zero_copy_only=False)
    geo = shapely.from_wkb(barriers["geometry"].to_numpy(zero_copy_only=False))
    want = np.isin(cls, ["fence", "wall", "retaining_wall", "hedge", "guard_rail", "jersey_barrier", "city_wall"]) & (shapely.get_type_id(geo) != 0)
    tags = barriers["source_tags"].to_pylist()
    rows = np.flatnonzero(want)
    lines = geo[rows]
    areas = shapely.get_dimensions(lines) == 2
    lines[areas] = shapely.boundary(lines[areas])
    ways = shapely.from_wkb(uses["geometry"].to_numpy(zero_copy_only=False))
    kinds = uses["class"].to_numpy(zero_copy_only=False)
    middle = shapely.line_interpolate_point(shapely.line_merge(lines), 0.5, normalized=True)
    middle = np.where(shapely.is_missing(middle), shapely.centroid(lines), middle)
    around = [set() for _ in rows]
    for a, b in zip(*shapely.STRtree(ways).query(middle, predicate="dwithin", distance=5e-5)):
        around[a].add(kinds[b])
    holes = openings(roads, geo[np.isin(cls, ["gate", "lift_gate", "swing_gate", "entrance", "kissing_gate"]) & (shapely.get_type_id(geo) == 0)], lines)
    tree = shapely.STRtree(holes)
    lines = shapely.simplify(project(lines), 0.12)
    cut = {}
    for a, b in zip(*tree.query(lines, predicate="intersects")):
        cut.setdefault(a, []).append(holes[b])
    shapely.prepare(inside)
    out = {}
    count = np.zeros(12)
    for k, (row, g) in enumerate(zip(rows, lines)):
        if not inside.intersects(g):
            continue
        kind, high = describe(cls[row], dict(tags[row] or []), around[k])
        if k in cut:
            g = g.difference(shapely.unary_union(cut[k]))
        for part in shapely.get_parts(g):
            if part.geom_type != "LineString" or part.length < 0.8:
                continue
            count[kind] += part.length / 1000.0
            x0, y0, x1, y1 = part.bounds
            for j in range(int(y0 // TILE), int(y1 // TILE) + 1):
                for i in range(int(x0 // TILE), int(x1 // TILE) + 1):
                    box = shapely.box(i * TILE, j * TILE, (i + 1) * TILE, (j + 1) * TILE)
                    for piece in shapely.get_parts(part.intersection(box)):
                        if piece.geom_type == "LineString" and piece.length > 0.3:
                            xy = np.asarray(piece.coords)
                            out.setdefault((i, j), []).append((kind, high, np.column_stack([xy[:, 0] - i * TILE, (j + 1) * TILE - xy[:, 1]])))
    log("  km:", dict(zip("chain privacy picket iron rail wire vinyl wall stone hedge guard jersey".split(), count.round().astype(int).tolist())))
    return out


# ---------------------------------------------------------------- files

def write(out: Path, town, tiles):
    """One gzip file per region. Little-endian: "MIF1", 256 x 256 bytes of town (row 0 = south, 125 m each,
    100 = 1.0), uint16 tiles, per tile (uint8 i, uint8 j within the region, uint32 where its fences start),
    then per tile uint16 fences, each: uint8 kind, uint8 height in 5 cm, uint8 points, and per point int16
    east, int16 south of the tile's north-west corner in 1/32 m."""
    out.mkdir(parents=True, exist_ok=True)
    for f in out.glob("*.bin"):
        f.unlink()
    total = 0
    for rj in range(SIZE // PER):
        for ri in range(SIZE // PER):
            grid = town[rj * PER:(rj + 1) * PER, ri * PER:(ri + 1) * PER]
            mine = sorted(k for k in tiles if k[0] // REGION == ri and k[1] // REGION == rj)
            if not mine and grid.max() < 40:
                continue
            index, body = b"", b""
            start = 4 + PER * PER + 2 + 6 * len(mine)
            for i, j in mine:
                index += struct.pack("<BBI", i % REGION, j % REGION, start + len(body))
                pieces = []
                for kind, high, uv in tiles[(i, j)]:
                    q = np.round(uv / STEP).astype(np.int16)
                    for a in range(0, max(len(q) - 1, 1), 254):
                        part = q[a:a + 255]
                        pieces.append(struct.pack("<BBB", kind, min(round(high / 0.05), 255), len(part)) + part.astype("<i2").tobytes())
                body += struct.pack("<H", len(pieces)) + b"".join(pieces)
            raw = b"MIF1" + np.where(grid < 40, 0, grid).astype(np.uint8).tobytes() + struct.pack("<H", len(mine)) + index + body
            data = gzip.compress(raw, 9, mtime=0)
            (out / f"{ri}_{rj}.bin").write_bytes(data)
            total += len(data)
    log(f"{len(list(out.glob('*.bin')))} files, {total / 1e6:.2f} MB")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=Path("cache"))
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    roads = fetch(a.cache, "roads", "theme=transportation/type=segment", ["geometry", "class", "subclass"], pc.field("subtype") == "road")
    buildings = fetch(a.cache, "buildings", "theme=buildings/type=building", ["bbox"])
    barriers = fetch(a.cache, "barriers", "theme=base/type=infrastructure", ["geometry", "class", "source_tags"], pc.field("subtype") == "barrier")
    uses = fetch(a.cache, "uses", "theme=base/type=land_use", ["geometry", "class"], pc.field("class").isin(sorted(set().union(*(c for c, _, _ in AROUND)))))
    michigan = sources.michigan_boundary(to_meters)
    town = towns(roads, buildings)
    for name, lon, lat in [("Detroit", -83.0466, 42.3316), ("Lansing", -84.53, 42.735), ("Traverse City", -85.62, 44.76), ("a subdivision near Canton", -83.50, 42.32),
                           ("Bloomfield Township", -83.29, 42.57), ("Mackinaw City", -84.7275, 45.7775), ("a farm", -84.0, 43.2)]:
        x, y = TO_M.transform(lon, lat)
        q = town[int(y / CELL), int(x / CELL)] / 100.0
        log(f"  {name}: {q:.2f}", "curbs and sidewalks" if q >= WALKS else "curbs" if q >= CURBS else "")
    write(a.out, town, fences(roads, barriers, uses, michigan))


if __name__ == "__main__":
    main()
