class_name WeedSkins
extends RefCounted
## Layers of the weed shops' own sheet of prints. Written by tools/make_weed_textures.py: don't edit.

const BZ_FACE := 0
const BZ_NAME_A := 1
const BZ_NAME_B := 2
const BZ_NAME_C := 3
const BZ_STACK := 4
const BZ_MENU_A := 5
const BZ_MENU_B := 6
const BZ_MENU_C := 7
const BZ_BOARD := 8
const BZ_POSTER_A := 9
const BZ_POSTER_B := 10
const BZ_POSTER_C := 11
const BZ_NEON := 12
const BZ_MURAL := 13
const BZ_BAG := 14
const BZ_HOURS := 15
const BZ_WINDOW := 16
const BZ_KIOSK := 17
const PX_FACE := 18
const PX_NAME_A := 19
const PX_NAME_B := 20
const PX_NAME_C := 21
const PX_STACK := 22
const PX_MENU_A := 23
const PX_MENU_B := 24
const PX_MENU_C := 25
const PX_BOARD := 26
const PX_POSTER_A := 27
const PX_POSTER_B := 28
const PX_POSTER_C := 29
const PX_NEON := 30
const PX_MURAL := 31
const PX_BAG := 32
const PX_HOURS := 33
const PX_WINDOW := 34
const PX_KIOSK := 35
const BZ_DEPT_A := 36
const BZ_DEPT_B := 37
const BZ_DEPT_C := 38
const PX_DEPT_A := 39
const PX_DEPT_B := 40
const PX_DEPT_C := 41
const STAFF := 42
const KEEP_OUT := 43
const JARS_A := 44
const JARS_B := 45
const JARS_TOP := 46
const BUDS := 47
const LEAVES := 48
const COLA := 49
const DRYING := 50
const SOIL := 51
const G_FLOWER := 52
const G_EDIBLE := 53
const G_PREROLL := 54
const G_VAPE := 55
const G_WAX := 56
const G_DRINK := 57
const G_GEAR := 58
const G_FEED := 59
const SHIRTS := 60
const TILL := 61
const ATM := 62
const LICENSE := 63
const SCALE := 64
const TRAY := 65
const CARDS := 66
const GLOW_PINK := 67
const GLOW_GREEN := 68
const GLOW_FIRE := 69
const COUNT := 70


## A colour that shows this print. An alpha of 1 stands for this sheet; the furniture's own layers
## (Skins) all have less. The quarter keeps the number through the rounding to 8 bits.
static func of(layer: int, bright := 1.0) -> Color:
	return Color((layer + 0.25) / 255.0, bright, 0.0, 1.0)
