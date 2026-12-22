class_name Skins
extends RefCounted
## Layer numbers of the furniture textures. Written by tools/make_furniture_textures.py: don't edit.
## A vertex colour's alpha holds the layer (see of()), its RGB the tint.

const MAPLE := 1
const OAK := 2
const WALNUT := 3
const CHERRY := 4
const MAHOGANY := 5
const PINE := 6
const LIMED := 7
const BURL := 8
const CHIPBOARD := 9
const OLD_WOOD := 10
const BARN := 11
const BUTCHER := 12
const PAINT := 13
const CHIPPED := 14
const RUBBED := 15
const CRACKLE := 16
const PLANKS := 17
const BEAD := 18
const LOUVER := 19
const RATTAN := 20
const WICKER := 21
const CANE := 22
const BAMBOO := 23
const BRUSHED := 24
const STEEL := 25
const HAMMERED := 26
const RUSTY := 27
const GALVANIZED := 28
const RIBBED := 29
const TREAD := 30
const MESH := 31
const ENAMEL := 32
const PLASTIC := 33
const PEBBLED := 34
const GRANITE := 35
const MARBLE := 36
const FORMICA := 37
const TERRAZZO := 38
const TILES := 39
const CLOTH := 40
const TWEED := 41
const STRIPED := 42
const PLAID := 43
const FLOWERS := 44
const DAMASK := 45
const CORDUROY := 46
const VELVET := 47
const KNIT := 48
const LEATHER := 49
const LEATHER_WORN := 50
const TUFTED := 51
const QUILT := 52
const CARDBOARD := 53
const CARTON := 54
const BOOKS := 55
const PAPERBACKS := 56
const CASES := 57
const PANTRY := 58
const FOLDED := 59
const STOVETOP := 60
const GLASS_TOP := 61
const CONTROLS := 62
const CLOCK := 63
const LANDSCAPE := 64
const LIGHTHOUSE := 65
const ABSTRACT := 66
const FAMILY := 67
const DRAWING := 68
const MAP := 69
const COUNT := 70


## A colour with a furniture texture.
static func of(skin: int, color: Color) -> Color:
	return Color(color, skin / 255.0)
