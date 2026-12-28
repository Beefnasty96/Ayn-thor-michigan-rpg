"""Which airports there are in Michigan, and what of them is on the map: runways, taxiways, aprons, gates.

    python tools/airport_list.py --cache cache          (prints them)

From Overture Maps' "infrastructure" (OpenStreetMap), with the names of the FAA's list of landing places (the package
`airportsdata`, MIT). Everything that lies within a few hundred meters of a runway belongs to its airport. An airport:

{"code": FAA identifier or "", "name", "city", "kind", "xy", "runways": [Runway], "taxi": [...], "aprons": [...], "gates": [...],
 "pads": [...], "ground": the airport's own outline or None, "all": everything that is paved or mown}

Kinds: c airlines fly there, g paved, for small planes, s a strip of grass (or a short paved one) that belongs to somebody,
w water: a seaplane base, h only a place for helicopters."""
from __future__ import annotations

import argparse
import math
import re
from collections import Counter
from pathlib import Path

import numpy as np
import shapely

import hotel_list as hl
import mcfatface as mf
import sources
from build_tiles import TO_LL, TO_M

AIRLINES = {"DTW", "GRR", "FNT", "LAN", "AZO", "MBS", "TVC", "PLN", "APN", "CIU", "ESC", "IMT", "IWD", "SAW", "CMX", "MKG", "MBL"}
WANTED = ("airstrip", "airport", "airport_gate", "apron", "helipad", "heliport", "international_airport", "military_airport", "municipal_airport", "private_airport", "regional_airport", "runway",
          "seaplane_airport", "stopway", "taxilane", "taxiway")
AREAS = {"airport", "international_airport", "military_airport", "municipal_airport", "private_airport", "regional_airport", "seaplane_airport", "heliport"}
GRASS = re.compile(r"grass|turf|ground|dirt|earth|sand|unpaved|gravel|compacted", re.I)
# Flights are few and the map says little: what is known of their runways. (code, a number of it) -> width in meters
WIDTH = {("OSC", ""): 61.0, ("MTC", ""): 45.7, ("IWD", ""): 45.7, ("CMX", "14"): 45.7, ("CMX", "07"): 30.5, ("PTK", "09R"): 45.7, ("AZO", "09"): 18.3, ("BEH", "10"): 30.5, ("JXN", "07"): 30.5, ("JXN", "14"): 22.9,
         ("CVX", "09"): 22.9, ("SAW", "1"): 45.7}
REF = {("OSC", ""): "06/24", ("MTC", ""): "01/19", ("IWD", ""): "09/27", ("DET", ""): "15/33"}
VARIATION = 7.0                # degrees that a compass is off to the west


def features(cache: Path):
    """Everything of aviation inside the state: [{"id", "g", "c", "n", "tags", "surface"}]"""
    table = mf.cached(cache, "aviation", lambda: _read(), "airports")
    inside = shapely.prepared.prep(hl.boundary(cache).buffer(300))
    out = []
    for r, g in zip(table.to_pylist(), shapely.from_wkb(table["geometry"].to_numpy(zero_copy_only=False))):
        g = shapely.transform(g, TO_M.transform, interleaved=False)
        if inside.intersects(g):
            tags = dict(r["source_tags"] or {})
            out.append({"id": r["id"], "g": g, "c": r["class"], "n": ((r["names"] or {}).get("primary") or "").strip(), "tags": tags, "surface": (r["surface"] or tags.get("surface") or "").lower()})
    return out


def _read():
    import pyarrow as pa
    import pyarrow.compute as pc
    import pyarrow.dataset as ds
    d = ds.dataset(f"overturemaps-us-west-2/release/{sources.OVERTURE_RELEASE}/theme=base/type=infrastructure/", filesystem=sources._s3(), format="parquet")
    f = (pc.field("bbox", "xmin") < -82.3) & (pc.field("bbox", "xmax") > -90.5) & (pc.field("bbox", "ymin") < 48.3) & (pc.field("bbox", "ymax") > 41.68) & pc.field("class").isin(WANTED)
    return pa.Table.from_batches(list(d.to_batches(columns=["id", "geometry", "names", "class", "surface", "source_tags"], filter=f)))


# ------------------------------------------------------------------ runways

class Runway:
    """a, b: its ends in meters; numbers for a plane that comes in over a, and over b; width; surf "asphalt", "concrete" or "grass"."""

    def __init__(self, a, b, ref, width, surf, closed):
        self.a, self.b, self.ref, self.width, self.surf, self.closed = np.array(a, float), np.array(b, float), ref, width, surf, closed
        self.shift = [0.0, 0.0]                 # displaced thresholds, meters from a and b
        self.stops = [0.0, 0.0]                 # paved ground beyond the ends

    @property
    def length(self):
        return float(np.hypot(*(self.b - self.a)))

    @property
    def e(self):
        return (self.b - self.a) / self.length

    @property
    def heading(self):
        """Compass degrees from a to b."""
        d = self.e
        return math.degrees(math.atan2(d[0], d[1])) % 360

    def numbers(self):
        """What is painted at a and at b."""
        names = [s.strip().upper() for s in re.split(r"[/\-]", self.ref)] if self.ref else []
        names = [n for n in names if re.fullmatch(r"\d{1,2}[LRC]?", n)]
        own = round(((self.heading + VARIATION) % 360) / 10) or 36
        if len(names) == 2:
            off = lambda n: abs((int(re.match(r"\d+", n)[0]) - own + 18) % 36 - 18)  # noqa: E731
            if min(off(names[0]), off(names[1])) <= 3:
                a, b = names if off(names[0]) <= off(names[1]) else names[::-1]
                return [n.lstrip("0") for n in (a, b)]
        return [str(own), str((own + 17) % 36 + 1)]

    def box(self, wide=0.0, long=0.0):
        n = np.array([-self.e[1], self.e[0]]) * (self.width / 2 + wide)
        a, b = self.a - self.e * long, self.b + self.e * long
        return shapely.Polygon([a + n, b + n, b - n, a - n])


def guess_width(length, grass, tags):
    if grass:
        return 30.0 if length > 500 else 22.0
    return 45.7 if length > 1900 else 30.5 if length > 1450 else 22.9 if length > 900 else 18.3


def runways(rows):
    """The runways of one airport. Some are on the map in pieces."""
    pieces = []
    for r in rows:
        if r["c"] not in ("runway", "airstrip") or r["g"].is_empty:
            continue
        g, tags = r["g"], r["tags"]
        if g.geom_type == "Polygon":
            q = np.array(g.minimum_rotated_rectangle.exterior.coords)
            s = [np.hypot(*(q[k + 1] - q[k])) for k in range(2)]
            k = int(s[1] > s[0])
            a, b = (q[k] + q[k + 3 if k == 0 else 0]) / 2, (q[k + 1] + q[k + 2]) / 2
            wide = min(s)
        else:
            if g.geom_type != "LineString":
                continue
            p = np.array(g.coords)
            a, b, wide = p[0], p[-1], None
        if np.hypot(*(b - a)) < 6:
            continue
        try:
            wide = float(re.match(r"[\d.]+", tags.get("width", ""))[0])
            wide = wide * 0.3048 if "ft" in tags["width"] or "'" in tags["width"] or wide > 75 else wide
        except TypeError:
            pass
        closed = any(tags.get(k) == "yes" for k in ("abandoned", "disused")) or tags.get("ref") == "X" or "closed" in (tags.get("note", "") + tags.get("description", "") + r["n"]).lower()
        pieces.append({"a": np.array(a), "b": np.array(b), "ref": tags.get("ref", ""), "w": wide, "s": r["surface"], "closed": closed, "shift": tags.get("runway") == "displaced_threshold"})
    out = []
    left = sorted(pieces, key=lambda p: -np.hypot(*(p["b"] - p["a"])))
    while left:
        group = [left.pop(0)]
        a, b = group[0]["a"], group[0]["b"]
        e = (b - a) / np.hypot(*(b - a))
        n = np.array([-e[1], e[0]])
        lo, hi = 0.0, float((b - a) @ e)
        more = True
        while more:
            more = False
            for p in list(left):
                t = sorted(((p["a"] - a) @ e, (p["b"] - a) @ e))
                side = max(abs((p["a"] - a) @ n), abs((p["b"] - a) @ n))
                if side < 12 and t[0] < hi + 90 and t[1] > lo - 90 and (not p["closed"] or group[0]["closed"]):
                    group.append(p)
                    left = [q for q in left if q is not p]
                    lo, hi, more = min(lo, t[0]), max(hi, t[1]), True
        refs = Counter(p["ref"] for p in group if p["ref"])
        surf = Counter(p["s"] for p in group if p["s"])
        s = surf.most_common(1)[0][0] if surf else ""
        length = hi - lo
        ref = refs.most_common(1)[0][0] if refs else ""
        grass = bool(GRASS.search(s)) or (not s and length < 1100 and not re.search(r"\d", ref))
        width = next((p["w"] for p in group if p["w"]), None)
        r = Runway(a + e * lo, a + e * hi, ref, width, "grass" if grass else "concrete" if "concrete" in s else "asphalt", group[0]["closed"])
        r.width = float(np.clip(width or guess_width(length, grass, None), 6.0 if grass else 9.0, 95.0))
        r.known = bool(width)
        for p in group:
            if p["shift"]:
                t = sorted(((p["a"] - r.a) @ e, (p["b"] - r.a) @ e))
                if t[0] < 25:
                    r.shift[0] = max(r.shift[0], float(t[1]))
                elif t[1] > r.length - 25:
                    r.shift[1] = max(r.shift[1], float(r.length - t[0]))
        if r.length > 120:
            out.append(r)
    # The same one twice?
    keep = []
    for r in out:
        if not any(r.box().intersection(q.box()).area > 0.6 * r.box().area for q in keep):
            keep.append(r)
    for r in keep:
        for s in rows:
            if s["c"] == "stopway" and s["g"].geom_type == "LineString":
                p = np.array(s["g"].coords)
                if max(abs((q - r.a) @ np.array([-r.e[1], r.e[0]])) for q in p) < 12:
                    t = [float((q - r.a) @ r.e) for q in p]
                    if abs(max(t)) < 40:
                        r.stops[0] = -min(t)
                    elif abs(min(t) - r.length) < 40:
                        r.stops[1] = max(t) - r.length
    return keep


# ------------------------------------------------------------------ airports

def faa():
    import airportsdata
    out = []
    for code, v in airportsdata.load("LID").items():
        if v["country"] == "US" and v["subd"] == "Michigan":
            out.append({"code": code, "name": v["name"].strip(), "city": v["city"].strip(), "xy": np.array(TO_M.transform(v["lon"], v["lat"]))})
    return out


def airports(cache: Path):
    rows = features(cache)
    solid = [r for r in rows if r["c"] in ("runway", "airstrip", "taxiway", "taxilane", "apron", "stopway", "airport_gate")]
    shapes = [r["g"].buffer(140 if r["c"] in ("runway", "airstrip") else 60) for r in solid]
    parts = list(shapely.get_parts(shapely.union_all(shapes)))
    tree = shapely.STRtree(parts)
    of = [set() for _ in parts]
    for q, r in enumerate(rows):
        for k in tree.query(r["g"], "intersects"):
            of[k].add(q)
    listed = faa()
    spots = shapely.points(np.array([f["xy"] for f in listed]))
    a, k = tree.query(spots, "dwithin", 900)
    near = {}
    for q, p in zip(a, k):
        d = parts[p].distance(spots[q])
        if d < near.get(q, (1e9, 0))[0]:
            near[q] = (d, p)
    called = {}
    for q, (d, p) in near.items():
        called.setdefault(p, []).append((d, -len(listed[q]["name"]), q))
    out = []
    for k, part in enumerate(parts):
        mine = [rows[q] for q in sorted(of[k])]
        ways = runways(mine)
        if not ways:
            continue
        grounds = [r for r in mine if r["c"] in AREAS and r["g"].geom_type in ("Polygon", "MultiPolygon")]
        named = [r for r in mine if r["c"] in AREAS and r["n"]]
        f = listed[min(called[k])[2]] if k in called else None
        name = f["name"] if f else named[0]["n"] if named else ""
        code = f["code"] if f else next((r["tags"][t] for r in named for t in ("faa", "iata") if r["tags"].get(t)), "")
        paved = max((r.length for r in ways if r.surf != "grass"), default=0.0)
        kind = "c" if code in AIRLINES else "g" if paved > 650 else "s"
        for r in ways:
            first = r.ref.split("/")[0].split("-")[0]
            r.ref = r.ref or REF.get((code, ""), "") if r is ways[0] else r.ref
            if not r.known:
                r.width = WIDTH.get((code, first), r.width)
        mid = max(ways, key=lambda r: (r.surf != "grass", r.length)).box().centroid
        out.append({"code": code, "name": name, "city": f["city"] if f else "", "kind": kind, "xy": np.array(mid.coords[0]), "runways": ways, "rows": mine, "part": part,
                    "taxi": [r for r in mine if r["c"] in ("taxiway", "taxilane") and r["g"].geom_type == "LineString"], "aprons": [r for r in mine if r["c"] == "apron" and r["g"].geom_type in ("Polygon", "MultiPolygon")],
                    "gates": [r for r in mine if r["c"] == "airport_gate"], "ground": shapely.union_all([r["g"].buffer(0) for r in grounds]) if grounds else None})
    have = {a["code"] for a in out}
    lost = [f for q, f in enumerate(listed) if f["code"] not in have and (q not in near)]
    pads = [r for r in rows if r["c"] == "helipad"]
    return out, lost, pads


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", type=Path, required=True)
    found, lost, pads = airports(ap.parse_args().cache)
    for a in sorted(found, key=lambda a: ("cgs".index(a["kind"]), a["name"])):
        print(a["kind"], a["code"].ljust(5), a["name"][:44].ljust(45), "; ".join(f'{"/".join(r.numbers())} {r.length:.0f}x{r.width:.0f} {r.surf}{" closed" if r.closed else ""}{" shift %.0f %.0f" % tuple(r.shift) if any(r.shift) else ""}{" stop %.0f %.0f" % tuple(r.stops) if any(r.stops) else ""}' for r in a["runways"]))
    print(Counter(a["kind"] for a in found), len(lost), "listed without a runway on the map:", ", ".join(f["code"] + " " + f["name"] for f in lost), len(pads), "helipads")
