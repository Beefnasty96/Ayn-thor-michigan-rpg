extends RefCounted
## The pictures in textures/plants.webp. Written by tools/plants/draw.py: don't change it here.

const BOXWOOD := 0
const PRIVET := 1
const BOXWOOD_IN := 2
const HYDRANGEA := 3
const HYDRANGEA_BLOOM := 4
const HYDRANGEA_IN := 5
const SPIREA := 6
const SPIREA_BLOOM := 7
const SPIREA_IN := 8
const ROSE := 9
const ROSE_BLOOM := 10
const ROSE_IN := 11
const YEW := 12
const YEW_BERRIES := 13
const YEW_IN := 14
const ARBORVITAE := 15
const SPRUCE := 16
const HYDRANGEA_WHITE := 17
const HOSTA := 18
const HOSTA_EDGED := 19
const HOSTA_BRIGHT := 20
const HOSTA_BLOOM := 21
const PETUNIA := 22
const MARIGOLD := 23
const GERANIUM := 24
const DAISIES := 25
const CONEFLOWER := 26
const SALVIA := 27
const FOUNTAIN := 28
const FEATHER := 29
const SWITCH := 30
const WEED_GRASS := 31
const WEED_PLANTAIN := 32
const WEED_CLOVER := 33
const DANDELION_LEAF := 34
const DANDELION := 35
const GRASS := 36
const GRASS_SEED := 37
const GRASS_THICK := 38
const REED := 39
const CATTAIL := 40
const WHEAT := 41
const FERN := 42
const FERN_B := 43
const WILD := 44
const WILD_LACE := 45
const WILD_GOLDENROD := 46
const WILD_SUSAN := 47
const WILD_KNAPWEED := 48
const LONG_LEAF := 49
const LEAF := 50
const LEAF_LOBED := 51
const LEAF_BEET := 52
const CABBAGE := 53
const TASSEL := 54
const EAR := 55
const SUNFLOWER := 56
const SORGHUM := 57
const SOY := 58
const POTATO := 59
const ALFALFA := 60
const BLUEBERRY := 61
const GRAPES := 62
const REED_LEAVES := 63

## Half the width of each picture at its lower edge, at 0.45 of its height and at its top, in shares of its width.
const SHAPE := [
	[0.31, 0.5, 0.394],
	[0.28, 0.5, 0.276],
	[0.506, 0.5, 0.5],
	[0.155, 0.5, 0.34],
	[0.209, 0.5, 0.267],
	[0.506, 0.5, 0.5],
	[0.068, 0.468, 0.157],
	[0.102, 0.443, 0.196],
	[0.506, 0.5, 0.5],
	[0.163, 0.498, 0.175],
	[0.293, 0.5, 0.314],
	[0.506, 0.5, 0.5],
	[0.289, 0.433, 0.168],
	[0.232, 0.404, 0.227],
	[0.506, 0.5, 0.5],
	[0.238, 0.412, 0.164],
	[0.222, 0.402, 0.128],
	[0.131, 0.5, 0.464],
	[0.366, 0.5, 0.037],
	[0.366, 0.5, 0.037],
	[0.366, 0.5, 0.037],
	[0.139, 0.35, 0.359],
	[0.495, 0.5, 0.459],
	[0.497, 0.5, 0.343],
	[0.498, 0.5, 0.428],
	[0.494, 0.5, 0.302],
	[0.498, 0.5, 0.207],
	[0.5, 0.492, 0.372],
	[0.494, 0.5, 0.491],
	[0.08, 0.488, 0.23],
	[0.494, 0.5, 0.49],
	[0.491, 0.5, 0.488],
	[0.498, 0.5, 0.35],
	[0.498, 0.5, 0.436],
	[0.139, 0.453, 0.16],
	[0.065, 0.443, 0.207],
	[0.485, 0.5, 0.479],
	[0.479, 0.5, 0.482],
	[0.492, 0.5, 0.488],
	[0.244, 0.489, 0.5],
	[0.244, 0.349, 0.47],
	[0.487, 0.5, 0.494],
	[0.083, 0.376, 0.141],
	[0.067, 0.378, 0.147],
	[0.5, 0.489, 0.324],
	[0.495, 0.5, 0.432],
	[0.492, 0.5, 0.243],
	[0.496, 0.5, 0.471],
	[0.492, 0.5, 0.236],
	[0.276, 0.353, 0.079],
	[0.448, 0.45, 0.02],
	[0.27, 0.5, 0.316],
	[0.02, 0.351, 0.194],
	[0.363, 0.5, 0.448],
	[0.022, 0.445, 0.5],
	[0.103, 0.341, 0.167],
	[0.413, 0.5, 0.481],
	[0.071, 0.339, 0.14],
	[0.496, 0.5, 0.474],
	[0.498, 0.5, 0.466],
	[0.23, 0.456, 0.385],
	[0.333, 0.5, 0.235],
	[0.288, 0.5, 0.404],
	[0.24, 0.406, 0.369],
]
