class_name BuildingFinish
extends RefCounted
## What a building is made of on the outside: layers of the Surfaces pool, tinted. The kind of
## building sets what is likely; the neighbourhood (250 m blocks) leans towards its own mix, so
## that a street looks like it was built in one go; the building's own number does the rest.

const S = preload("res://scripts/surfaces.gd")

const SIDING := [Color(0.90, 0.89, 0.85), Color(0.93, 0.92, 0.88), Color(0.85, 0.82, 0.74), Color(0.80, 0.77, 0.68),
	Color(0.76, 0.70, 0.58), Color(0.66, 0.72, 0.78), Color(0.55, 0.62, 0.69), Color(0.42, 0.50, 0.58),
	Color(0.62, 0.66, 0.62), Color(0.53, 0.58, 0.50), Color(0.44, 0.49, 0.42), Color(0.84, 0.80, 0.64),
	Color(0.88, 0.82, 0.60), Color(0.72, 0.62, 0.50), Color(0.58, 0.48, 0.39), Color(0.44, 0.36, 0.31),
	Color(0.70, 0.70, 0.69), Color(0.56, 0.57, 0.58), Color(0.38, 0.40, 0.42), Color(0.60, 0.34, 0.29),
	Color(0.50, 0.24, 0.22), Color(0.70, 0.76, 0.72), Color(0.78, 0.68, 0.64), Color(0.29, 0.33, 0.37)]
const BRICKS := [Color(0.55, 0.30, 0.24), Color(0.62, 0.38, 0.28), Color(0.50, 0.26, 0.22), Color(0.58, 0.35, 0.30),
	Color(0.44, 0.26, 0.22), Color(0.66, 0.44, 0.32), Color(0.70, 0.60, 0.46), Color(0.74, 0.66, 0.52),
	Color(0.58, 0.54, 0.50), Color(0.48, 0.38, 0.32), Color(0.64, 0.50, 0.40), Color(0.40, 0.34, 0.32)]
const PAINTED := [Color(0.88, 0.87, 0.83), Color(0.78, 0.74, 0.64), Color(0.60, 0.64, 0.64), Color(0.38, 0.42, 0.46),
	Color(0.70, 0.36, 0.30), Color(0.52, 0.62, 0.66), Color(0.80, 0.68, 0.46), Color(0.46, 0.54, 0.46), Color(0.30, 0.31, 0.33)]
const STUCCO := [Color(0.88, 0.85, 0.77), Color(0.82, 0.75, 0.62), Color(0.76, 0.66, 0.54), Color(0.80, 0.79, 0.75),
	Color(0.70, 0.68, 0.62), Color(0.84, 0.74, 0.62), Color(0.62, 0.62, 0.60), Color(0.72, 0.58, 0.48)]
const STONE := [Color(0.72, 0.66, 0.56), Color(0.66, 0.62, 0.56), Color(0.60, 0.58, 0.55), Color(0.76, 0.72, 0.64),
	Color(0.58, 0.50, 0.42), Color(0.50, 0.49, 0.48)]
const GRANITE := [Color(0.46, 0.44, 0.43), Color(0.58, 0.48, 0.44), Color(0.30, 0.30, 0.31), Color(0.62, 0.60, 0.58)]
const CONCRETE := [Color(0.66, 0.65, 0.62), Color(0.74, 0.72, 0.67), Color(0.58, 0.57, 0.55), Color(0.70, 0.64, 0.56)]
const METAL := [Color(0.76, 0.77, 0.77), Color(0.84, 0.82, 0.76), Color(0.60, 0.64, 0.68), Color(0.70, 0.66, 0.56),
	Color(0.36, 0.44, 0.54), Color(0.34, 0.45, 0.38), Color(0.54, 0.26, 0.22), Color(0.44, 0.45, 0.46), Color(0.52, 0.46, 0.38),
	Color(0.90, 0.90, 0.88)]
const PANELS := [Color(0.78, 0.79, 0.80), Color(0.60, 0.62, 0.64), Color(0.36, 0.38, 0.40), Color(0.72, 0.66, 0.58),
	Color(0.44, 0.52, 0.58), Color(0.86, 0.86, 0.84), Color(0.52, 0.42, 0.36)]
const BARN := [Color(0.55, 0.18, 0.14), Color(0.48, 0.17, 0.14), Color(0.60, 0.24, 0.18), Color(0.86, 0.85, 0.80),
	Color(0.52, 0.47, 0.42), Color(0.42, 0.35, 0.29), Color(0.34, 0.42, 0.36)]
const SHINGLES := [Color(0.36, 0.35, 0.35), Color(0.29, 0.29, 0.31), Color(0.42, 0.34, 0.30), Color(0.48, 0.40, 0.33),
	Color(0.34, 0.36, 0.38), Color(0.24, 0.24, 0.25), Color(0.50, 0.48, 0.45), Color(0.38, 0.30, 0.26), Color(0.33, 0.38, 0.35),
	Color(0.46, 0.31, 0.27), Color(0.40, 0.42, 0.46)]
const ROOF_METAL := [Color(0.48, 0.50, 0.52), Color(0.26, 0.36, 0.30), Color(0.44, 0.20, 0.17), Color(0.30, 0.31, 0.33),
	Color(0.62, 0.63, 0.63), Color(0.26, 0.34, 0.44), Color(0.40, 0.33, 0.28)]

const CEDAR := [Color(0.62, 0.43, 0.27), Color(0.55, 0.37, 0.24), Color(0.68, 0.50, 0.33), Color(0.55, 0.52, 0.48), Color(0.44, 0.31, 0.23)]

const LAPS := [S.LAP_WIDE, S.LAP_NARROW, S.LAP_DUTCH, S.LAP_WIDE, S.LAP_BEADED, S.LAP_ALUMINUM]
const WORN_SIDING := [S.LAP_PEELING, S.WAVY_SHINGLE, S.INSULBRICK, S.LAP_ALUMINUM, S.LAP_PEELING, S.WAVY_SHINGLE]
const WOOD_WALLS := [S.LAP_CEDAR, S.CEDAR_BOARDS, S.SHAKES_STAGGER, S.WOOD_SLATS, S.WOOD_CLADDING]
const HOUSE_BRICK := [S.BRICK, S.BRICK_BLEND, S.BRICK_OLD, S.BRICK_COMMON, S.BRICK_FLEMISH, S.BRICK_IRONSPOT, S.BRICK, S.BRICK_BLEND,
	S.BRICK_ENGLISH, S.BRICK_TUMBLED, S.BRICK_TUMBLED, S.BRICK_NORMAN, S.BRICK_LIME]
const CITY_BRICK := [S.BRICK, S.BRICK_BLEND, S.BRICK_OLD, S.BRICK_COMMON, S.BRICK_FLEMISH, S.BRICK_ROMAN, S.BRICK_IRONSPOT,
	S.BRICK_STACK, S.BRICK_PAINTED, S.BRICK_ENGLISH, S.BRICK_BANDED, S.BRICK_SOOT, S.BRICK_LIME, S.BRICK_NORMAN, S.BRICK_PEELING]
const OLD_BRICK := [S.BRICK_OLD, S.BRICK_COMMON, S.BRICK_SOOT, S.BRICK_LIME, S.BRICK_PEELING, S.BRICK_PAINTED, S.BRICK]
const CUT_STONE := [S.ASHLAR, S.ASHLAR_RANDOM, S.SANDSTONE, S.RUSTICATED, S.TRAVERTINE]
const RUBBLE := [S.FIELDSTONE, S.COBBLE, S.LEDGESTONE, S.BOULDERS, S.COBBLE_ROWS, S.FLAGSTONE]
const PLASTERS := [S.STUCCO, S.STUCCO_ROUGH, S.STUCCO_SWIRL, S.STUCCO_STAINED, S.PEBBLE_DASH]
const BLOCKS := [S.CMU, S.CMU_SPLIT, S.CMU_PAINTED, S.CMU_FLUTED, S.CMU_STACK]
const RAW_CONCRETE := [S.CONCRETE_PANEL, S.CONCRETE_BOARDS, S.AGGREGATE, S.CONCRETE_RIBBED]
const PITCHED := [S.SHINGLE_TAB, S.SHINGLE_ARCH, S.SHINGLE_ARCH, S.SHINGLE_BLEND]
const DETACHED := ["", "house", "detached", "residential", "semidetached_house", "bungalow", "cabin", "farm", "terrace"]

var rng := RandomNumberGenerator.new()


## {"wall", "roof", "gable": colours with a layer, "base": the same for the lowest `base_h`
## meters of the walls (0: none, -1: the whole street level)}.
static func of(b: Dictionary, kind: String, height: float, tile_i: int, tile_j: int) -> Dictionary:
	return BuildingFinish.new()._make(b, kind, height, tile_i, tile_j)


func pick(a: Array) -> Variant:
	return a[rng.randi() % a.size()]


## A random material of a list in a random colour of another.
func _any(layers: Array, colors: Array) -> Color:
	return S.tint(pick(layers), pick(colors))


func _make(b: Dictionary, kind: String, height: float, tile_i: int, tile_j: int) -> Dictionary:
	var cls: String = b.c
	var u: float = b.o[0]
	var v: float = b.o[1]
	rng.seed = hash(Vector2i(tile_i * 4 + int(u / 250.0), tile_j * 4 + int(v / 250.0)))
	var old := rng.randf()          # of the neighbourhood: more brick, stone and slate towards 1
	rng.seed = hash(str(u) + str(v) + cls)
	var f := {"wall": Color(), "gable": null, "base": Color(), "base_h": 0.0}
	if b.has("mh"):
		return TrailerParks.finish(b)
	var pitched: bool = b.has("g")
	f["roof"] = _roof(kind, pitched, old)
	if Hospital.is_wing(b):
		var look := Hospital.look(b)
		f.wall = S.tint(look[0][0], look[0][1])
		_base(f, look[1][0], look[1][1], look[2])
		f.roof = S.tint(S.TPO, Color(0.70, 0.70, 0.68)) if b.hosp.h.i % 3 != 0 else S.tint(S.GRAVEL, Color(0.47, 0.45, 0.41))
		if pitched:
			f.roof = Military.roof(b) if b.hosp.h.set == Military.SET else Airports.roof(b) if b.hosp.h.set == Airports.SET else Hotels.roof(b) if b.hosp.h.set != Firehouse.SET else Firehouse.roof(b)
		f.gable = f.wall
		return f
	match kind:
		"house":
			_house(f, cls, height, old)
		"garage", "shed":
			_outbuilding(f, kind)
		"apartment", "hotel":
			if b.has("apt") and b.apt.own:
				Apartments.finish(f, b.apt, pitched)
			else:
				_flats(f, height, old)
		"barn":
			f.wall = S.tint(pick([S.BARN_BOARD, S.BARN_BOARD, S.BARN_BOARD, S.BOARD_BATTEN, S.CEDAR_BOARDS]), pick(BARN))
			if rng.randf() < 0.55:
				_base(f, pick(RUBBLE), pick(STONE), 0.8)
		"silo":
			f.wall = _any([S.GALVANIZED, S.CORRUGATED, S.CONCRETE_OLD, S.CMU, S.CORRUGATED_RUST], METAL)
		"warehouse", "auto_service", "fire_station":
			_shed_hall(f, kind)
		"skywalk":
			f.wall = S.tint(S.METAL_PANEL, pick(PANELS))
		"greenhouse":
			f.wall = S.tint(S.METAL_PANEL, Color(0.80, 0.88, 0.88))
		"church":
			_church(f, old)
		"school":
			f.wall = _any(CITY_BRICK, BRICKS) if rng.randf() < 0.8 else _any([S.CONCRETE_PANEL, S.CMU_SPLIT, S.METAL_PANEL, S.CONCRETE_RIBBED, S.FIBER_CEMENT, S.CMU_FLUTED], CONCRETE)
			if rng.randf() < 0.5:
				_base(f, pick([S.CMU_SPLIT, S.CMU_FLUTED, S.BRICK_GLAZED, S.CONCRETE_BOARDS, S.ASHLAR]), pick(CONCRETE), 0.75)
		"hospital", "clinic":
			f.wall = pick([_any([S.CONCRETE_PANEL, S.AGGREGATE, S.METAL_PANEL, S.PORCELAIN, S.STUCCO_JOINTS, S.FIBER_CEMENT, S.TRAVERTINE], [Color(0.88, 0.88, 0.85), Color(0.80, 0.78, 0.72),
				Color(0.70, 0.73, 0.75)]), _any([S.BRICK, S.BRICK_BLEND, S.BRICK_ROMAN, S.BRICK_NORMAN, S.BRICK_STACK], BRICKS)])
			if rng.randf() < 0.45:
				_base(f, pick([S.LEDGESTONE, S.GRANITE, S.CMU_SPLIT, S.BRICK]), pick(STONE), 0.75)
		"weed":
			_weed(f, b.mcf.style, b.mcf.get("tall", false))
		"gunpawn":
			_gun_pawn(f, int(b.mcf.style) - GunPawn.FIRST, b.mcf.get("tall", false))
		"dealer":
			_dealer(f, b.mcf)
		"mcfatface":
			_burgers(f, b.mcf.style + int({McFatface.CLOWN: 4, McFatface.TACO: 8, McFatface.QUEEN: 12}.get(int(b.mcf.brand), 0)), b.mcf.get("tall", false))
		"mechanic":
			_mechanic(f, b.get("vv", {}), height)
		"stadium":
			f.merge(Stadium.finish(b.stadium), true)
		"storage":
			f.merge(SelfStorage.finish(b), true)
		"mall":
			f.merge(Mall.finish(b.mall, -1), true)
			f.roof = S.tint(S.TPO, Color(0.70, 0.70, 0.67))
		"allmart":
			f.roof = S.tint(S.TPO, Color(0.72, 0.72, 0.70))
			match int(b.amt.style):
				AllMart.GRAY:
					f.wall = S.tint(S.STUCCO_JOINTS, Color(0.62, 0.61, 0.58))
					_base(f, S.CMU_SPLIT, Color(0.44, 0.43, 0.41), 1.1)
				AllMart.BLUE:
					f.wall = S.tint(S.CMU_PAINTED, Color(0.80, 0.81, 0.80))
					_base(f, S.CMU_PAINTED, Color(0.20, 0.32, 0.50), 1.2)
				AllMart.RED_BRICK:
					f.wall = S.tint(S.BRICK, Color(0.56, 0.30, 0.23))
					_base(f, S.CMU_SPLIT, Color(0.62, 0.56, 0.46), 1.2)
				AllMart.STONE:
					f.wall = S.tint(S.CMU_SPLIT, Color(0.74, 0.66, 0.54))
					_base(f, S.LEDGESTONE, Color(0.56, 0.50, 0.42), 1.6)
				AllMart.SB_WHITE:
					f.wall = S.tint(S.METAL_PANEL, Color(0.88, 0.88, 0.86))
					_base(f, S.CMU_SPLIT, Color(0.34, 0.34, 0.36), 0.9)
				AllMart.SB_BRICK:
					f.wall = S.tint(S.BRICK, Color(0.70, 0.56, 0.42))
					_base(f, S.BRICK, Color(0.42, 0.28, 0.22), 1.0)
				AllMart.SB_DARK:
					f.wall = S.tint(S.STUCCO_JOINTS, Color(0.80, 0.78, 0.74))
					_base(f, S.LEDGESTONE, Color(0.40, 0.40, 0.42), 1.1)
				AllMart.WHITE:
					f.wall = S.tint(S.FIBER_CEMENT, Color(0.86, 0.85, 0.80))
					_base(f, S.BRICK, Color(0.44, 0.24, 0.20), 1.8)
				_:
					f.wall = S.tint(S.STUCCO_JOINTS, Color(0.76, 0.68, 0.55))
					_base(f, S.BRICK, Color(0.52, 0.33, 0.26), 1.4)
		"parking":
			f.wall = _any(RAW_CONCRETE + [S.CONCRETE_OLD], CONCRETE)
		_:
			_commercial(f, kind, height, old)
	if b.get("tower", false):              # like the stadium it stands at
		f.merge(Stadium.finish(b.venue), true)
	if f.gable == null:
		f.gable = f.wall
	return f


func _base(f: Dictionary, layer: int, color: Color, h: float) -> void:
	f.base = S.tint(layer, color)
	f.base_h = h


func _roof(kind: String, pitched: bool, old: float) -> Color:
	var r := rng.randf()
	if not pitched:
		if kind == "house" and r < 0.6:
			return _any(PITCHED, SHINGLES)
		if r < 0.25:
			return S.tint(S.TPO, Color(0.66, 0.66, 0.64))
		if r < 0.45:
			return S.tint(S.EPDM, Color(0.28, 0.28, 0.29))
		if r < 0.62:
			return S.tint(S.ROOF_STAINED, pick([Color(0.60, 0.59, 0.56), Color(0.36, 0.36, 0.36)]))
		if r < 0.80:
			return S.tint(S.GRAVEL, pick([Color(0.47, 0.45, 0.41), Color(0.41, 0.40, 0.39)]))
		return S.tint(S.BITUMEN, Color(0.40, 0.40, 0.40))
	match kind:
		"barn", "shed", "silo":
			return pick([_any([S.ROOF_CORRUGATED, S.ROOF_SEAM, S.ROOF_RIB, S.ROOF_RIB], ROOF_METAL), S.tint(S.ROOF_RUST, Color(0.60, 0.55, 0.50)),
				_any([S.SHINGLE_TAB, S.SHINGLE_MOSS, S.SHINGLE_WORN], SHINGLES)])
		"warehouse", "auto_service", "fire_station":
			return _any([S.ROOF_SEAM, S.ROOF_CORRUGATED, S.ROOF_RIB], ROOF_METAL)
		"church":
			if r < 0.08:
				return S.tint(S.ROOF_COPPER, Color(0.5, 0.5, 0.5))
			if r < 0.4:
				return S.tint(pick([S.SLATE, S.SLATE_MIXED]), pick([Color(0.40, 0.42, 0.45), Color(0.36, 0.38, 0.38)]))
	if r < 0.06:
		return S.tint(S.ROOF_SHAKE, pick([Color(0.52, 0.44, 0.36), Color(0.48, 0.45, 0.41)]))
	if r < 0.13:
		return _any([S.ROOF_SEAM, S.ROOF_CORRUGATED, S.ROOF_RIB], ROOF_METAL)
	if r < 0.13 + 0.16 * old * old:
		return S.tint(pick([S.SLATE, S.SLATE_MIXED]), pick([Color(0.40, 0.42, 0.45), Color(0.42, 0.40, 0.42), Color(0.36, 0.40, 0.38)]))
	if r > 0.985:
		return S.tint(S.CLAY_TILE, Color(0.62, 0.36, 0.25))
	if r > 0.90:
		return S.tint(pick([S.SHINGLE_MOSS, S.SHINGLE_WORN]), pick(SHINGLES))
	return _any(PITCHED, SHINGLES)


func _house(f: Dictionary, cls: String, height: float, old: float) -> void:
	var brick := 0.10 + 0.42 * old
	var r := rng.randf()
	if cls == "cabin" and r < 0.75:
		f.wall = S.tint(pick([S.LOGS, S.LOGS, S.HEWN_LOGS]), pick([Color(0.55, 0.38, 0.24), Color(0.46, 0.31, 0.21), Color(0.62, 0.46, 0.30)]))
		if rng.randf() < 0.5:
			_base(f, pick(RUBBLE), pick(STONE), 0.6)
	elif r < brick:
		f.wall = _any(HOUSE_BRICK, BRICKS)
		var g := rng.randf()
		if g < 0.45:
			f.gable = _any([S.LAP_NARROW, S.SHAKES, S.FISH_SCALE, S.BOARD_BATTEN, S.STUCCO], SIDING) if g < 0.36 else S.tint(S.HALF_TIMBER, pick(STUCCO))
		if height > 5.0 and rng.randf() < 0.35:       # brick below, siding above
			f.base = f.wall
			f.base_h = -1.0
			f.wall = _any(LAPS + [S.STUCCO], SIDING)
	else:
		r = rng.randf()
		if r < 0.08 + 0.10 * old:                      # siding from before the war, or never repainted
			f.wall = _any(WORN_SIDING, SIDING)
			if roundi(f.wall.a * 255.0) == S.INSULBRICK:
				f.wall = S.tint(S.INSULBRICK, pick(BRICKS))
		elif r < 0.55:
			f.wall = _any(LAPS, SIDING)
		elif r < 0.62:
			f.wall = _any(WOOD_WALLS, CEDAR)
		elif r < 0.70:
			f.wall = _any([S.BOARD_BATTEN, S.GROOVE_PANEL], SIDING)
		elif r < 0.79:
			f.wall = S.tint(pick([S.SHAKES, S.SHAKES_STAGGER]), pick(CEDAR + SIDING))
		elif r < 0.86:
			f.wall = _any(PLASTERS + [S.STUCCO_CRACKED], STUCCO)
			if rng.randf() < 0.25:
				f.gable = S.tint(S.HALF_TIMBER, f.wall)
		elif r < 0.90:
			f.wall = _any([S.BRICK_PAINTED, S.BRICK_WHITEWASH, S.BRICK_PEELING], PAINTED)
		elif r < 0.93:
			f.wall = _any(RUBBLE + [S.ASHLAR_RANDOM], STONE)
		elif r < 0.95:
			f.wall = S.tint(S.LOGS, Color(0.52, 0.36, 0.23))
		else:
			f.wall = _any([S.SHIPLAP], SIDING)
		var layer := roundi((f.wall as Color).a * 255.0)
		if layer <= S.SIDING_LAST and layer != S.LOGS and layer != S.INSULBRICK:
			var g := rng.randf()
			if g < 0.14:
				_base(f, pick(HOUSE_BRICK), pick(BRICKS), 0.75)
			elif g < 0.26:
				_base(f, pick(RUBBLE + [S.ASHLAR_RANDOM]), pick(STONE), 0.75)
			elif g < 0.40 and height > 5.0:
				_base(f, pick(HOUSE_BRICK + [S.LEDGESTONE]), pick(BRICKS), -1.0)
			g = rng.randf()
			if g < 0.16:
				f.gable = S.tint(pick([S.SHAKES, S.FISH_SCALE, S.BOARD_BATTEN]), f.wall)
			elif g < 0.26:
				f.gable = _any([S.SHAKES, S.FISH_SCALE, S.BOARD_BATTEN, S.LAP_NARROW], SIDING)


func _outbuilding(f: Dictionary, kind: String) -> void:
	var r := rng.randf()
	if r < 0.52:
		f.wall = _any(LAPS, SIDING)
	elif r < 0.66:
		f.wall = _any(HOUSE_BRICK, BRICKS)
	elif r < 0.76:
		f.wall = _any([S.GROOVE_PANEL, S.BOARD_BATTEN], SIDING)
	elif r < 0.86:
		f.wall = _any([S.CMU, S.CMU_PAINTED, S.STUCCO], PAINTED)
	elif r < 0.93 or kind == "garage":
		f.wall = _any([S.BOX_RIB, S.CORRUGATED], METAL)
	else:
		f.wall = _any([S.BARN_BOARD, S.CORRUGATED_RUST, S.CEDAR_BOARDS, S.LAP_PEELING], BARN)


func _flats(f: Dictionary, height: float, old: float) -> void:
	var r := rng.randf()
	if height > 24.0:
		f.wall = pick([_any(CITY_BRICK, BRICKS), _any(RAW_CONCRETE, CONCRETE),
			_any([S.METAL_PANEL, S.SPANDREL, S.FIBER_CEMENT], PANELS), _any([S.STUCCO_JOINTS], STUCCO)])
		_base(f, pick([S.GRANITE, S.RUSTICATED, S.CONCRETE_BOARDS, S.BRICK_IRONSPOT]), pick(GRANITE), -1.0)
	elif r < 0.45 + 0.35 * old:
		f.wall = _any(CITY_BRICK, BRICKS)
		var g := rng.randf()
		if g < 0.25:
			_base(f, pick(CUT_STONE), pick(STONE), -1.0)
		elif g < 0.45:
			f.base = f.wall
			f.base_h = -1.0
			f.wall = _any(LAPS + [S.STUCCO_JOINTS, S.METAL_PANEL], SIDING)
	else:
		f.wall = pick([_any(LAPS, SIDING), _any([S.STUCCO_JOINTS, S.STUCCO], STUCCO), _any([S.BOARD_BATTEN, S.SHAKES], SIDING),
			_any([S.METAL_PANEL, S.BOX_RIB, S.FIBER_CEMENT], PANELS), _any([S.WOOD_CLADDING, S.CEDAR_BOARDS, S.WOOD_SLATS], CEDAR)])
		if rng.randf() < 0.6:
			_base(f, pick([S.BRICK, S.BRICK_BLEND, S.BRICK_NORMAN, S.LEDGESTONE, S.CMU_SPLIT, S.CMU_FLUTED]), pick(BRICKS), -1.0)


## Vulvalean: tidy, white and gray with a navy foot. The Family Steal Mechanic: whatever was cheap.
func _mechanic(f: Dictionary, vv: Dictionary, height: float) -> void:
	var look: int = int(vv.get("seed", rng.randi())) / 3
	if height > Vulvalean.TALL:
		_commercial(f, "office", height, 0.5)
		return
	if int(vv.get("brand", 0)) == 0:
		match look % 5:
			0, 1:
				f.wall = S.tint(S.CMU_PAINTED, Color(0.86, 0.87, 0.87))
				_base(f, S.CMU_PAINTED, Color(0.14, 0.23, 0.42), 1.0)
			2:
				f.wall = S.tint(S.BOX_RIB, Color(0.82, 0.83, 0.84))
				_base(f, S.CMU_SPLIT, Color(0.42, 0.44, 0.48), 1.0)
			3:
				f.wall = S.tint(S.BRICK, Color(0.60, 0.48, 0.38))
				_base(f, S.CMU_SPLIT, Color(0.40, 0.42, 0.46), 0.8)
			_:
				f.wall = S.tint(S.STUCCO_JOINTS, Color(0.80, 0.80, 0.78))
				_base(f, S.CMU_PAINTED, Color(0.14, 0.23, 0.42), 1.1)
		return
	match look % 6:
		0, 1:
			f.wall = S.tint(S.CMU_PAINTED, Color(0.86, 0.80, 0.66))
			_base(f, S.CMU_PAINTED, Color(0.12, 0.40, 0.41), 1.2)
		2:
			f.wall = S.tint(S.BRICK_OLD, Color(0.56, 0.32, 0.25))
		3:
			f.wall = S.tint(S.CORRUGATED, Color(0.62, 0.63, 0.62))
			_base(f, S.CMU, Color(0.62, 0.60, 0.55), 1.0)
		4:
			f.wall = S.tint(S.BRICK_PEELING, Color(0.74, 0.68, 0.56))
		_:
			f.wall = S.tint(S.CMU_PAINTED, Color(0.36, 0.52, 0.52))
			_base(f, S.CMU, Color(0.50, 0.49, 0.46), 0.8)


func _shed_hall(f: Dictionary, kind: String) -> void:
	var r := rng.randf()
	if kind == "fire_station" and r < 0.75:
		f.wall = _any(CITY_BRICK, BRICKS)
	elif r < 0.50:
		f.wall = _any([S.BOX_RIB, S.CORRUGATED, S.STANDING_SEAM], METAL)
		var g := rng.randf()
		if g < 0.40:
			_base(f, pick(BLOCKS + [S.BRICK, S.CONCRETE_OLD]), pick(CONCRETE + BRICKS), 1.0)
	elif r < 0.68:
		f.wall = _any(BLOCKS, CONCRETE + PAINTED)
	elif r < 0.80:
		f.wall = _any(RAW_CONCRETE + [S.CONCRETE_OLD], CONCRETE)
	elif r < 0.94:
		f.wall = _any(OLD_BRICK, BRICKS)
	else:
		f.wall = _any([S.GALVANIZED, S.CORRUGATED_RUST], METAL)


func _church(f: Dictionary, old: float) -> void:
	var r := rng.randf()
	if r < 0.45:
		f.wall = _any(CITY_BRICK, BRICKS)
	elif r < 0.60 + 0.15 * old:
		f.wall = _any(CUT_STONE + RUBBLE, STONE)
	elif r < 0.90:
		f.wall = S.tint(pick([S.LAP_NARROW, S.LAP_WIDE, S.BOARD_BATTEN]), pick([Color(0.93, 0.92, 0.89), Color(0.90, 0.88, 0.80), Color(0.86, 0.87, 0.88)]))
		if rng.randf() < 0.5:
			f.gable = S.tint(S.FISH_SCALE, f.wall)
	else:
		f.wall = _any([S.STUCCO, S.STUCCO_JOINTS], STUCCO)
	if rng.randf() < 0.5:
		_base(f, pick([S.RUSTICATED, S.FIELDSTONE, S.ASHLAR]), pick(STONE), 0.9)


func _commercial(f: Dictionary, kind: String, height: float, old: float) -> void:
	var r := rng.randf()
	if height > 24.0:
		# Towers: stone and brick from the twenties, concrete from the sixties, metal and glass.
		if r < 0.25 + 0.2 * old:
			f.wall = _any([S.TERRACOTTA, S.SANDSTONE, S.ASHLAR, S.BRICK_ROMAN, S.BRICK, S.BRICK_BLEND, S.TRAVERTINE], STONE + BRICKS)
		elif r < 0.62:
			f.wall = _any(RAW_CONCRETE + [S.GRANITE, S.MARBLE_SLAB], CONCRETE + GRANITE)
		else:
			f.wall = _any([S.METAL_PANEL, S.SPANDREL, S.PORCELAIN, S.STANDING_SEAM, S.FIBER_CEMENT], PANELS)
		_base(f, pick([S.GRANITE, S.RUSTICATED, S.SANDSTONE, S.MARBLE_SLAB, S.TERRACOTTA]), pick(GRANITE), -1.0)
		return
	if kind in ["bank", "museum", "library", "government", "police"] and r < 0.5:
		f.wall = _any(CUT_STONE + [S.GRANITE, S.TERRACOTTA, S.MARBLE_SLAB], STONE)
		_base(f, S.RUSTICATED if rng.randf() < 0.5 else S.GRANITE, pick(GRANITE), 0.9)
		return
	if r < 0.46 + 0.22 * old:
		f.wall = _any(CITY_BRICK, BRICKS)
		if roundi((f.wall as Color).a * 255.0) in [S.BRICK_PAINTED, S.BRICK_PEELING]:
			f.wall = _any([S.BRICK_PAINTED, S.BRICK_WHITEWASH, S.BRICK_PEELING], PAINTED)
	elif r < 0.70:
		f.wall = _any(PLASTERS + [S.STUCCO_JOINTS, S.STUCCO_JOINTS], STUCCO)
	elif r < 0.79:
		f.wall = _any(BLOCKS + RAW_CONCRETE, CONCRETE + PAINTED)
	elif r < 0.88:
		f.wall = _any([S.METAL_PANEL, S.PORCELAIN, S.BOX_RIB, S.CORRUGATED, S.TERRACOTTA, S.FIBER_CEMENT, S.METAL_DIAMOND], PANELS)
	elif r < 0.93:
		f.wall = pick([_any(WOOD_WALLS, CEDAR), S.tint(S.CORTEN, Color(0.5, 0.5, 0.5))])
	else:
		f.wall = _any(CUT_STONE + [S.LEDGESTONE, S.SHIPLAP, S.BOARD_BATTEN], STONE + SIDING)
	var g := rng.randf()
	if g < 0.35:
		_base(f, pick([S.GRANITE, S.LEDGESTONE, S.CMU_SPLIT, S.BRICK_IRONSPOT, S.TILE_SQUARE, S.CONCRETE_BOARDS, S.BOULDERS, S.CMU_FLUTED, S.TRAVERTINE]),
			pick(GRANITE + STONE), 0.7)
	elif g < 0.65 and height > 5.5:
		_base(f, pick([S.GRANITE, S.SANDSTONE, S.RUSTICATED, S.BRICK_GLAZED, S.TERRACOTTA, S.BRICK_PAINTED, S.PORCELAIN, S.GROOVE_PANEL,
			S.METAL_PANEL, S.MARBLE_SLAB, S.TRAVERTINE, S.GLASS_BLOCK, S.WOOD_CLADDING]), pick(PAINTED + STONE + GRANITE), -1.0)


## A McFatface (see McFatExterior for what is on its walls).
func _burgers(f: Dictionary, style: int, tall: bool) -> void:
	f.roof = S.tint(S.TPO, Color(0.66, 0.66, 0.64))
	match style:
		McFatface.MANSARD:
			f.wall = S.tint(pick([S.BRICK, S.BRICK_BLEND]), pick([Color(0.56, 0.31, 0.24), Color(0.50, 0.34, 0.26), Color(0.66, 0.50, 0.38)]))
		McFatface.MODERN:
			f.wall = S.tint(S.FIBER_CEMENT, pick([Color(0.42, 0.42, 0.42), Color(0.52, 0.50, 0.47), Color(0.34, 0.34, 0.35)]))
			_base(f, S.LEDGESTONE, Color(0.56, 0.52, 0.47), 0.4)
		McFatface.RETRO:
			f.wall = S.tint(S.PORCELAIN, Color(0.92, 0.91, 0.88))
		# Clown Bitch, see ClownExterior.
		4 + ClownExterior.BIG_TOP:
			f.wall = S.tint(S.CMU_PAINTED, pick([Color(0.93, 0.89, 0.81), Color(0.94, 0.80, 0.84)]))
			_base(f, S.CMU_PAINTED, pick([Color(0.16, 0.50, 0.50), Color(0.74, 0.22, 0.42)]), 0.9)
		4 + ClownExterior.MODERN:
			f.wall = S.tint(S.FIBER_CEMENT, pick([Color(0.30, 0.22, 0.33), Color(0.62, 0.60, 0.60), Color(0.42, 0.36, 0.43)]))
			_base(f, S.LEDGESTONE, Color(0.52, 0.50, 0.50), 0.4)
		4 + ClownExterior.HARLEQUIN:
			f.wall = S.tint(S.STUCCO_JOINTS, pick([Color(0.95, 0.93, 0.89), Color(0.80, 0.90, 0.88)]))
		4 + ClownExterior.PLAYHOUSE:
			f.wall = S.tint(pick([S.BRICK, S.BRICK_BLEND]), pick([Color(0.58, 0.34, 0.27), Color(0.68, 0.52, 0.42), Color(0.50, 0.33, 0.30)]))
		# Taco Shell, see TacoExterior.
		8 + TacoExterior.MISSION:
			f.wall = S.tint(S.STUCCO_JOINTS, pick([Color(0.88, 0.75, 0.56), Color(0.84, 0.66, 0.48), Color(0.91, 0.82, 0.66)]))
			_base(f, S.BRICK, Color(0.60, 0.36, 0.27), 0.5)
		8 + TacoExterior.SHACK:
			f.wall = S.tint(pick([S.BOX_RIB, S.BOARD_BATTEN]), pick([Color(0.62, 0.63, 0.58), Color(0.58, 0.50, 0.40), Color(0.52, 0.62, 0.40)]))
			_base(f, S.CMU_SPLIT, Color(0.54, 0.52, 0.48), 0.8)
		8 + TacoExterior.STAND:
			f.wall = S.tint(S.CMU_PAINTED, pick([Color(0.95, 0.88, 0.72), Color(0.95, 0.80, 0.46)]))
			_base(f, S.CMU_PAINTED, pick([Color(0.46, 0.62, 0.20), Color(0.66, 0.24, 0.15)]), 1.0)
		8 + TacoExterior.CHEAP_BOX:
			f.wall = S.tint(S.FIBER_CEMENT, pick([Color(0.40, 0.37, 0.34), Color(0.50, 0.46, 0.41), Color(0.33, 0.32, 0.31)]))
			_base(f, S.FIBER_CEMENT, Color(0.44, 0.58, 0.20), 0.4)
		# Burger Queen, see QueenExterior.
		12 + QueenExterior.CASTLE:
			f.wall = S.tint(pick([S.ASHLAR, S.LEDGESTONE]), pick([Color(0.70, 0.67, 0.66), Color(0.74, 0.70, 0.64), Color(0.62, 0.58, 0.64)]))
			_base(f, S.FIELDSTONE, Color(0.54, 0.51, 0.52), 0.8)
		12 + QueenExterior.PALACE:
			f.wall = S.tint(S.STUCCO_JOINTS, pick([Color(0.96, 0.92, 0.86), Color(0.96, 0.84, 0.84), Color(0.90, 0.86, 0.94)]))
			_base(f, S.ASHLAR, Color(0.88, 0.85, 0.80), 0.7)
		12 + QueenExterior.THEATER:
			f.wall = S.tint(pick([S.BRICK, S.BRICK_GLAZED]), pick([Color(0.50, 0.17, 0.19), Color(0.42, 0.20, 0.36), Color(0.84, 0.72, 0.54)]))
			_base(f, S.PORCELAIN, Color(0.22, 0.13, 0.22), 0.9)
		12 + QueenExterior.LIPSTICK:
			f.wall = S.tint(S.FIBER_CEMENT, pick([Color(0.38, 0.22, 0.42), Color(0.32, 0.21, 0.31), Color(0.62, 0.36, 0.48)]))
			_base(f, S.PORCELAIN, Color(0.26, 0.15, 0.28), 0.4)
		_:
			f.wall = S.tint(S.STUCCO_JOINTS, pick([Color(0.86, 0.78, 0.62), Color(0.80, 0.70, 0.56), Color(0.88, 0.86, 0.80)]))
			_base(f, S.BRICK, pick([Color(0.56, 0.31, 0.24), Color(0.62, 0.40, 0.30)]), 1.0)
	if tall:
		f.base = f.wall
		f.base_h = -1.0
		f.wall = _any(CITY_BRICK, BRICKS)


## A car dealership (see DealerExterior): smooth and pale where they sell new cars, whatever was cheap where they don't.
func _dealer(f: Dictionary, mcf: Dictionary) -> void:
	var who := int(mcf.brand) - Dealer.FIRST
	var look: int = int(mcf.seed) / 31
	f.roof = S.tint(S.TPO, Color(0.66, 0.66, 0.65))
	if who < Dealer.MAKES:
		f.wall = [S.tint(S.METAL_PANEL, Color(0.84, 0.85, 0.86)), S.tint(S.STUCCO_JOINTS, Color(0.86, 0.85, 0.82)), S.tint(S.CMU_SPLIT, Color(0.72, 0.71, 0.68)), S.tint(S.PORCELAIN, Color(0.88, 0.88, 0.88))][look % 4]
		_base(f, S.CMU_SPLIT, Color(0.44, 0.44, 0.45), 0.7)
	elif who == Dealer.CARMESS:
		f.wall = S.tint([S.BOX_RIB, S.CMU_PAINTED][look % 2], Color(0.86, 0.87, 0.89))
		_base(f, S.CMU_PAINTED, Color(0.12, 0.26, 0.52), 1.1)
	else:
		var tint: Color = [Color(0.90, 0.88, 0.70), Color(0.88, 0.80, 0.66), Color(0.70, 0.78, 0.80)][who - Dealer.LEMON]
		f.wall = S.tint([S.CMU_PAINTED, S.LAP_WIDE, S.LAP_PEELING, S.BOX_RIB][look % 4], tint)
		_base(f, S.CMU_PAINTED, Color(DealerArt.first(who).lerp(Color(0.4, 0.4, 0.4), 0.3), 1.0), 0.9)
	if mcf.tall:
		f.base = f.wall
		f.base_h = -1.0


## A gun store or a pawn shop (see GunPawnExterior for what is on its walls).
func _gun_pawn(f: Dictionary, chain: int, tall: bool) -> void:
	f.roof = S.tint(S.TPO, Color(0.60, 0.60, 0.59))
	match chain:
		GunPawn.BARE_ARMS:
			f.wall = S.tint(pick([S.LOGS, S.LOGS, S.HEWN_LOGS]), pick([Color(0.62, 0.42, 0.26), Color(0.54, 0.36, 0.22), Color(0.70, 0.48, 0.30)]))
			_base(f, S.FIELDSTONE, Color(0.58, 0.55, 0.50), 0.9)
		GunPawn.GRANNY:
			f.wall = S.tint(pick([S.LAP_NARROW, S.LAP_BEADED, S.FISH_SCALE]), pick([Color(0.94, 0.70, 0.78), Color(0.92, 0.62, 0.74), Color(0.88, 0.78, 0.90)]))
			_base(f, S.BRICK_PAINTED, Color(0.95, 0.93, 0.92), 0.6)
		GunPawn.MINT:
			f.wall = S.tint(pick([S.STUCCO_JOINTS, S.LAP_WIDE]), pick([Color(0.64, 0.88, 0.76), Color(0.72, 0.92, 0.82)]))
			_base(f, S.BRICK, Color(0.60, 0.30, 0.26), 0.8)
		GunPawn.COMPENSATOR:
			f.wall = S.tint(pick([S.BOX_RIB, S.METAL_PANEL]), pick([Color(0.16, 0.16, 0.17), Color(0.22, 0.21, 0.21)]))
			_base(f, S.METAL_DIAMOND, Color(0.62, 0.63, 0.65), 0.9)
		GunPawn.PRAWN:
			f.wall = S.tint(pick([S.SHIPLAP, S.LAP_WIDE]), pick([Color(0.44, 0.70, 0.74), Color(0.88, 0.92, 0.92), Color(0.30, 0.58, 0.64)]))
			_base(f, S.COBBLE, Color(0.66, 0.64, 0.60), 0.6)
		GunPawn.DEAD:
			f.wall = S.tint(pick([S.LAP_PEELING, S.BARN_BOARD]), pick([Color(0.42, 0.33, 0.50), Color(0.36, 0.34, 0.42), Color(0.40, 0.42, 0.40)]))
			_base(f, S.ASHLAR_RANDOM, Color(0.42, 0.42, 0.46), 0.8)
		GunPawn.PAWNO:
			f.wall = S.tint(pick([S.BRICK_GLAZED, S.PORCELAIN]), pick([Color(0.20, 0.12, 0.17), Color(0.30, 0.10, 0.20)]))
			_base(f, S.PORCELAIN, Color(0.13, 0.09, 0.12), 0.9)
		_:
			f.wall = S.tint(pick([S.BARN_BOARD, S.BOARD_BATTEN]), pick([Color(0.66, 0.46, 0.30), Color(0.58, 0.42, 0.30), Color(0.72, 0.54, 0.36)]))
			_base(f, S.COBBLE_ROWS, Color(0.60, 0.52, 0.44), 0.4)
	if tall:
		f.base = f.wall
		f.base_h = -1.0
		f.wall = _any(CITY_BRICK, BRICKS)


## A 420 Blaze It or a Pothead Express (see WeedExterior for what is on its walls).
func _weed(f: Dictionary, style: int, tall: bool) -> void:
	f.roof = S.tint(S.TPO, Color(0.60, 0.60, 0.59))
	match style:
		WeedShop.NIGHT:
			f.wall = S.tint(pick([S.STUCCO_JOINTS, S.FIBER_CEMENT]), pick([Color(0.24, 0.17, 0.32), Color(0.20, 0.19, 0.24), Color(0.30, 0.18, 0.36)]))
			_base(f, S.LEDGESTONE, Color(0.36, 0.33, 0.36), 0.6)
		WeedShop.SUNSET:
			f.wall = S.tint(S.BRICK_PAINTED, pick([Color(0.90, 0.56, 0.22), Color(0.94, 0.72, 0.34), Color(0.80, 0.36, 0.24)]))
			_base(f, S.BRICK_PAINTED, pick([Color(0.40, 0.18, 0.44), Color(0.56, 0.18, 0.22)]), 1.0)
		WeedShop.DEPOT:
			f.wall = S.tint(S.BOARD_BATTEN, pick([Color(0.28, 0.44, 0.32), Color(0.84, 0.78, 0.60), Color(0.36, 0.50, 0.40)]))
			_base(f, S.BRICK, Color(0.54, 0.32, 0.25), 0.9)
		_:
			f.wall = S.tint(S.BOX_RIB, pick([Color(0.78, 0.80, 0.80), Color(0.24, 0.42, 0.31)]))
	if tall:
		f.base = f.wall
		f.base_h = -1.0
		f.wall = _any(CITY_BRICK, BRICKS)
