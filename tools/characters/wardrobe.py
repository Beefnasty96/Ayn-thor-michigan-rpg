"""Makes every piece of clothing in the game: shapes for all bodies, and one small picture each.

    python3 tools/characters/wardrobe.py --out game [--only tee,jeans] [--sheet DIR]

Writes textures/clothes.jpg (one 128 pixel square per piece), data/clothes.bin (the shapes, for each body) and
data/clothes.json (the catalog, and how much of each part of the body a shape is "over"; for the body itself its parts' shares).
catalog.py says what there is, stuff.py what it is made of, garments.py and garments_more.py how it is cut, fabrics.py and
prints.py how it is painted. Run it again after changing a body in looks.py, or else clothes won't fit. The game takes up to 2048
pictures. When their rows change, slices/vertical in textures/clothes.jpg.import has to follow."""
import argparse
import json
import multiprocessing
import struct
import sys
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
import bpy  # noqa: E402
import catalog  # noqa: E402
import clothes  # noqa: E402
import fabrics  # noqa: E402
import garments  # noqa: E402
import garments_more  # noqa: E402
import hair  # noqa: E402
import paint  # noqa: E402
import stuff  # noqa: E402
from body import Base  # noqa: E402
from looks import CHARACTERS  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

SOURCE = Path(__file__).parent / "source" / "low_poly_basic_male.glb"
SIZE, PAINTED, ACROSS = 128, 512, 24                  # pixels of a piece, while it is painted, pieces in a row
ARM_BONES = ("upperarm", "lowerarm", "hand", "thumb", "middle")

SHORT = {"cols": 14, "cap_rows": 4, "lift": 0.013, "messy": 0.7, "quiff": 0.015, "edge": [100, 98, 86, 74, 72, 70]}
LONG = {"cols": 16, "cap_rows": 4, "tail_rows": 4, "lift": 0.015, "messy": 0.5, "open": 0.62, "tip": -0.03, "edge": [90, 90, 90, 80, 74, 70]}
# style: (looks, who wears it, how often)
HAIR = {
    "short": (SHORT, "m", 5), "messy": (SHORT | {"messy": 1.9, "quiff": 0.022}, "m", 3), "crew": (SHORT | {"lift": 0.008, "quiff": 0.0, "messy": 0.2}, "m", 4), "receding": (SHORT | {"quiff": 0.0, "edge": [100, 98, 86, 74, 50, 38]}, "m", 2),
    "curly": (SHORT | {"lift": 0.036, "messy": 1.3, "quiff": 0.008, "edge": [106, 104, 92, 76, 72, 66]}, "", 1), "shaggy": (LONG | {"tip": 0.06, "messy": 1.4, "open": 0.60}, "", 2),
    "long": (LONG, "w", 6), "wild": (LONG | {"messy": 1.9, "tip": -0.01}, "w", 3), "bob": (LONG | {"tip": 0.075, "messy": 0.3}, "w", 4), "very_long": (LONG | {"tip": -0.16, "tail_rows": 6, "messy": 0.7}, "w", 2),
}
HAIR_COLORS = {"black": (0.075, 0.065, 0.065), "dark brown": (0.13, 0.085, 0.065), "brown": (0.23, 0.145, 0.085), "light brown": (0.36, 0.25, 0.15), "blond": (0.60, 0.46, 0.25), "red": (0.42, 0.17, 0.07), "gray": (0.45, 0.44, 0.42), "white": (0.72, 0.70, 0.66)}

SHAPES = garments.SHAPES | garments_more.SHAPES
T = None


def _tailor():
    global T
    bpy.ops.wm.read_factory_settings(use_empty=True)
    base = Base(SOURCE)
    arm = sum(w for b, w in base.w.items() if b.split("_")[0] in ARM_BONES)
    t = np.zeros(len(base.v))
    for s in "lr":
        a, b, c = (base.joints[f"{k}_{s}"] for k in ("upperarm", "lowerarm", "hand"))
        t1, t2 = ((base.v - a) @ (b - a)) / ((b - a) @ (b - a)), 1 + ((base.v - b) @ (c - b)) / ((c - b) @ (c - b))
        along = np.where(t2 > 1, np.maximum(t2, np.minimum(t1, 1)), np.minimum(t1, 1))
        side = np.sign(base.v[:, 0]) == np.sign(a[0])
        t[side] = along[side]
    T = clothes.Tailor(base, t * np.clip(arm * 3, 0, 1))


def _hair(style, hat):
    """Hair as a garment on the head. Under a hat it lies flat."""
    base = T.b
    if hat:
        style = style | {"quiff": 0.0, "lift": min(style["lift"], 0.006), "messy": min(style["messy"], 0.5)}

    def ray(origin, d, first=False):
        o, far = Vector(origin), None
        hit = T.tree.ray_cast(o, Vector(d), 0.30)
        if first and hit[0] is not None:
            return hit[3]
        while hit[0] is not None:
            far = (hit[0] - Vector(origin)).length
            hit = T.tree.ray_cast(hit[0] + Vector(d) * 1e-4, Vector(d), 0.30 - far)
        return far
    p, quads, uv = hair.drape(ray, paint.BODY, style, 7)
    tris = np.array([[q[0], q[k], q[k + 1]] for q in quads for k in (1, 2)])
    tris = tris[[len({tuple(np.round(p[i], 5)) for i in t}) == 3 for t in tris]]
    used, t = np.unique(tris, return_inverse=True)
    o = clothes.Piece()
    o.p, o.tris, o.uv = p[used], t.reshape(-1, 3), uv[tris]
    low = np.clip((paint.BODY["neck"][1] + 0.09 - o.p[:, 1]) / 0.12, 0, 1)
    o.w = np.array([T.only(head=1 - 0.45 * k, neck_01=0.20 * k, spine_03=0.25 * k) for k in low])     # the head's own to the tips: it goes with it
    out = o.p - np.array([0, 1.62, -0.03])
    out[:, 1] = np.maximum(out[:, 1], 0)
    o.at, o.n = o.p, out / np.linalg.norm(out, axis=1, keepdims=True)
    f = np.cross(o.p[o.tris[:, 1]] - o.p[o.tris[:, 0]], o.p[o.tris[:, 2]] - o.p[o.tris[:, 0]])
    if (f * o.n[o.tris[:, 0]]).sum() < 0:
        o.tris, o.uv = o.tris[:, ::-1], o.uv[:, ::-1]
    near = [T.weights_at(q) for q in o.p]
    o.skin_uv = np.array([[near[t[0]][1]] * 3 for t in o.tris])
    o.src = np.array([near[t[0]][2] for t in o.tris])
    o.covers = o.sinks = np.zeros(0, int)
    o.loose, o.loose_tris = True, np.ones(len(o.tris), bool)
    return o


def _skin():
    b, o = T.b, clothes.Piece()
    o.p, o.at, o.n, o.w, o.tris, o.uv, o.skin_uv = b.v, b.v, T.n, T.W, b.tris, b.uv, b.uv
    o.src, o.covers, o.sinks, o.loose_tris = np.arange(len(b.tris)), np.zeros(0, int), np.zeros(0, int), np.zeros(len(b.tris), bool)
    return o


def _pack_file(o, bones):
    """The numbers the game needs, compressed. Corners are shared where they agree in both textures; the loose ones come last."""
    corner = np.concatenate([np.repeat(o.loose_tris, 3)[:, None], o.tris.reshape(-1, 1), np.round(o.uv.reshape(-1, 2), 5), np.round(o.skin_uv.reshape(-1, 2), 5)], 1)
    keys, index = np.unique(corner, axis=0, return_inverse=True)
    v = keys[:, 1].astype(int)
    order = [T.bones.index(b) for b in bones if b in T.bones]
    number = {b: i for i, b in enumerate(bones)}
    W = o.w[:, order]
    top = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, top, 1)
    w = np.where(w < 0.01, 0, w)
    w /= w.sum(1, keepdims=True)
    ids = np.array([number[T.bones[i]] for i in order])[top]
    if o.p is T.b.v:
        origin = np.arange(len(o.p))
    else:
        origin = np.array([min(T.b.tris[T.tree.find_nearest(Vector(p))[2]], key=lambda i: np.linalg.norm(T.b.v[i] - p)) for p in o.at])
    flip = lambda u: np.stack([u[:, 0], 1 - u[:, 1]], 1)
    arrays = [index.reshape(-1).astype("<i4"), o.src.astype("<i4"), o.covers.astype("<i4"), o.sinks.astype("<i4"), origin[v].astype("<i4"), ids[v].astype("<i4"),
              w[v].astype("<f4"), flip(keys[:, 4:6]).astype("<f4"), flip(keys[:, 2:4]).astype("<f4"), o.n[v].astype("<f4")]
    weights = {b: o.w[:, i] for i, b in enumerate(T.bones)}
    for spec in CHARACTERS.values():
        arrays.append(T.b.reshape(spec["shape"], o.p, weights)[0][v].astype("<f4"))
    raw = b"".join(a.tobytes() for a in arrays)
    facts = {"corners": len(v), "tris": len(o.tris), "firm": int((keys[:, 0] == 0).sum()), "covers": len(o.covers), "sinks": len(o.sinks), "size": len(raw)}
    return facts, zlib.compress(raw, 9)


def make(job):
    """One shape and the pictures of every piece that has it."""
    name, bones = job
    if name == "body":
        parts, area = _parts()
        facts, blob = _pack_file(_skin(), bones)
        return name, facts | {"over": {str(p): round(float(area[parts == p].sum() / area.sum()), 4) for p in np.unique(parts)}}, blob, {}
    if name.startswith("hair_"):
        style = name[5:].removesuffix("_hat")
        return name, *_pack_file(_hair(HAIR[style][0], name.endswith("_hat")), bones), {}
    o = SHAPES[name](T)
    if not hasattr(o, "loose_tris"):
        o.loose_tris = np.full(len(o.tris), o.loose)
    clothes.pack(o, 1.5 if catalog.SHAPE_FACTS[name][0] in ("top", "outer") else 1.0)
    fields = {"p": o.p, "at": o.at, "n": o.n, "edge": o.edge, "arm_t": o.arm_t, "kind": o.kind}
    pictures = {}
    solid = o.solid
    canvas = paint.Canvas(o.uv[solid], o.tris[solid], fields, PAINTED)
    tri = solid[canvas.tri]
    for first, inside, parts in o.cuts:           # exactly, not only at the corners
        for part in np.unique(parts):
            m = np.nonzero((tri >= first) & (tri < first + len(parts)))[0]
            m = m[parts[tri[m] - first] == part]
            if len(m):
                canvas.edge[m] = inside(canvas.at[m].astype(float), part[:-2] if part[-2:] in ("_l", "_r") else part, canvas.arm_t[m])
    for k, item in enumerate(catalog.ITEMS):
        if item["shape"] == name:
            c = fabrics.Look(canvas, k)
            item["paint"](c)
            pictures[item["id"]] = np.asarray(Image.fromarray(c.finish()).resize((SIZE, SIZE), Image.BOX))
    facts, blob = _pack_file(o, bones)
    return name, facts | {"crumpled": round(o.crumpled, 3), "over": shelter(o, catalog.SHAPE_FACTS[name][0])}, blob, pictures


def part_of(bone):
    """The part of the body a bone belongs to, as BodyHealth.part_of_bone() in the game has it."""
    side = bone[-2:] if bone[-2:] in ("_l", "_r") else ""
    if bone == "spine_01":
        return "belly"
    first = bone.split("_")[0]
    return {"head": "head", "neck": "neck", "clavicle": "chest", "spine": "chest", "pelvis": "groin", "root": "groin", "Root": "groin"}.get(first) \
        or {"upperarm": "upper_arm", "lowerarm": "forearm", "thigh": "thigh", "calf": "lower_leg", "foot": "foot", "ball": "foot"}.get(first, "hand") + (side or "_r")


def _parts():
    """The part of every triangle of the body: the one its corners move with the most. And its area."""
    names = [part_of(b) for b in T.bones]
    ids = sorted(set(names))
    share = np.stack([T.W[:, [n == i for n in names]].sum(1) for i in ids], 1)[T.b.tris].sum(1)
    q = T.b.v[T.b.tris]
    return np.array(ids)[share.argmax(1)], np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1) / 2


def _limb(part):
    """Which limb: what covers one doesn't cover the one beside it. The trunk and the head are one."""
    return part[-2:] + ("arm" if part.startswith(("upper_arm", "forearm", "hand")) else "leg") if part[-2:] in ("_l", "_r") else ""


def shelter(o, slot):
    """{part of the body: how much of its skin has this garment over it, 0 to 1}. Also counts what hangs free, like a skirt."""
    sleeves = slot in ("outer", "neck")               # what hangs free there can be over the arms, a skirt only beside them
    parts, area = _parts()
    limbs = np.array([_limb(p) for p in parts])
    over = BVHTree.FromPolygons([Vector(p) for p in o.p], o.tris.tolist())
    q = T.b.v[T.b.tris]
    at, out = q.mean(1), T.n[T.b.tris].sum(1)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    hit = np.zeros(len(at), bool)
    hit[o.covers] = True
    for i in np.nonzero(~hit)[0]:
        p, _, t, _ = over.ray_cast(Vector(at[i] - out[i] * 0.012), Vector(out[i]), 0.36)
        if p is None:
            continue
        near, loose = limbs[o.src[t]], o.loose_tris[t]
        far = (p - Vector(at[i])).length
        same = (near == limbs[i] and (sleeves or not loose or "arm" not in near)) or (loose and "arm" not in near + limbs[i])
        hit[i] = same and (loose or far < 0.13)
    return {str(p): round(float(area[hit & (parts == p)].sum() / area[parts == p].sum()), 3) for p in np.unique(parts) if area[hit & (parts == p)].sum() > 0.05 * area[parts == p].sum()}


def bones_of(glb):
    """The bones as the model's skin numbers them."""
    data = glb.read_bytes()
    n = struct.unpack("<I", data[12:16])[0]
    j = json.loads(data[20:20 + n])
    return [j["nodes"][i]["name"] for i in j["skins"][0]["joints"]]


def wear(seed=5, size=256):
    """How clothes get old, for all of them: red is where they tear, green blood, blue dirt. It repeats."""
    rng = np.random.default_rng(seed)

    def cloud(cell, octaves, stretch=1):
        out, total = np.zeros((size, size)), 0
        for k in range(octaves):
            n = size // (cell >> k)
            small = Image.fromarray(np.pad(rng.random((n * stretch, n)), 4, mode="wrap").astype(np.float32))
            step = cell >> k
            big = np.asarray(small.resize(((n + 8) * step, (n * stretch + 8) * step // stretch), Image.BICUBIC))
            out += big[4 * step // stretch:4 * step // stretch + size, 4 * step:4 * step + size] * 0.55 ** k
            total += 0.55 ** k
        rank = np.argsort(np.argsort(out, axis=None)).reshape(size, size) / size ** 2        # every value equally often
        return rank
    return (np.stack([cloud(32, 4), cloud(32, 5), cloud(64, 5)], -1) * 255).astype(np.uint8)


def contact_sheets(folder, pictures):
    font = None
    for shape in catalog.SHAPE_FACTS:
        items = [i for i in catalog.ITEMS if i["shape"] == shape and i["id"] in pictures]
        if items:
            im = Image.new("RGB", (len(items) * 130, 142))
            for k, i in enumerate(items):
                im.paste(Image.fromarray(pictures[i["id"]]), (k * 130, 12))
                ImageDraw.Draw(im).text((k * 130, 0), i["name"][:22], font=font)
            im.save(folder / f"{shape}.png")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", default="", help="shapes to make again; the others stay as they are")
    ap.add_argument("--sheet", type=Path, help="also puts all pieces of each shape side by side here")
    a = ap.parse_args()
    for d in ("textures", "data"):
        (a.out / d).mkdir(parents=True, exist_ok=True)
    models = Path(__file__).parents[2] / "game" / "characters"
    bones = bones_of(models / "man.glb")
    assert all(bones_of(models / f"{k}.glb") == bones for k in CHARACTERS), "the bodies number their bones differently"
    names = ["body", *SHAPES, *[f"hair_{s}{h}" for s in HAIR for h in ("", "_hat")]]
    jobs = [n for n in names if not a.only or n in a.only.split(",")]
    jobs.sort(key=lambda n: -sum(i["shape"] == n for i in catalog.ITEMS))
    made, pictures = {}, {}
    sys.path[:] = [p for p in sys.path if "/bpy/" not in p]          # Blender adds its own folder, and then a new process can't import it
    with multiprocessing.get_context("spawn").Pool(initializer=_tailor) as pool:
        for name, facts, blob, some in pool.imap_unordered(make, [(n, bones) for n in jobs]):
            made[name] = (facts, blob)
            pictures.update(some)
            print(name, facts["tris"], "triangles,", len(some), "pieces", "CRUMPLED %.2f" % facts["crumpled"] if facts.get("crumpled", 0) > 0.02 else "", flush=True)
    sheet_at, bin_at, json_at = a.out / "textures" / "clothes.jpg", a.out / "data" / "clothes.bin", a.out / "data" / "clothes.json"
    if a.only:
        old, data = json.loads(json_at.read_text()), bin_at.read_bytes()
        for n, f in old["shapes"].items():
            made.setdefault(n, ({k: v for k, v in f.items() if k not in ("at", "packed")}, data[f["at"]:f["at"] + f["packed"]]))
        whole = np.asarray(Image.open(sheet_at).convert("RGB"))
        for i in old["items"]:
            r, c = divmod(i["layer"], ACROSS)
            pictures.setdefault(i["id"], whole[r * SIZE:(r + 1) * SIZE, c * SIZE:(c + 1) * SIZE])
    # The picture of all pictures.
    items, layers = [], []
    for i in catalog.ITEMS:
        items.append({k: i[k] for k in ("id", "name", "shape", "slot", "lb", "made", "r", "bite", "scratch", "tags", "sex")} | {"over": i["layer"], "layer": len(layers)} | ({"whole": True} if i["whole"] else {}))
        layers.append(pictures[i["id"]])
    colors = {}
    for n, c in HAIR_COLORS.items():
        colors[n] = len(layers)
        layers.append(hair.strands(c, 3, (SIZE, SIZE)))
    rows = -(-len(layers) // ACROSS)
    whole = np.zeros((rows * SIZE, ACROSS * SIZE, 3), np.uint8)
    for k, im in enumerate(layers):
        r, c = divmod(k, ACROSS)
        whole[r * SIZE:(r + 1) * SIZE, c * SIZE:(c + 1) * SIZE] = im
    Image.fromarray(whole).save(sheet_at, quality=93, subsampling=0)
    Image.fromarray(wear()).save(a.out / "textures" / "clothes_wear.png")
    shapes, data = {}, b""
    for n in names:
        facts, blob = made[n]
        shapes[n] = facts | {"at": len(data), "packed": len(blob)}
        data += blob
    bin_at.write_bytes(data)
    themes = {t: {k: list(v) if isinstance(v, tuple) else v for k, v in th.items()} for t, th in catalog.THEMES.items()}
    json_at.write_text(json.dumps({"bones": bones, "kinds": list(CHARACTERS), "across": ACROSS, "rows": rows, "shapes": shapes, "items": items, "themes": themes, "materials": {k: m[0] for k, m in stuff.MATERIALS.items()},
                                   "hair": {s: {"sex": x[1], "often": x[2]} for s, x in HAIR.items()}, "hair_colors": colors}, separators=(",", ":")).replace('{"id"', '\n{"id"'))
    print(len(items), "pieces,", len(shapes), "shapes,", rows, "rows of pictures,", len(data) // 1024, "KB of shapes")
    if a.sheet:
        a.sheet.mkdir(parents=True, exist_ok=True)
        contact_sheets(a.sheet, pictures)


if __name__ == "__main__":
    main()
