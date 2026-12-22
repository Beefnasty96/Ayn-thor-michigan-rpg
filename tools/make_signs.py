#!/usr/bin/env python3
"""Draws the lettering of the road signs: game/textures/signs.png and its layout in
game/scripts/sign_art.gd.

White in the picture is the sign's white (letters, borders), black is its colour, which the game
paints (red, green ...). The top holds whole signs, below are the letters for street name plates:
each letter is a full-height slice of a plate with its white border lines, so a plate is a row of
slices. The typeface is Overpass Bold (SIL Open Font License), drawn after the U.S. highway signs.

  python3 tools/make_signs.py
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT = ROOT / "tools/fonts/Overpass-Bold.ttf"
W, H, UP = 1024, 512, 4            # drawn 4 times larger, then shrunk
FACE = 224                         # stop and yield signs
ROW, PLATE = 64, 56                # a row of letters; the plate's height in it
BORDER, INSET = 2.5, 3.0           # border line of a plate and its distance from the edge
CAPS = 31.0                        # height of capital letters


def cap_font(px):
    """The font at the size where capitals are `px` high."""
    probe = ImageFont.truetype(str(FONT), 1000)
    box = probe.getbbox("H", anchor="ls")
    return ImageFont.truetype(str(FONT), round(1000 * px / -box[1]))


def fitted(big, text, cx, cy, caps, wide):
    """Text with capitals `caps` high, squeezed to `wide` like the narrow letters on real signs."""
    f = cap_font(caps)
    x0, y0, x1, y1 = f.getbbox(text, anchor="ls")
    im = Image.new("L", (x1 - x0, round(caps) + 40), 0)
    ImageDraw.Draw(im).text((-x0, 20 + round(caps)), text, font=f, fill=255, anchor="ls")
    im = im.resize((round(min(wide, x1 - x0)), im.height), Image.LANCZOS)
    big.paste(255, (round(cx - im.width / 2), round(cy - im.height / 2)), im)


def polygon(n, cx, cy, r, turn=0.0):
    return [(cx + r * math.sin(2 * math.pi * (k + turn) / n), cy - r * math.cos(2 * math.pi * (k + turn) / n)) for k in range(n)]


def main():
    big = Image.new("L", (W * UP, H * UP), 0)
    d = ImageDraw.Draw(big)
    s = FACE * UP
    # Stop: a red octagon with a white rim. The picture's edge is the edge of the sign.
    c, r = s / 2, s / 2 / math.cos(math.pi / 8)
    d.polygon(polygon(8, c, c, r * 0.965, 0.5), fill=255)
    d.polygon(polygon(8, c, c, r * 0.915, 0.5), fill=0)
    fitted(big, "STOP", c, c, s * 0.335, s * 0.77)
    # Yield: a white triangle, point down, with a broad red rim.
    x = s + 8 * UP
    high = s * math.sqrt(3) / 2
    m = (x + s / 2, high / 3)
    tri = [(x, 0), (x + s, 0), (x + s / 2, high)]
    shrink = lambda k: [(m[0] + (px - m[0]) * k, m[1] + (py - m[1]) * k) for px, py in tri]
    d.polygon(shrink(0.95), fill=255)
    d.polygon(shrink(0.90), fill=0)
    d.polygon(shrink(0.58), fill=255)
    f = cap_font(s * 0.085)
    d.text((m[0], m[1] - s * 0.035), "YIELD", font=f, fill=0, anchor="ms")
    # All way: the plate under a stop sign.
    x = 2 * (s + 8 * UP)
    aw, ah = 288 * UP, 96 * UP
    d.rounded_rectangle([x + 5 * UP, 5 * UP, x + aw - 5 * UP, ah - 5 * UP], 8 * UP, outline=255, width=5 * UP)
    fitted(big, "ALL WAY", x + aw / 2, ah / 2, 44 * UP, aw - 30 * UP)

    # The arrow on exit signs, up to the right.
    ax, ay, ar = x, 112 * UP, 104 * UP
    head = [(0.93, 0.07), (0.82, 0.61), (0.39, 0.18)]
    shaft = [(0.67, 0.46), (0.54, 0.33), (0.02, 0.85), (0.15, 0.98)]
    for part in (head, shaft):
        d.polygon([(ax + u * ar, ay + v * ar) for u, v in part], fill=255)

    # Letters.
    f = cap_font(CAPS * UP)
    x, row = 4, 0
    slots = []
    top = FACE + 16

    def lines(x0, x1, y):
        for a in (INSET, PLATE - INSET - BORDER):
            d.rectangle([x0 * UP, (y + a) * UP, x1 * UP - 1, (y + a + BORDER) * UP], fill=255)

    for code in list(range(32, 127)):
        ch = chr(code)
        wide = f.getlength(ch) / UP + (1.0 if code != 32 else 0.0)
        if x + wide + 6 > W:
            x, row = 4, row + 1
        y = top + row * ROW
        lines(x - 2, x + wide + 2, y)
        base = y + PLATE / 2 + CAPS / 2 - 1.0
        d.text(((x + wide / 2) * UP, base * UP), ch, font=f, fill=255, anchor="ms")
        slots.append((x, row, wide))
        x += wide + 4
    # The left end of a plate (the right end is its mirror image).
    end = 9.0
    if x + end + 6 > W:
        x, row = 4, row + 1
    y = top + row * ROW
    lines(x + INSET, x + end + 2, y)
    d.rectangle([(x + INSET) * UP, (y + INSET) * UP, (x + INSET + BORDER) * UP, (y + PLATE - INSET) * UP], fill=255)
    slots.append((x, row, end))
    assert top + (row + 1) * ROW <= H, row
    big.resize((W, H), Image.LANCZOS).save(ROOT / "game/textures/signs.png")

    table = ", ".join(f"{v:g}" for x, row, wide in slots for v in (round(x, 2), row, round(wide, 2)))
    (ROOT / "game/scripts/sign_art.gd").write_text(f'''class_name SignArt
extends RefCounted
## Where things are in textures/signs.png. Written by tools/make_signs.py.

const SIZE := Vector2({W}, {H})
const STOP := Rect2(0, 0, {FACE}, {FACE})
const YIELD := Rect2({FACE + 8}, 0, {FACE}, {FACE * math.sqrt(3) / 2:.2f})
const ALL_WAY := Rect2({2 * (FACE + 8)}, 0, {aw // UP}, {ah // UP})
const ARROW := Rect2({ax // UP}, {ay // UP}, {ar // UP}, {ar // UP})
const BLANK := Vector2(1016, 180)      ## no ink here: for posts and backs
const ROWS_TOP := {top}
const ROW := {ROW}
const PLATE := {PLATE}                  ## height of a street name plate in the picture
const INNER := Vector2({INSET + BORDER + 0.5:g}, {PLATE - INSET - BORDER - 0.5:g})     ## the part of it without the border lines
const CAPS := {CAPS:g}                    ## height of capital letters
const END := 95                     ## the letter that is a plate's left end
## For each character from the space on: x, row, width.
const LETTERS: PackedFloat32Array = [{table}]
''')
    print("rows", row + 1)


main()
