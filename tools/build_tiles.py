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
      uint16   M (land cover cells per edge, 256; 0 in old files = N)
      int32    i, int32 j
      uint16   heights[(N+1)*(N+1)]  centimeters above sea level, row 0 = north edge,
                                     post (r, c) is at (c*S, r*S) from the tile's NW corner
      uint8    landcover[M*M]        class id (see ground.py) | 0x80 if no vegetation
                                     (road / building footprint), row 0 = north

  {i}_{j}.json  vectors in tile-local game coordinates:
      u = meters east of the tile's west edge, v = meters south of its north edge,
      z = meters above sea level. In Godot a point is Vector3(u, z, v).
      {
        "roads":     [{"c": class, "w": width_m, "n": name?, "p": [u,v,z, ...]}],
                      Bridge decks add "br": 1, "a": meters from the bridge's start, "pi": [point
                      indices with a pier], "rl" / "rr": left / right railing per point as a
                      string of 0 / 1 (absent = railing everywhere), "lm": 1 on a landmark bridge.
                      One-way roads have "ow": 1 (along "p") or -1 (against it), ramps "lk": 1.
        "lm":        [towers and cables of the Mackinac Bridge etc., see add_landmark],
        "buildings": [{"c": class, "b": base_z, "t": roof_z, "o": [u,v,...], "i": [[u,v,...]], "r": [u,v,...]}],
                      Small streams are here too, "c": "water_stream" etc., drawn on the ground:
                      "p" runs downstream, "v" speed in m/s, "ws" width per point if it varies.
        "water":     [{"k": "g" / "l" / "p" (Great Lake, lake, pond), "z": level, "t": [u,v, ...triangles]},
                      {"k": "r" (river), "v": [u,v,z, current east, south in m/s, ...], "i": [triangles]}],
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
import ground  # noqa: E402
import sources  # noqa: E402
import water  # noqa: E402

TILE = 1000.0
N = 128
S = TILE / N  # 7.8125 m between height posts
M = 256
C = TILE / M  # 3.9 m land cover cells
CRS = "EPSG:3078"

TO_M = Transformer.from_crs("EPSG:4326", CRS, always_xy=True)
TO_LL = Transformer.from_crs(CRS, "EPSG:4326", always_xy=True)

NO_VEG = 0x80

ROAD_WIDTH = {
    "motorway": 22.0, "trunk": 16.0, "primary": 11.0, "secondary": 9.0, "tertiary": 8.0,
    "residential": 7.0, "living_street": 6.0, "unclassified": 6.5, "service": 4.5,
    "pedestrian": 5.0, "track": 3.5, "footway": 2.0, "sidewalk": 2.0, "crosswalk": 3.0,
    "path": 1.8, "cycleway": 2.5, "steps": 2.0, "bridleway": 2.0, "unknown": 5.0,
}
LINK_WIDTH = {"motorway": 7.5, "trunk": 7.5, "primary": 6.5}                 # ramps
ONE_WAY_WIDTH = {"motorway": 15.5, "trunk": 11.5, "primary": 10.0}            # one side of a divided road
RAIL_WIDTH = 3.2
CARVE_MIN_WIDTH = 4.0  # only carve terrain for roads at least this wide
STREET_CLASSES = {"primary", "secondary", "tertiary", "residential", "unclassified", "living_street"}
RURAL_PAVED = STREET_CLASSES | {"trunk", "motorway"}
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


def road_width(cls, link, one_way, rules=None) -> float:
    """Width of a road in meters: mapped, or usual for its kind."""
    vals = [w["value"] for w in rules or [] if w.get("value") and not w.get("between")]
    if vals and 2.0 <= vals[0] <= 40.0:
        return float(vals[0])
    width = ROAD_WIDTH.get(cls, 5.0)
    if link:
        return LINK_WIDTH.get(cls, min(width, 6.0))
    return ONE_WAY_WIDTH.get(cls, width) if one_way else width


def one_way(rules) -> int:
    """1: only along the road's points, -1: only against them, 0: both ways."""
    for r in rules or []:
        w = r["when"] or {}
        if (r["access_type"] == "denied" and w.get("heading") and not r["between"]
                and not any(w.get(k) for k in ("mode", "using", "vehicle", "during"))):
            return 1 if w["heading"] == "backward" else -1
    return 0


class Region:
    def __init__(self, i0, j0, i1, j1):
        self.i0, self.j0, self.i1, self.j1 = i0, j0, i1, j1
        self.X0, self.Y0 = i0 * TILE, j0 * TILE
        self.X1, self.Y1 = (i1 + 1) * TILE, (j1 + 1) * TILE
        self.nx, self.ny = (i1 - i0 + 1) * N, (j1 - j0 + 1) * N
        # Height posts sit on cell corners, land cover cells between them.
        self.h_tf = Affine(S, 0, self.X0 - S / 2, 0, -S, self.Y1 + S / 2)
        self.lc_tf = Affine(C, 0, self.X0, 0, -C, self.Y1)
        self.lc_shape = ((j1 - j0 + 1) * M, (i1 - i0 + 1) * M)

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


# ---------------------------------------------------------------- vectors

def prepare_lines(reg: Region, wide: Region, H, seg_table, water_table, riv, log):
    """Project roads and rails, split off bridges and compute a height profile for each.
    `wide` (heights `H`): the region and what is around it, so that both sides of its edge agree
    on ramps and bridges that lie across. Returns (lines, water polygons)."""
    region_box = box(reg.X0 - 450, reg.Y0 - 450, reg.X1 + 450, reg.Y1 + 450)
    segs = []
    d = seg_table.to_pydict()
    legs = bridges.count_legs(d)
    for k, g in enumerate(shapely.from_wkb(d["geometry"])):
        sub, cls = d["subtype"][k], d["class"][k] or "unknown"
        way = link = 0
        if sub == "road":
            way, link = one_way(d["access_restrictions"][k]), d["subclass"][k] == "link"
            width = road_width(cls, link, way, d["width_rules"][k])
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
        segs.append(dict(g=g, c=cls, w=width, n=name, sc=d["subclass"][k], ow=way,
                         lv=[(r["value"], *(r["between"] or (0.0, 1.0))) for r in d["level_rules"][k] or []],
                         joints=[c["at"] * g.length for c in d["connectors"][k] or [] if legs[c["connector_id"]] >= 3],
                         bridge=spans, bridge_m=[(a * g.length, b * g.length) for a, b in spans],
                         tunnel=bridges.flag_ranges(flags, "is_tunnel")))
    polys = bridges.water_areas(water_table, to_meters, region_box, water.SKIP)
    parts = bridges.split_segments(segs, polys, riv.crossable(bridges.STREAMS))

    out = []
    for ln in parts:
        g = ln.pop("g")
        # Bridges stay whole, so both ends are known when one crosses the edge of the area.
        g = g if ln["br"] else g.intersection(region_box)
        for p in getattr(g, "geoms", [g]):
            if p.geom_type != "LineString" or p.length < (0.05 if ln["br"] else 1.0):
                continue
            xy = np.asarray(shapely.segmentize(p, bridges.STEP).coords)[:, :2]
            z = bridges.smooth(wide.sample(H, xy[:, 0], xy[:, 1]))
            out.append(dict(ln, xy=xy, z=z))
    bridges.tag_landmarks(out)
    bridges.solve_decks(wide, H, out, polys, bridges.DemPoints(TO_LL))
    bridges.clear_crossings(out, log)
    log(f"  {len(out)} road / rail polylines, {sum(ln['br'] for ln in out)} bridges")
    return out, polys


def carve_roads(reg: Region, H, lines):
    """Flatten terrain under roads so the road ribbons sit on the ground. Returns the ground and
    which posts carry a road."""
    road = np.zeros(H.size, bool)
    pts, zs, hw = [], [], []
    for ln in lines:
        if ln["w"] < CARVE_MIN_WIDTH:
            continue
        half = np.full(len(ln["z"]), ln["w"] / 2 + (2.0 if ln.get("sw") else 0.0))
        if ln["br"]:
            on = bridges.abutment_points(ln)          # solid ground under the ends of a deck
            half -= 1.0
        else:
            on = np.ones(len(half), bool)
            if "under" in ln:                         # whole grid cells of flat ground under a bridge
                half = half + np.where(ln["under"], 1.2 * S - 1.0, 0.0)
        pts.append(ln["xy"][on])
        zs.append(ln["z"][on])
        hw.append(half[on])
    if not pts:
        return H, road.reshape(H.shape)
    pts, zs, hw = np.vstack(pts), np.concatenate(zs), np.concatenate(hw)
    blend = 10.0
    rr, cc = np.mgrid[0:reg.ny + 1, 0:reg.nx + 1]
    posts = np.column_stack([reg.X0 + cc.ravel() * S, reg.Y1 - rr.ravel() * S])
    # The road whose edge is nearest decides: a wide one reaches further than a narrow one.
    gap, best = np.full(H.size, np.inf), np.zeros(H.size, np.int64)
    limits = [0.0, 4.2, 6.5, 10.0, np.inf]
    for lo, hi in zip(limits, limits[1:]):
        some = np.flatnonzero((hw > lo) & (hw <= hi))
        if not len(some):
            continue
        dist, idx = cKDTree(pts[some]).query(posts, k=1, distance_upper_bound=hw[some].max() + 1 + blend)
        hit = np.flatnonzero(np.isfinite(dist))
        at = some[idx[hit]]
        g = dist[hit] - hw[at]
        nearer = g < gap[hit]
        gap[hit[nearer]], best[hit[nearer]] = g[nearer], at[nearer]
    ok = np.flatnonzero(gap < 1.0 + blend)
    flat = H.ravel().copy()
    t = np.clip((gap[ok] - 1.0) / blend, 0, 1)
    t = t * t * (3 - 2 * t)
    flat[ok] = (zs[best[ok]] - 0.05) * (1 - t) + flat[ok] * t
    road[ok[gap[ok] < 1.5]] = True
    return flat.reshape(H.shape), road.reshape(H.shape)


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


def thin(p, tol=(0.25, 0.25, 0.03, 0.4)):
    """Drop points of a polyline (rows: x, y, z, width) that lie on the line without them."""
    keep, a = [0], 0
    while a < len(p) - 1:
        b = a + 1
        while b + 1 < len(p) and b - a < 16:
            q = p[a:b + 2]
            t = np.linspace(0, 1, len(q))[:, None]
            if (np.abs(q[0] * (1 - t) + q[-1] * t - q) > tol).any():
                break
            b += 1
        keep.append(b)
        a = b
    return p[keep]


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


def build_area(reg: Region, cache: Path, log, keep=None, rivers=None, nhd=None):
    """Build every tile of `reg` (or only those in `keep`). Returns a dict with the
    per-tile vectors plus the height and land cover grids needed to write them.
    rivers: folder with the solved rivers of the whole state (tools/rivers.py); without it they
    are solved for this area only."""
    bbox = reg.lonlat_bbox()
    log(f"Region tiles {reg.i0}..{reg.i1} x {reg.j0}..{reg.j1}, lon/lat bbox {tuple(round(v, 4) for v in bbox)}")
    log("Land cover (ESA WorldCover 2021)")
    L = ground.worldcover(reg.lc_shape, reg.lc_tf, CRS, bbox, log)
    log("Elevation (USGS 3DEP 1/3 arc-second)")
    wide = Region(reg.i0 - 1, reg.j0 - 1, reg.i1 + 1, reg.j1 + 1)
    around = build_heights(wide, log)
    H = around[N:-N, N:-N].copy()

    log("Overture Maps vectors")
    tables = {}
    for layer in ("segment", "water", "building", "place", "land_use", "land", "infrastructure"):
        tables[layer] = sources.fetch_overture(layer, bbox, cache)
        log(f"  {layer}: {tables[layer].num_rows} features")

    raw = H.copy()
    riv = water.Rivers(rivers, (reg.X0 - 300, reg.Y0 - 300, reg.X1 + 300, reg.Y1 + 300), bbox, nhd, cache, log)
    lines, wet_polys = prepare_lines(reg, wide, around, tables["segment"], tables["water"], riv, log)
    flag_street_edges(lines, tables["building"], log)
    H, road_posts = carve_roads(reg, H, lines)
    # Water levels come from the ground as surveyed: a raised approach must not lift the river.
    H0 = np.minimum(raw, H)
    H = bridges.clear_under(reg, H, lines, S)
    H, bodies, streams = water.shape_ground(reg, S, H, H0, tables["water"], riv, road_posts, to_meters, reg.sample, log)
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
            if ln["ow"]:
                rec["ow"] = ln["ow"]
            if ln["sc"] == "link":
                rec["lk"] = 1
            if ln["n"]:
                rec["n"] = ln["n"]
            tiles[(ti, tj)]["roads"].append(rec)

    # Small streams: the game lays them on the ground.
    for ln in streams:
        for (ti, tj), a, b in split_by_tile(reg, ln["xy"], ln["z"]):
            if (ti, tj) not in tiles or b - a < 2:
                continue
            pts = thin(np.column_stack([ln["xy"], ln["z"], ln["w"]])[a:b])
            X0t, Y1t = ti * TILE, (tj + 1) * TILE
            p = np.round(np.column_stack([pts[:, 0] - X0t, Y1t - pts[:, 1], pts[:, 2]]), 2).ravel().tolist()
            rec = {"c": "water_" + ln["c"], "w": round(float(pts[:, 3].mean()), 1), "v": round(ln["v"], 2), "p": p}
            if np.ptp(pts[:, 3]) > 0.4:
                rec["ws"] = np.round(pts[:, 3], 1).tolist()
            if ln["n"]:
                rec["n"] = ln["n"]
            tiles[(ti, tj)]["roads"].append(rec)

    for part in bridges.landmark_parts(landmarks):
        add_landmark(tiles, part)

    water.tile_water(bodies, tiles, TILE, log)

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

    paint_ground(reg, L, tables, lines, footprints, bodies, streams)
    return {"tiles": tiles, "H": H, "L": L, "lines": lines, "water": bodies}


def paint_ground(reg: Region, L, tables, lines, footprints, bodies, streams):
    """Refine the land cover: mapped land uses, sand along the shore, water where the mapped
    water is, and no plants under roads and buildings."""
    def burn(shapes, **kw):
        # In chunks: rasterio turns every shape into Python coordinate lists, which for a
        # city's half a million buildings would otherwise take gigabytes at once.
        mask = np.zeros(L.shape, bool)
        for k in range(0, len(shapes), 20000):
            mask |= rasterize(shapes[k:k + 20000], out_shape=L.shape, transform=reg.lc_tf, fill=0, dtype="uint8",
                              **kw).astype(bool)
        return mask

    houses = burn(footprints) if footprints else np.zeros(L.shape, bool)
    sea = [b["g"].simplify(50).buffer(2500, quad_segs=3) for b in bodies if b["kind"] == water.GREAT]
    near = ground.bare_ground(L, houses, burn(sea) if sea else np.zeros(L.shape, bool), C)
    ground.paint_uses(L, reg.lc_tf, {k: tables[k] for k in ("land_use", "land", "infrastructure")}, to_meters)
    ground.town_or_country(L, houses, near, C)
    for b in bodies:                                          # beaches (wider on big water)
        if b["level"] is None or b["kind"] == water.POND:
            continue
        w = water.raster_window([b["g"].buffer(28.0 if b["area"] > 1_000_000 else 7.0)], L.shape, reg.lc_tf)
        if w is not None:
            sub = L[w[0], w[1]]
            sub[w[2] & ~np.isin(sub, (ground.ASPHALT, ground.PAVING, ground.ROCK, ground.LAWN))] = ground.SAND
    rivers_wet = [b["g"] for b in bodies if b["level"] is None or b["kind"] == water.POND]
    if rivers_wet:
        m = burn([g.buffer(4.0) for g in rivers_wet])
        L[m & ~np.isin(L, (ground.ASPHALT, ground.PAVING, ground.SAND))] = ground.BANK
    beside = [shapely.LineString(ln["xy"]).buffer(float(ln["w"].mean()) / 2 + 1.2, quad_segs=2) for ln in streams]
    if beside:
        L[burn(beside)] = ground.BANK
        L[burn(beside, all_touched=True)] |= NO_VEG               # no tree may stand in the water
    paved = [shapely.LineString(ln["xy"]).buffer(ln["w"] / 2 + 1.0, quad_segs=2, cap_style="flat") for ln in lines]
    if paved:
        L[burn(paved, all_touched=True)] |= NO_VEG
    if footprints:
        L[burn([f.buffer(1.5, quad_segs=2, join_style="mitre") for f in footprints])] |= NO_VEG
    if bodies:
        wet = [b["g"] for b in bodies]
        L[burn(wet)] = ground.WATER
        L[burn(wet, all_touched=True)] |= NO_VEG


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
    lakes = [(b["g"], b["level"]) for b in res["water"] if b["level"] is not None and b["area"] > 1_000_000]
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
        r1, c1 = (reg.j1 - tj) * M, (ti - reg.i0) * M
        lc = L[r1:r1 + M, c1:c1 + M].astype(np.uint8)
        if is_open_water(t, lc):
            water.append((ti, tj, level_at(ti, tj)))
            continue
        hh = np.clip(np.round(H[r0:r0 + N + 1, c0:c0 + N + 1] * 100), 0, 65535).astype("<u2")
        b = b"MIT1" + struct.pack("<HHii", N, M, ti, tj) + hh.tobytes() + lc.tobytes()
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
                r0, c0 = (reg.j1 - tj) * M, (ti - reg.i0) * M
                if is_open_water(empty, L[r0:r0 + M, c0:c0 + M]):
                    water.append((ti, tj, level_at(ti, tj)))
    return written, water, total


def water_level_of(res, default=176.4):
    """Typical level of the big water (Great Lakes) in this area, for open-water tiles."""
    levels = [b["level"] for b in res["water"] if b["level"] is not None and b["area"] > 5_000_000]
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
    "rivers": "USGS NHDPlus High Resolution: flow direction, mean flow and speed (public domain)",
    "vectors": f"Overture Maps Foundation release {sources.OVERTURE_RELEASE} (includes OpenStreetMap data, ODbL)",
}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--tiles", nargs=4, type=int, metavar=("I0", "J0", "I1", "J1"), required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--cache", type=Path, default=Path.home() / "mm-cache")
    ap.add_argument("--spawn", nargs=2, type=float, metavar=("LON", "LAT"))
    ap.add_argument("--rivers", help="folder with rivers.parquet and water.parquet (tools/rivers.py solve)")
    ap.add_argument("--nhd", help="folder with USGS NHDPlus data (tools/rivers.py nhd), used without --rivers")
    args = ap.parse_args()

    t0 = time.time()
    log = lambda m: print(f"[{time.time() - t0:6.1f}s] {m}", flush=True)  # noqa: E731
    reg = Region(*args.tiles)
    res = build_area(reg, args.cache, log, rivers=args.rivers, nhd=args.nhd)
    out = args.out
    out.mkdir(parents=True, exist_ok=True)
    written, water_ids, total = write_tiles(reg, res, lambda name, data: (out / name).write_bytes(data))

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
    open_water = {tuple(x[:2]): x for x in world.get("water", [])} | {tuple(x[:2]): list(x) for x in water_ids}
    world.update({
        "format": 1, "crs": CRS, "tile_size": TILE, "grid": N,
        "tiles": sorted([list(k) for k in known]),
        "water": [open_water[k] for k in sorted(open_water)],          # open water: the game draws it at this level
        "spawn": [round(sx, 2), round(sy, 2)],
        "geo": geo_info(reg),
        "landcover_classes": ground.NAMES,
        "sources": SOURCES,
    })
    world_path.write_text(json.dumps(world, indent=1))
    log(f"Wrote {len(written)} tiles ({total / 1e6:.1f} MB uncompressed) to {out}")


if __name__ == "__main__":
    main()
