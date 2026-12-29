"""Makes game/fonts/stars.ttf: a font of two signs, a full star and an empty one, for the rating of items (stars.gd).
Godot's own font has neither. pip install fonttools; python3 tools/star_font.py"""
import math
import os
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

EM, WIDE = 1000, 900
MID = (WIDE / 2, 345)


def star(pen, out, turn=1):
    pts = []
    for k in range(10):
        r = out if k % 2 == 0 else out * 0.46
        a = math.pi / 2 - turn * k * math.pi / 5
        pts.append((round(MID[0] + r * math.cos(a)), round(MID[1] + r * math.sin(a))))
    pen.moveTo(pts[0])
    for p in pts[1:]:
        pen.lineTo(p)
    pen.closePath()


glyphs = {}
for name, hollow in ((".notdef", None), ("star", False), ("hollow", True)):
    pen = TTGlyphPen(None)
    if hollow is not None:
        star(pen, 440)
    if hollow:
        star(pen, 300, -1)
    glyphs[name] = pen.glyph()
fb = FontBuilder(EM, isTTF=True)
fb.setupGlyphOrder(list(glyphs))
fb.setupCharacterMap({0x2605: "star", 0x2606: "hollow"})
fb.setupGlyf(glyphs)
fb.setupHorizontalMetrics({n: (WIDE, 0) for n in glyphs})
fb.setupHorizontalHeader(ascent=900, descent=-200)
fb.setupNameTable({"familyName": "Stars", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=900, sTypoDescender=-200, usWinAscent=900, usWinDescent=200)
fb.setupPost()
fb.save(os.path.join(os.path.dirname(__file__), "..", "game", "fonts", "stars.ttf"))
