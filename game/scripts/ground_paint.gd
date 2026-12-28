class_name GroundPaint
extends RefCounted
## Chooses the kind of ground (GroundLayers) for every land cover cell of a tile: what the map says
## the ground is (tools/ground.py), varied the way it varies outside. Forests change between
## leaf litter, ferns, needles and moss; farm land is cut into fields with a crop each.
## The terrain shader draws them as flat triangles.

const G = preload("res://scripts/ground_layers.gd")

# Classes of tools/ground.py.
const TREE := 1
const SHRUB := 2
const MEADOW := 3
const CROP := 4
const YARD := 5
const SAND := 6
const WATER := 8
const WETLAND := 9
const MOSS := 11
const ASPHALT := 12
const LAWN := 13
const SPORTS := 14
const GOLF := 15
const DUNE := 16
const GRAVEL := 17
const ORCHARD := 18
const ROCK := 19
const PAVING := 20
const BANK := 21
const SCRUB := 22
const DIRT := 23
const GARDEN_TREE := 24

const NO_VEG := 128
const TURNED := 64              ## added to a layer whose rows run east to west
const FIELD := 400.0            ## farm land is divided on this grid (a quarter-quarter section)
const CROPS := [G.CORN, G.CORN, G.CORN, G.SOY, G.SOY, G.SOY, G.WHEAT, G.HAY, G.HAY, G.STUBBLE, G.TILLED, G.TILLED]

static var _wide: FastNoiseLite
static var _fine: FastNoiseLite


static func _static_init() -> void:
	_wide = FastNoiseLite.new()
	_wide.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_wide.frequency = 1.0 / 260.0
	_wide.fractal_octaves = 3
	_fine = FastNoiseLite.new()
	_fine.seed = 7
	_fine.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_fine.frequency = 1.0 / 34.0
	_fine.fractal_octaves = 2


## What grows in a forest around a world point (EPSG:3078 meters): below -0.12 conifers over
## needles and moss, above it broadleaf trees over leaves and ferns.
static func woods(x: float, y: float) -> float:
	return _wide.get_noise_2d(x, y)


## The crop of the field at a world point, as a layer (+ TURNED).
static func field(x: float, y: float) -> int:
	var bx := floori(x / FIELD)
	var by := floori(y / FIELD)
	var h := hash(Vector2i(bx, by))
	var along := h & 1
	var strips := 1 + ((h >> 1) & 3)
	var f := (y / FIELD - by) if along else (x / FIELD - bx)
	var s := int(f * strips)
	var crop: int = CROPS[hash(Vector3i(bx, by, s)) % CROPS.size()]
	return crop + (TURNED if along else 0)


## One byte per cell of the land cover grid. `step` 2 looks at every second cell only.
static func layers(t: Dictionary, step: int) -> PackedByteArray:
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	var out := PackedByteArray()
	out.resize(m * m)
	var cell := 1000.0 / m
	var x0: float = t.i * 1000.0 + cell * 0.5
	var y0: float = (t.j + 1) * 1000.0 - cell * 0.5
	for r in range(0, m, step):
		var y := y0 - r * cell
		var row := r * m
		for c in range(0, m, step):
			var code := lc[row + c]
			var k := code & 127
			var g := G.MEADOW
			var x := x0 + c * cell
			match k:
				TREE:
					if code & NO_VEG:
						g = G.LAWN_WILD
					else:
						var w := _wide.get_noise_2d(x, y)
						var f := _fine.get_noise_2d(x, y)
						if w < -0.12:
							g = G.MOSS if f > 0.32 else G.NEEDLES
						elif f > 0.12:
							g = G.FERNS
						else:
							g = G.YELLOW_LEAVES if w > 0.32 else G.LEAVES
				MEADOW:
					if code & NO_VEG:
						g = G.DRY_GRASS if _fine.get_noise_2d(x, y) > 0.0 else G.LAWN_WILD
					else:
						var f := _fine.get_noise_2d(x, y)
						var w := _wide.get_noise_2d(x, y)
						g = G.FLOWERS if f > 0.30 else G.COARSE_GRASS if f < -0.32 else G.DRY_GRASS if w > 0.28 else G.MEADOW
				CROP:
					g = G.DRY_GRASS if code & NO_VEG else field(x, y)
				LAWN, GARDEN_TREE:
					var f := _fine.get_noise_2d(x, y)
					g = G.LAWN_WILD if f > 0.05 else G.YARD if f < -0.42 else G.LAWN
				YARD:
					var f := _fine.get_noise_2d(x, y)
					g = G.YARD if f < 0.18 else G.GRAVEL if f > 0.42 else G.LAWN_WILD
				WATER:
					g = G.RIVERBED if _fine.get_noise_2d(x, y) > -0.25 else G.MUD
				SAND:
					g = G.SHINGLE if _wide.get_noise_2d(x, y) + 0.4 * _fine.get_noise_2d(x, y) > 0.34 else G.SAND
				SHRUB, SCRUB:
					var w := _wide.get_noise_2d(x, y)
					g = G.HEATH if w < -0.15 else G.DRY_GRASS if _fine.get_noise_2d(x, y) > 0.35 else G.SCRUB
				WETLAND:
					var f := _fine.get_noise_2d(x, y)
					g = G.MARSH if f < 0.15 else G.COARSE_GRASS if f < 0.40 else G.MOSS
				ASPHALT:
					g = G.ASPHALT
				PAVING:
					# Whole blocks of concrete between the asphalt ones.
					g = G.PAVING if hash(Vector2i(floori(x / 62.5), floori(y / 62.5))) % 10 < 3 else G.ASPHALT
				SPORTS, GOLF:
					g = G.TURF
				DUNE:
					g = G.DUNE
				GRAVEL:
					g = G.DIRT if _fine.get_noise_2d(x, y) > 0.1 else G.GRAVEL
				ORCHARD:
					g = G.LAWN_WILD
				ROCK:
					g = G.SHINGLE if _fine.get_noise_2d(x, y) > 0.15 else G.ROCK
				BANK:
					var f := _fine.get_noise_2d(x, y)
					g = G.MUD if f < 0.0 else G.COARSE_GRASS if f > 0.25 else G.RIVERBED
				DIRT:
					g = G.CHIPS if _wide.get_noise_2d(x, y) > 0.0 else G.DIRT
				MOSS:
					g = G.MOSS
			out[row + c] = g
			if step > 1:
				out[row + c + 1] = g
				out[row + m + c] = g
				out[row + m + c + 1] = g
	return out


## The colours of layers(), for the terrain shader. Alpha: has rows, see there.
static func picture(layers: PackedByteArray, m: int) -> Image:
	var paint := PackedInt32Array()
	paint.resize(256)
	for k in 256:
		var c: Color = G.COLORS[mini(k & 63, G.COLORS.size() - 1)]
		c.a = 0.0 if c.a < 0.5 else 1.0 if k & TURNED else 0.5
		paint[k] = c.to_abgr32()
	var out := PackedInt32Array()
	out.resize(layers.size())
	for q in layers.size():
		out[q] = paint[layers[q]]
	var im := Image.create_from_data(m, m, false, Image.FORMAT_RGBA8, out.to_byte_array())
	im.generate_mipmaps()
	return im
