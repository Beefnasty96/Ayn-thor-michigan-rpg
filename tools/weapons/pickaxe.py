"""Models and paints the pickaxe: a forged steel head with a point and a chisel, on a straight ash handle.

    python3 tools/weapons/pickaxe.py --out game/weapons [--blend DIR]

Writes pickaxe.glb, pickaxe_color.jpg and pickaxe_relief.png (xy: normal, z: roughness).
Drawn in millimeters as in fire_axe.py: (f, l, u), toward the point, to the left, and up the handle toward the head.
The origin is where the right hand holds it.
"""
import argparse
from pathlib import Path

import bpy  # first: it brings bmesh and mathutils
import bmesh
import numpy as np
from PIL import Image
from scipy import ndimage

from fire_axe import Builder

SIZE = 1024
HEAD = 432.0                    # the middle of the head, above the right hand
BOTTOM, TOP = -410.0, 482.0     # the ends of the handle
LONG = 275.0                    # half the head
WOOD = 520                      # where the handle begins in the picture


def head(b):
    #      f     half thickness, half height, how square
    s = [(-LONG, 20, 0.6, 1.0), (-262, 20.5, 3.0, 1.0), (-225, 19, 6.5, 0.9), (-170, 16, 11, 0.8), (-110, 14, 15, 0.7), (-62, 14.5, 18, 0.6), (-40, 20, 22, 0.4), (-22, 26, 26, 0.2), (0, 28, 27, 0.2),
         (22, 26, 26, 0.2), (40, 20, 22, 0.4), (62, 14.5, 18, 0.6), (110, 13, 15.5, 0.7), (170, 10.5, 12.5, 0.75), (225, 7, 8.5, 0.8), (262, 3.4, 4.2, 0.7), (LONG, 0.7, 0.9, 0.5)]
    n = 12
    pts, uvs = [], []
    for f, t, h, square in s:
        # The head is a bow: both ends hang down.
        mid = HEAD - 62.0 * (f / LONG) ** 2
        lean = np.arctan(-2 * 62.0 * f / LONG ** 2)
        p = 2.0 + 5.0 * square
        row, uv = [], []
        for q in range(n + 1):
            a = 2 * np.pi * (q + 0.5) / n
            c, d = np.cos(a), np.sin(a)
            r = (abs(c) ** p + abs(d) ** p) ** (-1 / p)
            across, up = t * r * c, h * r * d
            row.append((f - np.sin(lean) * up, across, mid + np.cos(lean) * up))
            uv.append(((f + LONG) / (2 * LONG) * 0.98 + 0.01, 1 - (10 + q / n * (WOOD - 40)) / SIZE))
        pts.append(row)
        uvs.append(uv)
    b.grid(pts, uvs)
    for k, flip in ((0, True), (-1, False)):
        mid = np.mean(np.array(pts[k][:-1]), 0)
        b.grid([pts[k], [tuple(mid)] * (n + 1)], [uvs[k], [uvs[k][0]] * (n + 1)], flip=flip)


def handle(b):
    n = 12
    #       u     fwd   side
    s = [(BOTTOM, 16, 11), (BOTTOM + 5, 21, 15), (BOTTOM + 30, 22, 16), (BOTTOM + 70, 18.5, 14), (-220, 17, 13), (-60, 17, 13), (110, 17.5, 13), (260, 19, 14), (350, 21, 15.5), (400, 23, 18), (TOP - 4, 25, 20), (TOP, 23, 18)]
    a = np.linspace(0, 2 * np.pi, n + 1)
    pts = [[(fw * np.cos(t), sd * np.sin(t), u) for t in a] for u, fw, sd in s]
    uvs = [[((u - BOTTOM) / (TOP - BOTTOM) * 0.98 + 0.01, 1 - (WOOD + 12 + t / (2 * np.pi) * (SIZE - WOOD - 24)) / SIZE) for t in a] for u, *_ in s]
    b.grid(pts, uvs)
    for k, flip, end in ((0, True, 0.03), (-1, False, 0.60)):
        u = s[k][0]
        b.grid([pts[k], [(0, 0, u)] * (n + 1)], [[(end + 0.02 * np.cos(t), 1 - (WOOD + 250 + 60 * np.sin(t)) / SIZE) for t in a], [(end, 1 - (WOOD + 250) / SIZE)] * (n + 1)], flip=flip)


def paint(out):
    rng = np.random.default_rng(49)
    n = SIZE

    def noise(sx, sy):
        small = rng.random((int(n / sy) + 3, int(n / sx) + 3)).astype(np.float32)
        return ndimage.zoom(small, (n / (small.shape[0] - 1), n / (small.shape[1] - 1)), order=1)[:n, :n] - 0.5

    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    f = np.abs((xx / n - 0.01) / 0.98 * 2 * LONG - LONG)
    blot = noise(110, 110) + 0.6 * noise(40, 40) + 0.35 * noise(12, 12)
    fine = noise(4, 4)
    # Forged steel, nearly black, rusty where the paint is gone, bright at both ends.
    black = np.array([0.150, 0.155, 0.165]) * (1 + 0.35 * blot)[..., None]
    rust = np.array([0.37, 0.185, 0.095]) * (1 + 0.5 * blot + 0.4 * fine)[..., None]
    steel = np.array([0.58, 0.60, 0.62]) * (1 + 0.12 * noise(180, 3) + 0.10 * blot)[..., None]
    old = np.clip((blot + 0.5 * fine - 0.18) / 0.14, 0, 1)
    bright = np.clip((f - 205 + 34 * blot) / 26, 0, 1)
    color = black * (1 - old[..., None]) + rust * old[..., None]
    color = color * (1 - bright[..., None]) + steel * bright[..., None]
    height = 0.5 * blot + 0.35 * fine * (1 - bright) - 0.5 * old
    rough = (0.52 + 0.35 * old + 0.1 * blot) * (1 - bright) + 0.33 * bright
    wood = yy >= WOOD - 14
    along = (xx / n - 0.01) / 0.98 * (TOP - BOTTOM) + BOTTOM
    grain = 0.8 * noise(260, 7) + 0.6 * noise(130, 3) + 0.3 * noise(60, 2)
    w = np.array([0.66, 0.47, 0.285]) * (1 + np.array([0.24, 0.30, 0.38]) * grain[..., None] + 0.10 * blot[..., None])
    # Dark from hands, and in the shade of the head.
    held = np.exp(-((along + 250) / 110) ** 2) + np.exp(-((along - 10) / 120) ** 2)
    w *= (1 - 0.26 * held * (0.8 + blot) - 0.35 * np.clip((along - 385) / 18, 0, 1))[..., None]
    color[wood] = w[wood]
    height[wood] = (grain * 0.6)[wood]
    rough[wood] = (0.62 + 0.08 * grain - 0.14 * held)[wood]
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(out / "pickaxe_color.jpg", quality=92)
    height = ndimage.gaussian_filter(height, 0.8)
    dx, dy = ndimage.sobel(height, 1) / 8 * 2.0, ndimage.sobel(height, 0) / 8 * 2.0
    k = np.sqrt(1 + dx ** 2 + dy ** 2)
    relief = np.stack([-dx / k * 0.5 + 0.5, dy / k * 0.5 + 0.5, rough], -1)
    Image.fromarray((np.clip(relief, 0, 1) * 255).astype(np.uint8)).save(out / "pickaxe_relief.png")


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
    me = bpy.data.meshes.new("pickaxe")
    b.bm.to_mesh(me)
    ob = bpy.data.objects.new("pickaxe", me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(bpy.data.materials.new("pickaxe"))
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=np.radians(35))
    ob.modifiers.new("triangles", "TRIANGULATE").keep_custom_normals = True
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    print("pickaxe:", len(ob.data.polygons), "triangles")
    if a.blend:
        a.blend.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(a.blend.resolve() / "pickaxe.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out / "pickaxe.glb"), export_format="GLB", export_yup=True, export_tangents=True, export_materials="PLACEHOLDER")


if __name__ == "__main__":
    main()
