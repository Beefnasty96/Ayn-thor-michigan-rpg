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

LC_COLORS = {
    0: (120, 120, 120), 1: (46, 92, 42), 2: (110, 120, 60), 3: (140, 170, 90), 4: (196, 186, 120),
    5: (150, 140, 130), 6: (170, 160, 140), 7: (240, 240, 245), 8: (60, 100, 150), 9: (90, 130, 110),
    10: (40, 90, 60), 11: (150, 160, 120),
}
ROAD_COLORS = {"motorway": (230, 140, 60), "trunk": (240, 170, 80), "primary": (250, 210, 110),
               "secondary": (250, 230, 140), "rail": (60, 60, 60)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tiles", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--px-per-tile", type=int, default=512)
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
        n, _, ti, tj = struct.unpack_from("<HHii", raw, 4)
        assert (ti, tj) == (i, j)
        off = 16
        h = np.frombuffer(raw, "<u2", (n + 1) ** 2, off).reshape(n + 1, n + 1) / 100.0
        off += (n + 1) ** 2 * 2
        lc = np.frombuffer(raw, np.uint8, n * n, off).reshape(n, n)
        hmin, hmax = min(hmin, h.min()), max(hmax, h.max())
        # Hillshade on cells.
        dzdx = (h[:-1, 1:] - h[:-1, :-1] + h[1:, 1:] - h[1:, :-1]) / (2 * 1000 / n)
        dzdy = (h[1:, :-1] - h[:-1, :-1] + h[1:, 1:] - h[:-1, 1:]) / (2 * 1000 / n)
        shade = np.clip(0.75 + (-dzdx * 0.7 + dzdy * 0.7) * 1.5, 0.35, 1.3)
        col = np.zeros((n, n, 3), np.float32)
        for k, c in LC_COLORS.items():
            col[(lc & 0x7F) == k] = c
        col = np.clip(col * shade[..., None], 0, 255).astype(np.uint8)
        tile_img = Image.fromarray(col).resize((P, P), Image.NEAREST)
        d = ImageDraw.Draw(tile_img)
        js = json.loads((a.tiles / f"{i}_{j}.json").read_text())
        sc = P / 1000.0
        for w in js["water"]:
            # Flat lakes store [u,v]*3 per triangle; draped rivers store [u,v,z]*3.
            t, stride = (w["t"], 2) if "t" in w else (w["t3"], 3)
            for k in range(0, len(t), stride * 3):
                d.polygon([(t[k + m * stride] * sc, t[k + m * stride + 1] * sc) for m in range(3)],
                          fill=(60, 110, 170))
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
        img.paste(tile_img, ((i - i0) * P, (j1 - j) * P))
    img.save(a.out)
    print(f"{len(ids)} tiles, height {hmin:.1f}..{hmax:.1f} m -> {a.out}")


if __name__ == "__main__":
    main()
