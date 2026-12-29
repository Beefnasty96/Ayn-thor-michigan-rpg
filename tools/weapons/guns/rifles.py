"""The long guns: M4A1 and M16A2 (one family, parts fit both), Ruger 10/22, Remington 700 and Remington 870, from published
sizes. f is 0 at the back of the receiver, u is 0 in the middle of the bore."""
import numpy as np

from kit import Part, arc, rounded


def _oval(rl, ru, n=12, u=0.0, turn=None):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + (np.pi / n if turn is None else np.radians(turn))
    return [(rl * np.cos(t), u + ru * np.sin(t)) for t in a]


# ---------------------------------------------------------------- the AR family

def dot():
    """A tube with a red dot in it, as high as the iron sights."""
    p = Part()
    p.box(-20, 20, -13, 13, -4, 4, "black", 0.9)
    p.slab([(-14, 3), (14, 3), (11, 19), (-11, 19)], 16, "black", 0.9)
    c = 35.5
    p.add(_shell([(-34, 18), (-30, 19.4), (-14, 19.4), (-10, 18), (10, 18), (14, 19.8), (32, 19.8), (34, 18.4)], c, 15.4))
    p.tube([(26.5, 15.2), (27.0, 15.2)], "window", u=c, n=12)
    p.tube([(-4, 6.8), (10, 6.8)], "black", u=c + 13, l=-17, n=8, bevel=0.6)       # battery and switch
    p.pin(4, c, 7.6, -25, -17, "black", 10, 0.8)
    p.pin(0, 0, 6, 12.6, 18, "steel", 8, 0.8)
    return p


def _shell(stops, u, bore, look="black", n=12):
    """A tube one can look through."""
    import bmesh
    from kit import NAMES
    p = Part()
    bm = bmesh.new()
    a = [np.pi * (2 * k + 1) / n for k in range(n)]
    rows = [[bm.verts.new((f, r * np.cos(t), u + r * np.sin(t))) for t in a] for f, r in stops]
    rows += [[bm.verts.new((f, bore * np.cos(t), u + bore * np.sin(t))) for t in a] for f in (stops[-1][0] - 0.3, stops[0][0] + 0.3)]
    for r, q in zip(rows, rows[1:] + rows[:1]):
        for i in range(n):
            bm.faces.new((r[i], r[(i + 1) % n], q[(i + 1) % n], q[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    p._take(bm, look, set())
    return p


def holo():
    """A window in a hood."""
    p = Part()
    p.box(-46, 44, -14, 14, -4, 9, "black", 1.0)
    p.box(-44, 6, -17, 17, 8, 23, "black", 1.6)
    p.both(6, 42, 14.6, 17, 8, 20, "black", 0.6)
    p.box(6, 42, -15, 15, 8, 14, "black", 0.6)
    p.hoop([(-20, 13), (20, 13), (20, 48), (15.5, 53.5), (-15.5, 53.5), (-20, 48)], [(-16.4, 18.5), (16.4, 18.5), (16.4, 46), (13.4, 50), (-13.4, 50), (-16.4, 46)], -16, 34, "black", 0.8, "f")
    p.bar([(-16.6, 18.4), (16.6, 18.4), (16.6, 46), (13.4, 50.2), (-13.4, 50.2), (-16.6, 46)], 20, 20.5, "window")
    for f in (-38, -30):
        p.box(f - 3, f + 3, -17.4, 17.4, 12, 17, "rubber", 0.4)
    p.pin(-10, 2, 6, 14, 20, "steel", 8, 0.8)
    return p


def acog():
    """A short scope with a fixed 4 times."""
    p = Part()
    p.box(-30, 32, -12.6, 12.6, -4, 4, "black", 0.9)
    p.slab([(-26, 3), (28, 3), (40, 18), (-44, 18)], 15, "black", 1.0)
    c = 33.0
    p.add(_shell([(-74, 18.6), (-70, 20), (-48, 20), (-40, 17), (0, 17), (20, 20), (32, 23), (70, 23), (73, 21.6)], c, 15.6, n=10))
    p.box(-34, 6, -12, 12, 46, 53, "black", 1.4)
    p.box(-34, 50, -1.7, 1.7, 52, 54.4, "fiber")                               # collects light for its cross
    p.pin(-14, c, 7, -24, -14, "black", 10, 0.8)
    p.tube([(-66, 15.8), (-65.5, 15.8)], "lens", u=c, n=10)
    p.tube([(60, 15.8), (60.5, 15.8)], "lens", u=c, n=10)
    for f in (-14, 18):
        p.pin(f, 0, 5.4, 12.4, 17.6, "steel", 8, 0.8)
    return p


def scope(kind):
    """hunting: 3 to 9 times, slim. long: 4 to 16 times, with turrets. combat: 1 to 6 times."""
    p = Part()
    c = {"hunting": 30.0, "long": 34.0, "combat": 37.0}[kind]
    if kind == "hunting":
        stops, bell, eye = [(-150, 18.5), (-146, 20), (-104, 20), (-90, 12.7), (76, 12.7), (112, 23.5), (158, 23.5), (160, 22.4)], 18.6, 15.6
        rings = (-44, 48)
    elif kind == "long":
        stops, bell, eye = [(-168, 20.5), (-164, 22), (-116, 22), (-100, 15), (84, 15), (128, 28.5), (196, 28.5), (198, 27.4)], 23.0, 17.0
        rings = (-50, 58)
    else:
        stops, bell, eye = [(-132, 20.5), (-128, 22), (-84, 22), (-70, 15), (128, 15), (131, 14.6)], 12.6, 17.0
        rings = (-38, 46)
    p.tube(stops, "steel" if kind == "hunting" else "black", u=c, n=12, bevel=0.5)
    r = 12.7 if kind == "hunting" else 15.0
    for f in rings:
        p.box(f - 8, f + 8, -13, 13, -4, 5, "black", 0.8)
        p.slab([(f - 7, 4), (f + 7, 4), (f + 7, c), (f - 7, c)], 14, "black", 0.8)
        p.tube([(f - 8, r + 3), (f + 8, r + 3)], "black", u=c, n=10, bevel=0.7)
        p.pin(f, 0, 4.6, 12.6, 17, "steel", 6, 0.6)
    big = {"hunting": 8.6, "long": 13.0, "combat": 10.5}[kind]
    tall = {"hunting": 8, "long": 20, "combat": 13}[kind]
    p.post(-2, 0, c + r - 2, c + r + tall, big, "black", 10)
    p.pin(-2, c, big, -r - tall, -r + 2, "black", 10, 0.6)
    if kind == "long":
        p.pin(-2, c, big, r - 2, r + 14, "black", 10, 0.6)
    ey = stops[0][0]
    p.tube([(ey + 24, stops[2][1] + 1.6), (ey + 36, stops[2][1] + 1.6)], "rubber", u=c, n=12, bevel=0.5)          # turns the power
    p.tube([(ey - 0.4, eye), (ey + 0.1, eye)], "dark", u=c, n=12)
    p.tube([(ey - 0.7, eye - 2), (ey - 0.4, eye - 2)], "lens", u=c, n=12)
    fr = stops[-1][0]
    p.tube([(fr, bell), (fr + 0.4, bell)], "dark", u=c, n=12)
    p.tube([(fr + 0.4, bell - 1), (fr + 0.8, bell - 1)], "lens", u=c, n=12)
    return p


# ---------------------------------------------------------------- under and beside the fore-end (zero on the rail, hanging down)

def fore_vertical():
    p = Part().box(-20, 20, -14, 14, -4, 5, "polymer", 1.0)
    p.rings([[(x, y, u) for x, y in _oval(r * 1.06, r, 10)] for u, r in ((-3, 13), (-9, 15), (-24, 13.6), (-60, 14.2), (-84, 15.6), (-88, 14))], "polymer", 0.8)
    for u in (-30, -42, -54, -66):
        p.rings([[(x, y, u + d) for x, y in _oval(15.7, 14.9, 10)] for d in (-2, 2)], "rubber")
    return p


def fore_angled():
    p = Part().box(-48, 44, -13, 13, -4, 5, "polymer", 1.0)
    p.loaf([(-52, -3), (46, -3), (48, -8), (30, -16), (-6, -33), (-22, -37), (-32, -34), (-40, -16)], 27, "polymer", 0.5, 3.6, bevel=0.6)
    return p


def fore_stubby():
    """A short grip to pull the gun into the shoulder."""
    p = Part().box(-17, 17, -14, 14, -4, 5, "polymer", 1.0)
    p.rings([[(x, y, u) for x, y in _oval(r * 1.1, r, 10)] for u, r in ((-3, 13), (-8, 15.4), (-40, 14.4), (-48, 16.2), (-52, 14.6))], "polymer", 0.8)
    for u in (-17, -26, -35):
        p.rings([[(x, y, u + d) for x, y in _oval(16.6, 15.4, 10)] for d in (-1.8, 1.8)], "rubber")
    return p


def bipod():
    """Two legs folded forward under the barrel. Zero where it hangs."""
    p = Part().box(-16, 16, -13, 13, -9, 4, "black", 1.0)
    p.pin(0, -3, 5, -17, 17, "steel", 8, 0.6)
    p.box(-10, 10, -19, 19, -15, -7, "black", 1.2)
    for side in (1, -1):
        p.rod((2, side * 17, -11), (96, side * 20, -13), 6.2, "black", 8, bevel=0.5)
        p.rod((92, side * 20, -13), (186, side * 21.5, -14), 4.6, "steel", 8)
        p.rod((184, side * 21.5, -14), (200, side * 21.5, -14), 7.2, "rubber", 8, bevel=0.8)
        p.rod((60, side * 19, -12.4), (72, side * 19.4, -12.6), 7.4, "black", 8, bevel=0.5)      # the ring that lets a leg out
        p.rod((8, side * 12, -18), (58, side * 14, -19), 1.8, "bright", 6)                        # the spring
    return p


def dot_micro():
    """A very small red dot on a high foot."""
    p = Part().box(-19, 19, -13, 13, -4, 5, "black", 0.9)
    p.slab([(-14, 4), (14, 4), (11, 22.5), (-11, 22.5)], 15, "black", 0.9)
    c = 35.5
    p.bar(rounded(31, 30, 6, 0, c), -23, 23, "black", 1.2, [Part().tube([(-40, 11.2), (40, 11.2)], "dark", u=c, n=12)])
    p.tube([(21.0, 11.0), (21.5, 11.0)], "window", u=c, n=12)
    p.pin(0, c + 3, 6.4, -22, -15, "black", 10, 0.7)                 # brightness
    p.post(0, 0, c + 14.6, c + 18.4, 5.2, "steel", 8)                # turns the dot up and down
    p.pin(2, 3, 5.4, 12.4, 17.6, "steel", 8, 0.8)
    return p


def rail_light(laser=False):
    """Hangs on a side rail: its zero on the rail, away from the gun is +l."""
    p = Part().box(-18, 18, -4, 7, -11, 11, "polymer", 0.9)
    if laser:
        p.plate([(-34, -13), (38, -13), (38, 13), (-34, 13)], 6, 25, "polymer", 1.4)
        p.tube([(38, 4.6), (39.4, 4.4)], "steel", u=4, l=15, n=8)
        p.tube([(39.4, 2.2), (39.8, 2.0)], "tritium", u=4, l=15, n=8)
        p.box(-36, -33, 10, 20, -6, 6, "rubber", 0.6)
        return p
    p.tube([(-52, 11), (-49, 12), (28, 12), (40, 16.6), (62, 16.6), (64, 15.4)], "black", l=18, n=12, bevel=0.6)
    p.tube([(-59, 9), (-52, 9)], "rubber", l=18, n=10, bevel=0.6)
    p.tube([(64, 13.8), (64.4, 13.6)], "bulb", l=18, n=12)
    p.tube([(64.4, 5.4), (64.8, 5.0)], "white", l=18, n=8)
    return p


# ---------------------------------------------------------------- on the muzzle (zero at the muzzle)

def flash_hider(r=11.0, long=38.0, bore=4.0):
    cuts = []
    p = Part().tube([(-16, r * 0.9), (-6, r), (long - 16, r)], "soft", n=10, bevel=0.6)
    for a in range(6):
        t = np.radians(36 * a - 0)
        l, u = np.cos(t) * (r * 0.956), np.sin(t) * (r * 0.956)
        q = Part().box(0, long - 20, -1.6, 1.6, -0.3, 0.3, "dark")
        from mathutils import Matrix
        q.bm.transform(Matrix.Translation((0, l, u)) @ Matrix.Rotation(t - np.pi / 2, 4, "X"))
        p.add(q)
    p.pit(long - 16, 0, 0, bore + 1.4, r, 5, 10, 18)
    return p


def prongs(r=10.6, long=46.0, bore=4.0):
    """Three long prongs that tear the flash apart."""
    p = Part().tube([(-16, r * 0.9), (-8, r), (4, r)], "soft", n=9, bevel=0.6)
    for k in range(3):
        t = np.radians(120 * k + 90)
        x, y = np.cos(t) * r * 0.66, np.sin(t) * r * 0.66
        p.rod((2, x, y), (long - 20, x, y), 4.0, "soft", 6).rod((long - 20, x, y), (long - 16, x, y), 4.0, "soft", 6, r1=2.4)
    p.pit(4, 0, 0, bore + 1.0, r * 0.62, 5, 9, 20)
    return p


def brake(r=12.0, long=54.0, bore=4.0):
    """Blows the gas to the sides, against the kick."""
    cuts = [Part().box(4 + 12 * k, 11 + 12 * k, -30, 30, -r * 0.45, r * 0.45, "dark") for k in range(3)]
    p = Part().tube([(-16, r * 0.86), (-10, r), (long - 16, r)], "soft", n=10, bevel=0.5, cuts=cuts)
    p.pit(long - 16, 0, 0, bore + 1.2, r, 5, 10, 18)
    return p


# ---------------------------------------------------------------- single rounds

def round308():
    p = Part().tube([(-35, 6.0), (-34, 6.0)], "brass", n=8).tube([(-34, 5.2), (-33, 5.2)], "brass", n=8)
    p.tube([(-33, 6.0), (6, 5.8), (10, 4.3), (16, 4.3)], "brass", n=8)
    return p.tube([(16, 3.9), (26, 3.2), (35, 0.9)], "copper", n=8)


def shell(empty=False):
    """A 12 gauge shell, 70 mm. The empty one is open at its front."""
    p = Part().tube([(-35, 11.1), (-33.4, 11.1)], "brass", n=10).tube([(-33.4, 10.2), (-19, 10.2)], "brass", n=10)
    p.tube([(-19, 10.0), (24 if not empty else 34, 10.0)], "red", n=10)
    if empty:
        p.pit(34, 0, 0, 9, 10, 5, 10)
    return p
