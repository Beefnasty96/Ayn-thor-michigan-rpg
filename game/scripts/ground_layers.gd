class_name GroundLayers
extends RefCounted
## Layers of the ground textures. Written by tools/make_ground.py: don't edit.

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

## Per layer: meters after which it repeats, mean lightness, 1 if its pattern has a direction, the share of the layer that a repeat takes.
const INFO := [
	[2.5, 0.372, 0, 0.767578],
	[2.5, 0.327, 0, 0.767578],
	[2, 0.356, 0, 0.613281],
	[2.5, 0.340, 0, 0.767578],
	[4, 0.378, 1, 1.000000],
	[2.5, 0.377, 0, 0.767578],
	[2.5, 0.401, 0, 0.767578],
	[4, 0.352, 0, 1.000000],
	[2.5, 0.321, 0, 0.767578],
	[2.5, 0.351, 0, 0.767578],
	[2.5, 0.264, 0, 0.767578],
	[2.5, 0.352, 0, 0.767578],
	[2.5, 0.363, 0, 0.767578],
	[2.5, 0.442, 0, 0.767578],
	[2, 0.299, 0, 0.613281],
	[2.5, 0.280, 0, 0.767578],
	[2.5, 0.693, 0, 0.767578],
	[4, 0.689, 0, 1.000000],
	[2, 0.355, 0, 0.613281],
	[2.5, 0.335, 0, 0.767578],
	[5, 0.415, 0, 1.000000],
	[2.5, 0.358, 0, 0.767578],
	[2, 0.445, 0, 0.613281],
	[2.5, 0.227, 0, 0.767578],
	[1.25, 0.398, 0, 0.382812],
	[4, 0.288, 1, 1.000000],
	[4, 0.342, 1, 1.000000],
	[4, 0.296, 1, 1.000000],
	[4, 0.545, 1, 1.000000],
	[4, 0.457, 1, 1.000000],
	[8, 0.322, 1, 1.000000],
	[5, 0.327, 0, 1.000000],
	[5, 0.478, 1, 1.000000],
]
