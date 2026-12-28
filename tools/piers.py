"""Writes game/data/piers.json: the piers and breakwaters that lead to the lighthouses of Michigan.

    python tools/piers.py [--packs DIR] [--cache DIR] [--picture out.png]

Outlines and what they are made of: OpenStreetMap by way of Overture Maps. Where nobody drew one, the shoreline still goes round it:
then it is the part of the land that is too narrow to be anything else. Run tools/lighthouses.py before: it says where the lights
stand and how high the piers under them are (PIERS in lighthouse_facts.py)."""
import argparse
import heapq
import json
import math
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq
import shapely
import shapely.ops
from pyproj import Transformer

import sources
from lighthouse_facts import PIERS
from lighthouses import PACKS, TO_MAP, Map

DATA = Path(__file__).parent.parent / "game/data"
TO_WORLD = Transformer.from_crs(3078, 4326, always_xy=True)
FAR = 1700.0                     # no pier is longer
CELL = 7.8125                    # of the ground in the game
GAP = 9.0                        # two pieces so close are one pier
SIDE = 60.0                      # a harbor's other pier is there too if it comes so close to the first
LAND = 13.0                      # what is less than twice as wide is a pier


def layer(name, box, cache):
    """[(shape in map meters, what it is, what it is made of)]"""
    lon0, lat0 = TO_WORLD.transform(box[0], box[1])
    lon1, lat1 = TO_WORLD.transform(box[2], box[3])
    file = cache / f"{name}_{box[0]:.0f}_{box[1]:.0f}.parquet"
    if not file.exists():
        import pyarrow.compute as pc
        import pyarrow.dataset as ds
        cache.mkdir(parents=True, exist_ok=True)
        f = ((pc.field("bbox", "xmin") < lon1) & (pc.field("bbox", "xmax") > lon0)
             & (pc.field("bbox", "ymin") < lat1) & (pc.field("bbox", "ymax") > lat0))
        d = ds.dataset(f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}/theme=base/type={name}/", filesystem=sources._s3(), format="parquet")
        pq.write_table(d.to_table(columns=["id", "geometry", "class", "source_tags"], filter=f), file)
    out = []
    window = shapely.box(lon0 - .01, lat0 - .01, lon1 + .01, lat1 + .01)
    for r in pq.read_table(file).to_pylist():
        g = shapely.from_wkb(r["geometry"])
        g = shapely.intersection(g, window) if shapely.get_num_coordinates(g) > 5000 else g
        g = shapely.transform(g, lambda a: np.column_stack(TO_MAP.transform(a[:, 0], a[:, 1])))
        out.append((g, r["class"], dict(r["source_tags"] or []).get("material", "")))
    return out


def reach_of(light):
    x, y = light["at"]
    return x - FAR, y - FAR, x + FAR, y + FAR


def polygons(g):
    return [p for p in getattr(g, "geoms", [g]) if p.geom_type == "Polygon" and p.area > 12.0]


def pieces(light, how, cache):
    """[(outline, "c" for concrete or "r" for rock)] of the pier under a light, and the dry land there."""
    x, y = light["at"]
    box = reach_of(light)
    here = shapely.Point(x, y)
    land = shapely.union_all([g.buffer(0) for g, k, _ in layer("land", box, cache) if k == "land" and g.geom_type.endswith("Polygon")])
    lake = shapely.union_all([g.buffer(0) for g, _, _ in layer("water", box, cache) if g.geom_type.endswith("Polygon")])
    land = land.intersection(shapely.box(*box)).difference(lake)
    wide = shapely.union_all([p for p in polygons(land.buffer(-LAND).buffer(LAND + 1.0)) if p.area > 6000.0])
    found = []
    for g, kind, stuff in layer("infrastructure", box, cache):
        if kind not in ("pier", "breakwater") or g.length < 20.0:
            continue
        if g.geom_type.endswith("LineString"):
            if kind == "pier" and g.distance(here) > GAP:
                continue                      # somebody's dock
            g = g.buffer(how.get("wide", 2.4), cap_style="flat", join_style="mitre")
        elif kind == "pier" and g.distance(here) > 60.0:
            continue
        found += [(p, "r" if stuff in ("rock", "stone") and not how.get("k") else how.get("k", "c")) for p in polygons(g.buffer(0))]
    if how.get("thin"):
        near = land.difference(wide).intersection(here.buffer(how["thin"]))
        found += [(p.buffer(.6).intersection(land), ("r" if how.get("soft") else how.get("k", "c"))) for p in polygons(near.buffer(-.6)) if p.length > 60.0]
    if how.get("more"):
        found += [(shapely.LineString([(x + a, y + b) for a, b in line]).buffer(w, cap_style="flat", join_style="mitre"), k) for line, w, k in how["more"]]
    # All that hangs together with the light, and what comes close to that.
    took, rest = [], found
    reach = here.buffer(22.0)
    while True:
        new = [p for p in rest if p[0].distance(reach) < GAP]
        if not new:
            break
        took += new
        rest = [p for p in rest if not any(p is q for q in new)]
        reach = shapely.union_all([p[0] for p in took])
    if not took:
        return [], wide
    took += [p for p in rest if p[0].distance(reach) < how.get("side", SIDE) and p[0].length > 90.0]
    # (A very wide breakwater is no dry land.)
    reach = shapely.union_all([p[0] for p in took])
    wide = shapely.union_all([p for p in polygons(wide) if p.intersection(reach).area < .5 * p.area])
    # Concrete lies on rock.
    hard = shapely.union_all([g for g, k in took if k == "c"])
    soft = shapely.union_all([g for g, k in took if k == "r"]).difference(hard.buffer(-.3))
    wood = shapely.union_all([g for g, k in took if k == "w"])
    return [(p, "w") for p in polygons(wood)] + [(p, "c") for p in polygons(hard)] + [(p, "r") for p in polygons(soft)], wide


def tidy(p):
    p = shapely.Polygon(p.exterior).simplify(.25)
    return shapely.geometry.polygon.orient(p.buffer(0) if not p.is_valid else p)


def flat_on(got, light):
    """Is there pier all round the foot of the tower?"""
    return shapely.union_all([p for p, _ in got]).buffer(.5).contains(shapely.Point(light["at"]).buffer(light["tower"]["r"][0]))


def onto(got, light):
    """How far a light is from where it has room on its pier."""
    here, area = shapely.Point(light["at"]), shapely.union_all([p for p, _ in got])
    for r in (4.0, 3.2, 2.6, 2.1, 1.6, 1.2, .8):
        mid = area.buffer(-r)
        if not mid.is_empty and mid.distance(here) < 26.0:
            q = shapely.ops.nearest_points(mid, here)[0]
            return round(q.x - here.x, 1), round(q.y - here.y, 1), r
    return None


def placed(light, x0, x1, z0, z1):
    """A rectangle in a light's own space, on the map."""
    a = math.radians(light["face"])
    front, right = (math.sin(a), math.cos(a)), (-math.cos(a), math.sin(a))
    x, y = light["at"]
    return shapely.Polygon([(x + right[0] * u + front[0] * v, y + right[1] * u + front[1] * v) for u, v in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))])


def foot(light):
    b = light["base"]
    r, long = b["r"], b["r"] * b.get("long", 1.0)
    return placed(light, -r, r, -long, long) if b["n"] == 4 else shapely.Point(light["at"]).buffer(r * .96)


def body(light):
    if "house" in light:
        x0, x1, z0, z1 = light["house"]["box"]
        return placed(light, x0, x1, z0, z1)
    return shapely.Point(light["at"]).buffer(light["tower"]["r"][0])


def way(start, area, land):
    """From a light over its pier to dry land: a line, or None. Keeps to the middle."""
    s = 1.0
    x0, y0, x1, y1 = area.bounds
    x0, y0 = x0 - 3, y0 - 3
    w, h = int((x1 - x0) / s) + 6, int((y1 - y0) / s) + 6
    gx, gy = np.meshgrid(x0 + np.arange(w) * s, y0 + np.arange(h) * s)
    on = shapely.contains_xy(area, gx, gy)
    room = np.zeros(on.shape)
    room[on] = shapely.distance(shapely.points(gx[on], gy[on]), area.boundary)
    goal = shapely.contains_xy(land.buffer(-4.0), gx, gy) & on
    a = (int(round((start[1] - y0) / s)), int(round((start[0] - x0) / s)))
    best, came, todo = {a: 0.0}, {}, [(0.0, a)]
    end = None
    while todo:
        c, p = heapq.heappop(todo)
        if c > best[p]:
            continue
        if goal[p]:
            end = p
            break
        for dr in (-1, 0, 1):
            for dc in (-1, 0, 1):
                q = (p[0] + dr, p[1] + dc)
                if (dr or dc) and 0 <= q[0] < h and 0 <= q[1] < w and on[q]:
                    n = c + math.hypot(dr, dc) * (1.0 + 4.0 / (0.3 + room[q]) ** 2)
                    if n < best.get(q, 1e18):
                        best[q], came[q] = n, p
                        heapq.heappush(todo, (n, q))
    if end is None:
        return None
    line = [end]
    while line[-1] in came:
        line.append(came[line[-1]])
    if len(line) < 2:
        return shapely.LineString([start, start])
    return shapely.LineString([(x0 + c * s, y0 + r * s) for r, c in line[::-1]]).simplify(.8)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--packs", default=PACKS)
    ap.add_argument("--cache", type=Path, default=Path("/tmp/osm/piers"))
    ap.add_argument("--picture")
    a = ap.parse_args()
    land = Map(a.packs)
    lights = {l["n"]: l for l in json.loads((DATA / "lighthouses.json").read_text())}
    # (The downloads take longest: several at once.)
    with ThreadPoolExecutor(6) as ex:
        list(ex.map(lambda t: layer(t[1], reach_of(lights[t[0]]), a.cache), [(n, k) for n in PIERS for k in ("land", "water", "infrastructure")]))
    groups = []                               # [lights, pieces, dry land]
    for name, how in PIERS.items():
        got, dry = pieces(lights[name], how, a.cache)
        if not got:
            print("  NO PIER:", name)
            continue
        for g in groups:
            if any(p.distance(q) < 2.0 for p, _ in got for q, _ in g["p"]):
                g["n"].append(name)
                g["p"] += [(p, k) for p, k in got if not any(p.intersection(q).area > .5 * p.area for q, _ in g["p"])]
                g["dry"] = g["dry"].union(dry)
                break
        else:
            groups.append({"n": [name], "p": got, "dry": dry})
    out, ground, ways = [], {}, {}
    for g in groups:
        first = lights[g["n"][0]]
        water, deck = first["water"], PIERS[g["n"][0]]["h"]
        y = water + deck
        flats = [[*lights[n]["at"], lights[n]["base"]["r"] * max(1.0, lights[n]["base"].get("long", 1.0)) * (1.42 if lights[n]["base"]["n"] == 4 else 1.0) + 2.5] for n in g["n"]]
        whole = shapely.union_all([p for p, _ in g["p"]] + [foot(lights[n]) for n in g["n"]])
        ends = []
        for n in g["n"]:
            area = shapely.union_all([whole.buffer(1.5).buffer(-1.4), g["dry"].buffer(1.0).intersection(whole.buffer(16.0))])
            for m in g["n"]:
                if m != n:                   # past the other light
                    area = area.difference(body(lights[m]).buffer(.5))
            l = way(lights[n]["at"], area, g["dry"])
            gap = min(p.distance(shapely.Point(lights[n]["at"])) for p, _ in g["p"])
            print(f"{n:44s} {len(g['p'])} pieces {sum(p.area for p, _ in g['p']):7.0f} m2, {gap:3.0f} m from it, " + (f"{l.length:5.0f} m to the land" if l else "NOT JOINED TO THE LAND"))
            if gap > 0.0 or not flat_on(g["p"], lights[n]):
                print("      belongs", onto(g["p"], lights[n]), "from where it stands")
            if l:
                ways[n] = [round(v, 1) for c in l.coords for v in c]
                ends.append(shapely.Point(l.coords[-1]))
        for p, k in g["p"]:
            p = tidy(p)
            if k == "r":
                p = p.segmentize(5.0)
            row = {"k": k, "w": water, "y": round(y, 2), "o": [round(v, 1) for c in list(p.exterior.coords)[:-1] for v in c]}
            if k == "r":
                row["half"] = round(p.area / p.length, 1)
                # Where it goes on as something else it doesn't slope down to the water.
                other = shapely.union_all([q for q, _ in g["p"] if not q.intersection(p).area > .5 * p.area] + [shapely.Point(f[0], f[1]).buffer(f[2] - 1.0) for f in flats])
                c = list(p.exterior.coords)
                row["in"] = [q for q in range(len(c) - 1) if shapely.Point((c[q][0] + c[q + 1][0]) / 2, (c[q][1] + c[q + 1][1]) / 2).distance(other) < .8]
                row["flat"] = [[round(v, 1) for v in f] for f in flats if p.distance(shapely.Point(f[0], f[1])) < f[2]]
            out.append(row)
        # The ground: no hump of it through the pier, and level with it where one walks on.
        near = whole.buffer(CELL * 1.45)
        spots = shapely.union_all([e.buffer(26.0) for e in ends]) if ends else shapely.Point()
        x0, y0, x1, y1 = near.union(spots).bounds if ends else near.bounds
        for r in range(math.floor(y0 / CELL), math.ceil(y1 / CELL) + 1):
            for c in range(math.floor(x0 / CELL), math.ceil(x1 / CELL) + 1):
                px, py = c * CELL, r * CELL
                pt = shapely.Point(px, py)
                was = land.height(min(px, math.floor(px / 1000) * 1000 + 999.9), py)
                if was is None:
                    continue
                h = was
                far = pt.distance(whole)
                d = min((e.distance(pt) for e in ends), default=99.0)
                if d < 12.0 and (was > water + .1 or max(map(len, [ways.get(n, []) for n in g["n"]])) > 4):
                    h = y - .06
                elif g["dry"].contains(pt) and was > water + .1:
                    if far < 20.0 and h > y - .15:
                        t = min(1.0, max(0.0, (far - 8.0) / 12.0))
                        h = (y - .15) + (h - y + .15) * t * t * (3 - 2 * t)
                    if d < 26.0:
                        t = min(1.0, max(0.0, (d - 11.0) / 15.0))
                        h = (y - .06) + (h - y + .06) * t * t * (3 - 2 * t)
                elif far < CELL * 1.45:
                    h = min(h, water - 1.4)
                if abs(h - was) > .02:
                    for i in {math.floor(px / 1000), math.ceil(px / 1000) - 1}:
                        for j in {math.floor(py / 1000), math.ceil(py / 1000) - 1}:
                            ground.setdefault(f"{i}_{j}", {})[c - i * 128, (j + 1) * 128 - r] = round(h, 2)
    text = {"piers": out, "ways": ways, "ground": {k: [v for (c, r), h in e.items() for v in (c, r, h)] for k, e in sorted(ground.items())}}
    (DATA / "piers.json").write_text("{" + ",\n".join(json.dumps(k) + ":" + json.dumps(v, separators=(",", ":")) for k, v in text.items()) + "}\n")
    print(len(out), "pieces,", (DATA / "piers.json").stat().st_size // 1024, "KB")
    if a.picture:
        from PIL import Image, ImageDraw
        cols, size = 6, 420
        im = Image.new("RGB", (cols * size, -(-len(groups) // cols) * size), "#7fb3cc")
        for q, g in enumerate(groups):
            d = ImageDraw.Draw(tile := Image.new("RGB", (size - 4, size - 4), "#a9cfe0"))
            b = shapely.union_all([p for p, _ in g["p"]]).bounds
            k = (size - 40) / max(b[2] - b[0], b[3] - b[1], 80)
            at = lambda c: ((c[0] - (b[0] + b[2]) / 2) * k + size / 2, size / 2 - (c[1] - (b[1] + b[3]) / 2) * k)
            for p in polygons(g["dry"]):
                d.polygon([at(c) for c in p.exterior.coords], fill="#d8cc9c")
            for p, m in g["p"]:
                d.polygon([at(c) for c in p.exterior.coords], fill="#777" if m == "r" else "#fff", outline="#333")
            for n in g["n"]:
                if n in ways:
                    d.line([at(c) for c in zip(ways[n][::2], ways[n][1::2])], fill="#d00", width=2)
                u, v = at(lights[n]["at"])
                d.ellipse([u - 4, v - 4, u + 4, v + 4], fill="#00f")
            d.text((5, 5), g["n"][0], fill="#000")
            im.paste(tile, (q % cols * size, q // cols * size))
        im.save(a.picture)


if __name__ == "__main__":
    main()
