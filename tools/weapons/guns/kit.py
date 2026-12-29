"""Builds low poly gun parts out of flat faces, for the makers beside it.

Everything is in millimeters as (f, l, u): forward, to the shooter's left, up. There are no textures: every face has a color
of its own, and its edges are a little brighter, as if worn. What the shader needs to know besides sits in the texture
coordinates: x is what it is made of (METAL, POLYMER ...), y how rough it is.
"""
import traceback

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

# x of the texture coordinates. POLYMER takes the color of the gun's paint, GLOW shines in the dark, GLASS is see-through.
METAL, POLYMER, WOOD, GLOW, GLASS = 0.1, 0.3, 0.5, 0.7, 0.9

# name: (color as on the screen, material, roughness, how much brighter the edges are)
LOOKS = {
    "steel": ((0.250, 0.258, 0.282), METAL, 0.46, 1.65),       # blued or nitrided
    "black": ((0.205, 0.208, 0.220), METAL, 0.62, 1.70),       # anodized aluminum
    "soft": ((0.160, 0.163, 0.172), METAL, 0.78, 1.6),         # parkerized, matte
    "bright": ((0.600, 0.600, 0.590), METAL, 0.32, 1.2),
    "gray": ((0.390, 0.395, 0.400), METAL, 0.50, 1.35),        # magazine bodies
    "dark": ((0.040, 0.040, 0.044), METAL, 0.95, 1.0),         # holes
    "polymer": ((0.200, 0.198, 0.196), POLYMER, 0.80, 1.45),
    "rubber": ((0.155, 0.153, 0.152), POLYMER, 0.95, 1.3),
    "smoke": ((0.250, 0.250, 0.245), METAL, 0.55, 1.3),        # see-through magazines, nearly
    "birch": ((0.545, 0.335, 0.180), WOOD, 0.62, 1.22),
    "brass": ((0.800, 0.610, 0.270), METAL, 0.32, 1.15),
    "copper": ((0.720, 0.420, 0.270), METAL, 0.36, 1.15),
    "lead": ((0.420, 0.420, 0.430), METAL, 0.60, 1.1),
    "white": ((0.900, 0.900, 0.860), METAL, 0.70, 1.0),
    "red": ((0.700, 0.120, 0.090), METAL, 0.60, 1.0),
    "tritium": ((0.450, 1.000, 0.600), GLOW, 0.70, 1.0),
    "fiber": ((1.000, 0.300, 0.150), GLOW, 0.70, 1.0),
    "lens": ((0.230, 0.300, 0.420), METAL, 0.10, 1.0),
    "window": ((0.300, 0.340, 0.420), GLASS, 0.10, 1.0),        # left out: the game puts a pane with a red dot there
    "bulb": ((0.880, 0.900, 0.860), METAL, 0.25, 1.0),
    "walnut": ((0.370, 0.205, 0.115), WOOD, 0.55, 1.25),
    "checker": ((0.265, 0.150, 0.088), WOOD, 0.90, 1.1),       # checkering cut into walnut
    "tan": ((0.520, 0.440, 0.300), POLYMER, 0.80, 1.2),       # (only on followers; out of sight when painted)
    "pad": ((0.330, 0.105, 0.075), POLYMER, 0.95, 1.15),       # the red-brown rubber of old recoil pads: not painted over
}
NAMES = list(LOOKS)


def arc(cf, cu, r, a0, a1, n):
    return [(cf + r * np.cos(np.radians(a)), cu + r * np.sin(np.radians(a))) for a in np.linspace(a0, a1, n)]


def ring(r, n, turn=0.0, ry=None):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + np.radians(turn)
    return [(r * np.cos(t), (ry or r) * np.sin(t)) for t in a]


def oval(rl, ru, n=12, u=0.0, l=0.0, turn=None):
    """A cross-section (l, u): an ellipse with n corners."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + (np.pi / n if turn is None else np.radians(turn))
    return [(l + rl * np.cos(t), u + ru * np.sin(t)) for t in a]


def bend(straight, long, angle, steps=6):
    """The middle line of a magazine that goes straight down and then bends forward: [(forward, down, lean in radians)] from
    the top to `long`. A point x in front of the line at a station is at (forward + x cos, -down + x sin)."""
    out = [(0.0, 0.0, 0.0)]
    if long <= straight or angle == 0:
        return out + [(0.0, float(long), 0.0)]
    out.append((0.0, float(straight), 0.0))
    r = (long - straight) / np.radians(angle)
    for k in range(1, steps + 1):
        t = np.radians(angle) * k / steps
        out.append((r * (1 - np.cos(t)), straight + r * np.sin(t), t))
    return out


def rounded(w, h, c, l=0.0, u=0.0):
    """A cross-section (l, u): a box w wide and h high with corners cut off by c."""
    w, h = w / 2, h / 2
    return [(l + x, u + y) for x, y in ((w - c, -h), (w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c), (-w + c, -h))]


class Part:
    """One mesh. Every solid is beveled by itself, so that later ones can stand on it."""

    def __init__(self):
        self.bm = bmesh.new()
        self.look = self.bm.faces.layers.int.new("look")
        self.edge = self.bm.faces.layers.float.new("edge")

    # ------------------------------------------------------------ solids

    def rings(self, rings, look, bevel=0.0, cuts=(), sharp=28.0):
        """A solid through rings of points, all with the same number of corners."""
        bm = bmesh.new()
        rows = [[bm.verts.new(p) for p in r] for r in rings]
        n = len(rows[0])
        for a, b in zip(rows, rows[1:]):
            for i in range(n):
                bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(rows[0][::-1])
        bm.faces.new(rows[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if cuts:
            bm = self._cut(bm, cuts)
        if bevel:
            edges = [e for e in bm.edges if len(e.link_faces) == 2 and np.degrees(e.calc_face_angle(0)) > sharp]
            was = set(bm.faces)
            new = bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
            worn = set(new["faces"])
        else:
            worn = set()
        self._take(bm, look, worn)
        return self

    def _cut(self, bm, cuts):
        """Takes the solids of other parts out of it."""
        ob = _object("a", bm)
        for c in cuts:
            tool = _object("b", c.bm)
            m = ob.modifiers.new("cut", "BOOLEAN")
            m.object, m.solver = tool, "EXACT"
            _apply(ob)
            _gone(tool)
        out = bmesh.new()
        out.from_mesh(ob.data)
        _gone(ob)
        # The knife leaves needless corners in straight edges, which bevels stumble over.
        bmesh.ops.remove_doubles(out, verts=out.verts, dist=0.01)
        straight = []
        for v in out.verts:
            if len(v.link_edges) == 2:
                a, b = (e.other_vert(v).co - v.co for e in v.link_edges)
                if a.length < 1e-6 or b.length < 1e-6 or a.angle(b) > np.radians(179):
                    straight.append(v)
        bmesh.ops.dissolve_verts(out, verts=straight)
        return out

    def _take(self, bm, look, worn):
        # A face that crosses itself (an outline with a corner smaller than its bevel) has more area once it is cut in triangles.
        flat = bm.copy()
        flat.normal_update()
        whole = sum(f.calc_area() for f in flat.faces)
        bmesh.ops.triangulate(flat, faces=flat.faces)
        more = sum(f.calc_area() for f in flat.faces) - whole
        flat.free()
        if more > 1.0 + whole * 0.002:
            where = traceback.extract_stack()
            print("crossed face: %.0f mm2 too much, from %s" % (more, [f"{w.name}:{w.lineno}" for w in where if "kit.py" not in w.filename][-1]))
        at = {}
        for f in bm.faces:
            vs = []
            for v in f.verts:
                if v not in at:
                    at[v] = self.bm.verts.new(v.co)
                vs.append(at[v])
            try:
                g = self.bm.faces.new(vs)
            except ValueError:
                continue
            g[self.look] = NAMES.index(look)
            g[self.edge] = 1.0 if f in worn else 0.0
        bm.free()

    def plate(self, outline, l0, l1, look, bevel=0.0, cuts=()):
        """A side outline [(f, u)] from l0 to l1 across."""
        return self.rings([[(f, l, u) for f, u in outline] for l in (l0, l1)], look, bevel, cuts)

    def slab(self, outline, w, look, bevel=0.0, cuts=(), l=0.0):
        """The same, w wide in the middle."""
        return self.plate(outline, l - w / 2, l + w / 2, look, bevel, cuts)

    def hoop(self, outer, inner, l0, l1, look, bevel=0.0, axis="l"):
        """A plate with a hole in it: two side outlines with as many corners. axis "f": outlines (l, u) from f = l0 to l1."""
        bm = bmesh.new()
        to = (lambda p, w: (p[0], w, p[1])) if axis == "l" else (lambda p, w: (w, p[0], p[1]))
        v = [[[bm.verts.new(to(p, w)) for p in o] for o in (outer, inner)] for w in (l0, l1)]
        n = len(outer)
        for i in range(n):
            j = (i + 1) % n
            for a, b in ((v[0][0], v[0][1]), (v[1][0], v[1][1]), (v[0][0], v[1][0]), (v[0][1], v[1][1])):
                bm.faces.new((a[i], a[j], b[j], b[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        worn = set()
        if bevel:
            edges = [e for e in bm.edges if np.degrees(e.calc_face_angle(0)) > 28]
            worn = set(bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)["faces"])
        self._take(bm, look, worn)
        return self

    def loaf(self, outline, w, look, edge=0.35, inset=2.0, cuts=(), bevel=0.0):
        """A side outline that is w wide in the middle and thinner at its rim: grips, stocks."""
        pts = np.array(outline, float)
        n = len(pts)
        area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
        ways = []
        for i in range(n):
            a, b, c = pts[i - 1], pts[i], pts[(i + 1) % n]
            d0, d1 = (b - a) / np.linalg.norm(b - a), (c - b) / np.linalg.norm(c - b)
            k = np.array([-(d0 + d1)[1], (d0 + d1)[0]]) * np.sign(area)
            k /= max(np.linalg.norm(k), 1e-6)
            ways.append(k / max(0.5, abs(k @ (np.array([-d0[1], d0[0]]) * np.sign(area)))))
        # Short edges would turn round when they move in: their corners move less.
        far = np.full(n, float(inset))
        for _ in range(40):
            out = [p + w_ * d for p, w_, d in zip(pts, ways, far)]
            bad = [i for i in range(n) if (out[(i + 1) % n] - out[i]) @ (pts[(i + 1) % n] - pts[i]) < 0.12 * np.sum((pts[(i + 1) % n] - pts[i]) ** 2)]
            if not bad:
                break
            for i in bad:
                far[i] *= 0.85
                far[(i + 1) % n] *= 0.85
        thin = w / 2 * (1 - edge)
        rings = [[(f, l, u) for f, u in p] for p, l in ((out, -w / 2), (pts, -thin), (pts, thin), (out, w / 2))]
        return self.rings(rings, look, bevel, cuts)

    def bar(self, section, f0, f1, look, bevel=0.0, cuts=(), end=None):
        """A cross-section [(l, u)] drawn out forward; `end` is the one at f1 if it differs."""
        return self.rings([[(f0, l, u) for l, u in section], [(f1, l, u) for l, u in (end or section)]], look, bevel, cuts)

    def tube(self, stops, look, u=0.0, l=0.0, n=12, bore=0.0, deep=6.0, bevel=0.0, cuts=(), turn=None):
        """Round about an axis that runs forward: stops [(f, radius), ...]. bore: the radius of a dark hole in its front."""
        turn = 180.0 / n if turn is None else turn
        self.rings([[(f, l + x, u + y) for x, y in ring(r, n, turn)] for f, r in stops], look, bevel, cuts)
        if bore:
            f, r = stops[-1]
            self.pit(f, u, l, bore, r, deep, n, turn)
        return self

    def pit(self, f, u, l, r, wide, deep, n=12, turn=0.0, back=False):
        """A hole into something that faces forward: a dark disc right on its face looks the same and costs less."""
        s = -1 if back else 1
        self.rings([[(f - s * 0.05, l + x, u + y) for x, y in ring(r, n, turn)], [(f + s * 0.12, l + x, u + y) for x, y in ring(r * 0.98, n, turn)]], "dark")

    def pin(self, f, u, r, l0, l1, look, n=8, bevel=0.0):
        """Round about an axis across the gun."""
        self.rings([[(f + x, l, u + y) for x, y in ring(r, n, 180.0 / n)] for l in (l0, l1)], look, bevel)
        return self

    def post(self, f, l, u0, u1, r, look, n=8, r1=None):
        """Round about an upright axis."""
        self.rings([[(f + x, l + y, u) for x, y in ring(q, n, 180.0 / n)] for u, q in ((u0, r), (u1, r1 or r))], look)
        return self

    def sides(self, outline, half, thick, look, bevel=0.0, sink=0.3):
        """A side outline as a thin plate on both sides of something `half` wide."""
        self.plate(outline, half - sink, half + thick, look, bevel)
        return self.plate(outline, -half - thick, -half + sink, look, bevel)

    def rod(self, a, b, r, look, n=8, r1=None, bevel=0.0):
        """Round from point a to point b (f, l, u)."""
        a, b = Vector(a), Vector(b)
        way = (b - a).normalized()
        x = way.orthogonal().normalized()
        y = way.cross(x)
        return self.rings([[tuple(c + (x * np.cos(t) + y * np.sin(t)) * q) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)] for c, q in ((a, r), (b, r1 or r))], look, bevel)

    def sweep(self, line, top, section, look, bevel=0.0, cuts=()):
        """A magazine: `line` from bend(), hanging from `top` (f, u); section [(x forward of the line, l)]."""
        rows = [[(top[0] + f + x * np.cos(a), l, top[1] - d + x * np.sin(a)) for x, l in section] for f, d, a in line]
        return self.rings(rows, look, bevel, cuts)

    def box(self, f0, f1, l0, l1, u0, u1, look, bevel=0.0):
        return self.plate([(f0, u0), (f1, u0), (f1, u1), (f0, u1)], l0, l1, look, bevel)

    def both(self, f0, f1, l0, l1, u0, u1, look, bevel=0.0):
        """A box on each side."""
        self.box(f0, f1, l0, l1, u0, u1, look, bevel)
        return self.box(f0, f1, -l1, -l0, u0, u1, look, bevel)

    def rail(self, f0, f1, u, look="black", w=21.2, side=0, axis=0.0, step=10.0):
        """A Picatinny rail whose top is `u` from `axis`. side: 0 on top, 90 on the left, 180 below, 270 on the right."""
        a = np.radians(side)

        def to(l, h):
            x, y = l * np.cos(a) + h * np.sin(a) * 1.0, h * np.cos(a) - l * np.sin(a)
            return x, axis + y

        base = [to(l, h) for l, h in ((-7.8, u - 5.5), (7.8, u - 5.5), (w / 2, u - 2.9), (w / 2, u - 2.4), (-w / 2, u - 2.4), (-w / 2, u - 2.9))]
        self.bar(base, f0, f1, look)
        tooth = [to(l, h) for l, h in ((-w / 2, u - 2.5), (w / 2, u - 2.5), (w / 2 - 2.6, u), (-w / 2 + 2.6, u))]
        n = max(int((f1 - f0 + 4.6) // step), 1)
        gap = (f1 - f0 - n * step + 4.6) / 2
        for k in range(n):
            self.bar(tooth, f0 + gap + k * step, f0 + gap + k * step + 5.4, look, 0)
        return self

    def moved(self, f=0.0, l=0.0, u=0.0, pitch=0.0):
        self.bm.transform(Matrix.Translation((f, l, u)) @ Matrix.Rotation(np.radians(-pitch), 4, "Y"))
        return self

    def add(self, other):
        """Everything of another part."""
        me = bpy.data.meshes.new("t")
        other.bm.to_mesh(me)
        other.bm.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        return self


# ---------------------------------------------------------------- from parts to meshes

def _object(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def _apply(ob):
    bpy.context.view_layer.objects.active = ob
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def _gone(ob):
    me = ob.data
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)


def finish(name, part, origin, mat, shade=0.45):
    """Colors, flat faces, meters: an object whose own origin is at `origin` (f, l, u)."""
    bm = part.bm
    bm.normal_update()          # (without it, faces with notches are cut in the wrong triangles)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.dissolve_degenerate(bm, dist=0.005, edges=bm.edges)
    bm.normal_update()
    bm.verts.index_update()
    bm.faces.index_update()
    bm.faces.ensure_lookup_table()
    tree = BVHTree.FromBMesh(bm)
    rng = np.random.default_rng(sum(map(ord, name)))
    dirs = rng.normal(size=(40, 3))
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    looks = [f[part.look] for f in bm.faces]
    edges = [f[part.edge] for f in bm.faces]
    # Corners in the shade of other pieces are darker: how much of the surroundings each face corner sees.
    seen = {}
    corners = []
    for f in bm.faces:
        n = np.array(f.normal)
        out = []
        for v in f.verts:
            key = (v.index, tuple(np.round(n, 1)))
            if key not in seen:
                o = np.array(v.co) * 0.93 + np.array(f.calc_center_median()) * 0.07 + n * 0.25
                w = dirs @ n
                hit = tot = 0.0
                for d, c in zip(dirs[w > 0.08], w[w > 0.08]):
                    tot += c
                    h = tree.ray_cast(Vector(o), Vector(d), 22.0)
                    hit += c * (1.0 if h[0] is None else h[3] / 22.0)
                seen[key] = 1 - shade * (1 - hit / max(tot, 1e-6))
            out.append(seen[key])
        corners.append(out)
    # One tint for every flat face, however many triangles it is made of.
    tints = [1.0 + 0.09 * (np.sin(np.array(f.normal) @ [12.9, 78.2, 37.7] * 9.0 + round(np.array(f.normal) @ np.array(f.verts[0].co)) * 3.3)) * 0.5 for f in bm.faces]
    ob = _object(name, bm)
    me = ob.data
    for a in ("look", "edge"):
        me.attributes.remove(me.attributes[a])
    color = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        p.use_smooth = False
        rgb, what, rough, worn = LOOKS[NAMES[looks[p.index]]]
        k = (worn if edges[p.index] else 1.0) * tints[p.index]
        for i, li in enumerate(p.loop_indices):
            color.data[li].color = (*np.clip(np.array(rgb) * k * corners[p.index][i], 0, 1), 1.0)
            uv.data[li].uv = (what, 1 - rough)       # (glTF turns y over)
    o = np.array(origin, float)
    for v in me.vertices:
        q = (np.array(v.co) - o) / 1000
        v.co = (-q[1], q[0], q[2])
    me.materials.append(mat)
    return ob


def point(name, at, origin):
    """A place without a mesh, where something is put on."""
    q = (np.array(at, float) - np.array(origin, float)) / 1000
    ob = bpy.data.objects.new(name, None)
    ob.location = (-q[1], q[0], q[2])
    bpy.context.scene.collection.objects.link(ob)
    return ob
