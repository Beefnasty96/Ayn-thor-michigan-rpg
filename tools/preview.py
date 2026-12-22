#!/usr/bin/env python3
"""Render a top-down preview PNG from built tiles (reads the same files the game does).

    python3 -I tools/preview.py game/data/tiles preview.png [--px-per-tile 512]
"""
import argparse
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

# One colour per class of tools/ground.py.
LC_COLORS = [
    (120, 120, 120), (46, 92, 42), (110, 120, 60), (150, 170, 90), (196, 186, 120), (150, 140, 130), (225, 205, 150),
    (240, 240, 245), (110, 95, 70), (90, 130, 110), (40, 90, 60), (150, 160, 120), (85, 85, 90), (110, 175, 80),
    (70, 170, 80), (90, 200, 90), (240, 220, 160), (165, 150, 130), (130, 150, 60), (130, 130, 125), (175, 170, 165),
    (120, 95, 60), (130, 130, 80), (150, 110, 70), (70, 120, 55)]
ROAD_COLORS = {"motorway": (230, 140, 60), "trunk": (240, 170, 80), "primary": (250, 210, 110),
               "secondary": (250, 230, 140), "rail": (60, 60, 60)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tiles", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--px-per-tile", type=int, default=512)
    ap.add_argument("--flow", action="store_true", help="show the current of the rivers")
    a = ap.parse_args()
    ids = sorted({tuple(map(int, p.stem.split("_"))) for p in a.tiles.glob("*.bin")})
    i0, i1 = min(i for i, _ in ids), max(i for i, _ in ids)
    j0, j1 = min(j for _, j in ids), max(j for _, j in ids)
    P = a.px_per_tile
    img = Image.new("RGB", ((i1 - i0 + 1) * P, (j1 - j0 + 1) * P), (0, 0, 0))
    hmin, hmax = 1e9, -1e9
    for (i, j) in ids:
        raw = (a.tiles / f"{i}_{j}.bin").read_bytes()
        assert raw[:4] == b"MIT1"
        n, m, ti, tj = struct.unpack_from("<HHii", raw, 4)
        assert (ti, tj) == (i, j)
        m = m or n
        off = 16
        h = np.frombuffer(raw, "<u2", (n + 1) ** 2, off).reshape(n + 1, n + 1) / 100.0
        off += (n + 1) ** 2 * 2
        lc = np.frombuffer(raw, np.uint8, m * m, off).reshape(m, m)
        hmin, hmax = min(hmin, h.min()), max(hmax, h.max())
        # Hillshade, and the ground's height at every pixel.
        dzdx = (h[:-1, 1:] - h[:-1, :-1] + h[1:, 1:] - h[1:, :-1]) / (2 * 1000 / n)
        dzdy = (h[1:, :-1] - h[:-1, :-1] + h[1:, 1:] - h[:-1, 1:]) / (2 * 1000 / n)
        shade = np.clip(0.75 + (-dzdx * 0.7 + dzdy * 0.7) * 1.5, 0.35, 1.3)
        big = lambda a, how: np.asarray(Image.fromarray(a).resize((P, P), how))  # noqa: E731
        q = (np.arange(P) + 0.5) / P * n
        k = q.astype(int)
        f = q - k
        fr, fc = f[:, None], f[None, :]
        z = ((h[np.ix_(k, k)] * (1 - fc) + h[np.ix_(k, k + 1)] * fc) * (1 - fr)
             + (h[np.ix_(k + 1, k)] * (1 - fc) + h[np.ix_(k + 1, k + 1)] * fc) * fr)
        col = np.array(LC_COLORS, np.float32)[np.minimum(big(lc & 0x7F, Image.NEAREST), len(LC_COLORS) - 1)]
        col = np.clip(col * big(shade.astype(np.float32), Image.BILINEAR)[..., None], 0, 255)
        js = json.loads((a.tiles / f"{i}_{j}.json").read_text())
        sc = P / 1000.0
        # Water shows only where it is higher than the ground, as in the game.
        level = Image.new("F", (P, P), -1e3)
        d = ImageDraw.Draw(level)
        arrows = []
        for w in js["water"]:
            if "v" in w:
                v = np.array(w["v"]).reshape(-1, 5)
                for t in np.array(w["i"]).reshape(-1, 3):
                    d.polygon([tuple(p) for p in (v[t, :2] * sc).tolist()], fill=float(v[t, 2].mean()))
                arrows += v[:: max(1, len(v) // 40)].tolist()
            else:
                t = np.array(w["t"]).reshape(-1, 3, 2) * sc
                for p in t.tolist():
                    d.polygon([tuple(q) for q in p], fill=float(w["z"]))
        col[np.asarray(level) > z] = (60, 110, 170)
        tile_img = Image.fromarray(col.astype(np.uint8))
        d = ImageDraw.Draw(tile_img)
        for b in js["buildings"]:
            o = b["o"]
            d.polygon([(o[k] * sc, o[k + 1] * sc) for k in range(0, len(o), 2)],
                      fill=(200, 120, 100), outline=(90, 50, 40))
        for r in js["roads"]:
            p = r["p"]
            pts = [(p[k] * sc, p[k + 1] * sc) for k in range(0, len(p), 3)]
            if r["c"].startswith("water_"):
                color = (70, 120, 190)
            else:
                color = ROAD_COLORS.get(r["c"], (245, 245, 245))
            d.line(pts, fill=color, width=max(1, int(r["w"] * sc)))
        if a.flow:
            for u, v, _, fu, fv in arrows:
                d.line([(u * sc, v * sc), ((u + fu * 15) * sc, (v + fv * 15) * sc)], fill=(255, 255, 0), width=2)
                d.ellipse([u * sc - 2, v * sc - 2, u * sc + 2, v * sc + 2], fill=(255, 60, 0))
        img.paste(tile_img, ((i - i0) * P, (j1 - j) * P))
    img.save(a.out)
    print(f"{len(ids)} tiles, height {hmin:.1f}..{hmax:.1f} m -> {a.out}")


if __name__ == "__main__":
    main()
