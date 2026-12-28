#!/usr/bin/env python3
"""Draws the prints of the stadiums and their parody teams: game/textures/stadium_signs.jpg.

A sheet of square layers. Layer 0 is for all: a row of digits (what field.gdshader writes on football fields), then
StadiumBuilder.SIGNS, two next to each other. Each layer after that has four places in the order of
game/data/stadiums.json, a quarter each: the stadium's name, the team's short name, and below them its badge (left) and
its scoreboard (right). Run it again whenever one of the two changes. Mascots: stadium_mascots.py.

  python3 tools/make_stadium_signs.py [sheet.png to look at]
"""
import json
import math
import random
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

from make_mall_signs import FONTS, fit, font, splits
from stadium_mascots import draw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "game/textures/stadium_signs.jpg"
LAYER, ACROSS, UP = 1024, 5, 2
STYLE = {"football": "slab", "baseball": "script", "softball": "brush", "hockey": "italic", "basketball": "heavy", "soccer": "cond", "lacrosse": "heavy",
         "fieldhockey": "cond", "volleyball": "round", "racing": "italic"}
SCREENS = {
    "football": (["DOWN", "4TH", "TO GO", "98"], "PUNT AGAIN"), "baseball": (["INNING", "17", "OUTS", "2"], "BEER HELPS"), "softball": (["INNING", "9", "OUTS", "1"], "HARD, ACTUALLY"),
    "hockey": (["PERIOD", "2", "TEETH", "11"], "GET THE MOP"), "basketball": (["HALF", "2ND", "FOULS", "31"], "BRICK!"), "soccer": (["MIN", "89", "SHOTS", "0"], "STILL 0-0"),
    "lacrosse": (["QTR", "3RD", "STICKS", "4"], "WHO HAS IT?"), "fieldhockey": (["QTR", "4TH", "SHINS", "7"], "OUCH"), "volleyball": (["SET", "5TH", "SPIKES", "2"], "MINE! YOURS!"), "racing": (["LAP", "3", "LEFT", "TURN"], "SLOW DOWN")}
ROOMS = {"SNACKS": ("round", "ffffff", "c4472a"), "RESTROOMS": ("sans", "ffffff", "1d3f6e"), "TEAM STORE": ("cond", "ffffff", "30343c"), "LOCKER ROOM": ("cond", "ffffff", "24506a"),
         "TICKETS": ("slab", "f4e6c0", "2a2320"), "FIRST AID": ("sans", "ffffff", "c02626"), "SECURITY": ("cond", "111111", "f0c020"), "MEDIA": ("sans", "ffffff", "3a3f48"),
         "NOSEBLEED BAR": ("west", "f4e6c0", "5a1f1f"), "OFFICIALS": ("sans", "111111", "f2f2ee"), "TRAINER": ("sans", "ffffff", "1c6b3a"), "EQUIPMENT": ("stencil", "151515", "d8a030"),
         "EMPLOYEES ONLY": ("sans", "ffffff", "4a4a4a"), "NO REFUNDS": ("heavy", "ffffff", "b01818")}


def rgb(text):
    text = text.lstrip("#")
    return tuple(int(text[k:k + 2], 16) for k in (0, 2, 4))


def lum(c):
    return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255


def words(im, box, text, face, ink, edge=None, one=0.66, two=0.84, wide=0.9):
    """Text as large as it goes into a box (x, y, w, h)."""
    x, y, w, h = box
    d = ImageDraw.Draw(im)
    size, lines = max(((fit(s, face, w * wide, h * (one if len(s) == 1 else two)) * (1 if len(s) == 1 else 0.85), s) for s in splits(text)), key=lambda e: e[0])
    f = font(face, max(6, int(size / (1 if len(lines) == 1 else 0.85))))
    boxes = [f.getbbox(s, anchor="ls") for s in lines]
    top, low = max(-b[1] for b in boxes), max(b[3] for b in boxes)
    step = (top + low) * 1.08
    at = y + (h - (top + low + step * (len(lines) - 1))) / 2 + top
    for s, b in zip(lines, boxes):
        d.text((x + (w - (b[2] - b[0])) / 2 - b[0], at), s, font=f, fill=ink, anchor="ls", stroke_width=0 if edge is None else max(1, round(h * 0.022)), stroke_fill=edge)
        at += step


def colors(v):
    """(ground, letters): the darker of the two as ground unless they hardly differ."""
    a, b = map(rgb, v["colors"])
    if abs(lum(a) - lum(b)) < 0.28:
        b = (250, 250, 246) if lum(a) < 0.6 else (24, 24, 28)
    return a, b


def screen(v, rng):
    im = Image.new("RGB", (512, 512), (12, 13, 18))
    d = ImageDraw.Draw(im)
    a, b = colors(v)
    amber, green = (255, 176, 40), (90, 240, 120)
    labels, line = SCREENS[v["sport"]]
    d.rectangle((14, 14, 497, 497), outline=(70, 72, 84), width=6)
    words(im, (24, 26, 464, 76), v["short"], "cond", b if lum(b) > 0.3 else a, wide=0.94)
    home, guest = rng.choice(((0, 63), (3, 47), (2, 14), (7, 56), (1, 9), (0, 21)))
    for x, name, n in ((30, "HOME", home), (272, "GUEST", guest)):
        words(im, (x, 108, 210, 44), name, "sans", (225, 226, 232), wide=0.7)
        d.rectangle((x + 8, 156, x + 202, 288), fill=(24, 12, 8))
        words(im, (x + 8, 156, 194, 132), str(n), "tech", (255, 70, 40), wide=0.86)
    for k in range(2):
        x = 30 + 242 * k
        words(im, (x, 306, 100, 56), labels[2 * k], "sans", (200, 202, 210), wide=0.98)
        words(im, (x + 104, 300, 106, 68), labels[2 * k + 1], "tech", amber, wide=0.94)
    words(im, (24, 384, 464, 100), line, "cond", green, wide=0.9)
    return im


def quarter(v, rng):
    im = Image.new("RGB", (512 * UP, 512 * UP))
    a, b = colors(v)
    face = STYLE[v["sport"]]
    if face == "script" and not v["name"].isascii():
        face = "slab"
    s = UP
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 512 * s, 128 * s), fill=a)
    words(im, (0, 0, 512 * s, 128 * s), v["name"].replace("’", "'"), face, b, one=0.60)
    d.rectangle((3 * s, 3 * s, 509 * s, 125 * s), outline=b, width=3 * s)
    # What stands in the end zones, on benches and flags: with stripes at both ends.
    d.rectangle((0, 128 * s, 512 * s, 256 * s), fill=a)
    words(im, (0, 128 * s, 512 * s, 128 * s), v["short"], "heavy" if len(v["short"]) < 9 else "cond", b, one=0.74, wide=0.94)
    paper = tuple(round(c * 0.35 + w * 0.65) for c, w in zip(b, (250, 246, 236))) if lum(a) < 0.55 else tuple(round(c * 0.5) for c in a)
    im.paste(draw(v["mascot"], a, b, paper).resize((256 * s, 256 * s), Image.LANCZOS), (0, 256 * s))
    im.paste(screen(v, rng).resize((256 * s, 256 * s), Image.LANCZOS), (256 * s, 256 * s))
    return im.resize((512, 512), Image.LANCZOS)


def common():
    im = Image.new("RGB", (LAYER * UP, LAYER * UP), (40, 42, 46))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, LAYER * UP, 128 * UP), fill=(0, 0, 0))
    for n in range(10):
        words(im, (n * 102.4 * UP + 5 * UP, 4 * UP, 92.4 * UP, 120 * UP), str(n), "slab", (255, 255, 255), one=0.96, wide=0.96)
    names = json.loads(re.search(r"^const SIGNS := (\[.*\])$", (ROOT / "game/scripts/stadium_builder.gd").read_text(), re.M)[1])
    for n, name in enumerate(names):
        face, ink, back = ROOMS[name]
        x, y = (n % 2) * 512 * UP, (128 + n // 2 * 128) * UP
        d.rectangle((x, y, x + 512 * UP, y + 128 * UP), fill=rgb(back))
        words(im, (x, y, 512 * UP, 128 * UP), name, face, rgb(ink))
    return im.resize((LAYER, LAYER), Image.LANCZOS)


def main():
    places = json.loads((ROOT / "game/data/stadiums.json").read_text())["places"]
    layers = 1 + math.ceil(len(places) / 4)
    down = math.ceil(layers / ACROSS)
    sheet = Image.new("RGB", (ACROSS * LAYER, down * LAYER))
    sheet.paste(common(), (0, 0))
    for n, v in enumerate(places):
        layer, q = 1 + n // 4, n % 4
        sheet.paste(quarter(v, random.Random(v["key"])), (layer % ACROSS * LAYER + q % 2 * 512, layer // ACROSS * LAYER + q // 2 * 512))
    sheet.save(OUT, quality=88, subsampling=0)
    print(f"{len(places)} places on {layers} layers; slices: {ACROSS} across, {down} down")
    if len(sys.argv) > 1:
        sheet.resize((sheet.width * 2 // 5, sheet.height * 2 // 5), Image.LANCZOS).save(sys.argv[1])


if __name__ == "__main__":
    main()
