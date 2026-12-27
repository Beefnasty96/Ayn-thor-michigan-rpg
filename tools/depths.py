#!/usr/bin/env python3
"""Real depths for all of Michigan's water, for the game (game/data/depths, read by lake_beds.gd).

The map packs have beds of a made up depth. This works out the real ones and writes, per region of 32 x 32
tiles, the new heights of the ground under water.

  * Great Lakes, Lake St. Clair: NOAA's bathymetry grids (3 arc-seconds, about 90 m).
  * Where those stop (Detroit, St. Clair and St. Marys rivers, harbors): NOAA's BlueTopo.
  * Inland lakes: the depth contours and deepest points of the Michigan DNR's lake maps (2,100 lakes).
  * Lakes nobody mapped: an estimate from their size, after the lakes that were.
  * Rivers: mean flow / (mean speed x width) from USGS NHDPlus High Resolution, deepest in the middle.

  python3 -I tools/depths.py fetch  --work W          # NOAA, DNR, Overture
  python3 -I tools/depths.py ground --work W --packs DIR   # what the map packs have (DIR: the release's r*.zip)
  python3 -I tools/depths.py build  --work W --rivers DIR  # -> game/data/depths

Run it again after every new version of the map packs: the depths only fit the ground they were made for, and
the game leaves them out on any other.

File {ri}_{rj}.bin, little-endian: "MID1", uint16 tiles with land, uint16 tiles of open water, uint32 bytes of
the open water block; then per tile with land (in order): uint16 place in the region (i * 32 + j), uint16 posts
with a new height, uint32 sum of the tile's heights in the pack (cm), uint32 offset, uint32 bytes. There, deflated:
a bit for each of the 129 x 129 posts, set if it gets a new height, and the new heights as steps from one such post
to the next (int16, decimeters above -300 m, all low bytes before all high bytes). Then, deflated, per tile of
open water: uint16 place, 9 x 9 uint16 depths in decimeters."""
from __future__ import annotations

import argparse
import json
import math
import multiprocessing
import struct
import sys
import tarfile
import time
import urllib.parse
import urllib.request
import zipfile
import zlib
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from functools import lru_cache
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq
import rasterio
import shapely
from affine import Affine
from numba import njit
from pyproj import Transformer
from rasterio.enums import Resampling
from rasterio.features import rasterize
from rasterio.vrt import WarpedVRT
from scipy.ndimage import binary_dilation, distance_transform_edt, find_objects, label, map_coordinates, maximum_filter
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rivers  # noqa: E402
import sources  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
REGION, TILE, N = 32, 1000.0, 128
S = TILE / N
FT = 0.3048
LEAST = 0.4                  # no water is shallower than this away from its shore
BELOW = 300.0                # beds are counted from this far below the sea (Lake Superior goes down to -220 m)
OPEN = 8                     # cells of a tile of open water in the game
NOAA = "https://www.ngdc.noaa.gov/mgg/greatlakes/{0}/data/geotiff/{0}_lld.geotiff.tar.gz"
LAKES = ("michigan", "huron", "superior", "erie")
DNR = ("https://services3.arcgis.com/Jdnp1TjADvSDxMAX/ArcGIS/rest/services/DNRHydrologyOPENDATA/FeatureServer/"
       "{0}/query?")
# The DNR's maps of these are from the 1930s and stop short: (name, deepest there, really), feet.
DEEPER = [("Torch Lake", 250, 310), ("Elk Lake", 150, 192)]
BLUETOPO = "https://noaa-ocs-nationalbathymetry-pds.s3.amazonaws.com/"
TO_LL = Transformer.from_crs(3078, 4269, always_xy=True)
KINDS = {"g": 1, "l": 2, "p": 2, "r": 3}
GREAT, STILL, RIVER = 1, 2, 3


# ---------------------------------------------------------------- downloads

def fetch(url, tries=6):
    for k in range(tries):
        try:
            return urllib.request.urlopen(url, timeout=120).read()
        except OSError:
            if k == tries - 1:
                raise
            time.sleep(2 + 3 * k)


def cmd_fetch(args):
    work = Path(args.work)
    work.mkdir(parents=True, exist_ok=True)

    def grid(lake):
        out = work / f"{lake}.tif"
        if not out.exists():
            t = work / f"{lake}.tgz"
            t.write_bytes(fetch(NOAA.format(lake)))
            with tarfile.open(t) as z:
                m = next(m for m in z.getmembers() if m.name.endswith(".tif"))
                out.write_bytes(z.extractfile(m).read())
            t.unlink()

    def page(job):
        layer, start = job
        q = urllib.parse.urlencode(dict(where="1=1", outFields="*", resultOffset=start, resultRecordCount=500,
                                        orderByFields="OBJECTID", outSR=3078, f="json"))
        return json.loads(fetch(DNR.format(layer) + q))["features"]

    with ThreadPoolExecutor(8) as ex:
        list(ex.map(grid, LAKES))
        for layer, name in ((0, "deepest"), (1, "contours")):
            out = work / f"{name}.json"
            if out.exists():
                continue
            count = json.loads(fetch(DNR.format(layer) + "where=1%3D1&returnCountOnly=true&f=json"))["count"]
            rows = [f for p in ex.map(page, [(layer, o) for o in range(0, count, 500)]) for f in p]
            assert len(rows) == count, (name, len(rows), count)
            out.write_text(json.dumps(rows))
            print(f"{name}: {count}")
    lst = fetch(BLUETOPO + "?list-type=2&prefix=BlueTopo/_BlueTopo_Tile_Scheme/").decode()
    key = lst.split("<Key>")[-1].split("</Key>")[0]
    (work / "bluetopo.gpkg").write_bytes(fetch(BLUETOPO + key))
    sources.fetch_overture("water", rivers.MICHIGAN, work)
    print("done")


# ---------------------------------------------------------------- the ground of the map packs

@njit(cache=True)
def _fill(level, kind, tri, z, k, x0, y1):
    """Burn triangles (posts, x and y in meters) with their height; where two overlap the lower one counts."""
    for q in range(len(tri)):
        ax, ay, bx, by, cx, cy = tri[q]
        ax, bx, cx = (ax - x0) / S, (bx - x0) / S, (cx - x0) / S
        ay, by, cy = (y1 - ay) / S, (y1 - by) / S, (y1 - cy) / S
        det = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(det) < 1e-9:
            continue
        for r in range(max(0, math.ceil(min(ay, by, cy) - 1e-6)), min(level.shape[0] - 1, math.floor(max(ay, by, cy) + 1e-6)) + 1):
            for c in range(max(0, math.ceil(min(ax, bx, cx) - 1e-6)), min(level.shape[1] - 1, math.floor(max(ax, bx, cx) + 1e-6)) + 1):
                u = ((c - ax) * (cy - ay) - (cx - ax) * (r - ay)) / det
                v = ((bx - ax) * (r - ay) - (c - ax) * (by - ay)) / det
                if u < -1e-6 or v < -1e-6 or u + v > 1 + 1e-6:
                    continue
                h = z[q, 0] * (1 - u - v) + z[q, 1] * u + z[q, 2] * v
                if not level[r, c] <= h:
                    level[r, c] = h
                    kind[r, c] = k[q]


def ground_one(job):
    """Heights (cm), water level (m, NaN on land) and kind of water at every post of a region."""
    path, out, builtin = Path(job[0]), Path(job[1]), Path(job[2])
    import orjson
    if out.exists():
        return
    with zipfile.ZipFile(path) as z:
        meta = json.loads(z.read("region.json"))
        ri, rj = meta["region"]
        side = REGION * N + 1
        x0, y1 = ri * REGION * TILE, (rj + 1) * REGION * TILE
        H = np.zeros((side, side), np.uint16)
        L = np.full((side, side), np.nan, np.float32)
        K = np.zeros((side, side), np.uint8)
        have = np.zeros((side, side), bool)
        tris, zs, ks, sums, away = [], [], [], [], []
        for i, j in meta["tiles"]:
            name = f"{i}_{j}"
            if (builtin / f"{name}.bin").exists():          # the game prefers its own copy
                raw, js = (builtin / f"{name}.bin").read_bytes(), (builtin / f"{name}.json").read_bytes()
            else:
                raw, js = z.read(f"tiles/{name}.bin"), z.read(f"tiles/{name}.json")
            h = np.frombuffer(raw, "<u2", (N + 1) ** 2, 16).reshape(N + 1, N + 1)
            r, c = (rj * REGION + REGION - 1 - j) * N, (i - ri * REGION) * N
            H[r:r + N + 1, c:c + N + 1] = h
            have[r:r + N + 1, c:c + N + 1] = True
            sums.append((i, j, int(h.sum(dtype=np.int64)) & 0xFFFFFFFF))
            for w in orjson.loads(js).get("water", []):
                if w["k"] == "r":
                    v = np.array(w["v"], float).reshape(-1, 5)[np.array(w["i"], int)].reshape(-1, 3, 5)
                    xy, zz = v[:, :, :2].copy(), v[:, :, 2]
                else:
                    xy = np.array(w["t"], float).reshape(-1, 3, 2)
                    zz = np.full(xy.shape[:2], float(w["z"]))
                xy[:, :, 0] += i * TILE
                xy[:, :, 1] = (j + 1) * TILE - xy[:, :, 1]
                tris.append(xy.reshape(-1, 6))
                zs.append(zz)
                ks.append(np.full(len(xy), KINDS[w["k"]], np.uint8))
        if tris:
            _fill(L, K, np.vstack(tris), np.vstack(zs), np.concatenate(ks), x0, y1)
        dry = have & ~(H * 0.01 < L - 0.02)
        L[dry] = np.nan
        for t in meta["water"]:
            i, j = t[:2]
            r, c = (rj * REGION + REGION - 1 - j) * N, (i - ri * REGION) * N
            free = ~have[r:r + N + 1, c:c + N + 1]
            L[r:r + N + 1, c:c + N + 1][free] = t[2] if len(t) > 2 else meta["water_level"]
            K[r:r + N + 1, c:c + N + 1][free] = GREAT
            away.append((i, j))
    K[np.isnan(L)] = 0
    tmp = out.with_suffix(".part.npz")
    np.savez_compressed(tmp, H=H, L=np.nan_to_num(np.round(L * 100), nan=0).astype(np.uint16), K=K, have=have,
                        sums=np.array(sums, np.int64).reshape(-1, 3), open=np.array(away, np.int64).reshape(-1, 2))
    tmp.rename(out)


def cmd_ground(args):
    out = Path(args.work) / "ground"
    out.mkdir(parents=True, exist_ok=True)
    packs = sorted(Path(args.packs).glob("r*_*.zip"), key=lambda p: -p.stat().st_size)
    jobs = [(str(p), str(out / f"{p.stem[1:]}.npz"), str(ROOT / "game/data/tiles")) for p in packs]
    t0 = time.time()
    with ProcessPoolExecutor(args.jobs) as ex:
        for k, _ in enumerate(ex.map(ground_one, jobs)):
            if k % 25 == 24:
                print(f"{k + 1}/{len(jobs)} {time.time() - t0:.0f} s", flush=True)


# ---------------------------------------------------------------- inland lakes

def survey(wet, lines, deepest, tf):
    """Depths (m) inside `wet` from contour lines [(geometry, depth)] and deepest points [(row, col, depth)]."""
    shape = wet.shape
    mark = np.zeros(shape, np.float32)
    for g, d in sorted(lines, key=lambda o: o[1]):               # deeper lines win where they touch
        mark = np.maximum(mark, rasterize([g], out_shape=shape, transform=tf, fill=0, dtype="uint8") * np.float32(d))
    fixed = (mark > 0) | ~wet
    out = np.where(mark > 0, mark, 0.0).astype(np.float32)
    parts, _ = label(~fixed)
    for q, box in enumerate(find_objects(parts), 1):
        sl = tuple(slice(max(b.start - 1, 0), b.stop + 1) for b in box)
        me = parts[sl] == q
        rim = binary_dilation(me, np.ones((3, 3), bool)) & fixed[sl]
        vals = mark[sl]
        levels = np.unique(vals[rim])
        most = max([d for r, c, d in deepest if sl[0].start <= r < sl[0].stop and sl[1].start <= c < sl[1].stop
                    and me[r - sl[0].start, c - sl[1].start]], default=0.0)
        if len(levels) > 1:
            top, low = np.zeros(me.shape), np.zeros(me.shape)
            for v in levels:                                   # between its lines, by the distance to each
                w = 1.0 / distance_transform_edt(~(rim & (vals == v)))[me]
                top[me] += v * w
                low[me] += w
            depth = top[me] / low[me]
            peak = float(levels[-1])
        else:                                                  # a basin inside the last line
            peak = float(levels[0]) if len(levels) else 0.0
            depth = np.full(int(me.sum()), peak)
        if most > peak + 0.1 or len(levels) <= 1:
            # Down to the deepest point, or a little deeper where none is known.
            off = distance_transform_edt(me)[me]
            to = most if most > peak else peak + min(0.6, 0.1 * off.max())
            t = off / off.max()
            depth = depth + (to - peak) * (1 - (1 - t) ** 2)
        out[sl][me] = depth
    return out


def bowl(wet, most):
    d = distance_transform_edt(wet)
    if not d.max():
        return d
    return most * (1 - (1 - np.minimum(d / d.max(), 1.0)) ** 1.6)


class Lakes:
    """Every lake and pond of the state that is no Great Lake."""

    def __init__(self, work, folder):
        w = pq.read_table(Path(folder) / "water.parquet")
        river = {i: r for i, r, g in zip(w["id"].to_pylist(), w["river"].to_pylist(), w["great"].to_pylist()) if not g}
        t = sources.fetch_overture("water", rivers.MICHIGAN, Path(work))
        ids, g = np.array(t["id"].to_pylist(), object), shapely.from_wkb(t["geometry"].to_pylist())
        keep = np.array([i in river for i in ids]) & np.isin(shapely.get_type_id(g), (3, 6))
        self.g = shapely.make_valid(rivers.to_meters(g[keep]))
        self.area = shapely.area(self.g)
        o = np.argsort(self.area)                                # small first, so the big lake around a pond counts
        self.g, self.area = self.g[o], self.area[o]
        self.river = np.array([river[i] for i in ids[keep]])[o]  # a stretch of river, or a lake that one runs through
        self.tree = shapely.STRtree(self.g)
        lines = json.loads((Path(work) / "contours.json").read_text())
        self.lines, self.line_d = [], []
        for f in lines:
            d = f["attributes"]["MinDepth"]
            if d and d > 0:
                for p in f["geometry"]["paths"]:
                    if len(p) > 1:
                        self.lines.append(shapely.LineString(np.array(p)[:, :2]))
                        self.line_d.append(d * FT)
        self.lines = np.array(self.lines, object)
        self.line_d = np.array(self.line_d)
        deeper = {(n, a): b / a for n, a, b in DEEPER}
        deep = [(f["geometry"]["x"], f["geometry"]["y"], f["attributes"]["MaxDepth"] * FT,
                 deeper.get((f["attributes"]["LakeName"], f["attributes"]["MaxDepth"]), 1.0))
                for f in json.loads((Path(work) / "deepest.json").read_text())
                if f.get("geometry") and (f["attributes"]["MaxDepth"] or 0) > 0]
        self.deep = np.array(deep)
        self.of_lines = self._owners(shapely.line_interpolate_point(self.lines, 0.5, normalized=True))
        self.of_deep = self._owners(shapely.points(self.deep[:, :2]))
        # How deep a lake of a size is: a line through the ones that were measured. People measured the better
        # lakes, so a lake that nobody did is taken as one of the shallower ones of its size.
        most = {}
        for lake, qs in self.of_deep.items():
            most[lake] = self.deep[qs, 2].max()
        a, d = np.log([self.area[k] for k in most]), np.log(list(most.values()))
        self.b, c = np.polyfit(a, d, 1)
        self.a = c + np.percentile(d - self.b * a - c, 30)
        self.known = most
        print(f"{len(self.g)} lakes and ponds, {len(self.of_lines)} with contours ({self.river[list(self.of_lines)].sum()} of them with a river through), {len(most)} with a deepest point; "
              f"else {math.exp(self.a):.3f} * area ^ {self.b:.2f} m", flush=True)

    def _owners(self, pts):
        out = {}
        for p, k in zip(*self.tree.query(pts, predicate="intersects")):
            out.setdefault(int(k), []).append(int(p))
        return out

    @lru_cache(maxsize=16)
    def depths(self, k):
        """(first row, first column on the posts of the whole state, depths) of a lake; rows count south from y = 0."""
        x0, y0, x1, y1 = self.g[k].bounds
        c0, c1 = math.floor(x0 / S) - 1, math.ceil(x1 / S) + 2
        r0, r1 = math.floor(-y1 / S) - 1, math.ceil(-y0 / S) + 2
        tf = Affine(S, 0, (c0 - 0.5) * S, 0, -S, -(r0 - 0.5) * S)
        wet = rasterize([self.g[k]], out_shape=(r1 - r0, c1 - c0), transform=tf, fill=0, dtype="uint8").astype(bool)
        lines = [(self.lines[q], self.line_d[q]) for q in self.of_lines.get(k, [])]
        deepest = [(round(-self.deep[q, 1] / S) - r0, round(self.deep[q, 0] / S) - c0, self.deep[q, 2]) for q in self.of_deep.get(k, [])]
        if lines:
            d = survey(wet, lines, deepest, tf)
            more = max([self.deep[q, 3] for q in self.of_deep.get(k, [])], default=1.0)
            if self.river[k]:                                       # a map of one pond says nothing about the miles beyond
                near = rasterize([g.buffer(250.0) for g, _ in lines], out_shape=wet.shape, transform=tf, fill=0, dtype="uint8")
                d[near == 0] = np.nan
            d *= 1 + (more - 1) * d / max(np.nanmax(d), 1e-6)            # (the shallows stay)
        else:
            most = self.known.get(k, 0.0) or float(np.clip(math.exp(self.a + self.b * math.log(max(self.area[k], 100.0))), 0.9, 15.0))
            d = bowl(wet, most)
        return r0, c0, np.where(wet, d, np.nan).astype(np.float32)


# ---------------------------------------------------------------- one region

_lakes: Lakes | None = None
_args = None


@lru_cache(maxsize=1)
def ground(ri, rj):
    f = Path(_args.work) / "ground" / f"{ri}_{rj}.npz"
    return dict(np.load(f)) if f.exists() else None


def around(ri, rj, m):
    """Water level (cm) and kind at the posts of a region and m posts more on every side."""
    side = REGION * N + 1
    L, K = np.zeros((side + 2 * m,) * 2, np.uint16), np.zeros((side + 2 * m,) * 2, np.uint8)
    for dr in (-1, 1, 0):
        for dc in (-1, 1, 0):
            f = Path(_args.work) / "ground" / f"{ri + dc}_{rj - dr}.npz"
            if not f.exists():
                continue
            with np.load(f) as z:
                a, b = z["L"], z["K"]
            r, c = m + dr * (side - 1), m + dc * (side - 1)
            rs, cs = slice(max(r, 0), min(r + side, len(L))), slice(max(c, 0), min(c + side, len(L)))
            on = (slice(rs.start - r, rs.stop - r), slice(cs.start - c, cs.stop - c))
            take = b[on] > 0
            L[rs, cs][take] = a[on][take]
            K[rs, cs][take] = b[on][take]
    return L, K


def noaa(rows, cols, work):
    """Depth below the lake's datum at posts of the state, NaN where the grids have land."""
    lon, lat = TO_LL.transform(cols * S, -rows * S)
    out = np.full(len(rows), np.nan)
    for lake in LAKES:
        with rasterio.open(Path(work) / f"{lake}.tif") as src:
            c, r = ~src.transform * (lon, lat)
            c, r = c - 0.5, r - 0.5
            on = np.isnan(out) & (c > 1) & (r > 1) & (c < src.width - 2) & (r < src.height - 2)
            if not on.any():
                continue
            r0, c0 = int(r[on].min()) - 1, int(c[on].min()) - 1
            a = src.read(1, window=((r0, int(r[on].max()) + 3), (c0, int(c[on].max()) + 3))).astype(np.float32)
        a[a < -500] = 0
        near = np.minimum(maximum_filter(-a, 3), 30.0)               # deepest around: is this post in the lake at all
        at = np.array([r[on] - r0, c[on] - c0])
        d = map_coordinates(-np.minimum(a, 0.0), at, order=1)
        d[map_coordinates(near, at, order=0) < 0.3] = np.nan
        out[on] = d
    return out


def bluetopo(want, r0, c0, work):
    """Elevation of the bed (m) at the posts where `want`, NaN where NOAA has none. r0, c0: the first post."""
    import pyogrio
    out = np.full(want.shape, np.nan, np.float32)
    rr, cc = np.nonzero(want)
    lon, lat = TO_LL.transform((cc + c0) * S, -(rr + r0) * S)
    meta, _, g, cols = pyogrio.raw.read(Path(work) / "bluetopo.gpkg", bbox=(lon.min(), lat.min(), lon.max(), lat.max()))
    url = cols[list(meta["fields"]).index("GeoTIFF_Link")]
    b = shapely.bounds(shapely.from_wkb(g)) if len(g) else np.zeros((0, 4))
    jobs = []
    for u, (x0, y0, x1, y1) in zip(url, b):
        k = (lon >= x0) & (lon <= x1) & (lat >= y0) & (lat <= y1)
        if u and k.sum() > 3:
            jobs.append((u, rr[k], cc[k]))

    def read(job):
        u, r, c = job
        a0, a1, b0, b1 = r.min(), r.max() + 1, c.min(), c.max() + 1
        tf = Affine(S, 0, (b0 + c0 - 0.5) * S, 0, -S, -(a0 + r0 - 0.5) * S)
        for k in range(4):
            try:
                with rasterio.Env(CPL_VSIL_CURL_ALLOWED_EXTENSIONS=".tif,.tiff"), rasterio.open("/vsicurl/" + u) as src, WarpedVRT(
                        src, crs="EPSG:3078", transform=tf, width=int(b1 - b0), height=int(a1 - a0),
                        resampling=Resampling.average, nodata=np.nan) as v:
                    return r, c, v.read(1)[r - a0, c - b0]
            except rasterio.errors.RasterioIOError:
                if k == 3:
                    raise
                time.sleep(2 + 3 * k)

    with ThreadPoolExecutor(6) as ex:
        for r, c, z in ex.map(read, jobs):
            ok = np.isfinite(z)
            out[r[ok], c[ok]] = z[ok]
    return out


def river_beds(wet, r0, c0, folder):
    """Depths of rivers (m): the area of water a river needs for its flow, spread over its width."""
    off = distance_transform_edt(wet) * S - S / 2
    x0, x1 = c0 * S, (c0 + wet.shape[1]) * S
    y1, y0 = -r0 * S, -(r0 + wet.shape[0]) * S
    t = pq.read_table(Path(folder) / "rivers.parquet", columns=["x0", "y0", "x1", "y1", "q", "v", "class", "xy"],
                      filters=[("x0", "<", x1), ("x1", ">", x0), ("y0", "<", y1), ("y1", ">", y0)])
    pts, need = [], []
    for k in range(t.num_rows):
        q, v, c = t["q"][k].as_py(), t["v"][k].as_py(), t["class"][k].as_py()
        xy = np.asarray(t["xy"][k].values).reshape(-1, 2) / 100.0
        pts.append(xy)
        guess = abs(q - rivers.DEFAULT_FLOW.get(c, 0.08)) < 1e-6
        need.append(np.full(len(xy), np.nan if guess else q / v))
    half = maximum_filter(off, 9)                              # half the width: the farthest from a bank nearby
    half = np.maximum(half, S / 2)
    rr, cc = np.nonzero(wet)
    w = 2 * half[rr, cc]
    usual = 0.55 * (w / 8.0) ** 0.72                           # what a river this wide mostly has
    mean = usual.copy()
    if pts:
        pts, need = np.vstack(pts), np.concatenate(need)
        # The mean of the lines close by, so that nothing jumps where one ends.
        d, i = cKDTree(pts).query(np.column_stack([(cc + c0) * S, -(rr + r0) * S]), k=6, distance_upper_bound=700.0, workers=1)
        ok = np.isfinite(d)
        a = np.where(ok, need[np.minimum(i, len(need) - 1)], np.nan)
        wt = np.where(np.isnan(a), 0.0, 1.0 / np.maximum(d, 5.0))
        has = wt.sum(axis=1) > 0
        a = np.einsum("nk,nk->n", np.nan_to_num(a), wt)[has] / wt.sum(axis=1)[has]
        # (a creek's mouth can have the flow of the lake in the data, and an arm of a river that of the whole)
        mean[has] = np.clip(a / w[has], 0.4 * usual[has], 1.6 * usual[has])
    x = np.clip(off[rr, cc] / half[rr, cc], 0.0, 1.0)
    out = np.full(wet.shape, np.nan, np.float32)
    out[rr, cc] = np.maximum(mean * 1.5 * (1 - (1 - x) ** 2), 0.3)
    return out


def region(key):
    ri, rj = key
    t0 = time.time()
    m = N                                                    # a tile more on each side, for the distances
    side = REGION * N + 1
    L, K = around(ri, rj, m)
    r0, c0 = -(rj + 1) * REGION * N - m, ri * REGION * N - m     # the first post, counted over the state
    wet = K > 0
    D = np.full(L.shape, np.nan, np.float32)
    src = np.zeros(4, np.int64)                              # posts from: NOAA grids, BlueTopo, lakes, rivers

    # (Open water of an inland lake is marked like a Great Lake.)
    here = shapely.box(c0 * S, -(r0 + len(L)) * S, (c0 + len(L)) * S, -r0 * S)
    for k in sorted(_lakes.tree.query(here)) if wet.any() else []:
        k = int(k)
        if _lakes.river[k] and k not in _lakes.of_lines:         # nobody measured it: see river_beds()
            continue
        a, b, d = _lakes.depths(k)
        rs, cs = slice(max(a - r0, 0), min(a - r0 + d.shape[0], len(L))), slice(max(b - c0, 0), min(b - c0 + d.shape[1], len(L)))
        if rs.start >= rs.stop or cs.start >= cs.stop:
            continue
        d = d[rs.start - a + r0:rs.stop - a + r0, cs.start - b + c0:cs.stop - b + c0]
        ok = np.isfinite(d) & (wet[rs, cs] if _lakes.river[k] else wet[rs, cs] & (K[rs, cs] != RIVER))
        D[rs, cs][ok] = d[ok]
    src[2] = np.isfinite(D).sum()

    great = (K == GREAT) & np.isnan(D)
    if great.any():
        rr, cc = np.nonzero(great)
        D[rr, cc] = noaa(rr + r0, cc + c0, _args.work)
        src[0] = np.isfinite(D).sum() - src[2]
    # Wide rivers and harbors.
    river = K == RIVER
    ask = (great | river) & np.isnan(D)
    if ask.any():
        z = bluetopo(ask, r0, c0, _args.work)
        d = L * 0.01 - z
        ok = ask & (d > 0.3) & (d < 60)                      # (else that is the surface seen by a laser)
        D[ok] = d[ok]
        src[1] = ok.sum()
    if river.any():
        d = river_beds(river, r0, c0, _args.rivers)
        gap = river & np.isnan(D)
        # Next to measured bed the estimate starts at what was measured.
        if (river & ~gap).any():
            far, (a, b) = distance_transform_edt(~(river & ~gap), return_indices=True)
            t = np.clip(1 - far * S / 300.0, 0, 1)
            d = np.where(gap, d * (1 - t) + np.where(t > 0, D[a, b], 0) * t, d)
        D[gap] = d[gap]
        src[3] = gap.sum()

    # Small gaps between the outlines take the nearest depth.
    gap = wet & np.isnan(D)
    if gap.any() and (~np.isnan(D)).any():
        far, (a, b) = distance_transform_edt(np.isnan(D), return_indices=True)
        fill = gap & (far <= 4)
        D[fill] = D[a[fill], b[fill]]

    inner = (slice(m, m + side),) * 2
    G = ground(ri, rj)
    # The posts beside dry land stay: with them the pack puts the water's edge on the mapped shore.
    grid = np.array([[0, 1, 1], [1, 1, 1], [1, 1, 0]], bool)
    edge = wet & binary_dilation(~wet, grid)
    D = np.maximum(D, LEAST)
    d, l = D[inner], L[inner]
    move = wet[inner] & ~edge[inner] & np.isfinite(d) & G["have"]
    # Nobody sees half a meter at the bottom of a deep lake, but it makes the files bigger.
    d = d.copy()
    for deeper, by in ((3.0, 0.2), (10.0, 0.5), (30.0, 1.0)):
        k = move & (d > deeper)
        d[k] = np.round(d[k] / by) * by
    bed = np.zeros(d.shape, np.int32)
    bed[move] = np.round((l[move] * 0.01 - d[move] + BELOW) * 10).astype(np.int32)

    rows, blobs = [], []
    for i, j, total in sorted(G["sums"].tolist()):
        r, c = (rj * REGION + REGION - 1 - j) * N, (i - ri * REGION) * N
        a, on = bed[r:r + N + 1, c:c + N + 1], move[r:r + N + 1, c:c + N + 1]
        if not on.any():
            continue
        v = a[on]
        step = np.diff(v, prepend=0).astype(np.int16).astype("<i2").tobytes()
        rows.append(((i - ri * REGION) * REGION + j - rj * REGION, total, len(v)))
        blobs.append(zlib.compress(np.packbits(on, bitorder="little").tobytes() + step[::2] + step[1::2], 9))
    sea = b""
    away = sorted(G["open"].tolist())
    n_open = 0
    for i, j in away:
        r, c = (rj * REGION + REGION - 1 - j) * N, (i - ri * REGION) * N
        a = d[r:r + N + 1:N // OPEN, c:c + N + 1:N // OPEN]
        if np.isnan(a).all():
            continue
        a = np.where(np.isnan(a), 3.0, a)
        sea += struct.pack("<H", (i - ri * REGION) * REGION + j - rj * REGION) + np.round(a * 10).astype("<u2").tobytes()
        n_open += 1
    sea = zlib.compress(sea, 9) if n_open else b""
    out = Path(_args.out) / f"{ri}_{rj}.bin"
    out.unlink(missing_ok=True)
    if rows or n_open:
        head = b"MID1" + struct.pack("<HHI", len(rows), n_open, len(sea))
        at = len(head) + 16 * len(rows) + len(sea)
        table = b""
        for (place, total, posts), blob in zip(rows, blobs):
            table += struct.pack("<HHIII", place, posts, total, at, len(blob))
            at += len(blob)
        out.write_bytes(head + table + sea + b"".join(blobs))
    if _args.keep:
        np.savez_compressed(Path(_args.keep) / f"{ri}_{rj}.npz", D=d, K=K[inner])
    size = out.stat().st_size if out.exists() else 0
    lost = int((wet[inner] & ~edge[inner] & np.isnan(d)).sum())
    return key, src.tolist(), lost, float(np.nanmax(d)) if np.isfinite(d).any() else 0.0, size, time.time() - t0


def cmd_build(args):
    global _lakes, _args
    _args = args
    _lakes = Lakes(args.work, args.rivers)                   # once, shared by the forked workers
    Path(args.out).mkdir(parents=True, exist_ok=True)
    if args.keep:
        Path(args.keep).mkdir(parents=True, exist_ok=True)
    files = sorted((Path(args.work) / "ground").glob("*_*.npz"), key=lambda p: -p.stat().st_size)
    keys = [tuple(map(int, p.stem.split("_"))) for p in files if ".part" not in p.name]
    if args.regions:
        keys = [k for k in keys if f"{k[0]},{k[1]}" in args.regions]
    size, posts, lost, t0 = 0, np.zeros(4, np.int64), 0, time.time()
    with ProcessPoolExecutor(args.jobs, mp_context=multiprocessing.get_context("fork")) as ex:
        for key, src, gone, deep, n, took in ex.map(region, keys):
            size += n
            posts += src
            lost += gone
            print(f"{key[0]},{key[1]}: posts {src}, {gone} unknown, to {deep:.1f} m, {n / 1e3:.0f} kB, {took:.0f} s", flush=True)
    print(f"{size / 1e6:.1f} MB, posts from NOAA grids, BlueTopo, lakes, rivers: {posts.tolist()}, {lost} unknown, {time.time() - t0:.0f} s")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("fetch")
    p.set_defaults(fn=cmd_fetch)
    g = sub.add_parser("ground")
    g.add_argument("--packs", required=True)
    g.set_defaults(fn=cmd_ground)
    b = sub.add_parser("build")
    b.add_argument("--rivers", required=True, help="folder with rivers.parquet and water.parquet (rivers.zip of the map release)")
    b.add_argument("--out", default=str(ROOT / "game/data/depths"))
    b.add_argument("--regions", nargs="*", help="only these, like 16,14")
    b.add_argument("--keep", help="also write the depths themselves here, to check them")
    b.set_defaults(fn=cmd_build)
    for q in (p, g, b):
        q.add_argument("--work", required=True)
        q.add_argument("--jobs", type=int, default=3)
    args = ap.parse_args()
    args.fn(args)


if __name__ == "__main__":
    main()
