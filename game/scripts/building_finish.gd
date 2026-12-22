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

const LAPS := [S.LAP_WIDE, S.LAP_NARROW, S.LAP_DUTCH]
const HOUSE_BRICK := [S.BRICK, S.BRICK_BLEND, S.BRICK_OLD, S.BRICK_COMMON, S.BRICK_FLEMISH, S.BRICK_IRONSPOT, S.BRICK, S.BRICK_BLEND]
const CITY_BRICK := [S.BRICK, S.BRICK_BLEND, S.BRICK_OLD, S.BRICK_COMMON, S.BRICK_FLEMISH, S.BRICK_ROMAN, S.BRICK_IRONSPOT,
	S.BRICK_STACK, S.BRICK_PAINTED]
const CUT_STONE := [S.ASHLAR, S.ASHLAR_RANDOM, S.SANDSTONE, S.RUSTICATED]
const RUBBLE := [S.FIELDSTONE, S.COBBLE, S.LEDGESTONE]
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
	var pitched: bool = b.has("g")
	f["roof"] = _roof(kind, pitched, old)
	match kind:
		"house":
			_house(f, cls, height, old)
		"garage", "shed":
			_outbuilding(f, kind)
		"apartment", "hotel":
			_flats(f, height, old)
		"barn":
			f.wall = S.tint(S.BARN_BOARD if rng.randf() < 0.7 else S.BOARD_BATTEN, pick(BARN))
			if rng.randf() < 0.55:
				_base(f, pick(RUBBLE), pick(STONE), 0.8)
		"silo":
			f.wall = _any([S.GALVANIZED, S.CORRUGATED, S.CONCRETE_OLD, S.CMU, S.CORRUGATED_RUST], METAL)
		"warehouse", "auto_service", "fire_station":
			_shed_hall(f, kind)
		"greenhouse":
			f.wall = S.tint(S.METAL_PANEL, Color(0.80, 0.88, 0.88))
		"church":
			_church(f, old)
		"school":
			f.wall = _any(CITY_BRICK, BRICKS) if rng.randf() < 0.8 else _any([S.CONCRETE_PANEL, S.CMU_SPLIT, S.METAL_PANEL], CONCRETE)
			if rng.randf() < 0.5:
				_base(f, pick([S.CMU_SPLIT, S.BRICK_GLAZED, S.CONCRETE_BOARDS, S.ASHLAR]), pick(CONCRETE), 0.75)
		"hospital", "clinic":
			f.wall = pick([_any([S.CONCRETE_PANEL, S.AGGREGATE, S.METAL_PANEL, S.PORCELAIN, S.STUCCO_JOINTS], [Color(0.88, 0.88, 0.85), Color(0.80, 0.78, 0.72),
				Color(0.70, 0.73, 0.75)]), _any([S.BRICK, S.BRICK_BLEND, S.BRICK_ROMAN], BRICKS)])
			if rng.randf() < 0.45:
				_base(f, pick([S.LEDGESTONE, S.GRANITE, S.CMU_SPLIT, S.BRICK]), pick(STONE), 0.75)
		"parking":
			f.wall = _any([S.CONCRETE_BOARDS, S.CONCRETE_PANEL, S.CONCRETE_OLD, S.AGGREGATE], CONCRETE)
		_:
			_commercial(f, kind, height, old)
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
			return _any([S.SHINGLE_TAB, S.SHINGLE_ARCH], SHINGLES)
		if r < 0.35:
			return S.tint(S.TPO, Color(0.66, 0.66, 0.64))
		if r < 0.60:
			return S.tint(S.EPDM, Color(0.28, 0.28, 0.29))
		if r < 0.80:
			return S.tint(S.GRAVEL, pick([Color(0.47, 0.45, 0.41), Color(0.41, 0.40, 0.39)]))
		return S.tint(S.BITUMEN, Color(0.40, 0.40, 0.40))
	match kind:
		"barn", "shed", "silo":
			return pick([_any([S.ROOF_CORRUGATED, S.ROOF_SEAM], ROOF_METAL), S.tint(S.ROOF_RUST, Color(0.60, 0.55, 0.50)),
				_any([S.SHINGLE_TAB, S.SHINGLE_MOSS], SHINGLES)])
		"warehouse", "auto_service", "fire_station":
			return _any([S.ROOF_SEAM, S.ROOF_CORRUGATED], ROOF_METAL)
		"church":
			if r < 0.4:
				return S.tint(S.SLATE, pick([Color(0.40, 0.42, 0.45), Color(0.36, 0.38, 0.38)]))
	if r < 0.06:
		return S.tint(S.ROOF_SHAKE, pick([Color(0.52, 0.44, 0.36), Color(0.48, 0.45, 0.41)]))
	if r < 0.13:
		return _any([S.ROOF_SEAM, S.ROOF_CORRUGATED], ROOF_METAL)
	if r < 0.13 + 0.16 * old * old:
		return S.tint(S.SLATE, pick([Color(0.40, 0.42, 0.45), Color(0.42, 0.40, 0.42), Color(0.36, 0.40, 0.38)]))
	if r > 0.985:
		return S.tint(S.CLAY_TILE, Color(0.62, 0.36, 0.25))
	if r > 0.90:
		return S.tint(S.SHINGLE_MOSS, pick(SHINGLES))
	return _any([S.SHINGLE_TAB, S.SHINGLE_ARCH, S.SHINGLE_ARCH], SHINGLES)


func _house(f: Dictionary, cls: String, height: float, old: float) -> void:
	var brick := 0.10 + 0.42 * old
	var r := rng.randf()
	if cls == "cabin" and r < 0.75:
		f.wall = S.tint(S.LOGS, pick([Color(0.55, 0.38, 0.24), Color(0.46, 0.31, 0.21), Color(0.62, 0.46, 0.30)]))
		if rng.randf() < 0.5:
			_base(f, pick(RUBBLE), pick(STONE), 0.6)
	elif r < brick:
		f.wall = _any(HOUSE_BRICK, BRICKS)
		var g := rng.randf()
		if g < 0.45:
			f.gable = _any([S.LAP_NARROW, S.SHAKES, S.FISH_SCALE, S.BOARD_BATTEN, S.STUCCO], SIDING)
		if height > 5.0 and rng.randf() < 0.35:       # brick below, siding above
			f.base = f.wall
			f.base_h = -1.0
			f.wall = _any(LAPS + [S.STUCCO], SIDING)
	else:
		r = rng.randf()
		if r < 0.62:
			f.wall = _any(LAPS, SIDING)
		elif r < 0.70:
			f.wall = _any([S.BOARD_BATTEN, S.GROOVE_PANEL], SIDING)
		elif r < 0.79:
			f.wall = S.tint(S.SHAKES, pick([Color(0.56, 0.44, 0.33), Color(0.52, 0.50, 0.47)] + SIDING))
		elif r < 0.86:
			f.wall = _any([S.STUCCO, S.STUCCO_ROUGH, S.STUCCO_CRACKED], STUCCO)
		elif r < 0.90:
			f.wall = _any([S.BRICK_PAINTED, S.BRICK_WHITEWASH], PAINTED)
		elif r < 0.93:
			f.wall = _any([S.FIELDSTONE, S.LEDGESTONE, S.ASHLAR_RANDOM, S.COBBLE], STONE)
		elif r < 0.95:
			f.wall = S.tint(S.LOGS, Color(0.52, 0.36, 0.23))
		else:
			f.wall = _any([S.SHIPLAP], SIDING)
		var layer := roundi((f.wall as Color).a * 255.0)
		if layer <= S.SIDING_LAST and layer != S.LOGS:
			var g := rng.randf()
			if g < 0.14:
				_base(f, pick(HOUSE_BRICK), pick(BRICKS), 0.75)
			elif g < 0.26:
				_base(f, pick([S.LEDGESTONE, S.FIELDSTONE, S.ASHLAR_RANDOM]), pick(STONE), 0.75)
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
		f.wall = _any([S.CMU, S.STUCCO], PAINTED)
	elif r < 0.93 or kind == "garage":
		f.wall = _any([S.BOX_RIB, S.CORRUGATED], METAL)
	else:
		f.wall = _any([S.BARN_BOARD, S.CORRUGATED_RUST], BARN)


func _flats(f: Dictionary, height: float, old: float) -> void:
	var r := rng.randf()
	if height > 24.0:
		f.wall = pick([_any(CITY_BRICK, BRICKS), _any([S.CONCRETE_PANEL, S.CONCRETE_BOARDS, S.AGGREGATE], CONCRETE),
			_any([S.METAL_PANEL, S.SPANDREL], PANELS), _any([S.STUCCO_JOINTS], STUCCO)])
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
			_any([S.METAL_PANEL, S.BOX_RIB], PANELS)])
		if rng.randf() < 0.6:
			_base(f, pick([S.BRICK, S.BRICK_BLEND, S.LEDGESTONE, S.CMU_SPLIT]), pick(BRICKS), -1.0)


func _shed_hall(f: Dictionary, kind: String) -> void:
	var r := rng.randf()
	if kind == "fire_station" and r < 0.75:
		f.wall = _any(CITY_BRICK, BRICKS)
	elif r < 0.50:
		f.wall = _any([S.BOX_RIB, S.CORRUGATED, S.STANDING_SEAM], METAL)
		var g := rng.randf()
		if g < 0.40:
			_base(f, pick([S.CMU, S.CMU_SPLIT, S.BRICK, S.CONCRETE_OLD]), pick(CONCRETE + BRICKS), 1.0)
	elif r < 0.68:
		f.wall = _any([S.CMU, S.CMU_SPLIT], CONCRETE + PAINTED)
	elif r < 0.80:
		f.wall = _any([S.CONCRETE_PANEL, S.AGGREGATE, S.CONCRETE_OLD], CONCRETE)
	elif r < 0.94:
		f.wall = _any([S.BRICK_OLD, S.BRICK_COMMON, S.BRICK_PAINTED, S.BRICK], BRICKS)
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
			f.wall = _any([S.TERRACOTTA, S.SANDSTONE, S.ASHLAR, S.BRICK_ROMAN, S.BRICK, S.BRICK_BLEND], STONE + BRICKS)
		elif r < 0.62:
			f.wall = _any([S.CONCRETE_PANEL, S.AGGREGATE, S.CONCRETE_BOARDS, S.GRANITE], CONCRETE + GRANITE)
		else:
			f.wall = _any([S.METAL_PANEL, S.SPANDREL, S.PORCELAIN, S.STANDING_SEAM], PANELS)
		_base(f, pick([S.GRANITE, S.RUSTICATED, S.SANDSTONE, S.GRANITE, S.TERRACOTTA]), pick(GRANITE), -1.0)
		return
	if kind in ["bank", "museum", "library", "government", "police"] and r < 0.5:
		f.wall = _any(CUT_STONE + [S.GRANITE, S.TERRACOTTA], STONE)
		_base(f, S.RUSTICATED if rng.randf() < 0.5 else S.GRANITE, pick(GRANITE), 0.9)
		return
	if r < 0.46 + 0.22 * old:
		f.wall = _any(CITY_BRICK, BRICKS)
		if roundi((f.wall as Color).a * 255.0) == S.BRICK_PAINTED:
			f.wall = _any([S.BRICK_PAINTED, S.BRICK_WHITEWASH], PAINTED)
	elif r < 0.70:
		f.wall = _any([S.STUCCO, S.STUCCO_JOINTS, S.STUCCO_ROUGH], STUCCO)
	elif r < 0.80:
		f.wall = _any([S.CMU, S.CMU_SPLIT, S.CONCRETE_PANEL, S.CONCRETE_BOARDS, S.AGGREGATE], CONCRETE + PAINTED)
	elif r < 0.90:
		f.wall = _any([S.METAL_PANEL, S.PORCELAIN, S.BOX_RIB, S.CORRUGATED, S.TERRACOTTA], PANELS)
	else:
		f.wall = _any(CUT_STONE + [S.LEDGESTONE, S.SHIPLAP, S.BOARD_BATTEN], STONE + SIDING)
	var g := rng.randf()
	if g < 0.35:
		_base(f, pick([S.GRANITE, S.LEDGESTONE, S.CMU_SPLIT, S.BRICK_IRONSPOT, S.TILE_SQUARE, S.CONCRETE_BOARDS]), pick(GRANITE + STONE), 0.7)
	elif g < 0.65 and height > 5.5:
		_base(f, pick([S.GRANITE, S.SANDSTONE, S.RUSTICATED, S.BRICK_GLAZED, S.TERRACOTTA, S.BRICK_PAINTED, S.PORCELAIN, S.GROOVE_PANEL,
			S.METAL_PANEL]), pick(PAINTED + STONE + GRANITE), -1.0)
