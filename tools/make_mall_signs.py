#!/usr/bin/env python3
"""Draws the signs of the malls and their parody stores: game/textures/mall_signs.jpg.

A sheet of square layers with 16 signs each, two next to each other and eight rows. Their order is that of
game/data/malls.json: the stores, the malls, then Mall.SIGNS (game/scripts/mall.gd). Run it again whenever one
of the three changes. The typefaces are from Google Fonts, all under the SIL Open Font License (tools/fonts).

  python3 tools/make_mall_signs.py
"""
import json
import math
import re
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from mall_brands import BRANDS

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "game/textures/mall_signs.jpg"
LAYER, W, H, UP = 1024, 512, 128, 3          # drawn 3 times larger, then shrunk
ACROSS = 5                                   # layers next to each other in the picture

FONTS = {
    "sans": "Poppins-SemiBold", "light": "Poppins-Light", "serif": "CrimsonText-SemiBold", "script": "Pacifico-Regular",
    "didone": "Oranienbaum-Regular", "cond": "BebasNeue-Regular", "heavy": "ArchivoBlack-Regular",
    "round": "VarelaRound-Regular", "slab": "AlfaSlabOne-Regular", "scriptlux": "GreatVibes-Regular",
    "west": "Rye-Regular", "horror": "Creepster-Regular", "stencil": "StardosStencil-Bold",
    "italic": "RacingSansOne-Regular", "hand": "PatrickHand-Regular", "typewriter": "CourierPrime-Bold",
    "tech": "Audiowide-Regular", "brush": "Knewave-Regular",
}
# Mall.SIGNS: typeface, letters, background
OTHERS = {
    "EMPLOYEES ONLY": ("sans", "ffffff", "4a4a4a"), "RESTROOMS": ("sans", "ffffff", "1d3f6e"),
    "COMING SOON": ("cond", "ffffff", "2b6e6a"), "STORE CLOSING": ("heavy", "111111", "ffd800"),
    "SPACE FOR LEASE": ("sans", "1f3a5f", "f4f2ec"), "PARDON OUR DUST": ("stencil", "151515", "f0a020"),
    "THANK YOU": ("serif", "4a3a2c", "efe9dc"), "FOOD COURT": ("round", "ffffff", "c4472a"),
    "MALL DIRECTORY": ("sans", "ffffff", "24506a"), "SANTA": ("west", "ffffff", "a81c1c"),
    "NO REFUNDS": ("heavy", "ffffff", "b01818"), "NOW HIRING": ("cond", "ffffff", "1c6b3a"),
    "SALE": ("heavy", "ffffff", "d01818"), "MENU": ("slab", "f4e6c0", "2a2320"),
}
# The malls' own signs: a style by the outside walls of tools/mall_plans.py
MALLS = {
    "limestone": ("didone", "3a332a", "efe8da"), "brick_tan": ("serif", "ffffff", "5a3a28"),
    "brick_brown": ("sans", "ffffff", "3a2a22"), "brick_red": ("serif", "ffffff", "2c4a3a"),
    "brick_white": ("round", "ffffff", "2a4a6a"), "stucco_white": ("light", "ffffff", "343c44"),
    "stucco_blue": ("round", "ffffff", "1c5a86"), "concrete": ("sans", "ffffff", "2f4858"),
    "stone": ("sans", "ffffff", "3c4a38"),
}


@lru_cache(None)
def font(face, size):
    return ImageFont.truetype(str(ROOT / "tools/fonts" / (FONTS[face] + ".ttf")), size)


def rgb(text):
    return tuple(int(text[k:k + 2], 16) for k in (0, 2, 4))


def splits(text):
    """The text on one line, and on two of about the same length."""
    yield [text]
    gaps = [k for k, c in enumerate(text) if c == " "]
    if gaps:
        k = min(gaps, key=lambda g: abs(g - len(text) / 2))
        yield [text[:k], text[k + 1:]]


def fit(lines, face, wide, high):
    """The largest size at which the lines fit, and the boxes of their ink."""
    size = 300
    boxes = [font(face, size).getbbox(s, anchor="ls") for s in lines]
    w = max(b[2] - b[0] for b in boxes)
    top = max(-b[1] for b in boxes)
    low = max(b[3] for b in boxes)
    step = (top + low) * 1.08
    tall = top + low + step * (len(lines) - 1)
    return size * min(wide / w, high / tall)


def sign(text, face, ink, back):
    im = Image.new("RGB", (W * UP, H * UP), rgb(back))
    d = ImageDraw.Draw(im)
    ink = rgb(ink)
    # A sign on two lines has to gain a lot by it.
    size, lines = max(((fit(s, face, W * UP * 0.88, H * UP * (0.62 if len(s) == 1 else 0.80)) * (1 if len(s) == 1 else 0.85), s)
                       for s in splits(text)), key=lambda e: e[0])
    f = font(face, int(size / (1 if len(lines) == 1 else 0.85)))
    boxes = [f.getbbox(s, anchor="ls") for s in lines]
    top = max(-b[1] for b in boxes)
    low = max(b[3] for b in boxes)
    step = (top + low) * 1.08
    y = (H * UP - (top + low + step * (len(lines) - 1))) / 2 + top
    for s, b in zip(lines, boxes):
        d.text(((W * UP - (b[2] - b[0])) / 2 - b[0], y), s, font=f, fill=ink, anchor="ls")
        y += step
    # The edge of the box round it.
    edge = tuple(round(c * 0.72) for c in rgb(back))
    d.rectangle((0, 0, W * UP - 1, H * UP - 1), outline=edge, width=4 * UP)
    return im.resize((W, H), Image.LANCZOS)


def main():
    data = json.loads((ROOT / "game/data/malls.json").read_text())
    assert [b[0] for b in data["brands"]] == [b[1] for b in BRANDS], "run tools/malls.py first"
    signs = [(b[1], b[3], b[4], b[5]) for b in BRANDS]
    signs += [(m["name"], *MALLS[m["wall"]]) for m in data["malls"]]
    names = json.loads(re.search(r"^const SIGNS := (\[.*\])$", (ROOT / "game/scripts/mall.gd").read_text(), re.M)[1])
    signs += [(n, *OTHERS[n]) for n in names]
    layers = math.ceil(len(signs) / 16)
    down = math.ceil(layers / ACROSS)
    sheet = Image.new("RGB", (ACROSS * LAYER, down * LAYER))
    for n, s in enumerate(signs):
        layer, cell = divmod(n, 16)
        sheet.paste(sign(*s), (layer % ACROSS * LAYER + cell % 2 * W, layer // ACROSS * LAYER + cell // 2 * H))
    sheet.save(OUT, quality=88, subsampling=0)
    print(f"{len(signs)} signs on {layers} layers; slices: {ACROSS} across, {down} down")


if __name__ == "__main__":
    main()
