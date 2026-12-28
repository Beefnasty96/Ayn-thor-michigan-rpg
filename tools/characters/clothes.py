"""The shapes of clothes, cut from the body they are worn on.

A garment is a piece of the body's own skin: the part inside its edges, smoothed and pushed out. So it fits everyone the
body is reshaped into, bends with the same bones, and knows which skin it covers: the game leaves that skin out, and a
dressed body hardly has more triangles than a bare one. Skirts, brims and bags are made of rings and boxes instead."""
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from body import smooth

LIMBS = {"arm": ("upperarm", "lowerarm", "hand"), "leg": ("thigh", "calf", "foot")}
COVER = 0.014           # skin this far inside the edge of a garment is never seen, meters


def lerp(a, b, t):
    return a + (b - a) * t


class Piece:
    """One surface with everything a corner needs. Made on the base body."""

    def __init__(self):
        self.p, self.at, self.n, self.w = [], [], [], []      # where it is, the skin under it, normal, weights
        self.edge, self.arm_t, self.kind = [], [], []         # meters inside the edge; along the arm; for the paint
        self.tris, self.uv, self.skin_uv, self.src = [], [], [], []
        self.loose = False
        self.cuts = []                                        # (first triangle, inside(), part of each triangle): how far inside the edge, exactly

    def done(self):
        for k in ("p", "at", "n", "w", "edge", "arm_t", "kind", "uv", "skin_uv"):
            setattr(self, k, np.array(getattr(self, k), float))
        self.tris, self.src = np.array(self.tris, int).reshape(-1, 3), np.array(self.src, int)
        return self


class Tailor:
    def __init__(self, base, arm_t):
        self.b, self.arm_t = base, arm_t
        self.bones = list(base.w)
        self.W = np.stack([base.w[b] for b in self.bones], 1)
        self.tree = BVHTree.FromPolygons(base.v.tolist(), base.tris.tolist())
        t, v = base.tris, base.v
        f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        n = np.zeros_like(v)
        for k in range(3):
            np.add.at(n, t[:, k], f)
        self.n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        self.fn = f / np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-12)
        self.center = v[t].mean(1)

    # ---------------------------------------------------------------- cut from the skin

    def cut(self, inside, soft=4, puff=0.012, fit=None, rim=True, kind=0, keep=0.7):
        """inside(p, part, arm_t) -> meters inside the edge for points of one body part ("torso", "arm", ...), or None.
        puff: how far out, a number or puff(at, part). fit(p, at, part): a last say on where the corners are."""
        b, out = self.b, Piece()
        new, parts = {}, []

        def corner(key, make):
            if key not in new:
                new[key] = len(out.at)
                at, n, w, e, t, part = make()
                out.at.append(at); out.n.append(n); out.w.append(w); out.edge.append(e); out.arm_t.append(t); out.kind.append(kind)
                parts.append(part)
            return new[key]

        depth = np.full(b.tris.shape, -1.0)
        for part in np.unique(b.part):
            m = b.part == part
            idx = b.tris[m]
            d = inside(b.v[idx.ravel()], part[:-2] if part[-2:] in ("_l", "_r") else part, self.arm_t[idx.ravel()])
            if d is not None:
                depth[m] = d.reshape(-1, 3)
        depth = np.where(np.abs(depth) < 0.0035, 0.0, depth)          # no slivers
        for k in np.nonzero((depth > 0).any(1))[0]:
            v, d, uv, part = b.tris[k], depth[k], b.uv[k], b.part[k]
            ring = []
            for i in range(3):
                j = (i + 1) % 3
                a, c = v[i], v[j]
                if d[i] >= 0:
                    ring.append((corner(int(a), lambda: (b.v[a], self.n[a], self.W[a], d[i], self.arm_t[a], part)), uv[i]))
                if (d[i] > 0 and d[j] < 0) or (d[i] < 0 and d[j] > 0):
                    t = d[i] / (d[i] - d[j])
                    lo, hi = min(a, c), max(a, c)
                    q = lerp(b.v[a], b.v[c], t)
                    ring.append((corner((int(lo), int(hi)), lambda: (q, lerp(self.n[a], self.n[c], t), lerp(self.W[a], self.W[c], t), 0.0,
                                                                     lerp(self.arm_t[a], self.arm_t[c], t), part)), lerp(uv[i], uv[j], t)))
            for i in range(1, len(ring) - 1):
                tri = (ring[0], ring[i], ring[i + 1])
                if len({c[0] for c in tri}) == 3:
                    out.tris.append([c[0] for c in tri])
                    out.skin_uv.append([c[1] for c in tri])
                    out.src.append(k)
        out.covers = np.nonzero((depth > COVER).all(1))[0]
        deep = np.full(len(b.v), -1.0)                 # skin that is under it but not left out sinks in a little
        np.maximum.at(deep, b.tris.ravel(), depth.ravel())
        out.sinks = np.nonzero(deep > 0.004)[0]
        out.p = [np.array(p) for p in out.at]
        out.uv = out.skin_uv
        out.done()
        self._drape(out, np.array(parts), soft, puff, fit, keep)
        if rim:
            self._rim(out)
        out.cuts = [(0, inside, b.part[out.src])]
        return out

    def _drape(self, o, parts, soft, puff, fit, keep):
        at = o.at
        out = np.array([puff(at[i], parts[i]) for i in range(len(at))]) if callable(puff) else np.full(len(at), puff)
        a, b = np.concatenate([o.tris[:, [0, 1]], o.tris[:, [1, 2]], o.tris[:, [2, 0]]]).T
        pairs, count = np.unique(np.sort(np.stack([a, b], 1), 1), axis=0, return_counts=True)
        rim = pairs[count == 1]
        on_rim = np.zeros(len(at), bool)
        on_rim[rim.ravel()] = True
        o.rim = rim
        n = o.n.copy()
        p = at + n * out[:, None]

        def mean(x, e):
            s, c = np.zeros_like(x), np.zeros(len(x))
            np.add.at(s, e[:, 0], x[e[:, 1]]); np.add.at(s, e[:, 1], x[e[:, 0]])
            np.add.at(c, e.ravel(), 1)
            return np.where(c[:, None] > 0, s / np.maximum(c, 1)[:, None], x)

        for _ in range(soft):
            inner = p + (mean(p, pairs) - p) * keep
            edge = p + (mean(p, rim) - p) * 0.5
            p = np.where(on_rim[:, None], edge, inner)
            n = mean(n, pairs)
        if fit:
            p = np.array([fit(p[i], at[i], parts[i]) for i in range(len(p))])
        for i in range(len(p)):                                      # never into the skin
            hit, normal, _, dist = self.tree.find_nearest(Vector(p[i]))
            side = (Vector(p[i]) - hit).dot(normal)
            least = min(out[i], 0.75 * out[i] + 0.002)
            if (dist if side > 0 else -dist) < least:
                away = Vector(p[i]) - hit if side > 0.002 else normal
                p[i] = np.array(hit + away.normalized() * least)
        o.p, o.n = p, n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

    def _rim(self, o):
        """Turns the edges in to the skin, so nobody looks into a sleeve."""
        used = {}
        p, tris, src = o.p.tolist(), o.tris.tolist(), o.src.tolist()
        extra = {k: getattr(o, k).tolist() for k in ("at", "n", "w", "edge", "arm_t", "kind")}
        uv, skin = o.uv.tolist(), o.skin_uv.tolist()

        def inner(i):
            if i not in used:
                used[i] = len(p)
                hit, normal, _, _ = self.tree.find_nearest(Vector(o.p[i]))
                p.append(list(hit - normal * 0.004))
                for k in extra:
                    extra[k].append(extra[k][i])
            return used[i]

        rims = {tuple(e) for e in o.rim.tolist()}
        for t in range(len(o.tris)):
            for k in range(3):
                a, b = int(o.tris[t][k]), int(o.tris[t][(k + 1) % 3])
                if (min(a, b), max(a, b)) in rims:
                    c, d = inner(a), inner(b)
                    ua, ub, sa, sb = uv[t][k], uv[t][(k + 1) % 3], skin[t][k], skin[t][(k + 1) % 3]
                    tris += [[b, a, c], [b, c, d]]
                    uv += [[ub, ua, ua], [ub, ua, ub]]
                    skin += [[sb, sa, sa], [sb, sa, sb]]
                    src += [int(o.src[t])] * 2
        o.p, o.tris, o.uv, o.skin_uv, o.src = np.array(p), np.array(tris), np.array(uv), np.array(skin), np.array(src)
        for k in extra:
            setattr(o, k, np.array(extra[k]))

    # ---------------------------------------------------------------- made of rings and boxes

    def weights_at(self, p):
        """The skin's weights and place in its texture nearest to a point."""
        hit, _, k, _ = self.tree.find_nearest(Vector(p))
        t = self.b.tris[k]
        a, b, c = self.b.v[t]
        m = np.linalg.lstsq(np.stack([a, b, c], 1), np.array(hit), rcond=None)[0]
        m = np.clip(m, 0, 1)
        m = m / m.sum()
        return m @ self.W[t], m @ self.b.uv[k], k

    def only(self, **w):
        """Weights by name."""
        out = np.zeros(len(self.bones))
        for b, x in w.items():
            out[self.bones.index(b)] = x
        return out

    def sheet(self, grid, weights, kind=1, closed=True, flip=False, size=1.0, both=False):
        """grid[row][column] = points. Rows run down, columns go around. weights(p) -> weights."""
        g = np.array(grid, float)
        rows, cols = g.shape[:2]
        o = Piece()
        o.loose = True
        long = np.linalg.norm(np.diff(g, axis=0), axis=2).mean(1).sum() if rows > 1 else 1
        wide = np.linalg.norm(np.diff(g, axis=1), axis=2).sum(1).max()
        for r in range(rows):
            for c in range(cols):
                w = weights(g[r, c])
                o.p.append(g[r, c]); o.at.append(g[r, c]); o.w.append(w); o.n.append([0, 0, 0])
                o.edge.append(min(r, rows - 1 - r) * long / max(rows - 1, 1)); o.arm_t.append(0); o.kind.append(kind)
        near = [self.weights_at(p) for p in o.p]
        for r in range(rows - 1):
            for c in range(cols - (0 if closed else 1)):
                d = (c + 1) % cols
                q = [r * cols + c, (r + 1) * cols + c, (r + 1) * cols + d, r * cols + d]
                at = lambda rr, cc: [cc / cols * wide * 0.4 * size, 1 - rr / max(rows - 1, 1) * long * 0.4 * size]
                u = [at(r, c), at(r + 1, c), at(r + 1, c + 1), at(r, c + 1)]
                for i, j, k in ((0, 1, 2), (0, 2, 3)) if not flip else ((0, 2, 1), (0, 3, 2)):
                    if np.linalg.norm(np.cross(g.reshape(-1, 3)[q[j]] - g.reshape(-1, 3)[q[i]], g.reshape(-1, 3)[q[k]] - g.reshape(-1, 3)[q[i]])) < 1e-8:
                        continue
                    o.tris.append([q[i], q[j], q[k]])
                    o.uv.append([u[i], u[j], u[k]])
                    o.src.append(near[q[i]][2])
                    o.skin_uv.append([near[q[i]][1]] * 3)      # one spot: the skin's seams run all over under here
        o.covers = o.sinks = np.zeros(0, int)
        o.done()
        f = np.cross(o.p[o.tris[:, 1]] - o.p[o.tris[:, 0]], o.p[o.tris[:, 2]] - o.p[o.tris[:, 0]])
        for k in range(3):
            np.add.at(o.n, o.tris[:, k], f)
        o.n /= np.maximum(np.linalg.norm(o.n, axis=1, keepdims=True), 1e-9)
        # The outside is what looks away from the skin, or up.
        away = o.p - np.array([self.tree.find_nearest(Vector(p))[0] for p in o.p])
        out = (o.n * away).sum()
        if (out if abs(out) > 0.2 * np.linalg.norm(away, axis=1).sum() else o.n[:, 1].sum()) < 0:
            o.n = -o.n
            o.tris, o.uv, o.skin_uv = o.tris[:, ::-1], o.uv[:, ::-1], o.skin_uv[:, ::-1]
        return o

    def strap(self, path, wide, puff, kind=3):
        """A band laid on the body along a line of points."""
        path = np.array(path, float)
        steps = np.concatenate([np.linspace(a, b, 3)[:-1] for a, b in zip(path, path[1:])] + [path[-1:]])
        on = [self.tree.find_nearest(Vector(p)) for p in steps]
        mid = np.array([np.array(h[0] + h[1] * puff) for h in on])
        for _ in range(2):                             # bridges the hollows
            mid[1:-1] = mid[1:-1] * 0.5 + (mid[:-2] + mid[2:]) * 0.25
        rows = []
        for i, m in enumerate(mid):
            along = mid[min(i + 1, len(mid) - 1)] - mid[max(i - 1, 0)]
            hit, n, _, _ = self.tree.find_nearest(Vector(m))
            if (Vector(m) - hit).dot(n) < puff * 0.8:
                m = np.array(hit + n * puff * 0.8)
            side = np.cross(along, np.array(n))
            side /= np.linalg.norm(side)
            rows.append([m + side * wide, m - side * wide])
        return self.sheet(rows, lambda p: self.weights_at(p)[0], kind, closed=False)

    def box(self, mid, size, weights, kind=1, taper=0.85, round_=0.25, columns=8, tilt=0.0):
        """A rounded box standing on end, closed at top and bottom."""
        a = np.linspace(0, 2 * np.pi, columns, endpoint=False) + np.pi / columns
        x, z = np.cos(a), np.sin(a)
        k = 1 / np.maximum(np.abs(x), np.abs(z))
        x, z = x * lerp(k, 1, round_), z * lerp(k, 1, round_)
        rows = []
        for y, s in ((0.5, 0.0), (0.5, taper * 0.8), (0.42, taper), (-0.40, 1.0), (-0.5, 0.88), (-0.5, 0.0)):
            rows.append(np.stack([mid[0] + x * s * size[0] / 2, np.full(columns, mid[1] + y * size[1]), mid[2] + z * s * size[2] / 2 - tilt * y], 1))
        return self.sheet(rows, weights, kind, flip=True)


def join(*pieces):
    """Several pieces as one garment."""
    o = Piece()
    n = 0
    shift = 0.0
    for k in ("p", "at", "n", "w", "edge", "arm_t", "kind", "uv", "skin_uv", "src"):
        setattr(o, k, np.concatenate([getattr(q, k) for q in pieces]))
    tris = []
    for q in pieces:
        tris.append(q.tris + n)
        n += len(q.p)
    o.tris = np.concatenate(tris)
    # Their places in the texture must not touch before they are packed.
    start = 0
    for q in pieces:
        o.uv[start:start + len(q.tris)] += [shift, 0]
        start += len(q.tris)
        shift += 4.0
    first = np.cumsum([0] + [len(q.tris) for q in pieces])
    o.cuts = [(int(a) + n, f, parts) for a, q in zip(first, pieces) for n, f, parts in q.cuts]
    o.loose_tris = np.concatenate([np.full(len(q.tris), q.loose) for q in pieces])
    o.covers = np.unique(np.concatenate([q.covers for q in pieces]))
    o.sinks = np.unique(np.concatenate([q.sinks for q in pieces]))
    o.loose = all(q.loose for q in pieces)
    return o


def pack(o, front=1.0, margin=0.022):
    """Lays the garment out flat, cut where the skin's own picture is cut, and fills a whole texture with it.
    front: how much more room the chest gets, for what is printed on it."""
    # Corners that share a place in the texture and a point are one, so islands stay islands.
    keys = {}
    faces = [[keys.setdefault((int(i), *np.round(x, 5)), len(keys)) for i, x in zip(t, u)] for t, u in zip(o.tris, o.uv)]
    solid = [k for k, f in enumerate(faces) if len(set(f)) == 3]
    me = bpy.data.meshes.new("cloth")
    me.from_pydata([o.p[i].tolist() for i, *_ in keys], [], [faces[k] for k in solid])
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", o.uv[solid].reshape(-1))
    ob = bpy.data.objects.new("cloth", me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob

    def edit(*steps):
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        for f, k in steps:
            f(**k)
        bpy.ops.object.mode_set(mode="OBJECT")
        uv = np.zeros(len(me.loops) * 2)
        me.uv_layers[0].data.foreach_get("uv", uv)
        return uv.reshape(-1, 3, 2)
    island = _islands(np.array([faces[k] for k in solid]), len(keys))
    q = o.p[o.tris[solid]]
    real = np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1)
    best, bad = o.uv[solid].copy(), set(np.unique(island).tolist())
    # Some pieces come out crumpled one way and fine another. The last resort is how the skin lies.
    for method, more in (("MINIMUM_STRETCH", {"iterations": 40}), ("ANGLE_BASED", {}), ("CONFORMAL", {})):
        if not bad:
            break
        me.uv_layers[0].data.foreach_set("uv", o.uv[solid].reshape(-1))
        uv = edit((bpy.ops.uv.unwrap, {"method": method, "margin": 0.0, **more}))
        a, b = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
        area = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]
        for i in list(bad):
            m = island == i
            flat = np.abs(area[m]).sum()
            if np.isfinite(uv[m]).all() and flat > 1e-7:
                right = real[m][area[m] * np.sign(area[m].sum()) > 0.12 * flat * real[m] / real[m].sum()].sum()
                if right > 0.90 * real[m].sum():
                    best[m] = uv[m]
                    bad.discard(i)
    me.uv_layers[0].data.foreach_set("uv", best.reshape(-1))
    uv = edit((bpy.ops.uv.average_islands_scale, {}))
    if front != 1.0:
        side = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
        for i in np.unique(island):
            m = island == i
            z = side[m].sum(0)
            if z[2] > 0.6 * np.linalg.norm(z) and np.abs(q[m][..., 0].mean()) < 0.05 and np.linalg.norm(z) > 0.05:
                uv[m] *= front
        me.uv_layers[0].data.foreach_set("uv", uv.reshape(-1))
    uv = edit((bpy.ops.uv.pack_islands, {"rotate": True, "scale": True, "margin_method": "FRACTION", "margin": margin, "shape_method": "CONCAVE"}))
    place = {}
    for q, k in enumerate(solid):
        for c in range(3):
            place[faces[k][c]] = uv[q][c]
    o.uv = np.array([[place.get(n, uv[0][0]) for n in f] for f in faces])
    o.solid = np.array(solid)
    o.crumpled = float(sum(real[island == i].sum() for i in bad) / real.sum())
    bpy.data.objects.remove(ob)
    return o


def _islands(faces, count):
    up = np.arange(count)

    def top(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    for a, b, c in faces:
        up[top(a)] = top(b)
        up[top(b)] = top(c)
    return np.array([top(f[0]) for f in faces])


# -------------------------------------------------------------------- the shapes

NECK = np.array([0, 1.470, -0.045])


def _neck_hole(p, wide, deep, up=0.012, back=0.12):
    return (np.sqrt((p[:, 0] / wide) ** 2 + ((p[:, 1] - NECK[1] - up) / deep) ** 2 + ((p[:, 2] - NECK[2]) / back) ** 2) - 1) * min(wide, deep)


def top(hem, sleeve, neck=(0.070, 0.055), v=0.0, open_=None, armhole=None, low_back=False):
    """sleeve: 0 at the shoulder, 1 at the elbow, 2 at the wrist. v: how far a V goes down. open_: half the gap in front."""
    def f(p, part, t):
        if part in ("head", "hand", "foot"):
            return None
        x, y, z = p.T
        ax = np.abs(x)
        if part == "arm":
            d = (sleeve - t) * 0.30 if sleeve > 0 else np.full(len(p), -1.0)
        else:
            d = np.minimum(y - hem, _neck_hole(p, *neck))
            if v:
                d = np.where(z > -0.02, np.minimum(d, (ax - (y - (NECK[1] - v)) * 0.42) * 0.9), d)
            if armhole:
                d = np.minimum(d, np.where(y > 1.20, armhole - ax + np.maximum(1.33 - y, 0) * 0.35, 1.0))
        if open_ is not None:
            gap = ax - (open_ + np.maximum(1.15 - y, 0) * 0.12 if open_ > 0.01 else 0.0025)
            d = np.where((z > 0.0) & (part != "arm"), np.minimum(d, gap), d)
        return d
    return f


def bottom(waist, cuff):
    return lambda p, part, t: None if part in ("head", "hand", "arm", "foot") else np.minimum(waist - p[:, 1], p[:, 1] - cuff)


def foot(height, open_top=0.0):
    def f(p, part, t):
        if part not in ("foot", "leg"):
            return None
        d = height - p[:, 1]
        if open_top:                    # low shoes leave the instep free
            d = np.minimum(d, 0.052 + open_top - p[:, 1] + np.maximum(p[:, 2] - 0.08, 0) * 0.6 + np.maximum(-0.05 - p[:, 2], 0) * 1.2)
        return d
    return f


def _axis(J, limb, s, p):
    """The nearest place on the middle line of a limb, and how far along it is (0 to 2)."""
    a, b, c = (J[f"{k}_{s}"] for k in LIMBS[limb])
    best = None
    for n, (u, v) in enumerate(((a, b), (b, c))):
        t = np.clip((p - u) @ (v - u) / ((v - u) @ (v - u)), 0, 1.25 if n else 1)
        q = u + (v - u) * t
        if best is None or np.linalg.norm(p - q) < np.linalg.norm(p - best[0]):
            best = (q, n + t)
    return best


def loose(J, sleeves=None, legs=None, trunk=None, extra=None):
    """At least so wide: sleeves and legs as [(along, radius)], the trunk as [(height, half width, half depth)]."""
    def f(p, at, part):
        s = "l" if at[0] > 0 else "r"
        limb = part[:-2]
        for name, table in (("arm", sleeves), ("leg", legs)):
            if limb == name and table and (name == "arm" or at[1] < 0.86):
                q, t = _axis(J, name, s, p)
                ks, rs = zip(*table)
                d = p - q
                r = np.linalg.norm(d)
                want = np.interp(t, ks, rs)
                if name == "leg":
                    want *= smooth(0.88, 0.74, at[1]) if at[1] > 0.74 else 1.0
                if r < want:
                    p = q + d * want / max(r, 1e-6)
                if name == "leg" and at[0] * p[0] < abs(at[0]) * 0.003:      # wide legs meet in the middle and don't cross
                    p = np.array([np.sign(at[0]) * 0.003, p[1], p[2]])
        if trunk and part[:3] not in ("arm",):
            ys, xs, zs = (np.array(c) for c in zip(*trunk))
            w, d = np.interp(p[1], ys, xs), np.interp(p[1], ys, zs)
            z0 = -0.015
            r = ((abs(p[0]) / w) ** 2.6 + (abs(p[2] - z0) / d) ** 2.6) ** (1 / 2.6)
            fade = smooth(1.36, 1.26, at[1]) * (smooth(0.79, 0.89, at[1]) if legs else 1.0)      # legs have their own width
            if 0.05 < r < 1:
                k = lerp(1, 1 / r, fade)
                p = np.array([p[0] * k, p[1], z0 + (p[2] - z0) * k])
        return extra(p, at, part) if extra else p
    return f


def skirt(T, top_y, hem, flare, columns=16, rows=5, slit=None, kind=1, puff=0.016, legs=0.85):
    """A tube around both legs. slit: half the gap in front, for coats."""
    angles = np.linspace(-np.pi, np.pi, columns, endpoint=False) + (np.pi / columns)
    ys = np.linspace(top_y, hem, rows)
    v = T.b.v[np.unique(T.b.tris[np.isin(T.b.part, ["torso", "leg_l", "leg_r"])])]
    grid = []
    if slit is not None:
        angles = np.linspace(slit, 2 * np.pi - slit, columns)       # from one side of the gap around the back to the other
    else:
        angles = angles + np.pi
    for k, y in enumerate(ys):
        row = []
        for a in angles:
            d = np.array([np.sin(a), 0, np.cos(a)])
            near = v[np.abs(v[:, 1] - max(y, 0.80)) < 0.05]
            r = max(((near - [0, 0, -0.015]) @ d).max(), 0.05) + puff
            r += flare * max(top_y - y, 0)
            row.append(np.array([0, y, -0.015]) + d * r)
        grid.append(row)

    def w(p):
        follow = smooth(0.95, 0.66, p[1]) * legs
        left = smooth(-0.10, 0.10, p[0])
        low = smooth(0.60, 0.36, p[1]) * 0.75
        return T.only(pelvis=1 - follow, thigh_l=follow * left * (1 - low), thigh_r=follow * (1 - left) * (1 - low), calf_l=follow * left * low, calf_r=follow * (1 - left) * low)
    return T.sheet(grid, w, kind, closed=slit is None, size=1.0, flip=False)


def crown(T, line, puff, high=0.0, point=0.0, flat=None, kind=0, soft=2, ears=True):
    """What sits on the skull: line(p) is meters above its lower edge."""
    def inside(p, part, t):
        return line(p) if part == "head" else None

    def fit(p, at, part):
        up = smooth(1.70, 1.775, at[1])
        p = p + np.array([0, high * up, 0])
        if flat:
            p[1] = min(p[1], flat)
        return p
    return T.cut(inside, soft=soft, puff=puff, fit=fit, kind=kind, keep=0.6)


def brim(T, y, rx, rz, out, front_only=False, drop=0.0, curl=0.0, z0=-0.022, kind=1, columns=16, tilt=0.0):
    """A flat ring around a hat. out: meters wide, a number or out(angle), 0 is the front."""
    grid = []
    a = np.linspace(-1.15, 1.15, columns // 2 + 1) if front_only else np.linspace(0, 2 * np.pi, columns, endpoint=False)
    for r in (0.0, 0.55, 1.0):
        row = []
        for t in a:
            d = np.array([np.sin(t), np.cos(t)])
            w = (out(t) if callable(out) else out) * r
            if front_only:
                w *= np.sqrt(max(1 - (t / 1.18) ** 2, 0))
            e = np.array([d[0] * rx, d[1] * rz]) + d * w
            row.append([e[0], y - drop * r + curl * r * abs(d[0]) ** 2 + tilt * (e[1]), z0 + e[1]])
        grid.append(row)
    return T.sheet(grid, lambda p: T.only(head=1.0), kind, closed=not front_only, size=1.0)
