"""Models and paints the shovel: a round-point digging shovel with a straight ash handle, used but sound.

    python3 tools/weapons/shovel.py --out game/weapons [--blend DIR]

Writes shovel.glb, shovel_color.jpg and shovel_relief.png (xy: normal, z: roughness), laid out like the fire axe's so
that the same shader draws both: metal in the upper half with the tip at the right, wood in the lower half.
Drawn in millimeters as (f, l, u): out of the blade's hollow face, to the left, and along the handle to the tip. The
origin is where the right hand holds it.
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
BOTTOM, SOCKET, STEP, TIP = -165.0, 545.0, 700.0, 1000.0    # along the handle
WOOD_END = 640.0                # the handle goes into the socket up to here
PX = 2.08                       # metal: pixels per millimeter
MID = 255.0                     # metal: the picture's middle line
WOOD_Y, WOOD_H = 545, 460       # where the handle's bark is in the picture
# Half the blade's width, by the distance below the step.
WIDTH = [(0, 100), (12, 104), (60, 109), (120, 110), (160, 106), (192, 97), (220, 84.5), (245, 68), (266, 49), (282, 30), (292, 15), (298, 5), (300, 0.5)]


def metal_uv(l, u):
    return (20 + (u - SOCKET + 10) * PX) / SIZE, 1 - (MID - l * PX) / SIZE


def dish(l, s):
    """The blade's face: hollow across, and its tip lifts forward."""
    deep = 21.0 * np.interp(s, [0, 60, 220, 300], [0.75, 1.0, 0.9, 0.35])
    return -4.0 - deep * (1 - min((abs(l) / 105.0) ** 1.8, 1.4)) + 30.0 * (s / 300.0) ** 1.7


def blade(b):
    across = np.array([-1, -0.9, -0.72, -0.5, -0.25, 0, 0.25, 0.5, 0.72, 0.9, 1])
    for face in (1, -1):
        pts = [[(dish(k * w, s) + face * (1.3 if s < 280 else 0.7), k * w, STEP + s) for k in across] for s, w in WIDTH]
        b.grid(pts, [[metal_uv(p[1], p[2]) for p in r] for r in pts], flip=face < 0)
    for side in (-1, 1):
        rim = [[(dish(side * w, s) + d * (1.3 if s < 280 else 0.7), side * w, STEP + s) for d in (1, -1)] for s, w in WIDTH]
        b.grid(rim, [[metal_uv(p[1] * 0.985, p[2]) for p in r] for r in rim], flip=side < 0)
        # The step for the foot: the top edge is turned back.
        ls = np.linspace(26, 100, 6) * side
        for d, flip in ((0.0, side > 0), (-2.4, side < 0)):
            top = [[(dish(l, 0) + 1.3 - o, l, STEP + d + r) for l in ls] for o, r in ((0, 0), (5, 3.0), (17, 3.5))]
            b.grid(top, [[metal_uv(p[1], STEP + 4 + i * 5) for p in r] for i, r in enumerate(top)], flip=flip)
        end = [[(dish(100 * side, 0) + 1.3 - o, 100 * side, STEP + d + r) for d in (0.0, -2.4)] for o, r in ((0, 0), (5, 3.0), (17, 3.5))]
        b.grid(end, [[metal_uv(p[1], p[2]) for p in r] for r in end], flip=side > 0)


def tube(b, stations, uv, n=14):
    """stations: (u, half depth, half width, how far forward)."""
    a = np.linspace(0, 2 * np.pi, n + 1)
    pts = [[(o + rf * np.cos(t), rl * np.sin(t), u) for t in a] for u, rf, rl, o in stations]
    b.grid(pts, [[uv(t, rl, u) for t in a] for u, rf, rl, o in stations])
    return pts


def socket(b):
    """The tube around the handle, which flattens into a ridge down the blade."""
    s = [(SOCKET, 19.0, 19.0, 0.0), (SOCKET + 4, 20.2, 20.2, 0.0), (610, 21.0, 21.0, 0.0), (665, 21.0, 22.5, -1.0), (STEP, 18.5, 26.0, -6.0)]
    s += [(STEP + d, rf, rl, dish(0, d)) for d, rf, rl in ((30, 14.0, 27.0), (62, 9.0, 23.0), (95, 5.0, 16.0), (125, 1.0, 6.0))]
    tube(b, s, lambda t, rl, u: metal_uv(rl * np.sin(t) * 1.4, u))
    # Its lip, as thick as the steel.
    a = np.linspace(0, 2 * np.pi, 15)
    lip = [[(r * np.cos(t), r * np.sin(t), SOCKET) for t in a] for r in (16.5, 19.0)]
    b.grid(lip, [[metal_uv(p[1], SOCKET + 1) for p in r] for r in lip])


def handle(b):
    s = [(BOTTOM, 9, 9, 0), (BOTTOM + 3, 14.5, 14.5, 0), (BOTTOM + 10, 17.5, 17.5, 0), (BOTTOM + 40, 18.2, 18.2, 0), (-40, 17.2, 17.2, 0), (80, 16.8, 16.8, 0), (260, 17.4, 17.4, 0),
         (430, 18.2, 18.2, 0), (SOCKET - 12, 18.4, 18.4, 0), (SOCKET + 8, 16.8, 16.8, 0), (WOOD_END, 16.0, 16.0, 0)]

    def uv(t, _rl, u):
        return (u - BOTTOM) / (WOOD_END - BOTTOM) * 0.97 + 0.015, 1 - (WOOD_Y + 6 + t / (2 * np.pi) * (WOOD_H - 12)) / SIZE
    pts = tube(b, s, uv)
    n = len(pts[0])
    b.grid([pts[0], [(0, 0, BOTTOM)] * n], [[uv(k * 0.3, 0, BOTTOM + 2) for k in range(n)], [uv(1.0, 0, BOTTOM + 6)] * n], flip=True)


def paint(out):
    rng = np.random.default_rng(1874)
    n = SIZE

    def noise(sx, sy):
        small = rng.random((int(n / sy) + 3, int(n / sx) + 3)).astype(np.float32)
        return ndimage.zoom(small, (n / (small.shape[0] - 1), n / (small.shape[1] - 1)), order=1)[:n, :n] - 0.5

    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    u, l = (xx - 20) / PX + SOCKET - 10, (MID - yy) / PX
    s = u - STEP
    blot = noise(110, 110) + 0.6 * noise(38, 38) + 0.35 * noise(12, 12)
    fine = noise(4, 4) + 0.5 * noise(2, 2)
    scratch = np.clip(noise(150, 2) - 0.30, 0, 1) * 5 + np.clip(noise(70, 2) - 0.36, 0, 1) * 6
    # The steel is lacquered nearly black; digging has polished the lower part of the blade.
    lacquer = np.array([0.115, 0.122, 0.125]) * (1 + 0.25 * blot + 0.15 * fine)[..., None]
    steel = np.array([0.50, 0.51, 0.52]) * (1 + 0.16 * noise(120, 2) + 0.10 * blot + 0.05 * fine)[..., None]
    wear = np.clip((s - 118 + 62 * blot + 0.0018 * l * l) / 46, 0, 1)
    wear = np.maximum(wear, np.clip(scratch * np.clip((s + 20) / 120, 0.15, 1), 0, 0.8))
    edge = np.interp(s, [p[0] for p in WIDTH], [p[1] for p in WIDTH]) - np.abs(l)
    wear = np.where(s > 0, np.maximum(wear, np.clip((5 + 4 * blot - edge) / 3, 0, 1)), wear)
    color = lacquer * (1 - wear[..., None]) + steel * wear[..., None]
    # Rust in the worn edge of the lacquer, and dry soil that never quite comes off.
    rust = np.clip((0.9 * blot + 0.7 * fine - 0.52 + 0.35 * wear * (1 - wear) * 4) / 0.16, 0, 1) * 0.75
    color = color * (1 - rust[..., None]) + np.array([0.27, 0.125, 0.055]) * (1 + 0.3 * fine)[..., None] * rust[..., None]
    soil = np.clip((noise(60, 42) + 0.7 * noise(16, 16) + 0.5 * fine - 0.16 + 0.22 * np.exp(-((s - 40) / 60) ** 2) - 0.004 * np.maximum(s - 150, 0)) / 0.2, 0, 1) * (s > -8) * 0.85
    color = color * (1 - soil[..., None]) + np.array([0.31, 0.225, 0.14]) * (1 + 0.35 * fine + 0.2 * blot)[..., None] * soil[..., None]
    height = 0.30 * fine * soil + 0.8 * soil - 0.35 * scratch * (1 - soil) - 0.4 * wear + 0.25 * rust * fine
    rough = 0.46 * (1 - wear) + (0.33 + 0.12 * noise(80, 2)) * wear + 0.35 * rust
    rough = np.clip(rough, 0, 1) * (1 - soil) + 0.95 * soil
    # The handle: ash gone gray and brown, darker and smoother where hands hold it.
    wood = yy >= WOOD_Y - 20
    along = (xx / n - 0.015) / 0.97 * (WOOD_END - BOTTOM) + BOTTOM
    grain = 0.8 * noise(420, 8) + 0.6 * noise(220, 4) + 0.35 * noise(90, 2)
    pores = np.clip(noise(40, 2) - 0.27, 0, 1) * 1.8
    w = np.array([0.63, 0.485, 0.325]) * (1 + np.array([0.22, 0.28, 0.35]) * grain[..., None] + 0.12 * blot[..., None] - 0.6 * pores[..., None])
    hands = np.exp(-((along - 0) / 75) ** 2) + np.exp(-((along - 365) / 85) ** 2)
    w *= (1 - 0.30 * hands * (1 + 0.5 * blot))[..., None] * np.array([1.0, 0.97, 0.93]) ** hands[..., None]
    smear = np.clip((noise(70, 40) + 0.6 * fine + 0.4 * noise(20, 12) - 0.30) / 0.2, 0, 1) * np.clip((along - 330) / 200, 0.1, 0.8)
    w = w * (1 - smear[..., None]) + np.array([0.31, 0.225, 0.14]) * smear[..., None]
    w *= (1 - 0.35 * np.clip((along - (SOCKET - 10)) / 12, 0, 1))[..., None]
    color[wood], height[wood] = w[wood], (0.55 * grain - 0.4 * pores + 0.3 * smear)[wood]
    rough[wood] = (0.66 + 0.08 * grain - 0.16 * hands + 0.2 * smear)[wood]
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(out / "shovel_color.jpg", quality=92)
    height = ndimage.gaussian_filter(height, 0.7)
    dx, dy = ndimage.sobel(height, 1) / 8 * 2.0, ndimage.sobel(height, 0) / 8 * 2.0
    k = np.sqrt(1 + dx ** 2 + dy ** 2)
    relief = np.stack([-dx / k * 0.5 + 0.5, dy / k * 0.5 + 0.5, rough], -1)
    Image.fromarray((np.clip(relief, 0, 1) * 255).astype(np.uint8)).save(out / "shovel_relief.png")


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
    blade(b)
    socket(b)
    handle(b)
    bmesh.ops.remove_doubles(b.bm, verts=b.bm.verts, dist=1e-6)
    bmesh.ops.dissolve_degenerate(b.bm, edges=b.bm.edges, dist=1e-6)
    me = bpy.data.meshes.new("shovel")
    b.bm.to_mesh(me)
    ob = bpy.data.objects.new("shovel", me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(bpy.data.materials.new("shovel"))
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=np.radians(40))
    ob.modifiers.new("triangles", "TRIANGULATE").keep_custom_normals = True
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    print("shovel:", len(ob.data.polygons), "triangles")
    if a.blend:
        a.blend.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(a.blend.resolve() / "shovel.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out / "shovel.glb"), export_format="GLB", export_yup=True, export_tangents=True, export_materials="PLACEHOLDER")


if __name__ == "__main__":
    main()
