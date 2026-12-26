"""The body everyone is made of: "Low poly basic male" by adhamasalah (CC BY 4.0, see ATTRIBUTION.md).

The source is 15 loose parts with no skeleton. Here they become one closed skin with bones, weights and
a place in the texture, and that one body is reshaped into each character."""
import heapq
import json
import struct

import bmesh
import bpy
import numpy as np

SCALE = 0.3033                                          # to 1.78 m
ORIGIN = np.array([-25.4938, -2.7351, -5.20 / SCALE])   # between the feet, in the file's units
# The file's parts in order. R is the character's right, at negative x.
PARTS = ["torso", "leg_r", "leg_r", "foot_r", "leg_l", "leg_l", "foot_l", "torso", "arm_r", "arm_r", "hand_r", "arm_l", "arm_l", "hand_l", "head"]

# Joints of the left side and the middle, meters: x to its left, y up, z forward.
JOINTS = {
    "pelvis": (0, 0.950, -0.010), "spine_01": (0, 1.030, -0.012), "spine_02": (0, 1.130, -0.016), "spine_03": (0, 1.250, -0.030),
    "neck_01": (0, 1.470, -0.045), "head": (0, 1.565, -0.030), "crown": (0, 1.780, -0.010),
    "clavicle": (0.030, 1.430, -0.040), "upperarm": (0.205, 1.395, -0.045), "lowerarm": (0.281, 1.105, -0.040), "hand": (0.320, 0.805, -0.030),
    "middle_01": (0.343, 0.725, -0.022), "middle_02": (0.344, 0.690, -0.022), "middle_03": (0.336, 0.655, -0.022), "middle_tip": (0.325, 0.604, -0.022),
    "thumb_01": (0.305, 0.770, -0.005), "thumb_02": (0.292, 0.742, 0.022), "thumb_03": (0.279, 0.726, 0.034), "thumb_tip": (0.265, 0.708, 0.046),
    "thigh": (0.100, 0.910, -0.010), "calf": (0.100, 0.490, -0.030), "foot": (0.103, 0.085, -0.047), "ball": (0.100, 0.020, 0.130), "toe": (0.100, 0.015, 0.200),
}
# bone: (parent, where it ends, roll on the left side)
BONES = {
    "Root": ("", "", 0), "pelvis": ("Root", "spine_01", 0), "spine_01": ("pelvis", "spine_02", 0), "spine_02": ("spine_01", "spine_03", 0),
    "spine_03": ("spine_02", "neck_01", 0), "neck_01": ("spine_03", "head", 0), "head": ("neck_01", "crown", 0),
}
SIDES = {
    "clavicle": ("spine_03", "upperarm", 1.66), "upperarm": ("clavicle", "lowerarm", 2.37), "lowerarm": ("upperarm", "hand", 2.30), "hand": ("lowerarm", "middle_01", -2.80),
    "middle_01": ("hand", "middle_02", -1.38), "middle_02": ("middle_01", "middle_03", -1.14), "middle_03": ("middle_02", "middle_tip", -0.93),
    "thumb_01": ("hand", "thumb_02", 2.50), "thumb_02": ("thumb_01", "thumb_03", 1.66), "thumb_03": ("thumb_02", "thumb_tip", 0.88),
    "thigh": ("pelvis", "calf", -0.57), "calf": ("thigh", "foot", -0.09), "foot": ("calf", "ball", -0.09), "ball": ("foot", "toe", -1.80),
}
# The hand is a mitten: its four fingers are one piece that the middle finger's bones move. The others only
# exist here, for working out how a hand lies around a grip (moves.py).
GHOSTS = {"index": 0.031, "ring": -0.020, "pinky": -0.040}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bones_of(joints):
    """{bone: parent, head, tail, roll} from the joints of both sides ("upperarm_l", ...)."""
    out = {}
    for b, (up, end, roll) in BONES.items():
        head = np.zeros(3) if b == "Root" else joints[b]
        out[b] = {"parent": up, "head": head, "tail": joints[end] if end else np.array([0, 0.1, 0]), "roll": roll}
    for s, sign in (("l", 1), ("r", -1)):
        for b, (up, end, roll) in SIDES.items():
            up = up if up in BONES else f"{up}_{s}"
            out[f"{b}_{s}"] = {"parent": up, "head": joints[f"{b}_{s}"], "tail": joints[f"{end}_{s}"], "roll": roll * sign}
        for f, z in GHOSTS.items():
            size = joints[f"wide_{s}"]
            for n in (1, 2, 3):
                like = out[f"middle_0{n}_{s}"]
                move = np.array([0, 0, z * size])
                out[f"{f}_0{n}_{s}"] = {"parent": like["parent"].replace("middle", f), "head": like["head"] + move, "tail": like["tail"] + move, "roll": 0, "ghost": True}
    return out


class Base:
    """The body as it comes: v (n, 3), tris (m, 3), uv (m, 3, 2), part (m) and w {bone: weight of every vertex}."""

    def __init__(self, path):
        self.joints = {}
        for j, p in JOINTS.items():
            if j in BONES or j == "crown":
                self.joints[j] = np.array(p, float)
            else:
                self.joints[j + "_l"], self.joints[j + "_r"] = np.array(p, float), np.array(p, float) * [-1, 1, 1]
        self.joints["wide_l"] = self.joints["wide_r"] = 1.0
        bm = self._one_skin(path)
        self._unwrap(bm)
        self.w = self._weights()

    # ---------------------------------------------------------------- shape

    def _one_skin(self, path):
        """Joins the parts. What was hidden inside, where they overlap, is gone afterward."""
        whole = None
        for i, (p, t) in enumerate(_meshes(path)):
            v, back = np.unique(np.round((p - ORIGIN) * SCALE, 4), axis=0, return_inverse=True)
            t = back.ravel()[t]
            t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
            me = bpy.data.meshes.new(f"part_{i}")
            me.from_pydata(v.tolist(), [], t.tolist())
            me.materials.append(bpy.data.materials.new(f"part_{i}"))
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
            bmesh.ops.triangulate(bm, faces=bm.faces)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new(f"part_{i}", me)
            bpy.context.scene.collection.objects.link(ob)
            if whole is None:
                whole = ob
                bpy.context.view_layer.objects.active = ob
                continue
            m = whole.modifiers.new("join", "BOOLEAN")
            m.operation, m.object, m.solver, m.material_mode = "UNION", ob, "MANIFOLD", "TRANSFER"
            bpy.ops.object.modifier_apply(modifier="join")
        bm = bmesh.new()
        bm.from_mesh(whole.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.001)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        assert all(e.is_manifold for e in bm.edges), "the skin has holes"
        for t in (bm.verts, bm.edges, bm.faces):
            t.ensure_lookup_table()
            t.index_update()
        self.v = np.array([v.co for v in bm.verts])
        self.tris = np.array([[v.index for v in f.verts] for f in bm.faces])
        self.part = np.array([PARTS[f.material_index] for f in bm.faces])
        return bm

    # ---------------------------------------------------------------- texture

    def _unwrap(self, bm):
        """Cuts the skin like cloth: front and back of the trunk, and tubes slit where nobody looks."""
        seams = set()
        for e in bm.edges:
            a, b = (self.part[f.index] for f in e.link_faces)
            if a != b:
                seams.add(e)
        lines = [("head", [(0, 1.47, -0.12), (0, 1.60, -0.13), (0, 1.77, -0.06)])]
        for s in (1, -1):
            n = "l" if s > 0 else "r"
            at = lambda *p: [(x * s, y, z) for x, y, z in p]
            lines += [
                (f"leg_{n}", at((0.05, 0.80, -0.08), (0.07, 0.49, -0.08), (0.09, 0.08, -0.08))),
                (f"foot_{n}", at((0.10, 0.10, -0.10), (0.10, 0.0, -0.08), (0.10, 0.0, 0.18))),
                (f"arm_{n}", at((0.17, 1.27, -0.08), (0.25, 1.10, -0.08), (0.30, 0.82, -0.06))),
                (f"hand_{n}", at((0.32, 0.81, -0.06), (0.335, 0.72, -0.07), (0.33, 0.61, -0.06))),
                ("torso", at((0.06, 1.47, -0.04), (0.19, 1.44, -0.05))),
                ("torso", at((0.17, 1.28, -0.04), (0.14, 1.10, -0.03), (0.16, 0.97, -0.02))),
            ]
        lines.append(("torso", [(-0.04, 0.83, -0.03), (0.04, 0.83, -0.03)]))
        for part, line in lines:
            seams |= self._path(bm, part, np.array(line, float))
        for e in bm.edges:
            e.seam = e in seams
        me = bpy.data.meshes.new("skin")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("skin", me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        me.uv_layers.new(name="UVMap")
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", iterations=60, margin=0.0)
        bpy.ops.uv.average_islands_scale()
        bpy.ops.object.mode_set(mode="OBJECT")
        uv = np.zeros(len(me.loops) * 2)
        me.uv_layers[0].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 3, 2)
        head = self.part == "head"                      # faces are looked at most
        uv[head] = uv[head] * 1.7
        me.uv_layers[0].data.foreach_set("uv", uv.ravel())
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=0.006, shape_method="CONCAVE")
        bpy.ops.object.mode_set(mode="OBJECT")
        uv = np.zeros(len(me.loops) * 2)
        me.uv_layers[0].data.foreach_get("uv", uv)
        self.uv = uv.reshape(-1, 3, 2)

    def _path(self, bm, part, line):
        """The edges of `part` that follow a line best."""
        faces = np.nonzero(self.part == part)[0]
        mine = set(self.tris[faces].ravel().tolist())
        first = min(mine, key=lambda i: np.linalg.norm(self.v[i] - line[0]))
        last = min(mine, key=lambda i: np.linalg.norm(self.v[i] - line[-1]))

        def off(p):
            best = 9.0
            for a, b in zip(line, line[1:]):
                t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
                best = min(best, np.linalg.norm(p - a - (b - a) * t))
            return best

        cost, came, heap = {first: 0.0}, {}, [(0.0, first)]
        while heap:
            c, i = heapq.heappop(heap)
            if i == last:
                break
            if c > cost[i]:
                continue
            for e in bm.verts[i].link_edges:
                j = e.other_vert(bm.verts[i]).index
                if j not in mine:
                    continue
                d = c + e.calc_length() * (1 + (off((self.v[i] + self.v[j]) / 2) / 0.02) ** 2)
                if d < cost.get(j, 1e9):
                    cost[j], came[j] = d, (i, e)
                    heapq.heappush(heap, (d, j))
        out = set()
        while last != first:
            last, e = came[last]
            out.add(e)
        return out

    # ---------------------------------------------------------------- bones

    def _weights(self):
        v, J = self.v, self.joints
        w = {b: np.zeros(len(v)) for b in bones_of(J) if b[:-5] not in GHOSTS}
        of = {p: np.zeros(len(v), bool) for p in set(PARTS)}
        for k in range(3):
            for p in of:
                of[p][self.tris[self.part == p, k]] = True

        def past(joint, direction, zone):
            """0 before the joint, 1 past it, blended over `zone` meters to each side."""
            d = np.array(direction, float)
            return smooth(-zone, zone, (v - J[joint]) @ (d / np.linalg.norm(d)))

        # The trunk, from the bottom up.
        up = [past(b, (0, 1, 0), z) for b, z in (("spine_01", 0.05), ("spine_02", 0.05), ("spine_03", 0.06))]
        neck = past("neck_01", (0, 1, 0.25), 0.045)
        head = past("head", (0, 0.8, 0.6), 0.035)
        neck, head = np.where(of["head"], neck, 0), np.where(of["head"], head, 0)
        trunk = {"pelvis": 1 - up[0], "spine_01": up[0] * (1 - up[1]), "spine_02": up[1] * (1 - up[2]), "spine_03": up[2] * (1 - neck),
                 "neck_01": neck * (1 - head), "head": neck * head}
        rest = np.ones(len(v))
        for s, sign in (("l", 1), ("r", -1)):
            x, y = v[:, 0] * sign, v[:, 1]
            mine = x > 0
            # Shoulder: the trunk's own corner goes along halfway, the arm all the way.
            corner = smooth(0.125, 0.225, x) * smooth(1.24, 1.34, y) * 0.75
            arm = np.where(of[f"arm_{s}"] | of[f"hand_{s}"], np.maximum(smooth(0.125, 0.225, x + (1.395 - y) * 0.45), corner), np.where(mine & of["torso"], corner, 0))
            elbow = past(f"lowerarm_{s}", (0.2 * sign, -1, 0), 0.050) * arm
            wrist = past(f"hand_{s}", (0.13 * sign, -1, 0), 0.028) * arm
            thumb = np.where(of[f"hand_{s}"], smooth(0.004, 0.020, (v - J[f"thumb_01_{s}"]) @ np.array([-0.35 * sign, -0.30, 0.89]) - 0.012), 0)
            # The slab of the fingers never belongs to the thumb: it lies farther out, and its tips lower.
            thumb = thumb * smooth(0.334, 0.318, x) * smooth(0.672, 0.690, y)
            f1 = past(f"middle_01_{s}", (0, -1, 0), 0.016) * wrist * (1 - thumb)
            f2 = past(f"middle_02_{s}", (0, -1, 0), 0.014) * f1
            f3 = past(f"middle_03_{s}", (-0.2 * sign, -1, 0), 0.014) * f2
            along = np.array([-0.5 * sign, -0.5, 0.7])
            t2 = past(f"thumb_02_{s}", along, 0.010) * thumb
            t3 = past(f"thumb_03_{s}", along, 0.008) * t2
            w[f"upperarm_{s}"], w[f"lowerarm_{s}"] = arm - elbow, elbow - wrist
            w[f"hand_{s}"] = wrist - f1 - thumb * wrist
            w[f"middle_01_{s}"], w[f"middle_02_{s}"], w[f"middle_03_{s}"] = f1 - f2, f2 - f3, f3
            w[f"thumb_01_{s}"], w[f"thumb_02_{s}"], w[f"thumb_03_{s}"] = (thumb - t2) * wrist, (t2 - t3) * wrist, t3 * wrist
            # The hip: the leg's top edge runs aslant, from the crotch up to the side.
            hip = past(f"thigh_{s}", (0.45 * sign, -1, 0), 0.075) * np.maximum(smooth(0.0, 0.045, x), smooth(0.84, 0.76, y))
            leg = np.where((of[f"leg_{s}"] | of[f"foot_{s}"] | of["torso"]) & mine & (y < 1.1) & ~of[f"arm_{s}"] & ~of[f"hand_{s}"], hip, 0)
            knee = past(f"calf_{s}", (0, -1, 0), 0.060) * leg
            ankle = past(f"foot_{s}", (0, -1, 0.55), 0.030) * knee
            toes = past(f"ball_{s}", (0, 0, 1), 0.030) * ankle
            w[f"thigh_{s}"], w[f"calf_{s}"], w[f"foot_{s}"], w[f"ball_{s}"] = leg - knee, knee - ankle, ankle - toes, toes
            # The collarbone takes some of the shoulder with it.
            rest = rest - arm - leg
            collar = np.where(of["torso"], smooth(0.05, 0.17, x) * smooth(1.28, 1.40, y), 0) * rest * 0.6
            w[f"clavicle_{s}"] = collar
            rest = rest - collar
        for b, x in trunk.items():
            w[b] = x * rest
        total = sum(w.values())
        assert abs(total - 1).max() < 1e-6 and min(x.min() for x in w.values()) > -1e-9
        return w

    # ---------------------------------------------------------------- everyone else

    def reshape(self, spec, points=None, weights=None):
        """The body with other proportions. `points` with `weights` are moved the same way, or else the skin itself.
        Returns the points and the new joints."""
        v = self.v if points is None else points
        w = self.w if weights is None else weights
        J, new = self.joints, {}
        ys, wide, deep = (np.array(c, float) for c in zip(*spec.get("trunk", [(0, 1, 1)])))
        axis = -0.02

        def trunk(p):
            p = np.atleast_2d(p)
            x, y, z = p.T
            fx, fz = np.interp(y, ys, wide), np.interp(y, ys, deep)
            out = np.stack([x * fx, y, axis + (z - axis) * fz], 1)
            front = smooth(-0.02, 0.06, z)
            if spec.get("bust"):
                d = ((np.abs(x) - 0.072) / 0.062) ** 2 + ((y - 1.235) / 0.062) ** 2
                out[:, 2] += spec["bust"] * np.exp(-d) * front
            if spec.get("belly"):
                d = (x / 0.15) ** 2 + ((y - 1.06) / 0.13) ** 2
                out[:, 2] += spec["belly"] * np.exp(-d) * front
            return out

        def limb(a, b, k, long, at):
            """Thicker or thinner about the line a-b, longer or shorter along it, starting at `at`."""
            d = (J[b] - J[a]) / np.linalg.norm(J[b] - J[a])
            M = np.eye(3) * k + np.outer(d, d) * (long - k)
            return lambda p: at + (np.atleast_2d(p) - J[a]) @ M.T

        maps = {b: trunk for b in ("Root", "pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r")}
        for b in ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l", "clavicle_r"):
            new[b] = trunk(J[b])[0]
        nk, hk = spec.get("neck", 1), spec.get("head", 1)
        maps["neck_01"] = limb("neck_01", "head", nk, spec.get("neck_long", 1), new["neck_01"])
        new["head"] = maps["neck_01"](J["head"])[0]
        maps["head"] = limb("head", "crown", hk, hk, new["head"])
        new["crown"] = maps["head"](J["crown"])[0]
        for s in "lr":
            arm, leg, al, ll = spec.get("arm", 1), spec.get("leg", 1), spec.get("arm_long", 1), spec.get("leg_long", 1)
            fore, shin, hand, foot = spec.get("forearm", arm), spec.get("shin", leg), spec.get("hand", 1), spec.get("foot", 1)
            new[f"upperarm_{s}"], new[f"thigh_{s}"] = trunk(J[f"upperarm_{s}"])[0], trunk(J[f"thigh_{s}"])[0]
            for a, b, k, long in (("upperarm", "lowerarm", arm, al), ("lowerarm", "hand", fore, al), ("hand", "middle_01", hand, hand),
                                  ("thigh", "calf", leg, ll), ("calf", "foot", shin, ll), ("foot", "ball", foot, foot)):
                a, b = f"{a}_{s}", f"{b}_{s}"
                maps[a] = limb(a, b, k, long, new[a])
                new[b] = maps[a](J[b])[0]
            for j in J:
                kind = j[:-2] if j.endswith(s) else ""
                if kind[:6] in ("middle", "thumb_"):
                    maps[j], new[j] = maps[f"hand_{s}"], maps[f"hand_{s}"](J[j])[0]
                if kind in ("ball", "toe"):
                    maps[j], new[j] = maps[f"foot_{s}"], maps[f"foot_{s}"](J[j])[0]
            new[f"wide_{s}"] = hand
        out = sum(w[b][:, None] * maps[b](v) for b in w)
        size = spec.get("size", 1.0)
        # Shorter or longer legs: the feet stay on the ground.
        ground = sum(self.w[b][:, None] * maps[b](self.v) for b in self.w)[:, 1].min()
        for j in new:
            new[j] = new[j] * size if "wide" in j else (new[j] - [0, ground, 0]) * size
        return (out - [0, ground, 0]) * size, new


def _meshes(path):
    """[(points, triangles)] of every part in the .glb."""
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j, data = json.loads(d[20:20 + n]), d[28 + n:]

    def get(i):
        a = j["accessors"][i]
        view = j["bufferViews"][a["bufferView"]]
        kind, k = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]], {"SCALAR": 1, "VEC3": 3}[a["type"]]
        step = view.get("byteStride") or np.dtype(kind).itemsize * k
        at = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.ndarray((a["count"], k), kind, data, at, (step, np.dtype(kind).itemsize))

    for m in j["meshes"]:
        p = m["primitives"][0]
        yield get(p["attributes"]["POSITION"]).astype(float), get(p["indices"]).reshape(-1, 3).astype(int)
