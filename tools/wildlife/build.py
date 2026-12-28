"""Makes the animals of the game: game/data/wildlife.bin and wildlife.json.   python tools/wildlife/build.py

Per animal: corners, colors, the two bones of each corner, triangles, and for every move the place of every bone in every
frame, which game/shaders/wildlife.gdshader reads as a picture. Nothing here comes from anybody else's models.
Needs numpy, scikit-image, fast-simplification, numba (and pillow for view.py)."""
import json
import os
import sys
import zlib
from multiprocessing import Pool

import numpy as np

import birds
import butterflies
import deer
import small

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "data")


def make(job):
    group, name = job
    if group == "deer":
        m = deer.deer(name)
        moves = deer.clips(m)
    elif group == "squirrel":
        m = small.squirrel(name)
        moves = small.squirrel_clips(m)
    elif group == "rabbit":
        m = small.rabbit()
        moves = small.rabbit_clips(m)
    elif group == "bird":
        m = birds.bird(name)
        moves = birds.clips(m)
    else:
        m = butterflies.butterfly(name)
        moves = butterflies.clips(m)
    d = m.done()
    key = {"squirrel": name + "_squirrel", "rabbit": "rabbit"}.get(group, name)
    if group == "deer":
        key = {"doe": "doe", "buck": "buck", "fawn": "fawn"}[name]
    rows, info = [], {}
    for clip, c in moves.items():
        frames = np.array([p.matrices() for p in c[0]], np.float32)             # [frames, bones, 3, 4]
        if c[2]:
            frames = np.concatenate([frames, frames[:1]])                        # the way back to the start
        info[clip] = {"row": sum(len(r) for r in rows), "n": len(frames) - 1, "secs": round(c[1], 3), "loop": bool(c[2])}
        if len(c) > 3:
            info[clip]["stride"] = round(float(c[3]) * m.scale, 4)
        rows.append(frames)
    anim = np.concatenate(rows)
    v = d["v"].astype(np.float32)
    # How it stands: for aiming, and for what lies there when it is dead.
    first = anim[0]
    h = np.hstack([v, np.ones((len(v), 1), np.float32)])
    stand = sum(np.einsum("nij,nj->ni", first[d["b"][:, k]], h) * d["w"][:, k:k + 1] for k in range(2)) * m.scale
    last = anim[info["die"]["row"] + info["die"]["n"]]
    lies = sum(np.einsum("nij,nj->ni", last[d["b"][:, k]], h) * d["w"][:, k:k + 1] for k in range(2)) * m.scale
    names = m.bones.names
    meta = {"key": key, "group": group, "scale": round(m.scale, 4), "bones": len(names), "verts": len(v), "tris": len(d["f"]), "rows": len(anim), "clips": info,
            "box": [round(float(x), 3) for x in [*stand.min(0), *stand.max(0)]], "lies": [round(float(x), 3) for x in [*lies.min(0), *lies.max(0)]],
            "hits": [[names.index(b if b in names else b + "L"), *[round(float(x), 4) for x in a], *[round(float(x), 4) for x in e], round(float(r), 4), zone] for b, a, e, r, zone in m.hits]}
    custom = np.concatenate([d["b"].astype(np.float32), d["w"].astype(np.float32)], 1)
    n = np.zeros_like(v)
    f = d["f"]
    a = np.cross(v[f[:, 2]] - v[f[:, 0]], v[f[:, 1]] - v[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], a)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    # The colors are what the eye sees; the shader turns them into light.
    color = np.concatenate([np.round(np.clip(d["c"], 0, 1) * 255) / 255, np.ones((len(v), 1))], 1).astype(np.float32)
    raw = v.tobytes() + n.astype(np.float32).tobytes() + color.tobytes() + custom.tobytes() + f.astype(np.int32).tobytes()
    tex = np.zeros((len(anim), len(names) * 3, 4), np.float16)
    for k in range(3):
        tex[:, k::3] = anim[:, :, k]
    return meta, raw + tex.tobytes()


def main():
    jobs = [("deer", k) for k in ("doe", "buck", "fawn")] + [("squirrel", k) for k in small.SQUIRRELS] + [("rabbit", "")] \
        + [("bird", k) for k in birds.BIRDS] + [("butterfly", k) for k in butterflies.KINDS]
    with Pool() as pool:
        made = pool.map(make, jobs, chunksize=1)
    at, blob, info = 0, b"", []
    for meta, raw in made:
        meta["at"], meta["size"] = at, len(raw)
        at += len(raw)
        blob += raw
        info.append(meta)
    with open(os.path.join(OUT, "wildlife.bin"), "wb") as f:
        f.write(zlib.compress(blob, 9))
    with open(os.path.join(OUT, "wildlife.json"), "w") as f:
        json.dump({"bytes": len(blob), "animals": info}, f, separators=(",", ":"))
    print("%d animals, %d triangles, %.1f MB, packed %.1f MB" % (len(info), sum(m["tris"] for m in info), len(blob) / 1e6, os.path.getsize(os.path.join(OUT, "wildlife.bin")) / 1e6))


if __name__ == "__main__":
    sys.exit(main())
