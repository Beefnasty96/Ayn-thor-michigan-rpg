"""Writes game/data/lighthouses.json: where every lighthouse of Michigan stands and what it is made of.

    python tools/lighthouses.py [--packs DIR]

What they look like is in lighthouse_facts.py. This puts each onto the map: at its coordinates, or, where the map has a building
that is this lighthouse, on that building's middle and turned as it is (needs the map packs the game keeps in user://map4)."""
import argparse
import json
import math
import os
import struct
import zipfile
from pathlib import Path

import shapely
from pyproj import Transformer

from lighthouse_facts import LIGHTS, PIERS, PLACES

OUT = Path(__file__).parent.parent / "game/data/lighthouses.json"
PACKS = "~/.local/share/godot/app_userdata/Michigan 1-1/map4"
TO_MAP = Transformer.from_crs(4326, 3078, always_xy=True)
FEET = 0.3048
NEAREST = 25.0                   # a building further than this from where it should be is another one


class Map:
    def __init__(self, folder):
        self.folder = Path(os.path.expanduser(folder))
        self.regions, self.tiles = {}, {}

    def tile(self, i, j):
        """(heights, everything else) of a tile, or None for open water and what isn't here."""
        if (i, j) not in self.tiles:
            r = (i // 32, j // 32)
            if r not in self.regions:
                f = self.folder / f"packs/r{r[0]}_{r[1]}.zip"
                self.regions[r] = zipfile.ZipFile(f) if f.exists() else None
            z, got = self.regions[r], None
            if z is not None and f"tiles/{i}_{j}.bin" in z.namelist():
                got = z.read(f"tiles/{i}_{j}.bin"), json.loads(z.read(f"tiles/{i}_{j}.json"))
            self.tiles[i, j] = got
        return self.tiles[i, j]

    def height(self, x, y):
        i, j = int(x // 1000), int(y // 1000)
        t = self.tile(i, j)
        if t is None:
            return None
        n = struct.unpack_from("<H", t[0], 4)[0]
        c, r = (min(round(v / 1000 * n), n) for v in (x - i * 1000, (j + 1) * 1000 - y))
        return struct.unpack_from("<H", t[0], 16 + 2 * (r * (n + 1) + c))[0] / 100

    def building(self, x, y):
        """The outline of the building there."""
        best = None
        for i in range(int(x // 1000) - 1, int(x // 1000) + 2):
            for j in range(int(y // 1000) - 1, int(y // 1000) + 2):
                t = self.tile(i, j)
                for b in t[1].get("buildings", []) if t else []:
                    o = b["o"]
                    if len(o) < 6:
                        continue
                    p = shapely.Polygon([(i * 1000 + o[k], (j + 1) * 1000 - o[k + 1]) for k in range(0, len(o) - 1, 2)])
                    d = p.minimum_rotated_rectangle.centroid.distance(shapely.Point(x, y))
                    if d < NEAREST and (best is None or d < best[0]):
                        best = d, p
        return best and best[1]


def level(lon, lat):
    """How high the water stands there, as in the game."""
    if lon > -83.2 and lat < 42.1:
        return 174.2
    if lon > -83.2 and lat < 42.38:
        return 174.6
    if lon > -82.95 and lat < 42.9:
        return 175.1
    return 183.4 if lat > 46.44 and not -84.36 < lon else 176.4


def spread(it):
    """How far it reaches on the ground from the middle of its tower: x0, x1, z0, z1 (without what is under it)."""
    t, h = it["tower"], it["house"]
    r = t["r"][0]
    out = [-r, r, -r, r]
    if h:
        w, d = h["w"], h["d"]
        where = h["at"]
        if where == "mid":
            box = [-w / 2, w / 2, -d / 2, d / 2]
        elif where == "in":
            box = [-w / 2, w / 2, r - d, r]
        elif where == "corner":
            box = [-r, w - r, r - d, r]
        elif where == "side":
            box = [r, r + w, r - d, r]
        else:
            gap = r + (0 if where == "front" else where)
            box = [-w / 2, w / 2, -gap - d, -gap]
        h["box"] = [round(v, 2) for v in box]
        out = [min(out[0], box[0]), max(out[1], box[1]), min(out[2], box[2]), max(out[3], box[3])]
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--packs", default=PACKS)
    land = Map(ap.parse_args().packs)
    out = []
    for it in LIGHTS:
        name = it["name"]
        lon, lat = it["at"] or PLACES[name]
        x, y = TO_MAP.transform(lon, lat)
        box, face, note = spread(it), it["face"] or 0, ""
        if it["fit"]:
            b = land.building(x + it["fit"][0], y + it["fit"][1])
            if b is None:
                raise SystemExit(f"{name}: no building on the map there")
            c = list(b.minimum_rotated_rectangle.exterior.coords)
            axis = math.degrees(math.atan2(c[1][0] - c[0][0], c[1][1] - c[0][1]))
            face = min((axis + 90 * k for k in range(4)), key=lambda a: abs((a - face + 180) % 360 - 180)) % 360
            note = f"fits, turned {(face - it['face'] + 180) % 360 - 180:+.0f}"
            m = b.minimum_rotated_rectangle.centroid
            # From the middle of the building to the tower.
            a = math.radians(face)
            front, right = (math.sin(a), math.cos(a)), (-math.cos(a), math.sin(a))
            u, v = (box[0] + box[1]) / 2, (box[2] + box[3]) / 2
            x, y = m.x - right[0] * u - front[0] * v, m.y - right[1] * u - front[1] * v
        else:
            x, y = x + it["move"][0], y + it["move"][1]
        base = it["base"]
        pier = PIERS.get(name)
        if pier:
            x, y = x + pier.get("at", (0, 0))[0], y + pier.get("at", (0, 0))[1]
            if base and not base.get("land"):
                base |= {"h": round(pier["h"] + .06, 2), "pier": 1}
        ground, water = land.height(x, y), level(lon, lat)
        wet = ground is None or ground < water + 0.2
        if wet and base is None or wet and base.get("land"):
            print("  IN THE WATER:", name, ground)
        row = {"n": name, "y": it["year"], "at": [round(x, 1), round(y, 1)], "face": round(face, 1), "water": water, "tower": it["tower"]}
        row |= {k: it[k] for k in ("house", "base") if it[k]}
        row |= {k: it[k] for k in ("walk", "roofed") if it.get(k)}
        row["tower"]["h"] = round(it["tower"]["ft"] * FEET, 2)
        out.append(row)
        print(f"{name:48s} {x:9.0f} {y:9.0f} face {face:4.0f}  ground {ground if ground is None else round(ground - water, 1)} over the water  {note}")
    out.sort(key=lambda r: r["n"])
    OUT.write_text("[\n" + ",\n".join(json.dumps(r, separators=(",", ":")) for r in out) + "\n]\n")
    print(len(out), "lighthouses,", OUT.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
