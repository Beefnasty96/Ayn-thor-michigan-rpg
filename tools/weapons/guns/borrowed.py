"""Meshes from Chris's loot shooter (see borrow.py) as parts of this game: turned to (f, l, u) in millimeters, every material
swapped for one of the kit's looks, so they get the same flat colors, worn edges and shade as everything built here."""
import os

import bmesh
import bpy
import numpy as np

from kit import NAMES, Part

_objects = {}


def _all():
    if not _objects:
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "borrowed.blend")
        with bpy.data.libraries.load(path) as (src, dst):
            dst.objects = list(src.objects)
        for ob in dst.objects:
            _objects[ob.name] = ob
            ob.name = "from " + ob.name          # (the parts made of them get these names)
            if ob.data:
                ob.data.name = ob.name
    return _objects


def at(name, shift=(0.0, 0.0, 0.0), scale=(1.0, 1.0, 1.0)):
    """A place of the loot shooter's model, as (f, l, u)."""
    x, y, z = _all()[name].location
    return (y * 1000 * scale[0] + shift[0], -x * 1000 * scale[1] + shift[1], z * 1000 * scale[2] + shift[2])


def take(names, looks, shift=(0.0, 0.0, 0.0), scale=(1.0, 1.0, 1.0), keep=None, worn=1.7, into=None):
    """The meshes `names` as one part. looks: material name there (without "is_") -> look here, None leaves those faces out.
    keep(f, l, u, material) -> False drops a face by its middle. worn: faces narrower than this many millimeters between
    wider ones count as edges and get the brighter color of wear; 0 for none."""
    part = into or Part()
    for name in [names] if isinstance(names, str) else names:
        ob = _all()[name]
        me = ob.data
        bm = bmesh.new()
        look = bm.faces.layers.int.new("look")
        mats = [(s.material.name[3:] if s.material else "") for s in ob.material_slots]
        vs = {}
        for p in me.polygons:
            m = mats[p.material_index] if mats else ""
            if m not in looks:
                raise KeyError("%s: no look for %s" % (name, m))
            if looks[m] is None:
                continue
            co = [(me.vertices[i].co.y * 1000 * scale[0] + shift[0], -me.vertices[i].co.x * 1000 * scale[1] + shift[1], me.vertices[i].co.z * 1000 * scale[2] + shift[2]) for i in p.vertices]
            if keep and not keep(*np.mean(co, axis=0), m):
                continue
            for i, c in zip(p.vertices, co):
                if i not in vs:
                    vs[i] = bm.verts.new(c)
            try:
                f = bm.faces.new([vs[i] for i in p.vertices])
            except ValueError:
                continue
            f[look] = NAMES.index(looks[m])
            f.material_index = f[look]
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.01)
        # Triangles of one flat face become that face again, so that it gets one color and its narrow neighbors can be told.
        bmesh.ops.dissolve_limit(bm, angle_limit=np.radians(0.6), verts=bm.verts, edges=bm.edges, delimit={"MATERIAL", "SHARP"})
        bm.normal_update()
        edge = set()
        if worn > 0:
            dark = NAMES.index("dark")
            for f in bm.faces:
                if f[look] == dark or len(f.verts) < 3:
                    continue
                long = max(e.calc_length() for e in f.edges)
                if long < 0.5 or f.calc_area() / long > worn:
                    continue
                # A strip between two faces that are wider and meet it at an angle: a chamfer.
                near = [g for e in f.edges if e.calc_length() > long * 0.6 for g in e.link_faces if g is not f]
                wide = [g for g in near if g.calc_area() / max(e.calc_length() for e in g.edges) > worn * 1.5 and 0.15 < f.normal.angle(g.normal, 0.0) < 1.45]
                if len(wide) >= 2:
                    edge.add(f)
        copy = {}
        for f in bm.faces:
            out = []
            for v in f.verts:
                if v not in copy:
                    copy[v] = part.bm.verts.new(v.co)
                out.append(copy[v])
            try:
                g = part.bm.faces.new(out)
            except ValueError:
                continue
            g[part.look] = f[look]
            g[part.edge] = 1.0 if f in edge else 0.0
        bm.free()
    return part
