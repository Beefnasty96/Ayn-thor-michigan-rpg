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
        "roads":     [{"c": class, "w": width_m, "n": name?, "p": [u,v,z, ...]}],
                      Bridge decks add "br": 1, "a": meters from the bridge's start, "pi": [point
                      indices with a pier], "rl" / "rr": left / right railing per point as a
                      string of 0 / 1 (absent = railing everywhere), "lm": 1 on a landmark bridge.
        "lm":        [towers and cables of the Mackinac Bridge etc., see add_landmark],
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
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree
from shapely.geometry import box
from shapely.geometry.polygon import orient

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bridges  # noqa: E402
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
STREET_CLASSES = {"primary", "secondary", "tertiary", "residential", "unclassified", "living_street"}
RURAL_PAVED = STREET_CLASSES | {"trunk", "motorway"}
SKIP_WATER = {"swimming_pool", "wastewater", "fountain", "reflecting_pool", "fairway"}
RIVER_WATER = {"river", "stream", "canal", "ditch", "drain"}
GABLE_CLASSES = {"", "house", "detached", "residential", "semidetached_house", "bungalow", "cabin",
                 "farm", "garage", "garages", "shed", "barn", "farm_auxiliary", "church", "chapel"}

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

def prepare_lines(reg: Region, H, seg_table, water_table, log):
    """Project roads, rails and streams, split off bridges and compute a height profile for
    each. Returns (lines, water polygons, stream crossings)."""
    region_box = box(reg.X0 - 300, reg.Y0 - 300, reg.X1 + 300, reg.Y1 + 300)
    segs = []
    d = seg_table.to_pydict()
    for k, g in enumerate(shapely.from_wkb(d["geometry"])):
        sub, cls = d["subtype"][k], d["class"][k] or "unknown"
        if sub == "road":
            width = ROAD_WIDTH.get(cls, 5.0)
            wr = d["width_rules"][k] if "width_rules" in d else None
            if wr:
                vals = [w["value"] for w in wr if w.get("value") and not w.get("between")]
                if vals and 2.0 <= vals[0] <= 40.0:
                    width = float(vals[0])
            flags = d["road_flags"][k] if "road_flags" in d else None
        elif sub == "rail":
            if cls in ("abandoned", "disused"):
                continue
            width, cls = RAIL_WIDTH, "rail"
            flags = d["rail_flags"][k] if "rail_flags" in d else None
        else:
            continue
        g = to_meters(g)
        if g.geom_type != "LineString" or g.length < 1.0 or not g.intersects(region_box):
            continue
        name = (d["names"][k] or {}).get("primary") if d.get("names") else None
        spans = bridges.flag_ranges(flags, "is_bridge")
        segs.append(dict(g=g, c=cls, w=width, n=name, sc=d["subclass"][k] if "subclass" in d else None,
                         bridge=spans, bridge_m=[(a * g.length, b * g.length) for a, b in spans],
                         tunnel=bridges.flag_ranges(flags, "is_tunnel")))
    polys, streams = bridges.water_shapes(water_table, to_meters, region_box, SKIP_WATER)
    parts, crossings = bridges.split_segments(segs, polys, streams, STREAM_WIDTH)

    wd = water_table.to_pydict()
    for k, g in enumerate(shapely.from_wkb(wd["geometry"])):
        if g.geom_type not in ("LineString", "MultiLineString"):
            continue
        cls = wd["class"][k] or "stream"
        if cls in SKIP_WATER:
            continue
        g = to_meters(g)
        for p in getattr(g, "geoms", [g]):
            parts.append(dict(g=p, c="water_" + cls, w=STREAM_WIDTH.get(cls, 3.0), br=False, sc=None,
                              n=(wd["names"][k] or {}).get("primary")))

    out = []
    for ln in parts:
        g = ln.pop("g")
        # Bridges stay whole, so both ends are known when one crosses the edge of the area.
        g = g if ln["br"] else g.intersection(region_box)
        for p in getattr(g, "geoms", [g]):
            if p.geom_type != "LineString" or p.length < (0.05 if ln["br"] else 1.0):
                continue
            xy = np.asarray(shapely.segmentize(p, bridges.STEP).coords)[:, :2]
            z = bridges.smooth(reg.sample(H, xy[:, 0], xy[:, 1]))
            out.append(dict(ln, xy=xy, z=z))
    bridges.tag_landmarks(out)
    bridges.solve_decks(reg, H, out, polys, bridges.DemPoints(TO_LL))
    log(f"  {len(out)} road / rail / stream polylines, {sum(ln['br'] for ln in out)} bridges, "
        f"{len(crossings)} stream crossings")
    return out, polys, crossings


def carve_roads(reg: Region, H, lines):
    """Flatten terrain under roads so the road ribbons sit on the ground."""
    pts, zs, hw = [], [], []
    for ln in lines:
        if ln["br"] or ln["c"].startswith("water_") or ln["w"] < CARVE_MIN_WIDTH:
            continue
        pts.append(ln["xy"])
        zs.append(ln["z"])
        hw.append(np.full(len(ln["z"]), ln["w"] / 2 + (2.0 if ln.get("sw") else 0.0)))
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


def raster_window(geoms, shape, tf, pad=2):
    """Rasterize geoms only inside their bounding window of a big grid.
    Returns (row_slice, col_slice, bool mask) or None if outside the grid."""
    if not geoms:
        return None
    minx, miny, maxx, maxy = shapely.total_bounds(geoms)
    inv = ~tf
    c0, r0 = inv * (minx, maxy)
    c1, r1 = inv * (maxx, miny)
    r0, c0 = max(int(math.floor(r0)) - pad, 0), max(int(math.floor(c0)) - pad, 0)
    r1, c1 = min(int(math.ceil(r1)) + pad, shape[0]), min(int(math.ceil(c1)) + pad, shape[1])
    if r1 <= r0 or c1 <= c0:
        return None
    sub_tf = tf * Affine.translation(c0, r0)
    m = rasterize(geoms, out_shape=(r1 - r0, c1 - c0), transform=sub_tf, fill=0, dtype="uint8").astype(bool)
    return slice(r0, r1), slice(c0, c1), m


# Long-term mean levels (IGLD 1985, m). Using fixed levels keeps the Great Lakes flat
# and identical across every 32 km pack instead of guessing them from each piece of shore.
GREAT_LAKES = {"Lake Superior": 183.4, "Lake Michigan": 176.4, "Lake Huron": 176.4,
               "Lake Saint Clair": 175.1, "Lake St. Clair": 175.1, "Lake Erie": 174.2}


def prepare_water(reg: Region, H, H0, water_table, log):
    """Water bodies. Lakes/ponds/bays get one flat level; rivers mapped as areas follow
    the terrain. Terrain is sunk under the water and a thin berm is kept just outside a
    lake so its flat surface can never hang in the air on a downhill shore.

    H0 is the ground the water levels are read from. Returns (H, bodies) where each body is (polygon_for_surface, level or None, is_big).
    level None means a draped river surface.
    """
    region_box = box(reg.X0 - 50, reg.Y0 - 50, reg.X1 + 50, reg.Y1 + 50)
    wd = water_table.to_pydict()
    lakes, rivers, great = [], [], []
    names = wd.get("names") or [None] * len(wd["geometry"])
    for g, sub, cls, nm in zip(shapely.from_wkb(wd["geometry"]), wd["subtype"], wd["class"], names):
        if g.geom_type not in ("Polygon", "MultiPolygon") or cls in SKIP_WATER:
            continue
        g = shapely.make_valid(to_meters(g)).intersection(region_box)
        if g.is_empty:
            continue
        gl = GREAT_LAKES.get((nm or {}).get("primary") or "")
        if gl is not None:
            great.append((g, gl))
        else:
            (rivers if (sub in RIVER_WATER or cls in RIVER_WATER) else lakes).append(g)
    shape = H.shape
    raster = lambda geoms: rasterize(geoms, out_shape=shape, transform=reg.h_tf, fill=0,  # noqa: E731
                                     dtype="uint8").astype(bool)
    polys = lambda geoms: [p for p in getattr(shapely.unary_union(geoms), "geoms",  # noqa: E731
                                              [shapely.unary_union(geoms)])
                           if p.geom_type == "Polygon" and p.area > 20] if geoms else []
    out = []
    def apply(geom, fn):
        w = raster_window([geom], shape, reg.h_tf)
        if w is not None:
            rs, cs, m = w
            sub = H[rs, cs]
            sub[m] = fn(sub[m], H0[rs, cs][m])

    great_polys = [(p, lv) for g, lv in great for p in polys([g])]
    if great_polys:
        # Ponds/marinas touching a Great Lake belong to it, not to a level of their own.
        gu = shapely.unary_union([p for p, _ in great_polys])
        lakes = [g for g in lakes if not g.within(gu.buffer(1.0))]
    lake_items = [(b, None) for b in polys(lakes)] + great_polys
    for b, fixed in lake_items:
        if fixed is not None:
            level = fixed
        else:
            ring = shapely.segmentize(b.exterior, 4.0)
            rz = reg.sample(H0, *np.asarray(ring.coords)[:, :2].T)
            level = float(np.percentile(rz, 5))
            w = raster_window([b], shape, reg.h_tf)
            if w is not None and w[2].sum() >= 3:
                level = min(level, float(np.median(H0[w[0], w[1]][w[2]])))
        big = b.area > 1_000_000
        # Berm: terrain within 20 m outside the shore stays above the water level.
        wb = raster_window([b.buffer(20.0)], shape, reg.h_tf)
        if wb is not None:
            rs, cs, mb = wb
            inside = rasterize([b], out_shape=mb.shape, transform=reg.h_tf * Affine.translation(cs.start, rs.start),
                               fill=0, dtype="uint8").astype(bool)
            sub = H[rs, cs]
            band = mb & ~inside
            sub[band] = np.maximum(sub[band], level + 0.15)
            sub[inside] = np.minimum(sub[inside], level - 0.5)
        core = b.buffer(-2 * S)
        if not core.is_empty:
            depth = 4.0 if big else 2.0
            apply(core, lambda cur, _orig, d=depth, lv=level: np.minimum(cur, lv - d))
        out.append((b.buffer(10.0), level, b.area > 20_000, b))
    river_polys = polys(rivers)
    for b in river_polys:
        apply(b, lambda cur, orig: np.minimum(cur, orig - 1.2))
    for b in river_polys:
        out.append((b.buffer(S), None, False, b))
    log(f"  {len(out)} water bodies ({len(river_polys)} river areas, {len(great_polys)} Great Lakes pieces)")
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


def prepare_buildings(reg: Region, H, table, tiles, log, keep_out=None):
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
            if (ti, tj) not in tiles:
                continue
            if keep_out is not None and keep_out.intersects(p):
                continue  # a mapped bridge tower: the game draws its own
            p = orient(p, sign=1.0)
            ext = np.asarray(p.exterior.coords)
            zs = reg.sample(H, ext[:, 0], ext[:, 1])
            h = building_height(rec, p.area)
            base = float(zs.min()) - 0.3
            top = max(float(zs.min()) + h, float(zs.max()) + 2.4)
            X0t, Y1t = ti * TILE, (tj + 1) * TILE
            cls = rec.get("class") or rec.get("subtype") or ""
            item = {"c": cls, "b": round(base, 2), "t": round(top, 2),
                    "o": ring_local(p.exterior.coords, X0t, Y1t),
                    "i": [ring_local(r.coords, X0t, Y1t) for r in p.interiors]}
            rect = p.minimum_rotated_rectangle
            if (cls in GABLE_CLASSES and not p.interiors and 25 <= p.area <= 450
                    and rec.get("roof_shape") in (None, "gabled", "hipped")
                    and p.area / max(rect.area, 1e-6) > 0.82):
                # Pitched roof on the footprint's rectangle; walls stop at the eaves.
                rc = np.asarray(rect.exterior.coords)[:4, :2]
                e0 = np.linalg.norm(rc[1] - rc[0])
                e1 = np.linalg.norm(rc[2] - rc[1])
                rise = 0.32 * min(e0, e1) + 0.4
                eave = max(float(zs.max()) + 2.6, top - rise)
                item["e"] = round(eave, 2)
                item["t"] = round(eave + rise, 2)
                item["g"] = ring_local(np.vstack([rc, rc[:1]]), X0t, Y1t)
            else:
                roof = []
                for t in shapely.constrained_delaunay_triangles(p).geoms:
                    roof.extend(ring_local(t.exterior.coords, X0t, Y1t))
                item["r"] = roof
            tiles[(ti, tj)]["buildings"].append(item)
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


def flag_street_edges(lines, building_table, log):
    """Mark town streets that need generated sidewalks (sw) and rural roads that get
    gravel shoulders (sh). Streets whose sidewalks are already mapped get neither."""
    cents = shapely.centroid(shapely.from_wkb(building_table.column("geometry").to_pylist()))
    cx, cy = TO_M.transform(shapely.get_x(cents), shapely.get_y(cents))
    btree = cKDTree(np.column_stack([cx, cy])) if len(cx) else None
    side = [ln["xy"] for ln in lines if ln["c"] in ("footway", "sidewalk") and ln.get("sc") == "sidewalk"]
    stree = cKDTree(np.vstack(side)) if side else None
    n_sw = n_sh = 0
    for ln in lines:
        if ln["c"] not in RURAL_PAVED or ln["br"]:
            continue
        pts = ln["xy"]
        probe = pts[:: max(1, len(pts) // 6)]
        urban = btree is not None and np.mean([len(v) for v in btree.query_ball_point(probe, 60.0)]) >= 3
        mapped = False
        if stree is not None:
            d, _ = stree.query(pts, k=1, distance_upper_bound=ln["w"] / 2 + 8.0)
            mapped = np.isfinite(d).mean() > 0.4
        if urban and ln["c"] in STREET_CLASSES and not mapped:
            ln["sw"] = True
            n_sw += 1
        elif not urban:
            ln["sh"] = True
            n_sh += 1
    # A bridge between streets with sidewalks has them too.
    walk = {bridges.node_key(ln["xy"][e]) for ln in lines if ln.get("sw") for e in (0, -1)}
    for ln in lines:
        if ln["br"] and ln["c"] in STREET_CLASSES and any(bridges.node_key(ln["xy"][e]) in walk for e in (0, -1)):
            ln["sw"] = True
    log(f"  sidewalks generated on {n_sw} streets, shoulders on {n_sh} rural roads")


def add_landmark(tiles, part):
    """Store a bridge tower or cable in the tile(s) it stands in, in tile coordinates."""
    if part["k"] == "tower":
        t = (int(part["x"] // TILE), int(part["y"] // TILE))
        if t in tiles:
            tiles[t].setdefault("lm", []).append({
                "k": "tower", "p": [round(part["x"] - t[0] * TILE, 2), round((t[1] + 1) * TILE - part["y"], 2)],
                "d": [round(part["dx"], 4), round(-part["dy"], 4)], "hw": part["hw"],
                "z0": round(part["z0"], 2), "z1": round(part["z1"], 2)})
        return
    p = np.asarray(part["p"])
    for q in range(len(p) - 1):
        m = (p[q] + p[q + 1]) / 2
        t = (int(m[0] // TILE), int(m[1] // TILE))
        if t not in tiles:
            continue
        rec = {"k": "cable", "r": part["r"], "p": [
            round(float(v), 2) for e in (p[q], p[q + 1]) for v in (e[0] - t[0] * TILE, (t[1] + 1) * TILE - e[1], e[2])]}
        if part["h"] is not None:
            rec["h"] = round(float(part["h"][q]), 2)
        tiles[t].setdefault("lm", []).append(rec)


def build_area(reg: Region, cache: Path, log, keep=None):
    """Build every tile of `reg` (or only those in `keep`). Returns a dict with the
    per-tile vectors plus the height and land cover grids needed to write them."""
    bbox = reg.lonlat_bbox()
    log(f"Region tiles {reg.i0}..{reg.i1} x {reg.j0}..{reg.j1}, lon/lat bbox {tuple(round(v, 4) for v in bbox)}")
    log("Land cover (ESA WorldCover 2021)")
    L = build_landcover(reg, log)
    log("Elevation (USGS 3DEP 1/3 arc-second)")
    H = build_heights(reg, log)

    log("Overture Maps vectors")
    tables = {}
    for layer in ("segment", "water", "building", "place"):
        tables[layer] = sources.fetch_overture(layer, bbox, cache)
        log(f"  {layer}: {tables[layer].num_rows} features")

    raw = H.copy()
    lines, wet_polys, crossings = prepare_lines(reg, H, tables["segment"], tables["water"], log)
    flag_street_edges(lines, tables["building"], log)
    H = carve_roads(reg, H, lines)
    # Water levels come from the ground as surveyed: a raised approach must not lift the river.
    H0 = np.minimum(raw, H)
    H = bridges.clear_under(reg, H, raw, lines, crossings, S)
    H, water = prepare_water(reg, H, H0, tables["water"], log)
    landmarks = bridges.locate_landmarks(lines, wet_polys, TO_M)
    bridges.dress(reg, H, lines)

    tiles = {(i, j): {"roads": [], "buildings": [], "water": [], "places": []}
             for i in range(reg.i0, reg.i1 + 1) for j in range(reg.j0, reg.j1 + 1)
             if keep is None or (i, j) in keep}

    footprints = prepare_buildings(reg, H, tables["building"], tiles, log,
                                   bridges.landmark_zone(landmarks, wet_polys))
    # Roads: re-sample z on the carved terrain (keeps bridges as computed).
    for ln in lines:
        z = ln["z"] if ln["br"] else np.maximum(ln["z"], reg.sample(H, ln["xy"][:, 0], ln["xy"][:, 1]))
        for (ti, tj), a, b in split_by_tile(reg, ln["xy"], z):
            if (ti, tj) not in tiles or b - a < 2:
                continue
            X0t, Y1t = ti * TILE, (tj + 1) * TILE
            p = []
            for (x, y), zz in zip(ln["xy"][a:b], z[a:b]):
                p += [round(float(x - X0t), 2), round(float(Y1t - y), 2), round(float(zz), 2)]
            rec = {"c": ln["c"], "w": ln["w"], "p": p}
            if ln["br"]:
                rec["br"] = 1
                rec["a"] = round(float(ln["d"][a]), 1)
                for side in ("rl", "rr"):
                    if not ln[side][a:b].all():
                        rec[side] = "".join("1" if v else "0" for v in ln[side][a:b])
                piers = np.flatnonzero(ln["pier"][a:b])
                if len(piers):
                    rec["pi"] = piers.tolist()
                if ln.get("lm"):
                    rec["lm"] = 1
            if ln.get("sw"):
                rec["sw"] = 1
            elif ln.get("sh"):
                rec["sh"] = 1
            if ln["n"]:
                rec["n"] = ln["n"]
            tiles[(ti, tj)]["roads"].append(rec)

    for part in bridges.landmark_parts(landmarks):
        add_landmark(tiles, part)

    # Water surfaces, triangulated per tile.
    for (ti, tj), t in tiles.items():
        tb = box(ti * TILE, tj * TILE, (ti + 1) * TILE, (tj + 1) * TILE)
        X0t, Y1t = ti * TILE, (tj + 1) * TILE
        for surf, level, _big, _orig in water:
            part = surf.intersection(tb)
            if part.is_empty:
                continue
            tri = []
            for poly in getattr(part, "geoms", [part]):
                if poly.geom_type != "Polygon" or poly.area < 1:
                    continue
                if level is None:
                    poly = shapely.segmentize(poly, 6.0)
                for tr in shapely.constrained_delaunay_triangles(poly).geoms:
                    if level is None:
                        c = np.asarray(tr.exterior.coords)[:-1, :2]
                        zz = reg.sample(H0, c[:, 0], c[:, 1]) - 0.3
                        for (x, y), z3 in zip(c, zz):
                            tri += [round(float(x - X0t), 2), round(float(Y1t - y), 2), round(float(z3), 2)]
                    else:
                        tri.extend(ring_local(tr.exterior.coords, X0t, Y1t))
            if tri:
                t["water"].append({"t3": tri} if level is None else {"z": round(level, 2), "t": tri})

    # Places (shops, schools, gas stations ...) for later loot spawns.
    pd = tables["place"].to_pydict()
    for k, g in enumerate(shapely.from_wkb(pd["geometry"])):
        if g.geom_type != "Point" or (pd["confidence"][k] or 0) < 0.5:
            continue
        x, y = TO_M.transform(g.x, g.y)
        ti, tj = reg.tile_of(x, y)
        if (ti, tj) not in tiles:
            continue
        name = (pd["names"][k] or {}).get("primary") or ""
        z = float(reg.sample(H, x, y))
        tiles[(ti, tj)]["places"].append({
            "n": name, "k": pd["basic_category"][k] or "",
            "p": [round(x - ti * TILE, 2), round((tj + 1) * TILE - y, 2), round(z, 2)]})

    # Mark land cover cells under roads and buildings as "no vegetation", and make
    # mapped water bodies water.
    road_shapes = [shapely.LineString(ln["xy"]).buffer(ln["w"] / 2 + 1.0, quad_segs=2, cap_style="flat")
                   for ln in lines if not ln["c"].startswith("water_")]
    stream_shapes = [shapely.LineString(ln["xy"]).buffer(ln["w"] / 2, quad_segs=2)
                     for ln in lines if ln["c"].startswith("water_")]
    # Rasterize in chunks: rasterio turns every shape into Python coordinate lists, which
    # for a city's half a million buildings would otherwise take gigabytes at once.
    def chunks():
        for k in range(0, len(road_shapes), 20000):
            yield road_shapes[k:k + 20000]
        for k in range(0, len(footprints), 20000):
            yield [f.buffer(1.5, quad_segs=2, join_style="mitre") for f in footprints[k:k + 20000]]
    for chunk in chunks():
        mask = rasterize(chunk, out_shape=L.shape, transform=reg.lc_tf, fill=0, dtype="uint8",
                         all_touched=True).astype(bool)
        L[mask] |= NO_VEG
        del mask, chunk
    # Sand beaches along lakes and the bay (wider on big water).
    for _surf, level, sizable, orig in water:
        if level is None or not sizable:
            continue
        width = 28.0 if orig.area > 1_000_000 else 8.0
        w = raster_window([orig.buffer(width)], L.shape, reg.lc_tf)
        if w is not None:
            sub = L[w[0], w[1]]
            sub[w[2] & ((sub & NO_VEG) == 0) & ((sub & 127) != 5)] = 6
    wshapes = [orig for *_r, orig in water] + stream_shapes
    if wshapes:
        wmask = rasterize(wshapes, out_shape=L.shape, transform=reg.lc_tf, fill=0, dtype="uint8").astype(bool)
        L[wmask] = 8 | NO_VEG

    return {"tiles": tiles, "H": H, "L": L, "lines": lines, "water": water}


def is_open_water(t, lc):
    """A tile with nothing but water on it (open Great Lakes) - the game draws those itself."""
    if t["roads"] or t["buildings"] or t["places"]:
        return False
    cls = lc & 127
    return bool(np.all((cls == 8) | (cls == 0)))


def write_tiles(reg: Region, res, sink, outside_water=False):
    """Encode each tile and hand (name, bytes) to sink. Returns (written ids, water ids, bytes).
    Water ids are (i, j, level). With outside_water, tiles of the area that are not part of
    the map (beyond the state line) but are open water are listed as water too, so the
    Great Lakes don't end in a void at the border."""
    H, L = res["H"], res["L"]
    written, water, total = [], [], 0
    default = water_level_of(res)
    lakes = [(orig, lv) for _s, lv, _b, orig in res["water"] if lv is not None and orig.area > 1_000_000]
    tree = shapely.STRtree([o for o, _ in lakes]) if lakes else None

    def level_at(ti, tj):
        if tree is not None:
            c = shapely.Point((ti + 0.5) * TILE, (tj + 0.5) * TILE)
            hits = tree.query(c.buffer(800))
            if len(hits):
                return round(float(min((lakes[h] for h in hits), key=lambda o: o[0].distance(c))[1]), 2)
        return default

    for (ti, tj), t in res["tiles"].items():
        r0 = (reg.j1 - tj) * N
        c0 = (ti - reg.i0) * N
        lc = L[r0:r0 + N, c0:c0 + N].astype(np.uint8)
        if is_open_water(t, lc):
            water.append((ti, tj, level_at(ti, tj)))
            continue
        hh = np.clip(np.round(H[r0:r0 + N + 1, c0:c0 + N + 1] * 100), 0, 65535).astype("<u2")
        b = b"MIT1" + struct.pack("<HHii", N, 0, ti, tj) + hh.tobytes() + lc.tobytes()
        js = json.dumps(t, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
        sink(f"{ti}_{tj}.bin", b)
        sink(f"{ti}_{tj}.json", js)
        written.append((ti, tj))
        total += len(b) + len(js)
    if outside_water:
        empty = {"roads": [], "buildings": [], "places": []}
        for ti in range(reg.i0, reg.i1 + 1):
            for tj in range(reg.j0, reg.j1 + 1):
                if (ti, tj) in res["tiles"]:
                    continue
                r0, c0 = (reg.j1 - tj) * N, (ti - reg.i0) * N
                if is_open_water(empty, L[r0:r0 + N, c0:c0 + N]):
                    water.append((ti, tj, level_at(ti, tj)))
    return written, water, total


def water_level_of(res, default=176.4):
    """Typical level of the big water (Great Lakes) in this area, for open-water tiles."""
    levels = [lv for _s, lv, _b, orig in res["water"] if lv is not None and orig.area > 5_000_000]
    return round(float(np.median(levels)), 2) if levels else default


def geo_info(reg: Region):
    cx, cy = (reg.X0 + reg.X1) / 2, (reg.Y0 + reg.Y1) / 2
    lon_c, lat_c = TO_LL.transform(cx, cy)
    lon_e, lat_e = TO_LL.transform(cx + 1000, cy)
    lon_n, lat_n = TO_LL.transform(cx, cy + 1000)
    return {"x0": cx, "y0": cy, "lon0": lon_c, "lat0": lat_c,
            "dlon_dx": (lon_e - lon_c) / 1000, "dlat_dx": (lat_e - lat_c) / 1000,
            "dlon_dy": (lon_n - lon_c) / 1000, "dlat_dy": (lat_n - lat_c) / 1000}


SOURCES = {
    "elevation": "USGS 3D Elevation Program 1/3 arc-second DEM (public domain)",
    "landcover": "ESA WorldCover 10 m 2021 v200 (CC BY 4.0)",
    "vectors": f"Overture Maps Foundation release {sources.OVERTURE_RELEASE} (includes OpenStreetMap data, ODbL)",
}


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
    res = build_area(reg, args.cache, log)
    out = args.out
    out.mkdir(parents=True, exist_ok=True)
    written, _water, total = write_tiles(reg, res, lambda name, data: (out / name).write_bytes(data))

    # World manifest: tile range, spawn, and a local lon/lat approximation for the HUD.
    if args.spawn:
        sx, sy = TO_M.transform(*args.spawn)
    else:
        sx, sy = (reg.X0 + reg.X1) / 2, (reg.Y0 + reg.Y1) / 2
    # Start the player on the nearest street rather than inside a building.
    street = [ln["xy"] for ln in res["lines"] if ln["c"] in STREET_CLASSES and not ln["br"]]
    if street:
        pts = np.vstack(street)
        k = int(np.argmin((pts[:, 0] - sx) ** 2 + (pts[:, 1] - sy) ** 2))
        sx, sy = float(pts[k, 0]), float(pts[k, 1])
    world_path = out.parent / "world.json"
    world = json.loads(world_path.read_text()) if world_path.exists() else {}
    known = {tuple(x) for x in world.get("tiles", [])} | set(written)
    world.update({
        "format": 1, "crs": CRS, "tile_size": TILE, "grid": N,
        "tiles": sorted([list(k) for k in known]),
        "spawn": [round(sx, 2), round(sy, 2)],
        "geo": geo_info(reg),
        "landcover_classes": LC_NAMES,
        "sources": SOURCES,
    })
    world_path.write_text(json.dumps(world, indent=1))
    log(f"Wrote {len(written)} tiles ({total / 1e6:.1f} MB uncompressed) to {out}")


if __name__ == "__main__":
    main()
