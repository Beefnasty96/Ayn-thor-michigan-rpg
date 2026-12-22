#!/usr/bin/env python3
"""Works out Michigan's rivers and streams as one connected system, so water always runs
downhill in its real direction and meets the next river or lake at the same height.

  * Where: the rivers, streams, ditches and lakes of Overture Maps (OpenStreetMap).
  * Which way and how much: USGS NHDPlus High Resolution gives the flow direction, mean flow
    (m3/s) and speed of every mapped stream. The flow sets the width.
  * How high: the USGS 10 m elevation grid along every line. From the sources down to the Great
    Lakes the water never rises: bumps such as road embankments are cut through, pits are
    filled, lakes stay flat, and everything that meets shares one height.

The whole state is solved at once and saved, so neighbouring map packs always agree:

  python3 tools/rivers.py nhd   --out nhd/                 # 1.2 GB from USGS (S3)
  python3 tools/rivers.py solve --nhd nhd/ --out rivers/   # rivers.parquet + water.parquet

rivers.parquet has a row per line: id, part, class, name, flow speed v (m/s), and the points
in EPSG:3078 meters in flow direction with the water level z and width w at each.
water.parquet has a row per water polygon: id, kind (lake / river) and level (NaN for a river).
"""
from __future__ import annotations

import argparse
import sys
import time
import urllib.request
import warnings
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow as pa
import pyarrow.parquet as pq
import rasterio
import shapely
from numba import njit
from pyproj import Transformer
from rasterio.windows import Window
from scipy.ndimage import minimum_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sources  # noqa: E402

CRS = "EPSG:3078"
TO_M = Transformer.from_crs("EPSG:4326", CRS, always_xy=True)
TO_LL = Transformer.from_crs(CRS, "EPSG:4326", always_xy=True)

MICHIGAN = (-90.6, 41.6, -82.0, 48.4)
NHD_URL = ("https://prd-tnm.s3.amazonaws.com/StagedProducts/Hydrography/NHDPlusHR/VPU/Current/GDB/"
           "NHDPLUS_H_{0}_HU4_GDB.zip")
NHD_BASINS = ["0401", "0402", "0403", "0404", "0405", "0406", "0407", "0408", "0409", "0410"]

LINES = {"river", "stream", "canal", "ditch", "drain", "tidal_channel"}
SKIP = {"swimming_pool", "wastewater", "sewage", "fountain", "reflecting_pool", "fairway", "salt_pond"}
RIVER_AREA = {"river", "stream", "canal", "ditch", "drain", "tidal_channel"}
# Mean flow (m3/s) assumed where USGS has no stream, and the range of widths (m) by class.
DEFAULT_FLOW = {"river": 2.5, "canal": 1.0, "stream": 0.08, "drain": 0.06, "ditch": 0.04}
WIDTHS = {"river": (5.0, 45.0), "canal": (4.0, 25.0), "stream": (1.8, 12.0), "drain": (1.5, 7.0), "ditch": (1.4, 6.0)}

# Long-term mean levels (IGLD 1985, m). Fixed, so the Great Lakes are flat everywhere.
GREAT_LAKES = {"Lake Superior": 183.4, "Lake Michigan": 176.4, "Lake Huron": 176.4,
               "Lake Saint Clair": 175.1, "Lake St. Clair": 175.1, "Lake Erie": 174.2}

STEP = 10.0          # meters between points along a line
JOIN = 14.0          # a line ending this close to a lake runs into it


def to_meters(geom):
    return shapely.transform(shapely.force_2d(geom),
                             lambda xy: np.column_stack(TO_M.transform(xy[:, 0], xy[:, 1])))


# ---------------------------------------------------------------- elevation

def sample_dem(x, y, log, threads=6):
    """(height, lowest height within ~12 m) of the USGS 1/3 arc-second DEM at EPSG:3078 points."""
    lon, lat = TO_LL.transform(x, y)
    z, low = np.full(len(x), np.nan, np.float32), np.full(len(x), np.nan, np.float32)
    cell = np.floor(lat).astype(int) * 1000 + np.floor(lon).astype(int)
    order = np.argsort(cell, kind="stable")
    cuts = np.flatnonzero(np.diff(cell[order])) + 1
    jobs = []
    for idx in np.split(order, cuts):
        if not len(idx):
            continue
        url = sources.dem_urls(lon[idx[0]], lat[idx[0]], lon[idx[0]], lat[idx[0]])[0]
        rows = np.floor((np.floor(lat[idx[0]]) + 1 - lat[idx]) * 8).astype(int)    # strips of 1/8 degree
        cols = np.floor((lon[idx] - np.floor(lon[idx[0]])) * 4).astype(int)
        key = rows * 4 + cols
        o = np.argsort(key, kind="stable")
        for part in np.split(idx[o], np.flatnonzero(np.diff(key[o])) + 1):
            jobs.append((url, part))

    def run(job):
        url, idx = job
        for attempt in range(4):
            try:
                with rasterio.open(url) as src:
                    c, r = ~src.transform * (lon[idx], lat[idx])
                    c, r = c - 0.5, r - 0.5
                    c0, r0 = max(int(c.min()) - 3, 0), max(int(r.min()) - 3, 0)
                    c1, r1 = min(int(c.max()) + 5, src.width), min(int(r.max()) + 5, src.height)
                    if c1 - c0 < 2 or r1 - r0 < 2:
                        return
                    a = src.read(1, window=Window(c0, r0, c1 - c0, r1 - r0)).astype(np.float32)
                    a[(a == src.nodata) | (a < -50) | (a > 1000)] = np.nan
                break
            except rasterio.errors.RasterioIOError as e:
                if "404" in str(e) or "not recognized" in str(e) or "does not exist" in str(e):
                    return
                if attempt == 3:
                    raise
                time.sleep(3 * (attempt + 1))
        c, r = np.clip(c - c0, 0, a.shape[1] - 1.001), np.clip(r - r0, 0, a.shape[0] - 1.001)
        ci, ri = c.astype(int), r.astype(int)
        fc, fr = c - ci, r - ri
        z[idx] = ((a[ri, ci] * (1 - fc) + a[ri, ci + 1] * fc) * (1 - fr)
                  + (a[ri + 1, ci] * (1 - fc) + a[ri + 1, ci + 1] * fc) * fr)
        m = minimum_filter(np.nan_to_num(a, nan=1e6), size=3)
        low[idx] = m[np.round(r).astype(int), np.round(c).astype(int)]

    # The big blocks of the grid come over the network: several at a time.
    with ThreadPoolExecutor(threads) as ex:
        for k, _ in enumerate(ex.map(run, jobs)):
            if k % 200 == 199:
                log(f"    elevation {k + 1}/{len(jobs)}")
    low[low > 1e5] = np.nan
    return z, low


# ---------------------------------------------------------------- USGS NHDPlus

def cmd_nhd(args):
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    def get(h):
        f = out / f"{h}.zip"
        if (out / f"NHDPLUS_H_{h}_HU4_GDB.gdb").exists() and not f.exists():
            return
        if not f.exists():
            for attempt in range(4):
                try:
                    urllib.request.urlretrieve(NHD_URL.format(h), str(f) + ".part")
                    Path(str(f) + ".part").rename(f)
                    break
                except OSError:
                    if attempt == 3:
                        raise
                    time.sleep(5 * (attempt + 1))
        size = f.stat().st_size
        with zipfile.ZipFile(f) as z:                           # reading inside the zip is very slow
            z.extractall(out, [m for m in z.namelist() if ".gdb/" in m])
        f.unlink()
        print(f"{h} {size / 1e6:.0f} MB", flush=True)
    with ThreadPoolExecutor(4) as ex:
        list(ex.map(get, NHD_BASINS))


def load_nhd(folder, bbox, log):
    """Points every ~20 m along the USGS flowlines: xy, unit direction of flow, mean flow, speed."""
    import pyogrio
    warnings.filterwarnings("ignore", message=".*Measured.*")
    xy, way, q, v = [], [], [], []
    for path in sorted(Path(folder).glob("*.gdb")):
        meta, _, geom, (ids, ftype) = pyogrio.raw.read(path, layer="NHDFlowline", columns=["NHDPlusID", "FType"],
                                                       bbox=tuple(bbox), force_2d=True)
        if meta["fields"][0] != "NHDPlusID":
            ids, ftype = ftype, ids
        keep = ftype != 566                                     # coastline
        if not keep.any():
            continue
        ids, geom = ids[keep], to_meters(shapely.from_wkb(geom[keep]))
        meta, _, _, cols = pyogrio.raw.read(path, layer="NHDPlusEROMMA", columns=["NHDPlusID", "QEMA", "VEMA"],
                                            read_geometry=False)
        col = dict(zip(meta["fields"], cols))
        o = np.argsort(col["NHDPlusID"])
        k = np.clip(np.searchsorted(col["NHDPlusID"][o], ids), 0, len(o) - 1)
        hit = col["NHDPlusID"][o][k] == ids
        flow = np.where(hit & (col["QEMA"][o][k] >= 0), col["QEMA"][o][k] * 0.0283168, np.nan)       # cfs -> m3/s
        speed = np.where(hit & (col["VEMA"][o][k] > 0), col["VEMA"][o][k] * 0.3048, np.nan)
        parts, own = shapely.get_parts(shapely.segmentize(geom, 20.0), return_index=True)
        c, li = shapely.get_coordinates(parts, return_index=True)
        d = np.zeros_like(c)
        d[:-1] = c[1:] - c[:-1]
        last = np.append(li[1:] != li[:-1], True)
        d[last] = np.roll(d, 1, axis=0)[last]
        xy.append(c)
        way.append(d / np.maximum(np.hypot(d[:, 0], d[:, 1]), 1e-6)[:, None])
        q.append(flow[own[li]])
        v.append(speed[own[li]])
        log(f"    {path.stem}: {len(ids)} flowlines")
    if not xy:
        return None
    return np.vstack(xy), np.vstack(way), np.concatenate(q), np.concatenate(v)


# ---------------------------------------------------------------- the network

@njit(cache=True)
def _order(n, a, b):
    """Nodes from the sources down (Kahn), with the edges listed per upstream node."""
    head = np.full(n, -1, np.int64)
    nxt = np.empty(len(a), np.int64)
    deg = np.zeros(n, np.int64)
    for e in range(len(a)):
        nxt[e] = head[a[e]]
        head[a[e]] = e
        deg[b[e]] += 1
    out = np.empty(n, np.int64)
    k = 0
    for i in range(n):
        if deg[i] == 0:
            out[k] = i
            k += 1
    q = 0
    while q < k:
        e = head[out[q]]
        while e >= 0:
            j = b[e]
            deg[j] -= 1
            if deg[j] == 0:
                out[k] = j
                k += 1
            e = nxt[e]
        q += 1
    return out[:k], head, nxt


@njit(cache=True)
def _levels(z, fixed, order, head, nxt, a, b):
    """Water level per node: never above the ground sample if that can be, never rising
    downstream. `fixed` nodes (lakes) keep their level; what flows into one is lifted to it."""
    n = len(z)
    c = z.copy()
    for i in order:                                             # carve: down from the sources
        e = head[i]
        while e >= 0:
            j = b[e]
            if not fixed[j] and c[i] < c[j]:
                c[j] = c[i]
            e = nxt[e]
    cut = np.zeros(len(a), np.bool_)
    for q in range(len(order) - 1, -1, -1):                     # lift: up from the lakes
        i = order[q]
        e = head[i]
        while e >= 0:
            j = b[e]
            if c[j] > c[i]:
                if fixed[i] and c[j] > c[i] + 0.02:
                    cut[e] = True                               # a lake can't drain uphill
                else:
                    c[i] = c[j]
            e = nxt[e]
    return c, cut


@njit(cache=True)
def _smooth(c, keep, a, b, cut, rounds):
    """Even out steps along the lines without ever making water run uphill."""
    n = len(c)
    for _ in range(rounds):
        up = np.full(n, np.inf)
        dn = np.full(n, -np.inf)
        for e in range(len(a)):
            if cut[e]:
                continue
            if c[a[e]] < up[b[e]]:
                up[b[e]] = c[a[e]]
            if c[b[e]] > dn[a[e]]:
                dn[a[e]] = c[b[e]]
        for i in range(n):
            if not keep[i] and up[i] < np.inf and dn[i] > -np.inf:
                c[i] = 0.5 * c[i] + 0.25 * up[i] + 0.25 * dn[i]
    return c


@njit(cache=True)
def _spread(w, a, b, rounds):
    """Blend widths along the lines (mean of the neighbours)."""
    n = len(w)
    for _ in range(rounds):
        s = np.zeros(n)
        k = np.zeros(n)
        for e in range(len(a)):
            s[a[e]] += w[b[e]]
            s[b[e]] += w[a[e]]
            k[a[e]] += 1
            k[b[e]] += 1
        for i in range(n):
            if k[i] == 2:
                w[i] = 0.5 * w[i] + 0.25 * s[i]
    return w


def close_pits(z, line, size):
    """Fill dips shorter than ~`size` points along each line (a misplaced point, an underpass)."""
    def ext(v, sign):                                           # moving max / min that stays on its line
        out = v.copy()
        for off in range(1, size + 1):
            for d in (off, -off):
                s = np.roll(v, d)
                ok = np.roll(line, d) == line
                if d > 0:
                    ok[:d] = False
                else:
                    ok[d:] = False
                out = np.where(ok & (sign * s > sign * out), s, out)
        return out
    return ext(ext(z, 1), -1)


def solve(water: pa.Table, nhd, log):
    """water: Overture water features (lon / lat WKB). nhd: a function that loads the USGS
    points, or None. Returns (rivers table, polygons table)."""
    ids = np.array(water["id"].to_pylist(), dtype=object)
    cls = np.array([c or "" for c in water["class"].to_pylist()], dtype=object)
    sub = np.array([c or "" for c in water["subtype"].to_pylist()], dtype=object)
    names = [(n or {}).get("primary") for n in water["names"].to_pylist()]
    geom = shapely.from_wkb(water["geometry"].to_pylist())
    kind = shapely.get_type_id(geom)
    is_line = np.isin(kind, (1, 5)) & np.isin(cls, list(LINES))
    is_poly = np.isin(kind, (3, 6)) & ~np.isin(cls, list(SKIP)) & (sub != "physical")
    great = np.array([GREAT_LAKES.get(n or "", np.nan) for n in names])
    is_poly |= np.isin(kind, (3, 6)) & (~np.isnan(great) | (cls == "bay"))
    log(f"  {is_line.sum()} lines, {is_poly.sum()} water areas")

    # Lines, their points at most STEP apart. Points shared in the source data join the network.
    lg, own = shapely.get_parts(to_meters(geom[is_line]), return_index=True)
    lsrc = np.flatnonzero(is_line)[own]
    part = np.zeros(len(lg), int)
    part[1:] = np.where(own[1:] == own[:-1], 1, 0)
    lg = shapely.segmentize(lg, STEP)
    xy, line = shapely.get_coordinates(lg, return_index=True)
    # One node per place (to 5 cm).
    key = np.round(xy * 20).astype(np.int64)
    _, first, node = np.unique(key[:, 0] * (1 << 32) + key[:, 1], return_index=True, return_inverse=True)
    n = len(first)
    nxy = xy[first]
    log(f"  {len(lg)} lines, {n} points")

    # Which way each line runs, how much water it carries and how fast.
    flow = np.array([DEFAULT_FLOW.get(c, 0.08) for c in cls[lsrc]])
    speed = np.full(len(lg), np.nan)
    turn = np.zeros(len(lg))
    seg = np.zeros_like(xy)
    seg[:-1] = xy[1:] - xy[:-1]
    last = np.append(line[1:] != line[:-1], True)
    seg[last] = np.roll(seg, 1, axis=0)[last]
    seg /= np.maximum(np.hypot(seg[:, 0], seg[:, 1]), 1e-6)[:, None]
    usgs = nhd() if nhd else None
    if usgs is not None:
        pxy, way, q, v = usgs
        del usgs
        dist, k = cKDTree(pxy).query(xy, k=3, distance_upper_bound=60.0, workers=-1)
        dist, k = dist.astype(np.float32), k.astype(np.int32)
        k[~np.isfinite(dist)] = 0
        cos = np.einsum("pkd,pd->pk", way[k], seg)
        cos[~np.isfinite(dist)] = 0.0
        best = np.argmax(np.abs(cos) - np.where(np.isfinite(dist), dist, 60.0) / 60.0, axis=1)
        r = np.arange(len(xy))
        c1, k1 = cos[r, best], k[r, best]
        ok = np.abs(c1) > 0.7
        cnt = np.bincount(line, minlength=len(lg))
        match = np.bincount(line[ok], minlength=len(lg)) / np.maximum(cnt, 1)
        turn = np.bincount(line[ok], weights=np.sign(c1[ok]), minlength=len(lg)) / np.maximum(
            np.bincount(line[ok], minlength=len(lg)), 1)
        turn[match < 0.4] = 0.0
        for arr, out in ((q, flow), (v, speed)):
            val = arr[k1]
            good = ok & ~np.isnan(val)
            o = np.lexsort((val[good], line[good]))
            ln, vv = line[good][o], val[good][o]
            u, start, num = np.unique(ln, return_index=True, return_counts=True)
            med = vv[start + num // 2]
            use = match[u] >= 0.4
            out[u[use]] = med[use]
        log(f"  {100 * (match >= 0.4).mean():.0f}% of the lines matched to USGS flow data")
        del pxy, way, q, v, dist, k, cos, best, r, c1, k1, ok, seg

    # Ground along the lines.
    z, low = sample_dem(nxy[:, 0], nxy[:, 1], log)
    bad = np.isnan(z) | np.isnan(low)
    if bad.any():
        good = np.flatnonzero(~bad)
        near = good[cKDTree(nxy[good]).query(nxy[bad], workers=-1)[1]]
        z[bad], low[bad] = z[near], low[near]
    ground = low[node].astype(np.float64)
    zl = close_pits(ground, line, 4)

    # Turn round lines drawn the wrong way: the ground must say so, and so must USGS (the
    # direction of ditches and canals is often not recorded, there the ground is enough).
    ends_a, ends_b = np.searchsorted(line, np.arange(len(lg))), np.searchsorted(line, np.arange(len(lg)), "right") - 1
    rise = zl[ends_b] - zl[ends_a]
    man = np.isin(cls[lsrc], ("ditch", "drain", "canal"))
    flip = ((turn < -0.5) & (rise > -0.3)) | ((turn < 0.5) & (rise > np.where(man, 0.4, 1.5)))
    log(f"  {flip.sum()} lines turned round ({100 * flip.mean():.1f}%)")

    # Water areas: lakes are flat, long ones that a river runs down are river.
    psrc = np.flatnonzero(is_poly)
    pg = shapely.make_valid(to_meters(geom[psrc]))
    area = shapely.area(pg)
    river = np.isin(cls[psrc], list(RIVER_AREA)) | np.isin(sub[psrc], ("river", "stream", "canal"))
    fixed_level = great[psrc]
    river &= np.isnan(fixed_level)
    pts = shapely.points(nxy)
    pi, ni = shapely.STRtree(pts).query(pg, predicate="intersects")
    o = np.lexsort((area[pi], ni))                              # a pond in a bay: the smaller area counts
    ni, pi = ni[o], pi[o]
    # A smaller area of a Great Lake (a bay, a harbor) is that lake.
    glake = np.flatnonzero(~np.isnan(fixed_level))
    if len(glake):
        inner = shapely.point_on_surface(pg)
        shapely.prepare(pg[glake])
        for g in glake:
            hit = shapely.intersects(pg[g], inner) & np.isnan(fixed_level)
            fixed_level[hit] = fixed_level[g]
            river[hit] = False
    # "Water" with no kind given: a river if the lines through it are long and drop.
    span = np.bincount(pi, minlength=len(pg)) * STEP
    lo, hi = np.full(len(pg), np.inf), np.full(len(pg), -np.inf)
    np.minimum.at(lo, pi, z[ni])
    np.maximum.at(hi, pi, z[ni])
    slim = area / np.maximum(shapely.length(pg) / 2, 1.0)
    runs = np.isnan(fixed_level) & ~river & (span > 4.0 * slim) & (span > 60.0) & (hi - lo > np.maximum(0.8, 0.0008 * span))
    log(f"  {runs.sum()} areas without a kind are stretches of river")
    river |= runs

    # Level of each lake: the ground just inside and along its shore.
    lake = np.flatnonzero(~river)
    shore = shapely.segmentize(shapely.boundary(pg[lake]), 25.0)
    sxy, si = shapely.get_coordinates(shore, return_index=True)
    cnt = np.bincount(si, minlength=len(lake))
    every = np.maximum(cnt // 160, 1)
    pos = np.arange(len(si)) - np.concatenate([[0], np.cumsum(cnt)[:-1]])[si]
    pick = (pos % every[si] == 0) & np.isnan(fixed_level[lake])[si]
    sxy, si = sxy[pick], si[pick]
    pin = shapely.get_coordinates(shapely.point_on_surface(pg[lake]))
    sz, _ = sample_dem(np.concatenate([sxy[:, 0], pin[:, 0]]), np.concatenate([sxy[:, 1], pin[:, 1]]), log)
    zin, sz = sz[len(sxy):], sz[:len(sxy)]
    ok = ~np.isnan(sz)
    o = np.lexsort((sz[ok], si[ok]))
    s1, z1 = si[ok][o], sz[ok][o]
    level = np.full(len(pg), np.nan)
    u, start, num = np.unique(s1, return_index=True, return_counts=True)
    level[lake[u]] = z1[start + (num * 0.1).astype(int)]
    level[lake] = np.fmin(level[lake], zin)
    level[~np.isnan(fixed_level)] = fixed_level[~np.isnan(fixed_level)]
    level[river] = np.nan
    # Harbors, bays and mouths open to a Great Lake have its level.
    if len(glake):
        near = shapely.STRtree(pg[lake])
        todo = glake
        for _ in range(3):
            g, k = near.query(pg[todo], predicate="dwithin", distance=2.0)
            k, g = lake[k], todo[g]
            hit = np.isnan(fixed_level[k]) & (np.abs(level[k] - level[g]) < 1.0)
            level[k[hit]] = fixed_level[k[hit]] = level[g[hit]]
            todo = np.unique(k[hit])
            if not len(todo):
                break

    # Lines meet lakes: every point in a lake is that lake.
    inlake = ~river[pi] & ~np.isnan(level[pi])
    lk = np.full(n, -1)
    lk[ni[inlake][::-1]] = pi[inlake][::-1]
    # A line that stops just short of a lake runs into it.
    tips = np.unique(np.concatenate([node[ends_a], node[ends_b]]))
    tips = tips[(lk[tips] < 0) & (np.bincount(node, minlength=n)[tips] == 1)]
    lakes_only = np.flatnonzero(~river & ~np.isnan(level))
    if len(tips) and len(lakes_only):
        a, b = shapely.STRtree(pg[lakes_only]).query(pts[tips], predicate="dwithin", distance=JOIN)
        lk[tips[a]] = lakes_only[b]
    # Nodes of the network: a lake counts as one.
    net = np.arange(n)
    used = np.unique(lk[lk >= 0])
    rep = np.full(len(pg), -1)
    rep[used] = n + np.arange(len(used))
    net[lk >= 0] = rep[lk[lk >= 0]]
    total = n + len(used)
    nz = np.full(total, np.inf)
    zn = np.full(n, np.inf)
    np.minimum.at(zn, node, zl)
    nz[:n] = zn - 0.05
    nz[n:] = level[used]
    fixed = np.zeros(total, bool)
    fixed[n:] = True

    k = np.flatnonzero(line[1:] == line[:-1])
    f = flip[line[k]]
    a = net[node[np.where(f, k + 1, k)]]
    b = net[node[np.where(f, k, k + 1)]]
    use = a != b
    a, b = a[use], b[use]
    # Loops (side channels drawn in a ring) become one level.
    ncomp, comp = connected_components(coo_matrix((np.ones(len(a), np.int8), (a, b)), shape=(total, total)),
                                       directed=True, connection="strong")
    cz = np.full(ncomp, np.inf)
    np.minimum.at(cz, comp, nz)
    cfix = np.zeros(ncomp, bool)
    cfix[comp[fixed]] = True
    cz[comp[fixed]] = nz[fixed]
    a, b = comp[a], comp[b]
    use = a != b
    a, b = a[use], b[use]
    order, head, nxt = _order(ncomp, a, b)
    raw = cz.copy()
    c, cut = _levels(cz, cfix, order, head, nxt, a, b)
    # Dams and falls keep their drop, everything else becomes an even slope.
    keep = cfix.copy()
    big = (c[a] - c[b] > 0.8) & ~cut
    keep[a[big]] = keep[b[big]] = True
    c = _smooth(c, keep, a, b, cut, 40)
    up = c[a] < c[b] - 1e-6
    if cut.any():
        log("  lakes that would drain uphill, by (m): " + " ".join(f"{x:.1f}" for x in np.sort((c[b] - c[a])[cut])[::-1][:12]))
    log(f"  {ncomp} places in the network, {(up & ~cut).sum()} run uphill, {cut.sum()} outlets cut")
    dig = raw - c
    river_nodes = ~cfix
    log("  water below the surveyed channel by (m) p50 %.2f p90 %.2f p99 %.2f, above by p99 %.2f" % (
        *np.percentile(dig[river_nodes], (50, 90, 99)), -np.percentile(dig[river_nodes], 1)))
    lz = c[comp[net[node]]]

    # Widths: bankfull width grows with the square root of the flow.
    lo_w = np.array([WIDTHS.get(x, (1.8, 12.0))[0] for x in cls[lsrc]])
    hi_w = np.array([WIDTHS.get(x, (1.8, 12.0))[1] for x in cls[lsrc]])
    wl = np.clip(8.0 * np.sqrt(np.maximum(flow, 0.0)), lo_w, hi_w)
    wn = np.zeros(n)
    np.maximum.at(wn, node, wl[line])
    k = np.flatnonzero(line[1:] == line[:-1])
    wn = _spread(wn, node[k], node[k + 1], 60)
    # A side stream keeps its own width where it joins a bigger one.
    pw = np.minimum(wn[node], np.clip(wl[line] * 1.6, lo_w[line], hi_w[line]))
    speed = np.where(np.isnan(speed), 0.3 + 0.12 * np.sqrt(np.maximum(flow, 0.0)), speed)
    speed = np.clip(speed, 0.15, 2.5)

    rows = {k: [] for k in ("id", "part", "class", "name", "v", "q", "x0", "y0", "x1", "y1", "xy", "z", "w")}
    for i in range(len(lg)):
        s = slice(ends_a[i], ends_b[i] + 1)
        p, zz, ww = xy[s], lz[s], pw[s]
        if flip[i]:
            p, zz, ww = p[::-1], zz[::-1], ww[::-1]
        j = lsrc[i]
        rows["id"].append(ids[j])
        rows["part"].append(int(part[i]))
        rows["class"].append(cls[j])
        rows["name"].append(names[j])
        rows["v"].append(float(speed[i]))
        rows["q"].append(float(flow[i]))
        rows["x0"].append(float(p[:, 0].min()))
        rows["y0"].append(float(p[:, 1].min()))
        rows["x1"].append(float(p[:, 0].max()))
        rows["y1"].append(float(p[:, 1].max()))
        rows["xy"].append(np.round(p * 100).astype(np.int32).ravel())
        rows["z"].append(np.round(zz * 100).astype(np.int32))
        rows["w"].append(np.round(ww * 10).astype(np.int16))
    o = np.lexsort((np.floor(np.array(rows["y0"]) / 32000), np.floor(np.array(rows["x0"]) / 32000)))
    lines_t = pa.table({
        "id": pa.array(rows["id"]), "part": pa.array(rows["part"], pa.int16()), "class": pa.array(rows["class"]),
        "name": pa.array(rows["name"], pa.string()), "v": pa.array(rows["v"], pa.float32()),
        "q": pa.array(rows["q"], pa.float32()),
        **{c: pa.array(rows[c], pa.float64()) for c in ("x0", "y0", "x1", "y1")},
        "xy": pa.array(rows["xy"], pa.list_(pa.int32())), "z": pa.array(rows["z"], pa.list_(pa.int32())),
        "w": pa.array(rows["w"], pa.list_(pa.int16()))}).take(pa.array(o))
    # Lakes in the network may have been levelled with a loop: report what the lines use.
    level[used] = c[comp[n + np.arange(len(used))]]
    polys_t = pa.table({"id": pa.array(ids[psrc]), "river": pa.array(river), "level": pa.array(level, pa.float32()),
                        "great": pa.array(~np.isnan(fixed_level))})
    return lines_t, polys_t


def solve_bbox(bbox, nhd_dir, cache: Path, log):
    """Solve only an area, e.g. to build a few tiles on a laptop. Levels at its edge can differ
    a little from the statewide solution."""
    water = sources.fetch_overture("water", bbox, cache)
    if tuple(bbox) == MICHIGAN:         # leave out Wisconsin, Indiana, Ohio and Ontario
        mi = sources.michigan_boundary(to_meters).buffer(12000).simplify(200)
        shapely.prepare(mi)
        g = shapely.from_wkb(water["geometry"].to_pylist())
        water = water.filter(pa.array(shapely.intersects(mi, shapely.envelope(to_meters(g)))))
    nhd = (lambda: load_nhd(nhd_dir, bbox, log)) if nhd_dir and list(Path(nhd_dir).glob("*.gdb")) else None
    return solve(water, nhd, log)


def cmd_solve(args):
    t0 = time.time()
    log = lambda m: print(f"[{time.time() - t0:6.1f}s] {m}", flush=True)  # noqa: E731
    lines, polys = solve_bbox(tuple(args.bbox), args.nhd, Path(args.cache), log)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    pq.write_table(lines, out / "rivers.parquet", compression="zstd", compression_level=9, row_group_size=4000)
    pq.write_table(polys, out / "water.parquet", compression="zstd")
    log(f"{lines.num_rows} lines ({(out / 'rivers.parquet').stat().st_size / 1e6:.0f} MB), {polys.num_rows} areas")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    p = sp.add_parser("nhd", help="download USGS NHDPlus HR for Michigan's basins")
    p.add_argument("--out", required=True)
    p.set_defaults(fn=cmd_nhd)
    p = sp.add_parser("solve", help="work out every river and lake level")
    p.add_argument("--nhd", default=None)
    p.add_argument("--out", required=True)
    p.add_argument("--cache", default=str(Path.home() / "mm-cache"))
    p.add_argument("--bbox", nargs=4, type=float, default=MICHIGAN, metavar=("W", "S", "E", "N"))
    p.set_defaults(fn=cmd_solve)
    args = ap.parse_args()
    args.fn(args)


if __name__ == "__main__":
    main()
