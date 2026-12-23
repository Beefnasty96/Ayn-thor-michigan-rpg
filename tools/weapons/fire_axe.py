"""Models and paints the fire axe: red pick-head, curved ash handle with a red grip.

    python3 tools/weapons/fire_axe.py --out game/weapons [--blend DIR]

Writes fire_axe.glb, fire_axe_color.jpg and fire_axe_relief.png (xy: normal, z: roughness).
Drawn in millimeters as (f, l, u): toward the edge, to the left, and up the handle toward the head. The origin is
where the right hand holds it.
"""
import argparse
from pathlib import Path

import bpy  # first: it brings bmesh and mathutils
import bmesh
import numpy as np
from PIL import Image
from scipy import ndimage

SIZE = 2048
HEAD = 425.0                    # the middle of the head, above the right hand
BOTTOM, TOP = -415.0, 476.0     # the ends of the handle
PX = 6.2                        # head: pixels per millimeter
F0, U0 = -165.0, 62.0           # top left of the head's picture
RED = -168.0                    # the grip is painted up to here
HANDLE_Y, HANDLE_H = 1060, 400  # where the handle's bark is in the picture


def head_uv(f, u):
    return (f - F0) * PX / SIZE, 1 - (U0 - (u - HEAD)) * PX / SIZE


class Builder:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def grid(self, points, uvs, wrap=False, flip=False):
        """points[row][col] of (f, l, u)."""
        rows = [[self.bm.verts.new((-p[1] / 1000, p[0] / 1000, p[2] / 1000)) for p in r] for r in points]
        for i in range(len(rows) - 1):
            n = len(rows[0])
            for j in range(n - 1):
                quad = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
                if flip:
                    quad.reverse()
                f = self.bm.faces.new([rows[a][b] for a, b in quad])
                f.smooth = True
                for loop, (a, b) in zip(f.loops, quad):
                    loop[self.uv].uv = uvs[a][b]
        return rows


def head(b):
    """Two cheeks from the pick's tip to the edge, as one closed loft."""
    #        f      low    high   half thickness
    s = [(-158, 2.5, 6.5, 0.8), (-146, 2.5, 14.5, 2.6), (-128, 2.5, 25.5, 4.8), (-108, 2.5, 35.5, 6.8), (-88, 2, 43, 8.4), (-70, 0, 47.5, 9.8), (-58, -4, 49, 11.0),
         (-50, -12, 49.5, 12.2), (-46, -24, 50, 13.2), (-42, -36, 50, 14.2), (-34, -38, 50, 15.6), (24, -40, 49.5, 15.6), (44, -43, 49, 13.0), (70, -47, 48.5, 9.8), (100, -54, 48, 6.6),
         (120, -60, 47.5, 4.6), (140, -66, 47, 2.4), (152, -69.5, 47, 0.25)]
    ring = [(-1.0, 0.72), (-0.80, 1.0), (-0.42, 1.0), (0.0, 1.0), (0.42, 1.0), (0.80, 1.0), (1.0, 0.72)]
    for side in (1, -1):
        pts, uvs = [], []
        for f, lo, hi, t in s:
            row, uv = [], []
            for h, k in ring:
                u = (lo + hi) / 2 + h * (hi - lo) / 2
                bow = -11.0 * h * h * np.clip((f - 80) / 72, 0, 1)     # the edge is an arc
                row.append((f + bow, side * t * k, HEAD + u))
                uv.append(head_uv(f + bow, HEAD + u))
            pts.append(row)
            uvs.append(uv)
        b.grid(pts, uvs, flip=side > 0)
        # Top, bottom and back, half of each from either side.
        for e in (0, -1):
            strip = [[r[e], (r[e][0], 0.0, r[e][2])] for r in pts]
            b.grid(strip, [[head_uv(p[0], p[2] - np.sign(ring[e][0]) * 2) for p in q] for q in strip], flip=(side > 0) == (e == -1))
        b.grid([[(p[0], 0.0, p[2]) for p in pts[0]], pts[0]], [uvs[0], uvs[0]], flip=side > 0)
        b.grid([pts[-1], [(p[0], 0.0, p[2]) for p in pts[-1]]], [uvs[-1], uvs[-1]], flip=side > 0)


def handle(b):
    n = 14
    #       u     fwd   side  forward offset
    s = [(BOTTOM, 15, 9, 9), (BOTTOM + 5, 23, 13, 9), (BOTTOM + 22, 26.5, 15, 7), (BOTTOM + 45, 24, 14.5, 2), (BOTTOM + 75, 19.5, 13.5, -4), (-290, 17.5, 13, -7), (-220, 17, 12.8, -8), (-140, 17, 12.5, -6),
         (-60, 17, 12.3, -1), (20, 17.2, 12.3, 4), (110, 17.8, 12.3, 8), (200, 18.6, 12.3, 10), (280, 20, 12.2, 9), (340, 22, 12, 5), (385, 24.5, 12, 1), (TOP - 3, 25, 11.5, 0), (TOP, 23, 10, 0)]
    a = np.linspace(0, 2 * np.pi, n + 1)
    pts = [[(o + fw * np.cos(t), sd * np.sin(t), u) for t in a] for u, fw, sd, o in s]
    uvs = [[((u - BOTTOM) / (TOP - BOTTOM) * 0.98 + 0.01, 1 - (HANDLE_Y + 6 + t / (2 * np.pi) * (HANDLE_H - 12)) / SIZE) for t in a] for u, *_ in s]
    b.grid(pts, uvs)
    for k, flip, end in ((0, True, 0.03), (-1, False, 0.60)):   # the top shows bare wood
        u, fw, sd, o = s[k]
        b.grid([pts[k], [(o, 0, u)] * (n + 1)], [[(end + 0.02 * np.cos(t), 1 - (HANDLE_Y + 200 + 60 * np.sin(t)) / SIZE) for t in a], [(end, 1 - (HANDLE_Y + 200) / SIZE)] * (n + 1)], flip=flip)


def paint(out):
    rng = np.random.default_rng(36)
    n = SIZE

    def noise(sx, sy):
        small = rng.random((int(n / sy) + 3, int(n / sx) + 3)).astype(np.float32)
        return ndimage.zoom(small, (n / (small.shape[0] - 1), n / (small.shape[1] - 1)), order=1)[:n, :n] - 0.5

    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    f, u = xx / PX + F0, U0 - yy / PX
    blot = noise(180, 180) + 0.6 * noise(60, 60) + 0.35 * noise(18, 18)
    fine = noise(7, 7)
    # The head: glossy red paint over steel, polished bare along the edge.
    red = np.array([0.60, 0.022, 0.035]) * (1 + 0.14 * blot)[..., None]
    steel = np.array([0.56, 0.60, 0.65]) * (1 + 0.10 * noise(260, 3) + 0.07 * noise(90, 2) + 0.10 * blot)[..., None]
    dark = np.array([0.20, 0.17, 0.16]) * (1 + 0.5 * blot)[..., None]
    h = (u + 11) / 58.0
    from_edge = 152 - 11.0 * h * h - f
    ground = np.clip((46 + 1.2 * blot - from_edge) / 0.8, 0, 1)
    # A few small nicks where it has been knocked: the tip, the rims and here and there.
    tip = np.clip((-140 - f) / 18, 0, 1) * 0.75
    chip = np.clip((tip + 0.8 * blot + 0.7 * fine - 0.74) / 0.10, 0, 1)
    chip = np.maximum(chip, np.clip((1.35 * noise(30, 30) + 0.8 * fine + 0.4 * blot - 1.02) / 0.08, 0, 1))
    color = red * (1 - chip[..., None]) + (0.4 * steel + 0.6 * dark) * chip[..., None]
    color = color * (1 - ground[..., None]) + steel * ground[..., None]
    lip = np.clip((ground - 0.0) * (1 - ground) * 4, 0, 1)
    color *= (1 - 0.35 * lip)[..., None]
    height = -(chip * 1.0) * (1 - ground) - 0.9 * ground + 0.06 * fine
    rough = 0.27 + 0.06 * blot + 0.3 * chip
    rough = rough * (1 - ground) + (0.30 + 0.10 * noise(160, 3)) * ground
    # The handle: pale ash with the grain along it, then the red grip.
    wood = yy >= HANDLE_Y - 30
    along = xx / n / 0.98 * (TOP - BOTTOM) + BOTTOM
    grain = 0.8 * noise(500, 11) + 0.6 * noise(260, 5) + 0.35 * noise(110, 2)
    pores = np.clip(noise(46, 2) - 0.27, 0, 1) * 1.6
    w = np.array([0.80, 0.60, 0.375]) * (1 + np.array([0.20, 0.27, 0.36]) * grain[..., None] + 0.05 * blot[..., None] - 0.5 * pores[..., None])
    w *= (1 - 0.28 * np.clip((along - 360) / 25, 0, 1))[..., None]       # in the shade of the head
    w_rough = 0.50 + 0.08 * grain
    line = RED + 1.2 * blot
    grip = np.clip((line - along) / 0.5 + 0.5, 0, 1)
    worn = np.clip((np.clip((BOTTOM + 9 - along) / 10, 0, 1) * 0.6 + 0.7 * blot + 0.6 * fine - 0.72) / 0.1, 0, 1) * grip
    w = w * (1 - grip[..., None]) + red * grip[..., None] * 0.97
    w = w * (1 - worn[..., None]) + np.array([0.50, 0.34, 0.20]) * worn[..., None]
    color[wood] = w[wood]
    height[wood] = (grain * 0.5 * (1 - 0.7 * grip) + 0.8 * grip - 0.5 * worn)[wood]
    rough[wood] = (w_rough * (1 - grip) + (0.30 + 0.05 * blot + 0.3 * worn) * grip)[wood]
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(out / "fire_axe_color.jpg", quality=92)
    height = ndimage.gaussian_filter(height, 0.9)
    dx, dy = ndimage.sobel(height, 1) / 8 * 2.0, ndimage.sobel(height, 0) / 8 * 2.0
    k = np.sqrt(1 + dx ** 2 + dy ** 2)
    relief = np.stack([-dx / k * 0.5 + 0.5, dy / k * 0.5 + 0.5, rough], -1)
    Image.fromarray((np.clip(relief, 0, 1) * 255).astype(np.uint8)).save(out / "fire_axe_relief.png")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--blend", type=Path)
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    out = a.out.resolve()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    paint(out)
    b = Builder()
    head(b)
    handle(b)
    bmesh.ops.remove_doubles(b.bm, verts=b.bm.verts, dist=1e-6)
    bmesh.ops.dissolve_degenerate(b.bm, edges=b.bm.edges, dist=1e-6)
    bmesh.ops.recalc_face_normals(b.bm, faces=b.bm.faces)
    me = bpy.data.meshes.new("fire_axe")
    b.bm.to_mesh(me)
    ob = bpy.data.objects.new("fire_axe", me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(bpy.data.materials.new("fire_axe"))
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=np.radians(35))
    ob.modifiers.new("triangles", "TRIANGULATE").keep_custom_normals = True
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    print("fire axe:", len(ob.data.polygons), "triangles")
    if a.blend:
        a.blend.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(a.blend.resolve() / "fire_axe.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out / "fire_axe.glb"), export_format="GLB", export_yup=True, export_tangents=True, export_materials="PLACEHOLDER")


if __name__ == "__main__":
    main()
