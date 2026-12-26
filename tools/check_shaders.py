"""Counts the varyings of every shader of the game: python3 tools/check_shaders.py

Phones pass fewer numbers from the vertex to the fragment shader than desktop GPUs. If a shader needs more than the
GPU has, Godot drops the whole shader and draws everything white. Godot itself takes 15 places (Mobile renderer), and with
29 in all the buildings turned white on the AYN Thor (v0.1.33 to v0.1.35), while 28 worked. Varyings that are only set in
fragment() count too. Pack single floats and ints into a vec4 or ivec4: each varying takes a whole place.
"""
import pathlib
import re
import sys

LIMIT = 12
SHADERS = pathlib.Path(__file__).resolve().parent.parent / "game/shaders"
VARYING = re.compile(r"^\s*varying\s+(?:(?:flat|smooth|highp|mediump|lowp)\s+)*(\w+)\s*(?:\[(\d+)\])?\s*\w+\s*(?:\[(\d+)\])?\s*;", re.M)
INCLUDE = re.compile(r'^\s*#include\s+"res://shaders/([^"]+)"', re.M)


def source(name, seen):
    """The shader with everything it includes, each file once."""
    if name in seen:
        return ""
    seen.add(name)
    text = (SHADERS / name).read_text()
    return text + "".join(source(other, seen) for other in INCLUDE.findall(text))


def places(text):
    return sum({"mat2": 2, "mat3": 3, "mat4": 4}.get(kind, 1) * int(a or b or 1) for kind, a, b in VARYING.findall(text))


bad = 0
for path in sorted(SHADERS.glob("*.gdshader")):
    n = places(source(path.name, set()))
    if n > LIMIT:
        bad += 1
        print(f"{path.name}: {n} varyings, at most {LIMIT} work on phones")
if bad:
    sys.exit(1)
print(f"All shaders have {LIMIT} varyings or fewer.")
