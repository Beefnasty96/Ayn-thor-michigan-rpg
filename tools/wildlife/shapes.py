"""Bodies of animals as low poly meshes with a skeleton.

A body is described by round, tapering limbs that melt into each other (signed distances). Their surface is found with
marching cubes on one half, simplified, mirrored and painted by a function of the place. Every corner hangs on the two bones
nearest to it. Thin things (ears, wings, beaks, antlers) are added as plates and tubes.

Space: meters, x to the animal's left, y up, z to the front, the ground at y = 0. Triangles are wound clockwise seen from
outside, as Godot wants them.
"""
import fast_simplification
import numba as nb
import numpy as np
from skimage.measure import marching_cubes


@nb.njit(parallel=True, cache=True)
def _field(xs, ys, zs, parts, half):
    """parts: ax ay az ra bx by bz rb wide k. The melted distance on the grid; mirrored parts are given on the left."""
    out = np.empty((len(xs), len(ys), len(zs)), np.float32)
    for i in nb.prange(len(xs)):
        for j in range(len(ys)):
            for l in range(len(zs)):
                d = 1e9
                for q in range(len(parts)):
                    e = _part(xs[i], ys[j], zs[l], parts[q])
                    k = parts[q, 9]
                    if d > 1e8:
                        d = e
                    else:
                        h = max(k - abs(d - e), 0.0) / k
                        d = min(d, e) - h * h * k * 0.25
                out[i, j, l] = d
    return out


@nb.njit(cache=True)
def _part(x, y, z, p):
    wide = p[8]
    ax, ay, az, ra, bx, by, bz, rb = p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7]
    # Narrower or wider sideways, round its own middle line.
    ux, uy, uz = bx - ax, by - ay, bz - az
    vx, vy, vz = x - ax, y - ay, z - az
    n = ux * ux + uy * uy + uz * uz
    t = 0.0
    if n > 1e-12:
        t = min(max((vx * ux + vy * uy + vz * uz) / n, 0.0), 1.0)
        # The closest place on a cone lies toward its thinner end.
        off = np.sqrt((vx - ux * t) ** 2 + (vy - uy * t) ** 2 + (vz - uz * t) ** 2)
        t = min(max(t + off * (rb - ra) / n, 0.0), 1.0)
    dx, dy, dz = (vx - ux * t) / wide, vy - uy * t, vz - uz * t
    return (np.sqrt(dx * dx + dy * dy + dz * dz) - (ra + (rb - ra) * t)) * min(wide, 1.0)


@nb.njit(cache=True)
def _distances(points, parts):
    out = np.empty((len(points), len(parts)), np.float32)
    for v in range(len(points)):
        for q in range(len(parts)):
            out[v, q] = _part(abs(points[v, 0]) if parts[q, 0] > 1e-6 or parts[q, 4] > 1e-6 else points[v, 0], points[v, 1], points[v, 2], parts[q])
    return out


class Skeleton:
    def __init__(self):
        self.names, self.parent, self.head = [], [], []

    def add(self, name, parent, head):
        self.names.append(name)
        self.parent.append(self.names.index(parent) if parent else -1)
        self.head.append(np.array(head, float))

    def both(self, name, parent, head):
        """A bone on each side; the parent too if it has sides."""
        for s, m in (("L", 1), ("R", -1)):
            p = parent + s if parent + s in self.names else parent
            self.add(name + s, p, (head[0] * m, head[1], head[2]))

    def index(self, name):
        return self.names.index(name)

    def at(self, name):
        return self.head[self.index(name)]


class Model:
    def __init__(self, bones):
        self.bones = bones
        self.v, self.f, self.c, self.b, self.w = [], [], [], [], []
        self.count = 0
        self.hits = []          # (bone, a, b, r, zone)

    # ---------------------------------------------------------------- melted bodies

    def melt(self, limbs, faces, paint, cell, sharp=1.0):
        """limbs: (points, radii, bones, wide, k). bones: one name per stretch; sided ones without L/R.
        paint(p, n, part) -> rgb for arrays; part: number of the limb nearest to each corner."""
        parts, bone_of, limb_of = [], [], []
        for n, (pts, radii, bones, wide, k) in enumerate(limbs):
            if len(pts) == 1:
                pts, radii = [pts[0], pts[0]], [radii[0], radii[0]]
            for q in range(len(pts) - 1):
                parts.append([*pts[q], radii[q], *pts[q + 1], radii[q + 1], wide, k])
                bone_of.append(bones[min(q, len(bones) - 1)] if isinstance(bones, (list, tuple)) else bones)
                limb_of.append(n)
        parts = np.array(parts, np.float64)
        reach = np.maximum(parts[:, 3], parts[:, 7]) * np.maximum(parts[:, 8], 1.0) + parts[:, 9] * 0.3 + cell * 3
        lo = np.minimum(parts[:, 0:3] - reach[:, None], parts[:, 4:7] - reach[:, None]).min(0)
        hi = np.maximum(parts[:, 0:3] + reach[:, None], parts[:, 4:7] + reach[:, None]).max(0)
        sided = (parts[:, 0] > 1e-6) | (parts[:, 4] > 1e-6)
        whole = lo[0] > cell * 2                             # nothing of it touches the middle: closed on each side
        xs = np.arange(lo[0] if whole else 0.0, hi[0] + cell, cell)
        ys = np.arange(lo[1], hi[1] + cell, cell)
        zs = np.arange(lo[2], hi[2] + cell, cell)
        d = _field(xs, ys, zs, parts, True)
        v, f, _n, _ = marching_cubes(d, 0.0, spacing=(cell, cell, cell))
        v = v + np.array([xs[0], ys[0], zs[0]])
        v, f = v.astype(np.float32), f.astype(np.int32)
        half = max(faces // 2, 8)
        if len(f) > half:
            v, f = fast_simplification.simplify(v, f, target_count=half, agg=4 * sharp)
        v = v.astype(np.float64)
        f = f[_areas(v, f) > 1e-12]
        if not whole:
            for e in _border(f):
                v[e, 0] = 0.0
        # Wound outward: the field grows outward.
        near = _distances(v, parts)
        n = _normals(v, f, len(v))
        g = _gradient(v, parts)
        if (n * g).sum() > 0:                                # counter-clockwise from outside: turn round
            f = f[:, ::-1]
        n = -_normals(v, f, len(v))
        # Both halves.
        m = len(v)
        flip = v * [-1, 1, 1]
        keep = np.arange(m)
        other = np.where((np.abs(v[:, 0]) < 1e-9) & (not whole), keep, keep + m)
        v2 = np.vstack([v, flip])
        n2 = np.vstack([n, n * [-1, 1, 1]])
        n2[:m][np.abs(v[:, 0]) < 1e-9, 0] = 0.0
        f2 = np.vstack([f, other[f][:, ::-1]])
        near2 = np.vstack([near, near])
        used, back = np.unique(f2, return_inverse=True)
        v2, n2, near2, f2 = v2[used], n2[used], near2[used], back.reshape(-1, 3)
        # Weights: the nearer a stretch, the more its bone pulls.
        names = self.bones.names
        weight = np.zeros((len(v2), len(names)))
        soft = parts[:, 9] * 0.55 + cell
        gap = np.maximum(near2 - near2.min(1, keepdims=True), 0.0)
        pull = np.maximum(1.0 - gap / soft, 0.0) ** 2
        left = v2[:, 0] >= 0
        for q, bone in enumerate(bone_of):
            if bone in names:
                np.add.at(weight, (slice(None), names.index(bone)), pull[:, q])
            else:
                weight[left, names.index(bone + "L")] += pull[left, q]
                weight[~left, names.index(bone + "R")] += pull[~left, q]
        part = np.array(limb_of)[near2.argmin(1)]
        self._add(v2, f2, np.clip(paint(v2, n2 / np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9), part), 0, 1), weight)

    # ---------------------------------------------------------------- plates and tubes

    def _add(self, v, f, c, weight):
        order = np.argsort(-weight, axis=1)[:, :2]
        w = np.take_along_axis(weight, order, 1)
        w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        self.v.append(v)
        self.f.append(f + self.count)
        self.c.append(np.broadcast_to(c, (len(v), 3)))
        self.b.append(order)
        self.w.append(w)
        self.count += len(v)

    def _on(self, v, bone):
        """All on one bone, or bone: a function of the corners -> [(name, weights)]."""
        weight = np.zeros((len(v), len(self.bones.names)))
        if isinstance(bone, str):
            weight[:, self.bones.index(bone)] = 1.0
        else:
            for name, w in bone(v):
                weight[:, self.bones.index(name)] += w
        return weight

    def add(self, v, f, c, bone, mirror=False):
        """bone (and what a function gives) without L/R if mirrored."""
        v, f = np.array(v, float), np.array(f, int)
        c = np.array(c, float)
        if not mirror:
            self._add(v, f, c, self._on(v, bone))
            return
        for s, m in (("L", 1.0), ("R", -1.0)):
            side = bone + s if isinstance(bone, str) and bone + s in self.bones.names else bone if isinstance(bone, str) \
                else (lambda q, s=s: [(n + s if n + s in self.bones.names else n, w) for n, w in bone(v)])
            self._add(v * [m, 1, 1], f if m > 0 else f[:, ::-1], c, self._on(v, side))

    def tube(self, pts, radii, sides, color, bone, mirror=False, cap=True):
        pts = np.array(pts, float)
        v, f = [], []
        for q in range(len(pts)):
            way = pts[min(q + 1, len(pts) - 1)] - pts[max(q - 1, 0)]
            way /= np.linalg.norm(way)
            a = np.cross(way, [0, 0, 1] if abs(way[2]) < 0.8 else [0, 1, 0])
            a /= np.linalg.norm(a)
            b = np.cross(way, a)
            for s in range(sides):
                t = 2 * np.pi * s / sides
                v.append(pts[q] + (a * np.cos(t) + b * np.sin(t)) * radii[q])
        for q in range(len(pts) - 1):
            for s in range(sides):
                i, j = q * sides + s, q * sides + (s + 1) % sides
                f += [[i, i + sides, j], [j, i + sides, j + sides]]
        if cap and radii[-1] > 1e-6:
            for s in range(1, sides - 1):
                e = (len(pts) - 1) * sides
                f.append([e, e + s + 1, e + s])
        self._turned_out(v, f)
        self.add(v, f, _per(color, np.array(v)), bone, mirror)

    @staticmethod
    def _turned_out(v, f):
        """A convex-ish thing: every triangle clockwise from outside."""
        p = np.array(v, float)
        mid = p.mean(0)
        g = np.array(f)
        n = np.cross(p[g[:, 1]] - p[g[:, 0]], p[g[:, 2]] - p[g[:, 0]])
        if (n * (p[g].mean(1) - mid)).sum() > 0:
            for t in f:
                t[1], t[2] = t[2], t[1]

    def ball(self, at, size, color, bone, mirror=False, rings=3, around=6):
        v, f = [], []
        size = np.broadcast_to(size, 3)
        for r in range(1, rings):
            for s in range(around):
                a, b = np.pi * r / rings, 2 * np.pi * (s + 0.5 * (r % 2)) / around
                v.append(np.array(at) + size * [np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)])
        v += [np.array(at) + size * [0, 1, 0], np.array(at) - size * [0, 1, 0]]
        top, low = len(v) - 2, len(v) - 1
        for s in range(around):
            t = (s + 1) % around
            f.append([top, s, t])
            f.append([low, (rings - 2) * around + t, (rings - 2) * around + s])
            for r in range(rings - 2):
                i, j, k, l = r * around + s, r * around + t, (r + 1) * around + s, (r + 1) * around + t
                f += [[i, k, j], [j, k, l]]
        self._turned_out(v, f)
        self.add(v, f, _per(color, np.array(v)), bone, mirror)

    def plate(self, grid, top, under, bone, mirror=False, thick=0.0):
        """A sheet through a grid of points [rows, columns, 3], seen from both sides; colors per point or one for all."""
        g = np.array(grid, float)
        rows, cols = g.shape[:2]
        v = g.reshape(-1, 3)
        f = []
        for r in range(rows - 1):
            for c in range(cols - 1):
                i, j, k, l = r * cols + c, r * cols + c + 1, (r + 1) * cols + c, (r + 1) * cols + c + 1
                for t in ([i, j, k], [j, l, k]):
                    a = np.cross(v[t[1]] - v[t[0]], v[t[2]] - v[t[0]])
                    if np.linalg.norm(a) > 1e-12:
                        f.append(t)
        n = _normals(v, np.array(f), len(v))
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        for side, color in ((1, top), (-1, under)):
            h = [t if side > 0 else t[::-1] for t in f]
            self.add(v - n * thick * 0.5 * side, h, _per(color, v), bone if isinstance(bone, str) else (lambda q: bone(v)), mirror)

    def done(self):
        v = np.vstack(self.v)
        f = np.vstack(self.f)
        return {"v": v, "f": f, "c": np.vstack(self.c), "b": np.vstack(self.b), "w": np.vstack(self.w)}


def _per(color, v):
    c = color(v) if callable(color) else np.array(color, float)
    return np.broadcast_to(c if c.ndim > 1 and len(c) == len(v) else c.reshape(-1, 3) if c.ndim > 1 else c, (len(v), 3))


def _areas(v, f):
    return np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1) * 0.5


def _normals(v, f, n):
    out = np.zeros((n, 3))
    a = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3):
        np.add.at(out, f[:, k], a)
    return out


def _border(f):
    e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1)
    u, c = np.unique(e, axis=0, return_counts=True)
    return np.unique(u[c == 1])


def _gradient(v, parts, h=1e-4):
    out = np.empty_like(v)
    for a in range(3):
        o = np.zeros(3)
        o[a] = h
        out[:, a] = _distances(v + o, parts).min(1) - _distances(v - o, parts).min(1)
    return out


# ------------------------------------------------------------------ poses

def turn(rx, ry=0.0, rz=0.0):
    """Degrees. x: nose down is positive; y: to the left; z: rolling to the right side down is positive."""
    a, b, c = np.radians([rx, ry, rz])
    x = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return y @ x @ z


class Pose:
    """Turns of the bones from how the body was modeled."""

    def __init__(self, bones):
        self.bones = bones
        self.turn = {}
        self.move = {}
        self.size = {}

    def set(self, name, rx=0.0, ry=0.0, rz=0.0):
        self.turn[name] = (rx, ry, rz)

    def add(self, name, rx=0.0, ry=0.0, rz=0.0):
        a = self.turn.get(name, (0, 0, 0))
        self.turn[name] = (a[0] + rx, a[1] + ry, a[2] + rz)

    def both(self, name, rx=0.0, ry=0.0, rz=0.0):
        self.set(name + "L", rx, ry, rz)
        self.set(name + "R", rx, -ry, -rz)

    def frames(self):
        """[bones, 3, 4]: where each bone's space is."""
        b = self.bones
        out = np.zeros((len(b.names), 3, 4))
        for n, name in enumerate(b.names):
            r = turn(*self.turn[name]) if name in self.turn else np.eye(3)
            s = self.size.get(name)
            if s is not None:
                r = r * np.broadcast_to(np.array(s, float), 3)[None, :]
            p = b.parent[n]
            off = b.head[n] - (b.head[p] if p >= 0 else 0.0) + np.array(self.move.get(name, (0, 0, 0)), float)
            if p < 0:
                out[n, :, :3], out[n, :, 3] = r, off
            else:
                out[n, :, :3] = out[p, :, :3] @ r
                out[n, :, 3] = out[p, :, :3] @ off + out[p, :, 3]
        return out

    def matrices(self):
        """[bones, 3, 4] that take the body as modeled to this pose."""
        g = self.frames()
        g[:, :, 3] -= np.einsum("nij,nj->ni", g[:, :, :3], np.array(self.bones.head))
        return g

    @staticmethod
    def mix(a, b, k):
        out = Pose(a.bones)
        for name in set(a.turn) | set(b.turn):
            out.turn[name] = tuple(np.array(a.turn.get(name, (0, 0, 0))) * (1 - k) + np.array(b.turn.get(name, (0, 0, 0))) * k)
        for name in set(a.move) | set(b.move):
            out.move[name] = tuple(np.array(a.move.get(name, (0, 0, 0))) * (1 - k) + np.array(b.move.get(name, (0, 0, 0))) * k)
        for name in set(a.size) | set(b.size):
            out.size[name] = tuple(np.broadcast_to(np.array(a.size.get(name, 1.0), float), 3) * (1 - k) + np.broadcast_to(np.array(b.size.get(name, 1.0), float), 3) * k)
        return out


def reach(pose, upper, lower, last, tip, foot, slope, bend):
    """Turns a leg so that `tip` (a point of the bone `last`, as modeled) comes to `foot` (y, z) with that bone turned by
    `slope` degrees against how it was modeled. bend: +1 if the middle joint points to the front, -1 to the back.
    Everything in the plane the animal walks in."""
    b = pose.bones
    for n in (upper, lower, last):
        pose.turn.pop(n, None)
    g = pose.frames()
    par = b.parent[b.index(upper)]
    base = np.degrees(np.arctan2(g[par][2, 1], g[par][1, 1]))        # how far what the leg hangs on is turned about x
    hip = g[b.index(upper)][:, 3]
    flat = lambda q: np.array([q[1], q[2]])
    a, c, e = b.at(upper), b.at(lower), b.at(last)
    way = flat(np.array(tip, float) - e)
    s = np.radians(slope)
    rot = lambda d, t: np.array([d[0] * np.cos(t) - d[1] * np.sin(t), d[0] * np.sin(t) + d[1] * np.cos(t)])
    ankle = np.array(foot, float) - rot(way, s)
    one, two = flat(c - a), flat(e - c)
    l1, l2 = np.linalg.norm(one), np.linalg.norm(two)
    to = ankle - flat(hip)
    d = np.clip(np.linalg.norm(to), abs(l1 - l2) + 1e-4, l1 + l2 - 1e-4)
    along = np.arctan2(to[1], to[0])                                  # angle in (y, z), from up toward the front
    open_ = np.arccos(np.clip((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1))
    # Going from the hip down: turning toward the front is minus here, as "down" points to -y.
    first = along - bend * open_
    knee = np.array([np.cos(first), np.sin(first)]) * l1
    second = np.arctan2(*(to / max(np.linalg.norm(to), 1e-9) * d - knee)[::-1])
    t1 = np.degrees(first - np.arctan2(one[1], one[0]))
    t2 = np.degrees(second - np.arctan2(two[1], two[0]))
    fix = lambda t: (t + 180) % 360 - 180
    pose.set(upper, fix(t1 - base))
    pose.set(lower, fix(t2 - t1))
    pose.set(last, fix(slope - t2))


def smooth(t, a=0.0, b=1.0):
    t = np.clip((t - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)
