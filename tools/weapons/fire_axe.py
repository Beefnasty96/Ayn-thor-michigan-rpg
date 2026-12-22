"""Models and paints the fire axe: red pick-head, hickory handle.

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
HEAD = 450.0                    # the middle of the head, above the right hand
BOTTOM, TOP = -432.0, 484.0     # the ends of the handle
PX = 7.0                        # head: pixels per millimeter
F0, U0 = -125.0, 68.0           # top left of the head's picture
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
    s = [(-116, -39.5, -36.5, 0.8), (-100, -35, -24, 4.0), (-75, -28, -9, 7.5), (-48, -23, 5, 10.5), (-27, -23, 20, 12.5), (-24, -27, 27, 15.5),
         (24, -27, 27, 15.5), (28, -24, 22, 13.0), (48, -27, 22, 10.0), (75, -38, 32, 7.0), (98, -51, 43, 4.2), (112, -58, 49, 2.4), (124, -62, 52, 0.25)]
    ring = [(-1.0, 0.72), (-0.80, 1.0), (0.0, 1.0), (0.80, 1.0), (1.0, 0.72)]
    for side in (1, -1):
        pts, uvs = [], []
        for f, lo, hi, t in s:
            row, uv = [], []
            for h, k in ring:
                u = (lo + hi) / 2 + h * (hi - lo) / 2
                bow = -9.0 * h * h * np.clip((f - 60) / 64, 0, 1)     # the edge is an arc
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
    s = [(BOTTOM, 14, 9, -13), (BOTTOM + 5, 21, 13.5, -13), (BOTTOM + 30, 23.5, 14.5, -11), (BOTTOM + 60, 19.5, 13.5, -5), (-300, 17, 12.5, 1), (-150, 17.5, 12.5, 5), (0, 18, 12.5, 4),
         (150, 18.5, 12.5, 1), (300, 20, 12.5, 0), (400, 22, 12, 0), (440, 22, 11.5, 0), (TOP - 3, 21, 11, 0), (TOP, 18, 8.5, 0)]
    a = np.linspace(0, 2 * np.pi, n + 1)
    pts = [[(o + fw * np.cos(t), sd * np.sin(t), u) for t in a] for u, fw, sd, o in s]
    uvs = [[((u - BOTTOM) / (TOP - BOTTOM) * 0.98 + 0.01, 1 - (HANDLE_Y + 6 + t / (2 * np.pi) * (HANDLE_H - 12)) / SIZE) for t in a] for u, *_ in s]
    b.grid(pts, uvs)
    for k, flip in ((0, True), (-1, False)):
        u, fw, sd, o = s[k]
        b.grid([pts[k], [(o, 0, u)] * (n + 1)], [[(0.02 + 0.02 * np.cos(t), 1 - (HANDLE_Y + 200 + 60 * np.sin(t)) / SIZE) for t in a], [(0.02, 1 - (HANDLE_Y + 200) / SIZE)] * (n + 1)], flip=flip)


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
    # The head: red paint, worn off along the rims, ground bright at the edge.
    red = np.array([0.52, 0.045, 0.035]) * (1 + 0.35 * blot)[..., None]
    steel = np.array([0.44, 0.44, 0.45]) * (1 + 0.25 * noise(5, 160) + 0.20 * blot)[..., None]
    dark = np.array([0.17, 0.13, 0.115]) * (1 + 0.5 * blot)[..., None]
    h = u / 57.0 + 0.08
    from_edge = 124 - 9.0 * h * h - f
    ground = np.clip((17 + 5 * blot - from_edge) / 1.5, 0, 1)
    rim = np.maximum(np.clip(1 - from_edge / 34, 0, 1), np.clip((-88 - f) / 22, 0, 1))
    eye = np.exp(-((np.abs(f) - 25) / 3.0) ** 2) * 0.62
    chip = np.clip((np.maximum(rim, eye) + 0.95 * blot + 0.7 * fine - 0.62) / 0.10, 0, 1)
    spots = np.clip((1.35 * noise(34, 34) + 0.8 * fine + 0.4 * blot - 0.80) / 0.08, 0, 1)
    chip = np.maximum(chip, spots)
    color = red * (1 - chip[..., None]) + (0.45 * steel + 0.55 * dark) * chip[..., None]
    color = color * (1 - ground[..., None]) + steel * 1.25 * ground[..., None]
    height = -(chip * 1.2) + 0.25 * fine
    rough = 0.42 + 0.12 * blot + 0.22 * chip
    rough = rough * (1 - ground) + (0.26 + 0.1 * noise(5, 160)) * ground
    # The handle: hickory with the grain along it, darker and shinier where hands go.
    wood = yy >= HANDLE_Y - 30
    along = xx / n * (TOP - BOTTOM) + BOTTOM
    grain = 0.8 * noise(420, 9) + 0.6 * noise(200, 4) + 0.3 * noise(90, 2)
    w = np.array([0.50, 0.315, 0.155]) * (1 + 0.55 * grain + 0.12 * blot)[..., None]
    hands = np.exp(-((along - 0) / 85) ** 2) + np.exp(-((along + 350) / 80) ** 2)
    w *= (1 - 0.34 * np.clip(hands + 0.4 * blot, 0, 1))[..., None]
    w *= (1 - 0.5 * np.clip((along - 385) / 40, 0, 1))[..., None]
    color[wood] = w[wood]
    height[wood] = (grain * 0.9)[wood]
    rough[wood] = (0.62 - 0.16 * np.clip(hands, 0, 1) + 0.1 * grain)[wood]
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
