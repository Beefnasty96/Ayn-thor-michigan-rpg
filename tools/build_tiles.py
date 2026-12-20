#!/usr/bin/env python3
"""Build 1 km game tiles of Michigan from open data.

Usage:
    python3 -I tools/build_tiles.py --tiles 527 465 532 470 --out game/data/tiles

The world uses EPSG:3078 (NAD83 / Michigan Oblique Mercator), in meters. All of
Michigan falls between roughly 0 and 900 km on both axes, so a tile id is simply
    i = floor(x / 1000), j = floor(y / 1000)
and the game can place any tile without doing any map projection math.

Per tile we write two files:

  {i}_{j}.bin   heights + land cover, little-endian
      char[4]  magic "MIT1"
      uint16   N (cells per edge, 128)
      uint16   reserved
      int32    i, int32 j
      uint16   heights[(N+1)*(N+1)]  centimeters above sea level, row 0 = north edge,
                                     post (r, c) is at (c*S, r*S) from the tile's NW corner
      uint8    landcover[N*N]        class id (see LANDCOVER) | 0x80 if no vegetation
                                     (road / building footprint), row 0 = north

  {i}_{j}.json  vectors in tile-local game coordinates:
      u = meters east of the tile's west edge, v = meters south of its north edge,
      z = meters above sea level. In Godot a point is Vector3(u, z, v).
      {
        "roads":     [{"c": class, "w": width_m, "n": name?, "br": 1 if bridge, "p": [u,v,z, ...]}],
        "buildings": [{"c": class, "b": base_z, "t": roof_z, "o": [u,v,...], "i": [[u,v,...]], "r": [u,v,...]}],
        "water":     [{"z": level, "t": [u,v, ...triangles]}],
        "places":    [{"n": name, "k": category, "p": [u,v,z]}]
      }
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import struct
import sys
import time
from pathlib import Path

import numpy as np
import rasterio
import shapely
from affine import Affine
from pyproj import Transformer
from rasterio.features import rasterize
from rasterio.warp import Resampling, reproject
from scipy.ndimage import uniform_filter1d, distance_transform_edt
from scipy.spatial import cKDTree
from shapely.geometry import box
from shapely.geometry.polygon import orient

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402

TILE = 1000.0
N = 128
S = TILE / N  # 7.8125 m between height posts
CRS = "EPSG:3078"

TO_M = Transformer.from_crs("EPSG:4326", CRS, always_xy=True)
TO_LL = Transformer.from_crs(CRS, "EPSG:4326", always_xy=True)

# ESA WorldCover value -> compact class id used by the game shader.
LANDCOVER = {0: 0, 10: 1, 20: 2, 30: 3, 40: 4, 50: 5, 60: 6, 70: 7, 80: 8, 90: 9, 95: 10, 100: 11}
LC_NAMES = ["none", "tree", "shrub", "grass", "crop", "built", "bare", "snow", "water",
            "wetland", "mangrove", "moss"]
NO_VEG = 0x80

ROAD_WIDTH = {
    "motorway": 22.0, "trunk": 16.0, "primary": 11.0, "secondary": 9.0, "tertiary": 8.0,
    "residential": 7.0, "living_street": 6.0, "unclassified": 6.5, "service": 4.5,
    "pedestrian": 5.0, "track": 3.5, "footway": 2.0, "sidewalk": 2.0, "crosswalk": 3.0,
    "path": 1.8, "cycleway": 2.5, "steps": 2.0, "bridleway": 2.0, "unknown": 5.0,
}
RAIL_WIDTH = 3.2
STREAM_WIDTH = {"river": 14.0, "canal": 8.0, "stream": 3.5, "drain": 2.5, "ditch": 2.0}
CARVE_MIN_WIDTH = 4.0  # only carve terrain for roads at least this wide

DEFAULT_BUILDING_HEIGHT = {
    "house": 6.5, "detached": 6.5, "residential": 6.5, "semidetached_house": 7.0, "bungalow": 4.5,
    "cabin": 4.0, "farm": 6.5, "terrace": 8.0, "apartments": 11.0, "dormitory": 12.0,
    "garage": 3.2, "garages": 3.2, "shed": 3.0, "carport": 3.0, "hut": 3.0, "roof": 4.0,
    "barn": 8.0, "farm_auxiliary": 6.0, "greenhouse": 4.0, "silo": 18.0, "storage_tank": 10.0,
    "commercial": 7.0, "retail": 6.5, "supermarket": 7.0, "office": 10.0, "industrial": 8.0,
    "warehouse": 8.5, "hotel": 14.0, "church": 12.0, "chapel": 8.0, "cathedral": 20.0,
    "school": 8.0, "university": 12.0, "college": 12.0, "hospital": 16.0, "civic": 9.0,
    "government": 10.0, "public": 9.0, "train_station": 8.0, "stadium": 15.0, "parking": 9.0,
}


# ---------------------------------------------------------------- helpers

def to_meters(geom):
    return shapely.transform(geom, lambda xy: np.column_stack(TO_M.transform(xy[:, 0], xy[:, 1])))


def stable_rand(s: str) -> float:
    return int(hashlib.md5(s.encode()).hexdigest()[:8], 16) / 0xFFFFFFFF


class Region:
    def __init__(self, i0, j0, i1, j1):
        self.i0, self.j0, self.i1, self.j1 = i0, j0, i1, j1
        self.X0, self.Y0 = i0 * TILE, j0 * TILE
        self.X1, self.Y1 = (i1 + 1) * TILE, (j1 + 1) * TILE
        self.nx, self.ny = (i1 - i0 + 1) * N, (j1 - j0 + 1) * N
        # Height posts sit on cell corners, land cover cells between them.
        self.h_tf = Affine(S, 0, self.X0 - S / 2, 0, -S, self.Y1 + S / 2)
        self.lc_tf = Affine(S, 0, self.X0, 0, -S, self.Y1)

    def lonlat_bbox(self, margin=500.0):
        xs = np.linspace(self.X0 - margin, self.X1 + margin, 20)
        ys = np.linspace(self.Y0 - margin, self.Y1 + margin, 20)
        gx, gy = np.meshgrid(xs, ys)
        lon, lat = TO_LL.transform(gx.ravel(), gy.ravel())
        return float(lon.min()), float(lat.min()), float(lon.max()), float(lat.max())

    def sample(self, H, x, y):
        """Bilinear sample of the post grid H at world meters (x, y)."""
        c = np.clip((np.asarray(x) - self.X0) / S, 0, self.nx - 1e-6)
        r = np.clip((self.Y1 - np.asarray(y)) / S, 0, self.ny - 1e-6)
        c0, r0 = np.floor(c).astype(int), np.floor(r).astype(int)
        fc, fr = c - c0, r - r0
        h00, h01 = H[r0, c0], H[r0, c0 + 1]
        h10, h11 = H[r0 + 1, c0], H[r0 + 1, c0 + 1]
        return (h00 * (1 - fc) + h01 * fc) * (1 - fr) + (h10 * (1 - fc) + h11 * fc) * fr

    def tile_of(self, x, y):
        return int(math.floor(x / TILE)), int(math.floor(y / TILE))

    def in_region(self, i, j):
        return self.i0 <= i <= self.i1 and self.j0 <= j <= self.j1


# ---------------------------------------------------------------- rasters

def build_heights(reg: Region, log):
    lon0, lat0, lon1, lat1 = reg.lonlat_bbox()
    H = np.full((reg.ny + 1, reg.nx + 1), np.nan, np.float32)
    for url in sources.dem_urls(lon0, lat0, lon1, lat1):
        try:
            with rasterio.open(url) as src:
                tmp = np.full_like(H, np.nan)
                reproject(rasterio.band(src, 1), tmp, src_nodata=src.nodata,
                          dst_transform=reg.h_tf, dst_crs=CRS, dst_nodata=np.nan,
                          resampling=Resampling.cubic)
                H = np.where(np.isnan(H), tmp, H)
                log(f"  DEM {url.rsplit('/', 1)[-1]}")
        except rasterio.errors.RasterioIOError:
            log(f"  DEM missing {url.rsplit('/', 1)[-1]} (probably open water)")
    missing = np.isnan(H)
    if missing.all():
        H[:] = 176.0
    elif missing.any():
        # Fill holes (e.g. open Great Lakes water) from the nearest known post.
        idx = distance_transform_edt(missing, return_distances=False, return_indices=True)
        H = H[tuple(idx)]
    return H.astype(np.float64)


def build_landcover(reg: Region, log):
    lon0, lat0, lon1, lat1 = reg.lonlat_bbox()
    L = np.zeros((reg.ny, reg.nx), np.uint8)
    for url in sources.worldcover_urls(lon0, lat0, lon1, lat1):
        try:
            with rasterio.open(url) as src:
                tmp = np.zeros_like(L)
                reproject(rasterio.band(src, 1), tmp, src_nodata=0, dst_transform=reg.lc_tf,
                          dst_crs=CRS, dst_nodata=0, resampling=Resampling.mode)
                L = np.where(L == 0, tmp, L)
                log(f"  WorldCover {url.rsplit('/', 1)[-1]}")
        except rasterio.errors.RasterioIOError:
            log(f"  WorldCover missing {url.rsplit('/', 1)[-1]}")
    lut = np.zeros(256, np.uint8)
    for k, v in LANDCOVER.items():
        lut[k] = v
    return lut[L]


# ---------------------------------------------------------------- vectors

def bridge_or_tunnel(flags):
    """Return 'bridge', 'tunnel' or None if a flag covers (almost) the whole segment."""
    if not flags:
        return None
    for f in flags:
        vals = f.get("values") or []
        between = f.get("between")
        cover = 1.0 if not between else (between[1] - between[0])
        if cover >= 0.8:
            if "is_bridge" in vals:
                return "bridge"
            if "is_tunnel" in vals:
                return "tunnel"
    return None


def prepare_lines(reg: Region, H, seg_table, water_table, log):
    """Project roads, rails and streams; compute a smoothed height profile for each."""
    region_box = box(reg.X0 - 300, reg.Y0 - 300, reg.X1 + 300, reg.Y1 + 300)
    lines = []
    d = seg_table.to_pydict()
    geoms = shapely.from_wkb(d["geometry"])
    for k, g in enumerate(geoms):
        sub, cls = d["subtype"][k], d["class"][k] or "unknown"
        if sub == "road":
            width = ROAD_WIDTH.get(cls, 5.0)
            wr = d.get("width_rules", [None])[k] if "width_rules" in d else None
            if wr:
                vals = [w["value"] for w in wr if w.get("value") and not w.get("between")]
                if vals and 2.0 <= vals[0] <= 40.0:
                    width = float(vals[0])
        elif sub == "rail":
            if cls in ("abandoned", "disused"):
                continue
            width, cls = RAIL_WIDTH, "rail"
        else:
            continue
        kind = bridge_or_tunnel(d["road_flags"][k] if "road_flags" in d else None)
        if kind == "tunnel":
            continue
        name = (d["names"][k] or {}).get("primary") if d.get("names") else None
        lines.append((to_meters(g), cls, width, kind == "bridge", name))

    wd = water_table.to_pydict()
    for k, g in enumerate(shapely.from_wkb(wd["geometry"])):
        if g.geom_type not in ("LineString", "MultiLineString"):
            continue
        cls = wd["class"][k] or "stream"
        width = STREAM_WIDTH.get(cls, 3.0)
        lines.append((to_meters(g), "water_" + cls, width, False, (wd["names"][k] or {}).get("primary")))

    out = []
    for g, cls, width, bridge, name in lines:
        g = g.intersection(region_box)
        if g.is_empty:
            continue
        parts = list(g.geoms) if hasattr(g, "geoms") else [g]
        for p in parts:
            if p.geom_type != "LineString" or p.length < 1.0:
                continue
            p = shapely.segmentize(p, 4.0)
            xy = np.asarray(p.coords)[:, :2]
            z = reg.sample(H, xy[:, 0], xy[:, 1])
            if bridge and len(z) >= 2:
                z = np.linspace(z[0], z[-1], len(z))
            elif len(z) >= 5:
                z = uniform_filter1d(z, size=min(9, len(z) | 1), mode="nearest")
            out.append(dict(xy=xy, z=z, c=cls, w=width, br=bridge, n=name))
    log(f"  {len(out)} road / rail / stream polylines")
    return out


def carve_roads(reg: Region, H, lines):
    """Flatten terrain under roads so the road ribbons sit on the ground."""
    pts, zs, hw = [], [], []
    for ln in lines:
        if ln["br"] or ln["c"].startswith("water_") or ln["w"] < CARVE_MIN_WIDTH:
            continue
        pts.append(ln["xy"])
        zs.append(ln["z"])
        hw.append(np.full(len(ln["z"]), ln["w"] / 2))
    if not pts:
        return H
    pts, zs, hw = np.vstack(pts), np.concatenate(zs), np.concatenate(hw)
    tree = cKDTree(pts)
    blend = 10.0
    rr, cc = np.mgrid[0:reg.ny + 1, 0:reg.nx + 1]
    px, py = reg.X0 + cc.ravel() * S, reg.Y1 - rr.ravel() * S
    dist, idx = tree.query(np.column_stack([px, py]), k=1, distance_upper_bound=hw.max() + 1 + blend)
    ok = np.isfinite(dist)
    flat = H.ravel().copy()
    d, i = dist[ok], idx[ok]
    inner = hw[i] + 1.0
    t = np.clip((d - inner) / blend, 0, 1)
    t = t * t * (3 - 2 * t)
    target = zs[i] - 0.05
    flat[ok] = target * (1 - t) + flat[ok] * t
    return flat.reshape(H.shape)


def prepare_water(reg: Region, H, water_table, log):
    """Union water polygons, find each body's level, and sink terrain below it."""
    region_box = box(reg.X0 - 50, reg.Y0 - 50, reg.X1 + 50, reg.Y1 + 50)
    wd = water_table.to_pydict()
    polys = []
    for g in shapely.from_wkb(wd["geometry"]):
        if g.geom_type in ("Polygon", "MultiPolygon"):
            g = shapely.make_valid(to_meters(g)).intersection(region_box)
            if not g.is_empty:
                polys.append(g)
    if not polys:
        return H, []
    merged = shapely.unary_union(polys)
    bodies = [p for p in getattr(merged, "geoms", [merged]) if p.geom_type == "Polygon" and p.area > 20]
    shape = H.shape
    ids = rasterize([(b, k + 1) for k, b in enumerate(bodies)], out_shape=shape,
                    transform=reg.h_tf, fill=0, dtype="int32")
    out = []
    for k, b in enumerate(bodies):
        inside = H[ids == k + 1]
        if inside.size >= 3:
            level = float(np.percentile(inside, 10))
        else:
            rp = b.representative_point()
            level = float(reg.sample(H, rp.x, rp.y))
        out.append((b, level))
    # Sink the lake beds: shallow near the shore, deeper inside.
    for b, level in out:
        near = rasterize([b], out_shape=shape, transform=reg.h_tf, fill=0, dtype="uint8").astype(bool)
        H[near] = np.minimum(H[near], level - 0.4)
        core_geom = b.buffer(-2 * S)
        if not core_geom.is_empty:
            core = rasterize([core_geom], out_shape=shape, transform=reg.h_tf, fill=0, dtype="uint8").astype(bool)
            H[core] = np.minimum(H[core], level - 2.5)
    log(f"  {len(out)} water bodies")
    return H, out


def building_height(rec, area):
    h = rec.get("height")
    if h and 2.0 <= h <= 300:
        return float(h)
    nf = rec.get("num_floors")
    if nf and 0 < nf < 100:
        return nf * 3.2 + 1.0
    cls = rec.get("class") or rec.get("subtype") or ""
    if cls in DEFAULT_BUILDING_HEIGHT:
        base = DEFAULT_BUILDING_HEIGHT[cls]
    elif area < 40:
        base = 3.0
    elif area < 250:
        base = 6.0
    elif area < 1500:
        base = 7.0
    else:
        base = 9.0
    return base * (0.9 + 0.2 * stable_rand(rec["id"]))


def ring_local(coords, X0t, Y1t):
    a = np.asarray(coords)[:-1, :2]
    return [round(float(v), 2) for xy in a for v in (xy[0] - X0t, Y1t - xy[1])]


def prepare_buildings(reg: Region, H, table, tiles, log):
    d = table.to_pylist()
    geoms = shapely.from_wkb([r["geometry"] for r in d])
    count = 0
    footprints = []
    for rec, g in zip(d, geoms):
        g = to_meters(g)
        g = shapely.make_valid(g.simplify(0.25))
        for p in getattr(g, "geoms", [g]):
            if p.geom_type != "Polygon" or p.area < 6:
                continue
            c = p.centroid
            ti, tj = reg.tile_of(c.x, c.y)
            if not reg.in_region(ti, tj):
                continue
            p = orient(p, sign=1.0)
            ext = np.asarray(p.exterior.coords)
            zs = reg.sample(H, ext[:, 0], ext[:, 1])
            h = building_height(rec, p.area)
            base = float(zs.min()) - 0.3
            top = max(float(zs.min()) + h, float(zs.max()) + 2.4)
            X0t, Y1t = ti * TILE, (tj + 1) * TILE
            tris = shapely.constrained_delaunay_triangles(p)
            roof = []
            for t in tris.geoms:
                roof.extend(ring_local(t.exterior.coords, X0t, Y1t))
            tiles[(ti, tj)]["buildings"].append({
                "c": rec.get("class") or rec.get("subtype") or "",
                "b": round(base, 2), "t": round(top, 2),
                "o": ring_local(p.exterior.coords, X0t, Y1t),
                "i": [ring_local(r.coords, X0t, Y1t) for r in p.interiors],
                "r": roof,
            })
            footprints.append(p)
            count += 1
    log(f"  {count} buildings")
    return footprints


def split_by_tile(reg: Region, xy, z):
    """Cut a polyline into per-tile runs. A run keeps the segment that crosses into
    the next tile, so neighbouring tiles' ribbons meet without a gap."""
    ti = np.floor(xy[:, 0] / TILE).astype(int)
    tj = np.floor(xy[:, 1] / TILE).astype(int)
    runs = []
    start = 0
    for k in range(1, len(xy) + 1):
        if k == len(xy) or ti[k] != ti[start] or tj[k] != tj[start]:
            end = min(k + 1, len(xy))
            begin = max(start - 1, 0) if start > 0 else 0
            runs.append(((ti[start], tj[start]), begin, end))
            start = k
    return runs


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--tiles", nargs=4, type=int, metavar=("I0", "J0", "I1", "J1"), required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--cache", type=Path, default=Path.home() / "mm-cache")
    ap.add_argument("--spawn", nargs=2, type=float, metavar=("LON", "LAT"))
    args = ap.parse_args()

    t0 = time.time()
    log = lambda m: print(f"[{time.time() - t0:6.1f}s] {m}", flush=True)  # noqa: E731
    reg = Region(*args.tiles)
    bbox = reg.lonlat_bbox()
    log(f"Region tiles {args.tiles}, lon/lat bbox {tuple(round(v, 4) for v in bbox)}")

    log("Elevation (USGS 3DEP 1/3 arc-second)")
    H = build_heights(reg, log)
    log("Land cover (ESA WorldCover 2021)")
    L = build_landcover(reg, log)

    log("Overture Maps vectors")
    tables = {}
    for layer in ("segment", "water", "building", "place"):
        tables[layer] = sources.fetch_overture(layer, bbox, args.cache)
        log(f"  {layer}: {tables[layer].num_rows} features")

    lines = prepare_lines(reg, H, tables["segment"], tables["water"], log)
    H, water = prepare_water(reg, H, tables["water"], log)
    H = carve_roads(reg, H, lines)

    tiles = {(i, j): {"roads": [], "buildings": [], "water": [], "places": []}
             for i in range(reg.i0, reg.i1 + 1) for j in range(reg.j0, reg.j1 + 1)}

    footprints = prepare_buildings(reg, H, tables["building"], tiles, log)

    # Roads: re-sample z on the carved terrain (keeps bridges as computed).
    for ln in lines:
        z = ln["z"] if ln["br"] else np.maximum(ln["z"], reg.sample(H, ln["xy"][:, 0], ln["xy"][:, 1]))
        for (ti, tj), a, b in split_by_tile(reg, ln["xy"], z):
            if not reg.in_region(ti, tj) or b - a < 2:
                continue
            X0t, Y1t = ti * TILE, (tj + 1) * TILE
            p = []
            for (x, y), zz in zip(ln["xy"][a:b], z[a:b]):
                p += [round(float(x - X0t), 2), round(float(Y1t - y), 2), round(float(zz), 2)]
            rec = {"c": ln["c"], "w": ln["w"], "p": p}
            if ln["br"]:
                rec["br"] = 1
            if ln["n"]:
                rec["n"] = ln["n"]
            tiles[(ti, tj)]["roads"].append(rec)

    # Water surfaces, triangulated per tile.
    for (ti, tj), t in tiles.items():
        tb = box(ti * TILE, tj * TILE, (ti + 1) * TILE, (tj + 1) * TILE)
        X0t, Y1t = ti * TILE, (tj + 1) * TILE
        for b, level in water:
            part = b.intersection(tb)
            if part.is_empty:
                continue
            tri = []
            for poly in getattr(part, "geoms", [part]):
                if poly.geom_type != "Polygon" or poly.area < 1:
                    continue
                for tr in shapely.constrained_delaunay_triangles(poly).geoms:
                    tri.extend(ring_local(tr.exterior.coords, X0t, Y1t))
            if tri:
                t["water"].append({"z": round(level, 2), "t": tri})

    # Places (shops, schools, gas stations ...) for later loot spawns.
    pd = tables["place"].to_pydict()
    for k, g in enumerate(shapely.from_wkb(pd["geometry"])):
        if g.geom_type != "Point" or (pd["confidence"][k] or 0) < 0.5:
            continue
        x, y = TO_M.transform(g.x, g.y)
        ti, tj = reg.tile_of(x, y)
        if not reg.in_region(ti, tj):
            continue
        name = (pd["names"][k] or {}).get("primary") or ""
        z = float(reg.sample(H, x, y))
        tiles[(ti, tj)]["places"].append({
            "n": name, "k": pd["basic_category"][k] or "",
            "p": [round(x - ti * TILE, 2), round((tj + 1) * TILE - y, 2), round(z, 2)]})

    # Mark land cover cells under roads and buildings as "no vegetation", and make
    # mapped water bodies water.
    road_shapes = [shapely.LineString(ln["xy"]).buffer(ln["w"] / 2 + 1.0, cap_style="flat")
                   for ln in lines if not ln["c"].startswith("water_")]
    stream_shapes = [shapely.LineString(ln["xy"]).buffer(ln["w"] / 2)
                     for ln in lines if ln["c"].startswith("water_")]
    if road_shapes or footprints:
        mask = rasterize(road_shapes + [f.buffer(1.5) for f in footprints], out_shape=L.shape,
                         transform=reg.lc_tf, fill=0, dtype="uint8", all_touched=True).astype(bool)
        L[mask] |= NO_VEG
    wshapes = [b for b, _ in water] + stream_shapes
    if wshapes:
        wmask = rasterize(wshapes, out_shape=L.shape, transform=reg.lc_tf, fill=0, dtype="uint8").astype(bool)
        L[wmask] = 8 | NO_VEG

    # Write tiles.
    out = args.out
    out.mkdir(parents=True, exist_ok=True)
    total = 0
    for (ti, tj), t in tiles.items():
        r0 = (reg.j1 - tj) * N
        c0 = (ti - reg.i0) * N
        hh = np.clip(np.round(H[r0:r0 + N + 1, c0:c0 + N + 1] * 100), 0, 65535).astype("<u2")
        lc = L[r0:r0 + N, c0:c0 + N].astype(np.uint8)
        with open(out / f"{ti}_{tj}.bin", "wb") as f:
            f.write(b"MIT1" + struct.pack("<HHii", N, 0, ti, tj))
            f.write(hh.tobytes())
            f.write(lc.tobytes())
        js = json.dumps(t, separators=(",", ":"), ensure_ascii=False)
        (out / f"{ti}_{tj}.json").write_text(js, encoding="utf-8")
        total += hh.nbytes + lc.nbytes + len(js)

    # World manifest: tile range, spawn, and a local lon/lat approximation for the HUD.
    if args.spawn:
        sx, sy = TO_M.transform(*args.spawn)
    else:
        sx, sy = (reg.X0 + reg.X1) / 2, (reg.Y0 + reg.Y1) / 2
    # Start the player on the nearest street rather than inside a building.
    street = [ln["xy"] for ln in lines if ln["c"] in ("primary", "secondary", "tertiary", "residential",
                                                     "unclassified", "living_street") and not ln["br"]]
    if street:
        pts = np.vstack(street)
        k = int(np.argmin((pts[:, 0] - sx) ** 2 + (pts[:, 1] - sy) ** 2))
        sx, sy = float(pts[k, 0]), float(pts[k, 1])
    cx, cy = (reg.X0 + reg.X1) / 2, (reg.Y0 + reg.Y1) / 2
    lon_c, lat_c = TO_LL.transform(cx, cy)
    lon_e, lat_e = TO_LL.transform(cx + 1000, cy)
    lon_n, lat_n = TO_LL.transform(cx, cy + 1000)
    world_path = out.parent / "world.json"
    world = json.loads(world_path.read_text()) if world_path.exists() else {}
    known = {tuple(x) for x in world.get("tiles", [])}
    known |= set(tiles.keys())
    world.update({
        "format": 1, "crs": CRS, "tile_size": TILE, "grid": N,
        "tiles": sorted([list(k) for k in known]),
        "spawn": [round(sx, 2), round(sy, 2)],
        "geo": {"x0": cx, "y0": cy, "lon0": lon_c, "lat0": lat_c,
                "dlon_dx": (lon_e - lon_c) / 1000, "dlat_dx": (lat_e - lat_c) / 1000,
                "dlon_dy": (lon_n - lon_c) / 1000, "dlat_dy": (lat_n - lat_c) / 1000},
        "landcover_classes": LC_NAMES,
        "sources": {
            "elevation": "USGS 3D Elevation Program 1/3 arc-second DEM (public domain)",
            "landcover": "ESA WorldCover 10 m 2021 v200 (CC BY 4.0)",
            "vectors": f"Overture Maps Foundation release {sources.OVERTURE_RELEASE} "
                       "(includes OpenStreetMap data, ODbL)",
        },
    })
    world_path.write_text(json.dumps(world, indent=1))
    log(f"Wrote {len(tiles)} tiles ({total / 1e6:.1f} MB uncompressed) to {out}")


if __name__ == "__main__":
    main()
