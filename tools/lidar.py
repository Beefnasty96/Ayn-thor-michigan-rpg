"""Heights of buildings and the ground from the USGS's laser scans (3DEP, public domain).

The scans are read straight from the public bucket `usgs-lidar-public` (Entwine point tiles): only the
parts around the asked for area, thinned to about `spacing` meters between points."""
from __future__ import annotations

import http.client
import io
import json
import math
import re
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import laspy
import numpy as np
import shapely
from pyproj import Transformer
from shapely.geometry import shape

BUCKET = "https://s3-us-west-2.amazonaws.com/usgs-lidar-public/"
SURVEYS = "https://raw.githubusercontent.com/hobuinc/usgs-lidar/master/boundaries/resources.geojson"
MICHIGAN = shapely.box(-90.5, 41.6, -82.3, 48.3)
TO_WEB = Transformer.from_crs(3078, 3857, always_xy=True)
WEB_TO_LL = Transformer.from_crs(3857, 4326, always_xy=True)
NOISE = (7, 18)
GROUND = 2


def get(url, tries=5):
    for k in range(tries):
        try:
            return urllib.request.urlopen(url, timeout=60).read()
        except (OSError, http.client.HTTPException):
            if k == tries - 1:
                raise
            time.sleep(1 + 2 * k)


class Scans:
    def __init__(self):
        found = json.loads(get(SURVEYS))["features"]
        self.areas = [(f["properties"]["name"], g) for f in found
                      if (g := shape(f["geometry"])).intersects(MICHIGAN)]
        self.meta, self.tree = {}, {}

    def _meta(self, name):
        if name not in self.meta:
            self.meta[name] = json.loads(get(f"{BUCKET}{name}/ept.json"))
        return self.meta[name]

    def _tree(self, name, key):
        if (name, key) not in self.tree:
            self.tree[name, key] = json.loads(get(f"{BUCKET}{name}/ept-hierarchy/{key}.json"))
        return self.tree[name, key]

    def _nodes(self, name, box, deepest):
        b, out = self._meta(name)["bounds"], []
        size = b[3] - b[0]

        def walk(d, x, y, z, tree):
            s = size / 2 ** d
            x0, y0 = b[0] + x * s, b[1] + y * s
            if x0 > box[2] or x0 + s < box[0] or y0 > box[3] or y0 + s < box[1]:
                return
            key = f"{d}-{x}-{y}-{z}"
            count = tree.get(key, 0)
            if count == -1:
                tree = self._tree(name, key)
                count = tree.get(key, 0)
            if count == 0:
                return
            out.append(key)
            if d < deepest:
                for q in range(8):
                    walk(d + 1, 2 * x + (q & 1), 2 * y + (q >> 1 & 1), 2 * z + (q >> 2 & 1), tree)

        walk(0, 0, 0, 0, self._tree(name, "0-0-0-0"))
        return out

    def points(self, area, spacing=0.7):
        """(survey, [[x, y, z, class], ...]) in EPSG:3078 around a polygon, from the newest survey
        that covers it; (None, None) if there is none."""
        x, y = TO_WEB.transform(*np.array(area.buffer(25).envelope.exterior.coords).T)
        box = (min(x), min(y), max(x), max(y))
        middle = shapely.Point(WEB_TO_LL.transform((box[0] + box[2]) / 2, (box[1] + box[3]) / 2))
        near = [n for n, g in self.areas if g.distance(middle) < 0.004]
        year = {n: int((re.findall(r"20[012]\d", n) or ["2000"])[0]) for n in near}
        for name in sorted(near, key=lambda n: -year[n]):
            m = self._meta(name)
            if m["srs"].get("horizontal") != "3857":
                continue
            deepest = max(0, math.ceil(math.log2((m["bounds"][3] - m["bounds"][0]) / m["span"] / spacing)))

            def read(key):
                las = laspy.read(io.BytesIO(get(f"{BUCKET}{name}/ept-data/{key}.laz")), laz_backend=laspy.LazBackend.Lazrs)
                px, py = np.asarray(las.x), np.asarray(las.y)
                o = (px > box[0]) & (px < box[2]) & (py > box[1]) & (py < box[3])
                return np.c_[px[o], py[o], np.asarray(las.z)[o], np.asarray(las.classification)[o]]

            keys = self._nodes(name, box, deepest)
            with ThreadPoolExecutor(10) as ex:
                p = np.vstack([np.zeros((0, 4)), *ex.map(read, keys)])
            if len(p) < area.area * 0.15:
                continue
            p[:, 0], p[:, 1] = TO_WEB.transform(p[:, 0], p[:, 1], direction="INVERSE")
            return name, p[~np.isin(p[:, 3], NOISE)]
        return None, None

    def raster(self, area, spacing=0.7):
        """{"x0", "y0", "top", "ground"}: highest point and lowest ground point in each square meter."""
        name, p = self.points(area, spacing)
        if name is None:
            return None
        b = area.buffer(25).bounds
        x0, y0 = int(b[0]), int(b[1])
        w, h = int(b[2]) - x0 + 1, int(b[3]) - y0 + 1
        p = p[(p[:, 0] >= x0) & (p[:, 1] >= y0) & (p[:, 0] < x0 + w) & (p[:, 1] < y0 + h)]
        i = (p[:, 1] - y0).astype(int) * w + (p[:, 0] - x0).astype(int)
        top, ground = np.full(w * h, -np.inf), np.full(w * h, np.inf)
        np.maximum.at(top, i, p[:, 2])
        g = p[:, 3] == GROUND
        np.minimum.at(ground, i[g], p[g, 2])
        top[np.isinf(top)] = np.nan
        ground[np.isinf(ground)] = np.nan
        return {"x0": x0, "y0": y0, "top": top.reshape(h, w).astype("f4"), "ground": ground.reshape(h, w).astype("f4")}
