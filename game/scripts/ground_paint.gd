class_name GroundPaint
extends RefCounted
## Chooses a ground texture (GroundLayers) for every land cover cell of a tile: what the map says
## the ground is (tools/ground.py), varied the way it varies outside. Forests change between
## leaf litter, ferns, needles and moss; on farm land grows what FarmData knows of the real fields.
## The terrain shader blends between the cells.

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
const PLOT := 200.0             ## farm land that is in no field of FarmData is divided on this grid

static var GROUND := PackedByteArray()      ## FarmData.GROUND, quicker
static var _wide: FastNoiseLite
static var _fine: FastNoiseLite
static var _kind: FastNoiseLite          ## which of several grounds that fit the place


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
	_kind = FastNoiseLite.new()
	_kind.seed = 23
	_kind.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_kind.frequency = 1.0 / 95.0
	_kind.fractal_octaves = 2
	GROUND.resize(128)
	GROUND.fill(G.MEADOW)
	for crop: int in FarmData.GROUND:
		GROUND[crop] = FarmData.GROUND[crop]


## What grows in a forest around a world point (EPSG:3078 meters): below -0.12 conifers over
## needles and moss, above it broadleaf trees over leaves and ferns.
static func woods(x: float, y: float) -> float:
	return _wide.get_noise_2d(x, y)


## What grows on small farm land that FarmData doesn't know (+ FarmData.TURNED).
static func plot(x: float, y: float) -> int:
	var h := hash(Vector2i(floori(x / PLOT), floori(y / PLOT)))
	return FarmData.PLOTS[(h >> 3) % FarmData.PLOTS.size()] + (FarmData.TURNED if h & 1 else 0)


## The field that a cell of farm land outside all outlines belongs to: they are up to 30 m off. 0: none.
static func _beside(crops: PackedByteArray, m: int, r: int, c: int, step: int) -> int:
	for d: int in [2, 4, 7]:
		d = maxi(d / step, 1) * step
		for q in 4:
			var y := r + (d if q == 0 else -d if q == 1 else 0)
			var x := c + (d if q == 2 else -d if q == 3 else 0)
			if x >= 0 and y >= 0 and x < m and y < m and crops[y * m + x] and not (crops[y * m + x] & 127) in FarmData.FRUIT:
				return crops[y * m + x]
	return 0


## One byte per cell of the land cover grid. `step` 2 looks at every second cell only. Leaves in t.crops what grows
## on the farm land.
static func layers(t: Dictionary, step: int) -> PackedByteArray:
	FarmData.paint(t, step)
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	var known: PackedByteArray = t.crops
	var crops := known.duplicate()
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
						var d := _kind.get_noise_2d(x, y)
						if w < -0.12:
							if f > 0.32:
								g = G.MOSS
							elif f < -0.46:
								g = G.WINDFALL
							elif d > 0.16:
								g = G.PINE_GRASS
							else:
								g = G.LICHEN if d < -0.30 and w < -0.20 else G.NEEDLES
						elif f > 0.12:
							g = G.BRACKEN if d > 0.20 else G.SPRING_FLOOR if d < -0.16 else G.FERNS
						elif f < -0.44:
							g = G.WINDFALL
						elif d < -0.22:
							g = G.MOSSY_LEAVES
						elif d > 0.24:
							g = G.SEDGE_FLOOR
						else:
							g = G.YELLOW_LEAVES if w > 0.32 else G.LEAVES
				MEADOW:
					if code & NO_VEG:
						g = G.DRY_GRASS if _fine.get_noise_2d(x, y) > 0.0 else G.LAWN_WILD
					else:
						var f := _fine.get_noise_2d(x, y)
						var w := _wide.get_noise_2d(x, y)
						var d := _kind.get_noise_2d(x, y)
						if f > 0.30:
							g = G.FLOWERS if d < 0.10 else G.GOLDENROD
						elif f < -0.32:
							g = G.COARSE_GRASS if d < 0.12 else G.GOLDENROD
						elif w > 0.28:
							g = G.DRY_GRASS if d > -0.12 else G.TUSSOCKS
						else:
							g = G.CLOVER if d > 0.32 else G.TUSSOCKS if d < -0.40 else G.MEADOW
				CROP:
					if code & NO_VEG:
						g = G.DRY_GRASS
						crops[row + c] = 0
					elif step == 1 and (c > 0 and lc[row + c - 1] & NO_VEG or c < m - 1 and lc[row + c + 1] & NO_VEG or r > 0 and lc[row + c - m] & NO_VEG or r < m - 1 and lc[row + c + m] & NO_VEG):
						# Along roads and round buildings a strip of grass stays.
						g = G.COARSE_GRASS if _fine.get_noise_2d(x, y) < 0.1 else G.DRY_GRASS
						crops[row + c] = 0
					else:
						var crop := known[row + c]
						if crop == 0:
							crop = _beside(known, m, r, c, step)
							if crop == 0:
								crop = plot(x, y)
							crops[row + c] = crop
						g = GROUND[crop & 127] + (TURNED if crop >= FarmData.TURNED else 0)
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
					var f := _fine.get_noise_2d(x, y)
					var d := _kind.get_noise_2d(x, y)
					if w < -0.15:
						g = G.HEATH if d > -0.20 else G.LICHEN
					elif f > 0.35:
						g = G.DRY_GRASS if d > 0.0 else G.TUSSOCKS
					else:
						g = G.GOLDENROD if d > 0.28 else G.BRACKEN if d < -0.28 else G.SCRUB
				WETLAND:
					var f := _fine.get_noise_2d(x, y)
					var d := _kind.get_noise_2d(x, y)
					g = G.BLACK_MUCK if d < -0.26 else G.MARSH if f < 0.15 else G.COARSE_GRASS if f < 0.40 else G.MOSS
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
					g = G.ORCHARD + (TURNED if known[row + c] >= FarmData.TURNED else 0)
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
	t["crops"] = crops
	return out


## layers() for the terrain shader: the colour of each cell from afar, and its number in alpha.
static func picture(layers: PackedByteArray, m: int) -> Image:
	var paint := PackedInt32Array()
	paint.resize(256)
	for k in 256:
		var c: Color = G.COLORS[mini(k & 63, G.COLORS.size() - 1)]
		c.a8 = k
		paint[k] = c.to_abgr32()
	var out := PackedInt32Array()
	out.resize(layers.size())
	for q in layers.size():
		out[q] = paint[layers[q]]
	var im := Image.create_from_data(m, m, false, Image.FORMAT_RGBA8, out.to_byte_array())
	im.generate_mipmaps()
	return im
