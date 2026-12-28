class_name GroundLayers
extends RefCounted
## The kinds of ground. Written by tools/make_ground.py: don't edit.

const MEADOW := 0
const COARSE_GRASS := 1
const LAWN := 2
const LAWN_WILD := 3
const TURF := 4
const FLOWERS := 5
const DRY_GRASS := 6
const YARD := 7
const LEAVES := 8
const YELLOW_LEAVES := 9
const NEEDLES := 10
const FERNS := 11
const SCRUB := 12
const HEATH := 13
const MOSS := 14
const MARSH := 15
const SAND := 16
const DUNE := 17
const SHINGLE := 18
const RIVERBED := 19
const ROCK := 20
const DIRT := 21
const GRAVEL := 22
const MUD := 23
const CHIPS := 24
const TILLED := 25
const CORN := 26
const SOY := 27
const WHEAT := 28
const STUBBLE := 29
const HAY := 30
const ASPHALT := 31
const PAVING := 32

## The colour of each (sRGB), and 1 if it has rows.
const COLORS := [
	Color(0.378, 0.428, 0.179, 0),
	Color(0.344, 0.368, 0.166, 0),
	Color(0.319, 0.436, 0.149, 0),
	Color(0.313, 0.412, 0.147, 0),
	Color(0.310, 0.478, 0.149, 0),
	Color(0.385, 0.433, 0.186, 0),
	Color(0.474, 0.420, 0.235, 0),
	Color(0.380, 0.390, 0.188, 0),
	Color(0.425, 0.312, 0.196, 0),
	Color(0.466, 0.347, 0.182, 0),
	Color(0.373, 0.248, 0.139, 0),
	Color(0.387, 0.389, 0.182, 0),
	Color(0.420, 0.385, 0.207, 0),
	Color(0.515, 0.459, 0.300, 0),
	Color(0.294, 0.353, 0.124, 0),
	Color(0.293, 0.315, 0.146, 0),
	Color(0.793, 0.713, 0.554, 0),
	Color(0.788, 0.711, 0.549, 0),
	Color(0.399, 0.361, 0.322, 0),
	Color(0.387, 0.345, 0.247, 0),
	Color(0.448, 0.429, 0.392, 0),
	Color(0.454, 0.354, 0.242, 0),
	Color(0.496, 0.456, 0.398, 0),
	Color(0.290, 0.224, 0.143, 0),
	Color(0.545, 0.381, 0.222, 0),
	Color(0.380, 0.280, 0.177, 1),
	Color(0.332, 0.404, 0.152, 1),
	Color(0.290, 0.347, 0.135, 1),
	Color(0.677, 0.563, 0.284, 0),
	Color(0.557, 0.468, 0.274, 0),
	Color(0.315, 0.378, 0.142, 0),
	Color(0.339, 0.339, 0.339, 0),
	Color(0.503, 0.497, 0.475, 0),
]
