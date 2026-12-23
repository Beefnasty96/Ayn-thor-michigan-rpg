"""Models and paints the 1911 pistol (.45 ACP).

    pip install -r tools/characters/requirements.txt
    python3 tools/weapons/m1911.py --out game/weapons [--blend DIR]

Writes m1911.glb (parts that move are separate: slide, hammer, trigger, magazine, casing) and its
textures m1911_color.jpg, m1911_relief.png (xy: normal, z: roughness, 1 is matte).

Drawn in millimeters as (f, l, u): forward from the back of the slide, to the shooter's left, and up
from the line where the slide meets the frame. In the game forward is -Z and the origin is where the
web of the hand sits.
"""
import argparse
from pathlib import Path

import bpy  # first: it brings bmesh and mathutils
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

GRIP = np.array([-4.0, 0.0, -30.0])     # the origin of the model
SIZE = 2048
PX = 6.9                                # texture pixels per millimeter
ROW = 1020                              # the right side's picture starts this many pixels down
WOOD_X = 1010                           # where the wood starts, and plain steel for ends and tops
PLAIN = (1590, 400)
F0, U0 = -38.0, 34.0                    # millimeters at the top left corner of each side's picture

STEEL, WOOD, DARK, BRIGHT, BRASS, COPPER = range(6)


def place(p):
    """(f, l, u) in millimeters to Blender meters: forward is +Y, left is -X."""
    q = (np.asarray(p, float) - GRIP) / 1000
    return Vector((-q[1], q[0], q[2]))


class Part:
    """Builds up one mesh from simple solids."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.mat = self.bm.faces.layers.int.new("kind")

    def _close(self, rings, kind, caps=True):
        rows = [[self.bm.verts.new(p) for p in r] for r in rings]
        faces = []
        n = len(rows[0])
        for a, b in zip(rows, rows[1:]):
            for i in range(n):
                faces.append(self.bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])))
        if caps:
            faces.append(self.bm.faces.new(rows[0][::-1]))
            faces.append(self.bm.faces.new(rows[-1]))
        for f in faces:
            f[self.mat] = kind
        return faces

    def plate(self, outline, l0, l1, kind=STEEL):
        """A side outline [(f, u)], from l0 to l1 across."""
        self._close([[(f, l, u) for f, u in outline] for l in (l0, l1)], kind)
        return self

    def bar(self, section, f0, f1, kind=STEEL):
        """A cross-section [(l, u)] drawn out forward."""
        self._close([[(f, l, u) for l, u in section] for f in (f0, f1)], kind)
        return self

    def tube(self, f0, f1, u, r0, r1=None, l=0.0, sides=20, kind=STEEL, axis="f"):
        rings = []
        for at, r in ((f0, r0), (f1, r1 if r1 is not None else r0)):
            a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
            if axis == "f":
                rings.append([(at, l + r * np.cos(t), u + r * np.sin(t)) for t in a])
            else:                       # across: f0..f1 are left-right, l is forward
                rings.append([(l + r * np.cos(t), at, u + r * np.sin(t)) for t in a])
        self._close(rings, kind)
        return self

    def object(self, bevel=0.6, cuts=(), segments=2):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        ob = link(self.name, self.bm)
        for c in cuts:
            tool = c.object(0)
            m = ob.modifiers.new("cut", "BOOLEAN")
            m.object, m.solver = tool, "EXACT"
            apply(ob)
            bpy.data.objects.remove(tool)
        if bevel:
            m = ob.modifiers.new("bevel", "BEVEL")
            m.width, m.segments, m.limit_method, m.angle_limit = bevel, segments, "ANGLE", np.radians(38)
            m.use_clamp_overlap = True
            apply(ob)
        return ob


def link(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def apply(ob):
    bpy.context.view_layer.objects.active = ob
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def join(name, obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    obs[0].name = obs[0].data.name = name
    return obs[0]


def arc(cx, cy, r, a0, a1, n):
    return [(cx + r * np.cos(np.radians(a)), cy + r * np.sin(np.radians(a))) for a in np.linspace(a0, a1, n)]


# ---------------------------------------------------------------- the pistol

def slide():
    w = 11.7
    body = [(-w, 0.2), (w, 0.2), (w, 11.5)] + arc(0, 11.0, w, 4, 176, 11) + [(-w, 11.5)]
    port = Part("port").plate([(86, 9.2), (124, 9.2), (124, 30), (86, 30)], -14, 5.0)
    # Hollow behind the port and at the muzzle, so the barrel shows.
    well = Part("well").plate([(84, 4), (126, 4), (126, 19.5), (84, 19.5)], -9.6, 8.6)
    main = Part("slide").bar(body, 0, 187.5).object(0.7, [well, port])
    # The spring's housing under the barrel, in front of the frame.
    nose = [(9.4, 1.5), (9.4, -3)] + arc(0, -1.2, 9.2, -10, -170, 9) + [(-9.4, -3), (-9.4, 1.5)]
    under = Part("under").bar(nose, 145.5, 187.5).object(0.7)
    rear = Part("rear").plate([(6, 21), (17, 21), (15, 26.6), (6.5, 27.2)], -8, 8).object(
        0.4, [Part("notch").plate([(0, 25.0), (30, 25.0), (30, 40), (0, 40)], -1.7, 1.7)])
    front = Part("front").plate([(173, 21), (183, 21), (182, 26.3), (178, 26.6)], -1.4, 1.4).object(0.3)
    ring = Part("ring").tube(187.0, 189.4, 11.4, 9.6, 9.2).tube(187.0, 188.6, -1.4, 6.6, 6.2)
    ring.tube(188.6, 189.0, -1.4, 3.8, 3.4)
    pin = Part("pin").tube(-0.6, 0.3, 12.5, 3.4, 3.4).object(0.2)
    return join("slide", [main, under, rear, front, ring.object(0.3), pin])


def frame():
    outline = [(145.2, 0), (145.2, -8.6), (106, -10.4), (99, -12), (98, -24), (94.5, -33), (88, -38.8), (79, -41.2),
               (62, -41.2), (47, -39.2), (40.5, -40), (36.5, -47), (13.5, -108), (11, -111), (-33, -104.5), (-33.6, -101),
               (-27, -80), (-20.5, -58), (-14.8, -42), (-10.2, -31), (-9.5, -25), (-13, -18), (-3, -8), (-3, 0)]
    inside = [(94, -13.2), (94, -24), (90.5, -31.5), (85.5, -35.6), (78, -37.4), (62, -37.4), (50, -35), (46.4, -29), (46.4, -13.2)]
    well = [(26, -20), (5.5, -112), (-24, -112), (-3, -20)]
    f = Part("frame").plate(outline, -9.6, 9.6).object(
        1.5, [Part("inside").plate(inside, -20, 20), Part("well").plate([(18, -80), (4, -116), (-27, -116), (-14, -80)], -6.6, 6.6)], 2)
    rails = Part("rails").plate([(145.2, 0), (145.2, -8.4), (106, -10.2), (45, -12), (5, -12), (-2, -7), (-2, 0)], -11.2, 11.2).object(1.4)
    core = Part("core").bar([(-9, -4), (9, -4), (9, 2.5), (-9, 2.5)], 1, 145).object(0)
    # The beavertail behind the hand, which is also the grip safety.
    tail = Part("tail").plate([(2, -8), (-10, -7.5), (-19, -5.6), (-23.5, -7.4), (-20, -11.5), (-13.6, -16.5), (-11.6, -24),
                               (-13.4, -33), (-17.4, -44), (-15, -52), (0, -40)], -7.4, 7.4).object(1.8)
    return join("frame", [f, rails, core, tail] + controls())


def controls():
    out = []
    # Left side: thumb safety, slide stop, plunger tube, magazine catch, its pins.
    out.append(Part("safety").plate([(2, -10), (4, -3), (8, -2), (12, -5.4), (30, -5.0), (31, -8.6), (13, -9.6), (8, -14)], 9.5, 14.0).object(0.7))
    out.append(Part("lever").plate([(4, -5.0), (30, -4.4), (30.6, -8.8), (12, -9.2)], 13.0, 17.2).object(1.0))
    out.append(Part("stop").plate([(44, -5.2), (47, -1.2), (52, -0.8), (56, 2.2), (62, 1.8), (65, -2.0), (86, -3.0), (89, -5.8), (86, -8.8), (66, -8.0), (50, -8.4)], 10.4, 13.6).object(0.7))
    out.append(Part("pad").plate([(43, -4.0), (53, -3.0), (53, -8.4), (43, -8.0)], 13.0, 16.0).object(0.7))
    out.append(Part("tube").tube(32, 48, -11.4, 2.1, l=11.0, sides=10).object(0))
    out.append(Part("catch").tube(9.0, 12.4, -33.5, 4.4, 4.2, l=41.5, axis="l", sides=18).object(0.4))
    out.append(Part("catch2").tube(-9.0, -10.8, -33.5, 4.4, 4.0, l=41.5, axis="l", sides=18).object(0.3))
    out.append(Part("pin").tube(-12.4, -11.0, -5.8, 2.6, l=86, axis="l", sides=14).object(0))
    out.append(Part("pins").tube(-9.9, 9.9, -88, 1.9, l=-18, axis="l", sides=10).tube(-11.4, 11.4, -14.5, 1.7, l=7, axis="l", sides=10).object(0))
    return out


def grips():
    """Walnut panels, thick in the middle and round at the edges."""
    out = []
    edge = [(30, -18), (36.4, -30), (33.6, -44), (12, -100), (8.6, -104.2), (-24, -99.4), (-26.2, -96), (-21, -78), (-9, -44), (-3.6, -30), (-4.4, -20), (-1, -16.6), (14, -15.6)]
    mid = np.mean(edge, axis=0)
    for side in (1, -1):
        rings = []
        for grow, l in ((1.0, 9.0), (1.0, 12.2), (0.965, 14.2), (0.88, 15.7), (0.70, 16.6), (0.35, 17.0)):
            rings.append([(mid[0] + (f - mid[0]) * grow, side * l, mid[1] + (u - mid[1]) * (1 - (1 - grow) * 0.55)) for f, u in edge])
        p = Part("grip")
        p._close(rings, WOOD)
        p.tube(side * 15.0, side * 17.3, -29, 3.3, 3.1, l=17.5, axis="l", sides=16, kind=BRIGHT)
        p.tube(side * 15.0, side * 17.3, -89, 3.3, 3.1, l=-5.0, axis="l", sides=16, kind=BRIGHT)
        out.append(p.object(0))
    return join("grips", out)


def barrel():
    b = Part("barrel").tube(85, 189.9, 11.4, 7.35, sides=24, kind=BRIGHT).tube(86, 124, 11.6, 8.9, sides=24, kind=BRIGHT)
    b.tube(180, 190.2, 11.4, 5.75, sides=20, kind=DARK)
    b.plate([(84, 14), (90, 14), (90, 19.8), (84, 19.8)], -4, 4, BRIGHT)
    return b.object(0.25)


def hammer():
    p = Part("hammer").plate([(1, -6), (3.6, -1), (0, 4.6), (-7, 8.4), (-15, 13.2), (-17.4, 11.4), (-16.6, 7.8), (-10, 3.0), (-6.4, -4), (-4, -9)], -3.6, 3.6)
    return p.object(0.8)


def trigger():
    p = Part("trigger").plate([(48, -14.5), (64, -14.2), (67.4, -18), (66.2, -23.6), (67.0, -29.4), (69.6, -34.0), (67.0, -34.6), (62.0, -29.4), (60.8, -23), (60, -19.6), (48, -20)], -3.4, 3.4)
    return p.object(0.7)


def magazine():
    body = [(25, -28), (4.5, -109), (-25.5, -104.4), (-5, -24)]
    m = Part("magazine").plate(body, -6.1, 6.1, BRIGHT).object(0.8)
    base = Part("base").plate([(9.6, -110.4), (9.2, -113.6), (-29.6, -107.2), (-29.0, -104.4)], -7.6, 7.6, STEEL).object(0.8)
    top = Part("round").tube(4, 24, -22.5, 5.9, 5.9, sides=14, kind=BRASS).tube(24, 32, -22.5, 5.6, 2.6, sides=14, kind=COPPER).object(0.3)
    return join("magazine", [m, base, top])


def casing():
    c = Part("casing").tube(90, 91.4, 11.4, 6.05, sides=16, kind=BRASS).tube(91.4, 92.6, 11.4, 5.1, sides=16, kind=BRASS)
    c.tube(92.6, 112.8, 11.4, 6.0, sides=16, kind=BRASS).tube(110, 113.0, 11.4, 5.5, sides=16, kind=DARK)
    return c.object(0.2, segments=1)


# ---------------------------------------------------------------- texture

def uv_of(co, n, kind):
    """Sides are painted from the side: the left one is the top half of the picture. Faces that
    look forward, back, up or down take plain steel, or the wood would smear along them."""
    f, l, u = co
    if kind == STEEL and abs(n[1]) < 0.6:
        x = PLAIN[0] + (l + 20) * PX
        y = PLAIN[1] + ((U0 - u) if abs(n[0]) > abs(n[2]) else (f - F0)) * PX
        return x / SIZE, 1 - y / SIZE
    x = (f - F0) * PX
    if kind == WOOD:
        x += WOOD_X - (-30 - F0) * PX
    y = (U0 - u) * PX + (0 if n[1] >= 0 else ROW)
    return x / SIZE, 1 - y / SIZE


KIND_SPOTS = {DARK: (2000, 40), BRIGHT: (2000, 120), BRASS: (2000, 200), COPPER: (2000, 280)}


def finish(ob, mat):
    """Texture coordinates, smooth shading and the move to the game's axes."""
    me = ob.data
    kinds = me.attributes.get("kind")
    vals = [k.value for k in kinds.data] if kinds else [STEEL] * len(me.polygons)
    uv = me.uv_layers.new(name="UVMap")
    for p, kind in zip(me.polygons, vals):
        p.use_smooth = True
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            if kind in KIND_SPOTS:
                x, y = KIND_SPOTS[kind]
                uv.data[li].uv = ((x + (co[0] % 7) * 3) / SIZE, 1 - (y + (co[2] % 7) * 3) / SIZE)
            else:
                uv.data[li].uv = uv_of(co, p.normal, kind)
    for v in me.vertices:
        v.co = place(v.co)
    # (f, l, u) to Blender's axes is a rotation, so faces keep pointing out.
    me.materials.clear()
    me.materials.append(mat)
    if kinds:
        me.attributes.remove(kinds)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=np.radians(32))
    ob.modifiers.new("triangles", "TRIANGULATE").keep_custom_normals = True
    apply(ob)


def pivot(ob, at):
    p = place(at)
    ob.data.transform(Matrix.Translation(-p))
    ob.location = p


def picture():
    rng = np.random.default_rng(1911)
    n = SIZE
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)

    def noise(sx, sy, amp=1.0):
        small = rng.random((int(n / sy) + 3, int(n / sx) + 3)).astype(np.float32)
        z = ndimage.zoom(small, (n / (small.shape[0] - 1), n / (small.shape[1] - 1)), order=1)[:n, :n]
        return (z - 0.5) * amp

    color = np.empty((n, n, 3), np.float32)
    height = np.zeros((n, n), np.float32)
    rough = np.full((n, n), 0.42, np.float32)
    wear = np.zeros((n, n), np.float32)
    smudge = noise(160, 160) + noise(60, 60, 0.6) + noise(20, 20, 0.35)
    grain = noise(90, 2) + noise(30, 1.4, 0.6)
    color[:] = np.array([0.185, 0.192, 0.208])
    color *= (1 + 0.35 * smudge + 0.10 * grain)[..., None]
    rough += 0.10 * smudge + 0.05 * grain

    font_dir = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    for side in (0, 1):
        oy = side * ROW
        X = lambda f: (f - F0) * PX
        Y = lambda u: (U0 - u) * PX + oy
        band = np.zeros((n, n), bool)
        band[oy:oy + ROW] = True
        f = xx / PX + F0
        u = U0 - (yy - oy) / PX

        # Worn to bright steel along edges and high spots.
        def along(points, width, amount):
            im = Image.new("L", (n // 4, n // 4), 0)
            ImageDraw.Draw(im).line([(X(a) / 4, Y(b) / 4) for a, b in points], fill=255, width=max(1, int(width * PX / 4)))
            g = ndimage.gaussian_filter(np.asarray(im, np.float32) / 255, width * PX / 8)
            wear[:] = np.maximum(wear, ndimage.zoom(g, 4, order=1) * amount)

        along([(0, 0.4), (187, 0.4)], 1.6, 0.8)
        along([(150, 20), (187, 19)], 5, 0.55)
        along([(186.5, 21), (186.5, -9)], 2.4, 1.0)
        along([(40, 21), (150, 21)], 2.2, 0.45)
        along([(144, -9), (106, -10.6), (98, -13), (97, -24), (93, -33), (86, -39), (62, -41), (47, -39)], 2.0, 0.85)
        along([(38, -46), (13, -108)], 3.5, 0.9)
        along([(-33, -102), (-15, -42), (-11, -30)], 3.0, 0.7)
        along([(-20, -7), (-12, -18)], 3.0, 0.7)

        # Gripping grooves at the back of the slide.
        m = band & (f > 8) & (f < 36) & (u > 1.6) & (u < 17.0)
        saw = np.abs(((f - 8) / 1.75) % 1.0 - 0.5) * 2
        height[m] -= (1.0 - saw[m]) * 1.5
        color[m] *= (0.62 + 0.6 * saw[m])[:, None]
        wear[m] = np.maximum(wear[m], (saw[m] > 0.85) * 0.5)

        # Checkered walnut with plain diamonds round the screws.
        wood = band & (u < -14) & (u > -106)
        lean = f - (u + 60) * 0.375
        g1, g2 = noise(26, 240), noise(8, 90, 0.8)
        tone = np.clip(0.55 + 0.9 * (g1 + g2 * 0.7), 0, 1.3)
        w = np.array([0.20, 0.085, 0.040]) + tone[..., None] * np.array([0.24, 0.115, 0.055])
        d1, d2 = (lean + 0.50 * u) / 1.25, (lean - 0.50 * u) / 1.25
        tri = lambda q: np.abs(q % 1.0 - 0.5) * 2
        check = np.minimum(tri(d1), tri(d2))
        plain = np.minimum(np.abs(f - 17.5) / 9.0 + np.abs(u + 29) / 15.0, np.abs(f + 5.0) / 9.0 + np.abs(u + 89) / 15.0) < 1
        ring = np.abs(np.minimum(np.abs(f - 17.5) / 9.0 + np.abs(u + 29) / 15.0, np.abs(f + 5.0) / 9.0 + np.abs(u + 89) / 15.0) - 1) < 0.05
        carve = np.where(plain, 1.0, np.clip(check * 1.7, 0, 1))
        carve[ring] = 0.0
        w *= (0.42 + 0.58 * carve)[..., None]
        woods[side][0][wood] = w[wood]
        woods[side][1][wood] = (carve[wood] - 1) * 1.6

        # Markings
        im = Image.new("L", (n, n), 0)
        d = ImageDraw.Draw(im)
        small, big = ImageFont.truetype(font_dir, 17), ImageFont.truetype(font_dir, 24)
        if side == 0:                   # seen with the muzzle to the left, so written mirrored
            d.text((n - X(172), Y(12.4)), "MODEL 1911   CAL. .45 ACP", font=big, fill=255)
            d.text((n - X(172), Y(7.6)), "MICHIGAN ARSENAL   U.S.A.", font=small, fill=255)
            d.text((n - X(142), Y(-3.0)), "MICH. TERR. PROPERTY", font=small, fill=255)
            letters = np.asarray(im, np.float32)[:, ::-1] / 255
        else:
            d.text((X(100), Y(-2.6)), "No 45196", font=big, fill=255)
            letters = np.asarray(im, np.float32) / 255
        height -= letters * 0.9
        color *= (1 - 0.6 * letters)[..., None]

    wear = np.clip(wear * (0.95 + 1.1 * (noise(26, 26) + noise(7, 7, 0.7))), 0, 1)
    scratch = np.clip(noise(120, 1.6) + noise(40, 1.3, 0.7) - 0.62, 0, 1) * 2
    wear = np.maximum(wear, np.clip(scratch, 0, 0.5))
    color = color * (1 - wear[..., None]) + np.array([0.58, 0.57, 0.55]) * wear[..., None]
    rough -= wear * 0.08
    return color, height, rough


woods = [(np.zeros((SIZE, SIZE, 3), np.float32), np.zeros((SIZE, SIZE), np.float32)) for _ in range(2)]


def paint(out):
    color, height, rough = picture()
    # The wood hides under the steel's part of the picture, so it gets the space to the right.
    metal = np.zeros((SIZE, SIZE), np.float32)
    x0, x1 = int((-30 - F0) * PX), int((40 - F0) * PX)
    wide = x1 - x0
    for side in (0, 1):
        top = int((U0 + 14) * PX) + side * ROW
        h = int(92 * PX)
        wc, wh = woods[side]
        color[top:top + h, WOOD_X:WOOD_X + wide] = wc[top:top + h, x0:x1]
        height[top:top + h, WOOD_X:WOOD_X + wide] = wh[top:top + h, x0:x1]
        rough[top:top + h, WOOD_X:WOOD_X + wide] = 0.62
    for kind, c, r in ((DARK, (0.012, 0.012, 0.014), 0.9), (BRIGHT, (0.52, 0.51, 0.50), 0.33), (BRASS, (0.72, 0.52, 0.22), 0.3), (COPPER, (0.62, 0.33, 0.20), 0.35)):
        x, y = KIND_SPOTS[kind]
        color[y - 30:y + 50, x - 30:x + 48] = c
        rough[y - 30:y + 50, x - 30:x + 48] = r
        height[y - 30:y + 50, x - 30:x + 48] = 0
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(out / "m1911_color.jpg", quality=93)
    height = ndimage.gaussian_filter(height, 0.8)
    dx = ndimage.sobel(height, 1) / 8
    dy = ndimage.sobel(height, 0) / 8
    # xy as in any normal map (green up); the third channel is free for roughness.
    k = np.sqrt(1 + (2.2 * dx) ** 2 + (2.2 * dy) ** 2)
    relief = np.stack([-2.2 * dx / k * 0.5 + 0.5, 2.2 * dy / k * 0.5 + 0.5, rough], -1)
    Image.fromarray((np.clip(relief, 0, 1) * 255).astype(np.uint8)).save(out / "m1911_relief.png")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--blend", type=Path)
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    out = a.out.resolve()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    paint(out)
    mat = bpy.data.materials.new("m1911")
    parts = {"slide": (slide(), (0, 0, 0)), "frame": (frame(), None), "grips": (grips(), None), "barrel": (barrel(), None),
             "hammer": (hammer(), (0, 0, -6)), "trigger": (trigger(), None), "magazine": (magazine(), None), "casing": (casing(), (101, 0, 11.4))}
    total = 0
    for name, (ob, at) in parts.items():
        finish(ob, mat)
        if at is not None:
            pivot(ob, at)
        ob.data.calc_loop_triangles()
        total += len(ob.data.loop_triangles)
    print("m1911:", total, "triangles")
    if a.blend:
        a.blend.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(a.blend.resolve() / "m1911.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out / "m1911.glb"), export_format="GLB", export_yup=True, export_tangents=True, export_materials="PLACEHOLDER")


if __name__ == "__main__":
    main()
