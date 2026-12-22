#!/usr/bin/env python3
"""Build Michigan as downloadable 32 x 32 km map packs.

    python3 -I tools/build_region.py plan  --out plan.json
    python3 -I tools/build_region.py build --plan plan.json --regions 23,6 16,14 --out packs/
    python3 -I tools/build_region.py index --plan plan.json --meta packs/ --out packs/index.json
    python3 -I tools/build_region.py batches --plan plan.json --n 20   (CI matrix)

`plan` takes Michigan's boundary (Overture Maps divisions, which includes the state's
Great Lakes waters) and lists every 1 km tile within 1.5 km of it, grouped into regions
of 32 x 32 tiles: region (ri, rj) holds tiles i in [ri*32, ri*32+31], j likewise.

`build` writes packs/r{ri}_{rj}.zip containing
    region.json            {"region": [ri, rj], "tiles": [[i, j], ...], "water": [[i, j], ...],
                            "water_level": meters}
    tiles/{i}_{j}.bin|json same format as tools/build_tiles.py
Tiles that are only open water are not stored; the game draws them as water at
`water_level`.
"""
from __future__ import annotations

import argparse
import io
import json
import os
import sys
import time
import zipfile
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import shapely
from shapely.geometry import box

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_tiles as bt  # noqa: E402
import sources  # noqa: E402

REGION = 32
FORMAT = 2  # 2: bridges split out, with decks, railings, piers and landmark towers


def michigan_boundary():
    """Michigan as one polygon in EPSG:3078 (includes its Great Lakes waters)."""
    dset = ds.dataset(f"{sources.OVERTURE_BUCKET}/release/{sources.OVERTURE_RELEASE}/theme=divisions/"
                      "type=division_area/", filesystem=sources._s3(), format="parquet")
    f = (pc.field("region") == "US-MI") & (pc.field("subtype") == "region")
    tb = dset.to_table(filter=f, columns=["geometry"])
    geoms = [bt.to_meters(g) for g in shapely.from_wkb(tb.column("geometry").to_pylist())]
    return shapely.unary_union(geoms)


def cmd_plan(args):
    mi = michigan_boundary()
    area = mi.buffer(1500).simplify(50)
    shapely.prepare(area)
    x0, y0, x1, y1 = [int(v // 1000) for v in area.bounds]
    regions = {}
    for i in range(x0, x1 + 1):
        if not area.intersects(box(i * 1000, y0 * 1000, (i + 1) * 1000, (y1 + 1) * 1000)):
            continue
        for j in range(y0, y1 + 1):
            if area.intersects(box(i * 1000, j * 1000, (i + 1) * 1000, (j + 1) * 1000)):
                regions.setdefault(f"{i // REGION},{j // REGION}", []).append([i, j])
    plan = {"region_size": REGION, "regions": regions,
            "tile_count": sum(len(v) for v in regions.values())}
    Path(args.out).write_text(json.dumps(plan))
    print(f"{len(regions)} regions, {plan['tile_count']} tiles -> {args.out}")


def build_one(plan, key, out_dir: Path, cache: Path):
    t0 = time.time()
    log = lambda m: print(f"[{key} {time.time() - t0:6.1f}s] {m}", flush=True)  # noqa: E731
    ri, rj = map(int, key.split(","))
    keep = {tuple(t) for t in plan["regions"][key]}
    i0, j0 = min(i for i, _ in keep), min(j for _, j in keep)
    i1, j1 = max(i for i, _ in keep), max(j for _, j in keep)
    reg = bt.Region(i0, j0, i1, j1)
    res = bt.build_area(reg, cache, log, keep=keep)
    out_dir.mkdir(parents=True, exist_ok=True)
    tmp = out_dir / f"r{ri}_{rj}.zip.part"
    with zipfile.ZipFile(tmp, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        written, water, total = bt.write_tiles(reg, res, lambda name, data: z.writestr("tiles/" + name, data),
                                              outside_water=True)
        meta = {"format": FORMAT, "region": [ri, rj], "tiles": sorted(map(list, written)),
                "water": sorted(map(list, water)), "water_level": bt.water_level_of(res),
                "geo": bt.geo_info(reg),
                "sources": bt.SOURCES}
        z.writestr("region.json", json.dumps(meta, separators=(",", ":")))
    final = out_dir / f"r{ri}_{rj}.zip"
    os.replace(tmp, final)
    # Small summary next to the pack so the index can be made without the packs.
    (out_dir / f"r{ri}_{rj}.meta.json").write_text(json.dumps(
        {"r": [ri, rj], "file": final.name, "bytes": final.stat().st_size,
         "tiles": len(written), "water_tiles": len(water), "water_level": meta["water_level"],
         "geo": meta["geo"]}))
    log(f"pack {final.name}: {len(written)} tiles, {len(water)} open water, "
        f"{total / 1e6:.0f} MB raw -> {final.stat().st_size / 1e6:.1f} MB")
    # Drop this region's Overture cache to keep disk use flat on long runs.
    for f in cache.glob("*_" + sources.OVERTURE_RELEASE + "_*.parquet"):
        f.unlink(missing_ok=True)


def cmd_build(args):
    plan = json.loads(Path(args.plan).read_text())
    keys = args.regions or sorted(plan["regions"])
    for key in keys:
        if (Path(args.out) / f"r{key.replace(',', '_')}.zip").exists() and not args.force:
            print(f"skip {key} (exists)")
            continue
        build_one(plan, key, Path(args.out), Path(args.cache))


def cmd_index(args):
    """Merge pack summaries (*.meta.json, or the packs themselves) into index.json.
    --base is a previous index.json whose entries are kept unless a newer summary exists."""
    plan = json.loads(Path(args.plan).read_text())
    by_r = {}
    if args.base and Path(args.base).exists():
        for p in json.loads(Path(args.base).read_text()).get("packs", []):
            by_r[tuple(p["r"])] = p
    for d in args.meta:
        for f in sorted(Path(d).rglob("*.meta.json")):
            p = json.loads(f.read_text())
            by_r[tuple(p["r"])] = p
        for f in sorted(Path(d).rglob("r*_*.zip")):
            with zipfile.ZipFile(f) as z:
                meta = json.loads(z.read("region.json"))
            ri, rj = meta["region"]
            by_r[(ri, rj)] = {"r": [ri, rj], "file": f.name, "bytes": f.stat().st_size,
                              "tiles": len(meta["tiles"]), "water_tiles": len(meta["water"]),
                              "water_level": meta["water_level"], "geo": meta.get("geo")}
    keys = {tuple(map(int, k.split(","))) for k in plan["regions"]}
    packs = [by_r[k] for k in sorted(by_r) if k in keys]
    idx = {"format": FORMAT, "region_size": REGION, "tile_size": bt.TILE, "grid": bt.N,
           "crs": bt.CRS, "overture_release": sources.OVERTURE_RELEASE, "sources": bt.SOURCES,
           "packs": packs, "total_bytes": sum(p["bytes"] for p in packs),
           "regions_planned": len(keys)}
    Path(args.out).write_text(json.dumps(idx, separators=(",", ":")))
    missing = sorted(keys - set(by_r))
    print(f"index: {len(packs)}/{len(keys)} packs, {idx['total_bytes'] / 1e9:.2f} GB -> {args.out}")
    if missing:
        print(f"missing {len(missing)}:", " ".join(f"{a},{b}" for a, b in missing[:20]), "..." if len(missing) > 20 else "")


def cmd_batches(args):
    """Split the plan into N batches of similar work for a CI matrix (prints JSON)."""
    plan = json.loads(Path(args.plan).read_text())
    skip = set(args.skip or [])
    keys = [k for k in plan["regions"] if (not args.regions or k in args.regions) and k not in skip]
    keys.sort(key=lambda k: -len(plan["regions"][k]))
    n = max(1, min(args.n, len(keys)))
    batches, load = [[] for _ in range(n)], [0] * n
    for k in keys:  # greedy: biggest regions first onto the lightest batch
        b = load.index(min(load))
        batches[b].append(k)
        load[b] += len(plan["regions"][k])
    print(json.dumps({"batch": [" ".join(b) for b in batches if b]}))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("plan")
    p.add_argument("--out", required=True)
    b = sub.add_parser("build")
    b.add_argument("--plan", required=True)
    b.add_argument("--regions", nargs="*", help="keys like 23,6 (default: all)")
    b.add_argument("--out", required=True)
    b.add_argument("--cache", default=str(Path.home() / "mm-cache"))
    b.add_argument("--force", action="store_true")
    x = sub.add_parser("index")
    x.add_argument("--plan", required=True)
    x.add_argument("--meta", nargs="+", required=True, help="dirs with *.meta.json and/or packs")
    x.add_argument("--base", help="previous index.json to merge into")
    x.add_argument("--out", required=True)
    m = sub.add_parser("batches")
    m.add_argument("--plan", required=True)
    m.add_argument("--n", type=int, default=20)
    m.add_argument("--regions", nargs="*", help="only these keys")
    m.add_argument("--skip", nargs="*", help="leave these keys out (already built)")
    args = ap.parse_args()
    {"plan": cmd_plan, "build": cmd_build, "index": cmd_index, "batches": cmd_batches}[args.cmd](args)


if __name__ == "__main__":
    main()
