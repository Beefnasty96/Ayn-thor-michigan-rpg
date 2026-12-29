"""Models the guns one can customize: every part is a mesh of its own, and the game puts them together (gun_model.gd).

    pip install -r tools/characters/requirements.txt     # bpy is Blender as a Python module
    python3 tools/weapons/guns/make.py --out game/weapons [--blend DIR] [--view DIR [--only g17,m4]]

Writes guns.glb. Meshes are called <gun>_<part>, places where something is put on at_<gun>_<place>; parts that go on several guns
have their own zero where they are fastened. In the game forward is -Z, and the origin of a gun is where the web of the
hand sits. --view renders pictures to look at.
"""
import argparse
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import ar  # noqa: E402
import sporting as sp  # noqa: E402
import glocks  # noqa: E402
import kit  # noqa: E402
import rifles as r  # noqa: E402

GRIP = {"g17": (18.0, 0, -24.0), "g21": (18.7, 0, -24.0), "ar": (-6.0, 0, -57.0), "r22": (-46.0, 0, -6.0), "r700": (-68.0, 0, -17.0), "r870": (-42.0, 0, -12.0)}
HERE = (0.0, 0.0, 0.0)


def everything():
    """name -> (Part, origin), and place -> (at, origin)."""
    parts, places = {}, {}
    for name, s in (("g17", glocks.G17), ("g21", glocks.G21)):
        o = GRIP[name]
        parts[f"{name}_slide"] = glocks.slide(s), o
        parts[f"{name}_slide_cut"] = glocks.slide(s, True), o
        parts[f"{name}_frame"] = glocks.frame(s), o
        parts[f"{name}_well"] = glocks.well(s), o
        parts[f"{name}_sleeve"] = glocks.sleeve(s), o
        parts[f"{name}_trigger"] = glocks.trigger(s), o
        parts[f"{name}_trigger_race"] = glocks.trigger(s, True), o
        for kind in ("", "_night", "_tall", "_fiber"):
            parts[f"{name}_sights{kind}"] = glocks.sights(s, kind[1:]), o
        parts[f"{name}_reflex"] = glocks.reflex(s), o
        for kind in ("factory", "threaded", "long"):
            b, end = glocks.barrel(s, name, kind)
            parts[f"{name}_barrel_{kind}"] = b, o
            places[f"at_{name}_barrel_{kind}_end"] = (end, 0, s["bore"]), o
        for kind in ("std", "plus", "mid", "long", "drum"):
            if name == "g21" and kind in ("drum", "mid"):
                continue
            m = glocks.magazine(s, name, kind)
            parts[f"{name}_mag_{kind}"] = m, o
            f, u = _low(m)
            places[f"at_{name}_mag_{kind}_foot"] = (f, 0, u), o
        places[f"at_{name}_rail"] = (178.5 * s["sf"] - 4, 0, -17.2), o
        places[f"at_{name}_port"] = (90 * s["sf"], -8, s["h"] - 4), o
        places[f"at_{name}_sight"] = (14 * s["sf"], 0, s["h"] + 4.4), o
        places[f"at_{name}_reflex"] = (41, 0, s["h"] + 13.0), o
    parts["suppressor_9"] = glocks.suppressor(17.5, 172, 4.5), HERE
    parts["suppressor_45"] = glocks.suppressor(17.8, 218, 5.8), HERE
    parts["comp_9"] = glocks.compensator(25.0, 25.0, 4.5), HERE
    parts["comp_45"] = glocks.compensator(28.0, 27.0, 5.8), HERE
    parts["pistol_light"] = glocks.pistol_light(), HERE
    parts["pistol_laser"] = glocks.pistol_light(True), HERE
    _long(parts, places)
    # Empty cases, and whole rounds for the hand that loads.
    for name, (rad, long, neck) in {"case_9": (4.95, 19.2, 0), "case_45": (6.05, 22.8, 0), "case_22": (2.9, 15.0, 0), "case_556": (4.8, 44.7, 3.2), "case_308": (6.0, 51.2, 4.3)}.items():
        c = kit.Part().tube([(-long / 2, rad), (-long / 2 + 1.0, rad)], "brass", n=8)
        c.tube([(-long / 2 + 1, rad * 0.86), (-long / 2 + 2, rad * 0.86)], "brass", n=8)
        if neck:
            c.tube([(-long / 2 + 2, rad), (long / 2 - 11, rad * 0.96), (long / 2 - 7, neck), (long / 2, neck)], "brass", n=8)
            c.pit(long / 2, 0, 0, neck * 0.85, neck, 3, 8)
        else:
            c.tube([(-long / 2 + 2, rad), (long / 2, rad * 0.97)], "brass", n=8)
            c.pit(long / 2, 0, 0, rad * 0.84, rad, 3, 8)
        parts[name] = c, HERE
    parts["case_12"] = r.shell(True), HERE
    parts["round_12"] = r.shell(), HERE
    parts["choke"] = kit.Part().tube([(0, 9.6), (46, 9.6)], "steel", n=12, bevel=0.4).tube([(46, 10.4), (58, 10.4)], "bright", n=12, bevel=0.4), HERE
    parts["bead"] = kit.Part().box(-6, 6, -3, 3, 0, 2, "steel").tube([(-3, 2.4), (3, 2.4)], "brass", u=4, n=8), HERE
    parts["round_308"] = r.round308(), HERE
    return parts, places


def _long(parts, places):
    o = GRIP["ar"]
    parts["ar_lower"] = ar.lower(), o
    parts["ar_upper_flat"] = ar.upper_flat(), o
    parts["ar_upper_a2"] = ar.upper_a2(), o
    parts["ar_handle"] = ar.handle(), o
    parts["ar_bolt"] = ar.bolt(), o
    parts["ar_charge"] = ar.charge(), o
    parts["ar_charge_wide"] = ar.charge(True), o
    parts["ar_trigger"] = ar.trigger(), o
    parts["ar_trigger_race"] = ar.trigger(True), o
    for kind in ("a2", "round", "moe"):
        parts[f"ar_grip_{kind}"] = ar.grip(kind), o
    for kind in ("m4", "a2", "wide", "slim", "pdw", "precise"):
        st = ar.stock(kind)
        parts[f"ar_stock_{kind}"] = st, o
        f, u = _back(st)
        places[f"at_ar_stock_{kind}_butt"] = (f, 0, u), o
    for kind in ar.BARRELS:
        b, end = ar.barrel(kind)
        parts[f"ar_barrel_{kind}"] = b, o
        places[f"at_ar_barrel_{kind}_end"] = (end, 0, 0), o
        places[f"at_ar_barrel_{kind}_gas"] = (ar.GAS[kind], 0, 0), o
    parts["ar_front"] = ar.front(), HERE
    parts["ar_block"] = ar.front(True), HERE
    for kind, sizes in {"plain": ("carbine", "rifle"), "moe": ("carbine", "rifle"), "quad": ("carbine", "rifle"), "free": ("cqb", "rifle")}.items():
        for size in sizes:
            part, rail = ar.guard(kind, size)
            parts[f"ar_guard_{kind}_{size}"] = part, o
            f = 300.0 if size != "rifle" else 330.0
            places[f"at_ar_guard_{kind}_{size}_hold"] = (f, 0, _low(part, f - 25, f + 25)[1]), o
            if rail:
                places[f"at_ar_guard_{kind}_{size}_under"] = (rail[0] - (40 if kind in ("quad", "moe") else 90), 0, rail[1]), o
                places[f"at_ar_guard_{kind}_{size}_bipod"] = (rail[0] - 14, 0, rail[1]), o
                places[f"at_ar_guard_{kind}_{size}_side"] = (rail[0], rail[2], 1.0 if kind == "moe" else 0.0), o
            places[f"at_ar_guard_{kind}_{size}_front"] = ({"carbine": 356.0, "rifle": 516.0, "cqb": 412.0}[size], 0, ar.TOP), o
    for kind in ("20", "30", "30p", "40", "60", "100"):
        m = ar.mag(kind)
        parts[f"ar_mag_{kind}"] = m, o
        f, u = _low(m)
        places[f"at_ar_mag_{kind}_foot"] = (f, 0, u), o
    places["at_ar_port"] = (134, -16, 2), o
    places["at_ar_rear"] = (22, 0, ar.TOP), o
    places["at_ar_optic"] = (108, 0, ar.TOP), o
    places["at_ar_optic_a2"] = (92, 0, 63.0), o              # on the fixed carry handle
    parts["flip_rear"] = ar.flip_rear(), HERE
    parts["flip_front"] = ar.flip_front(), HERE
    parts["optic_dot"] = r.dot(), HERE
    parts["optic_holo"] = r.holo(), HERE
    parts["optic_acog"] = r.acog(), HERE
    for kind in ("hunting", "long", "combat"):
        parts[f"optic_{kind}"] = r.scope(kind), HERE
    parts["fore_vertical"] = r.fore_vertical(), HERE
    parts["fore_angled"] = r.fore_angled(), HERE
    parts["fore_stubby"] = r.fore_stubby(), HERE
    parts["bipod"] = r.bipod(), HERE
    parts["optic_micro"] = r.dot_micro(), HERE
    parts["rail_light"] = r.rail_light(), HERE
    parts["rail_laser"] = r.rail_light(True), HERE
    parts["hider_556"] = ar.hider(), HERE
    parts["brake_556"] = r.brake(), HERE
    parts["hider_22"] = r.flash_hider(9.4, 34, 3.0), HERE
    parts["brake_308"] = r.brake(13.5, 62, 5.0), HERE
    parts["suppressor_556"] = glocks.suppressor(19.0, 158, 3.4), HERE
    parts["suppressor_556_short"] = glocks.suppressor(20.5, 104, 3.4), HERE
    parts["hider_prong"] = r.prongs(), HERE
    parts["suppressor_22"] = glocks.suppressor(13.0, 130, 3.0), HERE
    parts["suppressor_308"] = glocks.suppressor(20.5, 200, 4.6), HERE

    o = GRIP["r22"]
    parts["r22_receiver"] = sp.r22_receiver(), o
    parts["r22_rail"] = sp.r22_rail(), o
    parts["r22_bolt"] = sp.r22_bolt(), o
    parts["r22_trigger"] = sp.r22_trigger(), o
    parts["r22_trigger_race"] = sp.r22_trigger(True), o
    for kind in sp.R22_BARRELS:
        b, end = sp.r22_barrel(kind)
        parts[f"r22_barrel_{kind}"] = b, o
        places[f"at_r22_barrel_{kind}_end"] = (end, 0, 0), o
        for style in ("", "_fiber", "_peep"):
            part, line = sp.r22_sights(kind, style[1:])
            parts[f"r22_sights{style}_{kind}"] = part, o
            places[f"at_r22_sights{style}_{kind}_line"] = (line[0], 0, line[1]), o
    for kind in ("birch", "synthetic", "target", "folding"):
        _stock(parts, places, f"r22_stock_{kind}", sp.r22_stock(kind), o)
    for kind in ("10", "15", "25", "50"):
        part, foot = sp.r22_mag(kind)
        parts[f"r22_mag_{kind}"] = part, o
        places[f"at_r22_mag_{kind}_foot"] = (foot[0], 0, foot[1]), o
    places["at_r22_port"] = (110, -16, 6), o
    places["at_r22_optic"] = (76, 0, 27.5), o
    places["at_r22_bolt"] = (126, -28, 5), o

    o = GRIP["r700"]
    parts["r700_receiver"] = sp.r700_receiver(), o
    parts["r700_floor"] = sp.r700_floor(), o
    parts["r700_well"] = sp.r700_well(), o
    parts["r700_bolt"] = sp.r700_bolt(), o
    parts["r700_bolt_knob"] = sp.r700_bolt("big"), o
    parts["r700_rail"] = sp.r700_rail(), o
    parts["r700_trigger"] = sp.r700_trigger(), o
    parts["r700_trigger_race"] = sp.r700_trigger(True), o
    for kind in sp.R700_BARRELS:
        b, end = sp.r700_barrel(kind)
        parts[f"r700_barrel_{kind}"] = b, o
        part, line = sp.r700_sights(kind)
        parts[f"r700_sights_{kind}"] = part, o
        places[f"at_r700_sights_{kind}_line"] = (line[0], 0, line[1]), o
        places[f"at_r700_barrel_{kind}_end"] = (end, 0, 0), o
    for kind in ("walnut", "synthetic", "tactical", "chassis"):
        _stock(parts, places, f"r700_stock_{kind}", sp.r700_stock(kind), o)
    for kind in ("5", "10"):
        part, foot = sp.r700_mag(kind)
        parts[f"r700_mag_{kind}"] = part, o
        places[f"at_r700_mag_{kind}_foot"] = (foot[0], 0, foot[1]), o
    places["at_r700_port"] = (88, -12, 6), o
    places["at_r700_optic"] = (96, 0, 27.2), o
    places["at_r700_bore"] = (0, 0, 0), o

    o = GRIP["r870"]
    parts["r870_receiver"] = sp.r870_receiver(), o
    parts["r870_bolt"] = sp.r870_bolt(), o
    parts["r870_trigger"] = sp.r870_trigger(), o
    parts["r870_trigger_race"] = sp.r870_trigger(True), o
    part, line = sp.r870_ghost()
    parts["r870_ghost"] = part, o
    places["at_r870_ghost_line"] = (line[0], 0, line[1]), o
    parts["r870_rail"] = sp.r870_rail(), o
    parts["r870_saddle"] = sp.r870_saddle(), o
    parts["r870_shield"] = sp.r870_shield(), o
    for kind in sp.R870_BARRELS:
        b, end, line = sp.r870_barrel(kind)
        parts[f"r870_barrel_{kind}"] = b, o
        parts[f"r870_post_{kind}"] = sp.r870_post(kind), o
        places[f"at_r870_barrel_{kind}_end"] = (end, 0, 0), o
        places[f"at_r870_barrel_{kind}_line"] = (line[0], 0, line[1]), o
    for kind in ("4", "6", "8"):
        parts[f"r870_tube_{kind}"] = sp.r870_tube(kind), o
    for kind in ("walnut", "synthetic", "rail", "light"):
        part, rail, lamp = sp.r870_pump(kind)
        parts[f"r870_pump_{kind}"] = part, o
        if rail:
            places[f"at_r870_pump_{kind}_under"] = (rail[0] - 40, 0, rail[1]), o
            places[f"at_r870_pump_{kind}_side"] = (rail[0], rail[2], sp.R870_TUBE), o
        if lamp:
            places[f"at_r870_pump_{kind}_lamp"] = (lamp[0], 0, lamp[1]), o
    for kind in ("walnut", "synthetic", "tactical", "grip", "folding"):
        _stock(parts, places, f"r870_stock_{kind}", sp.r870_stock(kind), o)
    places["at_r870_port"] = (146, -21, 0), o
    places["at_r870_load"] = (140, 0, -50), o
    places["at_r870_optic"] = (108, 0, 27.0), o


def _low(part, f0=None, f1=None, deep=8.0):
    """The lowest of a part between f0 and f1, as (the middle of what is within `deep` of it, how low)."""
    vs = [v.co for v in part.bm.verts if (f0 is None or v.co[0] >= f0) and (f1 is None or v.co[0] <= f1)]
    if not vs:                           # nothing has a corner there: the nearest ones then
        mid = (f0 + f1) / 2
        near = sorted(part.bm.verts, key=lambda v: abs(v.co[0] - mid))[:24]
        vs = [v.co for v in near]
    low = min(v[2] for v in vs)
    fs = [v[0] for v in vs if v[2] < low + deep]
    return (min(fs) + max(fs)) / 2, low


def _back(part):
    """The middle of the butt of a stock."""
    far = min(v.co[0] for v in part.bm.verts)
    us = [v.co[2] for v in part.bm.verts if v.co[0] < far + 8]
    return far, (min(us) + max(us)) / 2


def _stock(parts, places, name, made, o):
    """A stock and what the game needs to know about it."""
    part, more = made
    parts[name] = part, o
    for what, at in more.items():
        places[f"at_{name}_{what}"] = (at[0], 0, at[1]), o


# What the pictures of --view show: gun -> the parts on it, those at a place as (part, place).
SHOWN = {
    "g17": ["g17_slide", "g17_frame", "g17_trigger", "g17_sights", "g17_barrel_factory", "g17_mag_std"],
    "g17_dressed": ["g17_slide_cut", "g17_frame", "g17_well", "g17_sleeve", "g17_trigger_race", "g17_reflex", "g17_barrel_threaded", "g17_mag_mid", ("suppressor_9", "at_g17_barrel_threaded_end"), ("pistol_light", "at_g17_rail")],
    "g21": ["g21_slide", "g21_frame", "g21_trigger", "g21_sights_tall", "g21_barrel_factory", "g21_mag_plus"],
    "g21_dressed": ["g21_slide", "g21_frame", "g21_trigger", "g21_sights_night", "g21_barrel_threaded", "g21_mag_long", ("comp_45", "at_g21_barrel_threaded_end"), ("pistol_laser", "at_g21_rail")],
    "m4": ["ar_lower", "ar_upper_flat", "ar_handle", "ar_bolt", "ar_charge", "ar_trigger", "ar_grip_a2", "ar_stock_m4", "ar_barrel_14", ("ar_front", "at_ar_barrel_14_gas"), "ar_guard_plain_carbine", "ar_mag_30",
           ("hider_556", "at_ar_barrel_14_end")],
    "m4_dressed": ["ar_lower", "ar_upper_flat", "ar_bolt", "ar_charge_wide", "ar_trigger_race", "ar_grip_moe", "ar_stock_slim", "ar_barrel_16", ("ar_block", "at_ar_barrel_16_gas"), "ar_guard_free_rifle", "ar_mag_30p",
           ("suppressor_556", "at_ar_barrel_16_end"), ("optic_combat", "at_ar_optic"), ("fore_vertical", "at_ar_guard_free_rifle_under"), ("rail_light", "at_ar_guard_free_rifle_side")],
    "m4_ris": ["ar_lower", "ar_upper_flat", "ar_bolt", "ar_charge", "ar_trigger", "ar_grip_round", "ar_stock_wide", "ar_barrel_10", ("ar_front", "at_ar_barrel_10_gas"), "ar_guard_quad_carbine", "ar_mag_60",
           ("brake_556", "at_ar_barrel_10_end"), ("optic_holo", "at_ar_optic"), ("flip_rear", "at_ar_rear"), ("fore_angled", "at_ar_guard_quad_carbine_under"), ("rail_laser", "at_ar_guard_quad_carbine_side")],
    "m4_new": ["ar_lower", "ar_upper_flat", "ar_bolt", "ar_charge", "ar_trigger", "ar_grip_a2", "ar_stock_m4", "ar_barrel_14", ("ar_front", "at_ar_barrel_14_gas"), "ar_guard_quad_carbine", "ar_mag_30",
        ("hider_prong", "at_ar_barrel_14_end"), ("optic_micro", "at_ar_optic"), ("bipod", "at_ar_guard_quad_carbine_bipod"), ("fore_stubby", "at_ar_guard_quad_carbine_under"), ("flip_rear", "at_ar_rear")],
    "m4_moe": ["ar_lower", "ar_upper_flat", "ar_bolt", "ar_charge", "ar_trigger", "ar_grip_moe", "ar_stock_pdw", "ar_barrel_14", ("ar_front", "at_ar_barrel_14_gas"), "ar_guard_moe_carbine", "ar_mag_100",
           ("hider_556", "at_ar_barrel_14_end"), ("optic_dot", "at_ar_optic"), ("fore_vertical", "at_ar_guard_moe_carbine_under"), ("rail_light", "at_ar_guard_moe_carbine_side")],
    "m16": ["ar_lower", "ar_upper_a2", "ar_bolt", "ar_charge", "ar_trigger", "ar_grip_a2", "ar_stock_a2", "ar_barrel_20", ("ar_front", "at_ar_barrel_20_gas"), "ar_guard_plain_rifle", "ar_mag_20", ("hider_556", "at_ar_barrel_20_end")],
    "m16_acog": ["ar_lower", "ar_upper_a2", "ar_bolt", "ar_charge", "ar_trigger", "ar_grip_a2", "ar_stock_precise", "ar_barrel_18", ("ar_front", "at_ar_barrel_18_gas"), "ar_guard_quad_rifle", "ar_mag_40", ("hider_556", "at_ar_barrel_18_end"), ("optic_acog", "at_ar_optic_a2")],
    "r22": ["r22_receiver", "r22_bolt", "r22_trigger", "r22_barrel_sporter", "r22_sights_sporter", "r22_stock_birch", "r22_mag_10"],
    "r22_dressed": ["r22_receiver", "r22_bolt", "r22_rail", "r22_trigger_race", "r22_barrel_threaded", "r22_stock_folding", "r22_mag_25", ("suppressor_22", "at_r22_barrel_threaded_end"), ("optic_dot", "at_r22_optic")],
    "r22_plastic": ["r22_receiver", "r22_bolt", "r22_trigger", "r22_barrel_sporter", "r22_sights_peep_sporter", "r22_stock_synthetic", "r22_mag_15"],
    "r22_target": ["r22_receiver", "r22_bolt", "r22_rail", "r22_trigger", "r22_barrel_bull", "r22_stock_target", "r22_mag_50", ("optic_hunting", "at_r22_optic")],
    "r700": ["r700_receiver", "r700_floor", "r700_bolt", "r700_trigger", "r700_barrel_sporter", "r700_sights_sporter", "r700_stock_walnut"],
    "r700_scope": ["r700_receiver", "r700_floor", "r700_bolt", "r700_trigger", "r700_barrel_heavy", "r700_stock_synthetic", "r700_rail", ("optic_hunting", "at_r700_optic")],
    "r700_tactical": ["r700_receiver", "r700_well", "r700_bolt_knob", "r700_trigger", "r700_barrel_fluted", "r700_stock_tactical", "r700_rail", "r700_mag_5", ("optic_long", "at_r700_optic"), ("bipod", "at_r700_stock_tactical_bipod")],
    "r700_dressed": ["r700_receiver", "r700_well", "r700_bolt_knob", "r700_trigger_race", "r700_barrel_threaded", "r700_stock_chassis", "r700_rail", "r700_mag_10", ("optic_long", "at_r700_optic"), ("suppressor_308", "at_r700_barrel_threaded_end")],
    "r870": ["r870_receiver", "r870_bolt", "r870_trigger", "r870_barrel_28", "r870_tube_4", "r870_pump_walnut", "r870_stock_walnut"],
    "r870_police": ["r870_receiver", "r870_bolt", "r870_trigger", "r870_barrel_18", "r870_tube_6", "r870_pump_synthetic", "r870_stock_synthetic", "r870_ghost", "r870_post_18", "r870_saddle"],
    "r870_tactical": ["r870_receiver", "r870_bolt", "r870_trigger", "r870_barrel_18", "r870_tube_6", "r870_pump_synthetic", "r870_stock_tactical", "r870_ghost", "r870_post_18", "r870_saddle"],
    "r870_fold": ["r870_receiver", "r870_bolt", "r870_trigger", "r870_barrel_18", "r870_tube_4", "r870_pump_light", "r870_stock_folding", "r870_shield"],
    "r870_slug": ["r870_receiver", "r870_bolt", "r870_trigger", "r870_barrel_20", "r870_tube_4", "r870_pump_synthetic", "r870_stock_grip"],
    "r870_dressed": ["r870_receiver", "r870_bolt", "r870_trigger_race", "r870_barrel_18", "r870_tube_4", "r870_pump_rail", "r870_stock_tactical", "r870_rail", ("optic_dot", "at_r870_optic"), ("fore_vertical", "at_r870_pump_rail_under"), ("rail_light", "at_r870_pump_rail_side")],
}


def view(objects, folder, only, sides=()):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = False
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    sc.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.66, 0.72, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (0.7, -0.5, 0.4)
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    sc.collection.objects.link(cam)
    sc.camera = cam
    m = bpy.data.materials["gun"]
    m.use_nodes = True
    t = m.node_tree
    c = t.nodes.new("ShaderNodeVertexColor")
    c.layer_name = "Color"
    g = t.nodes.new("ShaderNodeGamma")
    g.inputs[1].default_value = 2.2
    t.links.new(c.outputs[0], g.inputs[0])
    t.links.new(g.outputs[0], t.nodes["Principled BSDF"].inputs["Base Color"])
    t.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
    for o in objects.values():
        o.hide_render = True
    for shown, names in SHOWN.items():
        if only and shown not in only:
            continue
        on = []
        for n in names:
            part, place = n if isinstance(n, tuple) else (n, None)
            o = objects[part]
            o.location = objects[place].location if place else (0, 0, 0)
            o.hide_render = False
            on.append(o)
        bpy.context.view_layer.update()
        pts = np.array([o.matrix_world @ v.co for o in on for v in o.data.vertices])
        lo, hi = pts.min(0), pts.max(0)
        mid, size = (lo + hi) / 2, hi - lo
        for k, d in {"left": (-1, 0, 0.0), "right": (1, 0, 0.0), "front": (-0.75, 0.75, 0.45), "back": (0.55, -0.85, 0.45), "top": (0.0, 0.001, 1.0)}.items():
            if sides and k not in sides:
                continue
            v = Vector(d).normalized()
            cam.location = Vector(mid) + v * 3
            cam.rotation_euler = v.to_track_quat("Z", "Y").to_euler()
            cam.data.ortho_scale = max(size[1], size[2] * 1.63) * (1.06 if k in ("left", "right", "top") else 0.95)
            sc.render.resolution_x, sc.render.resolution_y = 1400, 860
            sc.render.filepath = str(folder / f"{shown}_{k}.png")
            bpy.ops.render.render(write_still=True)
        print(shown, sum(len(o.data.polygons) for o in on), "triangles, %.0f mm long, %.0f high, %.0f wide" % tuple(1000 * size[[1, 2, 0]]))
        for o in on:
            o.hide_render = True
            o.location = (0, 0, 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--blend", type=Path)
    ap.add_argument("--view", type=Path)
    ap.add_argument("--only", default="")
    ap.add_argument("--sides", default="left,front,back")
    a = ap.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = bpy.data.materials.new("gun")
    parts, places = everything()
    if a.only:
        need = {n if isinstance(n, str) else n[0] for k in a.only.split(",") for n in SHOWN[k]}
        parts = {n: p for n, p in parts.items() if n in need}
    objects = {n: kit.finish(n, p, o, mat) for n, (p, o) in parts.items()}
    objects.update({n: kit.point(n, at, o) for n, (at, o) in places.items()})
    print("guns:", len(parts), "parts,", sum(len(o.data.polygons) for o in objects.values() if o.data), "triangles")
    a.out.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(a.out.resolve() / "guns.glb"), export_format="GLB", export_yup=True, export_materials="PLACEHOLDER",
        export_vertex_color="NAME", export_vertex_color_name="Color", export_all_vertex_colors=False)
    if a.blend:
        a.blend.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(a.blend.resolve() / "guns.blend"), compress=True)
    if a.view:
        a.view.mkdir(parents=True, exist_ok=True)
        view(objects, a.view.resolve(), [k for k in a.only.split(",") if k], [k for k in a.sides.split(",") if k])


if __name__ == "__main__":
    main()
