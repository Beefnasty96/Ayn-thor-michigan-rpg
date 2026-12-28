"""How sharp the game's textures may be: at most 48 pixels per foot (TEXEL in texel.gdshaderinc), on everything the
world is made of. Walls, roofs and floors are flat shapes (lowpoly.py) and need only half of that.

A sheet's layers must all be the same size, but a texture repeats after whatever length suits it
(0.6 m of wallpaper, 2.4 m of shingles). So each is drawn large, reduced to the pixels its length may have,
and laid over its layer again and again. The shaders cut one repeat out of the middle, so what is
around it only serves the filtering (surface_tex.gdshaderinc).
What repeats after more than a layer can hold fills the layer and has fewer.

Prints and furniture are stretched to many sizes: texel.gdshaderinc blurs them to 48 per foot where they
have more.
"""
import numpy as np
from PIL import Image

PER_FOOT = 24
PER_METER = PER_FOOT / 0.3048


def pixels(meters, layer, edge=32):
    """Pixels of one repeat, in steps that keep the coarser mipmaps in line. A repeat either leaves
    a margin in its layer or fills it."""
    p = meters * PER_METER
    step = 8 if p >= 256 else 4 if p >= 128 else 2
    p = max(step, round(p / step) * step)
    return layer if p > layer - edge else p


def reduce(im, w, h):
    """A seamless picture (uint8) at w x h pixels, still seamless."""
    a = np.asarray(im)
    pad = 64
    big = Image.fromarray(np.pad(a, ((pad, pad), (pad, pad), (0, 0)), mode="wrap"))
    return np.asarray(big.resize((w, h), Image.LANCZOS, box=(pad, pad, pad + a.shape[1], pad + a.shape[0])))


def fill(a, layer):
    """One repeat in the middle of a layer, and more of it all around."""
    h, w = a.shape[:2]
    y = (np.arange(layer) - (layer - h) // 2) % h
    x = (np.arange(layer) - (layer - w) // 2) % w
    return a[y][:, x]
