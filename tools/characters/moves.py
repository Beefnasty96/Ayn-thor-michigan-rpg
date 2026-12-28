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
        self.reach = {}                  # hand -> (left, up, forward, how much): on the ground, see _crawl_hand
        self.gun = None                  # a Gun: both arms then reach for it instead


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


def mix(a, b, t):
    """Part of the way from one pose to another. Both must have their feet off the ground (hang)."""
    p = Pose()
    lerp = lambda x, y: tuple(np.array(x, float) * (1 - t) + np.array(y, float) * t)
    p.hips = a.hips * (1 - t) + b.hips * t
    none = np.eye(3)
    p.turn = {k: between(a.turn.get(k, none), b.turn.get(k, none), t) for k in a.turn | b.turn}
    for s in "lr":
        p.shrug[s] = a.shrug[s] * (1 - t) + b.shrug[s] * t
        p.arm[s] = lerp(a.arm[s], b.arm[s])
        p.curl[s] = a.curl[s] * (1 - t) + b.curl[s] * t
        p.hand[s] = between(a.hand[s], b.hand[s], t)
        p.foot[s] = foot(pitch=a.foot[s]["pitch"] * (1 - t) + b.foot[s]["pitch"] * t, hang=lerp(a.foot[s]["hang"], b.foot[s]["hang"]))
        ra, rb = a.reach.get(s), b.reach.get(s)
        if ra or rb:
            (xa, wa), (xb, wb) = ((r[:3], r[3]) if r else (None, 0) for r in (ra, rb))
            p.reach[s] = (*lerp(xa or xb, xb or xa), wa * (1 - t) + wb * t)
    return p


def prone(chest, head, sway=0.0):
    """On the belly, with the chest and the head lifted by so many degrees."""
    p = Pose()
    p.turn = {"pelvis": turn(90, 0, 0) @ rot(UP, 0.4 * sway), "spine_01": turn(-0.30 * chest, 0, sway), "spine_02": turn(-0.35 * chest, 0, sway),
              "spine_03": turn(-0.35 * chest, 0, -1.2 * sway), "neck_01": turn(-0.4 * head, 0, -0.5 * sway), "head": turn(-0.6 * head)}
    p.hips = np.array([0, -0.82, 0.55])
    p.shrug = {"l": 6.0, "r": 6.0}
    p.arm = {"l": arm(40, 120, 60), "r": arm(40, 120, 60)}
    p.curl = {"l": 34.0, "r": 34.0}
    p.foot = {"l": foot(pitch=62, hang=(13, 6)), "r": foot(pitch=62, hang=(10, 3))}
    return p


def crawl(t):
    """Pulls itself along, hand over hand. The legs only trail."""
    s = np.sin(TAU * t)
    p = prone(40 + 4 * np.cos(2 * TAU * t), 44, 9 * s)
    for k, ph in (("l", t), ("r", t + 0.5)):
        ph %= 1.0
        sign = 1 if k == "l" else -1
        if ph < 0.6:                     # the hand stays put and the body goes past it
            z, up = 0.42 - 0.40 * ph / 0.6, 0.0
        else:
            u = (ph - 0.6) / 0.4
            z, up = 0.02 + 0.40 * ease(0, 1, u), 0.13 * np.sin(np.pi * u)
        p.reach[k] = (sign * (0.21 + 0.03 * np.sin(np.pi * ph)), up, z, 1.0)
        p.curl[k] = 26.0 + 26.0 * (ph < 0.6)
    p.foot = {"l": foot(pitch=62, hang=(14 + 5 * s, 6 + 12 * max(s, 0))), "r": foot(pitch=62, hang=(14 - 5 * s, 6 + 12 * max(-s, 0)))}
    return p


def fall_down(t):
    """A leg gives way: down on the knees, then forward onto the hands."""
    return mix(die(min(t * 0.98, 0.72)), crawl(0), ease(0.45, 0.95, t))


def crawl_attack(t, side):
    p = crawl(0)
    sign = 1 if side == "l" else -1
    up = keys(t, (0, 0), (0.35, 1), (0.55, 0), (1, 0))
    out = keys(t, (0, 0), (0.35, 0.3), (0.55, 1), (0.7, 0.9), (1, 0))
    x, y, z, w = p.reach[side]
    p.reach[side] = (x * (1 - 0.6 * out), y + 0.38 * up + 0.05 * out, z + (0.50 - z) * out, w)
    p.curl[side] = 30.0 + 20 * out
    for b, r in {"spine_03": turn(-10 * up, 0, 6 * sign * up), "head": turn(-10 * up)}.items():
        p.turn[b] = p.turn[b] @ r
    return p


def lie(t):
    """Nothing left to move with but the neck and a little of the back."""
    s, c = np.sin(TAU * t), np.cos(TAU * t)
    snap = np.exp(-(((t - 0.55) / 0.05) ** 2))
    p = prone(9 + 5 * s, 34 + 14 * s + 12 * snap, 5 * c)
    p.turn["head"] = p.turn["head"] @ turn(0, 22 * c, 8 * s)
    p.reach = {"l": (0.30, 0, 0.16, 1.0), "r": (-0.32, 0, -0.12, 1.0)}
    return p


def die_down(t):
    flat = prone(0, 0)
    flat.turn["neck_01"], flat.turn["head"] = turn(-4, 14), turn(-6, 48)
    flat.reach = {"l": (0.27, 0, 0.30, 1.0), "r": (-0.30, 0, -0.22, 1.0)}
    return mix(crawl(0), flat, ease(0, 0.6, t) ** 1.3)


def limp(t, side):
    """An ankle that carries nothing: a hop off the good leg, and the bad one dragged after."""
    p = shamble(t)
    bad = t if side == "l" else t + 0.46
    on = np.sin(np.pi * np.clip((bad % 1.0) / 0.6, 0, 1))
    sign = 1 if side == "l" else -1      # roll over 0 leans to the right
    p.hips = p.hips + np.array([-0.05 * sign * on, -0.05 * on, 0])
    p.turn["pelvis"] = p.turn["pelvis"] @ turn(6 * on, 0, -9 * sign * on)
    p.turn["spine_01"] = p.turn["spine_01"] @ turn(4 * on, 0, 14 * sign * on)
    p.foot[side] = stride(bad, 0.38, 0.62, 0.012, 0, 20, yaw=42, out=0.05)
    return p


# ---------------------------------------------------------------- a pistol in both hands

class Gun:
    """Where the pistol is, and what the left hand does. Its own axes are left, up, forward, and its
    origin is where the web of the hand sits, as in tools/weapons/m1911.py."""

    def __init__(self, at, pitch=0.0, yaw=0.0, roll=0.0):
        self.at = np.asarray(at, float)  # (left, up, forward) from between the shoulders, for a 1 m leg
        self.turn = turn(pitch, yaw, roll)
        self.left = "hold"               # or two grips and how far between them: (a, b, 0..1)
        self.mag = np.zeros(3)           # how far the magazine is out, meters; None: in the left hand


def unit(*v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


# How a hand holds on, as (left, up, forward) in the gun's axes: where the middle knuckle is (meters), where the
# fingers and the palm point, and the direction of each finger's three bones.
CLOSED = [unit(0.50, -0.14, 0.85), unit(1.0, -0.02, -0.10), unit(0.42, 0.06, -0.90)]
RIGHT = {
    "knuckle": np.array([-0.030, -0.036, 0.018]), "point": unit(-0.24, 0.02, 0.96), "palm": unit(0.95, 0.0, 0.26),
    "index": [unit(0.10, 0.18, 0.97), unit(0.42, 0.06, 0.90), unit(0.86, -0.04, 0.42)],
    "middle": CLOSED, "ring": CLOSED, "pinky": CLOSED,
    "thumb": [unit(0.66, 0.24, 0.70), unit(0.46, -0.16, 0.88), unit(0.05, -0.22, 0.97)],
}
OVER = [unit(-0.62, -0.26, 0.74), unit(-1.0, -0.10, 0.06), unit(-0.70, -0.05, -0.70)]
LEFT = {
    "knuckle": np.array([0.043, -0.042, 0.032]), "point": unit(0.16, -0.10, 0.96), "palm": unit(-0.96, -0.10, 0.12),
    "index": OVER, "middle": OVER, "ring": OVER, "pinky": OVER,
    "thumb": [unit(0.02, 0.44, 0.90), unit(-0.16, 0.02, 0.98), unit(-0.06, -0.06, 1.0)],
}
# Holding a magazine by its sides, with the heel of the hand under it.
PINCH = [unit(-0.42, 0.82, 0.30), unit(-0.90, 0.40, 0.10), unit(-0.80, 0.0, -0.60)]
MAG = {
    "knuckle": np.array([0.030, -0.088, 0.004]), "point": unit(0.10, 0.90, 0.36), "palm": unit(-0.96, 0.10, 0.0),
    "index": [unit(-0.10, 0.94, 0.30), unit(-0.35, 0.92, 0.20), unit(-0.45, 0.88, 0.10)], "middle": PINCH, "ring": PINCH, "pinky": PINCH,
    "thumb": [unit(-0.30, 0.55, -0.70), unit(-0.45, 0.85, -0.20), unit(-0.45, 0.88, 0.10)],
}
WELL = unit(0, -0.965, -0.262)           # the way a magazine slides out
POUCH = np.array([0.20, -0.56, 0.02])    # where the spare magazines are, like Gun.at


def shifted(grip, by):
    return grip | {"knuckle": grip["knuckle"] + by}


def standing(t):
    p = Pose()
    b = np.sin(TAU * t)
    p.hips = np.array([0, -0.035 - 0.002 * b, 0])
    p.turn = {"pelvis": turn(4), "spine_01": turn(3), "spine_03": turn(3 + 0.4 * b), "neck_01": turn(2), "head": turn(-5)}
    p.shrug = {"l": 2.0, "r": 2.0}
    p.foot = {"l": foot(0.13, yaw=8, out=0.03), "r": foot(-0.13, yaw=22, out=0.03)}
    return p


def pistol_aim(t):
    p = standing(t)
    p.gun = Gun((0.0, 0.225, 0.52))
    return p


def pistol_ready(t):
    p = standing(t)
    p.gun = Gun((0.0, -0.20, 0.42), pitch=38)
    return p


def pistol_reload(t):
    """Drops the magazine, takes one from the belt, pushes it home and is back on target."""
    p = pistol_aim(0)
    back = keys(t, (0, 0), (0.16, 1), (0.74, 1), (1, 0))
    push = np.exp(-(((t - 0.72) / 0.035) ** 2))
    p.gun = Gun(np.array([0, 0.225, 0.52]) + np.array([-0.02, -0.12, -0.10]) * back + np.array([0, 0.018, 0]) * push,
                pitch=-24 * back, yaw=10 * back, roll=26 * back)
    far = shifted(MAG, WELL * 0.13)
    if t < 0.10:
        p.gun.left = (LEFT, LEFT, 0)
    elif t < 0.34:
        p.gun.left = (LEFT, "pouch", ease(0.10, 0.34, t))
    elif t < 0.60:
        p.gun.left = ("pouch", far, ease(0.40, 0.60, t))
    elif t < 0.74:
        p.gun.left = (far, MAG, ease(0.62, 0.72, t))
    else:
        p.gun.left = (MAG, LEFT, ease(0.76, 0.94, t))
    if t < 0.08:
        p.gun.mag = np.zeros(3)
    elif t < 0.36:
        s = (t - 0.08) * 2.2             # seconds since it was let go
        p.gun.mag = WELL * min(4.9 * s * s + 0.3 * s, 1.6)
    elif t < 0.72:
        p.gun.mag = None
    p.turn["head"] = turn(-5 + 14 * back, 0, 0)
    return p


# ---------------------------------------------------------------- an axe in both hands

class Axe:
    """Where a long-handled tool is. Its axes are left, up (along the handle to the head) and forward (to the edge),
    and its origin is where the right hand holds it, as in tools/weapons/fire_axe.py. The hands find their own way
    around the handle."""

    LEFT_AT = -0.34                      # where the left hand holds it, meters along the handle
    SLIDES = False                       # whether that hand slides along it where the arm is too short

    def __init__(self, hand, handle, edge, slide=0.0):
        self.hand = np.asarray(hand, float)   # the right hand: (left, up, forward) from between the shoulders, for a 1 m leg
        h = unit(*handle)
        e = np.asarray(edge, float)
        e = unit(*(e - h * (e @ h)))
        self.turn = np.stack([np.cross(h, e), h, e], 1)
        self.slide = slide               # how far the right hand has slid down the handle, meters


class Shovel(Axe):
    """The same for a shovel, as in tools/weapons/shovel.py: up runs to the blade, forward is out of its hollow face."""

    LEFT_AT = 0.40
    SLIDES = True


FIST = {"knuckle": np.array([-0.030, 0.0, 0.020]), "index": CLOSED, "middle": CLOSED, "ring": CLOSED, "pinky": CLOSED,
        "thumb": [unit(0.60, 0.42, 0.68), unit(0.72, 0.10, 0.70), unit(0.92, -0.20, 0.10)]}


def swung(hand, plane, angle, slide=0.0, tool=Axe):
    """The axe partway through a swing. plane: (up, across), what the handle turns from and toward. angle: how far, in
    degrees. The edge leads."""
    a, b = unit(*plane[0]), np.asarray(plane[1], float)
    b = unit(*(b - a * (a @ b)))
    t = np.radians(angle)
    return tool(hand, a * np.cos(t) + b * np.sin(t), b * np.cos(t) - a * np.sin(t), slide)


def through(t, *stops):
    """Runs through (time, axe) stops, turning the short way."""
    for (t0, a), (t1, b) in zip(stops, stops[1:]):
        if t <= t1:
            k = ease(t0, t1, t)
            out = type(a)(a.hand * (1 - k) + b.hand * k, (0, 1, 0), (0, 0, 1), a.slide * (1 - k) + b.slide * k)
            out.turn = between(a.turn, b.turn, k)
            return out
    return stops[-1][1]


CARRY = Axe((-0.13, -0.22, 0.38), (-0.42, 0.88, 0.22), (0.25, -0.1, 1.0))


def axe_stance(t, yaw=0.0, bow=0.0):
    p = standing(t)
    p.turn = {"pelvis": turn(4, 0.25 * yaw), "spine_01": turn(3 + 0.3 * bow, 0.2 * yaw), "spine_02": turn(0.3 * bow, 0.2 * yaw),
              "spine_03": turn(3 + 0.4 * bow, 0.35 * yaw), "neck_01": turn(2, -0.4 * yaw), "head": turn(-5 - 0.6 * bow, -0.5 * yaw)}
    p.shrug = {"l": 0.0, "r": 0.0}
    return p


def axe_ready(t):
    p = axe_stance(t)
    p.gun = Axe(CARRY.hand + np.array([0, 0.004 * np.sin(TAU * t), 0]), (-0.42, 0.88, 0.22), (0.25, -0.1, 1.0))
    return p


# Straight ahead, and across: right to left and a little down, or back the other way.
ACROSS = ((0, 0.30, 1.0), (0.95, -0.30, 0))
BACK = ((0, 0.30, 1.0), (-0.95, -0.20, 0))
OVER_HEAD = ((0, 1.0, 0), (0, 0, 1.0))
AFTER = swung((0.24, -0.34, 0.34), ACROSS, 85, 0.10)


def axe_swing(t):
    """From the right shoulder across to the left. It lands at 0.46."""
    p = axe_stance(0, keys(t, (0, 0), (0.30, -34), (0.46, 4), (0.62, 34), (0.74, 30), (1, 0)), keys(t, (0, 0), (0.3, 0), (0.5, 8), (1, 0)))
    p.gun = through(t, (0, CARRY), (0.30, swung((-0.30, -0.02, 0.18), ACROSS, -118)), (0.385, swung((-0.20, -0.06, 0.40), ACROSS, -62, 0.05)),
                    (0.46, swung((0.0, -0.08, 0.50), ACROSS, 0, 0.12)), (0.60, AFTER), (0.72, AFTER), (1, CARRY))
    return p


def axe_back(t):
    """And back again from there. It lands at 0.42."""
    p = axe_stance(0, keys(t, (0, 32), (0.22, 38), (0.42, 0), (0.58, -30), (0.72, -26), (1, 0)), 5)
    p.gun = through(t, (0, AFTER), (0.24, swung((0.22, -0.12, 0.30), BACK, -100, 0.06)), (0.34, swung((0.12, -0.10, 0.44), BACK, -52, 0.10)),
                    (0.42, swung((0.0, -0.08, 0.50), BACK, 0, 0.12)), (0.56, swung((-0.26, -0.26, 0.34), BACK, 78, 0.06)),
                    (0.70, swung((-0.27, -0.27, 0.33), BACK, 82, 0.06)), (1, CARRY))
    return p


def axe_chop(t):
    """Overhead, with everything behind it. It lands at 0.52."""
    p = axe_stance(0, keys(t, (0, 0), (0.36, -8), (0.52, 0), (1, 0)), keys(t, (0, 0), (0.36, -16), (0.52, 14), (0.62, 26), (0.74, 24), (1, 0)))
    p.gun = through(t, (0, CARRY), (0.34, swung((-0.07, 0.34, 0.16), OVER_HEAD, -52, 0.02)), (0.44, swung((-0.04, 0.24, 0.40), OVER_HEAD, 22, 0.10)),
                    (0.52, swung((0.0, -0.10, 0.50), OVER_HEAD, 84, 0.16)), (0.64, swung((0.02, -0.42, 0.42), OVER_HEAD, 122, 0.16)),
                    (0.76, swung((0.02, -0.42, 0.42), OVER_HEAD, 120, 0.14)), (1, CARRY))
    return p


# ---------------------------------------------------------------- a shovel in both hands

# In first person the arms turn with the view, so digging goes ahead, not down: the player looks where the blade goes.
HAUL = Shovel((-0.20, -0.42, 0.10), (0.34, 0.12, 0.93), (-0.10, 1.0, 0.0))      # carried, the blade ahead and face up
ALOFT = Shovel((-0.19, -0.24, 0.02), (0.22, -0.04, 0.97), (0, 1.0, 0.1))        # drawn back
STUCK = Shovel((-0.10, -0.20, 0.42), (0.05, -0.24, 0.97), (0, 1.0, 0.25))       # the blade in the ground
PRIED = Shovel((-0.13, -0.44, 0.30), (0.10, 0.02, 0.99), (0, 1.0, 0.0))         # the handle pushed down
LIFTED = Shovel((-0.19, -0.33, 0.08), (0.28, 0.10, 0.95), (0, 1.0, 0.0))
TOSSED = Shovel((-0.10, -0.24, 0.14), (0.80, 0.22, 0.55), (0.45, 0.85, -0.2))
EMPTIED = Shovel((-0.08, -0.24, 0.16), (0.88, 0.12, 0.46), (0.35, 0.10, 0.92))


def shovel_ready(t):
    p = axe_stance(t, -10)
    p.gun = Shovel(HAUL.hand + np.array([0, 0.004 * np.sin(TAU * t), 0]), (0.34, 0.12, 0.93), (-0.10, 1.0, 0.0))
    return p


def shovel_dig(t):
    """Into the ground, prying it loose, and the dirt over the left side. The blade goes in at 0.30."""
    p = axe_stance(0, keys(t, (0, -10), (0.16, -14), (0.30, -6), (0.50, -12), (0.64, 12), (0.78, 26), (1, -10)),
                   keys(t, (0, 0), (0.16, -6), (0.30, 16), (0.44, 18), (0.62, 2), (0.8, 2), (1, 0)))
    p.gun = through(t, (0, HAUL), (0.16, ALOFT), (0.30, STUCK), (0.46, PRIED), (0.60, LIFTED), (0.74, TOSSED), (0.84, EMPTIED), (1, HAUL))
    return p


def shovel_fill(t):
    """Dirt from the left side, thrown ahead. It leaves the blade at 0.62."""
    p = axe_stance(0, keys(t, (0, -10), (0.24, 30), (0.40, 26), (0.62, -4), (0.76, -8), (1, -10)),
                   keys(t, (0, 0), (0.24, 16), (0.40, 10), (0.62, 4), (1, 0)))
    low = Shovel((-0.08, -0.36, 0.20), (0.70, -0.34, 0.62), (0.35, 0.9, 0.1))
    full = Shovel((-0.12, -0.30, 0.12), (0.64, 0.06, 0.76), (0, 1.0, 0))
    thrown = Shovel((-0.10, -0.24, 0.30), (0.16, 0.10, 0.98), (0.1, 1.0, 0))
    shaken = Shovel((-0.10, -0.24, 0.30), (0.12, -0.16, 0.98), (0.92, 0.25, 0))
    p.gun = through(t, (0, HAUL), (0.24, low), (0.40, full), (0.60, thrown), (0.74, shaken), (1, HAUL))
    return p


def shovel_hit(t):
    """The flat of the blade, from the right shoulder across to the left. It lands at 0.46."""
    p = axe_stance(0, keys(t, (0, -10), (0.30, -36), (0.46, 4), (0.62, 32), (0.74, 28), (1, -10)), keys(t, (0, 0), (0.3, 0), (0.5, 8), (1, 0)))
    s = lambda hand, angle: swung(hand, ACROSS, angle, 0.0, Shovel)
    p.gun = through(t, (0, HAUL), (0.30, s((-0.26, -0.10, 0.12), -100)), (0.385, s((-0.20, -0.12, 0.26), -52)), (0.46, s((-0.06, -0.14, 0.32), 0)),
                    (0.60, s((0.12, -0.30, 0.22), 62)), (0.72, s((0.12, -0.30, 0.22), 64)), (1, HAUL))
    return p


# ---------------------------------------------------------------- zombies that hunt, are pushed, fall and get up again

def add(p, turns):
    """Turns these bones a little more."""
    for b, r in turns.items():
        p.turn[b] = p.turn.get(b, np.eye(3)) @ r
    return p


def stare(t):
    """Another way to stand about: head back, mouth to the sky, the arms dangling."""
    p = Pose()
    s, c = np.sin(TAU * t), np.cos(TAU * t)
    tic = np.exp(-(((t - 0.35) / 0.025) ** 2))
    p.hips = np.array([-0.030 * s, -0.035 - 0.004 * c, 0.015 * c])
    p.turn = {"pelvis": turn(2, -5 * s, -4 * s), "spine_01": turn(3 + c, 3, -5 * s), "spine_02": turn(4), "spine_03": turn(6 + 2 * c, 5, 6),
              "neck_01": turn(-12, 0, -8), "head": turn(-20 + 4 * c, -10 * s - 16 * tic, -10 + 8 * tic)}
    p.arm = {"l": arm(5, 4 + 3 * s, 12, 8), "r": arm(7, 8 - 3 * s, 20 + 18 * tic, 16)}
    p.curl = {"l": 26.0, "r": 30.0 + 26 * tic}
    p.hand = {"l": turn(18), "r": turn(10)}
    p.foot = {"l": foot(-0.06, yaw=-4), "r": foot(0.09, yaw=20)}
    return p


def plod(t):
    """Another way to wander: upright and stiff, the arms slack, the left leg swung around."""
    p = Pose()
    c, s = np.cos(TAU * t), np.sin(TAU * t)
    p.hips = np.array([0.042 * s, -0.050 - 0.016 * np.cos(2 * TAU * t), 0])
    p.turn = {"pelvis": turn(3, -8 * c, 6 * s), "spine_01": turn(4, 5 * c, -9 * s), "spine_02": turn(4, 0, -3 * s), "spine_03": turn(12, 7 * c, -6),
              "neck_01": turn(10, 0, -9), "head": turn(8 + 4 * np.cos(2 * TAU * t), -4 * c, -14 - 5 * s)}
    p.arm = {"l": arm(6, 5 + 12 * c, 10 + 4 * s, 12), "r": arm(8, 6 - 9 * c, 16, 22)}
    p.curl = {"l": 28.0, "r": 34.0}
    p.hand = {"l": turn(14), "r": turn(20)}
    p.foot = {"l": stride(t, 0.46, 0.64, 0.03, 0, 24, yaw=4, out=0.02 + 0.05 * max(-s, 0)), "r": stride(t + 0.52, 0.54, 0.60, 0.06, 4, 28, yaw=18)}
    return p


def hunt(t):
    """After somebody it sees: leaning into it, both arms out for them."""
    p = Pose()
    c, s = np.cos(TAU * t), np.sin(TAU * t)
    p.hips = np.array([0.046 * s, -0.075 - 0.026 * np.cos(2 * TAU * t), 0.03 + 0.015 * c])
    p.turn = {"pelvis": turn(11, -11 * c, 7 * s), "spine_01": turn(9, 5 * c, -6 * s), "spine_02": turn(6, 0, -4 * s),
              "spine_03": turn(6 + 3 * np.cos(2 * TAU * t), 10 * c, 3), "neck_01": turn(-14, 0, 5), "head": turn(-15 + 4 * s, -6 * c, 9 + 5 * s)}
    p.arm = {"l": arm(4, 82 + 7 * s, 22 + 10 * c, 26), "r": arm(9, 68 - 9 * s, 34 - 9 * c, 30)}
    p.curl = {"l": 30.0 + 10 * s, "r": 36.0 - 10 * s}
    p.hand = {"l": turn(-10 + 6 * c), "r": turn(4 - 6 * c)}
    p.foot = {"l": stride(t, 0.80, 0.56, 0.12, 6, 36, yaw=10), "r": stride(t + 0.47, 0.74, 0.60, 0.06, 0, 40, yaw=24, out=0.02)}
    return p


def lurch(t):
    """The same for one with a bad side: an arm reaches, the other hangs, and it throws itself from step to step."""
    p = Pose()
    c, s = np.cos(TAU * t), np.sin(TAU * t)
    p.hips = np.array([0.066 * s, -0.085 - 0.022 * np.cos(2 * TAU * t) + 0.024 * s, 0.05 * c])
    p.turn = {"pelvis": turn(10 + 4 * s, -14 * c, 11 * s), "spine_01": turn(8, 6 * c, -11 * s), "spine_02": turn(8, 0, -5 * s),
              "spine_03": turn(9, -10 + 9 * c, -7), "neck_01": turn(-12, 0, -8), "head": turn(-16, 8 - 6 * c, -13 + 6 * s)}
    p.arm = {"l": arm(9, 14 - 16 * c, 18, 14), "r": arm(4, 88 - 8 * s, 14 + 10 * c, 22)}
    p.curl = {"l": 30.0, "r": 24.0 + 16 * s}
    p.hand = {"l": turn(18), "r": turn(-16)}
    p.foot = {"l": stride(t, 0.66, 0.54, 0.05, 0, 30, yaw=26, out=0.03), "r": stride(t + 0.44, 0.80, 0.62, 0.11, 8, 36, yaw=6)}
    return p


def thump(t):
    """Both fists on a door, one after the other. They land at 0.22 and 0.72."""
    p = Pose()
    blow = lambda u: keys(u % 1.0, (0, 0.55), (0.10, 1), (0.22, 0), (0.34, 0.05), (1, 0.55))     # 1: drawn back
    l, r = blow(t), blow(t + 0.5)
    hit = np.exp(-((((t % 0.5) - 0.22) / 0.05) ** 2))
    p.hips = np.array([0.02 * (r - l), -0.05 - 0.02 * hit, 0.05 + 0.05 * hit])
    p.turn = {"pelvis": turn(9 + 3 * hit, 8 * (l - r)), "spine_01": turn(7 + 4 * hit, 5 * (l - r)), "spine_02": turn(6), "spine_03": turn(4 + 3 * hit, 12 * (l - r)),
              "neck_01": turn(-10, 0, 6), "head": turn(-10 + 8 * hit, 8 * (r - l), 10)}
    p.arm = {k: arm(9 + 9 * v, 92 + 34 * v, 34 + 58 * v, 24) for k, v in (("l", l), ("r", r))}
    p.curl = {"l": 72.0, "r": 60.0}
    p.hand = {"l": turn(-8), "r": turn(-8)}
    p.foot = {"l": foot(0.12, yaw=12), "r": foot(-0.14, pitch=10 * hit, yaw=20)}
    return p


def bite(t):
    """Takes hold with both hands and goes for the flesh with its teeth. They meet at 0.50."""
    p = Pose()
    out = keys(t, (0, 0), (0.26, 0.8), (0.42, 1), (0.66, 0.9), (1, 0))
    jaw = keys(t, (0, 0), (0.30, -0.35), (0.50, 1), (0.60, 0.8), (0.68, 1), (1, 0))
    tear = np.sin(np.pi * np.clip((t - 0.52) / 0.26, 0, 1))
    p.hips = np.array([0, -0.05 - 0.05 * jaw, 0.04 * out + 0.12 * max(jaw, 0)])
    p.turn = {"pelvis": turn(8 + 8 * jaw), "spine_01": turn(8 + 10 * jaw), "spine_02": turn(6 + 8 * jaw), "spine_03": turn(8 + 6 * jaw, 8 * tear),
              "neck_01": turn(-4 - 14 * out + 22 * max(jaw, 0), 6 * tear, 6), "head": turn(-10 - 14 * out + 16 * max(jaw, 0), 16 * tear, 10)}
    p.arm = {"l": arm(8 + 8 * out, 14 + 74 * out, 24 + 4 * out + 44 * max(jaw, 0), 26), "r": arm(12 + 6 * out, 20 + 66 * out, 38 - 8 * out + 46 * max(jaw, 0), 30)}
    p.curl = {"l": 30.0 + 45 * max(jaw, 0), "r": 30.0 + 45 * max(jaw, 0)}
    p.hand = {"l": turn(-6), "r": turn(-6)}
    p.foot = {"l": foot(0.07 + 0.17 * ease(0.15, 0.40, t) * (1 - ease(0.74, 1, t)), 0.05 * np.sin(np.pi * np.clip((t - 0.15) / 0.25, 0, 1)) + 0.04 * np.sin(np.pi * np.clip((t - 0.74) / 0.26, 0, 1)), yaw=16),
              "r": foot(-0.08, pitch=22 * max(jaw, 0), yaw=-8)}
    return p


def step_to(t, a, b, z0, z1, high=0.06, yaw=10.0, pitch=0.0):
    """A foot that goes from z0 to z1 between the times a and b."""
    u = np.clip((t - a) / (b - a), 0, 1)
    return foot(z0 + (z1 - z0) * ease(0, 1, u), high * np.sin(np.pi * u), pitch, yaw=yaw)


def stagger(t):
    """Pushed in the chest: the arms fly up and it catches itself with a step back. The game moves it."""
    p = dead_idle(0)
    k = keys(t, (0, 0), (0.16, 1), (0.42, 0.75), (1, 0))
    sway = keys(t, (0, 0), (0.3, 1), (0.6, -0.5), (1, 0))
    add(p, {"pelvis": turn(-16 * k, 6 * sway, 4 * sway), "spine_01": turn(-14 * k, 5 * k), "spine_03": turn(-10 * k, 8 * k, 6 * sway), "neck_01": turn(16 * k), "head": turn(14 * k, 0, -10 * k)})
    p.hips = p.hips + np.array([0.03 * sway, -0.07 * k, -0.12 * k])
    p.arm = {"l": arm(8 + 34 * k, 13 + 62 * k, 24 + 26 * k, 20), "r": arm(12 + 42 * k, 20 + 40 * k, 38 + 20 * k, 34)}
    p.curl = {"l": 20.0, "r": 24.0}
    p.foot = {"l": step_to(t, 0.34, 0.60, 0.18, 0.07, yaw=16) if t > 0.3 else foot(0.07 + 0.11 * ease(0, 0.3, t), pitch=-10 * k, yaw=16),
              "r": step_to(t, 0.05, 0.28, -0.08, -0.36, yaw=-8) if t < 0.6 else step_to(t, 0.66, 0.92, -0.36, -0.08, yaw=-8)}
    return p


def stumble(t):
    """The same from behind."""
    p = dead_idle(0)
    k = keys(t, (0, 0), (0.20, 1), (0.46, 0.8), (1, 0))
    add(p, {"pelvis": turn(16 * k), "spine_01": turn(14 * k, -5 * k), "spine_03": turn(10 * k), "neck_01": turn(-14 * k), "head": turn(-16 * k)})
    p.hips = p.hips + np.array([0, -0.08 * k, 0.16 * k])
    p.arm = {"l": arm(8 + 30 * k, 13 + 26 * k, 24 + 20 * k, 20), "r": arm(12 + 36 * k, 20 - 34 * k, 38 - 8 * k, 34)}
    p.foot = {"l": step_to(t, 0.05, 0.28, 0.07, 0.42, yaw=16) if t < 0.6 else step_to(t, 0.66, 0.92, 0.42, 0.07, yaw=16), "r": foot(-0.08, pitch=34 * k, yaw=-8)}
    return p


def upright(p):
    """The zombie's stance with the legs told by their joints, for mixing with poses on the ground."""
    p.foot = {"l": foot(pitch=-2, hang=(14, 9)), "r": foot(pitch=-2, hang=(6, 11))}
    return p


def supine(chest=0.0, head=0.0, sway=0.0):
    """On the back, with the chest and the head lifted by so many degrees."""
    p = Pose()
    p.turn = {"pelvis": turn(-90), "spine_01": turn(0.35 * chest, 0, sway), "spine_02": turn(0.35 * chest, 0, sway), "spine_03": turn(0.30 * chest, 0, -sway),
              "neck_01": turn(0.5 * head, 0, -sway), "head": turn(0.5 * head)}
    p.hips = np.array([0, -0.86, -0.72])
    p.arm = {"l": arm(46, 8, 26, 10), "r": arm(34, 6, 40, 20)}
    p.curl = {"l": 30.0, "r": 36.0}
    p.foot = {"l": foot(pitch=30, hang=(16, 22)), "r": foot(pitch=34, hang=(6, 8))}
    return p


def path(t, *stops):
    """Through (time, pose) stops; all of them with hanging legs."""
    for (t0, a), (t1, b) in zip(stops, stops[1:]):
        if t <= t1:
            return mix(a, b, ease(t0, t1, t))
    return stops[-1][1]


def knock_back(t):
    """Off its feet and onto its back. It meets the ground at 0.62."""
    a = upright(dead_idle(0))
    b = upright(dead_idle(0))            # over the edge: nothing to stand on any more
    add(b, {"pelvis": turn(-46), "spine_01": turn(8), "spine_03": turn(16), "neck_01": turn(14), "head": turn(16)})
    b.hips = np.array([0, -0.30, -0.36])
    b.arm = {"l": arm(40, 74, 30, 10), "r": arm(48, 58, 34, 10)}
    b.curl = {"l": 14.0, "r": 18.0}
    b.foot = {"l": foot(pitch=10, hang=(48, 40)), "r": foot(pitch=14, hang=(34, 52))}
    c = supine(16, 40)
    c.arm = {"l": arm(62, 34, 20), "r": arm(58, 28, 24)}
    c.foot = {"l": foot(pitch=16, hang=(52, 44)), "r": foot(pitch=20, hang=(34, 30))}
    p = path(t, (0, a), (0.30, b), (0.62, c), (0.74, supine(2, -8)), (1, supine(4, 6)))
    # Straight down once it has let go.
    p.hips[2] = keys(t, (0, 0), (0.30, -0.30), (0.62, -0.72), (1, -0.72))
    return p


def lie_back(t):
    """On its back like a beetle: it claws at the air and works its head around."""
    s, c = np.sin(TAU * t), np.cos(TAU * t)
    p = supine(10 + 7 * s, 26 + 12 * c, 5 * c)
    p.turn["head"] = p.turn["head"] @ turn(0, 20 * s, 8 * c)
    p.arm = {"l": arm(26 - 10 * s, 58 + 26 * s, 34 - 16 * s, 14), "r": arm(24 + 10 * c, 50 - 28 * c, 44 + 16 * c, 18)}
    p.curl = {"l": 34.0 + 16 * c, "r": 34.0 - 16 * s}
    p.foot = {"l": foot(pitch=24, hang=(24 + 12 * s, 34 + 18 * s)), "r": foot(pitch=26, hang=(14 - 8 * s, 18 - 12 * c))}
    return p


def crouched(spread=0.0):
    p = Pose()
    p.turn = {"pelvis": turn(44), "spine_01": turn(16), "spine_02": turn(12), "spine_03": turn(12), "neck_01": turn(-12), "head": turn(-18, 0, 10)}
    p.arm = {"l": arm(14, 46, 14, 16), "r": arm(18, 30, 26, 24)}
    p.curl = {"l": 26.0, "r": 26.0}
    p.foot = {"l": foot(pitch=0, hang=(122 - spread, 118 - spread)), "r": foot(pitch=26 + 0.3 * spread, hang=(98 - spread, 126 - 0.6 * spread))}
    p.hips = np.array([0, -0.5, -0.1])
    return p


def half_up():
    p = Pose()
    p.turn = {"pelvis": turn(34), "spine_01": turn(14), "spine_02": turn(10), "spine_03": turn(12), "neck_01": turn(-10), "head": turn(-10, 0, 14)}
    p.arm = {"l": arm(12, 34, 16, 18), "r": arm(16, 26, 30, 28)}
    p.curl = {"l": 30.0, "r": 34.0}
    p.foot = {"l": foot(pitch=0, hang=(76, 60)), "r": foot(pitch=8, hang=(58, 66))}
    p.hips = np.array([0, -0.2, 0])
    return p


def get_up_back(t):
    """Sits up, gets its feet under it and rises, all of it badly."""
    sit = Pose()
    sit.turn = {"pelvis": turn(-34), "spine_01": turn(20), "spine_02": turn(16), "spine_03": turn(14), "neck_01": turn(-4), "head": turn(-4, 0, 12)}
    sit.arm = {"l": arm(30, -30, 52), "r": arm(26, -22, 60)}   # (straight ones would hold it off the ground)
    sit.curl = {"l": 12.0, "r": 12.0}
    sit.foot = {"l": foot(pitch=0, hang=(96, 104)), "r": foot(pitch=14, hang=(66, 28))}
    gather = Pose()  # both knees up to the chest, the weight coming over the feet
    gather.turn = {"pelvis": turn(8), "spine_01": turn(24), "spine_02": turn(18), "spine_03": turn(14), "neck_01": turn(-8), "head": turn(-8, 0, 12)}
    gather.arm = {"l": arm(24, 52, 30), "r": arm(20, 40, 44)}
    gather.curl = {"l": 16.0, "r": 16.0}
    gather.foot = {"l": foot(pitch=0, hang=(112, 128)), "r": foot(pitch=10, hang=(98, 122))}
    p = path(t, (0, supine(4, 6)), (0.08, supine(14, 30)), (0.32, sit), (0.48, gather), (0.62, crouched()), (0.80, half_up()), (1, upright(dead_idle(0))))
    p.hips[2] = keys(t, (0, -0.72), (0.36, -0.66), (0.60, -0.26), (0.80, -0.10), (1, 0.0))
    p.turn["pelvis"] = p.turn["pelvis"] @ turn(0, 0, 8 * np.sin(np.pi * np.clip((t - 0.4) / 0.5, 0, 1)))
    return p


def get_up_front(t):
    """Onto its hands and knees, a foot forward, and up."""
    low = prone(12, 24)
    low.reach = {"l": (0.27, 0, 0.02, 1.0), "r": (-0.27, 0, 0.02, 1.0)}
    four = Pose()
    four.turn = {"pelvis": turn(66), "spine_01": turn(-2), "spine_02": turn(4), "spine_03": turn(6), "neck_01": turn(-20), "head": turn(-18, 0, 12)}
    four.arm = {"l": arm(14, 74, 12), "r": arm(14, 74, 12)}
    four.reach = {"l": (0.22, 0, 0.06, 1.0), "r": (-0.22, 0, 0.12, 1.0)}
    four.curl = {"l": 12.0, "r": 12.0}
    four.foot = {"l": foot(pitch=52, hang=(70, 94)), "r": foot(pitch=52, hang=(62, 90))}
    p = path(t, (0, low), (0.32, four), (0.58, crouched(12)), (0.80, half_up()), (1, upright(dead_idle(0))))
    p.hips[2] = keys(t, (0, 0.55), (0.32, 0.26), (0.58, 0.02), (1, 0.0))
    p.turn["pelvis"] = p.turn["pelvis"] @ turn(0, 0, -7 * np.sin(np.pi * np.clip((t - 0.35) / 0.5, 0, 1)))
    return p


def jolt(t, back):
    """Something heavy comes down on it while it lies there."""
    k = keys(t, (0, 0), (0.14, 1), (0.40, 0.4), (1, 0))
    if back:
        p = supine(4 + 22 * k, 6 + 30 * k)
        p.arm = {"l": arm(46 - 10 * k, 8 + 52 * k, 26 + 20 * k, 10), "r": arm(34, 6 + 44 * k, 40 + 20 * k, 20)}
        p.foot = {"l": foot(pitch=30, hang=(16 + 34 * k, 22 + 26 * k)), "r": foot(pitch=34, hang=(6 + 26 * k, 8 + 20 * k))}
    else:
        p = prone(12 + 14 * k, 24 + 20 * k)
        p.reach = {"l": (0.27, 0.05 * k, 0.02, 1.0), "r": (-0.27, 0.07 * k, 0.02, 1.0)}
        p.foot = {"l": foot(pitch=62, hang=(13, 6 + 46 * k)), "r": foot(pitch=62, hang=(10, 3 + 34 * k))}
    return p


def die_back(t):
    flat = supine(0, -8)
    flat.turn["neck_01"], flat.turn["head"] = turn(-4, 12), turn(-6, 40)
    flat.arm = {"l": arm(58, 2, 22, 10), "r": arm(24, 2, 30, 20)}
    return mix(supine(18, 34), flat, ease(0, 0.65, t) ** 1.3)


def tumble(t):
    """Over a window sill or a low fence, belly first, and down on its face behind it. The game lifts it that high."""
    lean = Pose()
    lean.turn = {"pelvis": turn(58), "spine_01": turn(12), "spine_02": turn(8), "spine_03": turn(6), "neck_01": turn(-22), "head": turn(-20)}
    lean.arm = {"l": arm(12, 104, 24), "r": arm(14, 92, 34)}
    lean.hips = np.array([0, -0.10, 0.10])
    lean.foot = {"l": foot(pitch=30, hang=(56, 14)), "r": foot(pitch=34, hang=(34, 26))}
    over = prone(26, 20)
    over.hips = np.array([0, -0.82, 0.30])
    over.arm = {"l": arm(16, 138, 22), "r": arm(20, 122, 30)}
    over.foot = {"l": foot(pitch=50, hang=(30, 52)), "r": foot(pitch=50, hang=(8, 24))}
    down = prone(-8, 10)
    down.turn["pelvis"] = turn(112)
    down.arm = {"l": arm(26, 150, 30), "r": arm(30, 140, 36)}
    down.foot = {"l": foot(pitch=50, hang=(-4, 30)), "r": foot(pitch=50, hang=(0, 46))}
    p = path(t, (0, upright(hunt(0))), (0.28, lean), (0.52, over), (0.76, down), (1, prone(12, 24)))
    p.reach = {k: (x, 0, 0.02, ease(0.8, 1, t)) for k, x in (("l", 0.27), ("r", -0.27))}
    return p


# ---------------------------------------------------------------- the player with bare hands and feet

def shove(t):
    """Both palms into somebody's chest. They land at 0.34."""
    p = standing(0)
    back = keys(t, (0, 0), (0.16, 1), (0.34, 0), (1, 0))
    out = keys(t, (0, 0), (0.16, 0), (0.34, 1), (0.50, 0.94), (1, 0))
    up = max(back, out)
    p.hips = np.array([0, -0.05 - 0.02 * out, -0.03 * back + 0.10 * out])
    p.turn = {"pelvis": turn(4 - 4 * back + 7 * out), "spine_01": turn(3 - 4 * back + 7 * out), "spine_02": turn(2 * out), "spine_03": turn(3 - 4 * back + 7 * out),
              "neck_01": turn(2 - 4 * out), "head": turn(-5 - 14 * out)}
    p.shrug = {"l": -8 + 12 * out, "r": -8 + 12 * out}
    p.arm = {k: arm(8 + 14 * back - 21 * out, 4 + 40 * back + 98 * out, 18 + 100 * back - 4 * out, 12 + 22 * up) for k in "lr"}
    p.curl = {"l": 22.0 - 12 * up, "r": 22.0 - 12 * up}
    p.hand = {"l": turn(-62 * up), "r": turn(-62 * up)}
    p.foot = {"l": foot(0.13 + 0.12 * out, 0.0, yaw=8), "r": foot(-0.13, pitch=24 * out, yaw=22)}
    return p


def pistol_shove(t):
    """With the left hand; the right one keeps the pistol back and out of reach."""
    back = keys(t, (0, 0), (0.16, 1), (0.34, 0), (1, 0))
    out = keys(t, (0, 0), (0.16, 0), (0.34, 1), (0.50, 0.94), (1, 0))
    up = max(back, out)
    p = shove(t)
    p.turn = {"pelvis": turn(4 + 5 * out, 6 * back - 10 * out), "spine_01": turn(3 + 5 * out, 6 * back - 10 * out), "spine_03": turn(3 + 5 * out, 8 * back - 14 * out),
              "neck_01": turn(2, 8 * out), "head": turn(-5 - 10 * out, 22 * out - 12 * back)}
    p.shrug = {"l": 2.0, "r": 2.0}
    p.gun = Gun(np.array([0.0, -0.20, 0.42]) + np.array([-0.16, 0.02, -0.14]) * up, pitch=38 - 60 * up, yaw=0)
    p.gun.left = "free"
    p.arm["l"] = arm(6 + 14 * back, 40 + 6 * back + 46 * out, 70 + 40 * back - 58 * out, 20 + 14 * up)
    return p


ACROSS_CHEST = Axe((-0.24, -0.16, 0.30), (0.94, 0.30, 0.10), (0.0, -0.2, 1.0))


def axe_shove(t):
    """The handle in both hands, across, into their chest. It lands at 0.34."""
    out = keys(t, (0, 0), (0.16, -0.3), (0.34, 1), (0.50, 0.94), (1, 0))
    p = axe_stance(0, 0, 14 * max(out, 0) - 4)
    p.hips = p.hips + np.array([0, -0.02, 0.08]) * out
    ahead = Axe((-0.24, -0.12, 0.50), (0.95, 0.22, 0.04), (0.0, -0.2, 1.0), 0.06)
    p.gun = through(t, (0, CARRY), (0.17, ACROSS_CHEST), (0.34, ahead), (0.50, ahead), (1, CARRY))
    p.foot = {"l": foot(0.13 + 0.10 * max(out, 0), yaw=8, out=0.03), "r": foot(-0.13, pitch=22 * max(out, 0), yaw=22, out=0.03)}
    return p


def shovel_shove(t):
    """The same with the shovel."""
    p = axe_shove(t)
    near = Shovel((-0.22, -0.20, 0.24), (0.96, 0.16, 0.14), (0.1, 0.3, 1.0))
    ahead = Shovel((-0.22, -0.14, 0.42), (0.97, 0.14, 0.05), (0.05, 0.3, 1.0))
    p.gun = through(t, (0, HAUL), (0.17, near), (0.34, ahead), (0.50, ahead), (1, HAUL))
    return p


def stomp(t):
    """The knee comes up and the boot goes down, half a step ahead. It lands at 0.46."""
    p = standing(0)
    up = keys(t, (0, 0), (0.28, 1), (0.36, 0.9), (0.46, 0), (1, 0))
    out = keys(t, (0, 0), (0.28, 0.75), (0.46, 1), (0.62, 1), (1, 0))
    slam = keys(t, (0, 0), (0.36, 0), (0.46, 1), (0.62, 0.8), (1, 0))
    p.hips = np.array([0.045 * keys(t, (0, 0), (0.24, 1), (0.50, 0.4), (1, 0)), -0.035 + 0.02 * up - 0.10 * slam, 0.10 * slam - 0.03 * up])
    p.turn = {"pelvis": turn(4 - 10 * up + 10 * slam, 8 * out, 4 * up), "spine_01": turn(3 + 4 * up + 12 * slam, -4 * out), "spine_03": turn(3 + 6 * up + 12 * slam, -6 * out),
              "neck_01": turn(8 * out), "head": turn(-5 + 16 * out)}
    p.arm = {"l": arm(12 + 34 * up + 12 * slam, 4 + 24 * up - 10 * slam, 30 + 26 * up), "r": arm(12 + 38 * up + 14 * slam, -6 - 14 * up + 22 * slam, 30 + 22 * up)}
    p.curl = {"l": 46.0, "r": 46.0}
    p.foot = {"l": foot(-0.02, yaw=14), "r": foot(-0.12 * (1 - out) + 0.40 * out, 0.46 * up, 12 * (1 - out) - 14 * up, yaw=12, out=-0.02 * out)}
    return p


def winded(t):
    """Out of breath: bent over with the hands on the knees."""
    p = Pose()
    b = np.sin(2 * TAU * t)
    p.hips = np.array([0, -0.150 + 0.006 * b, -0.10])
    p.turn = {"pelvis": turn(40 - 1.5 * b), "spine_01": turn(14 - 2 * b), "spine_02": turn(8), "spine_03": turn(8 - 4 * b), "neck_01": turn(-14), "head": turn(-14 + 5 * b, 4 * np.sin(TAU * t))}
    p.shrug = {"l": 2 + 4 * b, "r": 2 + 4 * b}
    p.arm = {k: arm(12, 50 + 3 * b, 22 - 3 * b, 20) for k in "lr"}
    p.curl = {"l": 34.0, "r": 34.0}
    p.hand = {"l": turn(-34), "r": turn(-34)}
    p.foot = {"l": foot(0.06, yaw=14, out=0.06), "r": foot(-0.04, yaw=16, out=0.06)}
    return p


def low(p):
    """Bent down behind something: knees and hips folded, the head up."""
    p.hips = p.hips + np.array([0, -0.33, -0.08])
    p.turn = {"pelvis": turn(34), "spine_01": turn(12), "spine_02": turn(6), "spine_03": turn(6), "neck_01": turn(-18), "head": turn(-26)}
    p.arm = {"l": arm(16, 26, 74, 24), "r": arm(16, 20, 80, 24)}
    p.curl = {"l": 34.0, "r": 34.0}
    return p


def sneak(t):
    """Crouched, looking about."""
    p = low(standing(t))
    s = np.sin(TAU * t)
    p.hips = p.hips + np.array([0, 0.005 * s, 0])
    p.turn["head"] = turn(-26, 14 * s)
    p.foot = {"l": foot(0.20, yaw=8, out=0.04), "r": foot(-0.22, pitch=34, yaw=18, out=0.04)}
    return p


def creep(t):
    """The same on the way: long, low and careful."""
    c, s = np.cos(TAU * t), np.sin(TAU * t)
    p = low(walk(t))
    p.turn["pelvis"] = turn(34, -8 * c, 3 * s)
    p.turn["spine_03"] = turn(6, 9 * c)
    p.arm = {"l": arm(16, 24 - 12 * c, 74, 24), "r": arm(16, 24 + 12 * c, 78, 24)}
    p.foot = {"l": stride(t, 0.85, 0.62, 0.11, 8, 34, out=0.03), "r": stride(t + 0.5, 0.85, 0.62, 0.11, 8, 34, out=0.03)}
    return p


def hobble(t, side):
    """Walking with one leg that hurts: short on that one, and off it again."""
    p = walk(t)
    bad = (t if side == "l" else t + 0.5) % 1.0
    on = np.sin(np.pi * np.clip(bad / 0.46, 0, 1))
    sign = 1 if side == "l" else -1
    p.hips = p.hips + np.array([-0.045 * sign * on, -0.035 * on, 0])
    add(p, {"pelvis": turn(4, 0, -5 * sign * on), "spine_01": turn(5 + 5 * on, 0, 9 * sign * on), "head": turn(-4, 0, -4 * sign * on)})
    good = "r" if side == "l" else "l"
    p.foot[side] = stride(bad, 0.62, 0.48, 0.05, 6, 22, yaw=14)
    p.foot[good] = stride(bad + 0.46, 0.66, 0.70, 0.07, 14, 30)
    p.arm[side] = arm(8, 10, 34, 20)
    return p


def struck(t):
    """Grabbed or hit: the arms come up and the head goes away from it."""
    p = standing(0)
    k = keys(t, (0, 0), (0.18, 1), (0.45, 0.7), (1, 0))
    p.hips = np.array([0, -0.035 - 0.04 * k, -0.06 * k])
    p.turn = {"pelvis": turn(4 - 6 * k, 8 * k), "spine_01": turn(3 - 4 * k, 6 * k), "spine_03": turn(3 + 4 * k, 12 * k), "neck_01": turn(2 + 8 * k), "head": turn(-5 + 8 * k, 18 * k, -10 * k)}
    p.arm = {"l": arm(10 + 16 * k, 4 + 70 * k, 20 + 84 * k, 20 + 20 * k), "r": arm(10 + 10 * k, 4 + 48 * k, 20 + 92 * k, 20 + 20 * k)}
    p.curl = {"l": 24.0, "r": 40.0}
    p.hand = {"l": turn(-30 * k), "r": turn(-10 * k)}
    return p


def vault(t):
    """Over a sill or a fence: a hand on it, one leg over, then the other. The game carries the body."""
    p = Pose()
    lead = keys(t, (0, 0), (0.28, 1), (0.60, 1), (0.88, 0), (1, 0))
    trail = keys(t, (0, 0), (0.42, 0.2), (0.66, 1), (0.80, 0.8), (1, 0))
    bow = keys(t, (0, 0.2), (0.30, 1), (0.66, 0.9), (1, 0.1))
    p.turn = {"pelvis": turn(6 + 20 * bow, 0, -8 * lead), "spine_01": turn(4 + 14 * bow), "spine_03": turn(3 + 10 * bow, 0, 6 * lead), "neck_01": turn(-10 * bow), "head": turn(-4 - 12 * bow)}
    p.hips = np.array([0, -0.06 * bow, 0])
    p.arm = {"l": arm(14 + 8 * bow, 18 + 56 * bow, 26 + 10 * bow, 16), "r": arm(16 + 14 * bow, 10 + 62 * bow, 30 + 18 * bow, 16)}
    p.hand = {"l": turn(-46 * bow), "r": turn(-46 * bow)}
    p.curl = {"l": 20.0, "r": 20.0}
    p.foot = {"l": foot(pitch=8, hang=(10 + 92 * lead, 12 + 84 * lead)), "r": foot(pitch=24, hang=(6 + 78 * trail - 14 * lead * (1 - trail), 12 + 92 * trail))}
    return p


def swim(t):
    """On the chest, arms around and the legs like a frog's."""
    pull = keys(t, (0, 0), (0.42, 1), (0.62, 0.55), (0.9, 0), (1, 0))
    kick = keys(t, (0, 0), (0.35, 0.15), (0.60, 1), (0.80, 0), (1, 0))
    p = Pose()
    p.turn = {"pelvis": turn(72), "spine_01": turn(-6 - 6 * pull), "spine_02": turn(-6), "spine_03": turn(-6 - 6 * pull), "neck_01": turn(-18 - 8 * pull), "head": turn(-22 - 6 * pull)}
    p.hips = np.array([0, 0.18 + 0.03 * pull, -0.20])
    p.shrug = {"l": 6.0, "r": 6.0}
    p.arm = {k: arm(6 + 62 * pull, 158 - 92 * pull, 8 + 66 * pull, 20) for k in "lr"}
    p.curl = {"l": 12.0, "r": 12.0}
    p.foot = {k: foot(pitch=54 - 30 * kick, hang=(2 + 52 * kick, 8 + 88 * kick)) for k in "lr"}
    return p


def tread(t):
    """Staying afloat: the hands scull and the legs pedal."""
    s, c = np.sin(TAU * t), np.cos(TAU * t)
    p = Pose()
    p.turn = {"pelvis": turn(10), "spine_01": turn(4), "spine_03": turn(4), "neck_01": turn(-6), "head": turn(-10)}
    p.hips = np.array([0, 0.015 * np.sin(2 * TAU * t), 0])
    p.arm = {k: arm(46 + 18 * s, 34 + 8 * c, 54 - 16 * s, 10) for k in "lr"}
    p.curl = {"l": 12.0, "r": 12.0}
    p.foot = {"l": foot(pitch=34, hang=(34 + 22 * s, 58 + 24 * c)), "r": foot(pitch=34, hang=(34 - 22 * s, 58 - 24 * c))}
    return p


def collapse(t):
    """The end of the player, seen from behind: as die(), but a living body folds up faster and lies looser."""
    return die(0.04 + 0.96 * t)


# name: (function, seconds, loops)
MOVES = {
    "person": {"idle": (idle, 4.0, True), "walk": (walk, 1.0, True), "run": (run, 0.68, True),
               "fall": (fall, 1.2, True), "punch": (punch, 0.75, False),
               "pistol_ready": (pistol_ready, 3.0, True), "pistol_aim": (pistol_aim, 3.0, True), "pistol_reload": (pistol_reload, 2.2, False),
               "axe_ready": (axe_ready, 3.0, True), "axe_swing": (axe_swing, 0.9, False), "axe_back": (axe_back, 0.85, False), "axe_chop": (axe_chop, 1.2, False),
               "shovel_ready": (shovel_ready, 3.0, True), "shovel_dig": (shovel_dig, 1.15, False), "shovel_fill": (shovel_fill, 1.05, False), "shovel_hit": (shovel_hit, 0.95, False),
               "shove": (shove, 0.62, False), "pistol_shove": (pistol_shove, 0.62, False), "axe_shove": (axe_shove, 0.66, False), "shovel_shove": (shovel_shove, 0.66, False),
               "stomp": (stomp, 0.85, False), "struck": (struck, 0.5, False), "winded": (winded, 3.0, True),
               "limp_l": (lambda t: hobble(t, "l"), 1.05, True), "limp_r": (lambda t: hobble(t, "r"), 1.05, True),
               "vault": (vault, 1.3, False), "swim": (swim, 1.6, True), "tread": (tread, 1.7, True), "die": (collapse, 1.6, False),
               "sneak": (sneak, 4.0, True), "creep": (creep, 0.85, True)},
    "zombie": {"idle": (dead_idle, 4.4, True), "walk": (shamble, 1.7, True), "run": (chase, 0.72, True),
               "attack": (claw, 1.25, False), "hit": (flinch, 0.5, False), "die": (die, 1.9, False),
               "limp_l": (lambda t: limp(t, "l"), 1.9, True), "limp_r": (lambda t: limp(t, "r"), 1.9, True),
               "fall_down": (fall_down, 1.5, False), "crawl": (crawl, 1.8, True), "lie": (lie, 3.2, True), "die_down": (die_down, 1.0, False),
               "crawl_attack_l": (lambda t: crawl_attack(t, "l"), 1.3, False), "crawl_attack_r": (lambda t: crawl_attack(t, "r"), 1.3, False),
               "stare": (stare, 5.2, True), "plod": (plod, 1.9, True), "hunt": (hunt, 0.90, True), "lurch": (lurch, 1.0, True),
               "thump": (thump, 1.1, True), "bite": (bite, 1.26, False), "stagger": (stagger, 0.8, False), "stumble": (stumble, 0.85, False),
               "knock_back": (knock_back, 1.0, False), "lie_back": (lie_back, 2.8, True), "get_up_back": (get_up_back, 2.1, False), "get_up_front": (get_up_front, 1.9, False),
               "jolt_back": (lambda t: jolt(t, True), 0.45, False), "jolt_front": (lambda t: jolt(t, False), 0.45, False), "die_back": (die_back, 0.9, False), "tumble": (tumble, 1.3, False)},
}


# In these the body rests on whatever part of it is lowest.
DOWN = ("die", "fall_down", "crawl", "lie", "die_down", "crawl_attack_l", "crawl_attack_r",
        "knock_back", "lie_back", "get_up_back", "get_up_front", "jolt_back", "jolt_front", "die_back", "tumble")


# ---------------------------------------------------------------- from a pose to bone rotations

def frame(d, hinge):
    d = d / np.linalg.norm(d)
    h = hinge - d * (hinge @ d)
    h /= np.linalg.norm(h)
    return np.stack([d, h, np.cross(d, h)], 1)


def shortest(a, b):
    """The smallest rotation that brings direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    axis = np.cross(a, b)
    if np.linalg.norm(axis) < 1e-6:
        return np.eye(3)
    return rot(axis, np.degrees(np.arctan2(np.linalg.norm(axis), a @ b)))


def between(A, B, t):
    """Part of the way from one rotation to another."""
    R = B @ A.T
    angle = np.degrees(np.arccos(np.clip((np.trace(R) - 1) / 2, -1, 1)))
    if angle < 1e-3 or t == 0:
        return A
    axis = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]])
    return rot(axis, angle * t) @ A


HANGS = 8.0          # the arms of the body at rest already hang: there a shrug of -8 is no turn at all


class Body:
    """The skeleton at rest: heads and tails of every bone, Y up, facing +Z."""

    def __init__(self, bones, arms_out=0.0):
        self.arms_out = arms_out         # degrees more, for someone wide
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
        self.shrug = pose.shrug["l"]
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
                local = rot(FWD, (pose.shrug[s] + HANGS) * sign)
            elif b in pose.turn:
                local = pose.turn[b]
            elif kind == "upperarm":
                if pose.gun and not (s == "l" and getattr(pose.gun, "left", "") == "free"):
                    self._hold(pose.gun, s, D, pos)
                    continue
                D[b], D[f"lowerarm_{s}"] = self._arm(pose.arm[s], b, s, sign, D["spine_03"])
                if s in pose.reach:
                    self._crawl_hand(pose.reach[s], s, sign, D, pos)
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

    def grip_frame(self, grip, s, at, G):
        """Rotation of the hand and place of the wrist for a grip on a gun at `at`, turned by G."""
        k = self.head[f"middle_01_{s}"] - self.head[f"hand_{s}"]
        palm = np.cross(self.curls[f"middle_01_{s}"], k)
        D = G @ frame(grip["point"], grip["palm"]) @ frame(k, palm).T
        return D, at + G @ grip["knuckle"] - D @ k

    def fingers(self, grip, s, D_hand, G):
        out = {}
        for f in ("thumb", "index", "middle", "ring", "pinky"):
            up = D_hand
            for n in (1, 2, 3):
                b = f"{f}_0{n}_{s}"
                now = up @ (self.tail[b] - self.head[b])
                want = G @ grip[f][n - 1]
                up = out[b] = shortest(now, want) @ up
        return out

    def gun_place(self, gun, pos):
        return (pos["upperarm_l"] + pos["upperarm_r"]) / 2 + gun.at * self.leg

    def _hold(self, gun, s, D, pos):
        # Both shoulders are needed to know where the gun is.
        for k in "lr":
            c = f"clavicle_{k}"
            if f"upperarm_{k}" not in pos:
                up = self.parent[c]
                root = pos[up] + D[up] @ (self.head[c] - self.head[up])
                sign = 1 if self.head[c][0] > 0 else -1
                pos[f"upperarm_{k}"] = root + D[up] @ rot(FWD, (self.shrug + HANGS) * sign) @ (self.head[f"upperarm_{k}"] - self.head[c])
        if isinstance(gun, Axe):
            self._hold_axe(gun, s, D, pos)
            return
        at, G = self.gun_place(gun, pos), gun.turn
        self.gun_at = at
        if s == "r":
            H, wrist = self.grip_frame(RIGHT, s, at, G)
            tips = self.fingers(RIGHT, s, H, G)
        else:
            a, b, t = (LEFT, LEFT, 0) if gun.left == "hold" else gun.left
            shoulders = (pos["upperarm_l"] + pos["upperarm_r"]) / 2
            ends = []
            for g in (a, b):
                if g == "pouch":         # fingers down, palm to the hip
                    base = turn(150, 0, 0)
                    H, _ = self.grip_frame(MAG, s, at, base)
                    ends.append((H, shoulders + POUCH * self.leg, self.fingers(MAG, s, H, base)))
                else:
                    H, w = self.grip_frame(g, s, at, G)
                    ends.append((H, w, self.fingers(g, s, H, G)))
            (H0, w0, f0), (H1, w1, f1) = ends
            H, wrist = between(H0, H1, t), w0 * (1 - t) + w1 * t
            if t not in (0, 1):          # swing wide of the gun
                wrist = wrist + np.array([0.05, 0, 0]) * np.sin(np.pi * t)
            tips = {k: H @ between(H0.T @ f0[k], H1.T @ f1[k], t) for k in f0}
        if s == "l":
            self.left_wrist = wrist
        self._to_wrist(s, wrist, H, np.array([0.55 if s == "l" else -0.55, -1.0, -0.1]), D, pos)
        D.update(tips)

    def _hold_axe(self, axe, s, D, pos):
        sign = 1 if s == "l" else -1
        h, edge = axe.turn[:, 1], axe.turn[:, 2]
        hand = (pos["upperarm_l"] + pos["upperarm_r"]) / 2 + axe.hand * self.leg
        self.gun_at = hand + h * axe.slide
        at = hand if s == "r" else self.gun_at + h * axe.LEFT_AT
        far = at - pos["upperarm_l"]
        arm = np.linalg.norm(self.head["lowerarm_l"] - self.head["upperarm_l"]) + np.linalg.norm(self.head["hand_l"] - self.head["lowerarm_l"])
        if s == "l" and axe.SLIDES and np.linalg.norm(far) > arm:      # it slides along the handle to where the arm reaches
            near = far @ h
            at = at - h * np.clip(near - np.sign(near) * np.sqrt(max(near ** 2 - far @ far + arm ** 2, 0)), min(0, axe.LEFT_AT * 0.6), max(0, axe.LEFT_AT * 0.6))
        grip = FIST if s == "r" else {k: v * [-1, 1, 1] if k == "knuckle" else [d * [-1, 1, 1] for d in v] for k, v in FIST.items()}
        # Out to the sides when the hands are high, or else down.
        high = ease(-0.1, 0.35, (at - pos[f"upperarm_{s}"])[1])
        elbow = np.array([0.55 * sign, -1.0, -0.1]) * (1 - high) + np.array([1.0 * sign, -0.25, 0.35]) * high
        # The knuckles go around the handle to where the arm comes from, and the handle lies aslant in the palm.
        arm = unit(*(at - pos[f"upperarm_{s}"]))
        for _ in range(3):
            flat = arm - h * (arm @ h)
            point = unit(*(flat + 0.35 * (edge if edge @ flat > 0 else -edge * 0)))
            slant = np.clip(np.degrees(np.arctan2(arm @ h, max(np.linalg.norm(flat), 1e-3))) * 0.8, -42, 42)
            palm = np.cross(h, point) * -sign
            G = np.stack([palm * -sign, h, point], 1)
            G = rot(G[:, 0], -slant) @ G
            k = self.head[f"middle_01_{s}"] - self.head[f"hand_{s}"]
            across = np.cross(self.curls[f"middle_01_{s}"], k)
            H = np.stack([G[:, 2], G[:, 0] * -sign, np.cross(G[:, 2], G[:, 0] * -sign)], 1) @ frame(k, across).T
            wrist = at + G @ grip["knuckle"] - H @ k
            self._to_wrist(s, wrist, H, elbow, D, pos)
            bend = pos[f"upperarm_{s}"] + D[f"upperarm_{s}"] @ (self.head[f"lowerarm_{s}"] - self.head[f"upperarm_{s}"])
            arm = unit(*(wrist - bend))
        self.reached = max(getattr(self, "reached", 0), np.linalg.norm(wrist - bend - D[f"lowerarm_{s}"] @ (self.head[f"hand_{s}"] - self.head[f"lowerarm_{s}"])))
        self.wrist_bend = max(getattr(self, "wrist_bend", 0), np.degrees(np.arccos(np.clip(arm @ unit(*(H @ k)), -1, 1))))
        D.update(self.fingers(grip, s, H, G))
        if s == "r":
            axes, rest = self.weapon_rest()
            self.gun_turn = H @ axes
            self.weapon_at = wrist + H @ (rest - self.head["hand_r"])

    def _to_wrist(self, s, wrist, H, elbow, D, pos):
        """Bends one arm so the hand is at `wrist`, turned as H says, with the elbow on the side `elbow` points to."""
        ua, la, ha = (f"{k}_{s}" for k in ("upperarm", "lowerarm", "hand"))
        u0, f0 = self.head[la] - self.head[ua], self.head[ha] - self.head[la]
        d = wrist - pos[ua]
        dist, l1, l2 = np.linalg.norm(d), np.linalg.norm(u0), np.linalg.norm(f0)
        self.short = max(getattr(self, "short", 0), dist - (l1 + l2) * 0.995)
        dist = min(dist, (l1 + l2) * 0.995)
        d = d / np.linalg.norm(d)
        h = np.cross(elbow, d)           # turning about this lifts from the elbow's side to the target
        h /= np.linalg.norm(h)
        a = np.degrees(np.arccos(np.clip((l1 ** 2 + dist ** 2 - l2 ** 2) / (2 * l1 * dist), -1, 1)))
        u = rot(h, -a) @ d * l1
        f = d * dist - u
        h0 = np.cross(u0, f0 + FWD * 0.4 * l2)
        D[ua] = frame(u, h) @ frame(u0, h0).T
        L = frame(f, h) @ frame(f0, h0).T
        # The forearm turns with the hand, most of the way.
        R = H @ L.T
        axis = f / np.linalg.norm(f)
        w = np.sqrt(max(0, 1 + np.trace(R))) / 2
        v = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]) / max(4 * w, 1e-6)
        twist = np.degrees(2 * np.arctan2(v @ axis, w))
        twist = (twist + 180) % 360 - 180
        D[la] = rot(axis, twist * 0.65) @ L
        D[ha] = H

    def _crawl_hand(self, target, s, sign, D, pos):
        """Moves an arm that _arm has posed onto the ground, palm down."""
        x, up, z, much = target
        ua, la, ha = (f"{k}_{s}" for k in ("upperarm", "lowerarm", "hand"))
        now = pos[ua] + D[ua] @ (self.head[la] - self.head[ua]) + D[la] @ (self.head[ha] - self.head[la])
        want = np.array([x * self.leg / 0.8, 0.045 + up * self.leg, pos[ua][2] + z * self.leg])
        k = self.head[f"middle_01_{s}"] - self.head[ha]
        palm = np.cross(self.curls[f"middle_01_{s}"], k)
        H = frame(unit(-0.15 * sign, -0.12 + 1.2 * up, 1.0), unit(0, -1, 0)) @ frame(k, palm).T
        at = now * (1 - much) + want * much
        at[1] = max(at[1], 0.045)
        self._to_wrist(s, at, between(D[la], H, much), np.array([1.0 * sign, 0.35 if z > 0 else 0.0, -0.5]), D, pos)

    def _arm(self, a, b, s, sign, chest):
        out, swing, bend, twist = a
        out += self.arms_out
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
            if h @ np.cross(base @ -UP, base @ FWD) < 0:
                h = -h  # a thigh lifted over the horizontal: the knee still bends the same way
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

    def weapon_rest(self):
        """Where the gun sits in the right hand at rest: its axes (left, up, forward) and its origin."""
        H, wrist = self.grip_frame(RIGHT, "r", np.zeros(3), np.eye(3))
        return H.T, self.head["hand_r"] + H.T @ -wrist

    def magazine(self, gun):
        """How far the magazine is from its place in the gun, in the gun's axes, and how it is turned. The axe takes the
        magazine's place in the skeleton: that way it can slide and turn in the right hand."""
        if isinstance(gun, Axe):
            return self.gun_turn.T @ (self.gun_at - self.weapon_at), self.gun_turn.T @ gun.turn
        if gun.mag is not None:
            return gun.mag, np.eye(3)
        _, wrist = self.grip_frame(MAG, "l", np.zeros(3), np.eye(3))
        # The hand as it is now, against the hand holding a magazine that is all the way in.
        return gun.turn.T @ (self.left_wrist - self.gun_at) - wrist, np.eye(3)
