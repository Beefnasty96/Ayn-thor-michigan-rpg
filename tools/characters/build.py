"""Builds the player and zombie models: shape, clothes, texture, skeleton and starter animations.

    pip install -r tools/characters/requirements.txt     # bpy is Blender as a Python module
    pip download anny==0.6.2 --no-deps -d anny && unzip anny/*.whl -d anny     # CC0 base body, see body.py
    python3 tools/characters/build.py --source anny --out game/characters [--only man,zombie_man] [--blend DIR]

Writes one .glb per character with its textures inside. --blend also saves a Blender file of each,
with the skeleton and every animation, to pose and animate by hand.
"""
import argparse
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import hair  # noqa: E402
import moves  # noqa: E402
import paint  # noqa: E402
from body import Source  # noqa: E402
from looks import CHARACTERS  # noqa: E402

BODY = 13380            # vertices of the body itself; the rest are helpers
TRIANGLES = 10000        # per body, before eyes and hair, unless looks.py says otherwise
FPS = 30
TO_B = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)     # the source's axes to Blender's
ARM_BONES = ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")


def to_blender(p):
    p = np.asarray(p)
    return np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)


def triangles(faces):
    """[(vertex, uv) x 3] from quads."""
    out = []
    for f in faces:
        out += [[f[0], f[i], f[i + 1]] for i in range(1, len(f) - 1)]
    return np.array(out)


class Figure:
    def __init__(self, src, name, spec):
        self.src, self.name, self.spec = src, name, spec
        v = src.shape(spec["shape"])
        v = v - [0, v[:BODY, 1].min(), 0]
        self.v = v
        self.tris = triangles(src.groups["body"])
        self.bones = {}
        for b, d in src.rig.items():
            self.bones[b] = {"parent": d["parent"], "roll": d["head"].get("roll", d.get("roll", 0))}
            for end in ("head", "tail"):
                self.bones[b][end] = self._joint(d[end])
        self.w = {b: np.zeros(len(v)) for b in self.bones}
        for b, pairs in src.weights.items():
            for i, x in pairs:
                self.w[b][i] = x
        total = sum(w[:BODY] for w in self.w.values())
        for w in self.w.values():
            w[:BODY] /= np.maximum(total, 1e-6)
        ring = np.unique(np.concatenate([self.tris[:, [0, 1], 0], self.tris[:, [1, 2], 0], self.tris[:, [2, 0], 0]]), axis=0)
        self.edges = np.unique(np.sort(ring, 1), axis=0)
        self.arm = sum(w for b, w in self.w.items() if b.split("_")[0] in ARM_BONES)
        self.headw = self.w["head"] + self.w["neck_01"] * 0.3
        self.landmarks()
        self.arm_t = self._along_arms()
        self.dress()

    def _joint(self, d):
        if d.get("strategy") == "CUBE":
            return self.src.joint(self.v, d["cube_name"])
        if d.get("strategy") == "VERTEX":
            return self.v[d["vertex_index"]]
        if d.get("strategy") == "MEAN":
            return self.v[d["vertex_indices"]].mean(0)
        p = np.array(d["default_position"])
        return np.array([p[0], p[2], -p[1]])

    def _along_arms(self):
        """0 at the shoulder, 1 at the elbow, 2 at the wrist."""
        out = np.zeros(len(self.v))
        for s in "lr":
            a, b, c = (self.bones[f"{k}_{s}"]["head"] for k in ("upperarm", "lowerarm", "hand"))
            side = np.sign(self.v[:, 0]) == np.sign(a[0])
            t1 = ((self.v - a) @ (b - a)) / ((b - a) @ (b - a))
            t2 = 1 + ((self.v - b) @ (c - b)) / ((c - b) @ (c - b))
            t = np.where(t2 > 1, np.maximum(t2, np.minimum(t1, 1)), np.minimum(t1, 1))
            out[side] = t[side]
        return out * np.clip(self.arm * 3, 0, 1)

    def _masked(self, name):
        """Vertices whose place in the texture is inside one of the source's mask pictures."""
        im = np.asarray(Image.open(self.src.root / "textures" / f"mpfb_{name}.jpg").convert("L"))
        vv, tt = self.tris[..., 0].ravel(), self.tris[..., 1].ravel()
        uv = self.src.vt[tt]
        x = np.clip((uv[:, 0] * im.shape[1]).astype(int), 0, im.shape[1] - 1)
        y = np.clip(((1 - uv[:, 1]) * im.shape[0]).astype(int), 0, im.shape[0] - 1)
        return self.v[np.unique(vv[im[y, x] > 128])]

    def landmarks(self):
        v, w, B = self.v[:BODY], self.w, self.bones
        eyes = []
        for g, side in (("helper-l-eye", 1), ("helper-r-eye", -1)):
            idx = sorted({c[0] for f in self.src.groups[g] for c in f})
            p = self.v[idx]
            mid = (p.min(0) + p.max(0)) / 2
            eyes.append((side, mid, (p.max(0) - p.min(0))[1] / 2))
        head = w["head"][:BODY] > 0.6
        nose = v[head][np.argmax(v[head][:, 2])]
        torso = self.arm[:BODY] < 0.2
        mid = torso & (np.abs(v[:, 0]) < 0.012)
        hips = mid & (v[:, 1] > B["calf_l"]["head"][1] + 0.1) & (v[:, 1] < B["spine_02"]["head"][1])
        crotch = v[hips][:, 1].min()
        ribs = torso & (np.abs(np.abs(v[:, 0]) - 0.085) < 0.025) & (v[:, 1] > B["spine_02"]["head"][1]) & (v[:, 1] < B["upperarm_l"]["head"][1] - 0.03)
        nip = self._masked("aureolae")
        lips = self._masked("lips")
        ear = np.abs(self._masked("ears")).mean(0)
        tall = v[:, 1].max()
        front = v[mid & (v[:, 2] > 0)]
        at = lambda y: front[np.argmin(np.abs(front[:, 1] - y))]
        chin_zone = v[head & (np.abs(v[:, 0]) < 0.01) & (v[:, 2] > nose[2] - 0.06)]
        self.marks = {
            "eyes": eyes, "nose": nose, "crotch_y": crotch, "waist_y": crotch + 0.105 * tall, "tall": tall,
            "bust_y": nip[:, 1].mean(), "strap_x": 0.074, "mouth": np.array([0, lips[:, 1].mean(), lips[:, 2].max()]),
            "ear": ear, "brow_y": eyes[0][1][1] + 0.02, "neck": B["neck_01"]["head"],
            "chin": chin_zone[np.argmin(chin_zone[:, 1])], "chest": at(nip[:, 1].mean() + 0.02),
            "navel": at(crotch + 0.16 * tall), "knee_y": B["calf_l"]["head"][1],
            "arm_len": np.linalg.norm(B["lowerarm_l"]["head"] - B["upperarm_l"]["head"]),
        }
        warm = [(nose, 0.016, 0.8)]
        for side, e, _ in eyes:
            warm.append((e + [side * 0.018, -0.040, 0.0], 0.026, 0.55))
            warm.append((ear * [side, 1, 1], 0.030, 0.7))
        for s in "lr":
            sg = 1 if s == "l" else -1
            warm += [(B[f"lowerarm_{s}"]["head"] + [sg * 0.01, 0, -0.03], 0.050, 0.6), (B[f"calf_{s}"]["head"] + [0, 0, 0.045], 0.055, 0.6),
                     (B[f"middle_01_{s}"]["head"], 0.045, 0.5), (B[f"ball_{s}"]["head"], 0.055, 0.45), (B[f"foot_{s}"]["head"] + [0, -0.05, -0.05], 0.045, 0.5),
                     (B[f"upperarm_{s}"]["head"] + [0, 0.05, 0], 0.06, 0.1)]
        self.marks["warm"] = warm
        tree = BVHTree.FromPolygons([Vector(p) for p in v], self.tris[..., 0].tolist())
        on = lambda p: np.array(tree.find_nearest(Vector(p))[0])
        between = lambda a, b, t, off: on(B[a]["head"] * (1 - t) + B[b]["head"] * t + np.array(off))
        spots = {"cheek_r": on(eyes[1][1] + [-0.012, -0.045, 0.02]), "belly_l": on([0.09, self.marks["navel"][1] + 0.02, 0.3])}
        for s, sg in (("l", 1), ("r", -1)):
            spots |= {f"neck_{s}": on(B["neck_01"]["head"] + [sg * 0.10, 0.03, 0.03]), f"shoulder_{s}": on(B[f"upperarm_{s}"]["head"] + [0, 0.08, 0.05]),
                      f"forearm_{s}": between(f"lowerarm_{s}", f"hand_{s}", 0.45, [sg * 0.05, 0.05, 0.08]), f"upperarm_{s}": between(f"upperarm_{s}", f"lowerarm_{s}", 0.6, [sg * 0.05, 0.05, 0.08]),
                      f"shin_{s}": between(f"calf_{s}", f"foot_{s}", 0.35, [0, 0, 0.1])}
        self.marks["wounds"] = [(spots[k], r) for k, r in self.spec["wounds"]]

    def normals(self, v):
        t = self.tris[..., 0]
        n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        out = np.zeros_like(v)
        for k in range(3):
            np.add.at(out, t[:, k], n)
        return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)

    def average(self, x):
        """Mean of the neighbours of every vertex."""
        s, n = np.zeros_like(x), np.zeros(len(x))
        a, b = self.edges.T
        np.add.at(s, a, x[b]); np.add.at(s, b, x[a])
        np.add.at(n, a, 1); np.add.at(n, b, 1)
        n = np.maximum(n, 1)
        return s / (n[:, None] if x.ndim > 1 else n)

    def dress(self):
        """Clothes are part of the body: smoothed so the cloth spans hollows, and pushed out."""
        noise = paint.Noise(self.spec["seed"])
        for g in self.spec["clothes"]:
            d = paint.cover(self.v, self.arm, self.arm_t, g, self.marks, noise)
            d[BODY:] = -1
            loose = np.clip(d / 0.05, 0, 1)[:, None] if g["soft"] > 20 else np.clip(d / 0.02, 0, 1)[:, None]
            for _ in range(g["soft"]):
                self.v = self.v + (self.average(self.v) - self.v) * 0.6 * loose
            n = self.normals(self.v)
            self.v = self.v + n * (g["puff"] * (np.clip((d + 0.002) / 0.004, 0, 1) if g["soft"] > 20 else np.clip(d / 0.02, 0, 1)))[:, None]
            if g["soft"] > 20:
                folds = noise(self.v, 0.075, 2, (1.0, 0.5, 1.0)) - 0.45
                self.v = self.v + n * (folds * 0.022 * loose[:, 0])[:, None]
        tree = BVHTree.FromPolygons([Vector(p) for p in self.v[:BODY]], self.tris[..., 0].tolist())
        self.tree = tree

    def ray(self, origin, d, first=False):
        """From inside the body outward: how far to the first skin met, or to the last within reach."""
        o, far = Vector(origin), None
        hit = self.tree.ray_cast(o, Vector(d), 0.30)
        if first and hit[0] is not None:
            return hit[3]
        while hit[0] is not None:
            far = (hit[0] - Vector(origin)).length
            hit = self.tree.ray_cast(hit[0] + Vector(d) * 1e-4, Vector(d), 0.30 - far)
        return far

    def shade(self):
        n = self.normals(self.v)
        rng = np.random.default_rng(1)
        dirs = rng.normal(size=(72, 3))
        dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
        dirs[:, 1] += 0.25
        dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
        ao = np.ones(len(self.v))
        for i in range(BODY):
            o = Vector(self.v[i] + n[i] * 0.002)
            f = dirs @ n[i]
            seen = tot = 0.0
            for d, c in zip(dirs, f):
                if c > 0.05:
                    tot += c
                    h = self.tree.ray_cast(o, Vector(d), 0.35)
                    seen += c * (1.0 if h[0] is None else min(h[3] / 0.35, 1) * 0.7)
            ao[i] = seen / tot
        ao = 0.5 * ao + 0.5 * self.average(ao)
        curve = np.zeros(len(self.v))
        smooth = self.v.copy()
        for step in range(1, 13):
            smooth = self.average(smooth)
            if step in (3, 12):
                curve += np.einsum("ij,ij->i", self.v - smooth, n) / (0.0022 if step == 3 else 0.0075) * (0.6 if step == 3 else 0.12)
        for _ in range(2):
            curve = self.average(curve)
        return n, ao, np.tanh(curve)

    def parts(self):
        """Eyeballs (front half only) and teeth: triangles of (vertex, uv) with their own uvs."""
        out = []
        uvs = list(self.src.vt)
        eye_uv = np.zeros((len(self.v), 2))
        part = np.zeros(len(self.v))
        for (side, mid, r), g in zip(self.marks["eyes"], ("helper-l-eye", "helper-r-eye")):
            for t in triangles(self.src.groups[g]):
                p = self.v[t[:, 0]]
                if (p[:, 2] < mid[2] + r * 0.15).any():
                    continue
                tri = []
                for i in t[:, 0]:
                    d = (self.v[i] - mid) / r
                    # Both eyes share one round patch; the left one is mirrored so they match.
                    eye_uv[i], part[i] = (d[0], d[1]), 1
                    uvs.append(np.array([0.962 if side > 0 else 0.90, 0.045]) + d[:2] * 0.029)
                    tri.append([i, len(uvs) - 1])
                out.append(tri)
        if self.spec.get("zombie"):
            for g in ("helper-upper-teeth", "helper-lower-teeth"):
                t = triangles(self.src.groups[g])
                idx = np.unique(t[..., 0])
                part[idx] = -1
                mid = self.v[idx].mean(0)
                self.v[idx] = mid + (self.v[idx] - mid) * [0.86, 1, 0.92] - [0, 0, 0.003]
                out += t.tolist()
        return np.array(out), np.array(uvs), eye_uv, part


def new_mesh(name, v, tris, uv, groups):
    """tris: (n, 3, 2) of (vertex, uv) indices. groups: bone -> weight per vertex."""
    used, inv = np.unique(tris[..., 0], return_inverse=True)
    me = bpy.data.meshes.new(name)
    me.from_pydata(to_blender(v[used]).tolist(), [], inv.reshape(-1, 3).tolist())
    layer = me.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", uv[tris[..., 1]].reshape(-1))
    me.polygons.foreach_set("use_smooth", np.ones(len(tris), bool))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for b, w in groups.items():
        vals = w[used]
        g = ob.vertex_groups.new(name=b)
        for i in np.nonzero(vals > 0.01)[0]:
            g.add([int(i)], float(vals[i]), "REPLACE")
    return ob


def material(name, rgb, two_sided, folder):
    path = folder / f"{name}.png"          # the game names it <character>_<this>
    Image.fromarray(rgb).save(path)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = not two_sided
    nodes = mat.node_tree.nodes
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(path))
    tex.image.pack()
    shader = nodes["Principled BSDF"]
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.85
    shader.inputs["Specular IOR Level"].default_value = 0.2
    return mat


def armature(fig):
    data = bpy.data.armatures.new(fig.name + "_skeleton")
    rig = bpy.data.objects.new(fig.name, data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for b, d in fig.bones.items():
        e = data.edit_bones.new(b)
        e.head, e.tail = to_blender(d["head"]), to_blender(d["tail"])
        if (e.tail - e.head).length < 0.005:
            e.tail = e.head + Vector((0, 0, 0.05))
        e.roll = d["roll"]
    for b, d in fig.bones.items():
        if d["parent"]:
            data.edit_bones[b].parent = data.edit_bones[d["parent"]]
    # Where a gun is held, and the magazine in it. Their axes are the game's: right, up, back.
    axes, at = moves.Body(fig.bones).weapon_rest()
    for b, up in (("weapon_r", "hand_r"), ("magazine", "weapon_r")):
        e = data.edit_bones.new(b)
        e.head, e.tail = (0, 0, 0), (0, 0.05, 0)
        m = Matrix((TO_B @ axes @ np.diag([-1.0, 1.0, -1.0])).tolist()).to_4x4()
        m.translation = to_blender(at)
        e.matrix = m
        e.parent = data.edit_bones[up]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def bind(ob, rig):
    ob.parent = rig
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = rig


def animate(fig, rig):
    body = moves.Body(fig.bones)
    rest = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    rig.animation_data_create()
    report = {}
    for name, (f, seconds, loops) in moves.MOVES[fig.spec["moves"]].items():
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        rig.animation_data.action = act
        frames = round(seconds * FPS)
        last = {}
        low = []
        for k in range(frames + 1):
            pose = f((k % frames if loops else k) / frames)
            D, hips = body.solve(pose)
            if name in moves.DOWN:       # let the trunk and legs down on the ground, then place the hands
                pose.hips = pose.hips - np.array([0, lowest(fig, body, D, hips, not pose.reach), 0]) / body.leg
                D, hips = body.solve(pose)
            low.append(lowest(fig, body, D, hips))
            for b in body.order:
                up = body.parent[b]
                local = D[b] if not up else D[up].T @ D[b]
                q = (rest[b].inverted() @ Matrix((TO_B @ local @ TO_B.T).tolist()) @ rest[b]).to_quaternion()
                if b in last and last[b].dot(q) < 0:
                    q.negate()
                last[b] = q
                pb = rig.pose.bones[b]
                pb.rotation_quaternion = q
                pb.keyframe_insert("rotation_quaternion", frame=k)
                if b == "pelvis":
                    pb.location = rest[b].inverted() @ Vector((TO_B @ hips).tolist())
                    pb.keyframe_insert("location", frame=k)
            if pose.gun:
                (l, u, fwd), R = body.magazine(pose.gun)
                mag = rig.pose.bones["magazine"]
                game = np.diag([-1.0, 1.0, -1.0])
                q = Matrix((game @ R @ game).tolist()).to_quaternion()
                if "magazine" in last and last["magazine"].dot(q) < 0:
                    q.negate()
                last["magazine"] = mag.rotation_quaternion = q
                mag.keyframe_insert("rotation_quaternion", frame=k)
                mag.location = (-l, u, -fwd)
                mag.keyframe_insert("location", frame=k)
        report[name] = (round(min(low), 3), round(max(low), 3))
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, act)
        strip.name = name
        track.mute = True
        rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    rig.pose.bones["magazine"].location = (0, 0, 0)
    if getattr(body, "short", 0) > 0:
        print(fig.name, "arms too short for the gun by %.3f m" % body.short)
    if hasattr(body, "wrist_bend"):
        print(fig.name, "axe: wrists bend up to %.0f degrees" % body.wrist_bend)
    print(fig.name, "lowest point of each move (m):", report)


def lowest(fig, body, D, hips, arms=True):
    """Height of the lowest vertex in a pose, to check that feet meet the ground."""
    if not hasattr(fig, "probe"):
        fig.probe = np.arange(0, BODY, 3)
    v = fig.v[fig.probe]
    y = np.zeros(len(v))
    pos = {}
    for b in body.order:
        up = body.parent[b]
        pos[b] = body.head[b].copy() if not up else pos[up] + D[up] @ (body.head[b] - body.head[up])
        if b == "pelvis":
            pos[b] = pos[b] + hips
        w = fig.w[b][fig.probe]
        m = w > 0.01
        if m.any():
            y[m] += w[m] * (pos[b][1] + (v[m] - body.head[b]) @ D[b][1])
    return y.min() if arms else y[fig.arm[fig.probe] < 0.3].min()


def build(src, name, spec, out, blend, tmp):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    tmp = tmp / name
    tmp.mkdir(exist_ok=True)
    fig = Figure(src, name, spec)
    n, ao, curve = fig.shade()
    extra, uv, eye_uv, part = fig.parts()
    allt = np.concatenate([fig.tris, extra])
    fields = {"p": fig.v, "n": n, "ao": ao, "curve": curve, "arm": fig.arm, "arm_t": fig.arm_t, "head": fig.headw, "eye_uv": eye_uv, "part": part}
    canvas = paint.Canvas(uv[allt[..., 1]], allt[..., 0], fields)
    picture = paint.paint(canvas, spec, fig.marks, src.root / "textures")
    if "texture" in spec:
        picture = np.asarray(Image.fromarray(picture).resize((spec["texture"],) * 2, Image.LANCZOS))
    skin = material("skin", picture, False, tmp)

    # Fewer triangles, keeping more of them in the face and hands.
    groups = {b: w for b, w in fig.w.items() if w.max() > 0.01}
    body = new_mesh(name + "_body", fig.v, fig.tris, uv, groups)
    face = fig.w["head"] * np.clip((fig.v[:, 2] - fig.marks["ear"][2]) / 0.05, 0, 1)
    hands = np.clip(fig.arm_t - 1.95, 0, 0.1) * 10 * (fig.arm > 0.5)
    fine = spec.get("face_detail", 1.0)
    busy = np.clip(1.0 - 0.42 * fine * fig.w["head"] - 0.40 * fine * face - 0.45 * hands, 0.02, 1)
    # Leave the texture's seams alone, or triangles would reach across them.
    pairs = np.unique(fig.tris.reshape(-1, 2), axis=0)
    on_seam = np.bincount(pairs[:, 0], minlength=len(busy)) > 1
    busy = np.where(on_seam, np.minimum(busy, 0.08), busy)
    used = np.unique(fig.tris[..., 0])
    g = body.vertex_groups.new(name="_thin")
    for i, k in enumerate(used):
        g.add([i], float(busy[k]), "REPLACE")
    dec = body.modifiers.new("Decimate", "DECIMATE")
    dec.ratio = spec.get("triangles", TRIANGLES) / len(fig.tris)
    dec.vertex_group = "_thin"
    dec.vertex_group_factor = 1.0
    dec.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.modifier_apply(modifier="Decimate")
    body.vertex_groups.remove(body.vertex_groups["_thin"])
    body.data.materials.append(skin)

    solid = {"head": np.ones(len(fig.v))}
    bits = new_mesh(name + "_bits", fig.v, extra, uv, solid)
    bits.data.materials.append(skin)
    bpy.ops.object.select_all(action="DESELECT")
    bits.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    meshes = [body]

    if "style" in spec:
        p, quads, huv = hair.drape(fig.ray, fig.marks, spec["style"], spec["seed"])
        t = triangles(np.stack([quads, quads], -1))
        neck = fig.marks["neck"][1]
        low = np.clip((neck + 0.09 - p[:, 1]) / 0.12, 0, 1)
        mesh = new_mesh(name + "_hair", p, t, huv, {"head": 1 - 0.75 * low, "neck_01": 0.35 * low, "spine_03": 0.40 * low})
        mesh.data.materials.append(material("hair", hair.strands(spec["hair"], spec["seed"]), True, tmp))
        meshes.append(mesh)

    rig = armature(fig)
    for m in meshes:
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = m
        m.select_set(True)
        bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
        bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
        bind(m, rig)
    animate(fig, rig)
    print(name, "height %.2f m," % fig.marks["tall"], {m.name: len(m.data.polygons) for m in meshes}, "triangles,", len(rig.data.bones), "bones")
    if blend:
        bpy.ops.wm.save_as_mainfile(filepath=str(blend / f"{name}.blend"), compress=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out / f"{name}.glb"), export_format="GLB", export_yup=True, export_apply=False,
        export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=True,
        export_image_format="JPEG", export_jpeg_quality=92, export_influence_nb=4, export_def_bones=False)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--source", required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", default="")
    ap.add_argument("--blend", type=Path)
    ap.add_argument("--tmp", type=Path, default=Path("/tmp/characters"))
    a = ap.parse_args()
    for d in (a.out, a.blend, a.tmp):
        if d:
            d.mkdir(parents=True, exist_ok=True)
    src = Source(a.source)
    for name, spec in CHARACTERS.items():
        if not a.only or name in a.only.split(","):
            build(src, name, spec, a.out.resolve(), a.blend and a.blend.resolve(), a.tmp.resolve())


if __name__ == "__main__":
    main()
