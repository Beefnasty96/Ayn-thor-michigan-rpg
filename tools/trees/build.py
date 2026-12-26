"""Makes all trees of the game: python tools/trees/build.py [--only=leaves|bark|models]

game/textures/tree_leaves.webp  two branch tips per species, 256 x 256 each (leaves.py)
game/textures/tree_bark.jpg     the kinds of bark (bark.py)
game/textures/tree_far.webp     a picture of every model, for trees farther away than some 50 m
game/data/trees.bin             the models (grow.py) as trunks, limbs and branch tips; the game makes the triangles (tree_models.gd)
game/data/trees.json            the species: names, where they grow, which models are theirs
"""
import json
import os
import struct
import sys
import time
import zlib
from multiprocessing import Pool

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bark
import grow
import leaves
import solid
from species import COMMUNITIES, REGIONS, SPECIES

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game")
SNAGS = 12
LEAF_COLUMNS = 20
FAR_W, FAR_H, FAR_COLUMNS, FAR_ROWS = 128, 192, 16, 10         # cells of a layer of 2048 x 1920
FINE = 4
BARKS = sorted({s["bark"][0] for s in SPECIES}) + ["dead"]


def seed(key, k):
    return zlib.crc32(f"{key}{k}".encode())


def leaf_pictures(n):
    s = SPECIES[n]
    span = grow.tip_size(s)
    return np.stack([leaves.draw(s["leaves"], span, seed(s["key"], 100 + q)) for q in range(leaves.PER_SPECIES)])


def pack(tree, species, stand, box, widths):
    out = [struct.pack("<BBHH", species, stand, len(tree.tubes), len(tree.cards)),
           struct.pack("<5f", tree.height, tree.radius, tree.middle, tree.round, tree.up),
           struct.pack("<3f4B", *box, *[min(255, round(w * 255)) for w in widths])]
    place = lambda p: [int(np.clip(round(v * 800), -32767, 32767)) for v in p]
    way = lambda v: [int(round(c * 127)) for c in v]
    for sides, rings in tree.tubes:
        out.append(struct.pack("<BB", sides, len(rings)))
        for x, y, z, r in rings:
            out.append(struct.pack("<3hH", *place((x, y, z)), min(65535, round(r * 20000))))
    for foot, along, across, length, wide, shade, pic, bend in tree.cards:
        out.append(struct.pack("<3h3b3bBBBbB", *place(foot), *way(along), *way(across), min(255, round(length * 40)), min(255, round(wide * 200)),
                               min(255, round(shade * 200)), int(np.clip(round(bend * 400), -127, 127)), pic))
    return b"".join(out)


def models(n):
    """All models of a species -> [(bytes, far picture)]."""
    snag = n == len(SPECIES)
    if snag:
        pics = np.zeros((2, 256, 256, 4), np.uint8)
        wood, tint, count = "dead", (.78, .76, .74), SNAGS
    else:
        s = SPECIES[n]
        pics = leaf_pictures(n)
        (wood, tint), count = s["bark"], len(grow.forms(s))
    shapes = [solid.card_shape(p[..., 3]) for p in pics]
    skin = np.clip(bark.picture(wood) * np.array(tint), 0, 255).astype(np.uint8)
    out = []
    for k in range(count):
        tree = grow.grow_snag(k, seed("snag", k)) if snag else grow.grow(s, k, seed(s["key"], k))
        tris = solid.triangles(tree, shapes)
        half = float(np.abs(tris[0][..., 0]).max()) + .02
        top = float(tris[0][..., 1].max()) + .02
        low = -.25
        rgb, _, solid_ = solid.picture(tris, (-half, low, half, top), FAR_W * FINE, FAR_H * FINE, pics, skin)
        cell = np.dstack([rgb, solid_ * 255.0]).reshape(FAR_H, FINE, FAR_W, FINE, 4).mean((1, 3))
        al = cell[..., 3].copy()
        colour = leaves.bleed(cell[..., :3], al)
        al = np.clip(al * 1.15, 0, 255)
        al[:, 0] = al[:, -1] = al[0] = 0
        # How wide the quad has to be at four heights, so that little of it is drawn for nothing.
        need = np.zeros(FAR_H)
        x = np.abs((np.arange(FAR_W) + .5) / FAR_W * 2 - 1) + 2 / FAR_W
        for r in range(FAR_H):
            if (al[r] > 50).any():
                need[FAR_H - 1 - r] = min(1.0, x[al[r] > 50].max())
        widths = strip(need)
        stand = 1 if snag or grow.forms(s)[k][1] == grow.STAND else 0
        out.append((pack(tree, n, stand, (half, low, top), widths), np.dstack([colour, al]).clip(0, 255).astype(np.uint8), len(tris[0]), len(tree.cards)))
    return shapes, out


def strip(need):
    """Widths at heights 0, 1/3, 2/3 and 1 whose straight connections hold `need`: raised step by step until they do."""
    n = len(need)
    v = (np.arange(n) + .5) / n * 3
    w = np.array([need[:6].max(), .02, .02, .02])
    for _ in range(400):
        have = np.interp(v, range(4), w)
        lack = need - have
        k = int(np.argmax(lack))
        if lack[k] <= .004:
            break
        i = min(2, int(v[k]))
        f = v[k] - i
        w[i] = min(1.0, w[i] + lack[k] * (1 - f) * .6 + .002)
        w[i + 1] = min(1.0, w[i + 1] + lack[k] * f * .6 + .002)
    return w


def main():
    only = dict(a.lstrip("-").split("=") for a in sys.argv[1:]).get("only", "")
    t0 = time.time()
    tex = lambda f: os.path.join(GAME, "textures", f)
    with Pool() as pool:
        if only in ("", "leaves"):
            pics = pool.map(leaf_pictures, range(len(SPECIES)), 2)
            n = len(SPECIES) * leaves.PER_SPECIES
            rows = -(-n // LEAF_COLUMNS)
            sheet = np.zeros((rows * 256, LEAF_COLUMNS * 256, 4), np.uint8)
            for k, p in enumerate(q for pair in pics for q in pair):
                y, x = k // LEAF_COLUMNS * 256, k % LEAF_COLUMNS * 256
                sheet[y:y + 256, x:x + 256] = p
            Image.fromarray(sheet).save(tex("tree_leaves.webp"), quality=90, alpha_quality=95, method=4, exact=True)
            print(f"{n} branch tips, {rows} rows of {LEAF_COLUMNS}, {time.time() - t0:.0f} s")
        if only in ("", "bark"):
            wood = pool.map(bark.picture, BARKS)
            sheet = np.zeros((4 * 256, 8 * 256, 3), np.uint8)
            for k, p in enumerate(wood):
                sheet[k // 8 * 256:k // 8 * 256 + 256, k % 8 * 256:k % 8 * 256 + 256] = p
            Image.fromarray(sheet).save(tex("tree_bark.jpg"), quality=92, subsampling=0)
            print(f"{len(wood)} kinds of bark, {time.time() - t0:.0f} s")
        if only in ("", "models"):
            grown = pool.map(models, range(len(SPECIES) + 1), 1)
            blobs, cells, info = [], [], []
            tris = []
            for n, (shapes, ms) in enumerate(grown):
                s = SPECIES[n] if n < len(SPECIES) else dict(key="snag", name="Dead tree", latin="", bark=("dead", (.78, .76, .74)), where={}, regions=(1, 1, 1, 1), shrub=False)
                info.append({"key": s["key"], "name": s["name"], "latin": s["latin"], "shrub": s["shrub"], "first": len(blobs), "count": len(ms),
                             "bark": BARKS.index(s["bark"][0]), "tint": s["bark"][1], "shapes": [[round(float(w), 3) for w in q] for q in shapes],
                             "where": s["where"], "regions": s["regions"]})
                for b, cell, t, _ in ms:
                    blobs.append(b), cells.append(cell), tris.append(t)
            per = FAR_COLUMNS * FAR_ROWS
            layers = -(-len(cells) // per)
            sheet = np.zeros((layers * FAR_ROWS * FAR_H, FAR_COLUMNS * FAR_W, 4), np.uint8)
            for k, c in enumerate(cells):
                y, x = k // FAR_COLUMNS * FAR_H, k % FAR_COLUMNS * FAR_W
                sheet[y:y + FAR_H, x:x + FAR_W] = c
            Image.fromarray(sheet).save(tex("tree_far.webp"), quality=88, alpha_quality=92, method=4, exact=True)
            at, table = 8 + 4 * len(blobs), []
            for b in blobs:
                table.append(at)
                at += len(b)
            raw = b"TRE1" + struct.pack("<I", len(blobs)) + struct.pack(f"<{len(table)}I", *table) + b"".join(blobs)
            with open(os.path.join(GAME, "data", "trees.bin"), "wb") as f:
                f.write(raw)
            with open(os.path.join(GAME, "data", "trees.json"), "w") as f:
                json.dump({"regions": REGIONS, "communities": COMMUNITIES, "far_layers": layers, "species": info}, f, separators=(",", ":"))
            print(f"{len(blobs)} models of {len(SPECIES)} species, {np.mean(tris):.0f} triangles on average, at most {max(tris)}, "
                  f"{len(raw) / 1e6:.1f} MB, {layers} layers of far pictures, {time.time() - t0:.0f} s")


if __name__ == "__main__":
    main()
