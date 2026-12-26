"""Models and paints the pry bar: a yard of hexagonal steel with a gooseneck claw at one end and a chisel at the other,
its blue paint worn off where it works.

    python3 tools/weapons/pry_bar.py --out game/weapons [--blend DIR]

Writes pry_bar.glb, pry_bar_color.jpg and pry_bar_relief.png (xy: normal, z: roughness), laid out like the fire axe's so
that the same shader draws both: metal in the upper half with the claw at the right. Drawn in millimeters as (f, l, u):
the way the claw points, to the left, and along the bar to the claw. The origin is where the right hand holds it.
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
BOTTOM, NECK = -365.0, 408.0    # the chisel's edge, and where the bar starts to bend
R = 10.0                        # half as thick as the bar
BEND, TURN = 46.0, 2.45         # radius of the gooseneck and how far round it goes (radians)
CLAW, SPLIT = 78.0, 34.0        # length of the claw after the bend, and of the slot in it
ARC = BEND * TURN
LONG = NECK - BOTTOM + ARC + CLAW
BAND = 480                      # pixels of the picture's height that go once round the bar


def spine(s):
    """Place and direction (f, u) at s millimeters from the chisel's edge."""
    if s < NECK - BOTTOM:
        return np.array([0.0, BOTTOM + s]), np.array([0.0, 1.0])
    a = min((s - (NECK - BOTTOM)) / BEND, TURN)
    p = np.array([BEND * (1 - np.cos(a)), NECK + BEND * np.sin(a)])
    d = np.array([np.sin(a), np.cos(a)])
    return p + d * max(s - (NECK - BOTTOM) - ARC, 0.0), d


def section(s):
    """Half the width (l) and half the thickness there."""
    e = LONG - s
    wide = np.interp(s, [0, 12, 60, 110], [17.0, 16.5, 13.0, R])
    thick = np.interp(s, [0, 4, 70, 120], [0.5, 1.6, 8.0, R])
    if e < 130:
        wide = np.interp(e, [0, 20, 70, 130], [18.0, 18.5, 14.0, R])
        thick = np.interp(e, [0, 5, 60, 120], [0.7, 1.8, 6.0, R])
    return wide, thick


def uv(s, around):
    return 0.012 + s / LONG * 0.976, 1 - (8 + around * BAND) / SIZE


def loft(b, stations, hexagon, inner=None):
    """One tube along the bar. inner: +1 or -1 makes only that tine of the claw."""
    pts, uvs = [], []
    for s in stations:
        p, d = spine(s)
        out = np.array([d[1], -d[0]])          # across the bar in the plane of the bend
        w, t = section(s)
        lo, hi = -w, w
        if inner:
            gap = np.interp(LONG - s, [0, SPLIT * 0.8, SPLIT], [6.5, 2.0, 0.2])
            lo, hi = (gap, w) if inner > 0 else (-w, -gap)
        row, tex = [], []
        for k in range(hexagon + 1):
            a = 2 * np.pi * (k + 0.5) / hexagon
            c, n = np.cos(a) / np.cos(np.pi / hexagon), np.sin(a) / np.cos(np.pi / hexagon)
            c, n = np.clip(c, -1, 1), np.clip(n, -1, 1)
            l = (lo + hi) / 2 + (hi - lo) / 2 * c
            q = p + out * t * n
            row.append((q[0], l, q[1]))
            tex.append(uv(s, k / hexagon))
        pts.append(row)
        uvs.append(tex)
    b.grid(pts, uvs)
    for row, s, flip in ((pts[0], stations[0], True), (pts[-1], stations[-1], False)):
        mid = tuple(np.mean(row[:-1], axis=0))
        n = len(row)
        b.grid([row, [mid] * n], [[uv(s, k / n) for k in range(n)], [uv(s, 0.5)] * n], flip=flip)


def paint(out):
    rng = np.random.default_rng(1907)
    n = SIZE

    def noise(sx, sy):
        small = rng.random((int(n / sy) + 3, int(n / sx) + 3)).astype(np.float32)
        return ndimage.zoom(small, (n / (small.shape[0] - 1), n / (small.shape[1] - 1)), order=1)[:n, :n] - 0.5

    xx = np.mgrid[0:n, 0:n][1].astype(np.float32)
    s = (xx / n - 0.012) / 0.976 * LONG
    blot = noise(90, 90) + 0.6 * noise(34, 34) + 0.35 * noise(12, 12)
    fine = noise(4, 4) + 0.5 * noise(2, 2)
    lacquer = np.array([0.055, 0.115, 0.215]) * (1 + 0.25 * blot + 0.12 * fine)[..., None]
    steel = np.array([0.45, 0.455, 0.46]) * (1 + 0.16 * noise(90, 3) + 0.12 * blot + 0.05 * fine)[..., None]
    ends = np.minimum(s, LONG - s)
    hands = np.exp(-((s + BOTTOM) / 55) ** 2) + np.exp(-((s + BOTTOM + 250) / 65) ** 2)
    scratch = np.clip(noise(60, 2) - 0.34, 0, 1) * 6 + np.clip(noise(3, 40) - 0.38, 0, 1) * 6
    wear = np.clip((95 + 70 * blot - ends) / 40, 0, 1)
    wear = np.maximum(wear, np.clip(scratch, 0, 0.85))
    wear = np.maximum(wear, np.clip((0.55 * hands + 0.8 * blot + 0.3 * fine - 0.45) / 0.2, 0, 1) * 0.8)
    color = lacquer * (1 - wear[..., None]) + steel * wear[..., None]
    rust = np.clip((0.9 * blot + 0.7 * fine - 0.42 + 1.4 * wear * (1 - wear)) / 0.18, 0, 1) * 0.8
    color = color * (1 - rust[..., None]) + np.array([0.25, 0.115, 0.05]) * (1 + 0.3 * fine)[..., None] * rust[..., None]
    height = -0.4 * wear - 0.3 * np.minimum(scratch, 1) + 0.35 * rust * fine + 0.12 * noise(9, 9)
    rough = np.clip(0.42 * (1 - wear) + (0.34 + 0.1 * noise(80, 2)) * wear + 0.4 * rust, 0, 1)
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(out / "pry_bar_color.jpg", quality=92)
    height = ndimage.gaussian_filter(height, 0.7)
    dx, dy = ndimage.sobel(height, 1) / 8 * 2.0, ndimage.sobel(height, 0) / 8 * 2.0
    k = np.sqrt(1 + dx ** 2 + dy ** 2)
    relief = np.stack([-dx / k * 0.5 + 0.5, dy / k * 0.5 + 0.5, rough], -1)
    Image.fromarray((np.clip(relief, 0, 1) * 255).astype(np.uint8)).save(out / "pry_bar_relief.png")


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
    root = LONG - SPLIT
    bend = NECK - BOTTOM
    loft(b, [0, 4, 30, 70, 120, 300, 520, bend] + [bend + ARC * k / 9 for k in range(1, 10)] + [bend + ARC + 18, root], 6)
    for tine in (1, -1):
        loft(b, [root - 3, root + 8, LONG - 12, LONG - 5, LONG], 6, tine)
    bmesh.ops.remove_doubles(b.bm, verts=b.bm.verts, dist=1e-6)
    bmesh.ops.dissolve_degenerate(b.bm, edges=b.bm.edges, dist=1e-6)
    bmesh.ops.recalc_face_normals(b.bm, faces=b.bm.faces)
    me = bpy.data.meshes.new("pry_bar")
    b.bm.to_mesh(me)
    ob = bpy.data.objects.new("pry_bar", me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(bpy.data.materials.new("pry_bar"))
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=np.radians(40))
    ob.modifiers.new("triangles", "TRIANGULATE").keep_custom_normals = True
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    print("pry bar:", len(ob.data.polygons), "triangles")
    if a.blend:
        a.blend.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(a.blend.resolve() / "pry_bar.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out / "pry_bar.glb"), export_format="GLB", export_yup=True, export_tangents=True, export_materials="PLACEHOLDER")


if __name__ == "__main__":
    main()
