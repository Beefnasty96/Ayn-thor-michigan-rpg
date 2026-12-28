"""Makes all trees of the game: python tools/trees/build.py

game/data/trees.bin      the models (grow.py) as trunks, limbs and branch tips
game/data/crowns.bin     their leaves as solid low poly shapes (crowns.py); the game makes the triangles (tree_models.gd)
game/data/trees.json     the species: names, colours, where they grow, which models are theirs

The leaves (leaves.py) and bark (bark.py) are still drawn, but only for their colours: the trees have no textures.
"""
import json
import os
import struct
import sys
import time
import zlib
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bark
import crowns
import grow
import leaves
from species import COMMUNITIES, REGIONS, SPECIES

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game")
SNAGS = 12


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


def extent(tree):
    """How far a tree reaches from its foot to the side and up."""
    p = np.concatenate([np.array(rings)[:, :3] for _, rings in tree.tubes])
    if tree.cards:
        p = np.concatenate([p, *crowns.tips(tree)])
    return float(np.hypot(p[:, 0], p[:, 2]).max()) + .1, float(p[:, 1].max()) + .1


def models(n):
    """All models of a species -> (colour of its leaves, of its bark, [(trees.bin, crowns.bin), ...])."""
    snag = n == len(SPECIES)
    if snag:
        leaf, wood, tint, count, kind = [.5, .5, .5], "dead", (.78, .76, .74), SNAGS, ""
    else:
        s = SPECIES[n]
        leaf, (wood, tint), count, kind = crowns.colour(leaf_pictures(n)), s["bark"], len(grow.forms(s)), s["crown"][0]
    skin = bark.picture(wood).reshape(-1, 3).mean(0) * np.array(tint) / 255
    out = []
    for k in range(count):
        tree = grow.grow_snag(k, seed("snag", k)) if snag else grow.grow(s, k, seed(s["key"], k))
        half, top = extent(tree)
        stand = 1 if snag or grow.forms(s)[k][1] == grow.STAND else 0
        out.append((pack(tree, n, stand, (half, -.25, top), (1, 1, 1, 1)), crowns.pack(tree, kind)))
    return leaf, [round(float(v), 3) for v in skin], out


def bundle(name, magic, blobs):
    at, table = 8 + 4 * len(blobs), []
    for b in blobs:
        table.append(at)
        at += len(b)
    with open(os.path.join(GAME, "data", name), "wb") as f:
        f.write(magic + struct.pack("<I", len(blobs)) + struct.pack(f"<{len(table)}I", *table) + b"".join(blobs))
    return at


def main():
    t0 = time.time()
    with Pool() as pool:
        grown = pool.map(models, range(len(SPECIES) + 1), 1)
    trees, tops, info = [], [], []
    for n, (leaf, wood, ms) in enumerate(grown):
        s = SPECIES[n] if n < len(SPECIES) else dict(key="snag", name="Dead tree", latin="", where={}, regions=(1, 1, 1, 1), shrub=False)
        info.append({"key": s["key"], "name": s["name"], "latin": s["latin"], "shrub": s["shrub"], "first": len(trees), "count": len(ms),
                     "leaf": leaf, "wood": wood, "where": s["where"], "regions": s["regions"]})
        for a, b in ms:
            trees.append(a), tops.append(b)
    size = bundle("trees.bin", b"TRE1", trees) + bundle("crowns.bin", b"CRO1", tops)
    with open(os.path.join(GAME, "data", "trees.json"), "w") as f:
        json.dump({"regions": REGIONS, "communities": COMMUNITIES, "species": info}, f, separators=(",", ":"))
    print(f"{len(trees)} models of {len(SPECIES)} species, {size / 1e6:.1f} MB, {time.time() - t0:.0f} s")


if __name__ == "__main__":
    main()
