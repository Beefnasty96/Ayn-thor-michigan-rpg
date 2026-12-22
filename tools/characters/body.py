"""The human body the characters are shaped from.

Reads MakeHuman's base mesh, shape targets and game skeleton, all released as CC0 (public domain).
They are taken from the `anny` package on PyPI, which carries them unchanged:

    pip download anny==0.6.2 --no-deps -d anny && unzip anny/*.whl -d anny

Everything here is in meters, Y up, facing +Z.
"""
import gzip
import json
from pathlib import Path

import numpy as np


class Source:
    def __init__(self, root):
        root = Path(root)
        hits = [root] if (root / "3dobjs").is_dir() else [p.parent for p in root.rglob("3dobjs")]
        if not hits:
            raise SystemExit(f"No MakeHuman data under {root}: see the top of tools/characters/body.py")
        self.root = hits[0]
        self._load_obj()
        rigs = self.root / "rigs" / "standard"
        self.rig = json.loads((rigs / "rig.game_engine.json").read_text())
        self.rig = self.rig.get("bones", self.rig)
        self.weights = json.loads((rigs / "weights.game_engine.json").read_text())["weights"]

    def _load_obj(self):
        v, vt, self.groups = [], [], {}
        faces = None
        for line in (self.root / "3dobjs" / "base.obj").read_text().splitlines():
            p = line.split()
            if not p:
                continue
            if p[0] == "v":
                v.append([float(x) for x in p[1:4]])
            elif p[0] == "vt":
                vt.append([float(x) for x in p[1:3]])
            elif p[0] == "g":
                faces = self.groups.setdefault(p[1], [])
            elif p[0] == "f":
                faces.append([[int(i or 0) - 1 for i in c.split("/")[:2]] for c in p[1:]])
        self.v = np.array(v) * 0.1
        self.vt = np.array(vt)

    def target(self, name):
        """Vertex offsets of one shape target, e.g. 'chin/chin-width-incr'."""
        out = np.zeros_like(self.v)
        with gzip.open(self.root / "targets" / (name + ".target.gz"), "rt") as f:
            for line in f:
                p = line.split()
                if len(p) == 4 and not line.startswith("#"):
                    out[int(p[0])] = [float(x) * 0.1 for x in p[1:]]
        return out

    def shape(self, mix):
        """The base mesh with a {target: amount} mix applied. 'eyes/*-x' means both sides."""
        v = self.v.copy()
        for name, amount in mix.items():
            for n in ([name.replace("*", s) for s in "lr"] if "*" in name else [name]):
                v += self.target(n) * amount
        return v

    def joint(self, v, name):
        idx = sorted({c[0] for f in self.groups[name] for c in f})
        return v[idx].mean(axis=0)


def adult(sex, muscle=0.5, weight=0.5, ideal=0.6):
    """MakeHuman's 'macro' mix for a 25-year-old. 0.5 is average.
    ideal: how far toward MakeHuman's idealized proportions."""
    def parts(x, low, high):
        return {low: 1 - 2 * x, "average": 2 * x} if x < 0.5 else {"average": 2 - 2 * x, high: 2 * x - 1}
    mix = {f"macrodetails/caucasian-{sex}-young": 1.0}
    for m, a in parts(muscle, "min", "max").items():
        for w, b in parts(weight, "min", "max").items():
            if a * b > 0:
                mix[f"macrodetails/universal-{sex}-young-{m}muscle-{w}weight"] = a * b
                mix[f"macrodetails/proportions/{sex}-young-{m}muscle-{w}weight-idealproportions"] = a * b * ideal
    return mix
