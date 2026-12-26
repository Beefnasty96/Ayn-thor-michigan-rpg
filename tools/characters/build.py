"""Builds the player and zombie models: shape, texture, skeleton and starter animations.

    pip install -r tools/characters/requirements.txt     # bpy is Blender as a Python module
    python3 tools/characters/build.py --out game/characters [--only man,zombie_man] [--blend DIR]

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
from body import Base, bones_of  # noqa: E402
from looks import CHARACTERS  # noqa: E402

SOURCE = Path(__file__).parent / "source" / "low_poly_basic_male.glb"
FPS = 30
TO_B = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)     # the source's axes to Blender's
ARM_BONES = ("upperarm", "lowerarm", "hand", "thumb", "middle")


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
    """One character: the base body in its own proportions. `v` is its skin, `base.v` the same corners before."""

    def __init__(self, name, spec):
        self.name, self.spec = name, spec
        self.base = base = Base(SOURCE)
        self.tris, self.w = base.tris, base.w
        self.v, joints = base.reshape(spec["shape"])
        self.all_bones = bones_of(joints)            # with the fingers that only moves.py needs
        self.bones = {b: d for b, d in self.all_bones.items() if not d.get("ghost")}
        self.arm = sum(w for b, w in self.w.items() if b.split("_")[0] in ARM_BONES)
        self.tree = BVHTree.FromPolygons(base.v.tolist(), self.tris.tolist())
        self.own_tree = BVHTree.FromPolygons(self.v.tolist(), self.tris.tolist())

    def along_arms(self):
        """0 at the shoulder, 1 at the elbow, 2 at the wrist, on the base body."""
        v, J = self.base.v, self.base.joints
        out = np.zeros(len(v))
        for s in "lr":
            a, b, c = (J[f"{k}_{s}"] for k in ("upperarm", "lowerarm", "hand"))
            t1, t2 = ((v - a) @ (b - a)) / ((b - a) @ (b - a)), 1 + ((v - b) @ (c - b)) / ((c - b) @ (c - b))
            t = np.where(t2 > 1, np.maximum(t2, np.minimum(t1, 1)), np.minimum(t1, 1))
            side = np.sign(v[:, 0]) == np.sign(a[0])
            out[side] = t[side]
        return out * np.clip(self.arm * 3, 0, 1)

    def normals(self, v):
        n = np.cross(v[self.tris[:, 1]] - v[self.tris[:, 0]], v[self.tris[:, 2]] - v[self.tris[:, 0]])
        out = np.zeros_like(v)
        for k in range(3):
            np.add.at(out, self.tris[:, k], n)
        return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)

    def ray(self, origin, d, first=False):
        """From inside the base body outward: how far to the first skin met, or to the last within reach."""
        o, far = Vector(origin), None
        hit = self.tree.ray_cast(o, Vector(d), 0.30)
        if first and hit[0] is not None:
            return hit[3]
        while hit[0] is not None:
            far = (hit[0] - Vector(origin)).length
            hit = self.tree.ray_cast(hit[0] + Vector(d) * 1e-4, Vector(d), 0.30 - far)
        return far

    def shade(self):
        """How much of the sky each corner sees."""
        n = self.normals(self.v)
        rng = np.random.default_rng(1)
        dirs = rng.normal(size=(160, 3))
        dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
        dirs[:, 1] += 0.25
        dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
        ao = np.ones(len(self.v))
        for i in range(len(self.v)):
            o = Vector(self.v[i] + n[i] * 0.004)
            f = dirs @ n[i]
            seen = tot = 0.0
            for d, c in zip(dirs, f):
                if c > 0.05:
                    tot += c
                    h = self.own_tree.ray_cast(o, Vector(d), 0.35)
                    seen += c * (1.0 if h[0] is None else min(h[3] / 0.35, 1) * 0.7)
            ao[i] = seen / tot
        return n, ao


def new_mesh(name, v, tris, uv, groups):
    """tris: (n, 3). uv: (n, 3, 2). groups: bone -> weight per vertex."""
    me = bpy.data.meshes.new(name)
    me.from_pydata(to_blender(v).tolist(), [], tris.tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.reshape(-1))
    me.polygons.foreach_set("use_smooth", np.ones(len(tris), bool))      # the game makes the facets, see character.gdshader
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for b, w in groups.items():
        g = ob.vertex_groups.new(name=b)
        for i in np.nonzero(w > 0.01)[0]:
            g.add([int(i)], float(w[i]), "REPLACE")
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
    axes, at = moves.Body(fig.all_bones).weapon_rest()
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
    body = moves.Body(fig.all_bones, fig.spec.get("arms_out", 0))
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
                if b not in fig.bones:
                    continue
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
    v = fig.v
    y = np.zeros(len(v))
    pos = {}
    for b in body.order:
        up = body.parent[b]
        pos[b] = body.head[b].copy() if not up else pos[up] + D[up] @ (body.head[b] - body.head[up])
        if b == "pelvis":
            pos[b] = pos[b] + hips
        if b not in fig.w:
            continue
        w = fig.w[b]
        m = w > 0.01
        if m.any():
            y[m] += w[m] * (pos[b][1] + (v[m] - body.head[b]) @ D[b][1])
    return y.min() if arms else y[fig.arm < 0.3].min()


def build(name, spec, out, blend, tmp):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    tmp = tmp / name
    tmp.mkdir(exist_ok=True)
    fig = Figure(name, spec)
    n, ao = fig.shade()
    fields = {"p": fig.base.v, "n": n, "ao": ao, "arm": fig.arm, "arm_t": fig.along_arms(), "head": fig.w["head"] + 0.3 * fig.w["neck_01"]}
    # Painted at twice the size and scaled down, which smooths every edge.
    size = spec["texture"]
    picture = paint.paint(paint.Canvas(fig.base.uv, fig.tris, fields, size * 2), spec)
    picture = np.asarray(Image.fromarray(picture).resize((size, size), Image.BOX))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    body = new_mesh(name + "_body", fig.v, fig.tris, fig.base.uv, {b: w for b, w in fig.w.items() if w.max() > 0.01})
    body.data.materials.append(material("skin", picture, False, tmp))
    meshes = [body]
    if "style" in spec:
        p, quads, uv = hair.drape(fig.ray, paint.BODY, spec["style"], spec["seed"])
        t = triangles(quads)
        low = np.clip((paint.BODY["neck"][1] + 0.09 - p[:, 1]) / 0.12, 0, 1)
        used, t2 = np.unique(t, return_inverse=True)
        w = {"head": 1 - 0.75 * low[used], "neck_01": 0.35 * low[used], "spine_03": 0.40 * low[used]}
        v, _ = fig.base.reshape(spec["shape"], p[used], w)
        mesh = new_mesh(name + "_hair", v, t2.reshape(-1, 3), uv[t], w)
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
    print(name, "height %.2f m," % fig.v[:, 1].max(), {m.name: len(m.data.polygons) for m in meshes}, "triangles,", len(rig.data.bones), "bones")
    if blend:
        for smooth in (False, True):
            for m in meshes:
                m.data.polygons.foreach_set("use_smooth", np.full(len(m.data.polygons), smooth))
            if not smooth:
                bpy.ops.wm.save_as_mainfile(filepath=str(blend / f"{name}.blend"), compress=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out / f"{name}.glb"), export_format="GLB", export_yup=True, export_apply=False,
        export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=True,
        export_image_format="JPEG", export_jpeg_quality=92, export_influence_nb=4, export_def_bones=False)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", default="")
    ap.add_argument("--blend", type=Path)
    ap.add_argument("--tmp", type=Path, default=Path("/tmp/characters"))
    a = ap.parse_args()
    for d in (a.out, a.blend, a.tmp):
        if d:
            d.mkdir(parents=True, exist_ok=True)
    for name, spec in CHARACTERS.items():
        if not a.only or name in a.only.split(","):
            build(name, spec, a.out.resolve(), a.blend and a.blend.resolve(), a.tmp.resolve())


if __name__ == "__main__":
    main()
