"""Download helpers for the open data sources used by the Michigan map.

All sources are public and need no account:
  * USGS 3DEP 1/3 arc-second DEM (~10 m)        - elevation (public domain)
  * ESA WorldCover 2021 v200 (10 m)               - land cover (CC BY 4.0)
  * Overture Maps GeoParquet (OSM, Microsoft, Google, Esri ... ) - roads, buildings,
    water, places (ODbL / CDLA, see ATTRIBUTION.md)

Rasters are read straight from S3 over HTTP range requests, so only the part we
need is downloaded. Overture is read with pyarrow, filtering on the per-row bbox
column so parquet row groups outside the area are skipped.
"""
from __future__ import annotations

import math
import os
from pathlib import Path

import pyarrow as pa
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.fs as pafs
import pyarrow.parquet as pq
import shapely

OVERTURE_RELEASE = os.environ.get("OVERTURE_RELEASE", "2026-12-16.0")
OVERTURE_BUCKET = "overturemaps-us-west-2"

# GDAL settings for fast remote COG reads.
os.environ.setdefault("GDAL_DISABLE_READDIR_ON_OPEN", "EMPTY_DIR")
os.environ.setdefault("CPL_VSIL_CURL_ALLOWED_EXTENSIONS", ".tif")
os.environ.setdefault("GDAL_HTTP_MULTIRANGE", "YES")
os.environ.setdefault("GDAL_HTTP_MERGE_CONSECUTIVE_RANGES", "YES")
os.environ.setdefault("GDAL_CACHEMAX", "1024")
os.environ.setdefault("VSI_CACHE", "TRUE")


def dem_urls(lon_min, lat_min, lon_max, lat_max):
    """USGS 3DEP 1/3" tiles are 1x1 degree, named by their north-west corner."""
    urls = []
    for lat in range(math.floor(lat_min), math.floor(lat_max) + 1):
        for lon in range(math.floor(lon_min), math.floor(lon_max) + 1):
            name = f"n{lat + 1:02d}w{-lon:03d}"
            urls.append(
                "/vsicurl/https://prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/13/TIFF/"
                f"current/{name}/USGS_13_{name}.tif"
            )
    return urls


def worldcover_urls(lon_min, lat_min, lon_max, lat_max):
    """ESA WorldCover tiles are 3x3 degrees, named by their south-west corner."""
    urls = set()
    for lat in range(math.floor(lat_min), math.floor(lat_max) + 1):
        for lon in range(math.floor(lon_min), math.floor(lon_max) + 1):
            la = (lat // 3) * 3
            lo = (lon // 3) * 3
            ns = f"N{la:02d}" if la >= 0 else f"S{-la:02d}"
            ew = f"W{-lo:03d}" if lo < 0 else f"E{lo:03d}"
            urls.add(
                "/vsicurl/https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/"
                f"ESA_WorldCover_10m_2021_v200_{ns}{ew}_Map.tif"
            )
    return sorted(urls)


def _s3():
    proxy = os.environ.get("HTTPS_PROXY") or os.environ.get("https_proxy")
    kw = dict(anonymous=True, region="us-west-2")
    if proxy:
        kw["proxy_options"] = proxy
    return pafs.S3FileSystem(**kw)


OVERTURE_LAYERS = {
    "building": ("buildings", "building",
                 ["id", "geometry", "height", "num_floors", "class", "subtype", "roof_shape", "names"]),
    "segment": ("transportation", "segment",
                ["id", "geometry", "subtype", "class", "subclass", "road_flags", "rail_flags", "names", "width_rules",
                 "connectors", "level_rules", "access_restrictions"]),
    "water": ("base", "water", ["id", "geometry", "subtype", "class", "is_intermittent", "names"]),
    "land_use": ("base", "land_use", ["id", "geometry", "class"]),
    "land": ("base", "land", ["id", "geometry", "class"]),
    "infrastructure": ("base", "infrastructure", ["id", "geometry", "class"]),
    "place": ("places", "place", ["id", "geometry", "names", "basic_category", "confidence"]),
}


def michigan_boundary(to_meters):
    """Michigan as one polygon (includes its Great Lakes waters)."""
    dset = ds.dataset(f"{OVERTURE_BUCKET}/release/{OVERTURE_RELEASE}/theme=divisions/type=division_area/",
                      filesystem=_s3(), format="parquet")
    tb = dset.to_table(filter=(pc.field("region") == "US-MI") & (pc.field("subtype") == "region"), columns=["geometry"])
    return shapely.unary_union([to_meters(g) for g in shapely.from_wkb(tb.column("geometry").to_pylist())])


def fetch_overture(layer: str, bbox, cache_dir: Path) -> pa.Table:
    """Return an Overture layer clipped (by bbox overlap) to bbox=(lon0, lat0, lon1, lat1).

    Results are cached as parquet so re-running the build is fast.
    """
    theme, typ, cols = OVERTURE_LAYERS[layer]
    lon0, lat0, lon1, lat1 = bbox
    key = f"{layer}{len(cols)}_{OVERTURE_RELEASE}_{lon0:.4f}_{lat0:.4f}_{lon1:.4f}_{lat1:.4f}.parquet"
    cache = cache_dir / key
    if cache.exists():
        return pq.read_table(cache)
    path = f"{OVERTURE_BUCKET}/release/{OVERTURE_RELEASE}/theme={theme}/type={typ}/"
    dset = ds.dataset(path, filesystem=_s3(), format="parquet")
    cols = [c for c in cols if c in dset.schema.names]
    f = ((pc.field("bbox", "xmin") < lon1) & (pc.field("bbox", "xmax") > lon0)
         & (pc.field("bbox", "ymin") < lat1) & (pc.field("bbox", "ymax") > lat0))
    table = dset.to_table(columns=cols, filter=f)
    cache_dir.mkdir(parents=True, exist_ok=True)
    pq.write_table(table, cache)
    return table
