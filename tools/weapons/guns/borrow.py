"""Takes gun models out of Chris's loot shooter (github.com/Beefnasty96/Loot-shoot-) for this game: only the meshes and the
names of what they are made of, no textures. make.py reads the result, borrowed.blend, through borrowed.py.

    python borrow.py <checkout of Loot-shoot->

Run it again only when the models there change. The M4A1 and what the M16A2 shares with it are Beefnasty96's own model
(assets/weapons/m4a1/source/M4A1_New.blend there); the round handguards come straight from that file, which the loot shooter
replaced with rails. Glock and Remington 700 were built for the loot shooter by its scripts in tools/blender.
Everything stays as it is there: meters, +y to the muzzle, +z up, +x to the right, the bore along y.
"""
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
W = "assets/weapons/"
M4_SCALE = 1.0192475424346954        # m4_dims.json there: what the loot shooter scaled the source model by
TAKE = [
    (W + "m4a1/m4a1.glb", "m4", None),
    (W + "m16a2/m16a2.glb", "m16", ["buttstock", "Handguard", "handguard_cap_front", "barrel"]),
    (W + "glock18/glock18.glb", "g18", None),
    (W + "glock30/glock30.glb", "g30", ["Mag13", "Slide", "Frame", "Barrel"]),
    (W + "r700/r700.glb", "r700", None),
]
SOURCE = (W + "m4a1/source/M4A1_New.blend", "m4src", ["handguard_upper", "handguard_lower", "heeatshield", "magazine", "follower"])


def keep(ob, name, scale=1.0):
    me = ob.data
    me.transform(ob.matrix_world)
    if scale != 1.0:
        for v in me.vertices:
            v.co *= scale
    ob.parent = None
    ob.matrix_world.identity()
    for slot in ob.material_slots:
        if slot.material:
            plain = "is_" + slot.material.name.split(".")[0]
            slot.material = bpy.data.materials.get(plain) or bpy.data.materials.new(plain)
    for layer in list(me.uv_layers):
        me.uv_layers.remove(layer)
    for a in list(me.color_attributes):
        me.color_attributes.remove(a)
    ob.name = me.name = name


def main(root):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    kept = []
    for path, prefix, which in TAKE:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(root, path))
        for ob in [o for o in bpy.data.objects if o not in before]:
            node = ob.name.split(".")[0]
            if ob.type == "MESH" and (which is None or node in which):
                keep(ob, "%s_%s" % (prefix, node.lower()))
                kept.append(ob)
            elif ob.type == "EMPTY" and which is None and ob.name.split(".")[0] in ("SightFront", "SightRear", "EjectionPort", "Muzzle"):
                at = ob.matrix_world.translation.copy()
                ob.parent = None
                ob.matrix_world.identity()
                ob.location = at
                ob.name = "%s_at_%s" % (prefix, node.lower())
                kept.append(ob)
    path, prefix, which = SOURCE
    with bpy.data.libraries.load(os.path.join(root, path)) as (src, dst):
        dst.objects = [n for n in src.objects if n in which]
    for ob in dst.objects:
        bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    for ob in dst.objects:
        keep(ob, "%s_%s" % (prefix, ob.name.lower()), M4_SCALE)
        kept.append(ob)
    for ob in [o for o in bpy.data.objects if o not in kept]:
        bpy.data.objects.remove(ob)
    for _ in range(4):
        bpy.ops.outliner.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)
    for im in list(bpy.data.images):
        bpy.data.images.remove(im)
    for ob in sorted(kept, key=lambda o: o.name):
        print(ob.name, len(ob.data.polygons) if ob.type == "MESH" else tuple(round(c, 4) for c in ob.location))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "borrowed.blend"), compress=True)


if __name__ == "__main__":
    main(sys.argv[1])
