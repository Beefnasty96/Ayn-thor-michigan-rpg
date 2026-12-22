"""The starter animations, worked out in code: feet are placed on the ground and the legs solved to
reach them, so nothing slides. Every move is a function of time (0..1) that returns a Pose."""
import numpy as np

UP, FWD, SIDE = np.array([0, 1.0, 0]), np.array([0, 0, 1.0]), np.array([1.0, 0, 0])
TAU = 2 * np.pi


def rot(axis, deg):
    a = np.asarray(axis, float)
    a = a / np.linalg.norm(a)
    t = np.radians(deg)
    k = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(t) * k + (1 - np.cos(t)) * k @ k


def turn(pitch=0, yaw=0, roll=0):
    """pitch: bow forward. yaw: turn to the left. roll: lean to the right."""
    return rot(UP, yaw) @ rot(SIDE, pitch) @ rot(FWD, roll)


def ease(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def keys(t, *pairs):
    """Smoothly through (time, value) pairs."""
    for (t0, v0), (t1, v1) in zip(pairs, pairs[1:]):
        if t <= t1:
            return np.asarray(v0, float) + (np.asarray(v1, float) - np.asarray(v0, float)) * ease(t0, t1, t)
    return np.asarray(pairs[-1][1], float)


class Pose:
    def __init__(self):
        self.hips = np.zeros(3)          # how far the hips moved, meters (for a 1 m leg)
        # bone -> rotation relative to its parent. Hanging arms let the shoulders drop.
        self.turn = {}
        self.shrug = {"l": -8.0, "r": -8.0}
        self.arm = {"l": arm(6, 3, 14), "r": arm(6, 3, 14)}
        self.foot = {"l": foot(), "r": foot()}
        self.curl = {"l": 22.0, "r": 22.0}
        self.hand = {"l": np.eye(3), "r": np.eye(3)}


def arm(out, swing, bend, twist=0):
    """Degrees. out: away from the body. swing: forward. bend: elbow. twist: forearm inward."""
    return out, swing, bend, twist


def foot(z=0.0, lift=0.0, pitch=0.0, out=0.0, yaw=6.0, hang=None):
    """Where the foot is, for a 1 m leg. pitch over 0: heel up. hang=(thigh, knee): not on the ground."""
    return {"z": z, "lift": lift, "pitch": pitch, "out": out, "yaw": yaw, "hang": hang}


def stride(phase, length, stance, lift, heel=18.0, toe=38.0, drag=0.0, out=0.0, yaw=6.0):
    """One foot through a step: on the ground for the first `stance` of the phase, then forward."""
    phase %= 1.0
    if phase < stance:
        u = phase / stance
        z = length * (0.5 - u)
        pitch = -heel * (1 - ease(0, 0.22, u)) + toe * ease(0.60, 1.0, u) ** 1.4
        return foot(z, 0.0, pitch, out, yaw)
    u = (phase - stance) / (1 - stance)
    z = length * (-0.5 + ease(0, 1, u) * 1.0)
    up = lift * np.sin(np.pi * u ** 0.8) * (1 - drag)
    pitch = toe + (-heel - toe) * ease(0.0, 0.85, u)
    return foot(z, up, pitch, out, yaw)


# ---------------------------------------------------------------- people

def idle(t):
    p = Pose()
    b = np.sin(TAU * t)
    s = np.sin(TAU * t + 0.8)
    p.hips = np.array([0.010 * s, -0.012 - 0.003 * b, 0])
    p.turn = {"pelvis": turn(0, 2 * s, 0.8 * s), "spine_02": turn(1.0 * b, -1 * s), "spine_03": turn(-1.6 * b),
              "neck_01": turn(3), "head": turn(-2 + 0.8 * b, 3 * np.sin(TAU * t + 2))}
    p.arm = {k: arm(9 + b, 2, 16 + 2 * b, 10) for k in "lr"}
    p.foot = {"l": foot(0.05, yaw=10), "r": foot(-0.05, yaw=12)}
    return p


def walk(t):
    p = Pose()
    c, s = np.cos(TAU * t), np.sin(TAU * t)
    p.hips = np.array([0.018 * s, -0.030 - 0.016 * np.cos(2 * TAU * t), 0])
    p.turn = {"pelvis": turn(3, -7 * c, 3 * s), "spine_01": turn(1, 3 * c, -2 * s), "spine_03": turn(1, 8 * c, -1 * s),
              "neck_01": turn(2, -2 * c), "head": turn(-3, -3 * c)}
    p.arm = {"l": arm(7, -22 * c - 2, 20 - 10 * c, 12), "r": arm(7, 22 * c - 2, 20 + 10 * c, 12)}
    p.foot = {"l": stride(t, 0.80, 0.62, 0.09), "r": stride(t + 0.5, 0.80, 0.62, 0.09)}
    return p


def run(t):
    p = Pose()
    c, s = np.cos(TAU * t - 0.3), np.sin(TAU * t - 0.3)
    p.hips = np.array([0.010 * s, -0.055 - 0.035 * np.cos(2 * TAU * t - 1.3), 0])
    p.turn = {"pelvis": turn(9, -12 * c, 4 * s), "spine_01": turn(4, 6 * c, -2 * s), "spine_03": turn(3, 16 * c, -2 * s),
              "neck_01": turn(-4, -5 * c), "head": turn(-8, -5 * c)}
    p.arm = {"l": arm(12, -42 * c - 4, 84 - 14 * c, 22), "r": arm(12, 42 * c - 4, 84 + 14 * c, 22)}
    p.curl = {"l": 55.0, "r": 55.0}
    p.foot = {"l": stride(t, 1.02, 0.36, 0.34, 6, 52, yaw=3), "r": stride(t + 0.5, 1.02, 0.36, 0.34, 6, 52, yaw=3)}
    return p


def fall(t):
    p = Pose()
    s = np.sin(TAU * t)
    p.turn = {"pelvis": turn(6), "spine_01": turn(4), "spine_03": turn(4 + s), "head": turn(-4)}
    p.arm = {"l": arm(48 + 4 * s, 8, 42), "r": arm(44 - 4 * s, 16, 46)}
    p.foot = {"l": foot(pitch=30, hang=(38 + 3 * s, 62)), "r": foot(pitch=34, hang=(8 - 3 * s, 40))}
    return p


def punch(t):
    p = Pose()
    wind = keys(t, (0, 0), (0.22, 1), (0.42, -1), (0.55, -0.9), (1, 0))
    hit = keys(t, (0, 0), (0.22, 0), (0.42, 1), (0.55, 0.95), (1, 0))
    p.hips = np.array([0, -0.05, 0.07 * hit - 0.02])
    p.turn = {"pelvis": turn(3, -10 * wind), "spine_01": turn(3, -8 * wind), "spine_03": turn(4, -20 * wind), "head": turn(-4, 26 * wind)}
    p.arm = {"l": arm(16, 34, 112, 40), "r": arm(16 + 6 * hit, 20 - 20 * max(wind, 0) + 66 * hit, 108 - 98 * hit, 40)}
    p.curl = {"l": 78.0, "r": 78.0}
    p.foot = {"l": foot(0.17, yaw=4), "r": foot(-0.17, pitch=16 + 14 * hit, yaw=28)}
    return p


# ---------------------------------------------------------------- zombies

def dead_idle(t):
    p = Pose()
    b, s = np.sin(TAU * t), np.sin(TAU * t + 1.1)
    jerk = np.exp(-(((t - 0.62) / 0.03) ** 2))
    p.hips = np.array([0.028 * s, -0.045 + 0.004 * b, 0.012 * b])
    p.turn = {"pelvis": turn(6, 4 * s, 3 * s), "spine_01": turn(8 + b, -3, 4 * s), "spine_02": turn(7), "spine_03": turn(9 + 2 * b, -4, -5),
              "neck_01": turn(-2, 0, 9), "head": turn(-6 + 3 * b, 7 * s + 14 * jerk, 13 - 9 * jerk)}
    p.arm = {"l": arm(8, 13 + 3 * b, 24 + 14 * jerk, 20), "r": arm(12, 20 + 2 * s, 38, 34)}
    p.curl = {"l": 32.0 + 20 * jerk, "r": 40.0}
    p.hand = {"l": turn(12), "r": turn(20)}
    p.foot = {"l": foot(0.07, yaw=16), "r": foot(-0.08, yaw=-8)}
    return p


def shamble(t):
    p = Pose()
    c, s = np.cos(TAU * t), np.sin(TAU * t)
    p.hips = np.array([0.050 * s - 0.01, -0.065 - 0.022 * np.cos(2 * TAU * t) - 0.018 * s, 0.02 * c])
    p.turn = {"pelvis": turn(8, -9 * c, 7 * s), "spine_01": turn(9, 4 * c, -6 * s), "spine_02": turn(7, 0, -4 * s),
              "spine_03": turn(9 + 3 * np.cos(2 * TAU * t), 9 * c, 5), "neck_01": turn(-6, 0, 8), "head": turn(-12 + 4 * s, -5 * c, 13 + 4 * s)}
    p.arm = {"l": arm(6, 58 + 6 * s, 34 + 8 * c, 30), "r": arm(12, 12 - 10 * c, 26 + 6 * s, 26)}
    p.curl = {"l": 38.0, "r": 30.0}
    p.hand = {"l": turn(28 + 6 * c), "r": turn(16)}
    p.foot = {"l": stride(t, 0.56, 0.60, 0.07, 6, 26, yaw=12), "r": stride(t + 0.46, 0.50, 0.66, 0.022, 0, 34, yaw=34, out=0.03)}
    return p


def chase(t):
    p = run(t)
    c, s = np.cos(TAU * t - 0.3), np.sin(TAU * t - 0.3)
    p.turn = {"pelvis": turn(14, -12 * c, 7 * s), "spine_01": turn(9, 6 * c, -4 * s), "spine_02": turn(6),
              "spine_03": turn(6, 9 * c, 4), "neck_01": turn(-14, 0, 6), "head": turn(-20, -5 * c, 9 + 6 * s)}
    p.arm = {"l": arm(12, 76 + 10 * s, 30 + 10 * c, 30), "r": arm(15, 62 - 14 * s, 44 - 10 * c, 30)}
    p.curl = {"l": 40.0, "r": 46.0}
    p.hand = {"l": turn(-14), "r": turn(-6)}
    p.foot = {"l": stride(t, 0.86, 0.42, 0.24, 4, 44, yaw=8), "r": stride(t + 0.47, 0.80, 0.44, 0.17, 0, 44, yaw=20)}
    return p


def claw(t):
    p = Pose()
    up = keys(t, (0, 0), (0.32, 1), (0.50, 0), (1, 0))
    down = keys(t, (0, 0), (0.34, 0), (0.52, 1), (0.64, 0.9), (1, 0))
    rest = 1 - max(up, down)
    p.hips = np.array([0, -0.06 - 0.03 * down, 0.10 * down - 0.05 * up])
    p.turn = {"pelvis": turn(8 - 10 * up + 10 * down, 8 * up - 10 * down), "spine_01": turn(8 - 10 * up + 8 * down), "spine_02": turn(6 - 6 * up + 8 * down),
              "spine_03": turn(8 - 8 * up + 8 * down, 12 * up - 18 * down), "neck_01": turn(-4 - 8 * down, 0, 6 * rest), "head": turn(-8 - 16 * down, -4, 12 * rest + 5)}
    p.arm = {"l": arm(8 + 16 * up, 13 + 105 * up + 62 * down, 24 + 42 * up + 12 * down, 26), "r": arm(12 + 20 * up, 20 + 125 * up + 50 * down, 38 + 46 * up - 14 * down, 30)}
    p.curl = {"l": 34.0 + 22 * down, "r": 34.0 + 22 * down}
    p.hand = {"l": turn(12 - 40 * up + 24 * down), "r": turn(20 - 45 * up + 20 * down)}
    p.foot = {"l": foot(0.07 + 0.16 * ease(0.25, 0.48, t) * (1 - ease(0.72, 1, t)), 0.05 * np.sin(np.pi * np.clip((t - 0.25) / 0.23, 0, 1)) + 0.04 * np.sin(np.pi * np.clip((t - 0.72) / 0.28, 0, 1)), yaw=16),
              "r": foot(-0.08, pitch=24 * down, yaw=-8)}
    return p


def flinch(t):
    p = dead_idle(0)
    k = keys(t, (0, 0), (0.22, 1), (1, 0))
    for b, r in {"pelvis": turn(-8 * k, 8 * k), "spine_01": turn(-12 * k, 5 * k), "spine_03": turn(-14 * k, 14 * k), "head": turn(-18 * k, 0, -14 * k)}.items():
        p.turn[b] = p.turn[b] @ r
    p.hips = p.hips + np.array([0, -0.02, -0.06]) * k
    p.arm = {"l": arm(8 + 28 * k, 13 + 20 * k, 24 + 30 * k, 20), "r": arm(12 + 34 * k, 20 + 8 * k, 38 + 24 * k, 34)}
    return p


def die(t):
    """Knees give way, then face down on the ground, where it stays."""
    p = Pose()
    kneel = ease(0.05, 0.42, t)
    drop = ease(0.40, 0.72, t) ** 1.5
    bounce = 0.05 * np.sin(np.pi * np.clip((t - 0.72) / 0.14, 0, 1))
    settle = ease(0.7, 0.9, t)
    p.turn = {"pelvis": turn(8 + 6 * kneel + 80 * drop, 6 * kneel, 3 * kneel), "spine_01": turn(10 + 14 * kneel - 24 * drop), "spine_02": turn(7 - 8 * drop),
              "spine_03": turn(9 + 8 * kneel - 20 * drop), "neck_01": turn(6 * kneel - 10 * drop, 14 * drop), "head": turn(12 * kneel - 14 * drop, 48 * drop, 10 * (1 - drop))}
    p.hips = np.array([0.02 * kneel, -0.045 - 0.485 * kneel - 0.355 * drop + bounce * 0.5, 0.05 + 0.16 * kneel + 0.42 * drop])
    p.arm = {"l": arm(8 + 14 * kneel + 40 * drop, 13 - 6 * kneel + 150 * drop, 24 + 10 * kneel + 20 * drop, 20), "r": arm(12 + 10 * kneel + 12 * drop, 20 - 14 * kneel - 14 * drop, 38 - 24 * settle, 34)}
    p.curl = {"l": 34.0, "r": 28.0}
    # Thigh relative to the hips; when lying down both legs trail behind.
    knee = 8 + 97 * kneel - 101 * drop
    p.foot = {"l": foot(pitch=62 * kneel, hang=(12 + 6 * kneel - 5 * drop, knee)), "r": foot(pitch=66 * kneel, hang=(6 + 10 * kneel - 1 * drop, knee + 4 - 2 * drop))}
    return p


# name: (function, seconds, loops)
MOVES = {
    "person": {"idle": (idle, 4.0, True), "walk": (walk, 1.0, True), "run": (run, 0.68, True),
               "fall": (fall, 1.2, True), "punch": (punch, 0.75, False)},
    "zombie": {"idle": (dead_idle, 4.4, True), "walk": (shamble, 1.7, True), "run": (chase, 0.72, True),
               "attack": (claw, 1.25, False), "hit": (flinch, 0.5, False), "die": (die, 1.9, False)},
}


# ---------------------------------------------------------------- from a pose to bone rotations

def frame(d, hinge):
    d = d / np.linalg.norm(d)
    h = hinge - d * (hinge @ d)
    h /= np.linalg.norm(h)
    return np.stack([d, h, np.cross(d, h)], 1)


class Body:
    """The skeleton at rest: heads and tails of every bone, Y up, facing +Z."""

    def __init__(self, bones):
        self.head = {k: np.array(b["head"]) for k, b in bones.items()}
        self.tail = {k: np.array(b["tail"]) for k, b in bones.items()}
        self.parent = {k: b["parent"] for k, b in bones.items()}
        self.order = []
        while len(self.order) < len(bones):
            self.order += [k for k in bones if k not in self.order and (not self.parent[k] or self.parent[k] in self.order)]
        self.leg = np.linalg.norm(self.head["calf_l"] - self.head["thigh_l"]) + np.linalg.norm(self.head["foot_l"] - self.head["calf_l"])
        self.curls = {}
        for s in "lr":
            hand = self.head[f"hand_{s}"]
            across = np.cross(self.head[f"index_01_{s}"] - hand, self.head[f"pinky_01_{s}"] - hand)
            for f in ("index", "middle", "ring", "pinky"):
                for n in (1, 2, 3):
                    b = f"{f}_0{n}_{s}"
                    d = self.tail[b] - self.head[b]
                    axis = np.cross(across, d)
                    # Curling brings the tips toward the palm, which faces down and in at rest.
                    if (rot(axis, 40) @ d - d) @ np.array([-np.sign(hand[0]), -1.0, 0]) < 0:
                        axis = -axis
                    self.curls[b] = axis

    def solve(self, pose):
        """Each bone's rotation from its rest pose, in body space, and where the hips are."""
        D, pos = {}, {}
        hips = pose.hips * self.leg
        for b in self.order:
            up = self.parent[b]
            if not up:
                D[b], pos[b] = np.eye(3), self.head[b].copy()
                continue
            pos[b] = pos[up] + D[up] @ (self.head[b] - self.head[up])
            if b == "pelvis":
                pos[b] = pos[b] + hips
            kind, s = b[:-2], b[-1]
            sign = 1 if self.head[b][0] > 0 else -1
            local = np.eye(3)
            if kind == "clavicle":
                local = rot(FWD, pose.shrug[s] * sign)
            elif b in pose.turn:
                local = pose.turn[b]
            elif kind == "upperarm":
                D[b], D[f"lowerarm_{s}"] = self._arm(pose.arm[s], b, s, sign, D["spine_03"])
                continue
            elif kind == "thigh":
                self._leg(pose.foot[s], s, sign, D, pos)
                continue
            elif b in D:
                continue
            elif kind == "hand":
                h = pose.hand[s]
                f = frame(self.head[f"middle_01_{s}"] - self.head[b], self.curls[f"middle_01_{s}"])
                # In hand terms: pitch bends the wrist toward the palm.
                m = np.stack([f[:, 1], f[:, 0], np.cross(f[:, 1], f[:, 0])], 1)
                a = np.degrees(np.arctan2(h[2, 1], h[2, 2]))
                local = rot(m[:, 0], a)
            elif b in self.curls:
                n = int(b[-3])
                local = rot(self.curls[b], pose.curl[s] * (0.75, 1.0, 0.7)[n - 1])
            D[b] = D[up] @ local
        return D, pos["pelvis"] - self.head["pelvis"]

    def _arm(self, a, b, s, sign, chest):
        out, swing, bend, twist = a
        u0 = self.head[f"lowerarm_{s}"] - self.head[b]
        f0 = self.head[f"hand_{s}"] - self.head[f"lowerarm_{s}"]
        h0 = np.cross(u0, f0 + FWD * 0.4 * np.linalg.norm(f0))
        u = rot(SIDE, -swing) @ rot(FWD, out * sign) @ -UP
        # The elbow opens forward and, with twist, a little across the body.
        h = np.cross(u, rot(u, -twist * sign * -1) @ (rot(SIDE, -swing) @ FWD))
        f = rot(h, bend) @ u
        return chest @ frame(u, h) @ frame(u0, h0).T, chest @ frame(f, h) @ frame(f0, h0).T

    def _leg(self, f, s, sign, D, pos):
        th, ca, fo, ba = (f"{k}_{s}" for k in ("thigh", "calf", "foot", "ball"))
        H0, K0, A0, B0 = (self.head[k] for k in (th, ca, fo, ba))
        h0 = np.cross(A0 - H0, FWD)
        hip = pos[th]
        if f["hang"]:
            thigh, knee = f["hang"]
            base = D["pelvis"]
            t = base @ rot(SIDE, -thigh) @ rot(FWD, 3 * sign) @ -UP
            h = np.cross(t, base @ FWD) if abs(t @ (base @ FWD)) < 0.98 else np.cross(base @ -UP, base @ FWD)
            c = rot(h, -knee) @ t
            D[th] = frame(t, h) @ frame(K0 - H0, h0).T
            D[ca] = frame(c, h) @ frame(A0 - K0, h0).T
            D[fo] = D[ca] @ rot(SIDE, f["pitch"])
            pos[ca] = hip + D[th] @ (K0 - H0)
            pos[fo] = pos[ca] + D[ca] @ (A0 - K0)
            D[ba] = D[fo]
            return
        R = rot(UP, f["yaw"] * sign) @ rot(SIDE, f["pitch"])
        ground = np.array([sign * (0.075 + f["out"]), 0, f["z"]]) * np.array([self.leg / 0.8, 1, self.leg])
        flat = np.array([ground[0], A0[1] + f["lift"] * self.leg, self.head["pelvis"][2] + ground[2] - 0.01])
        # Roll over the ball of the foot, or over the heel.
        if f["pitch"] >= 0:
            pivot = np.array([B0[0], 0.0, B0[2]]) - A0
        else:
            pivot = np.array([0, -A0[1], -0.045])
        Y = rot(UP, f["yaw"] * sign)
        ankle = flat + Y @ pivot - R @ pivot
        l1, l2 = np.linalg.norm(K0 - H0), np.linalg.norm(A0 - K0)
        d = ankle - hip
        dist = np.linalg.norm(d)
        reach = (l1 + l2) * 0.997
        if dist > reach:
            d, dist = d * reach / dist, reach
        h = np.cross(d, rot(UP, f["yaw"] * sign * 0.7) @ FWD)
        h /= np.linalg.norm(h)
        a = np.degrees(np.arccos(np.clip((l1 ** 2 + dist ** 2 - l2 ** 2) / (2 * l1 * dist), -1, 1)))
        t = rot(h, a) @ d / dist * l1
        D[th] = frame(t, h) @ frame(K0 - H0, h0).T
        D[ca] = frame(d - t, h) @ frame(A0 - K0, h0).T
        D[fo] = R
        # Toes stay flat on the ground while the heel lifts.
        D[ba] = Y @ rot(SIDE, min(f["pitch"], 0) + max(f["pitch"], 0) * (0.25 if f["lift"] < 0.01 else 0.6))
