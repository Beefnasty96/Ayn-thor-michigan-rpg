"""What the ground is made of: ESA WorldCover (10 m satellite land cover) refined with the land
use, land and infrastructure polygons of Overture Maps (parks, parking lots, sports fields, golf
courses, orchards, quarries, farms, beaches ...). The result is a grid of class ids that the
game's terrain shader turns into textures (game/shaders/terrain.gdshader)."""
from __future__ import annotations

import numpy as np
import rasterio
import shapely
from rasterio.features import rasterize
from rasterio.warp import Resampling, reproject
from scipy.ndimage import distance_transform_edt, gaussian_filter, uniform_filter

import sources

# ESA WorldCover value -> class id. Ids above 11 come from the maps below.
WORLDCOVER = {0: 0, 10: 1, 20: 2, 30: 3, 40: 4, 50: 5, 60: 6, 70: 7, 80: 8, 90: 9, 95: 10, 100: 11}
NAMES = ["none", "tree", "shrub", "meadow", "crop", "yard", "sand", "snow", "water", "wetland", "mangrove",
         "moss", "asphalt", "lawn", "sports", "golf", "dune", "gravel", "orchard", "rock", "paving", "bank",
         "scrub", "dirt", "garden_tree"]
TREE, SHRUB, MEADOW, CROP, YARD, SAND, WATER, WETLAND = 1, 2, 3, 4, 5, 6, 8, 9
ASPHALT, LAWN, SPORTS, GOLF, DUNE, GRAVEL, ORCHARD, ROCK, PAVING, BANK, SCRUB, DIRT, GARDEN_TREE = range(12, 25)
OPEN = (MEADOW, CROP, YARD, SAND, SHRUB, WETLAND)       # what a map polygon may replace without trees

# Drawn in this order. (theme type, class) -> (class id, replaces also tree cells)
USES = [
    ("land", {"grassland": MEADOW, "grass": MEADOW, "scrub": SCRUB, "heath": SCRUB, "shrubbery": SHRUB,
              "wetland": WETLAND}, False),
    ("land_use", {"farmland": CROP, "meadow": MEADOW, "farmyard": GRAVEL}, False),
    ("land_use", {"park": LAWN, "cemetery": LAWN, "grave_yard": LAWN, "school": LAWN, "university": LAWN,
                  "college": LAWN, "recreation_ground": LAWN, "camp_site": LAWN, "golf_course": LAWN, "rough": LAWN,
                  "village_green": LAWN, "dog_park": LAWN, "grass": LAWN, "garden": LAWN}, False),
    ("land_use", {"construction": GRAVEL, "brownfield": GRAVEL, "quarry": GRAVEL, "landfill": GRAVEL,
                  "railway": GRAVEL}, True),
    ("land_use", {"orchard": ORCHARD, "vineyard": ORCHARD, "plant_nursery": ORCHARD}, False),
    ("land_use", {"fairway": GOLF, "driving_range": GOLF, "tee": GOLF, "green": GOLF}, True),
    ("land", {"beach": SAND, "sand": SAND, "dune": DUNE, "rock": ROCK, "bare_rock": ROCK, "scree": ROCK, "cliff": ROCK,
              "shingle": ROCK}, True),
    ("land_use", {"bunker": SAND, "playground": DIRT, "pitch": SPORTS, "stadium": SPORTS, "pedestrian": PAVING}, True),
    ("infrastructure", {"parking": ASPHALT, "apron": ASPHALT, "runway": ASPHALT, "taxiway": ASPHALT,
                        "helipad": ASPHALT}, True),
]
STRIP = {"runway": 40.0, "taxiway": 18.0}               # airport lines: width in meters


def worldcover(shape, tf, crs, bbox, log):
    """WorldCover on the finer grid, with the 10 m squares rounded off."""
    raw = np.zeros(shape, np.uint8)
    for url in sources.worldcover_urls(*bbox):
        name = url.rsplit("/", 1)[-1]
        try:
            with rasterio.open(url) as src:
                tmp = np.zeros_like(raw)
                reproject(rasterio.band(src, 1), tmp, src_nodata=0, dst_transform=tf, dst_crs=crs, dst_nodata=0,
                          resampling=Resampling.nearest)
                raw = np.where(raw == 0, tmp, raw)
                log(f"  WorldCover {name}")
        except rasterio.errors.RasterioIOError:
            log(f"  WorldCover missing {name}")
    best = np.full(shape, -1.0, np.float32)
    out = np.zeros(shape, np.uint8)
    for k in np.unique(raw):
        w = gaussian_filter((raw == k).astype(np.float32), 1.3)
        more = w > best
        best[more] = w[more]
        out[more] = WORLDCOVER.get(int(k), 0)
    return out


def paint_uses(L, tf, tables, to_meters):
    """Overlay the mapped land uses on the land cover grid."""
    found = {}
    for typ, t in tables.items():
        geoms = shapely.from_wkb(t["geometry"].to_pylist())
        for g, c in zip(geoms, t["class"].to_pylist()):
            if g.geom_type in ("Polygon", "MultiPolygon"):
                found.setdefault((typ, c), []).append(to_meters(g))
            elif c in STRIP and g.geom_type in ("LineString", "MultiLineString"):
                found.setdefault((typ, c), []).append(to_meters(g).buffer(STRIP[c] / 2, cap_style="flat"))
    for typ, classes, trees in USES:
        for cls, k in classes.items():
            geoms = found.get((typ, cls))
            if not geoms:
                continue
            m = rasterize(geoms, out_shape=L.shape, transform=tf, fill=0, dtype="uint8").astype(bool)
            L[m & (L != WATER) & (np.ones_like(m) if trees else np.isin(L, OPEN + (LAWN, SCRUB)))] = k
    return L


def bare_ground(L, building_mask, coast, cell):
    """What a satellite sees as bare is sand on the coast, but gravel lots and yards in a town and
    dirt inland. Returns the distance to the nearest building."""
    near = distance_transform_edt(~building_mask) * cell if building_mask.any() else np.full(L.shape, 1e9)
    bare = L == SAND
    L[bare & ~coast] = DIRT
    L[bare & (near < 60.0)] = GRAVEL
    return near


def town_or_country(L, building_mask, near, cell):
    """Grass near buildings is lawn, also under trees; ground that is built up all round is paved."""
    L[(L == MEADOW) & (near < 32.0)] = LAWN
    L[(L == TREE) & (near < 20.0)] = GARDEN_TREE
    # Satellites see a dense block as "built": what is not a building there is mostly asphalt.
    built = uniform_filter((L == YARD).astype(np.float32), int(70 / cell))
    roofs = uniform_filter(building_mask.astype(np.float32), int(70 / cell))
    L[(L == YARD) & (built > 0.72) & (roofs > 0.16)] = PAVING
    L[(L == YARD) & (built > 0.72) & (roofs <= 0.16)] = ASPHALT
    return L
