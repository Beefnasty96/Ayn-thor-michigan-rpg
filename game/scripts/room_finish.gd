class_name RoomFinish
extends RefCounted
## What a room's walls, floor and ceiling are made of (layers of the Surfaces pool, tinted).
## A building gets a style of its own first (era, paints, wood, how worn it is); its rooms
## then pick what suits their use.

const S = preload("res://scripts/surfaces.gd")
enum { SKIRT_WHITE, SKIRT_WOOD, SKIRT_DARK, SKIRT_GREY, SKIRT_NONE }

const PAINTS := [Color(0.90, 0.88, 0.83), Color(0.86, 0.85, 0.80), Color(0.88, 0.84, 0.76), Color(0.80, 0.84, 0.86),
	Color(0.84, 0.86, 0.80), Color(0.92, 0.91, 0.88), Color(0.70, 0.76, 0.74), Color(0.62, 0.70, 0.76),
	Color(0.76, 0.78, 0.66), Color(0.88, 0.80, 0.62), Color(0.86, 0.72, 0.60), Color(0.80, 0.68, 0.66),
	Color(0.72, 0.70, 0.76), Color(0.66, 0.67, 0.66), Color(0.54, 0.60, 0.54), Color(0.44, 0.52, 0.60),
	Color(0.64, 0.40, 0.34), Color(0.78, 0.74, 0.68), Color(0.93, 0.89, 0.74), Color(0.74, 0.84, 0.80)]
const PALE := [Color(0.92, 0.91, 0.87), Color(0.88, 0.88, 0.85), Color(0.86, 0.87, 0.88), Color(0.90, 0.86, 0.78),
	Color(0.84, 0.87, 0.84)]
const PAPERS := [Color(0.84, 0.78, 0.66), Color(0.66, 0.73, 0.70), Color(0.62, 0.70, 0.80), Color(0.82, 0.68, 0.64),
	Color(0.76, 0.74, 0.60), Color(0.52, 0.58, 0.50), Color(0.72, 0.66, 0.74), Color(0.46, 0.52, 0.62),
	Color(0.88, 0.84, 0.76), Color(0.60, 0.36, 0.34)]
const HOME_PAPERS := [S.WP_PINSTRIPE, S.WP_STRIPE, S.WP_DAMASK, S.WP_FLORAL, S.WP_ROSES, S.WP_LEAVES, S.WP_TRELLIS,
	S.WP_HEX, S.WP_CHEVRON, S.WP_DOTS, S.WP_PLAID, S.WP_GRASSCLOTH, S.WP_MEDALLION, S.WP_BRANCHES, S.WP_SCALLOP, S.WP_DIAMONDS, S.WP_FERNS]
const WOODS := [Color(0.62, 0.45, 0.28), Color(0.52, 0.36, 0.22), Color(0.40, 0.26, 0.16), Color(0.70, 0.55, 0.37),
	Color(0.56, 0.32, 0.20), Color(0.60, 0.55, 0.48), Color(0.33, 0.24, 0.18), Color(0.74, 0.64, 0.50)]
const CARPETS := [Color(0.60, 0.55, 0.47), Color(0.47, 0.46, 0.45), Color(0.38, 0.43, 0.50), Color(0.48, 0.38, 0.33),
	Color(0.42, 0.48, 0.40), Color(0.68, 0.63, 0.55), Color(0.44, 0.22, 0.22), Color(0.34, 0.33, 0.36)]
const TILES := [Color(0.80, 0.79, 0.75), Color(0.70, 0.66, 0.58), Color(0.62, 0.64, 0.66), Color(0.78, 0.72, 0.62),
	Color(0.48, 0.49, 0.50), Color(0.60, 0.68, 0.66)]
const WALL_TILES := [Color(0.90, 0.90, 0.88), Color(0.70, 0.82, 0.82), Color(0.86, 0.80, 0.68), Color(0.62, 0.74, 0.66),
	Color(0.86, 0.68, 0.68), Color(0.58, 0.66, 0.76), Color(0.42, 0.52, 0.50)]
const VCT := [Color(0.76, 0.75, 0.70), Color(0.62, 0.66, 0.68), Color(0.72, 0.68, 0.58), Color(0.56, 0.62, 0.56),
	Color(0.80, 0.79, 0.76)]
const STONE := [Color(0.80, 0.78, 0.74), Color(0.62, 0.60, 0.57), Color(0.42, 0.44, 0.43), Color(0.74, 0.66, 0.56)]
const BRICKS := [Color(0.56, 0.31, 0.24), Color(0.62, 0.40, 0.30), Color(0.50, 0.36, 0.30), Color(0.80, 0.78, 0.74)]
const WHITE := Color(0.93, 0.93, 0.91)
const GREY := Color(0.58, 0.58, 0.56)

var rng: RandomNumberGenerator
var kind := ""
var shop := {}            ## Vulvalean's plan of a mechanic, if there is one in the building
var paint: Array          ## the building's few wall paints
var wood: Color
var wood_floor := S.OAK
var carpet := S.CARPET
var carpet_color: Color
var plaster := S.PAINT    ## how painted walls look up close
var trim: Color           ## door frames
var skirt := SKIRT_WHITE
var worn := false
var modern := false
var theme := McFatface.MANSARD      ## of a McFatface, a Clown Bitch, a Taco Shell, a Burger Queen, an All-Mart or a weed shop: its style outside
var clowns := false                 ## it is a Clown Bitch
var tacos := false                  ## it is a Taco Shell
var royal := false                  ## it is a Burger Queen
var trailer := {}                   ## a home in a trailer park, see TrailerParks
var ward := {}                      ## a hospital or another place made of wings: its line in the data (Hospital)
var level := -1                     ## of a building of apartments: Apartments.SHABBY, NORMAL or FANCY
var _homes := {}                    ## and what its flats are done in: [number of the look, carpet, hard floor, paint, second paint]
var _seen := {}


func _init(building_kind: String, random: RandomNumberGenerator) -> void:
	rng = random
	kind = building_kind
	modern = rng.randf() < 0.45
	worn = not modern and rng.randf() < 0.22
	paint = []
	for n in 4:
		paint.append(pick(PAINTS))
	wood = pick(WOODS)
	wood_floor = pick([S.OAK, S.WIDE_PLANK, S.LAMINATE, S.WALNUT, S.CHEVRON_FLOOR] if modern else [S.OAK, S.PINE_FLOOR, S.PARQUET, S.HERRINGBONE,
		S.OLD_PLANKS, S.WIDE_PLANK])
	carpet = pick([S.CARPET, S.CARPET, S.CARPET_LOOP, S.CARPET_BERBER])
	carpet_color = pick(CARPETS)
	plaster = S.PLASTER_CRACKED if worn else pick([S.PAINT, S.ORANGE_PEEL, S.KNOCKDOWN] if modern else [S.PAINT, S.PAINT, S.KNOCKDOWN])
	var dark_wood := not modern and rng.randf() < 0.55
	trim = Surfaces.tint(S.F_WOOD, wood.darkened(0.15)) if dark_wood else Surfaces.tint(S.F_PAINTED, WHITE)
	skirt = SKIRT_WOOD if dark_wood else SKIRT_WHITE


func pick(a: Array) -> Variant:
	return a[rng.randi() % a.size()]


static func _t(layer: int, color: Color) -> Color:
	return Surfaces.tint(layer, color)


## {"wall", "low", "low_h" (0: none), "floor", "ceiling", "skirt"} for a room.
func room(role: String, use: String, flat := -1) -> Dictionary:
	# Rooms of a kind look alike, except at home; public buildings have a few variants.
	var key := role + "/" + use
	var many := 6 if use in ["house", "apartment"] else (3 if use in ["hotel", "hospital", "school", "office"] else 1)
	if role.begins_with("corridor") or role == "stair":
		many = 1
	var which := rng.randi() % many
	if level >= 0 and flat >= 0:
		which = absi(hash(flat)) % many       # the rooms of a flat go together
	key += str(which)
	if not _seen.has(key):
		_seen[key] = _make(role, use, which)
	return _seen[key]


func _make(role: String, use: String, which := 0) -> Dictionary:
	var f := {"wall": _t(plaster, pick(paint)), "low": WHITE, "low_h": 0.0, "floor": _t(wood_floor, wood),
		"ceiling": _t(S.PAINT, WHITE), "skirt": skirt}
	var home := use in ["house", "apartment"]
	if not home:
		f.ceiling = _t(S.CEILING_2X4 if rng.randf() < 0.6 else S.CEILING_2X2, WHITE)
		f.wall = _t(S.PAINT if rng.randf() < 0.6 else S.ORANGE_PEEL, pick(PALE))
	elif worn or rng.randf() < 0.3:
		f.ceiling = _t(S.POPCORN if not worn else S.PLASTER_CRACKED, WHITE)
	if level >= 0 and (home or role.begins_with("ax_")):
		_apartment(f, role, which)
		return f
	if not ward.is_empty():
		if String(ward.set) == Military.SET:
			_army(f, role)
			return f
		if role.begins_with("fs_") or String(ward.set) == Firehouse.SET:
			_fire(f, role)
			return f
		match String(ward.set):
			"school": _school(f, role)
			Hotels.KIND: _hotel(f, role)
			Airports.SET: _airport(f, role)
			Justice.KIND: _justice(f, role)
			_: _hospital(f, role)
		return f
	if not trailer.is_empty():
		TrailerParks.finish_room(f, role, trailer)
		return f
	match role:
		"mf_dining", "mf_kitchen", "mf_cooler", "mf_stock", "mf_crew", "mf_office", "mf_restroom":
			_burgers(f, role)
		"wd_sales", "wd_lounge", "wd_back", "wd_vault", "wd_grow", "wd_dry", "wd_stock", "wd_crew", "wd_office", "wd_restroom":
			_weed(f, role)
		"gp_sales", "gp_hall", "gp_smith", "gp_armory", "gp_ammo", "gp_range", "gp_class", "gp_bench", "gp_pledges", "gp_odd", "gp_loans", "gp_crew", "gp_office", "gp_restroom":
			_gun_pawn(f, role, theme - GunPawn.FIRST)
		"dl_show", "dl_sales", "dl_service", "dl_lounge", "dl_finance", "dl_office", "dl_parts", "dl_store", "dl_restroom":
			_dealer(f, role, clampi(theme - Dealer.FIRST, 0, Dealer.NAMES.size() - 1))
		"vv_bay", "vv_paint", "vv_store", "vv_lobby", "vv_office", "vv_restroom":
			_mechanic(f, role)
		"am_sales", "am_stock", "am_back", "am_cooler", "am_crew", "am_office", "am_restroom":
			f.skirt = SKIRT_NONE
			f.wall = _t(S.PAINT, Color(0.90, 0.90, 0.87))
			f.floor = _t(S.VCT, Color(0.80, 0.79, 0.75))
			match role:
				"am_sales":
					f.floor = _t(S.CONCRETE_FLOOR, Color(0.74, 0.72, 0.68)) if theme == AllMart.GRAY else f.floor
					f.ceiling = _t(S.METAL_DECK, Color(0.74, 0.75, 0.76))
					if theme >= AllMart.RED_BRICK:             # Weijer
						f.wall = _t(S.PAINT, [Color(0.93, 0.88, 0.76), Color(0.90, 0.86, 0.78), Color(0.80, 0.84, 0.76)][theme % 3])
						f.floor = [_t(S.VCT, Color(0.84, 0.78, 0.66)), _t(S.TILE_LARGE, Color(0.78, 0.72, 0.62)), _t(S.VCT, Color(0.80, 0.77, 0.70))][theme % 3]
						f.ceiling = _t(S.METAL_DECK, Color(0.88, 0.87, 0.83))
					if theme >= AllMart.SB_WHITE:              # Speedball
						f.wall = _t(S.PAINT, [Color(0.90, 0.89, 0.86), Color(0.93, 0.84, 0.70), Color(0.62, 0.63, 0.65)][theme % 3])
						f.floor = [_t(S.TILE_LARGE, Color(0.74, 0.73, 0.70)), _t(S.VCT, Color(0.80, 0.76, 0.68)), _t(S.TILE_SQUARE, Color(0.56, 0.55, 0.54))][theme % 3]
						f.ceiling = _t(S.CEILING_2X4, Color(0.90, 0.90, 0.88))
				"am_stock", "am_back":
					f.wall = _t(S.CMU_PAINTED, Color(0.84, 0.84, 0.81))
					f.floor = _t(S.CONCRETE_FLOOR, Color(0.58, 0.57, 0.54))
					f.ceiling = _t(S.METAL_DECK, Color(0.70, 0.71, 0.72))
				"am_cooler":
					f.wall = _t(S.METAL_PANEL, Color(0.82, 0.84, 0.85))
					f.floor = _t(S.DIAMOND_PLATE, Color(0.60, 0.61, 0.62))
				"am_restroom":
					_low(f, S.TILE_SQUARE, Color(0.84, 0.86, 0.88), 2.0)
					f.floor = _t(S.TILE_MOSAIC, Color(0.62, 0.64, 0.66))
		"living", "foyer", "stair", "dining", "bedroom", "apartment", "hotel_room", "closet":
			if not home and use != "hotel":
				_public(f, use)
			else:
				_home(f, role, use)
		"kitchen":
			f.floor = pick([_t(S.CHECKER, WHITE), _t(S.LINOLEUM, pick(VCT)), _t(S.TILE_LARGE, pick(TILES)), _t(wood_floor, wood),
				_t(S.TERRACOTTA_FLOOR, Color(0.66, 0.40, 0.28)), _t(S.VCT, pick(VCT)), _t(S.CEMENT_TILE, WHITE), _t(S.BRICK_FLOOR, pick(BRICKS))])
			if rng.randf() < 0.3 and not modern:
				f.wall = _t(pick([S.WP_PLAID, S.WP_FLORAL, S.WP_LEAVES, S.WP_DOTS]), pick(PAPERS))
			elif rng.randf() < 0.25:
				_low(f, S.BEADBOARD, WHITE, 1.0)
		"bathroom", "restroom", "locker":
			var tile: int = pick([S.TILE_SUBWAY, S.TILE_SQUARE, S.TILE_MOSAIC, S.TILE_BAND])
			_low(f, tile, pick(WALL_TILES), pick([1.2, 1.5, 2.1]) if role != "locker" else 2.1)
			f.floor = pick([_t(S.TILE_HEX, Color(0.88, 0.88, 0.86)), _t(S.TILE_MOSAIC, pick(TILES)), _t(S.TILE_LARGE, pick(TILES)),
				_t(S.CHECKER, WHITE), _t(S.SLATE_FLOOR, pick(STONE)), _t(S.CEMENT_TILE, WHITE)])
			f.skirt = SKIRT_NONE
		"corridor_hotel", "corridor_apartment":
			f.wall = _t(pick([S.WP_STRIPE, S.WP_DAMASK, S.WP_MEDALLION, S.WP_GRASSCLOTH, S.WP_DECO, S.WP_SCALLOP, S.WP_DIAMONDS, S.PAINT]), pick(PAPERS))
			if rng.randf() < 0.6:
				_low(f, pick([S.RAISED_PANEL, S.BEADBOARD, S.WOOD_PANEL]), WHITE if skirt == SKIRT_WHITE else wood, 0.95)
			f.floor = pick([_t(S.CARPET_HOTEL, pick(CARPETS)), _t(S.CARPET_GEO, pick(CARPETS)), _t(S.CARPET_LOOP, pick(CARPETS))])
			f.ceiling = _t(S.PAINT, WHITE)
		"corridor_school", "classroom":
			f.wall = _t(pick([S.CMU, S.CMU_PAINTED, S.PAINT]), pick(PALE))
			f.floor = pick([_t(S.VCT, pick(VCT)), _t(S.TERRAZZO, pick(STONE)), _t(S.VCT, pick(VCT))])
			if role == "classroom":
				if rng.randf() < 0.35:
					f.floor = _t(S.CARPET_TILES, pick(CARPETS))
			else:
				_low(f, pick([S.BRICK_GLAZED, S.TILE_SQUARE, S.TILE_BAND]), pick(WALL_TILES), 1.6)
			f.skirt = SKIRT_DARK
		"cells":
			f.wall = _t(S.CONCRETE_OLD, GREY)
			f.floor = _t(S.CONCRETE_FLOOR, GREY)
			f.ceiling = _t(S.CONCRETE_PANEL, GREY)
			f.skirt = SKIRT_NONE
		"kitchen_pro":
			f.wall = _t(pick([S.TILE_SQUARE, S.TILE_SUBWAY]), Color(0.90, 0.90, 0.87))
			f.floor = _t(S.TERRACOTTA_FLOOR, Color(0.55, 0.32, 0.25))
			f.skirt = SKIRT_NONE
		"storage", "vault":
			f.wall = _t(pick([S.CMU, S.PAINT, S.PLASTER_CRACKED]), pick(PALE))
			f.floor = _t(pick([S.CONCRETE_FLOOR, S.CONCRETE_CRACKED, S.VCT]), GREY)
			f.skirt = SKIRT_NONE
		"restaurant", "cafe", "bar", "salon", "store", "convenience", "grocery":
			_shop(f, role)
		"warehouse", "auto_bay", "fire_bay":
			f.wall = pick([_t(S.CORRUGATED, Color(0.70, 0.71, 0.72)), _t(S.CMU, pick(PALE)), _t(S.CMU_PAINTED, pick(PALE)), _t(S.BRICK_PEELING, pick(PALE)), _t(S.BOX_RIB, Color(0.78, 0.78, 0.75)),
				_t(S.CONCRETE_PANEL, GREY), _t(S.BRICK_OLD, pick(BRICKS))])
			if role != "warehouse":
				f.wall = _t(pick([S.CMU, S.BRICK_GLAZED]), pick(PALE))
				if rng.randf() < 0.3:
					_low(f, S.DIAMOND_PLATE, Color(0.62, 0.63, 0.64), 1.2)
				else:
					_low(f, S.CMU, pick([Color(0.62, 0.16, 0.13), Color(0.22, 0.34, 0.54), Color(0.45, 0.46, 0.46)]), 1.2)
			f.floor = pick([_t(S.CONCRETE_FLOOR, GREY), _t(S.CONCRETE_CRACKED, GREY)]) if role == "warehouse" \
				else pick([_t(S.EPOXY, GREY), _t(S.CONCRETE_FLOOR, GREY)])
			f.ceiling = _t(S.METAL_DECK, Color(0.80, 0.80, 0.79))
			f.skirt = SKIRT_NONE
		"garage", "shed":
			f.wall = pick([_t(S.GROOVE_PANEL, Color(0.66, 0.53, 0.38)), _t(S.PAINT, pick(PALE)), _t(S.CMU, GREY), _t(S.BARN_BOARD, Color(0.56, 0.46, 0.36))])
			f.floor = _t(pick([S.CONCRETE_CRACKED, S.CONCRETE_FLOOR]), GREY)
			f.ceiling = _t(S.CEILING_BOARDS, Color(0.66, 0.54, 0.40))
			f.skirt = SKIRT_NONE
		"barn":
			f.wall = _t(pick([S.BARN_BOARD, S.BARN_BOARD, S.CEDAR_BOARDS]), Color(0.52, 0.43, 0.34))
			f.floor = _t(S.DIRT_FLOOR, Color(0.46, 0.38, 0.28))
			f.ceiling = _t(S.CEILING_BOARDS, Color(0.50, 0.40, 0.30))
			f.skirt = SKIRT_NONE
		"greenhouse":
			f.wall = _t(S.CMU, GREY)
			f.floor = _t(pick([S.DIRT_FLOOR, S.CONCRETE_FLOOR]), Color(0.50, 0.45, 0.38))
			f.ceiling = _t(S.PAINT, Color(0.90, 0.95, 0.95))
			f.skirt = SKIRT_NONE
		"church":
			f.wall = _t(pick([S.PAINT, S.PLASTER_CRACKED, S.ASHLAR, S.KNOCKDOWN]), pick(PALE))
			_low(f, pick([S.RAISED_PANEL, S.WOOD_PANEL, S.KNOTTY_PINE]), wood, 1.1)
			f.floor = pick([_t(S.OAK, wood), _t(S.CARPET, Color(0.46, 0.14, 0.15)), _t(S.TERRAZZO, pick(STONE)), _t(S.PINE_FLOOR, wood)])
			f.ceiling = pick([_t(S.CEILING_BOARDS, wood), _t(S.PAINT, WHITE), _t(S.COFFERED, wood)])
		"gym":
			f.wall = _t(S.CMU, pick(PALE))
			_low(f, S.CMU, pick([Color(0.20, 0.34, 0.58), Color(0.62, 0.16, 0.14), Color(0.24, 0.42, 0.30), Color(0.30, 0.31, 0.33)]), 1.5)
			f.floor = pick([_t(S.RUBBER, Color(0.30, 0.30, 0.32)), _t(S.GYM_FLOOR, Color(0.78, 0.60, 0.38))])
			f.ceiling = _t(S.METAL_DECK, Color(0.84, 0.84, 0.82))
			f.skirt = SKIRT_DARK
		"theater":
			f.wall = _t(S.ACOUSTIC, pick([Color(0.42, 0.14, 0.15), Color(0.20, 0.22, 0.32), Color(0.30, 0.28, 0.28)]))
			f.floor = pick([_t(S.CARPET_ARCADE, Color(0.16, 0.15, 0.24)), _t(S.CARPET_HOTEL, Color(0.44, 0.15, 0.17)), _t(S.CARPET_GEO, Color(0.34, 0.16, 0.20))])
			f.ceiling = _t(S.CEILING_2X4, Color(0.30, 0.30, 0.32))
			f.skirt = SKIRT_DARK
		"museum":
			f.wall = _t(S.PAINT, pick([WHITE, WHITE, Color(0.40, 0.46, 0.50), Color(0.52, 0.30, 0.28)]))
			f.floor = pick([_t(S.HERRINGBONE, wood), _t(S.OAK, wood), _t(S.MARBLE, pick(STONE)), _t(S.CONCRETE_FLOOR, GREY)])
		"library":
			_low(f, pick([S.WOOD_PANEL, S.RAISED_PANEL]), wood, 1.1)
			f.floor = pick([_t(S.CARPET_TILES, pick(CARPETS)), _t(S.CARPET_LOOP, pick(CARPETS)), _t(S.OAK, wood)])
			if rng.randf() < 0.35:
				f.ceiling = _t(S.COFFERED, WHITE if skirt == SKIRT_WHITE else wood)
		"lobby", "bank", "reception", "waiting":
			f.floor = pick([_t(S.MARBLE, pick(STONE)), _t(S.TERRAZZO, pick(STONE)), _t(S.TILE_LARGE, pick(TILES)), _t(S.CARPET_TILES, pick(CARPETS))])
			if rng.randf() < 0.45:
				f.wall = _t(pick([S.WP_GRASSCLOTH, S.WOOD_PANEL, S.MARBLE, S.LEDGESTONE, S.WP_DECO, S.TRAVERTINE, S.WOOD_SLATS, S.MARBLE_SLAB]), pick([pick(STONE), wood, pick(PAPERS)]))
			elif rng.randf() < 0.4:
				_low(f, S.RAISED_PANEL, wood, 1.1)
		"patient", "exam", "nurse", "corridor_hospital", "corridor_clinic":
			f.floor = pick([_t(S.VCT, pick(VCT)), _t(S.LINOLEUM, pick(VCT)), _t(S.TERRAZZO, pick(STONE))])
			if rng.randf() < 0.6:
				_low(f, pick([S.PAINT, S.BEADBOARD, S.TILE_SQUARE]), pick([Color(0.66, 0.76, 0.76), Color(0.76, 0.80, 0.70), Color(0.70, 0.74, 0.82)]), 1.1)
			f.skirt = SKIRT_GREY
		_:
			_public(f, use)
	return f


static func _low(f: Dictionary, layer: int, color: Color, h: float) -> void:
	f.low = _t(layer, color)
	f.low_h = h


## Offices and other plain public rooms, and their corridors.
func _public(f: Dictionary, use: String) -> void:
	f.wall = pick([_t(S.PAINT, pick(PALE)), _t(S.ORANGE_PEEL, pick(PALE)), _t(S.WP_GRASSCLOTH, pick(PAPERS)), _t(S.PAINT, pick(PAINTS)),
		_t(S.WOOD_PANEL, wood) if not modern else _t(S.PAINT, pick(PALE))])
	f.floor = pick([_t(S.CARPET_TILES, pick(CARPETS)), _t(S.CARPET_LOOP, pick(CARPETS)), _t(S.VCT, pick(VCT)), _t(S.LAMINATE, wood)])
	if use in ["police", "school", "hospital", "clinic"]:
		f.floor = _t(S.VCT, pick(VCT))
	if use in ["warehouse", "auto_service", "fire_station"]:
		f.floor = _t(S.CONCRETE_FLOOR, GREY)
	f.skirt = SKIRT_DARK if rng.randf() < 0.6 else skirt


func _home(f: Dictionary, role: String, use: String) -> void:
	var roll := rng.randf()
	if role == "closet":
		pass
	elif role == "dining" and roll < 0.55:
		_low(f, pick([S.RAISED_PANEL, S.BEADBOARD]), WHITE if skirt == SKIRT_WHITE else wood, 0.9)
		if rng.randf() < 0.6:
			f.wall = _t(pick([S.WP_DAMASK, S.WP_STRIPE, S.WP_TRELLIS, S.WP_ROSES, S.WP_MEDALLION]), pick(PAPERS))
	elif roll < (0.18 if modern else 0.45):
		f.wall = _t(pick(HOME_PAPERS), pick(PAPERS))
	elif roll < 0.52 and not modern:
		f.wall = pick([_t(S.WOOD_PANEL, wood.lightened(0.1)), _t(S.KNOTTY_PINE, Color(0.74, 0.54, 0.33))])
	elif roll < 0.62 and role in ["living", "foyer"]:
		f.wall = pick([_t(S.SHIPLAP, WHITE), _t(S.BRICK_PAINTED, WHITE), _t(S.BRICK_OLD, pick(BRICKS)), _t(S.BRICK_HERRINGBONE, pick(BRICKS)),
			_t(S.WOOD_SLATS, wood), _t(S.LEDGESTONE, pick(STONE))])
	if role in ["bedroom", "hotel_room"] and rng.randf() < 0.6 or use == "hotel":
		f.floor = _t(carpet, carpet_color)
	elif role in ["living", "apartment"] and rng.randf() < 0.3:
		f.floor = _t(carpet, carpet_color)
	elif role in ["living", "dining"] and not modern and rng.randf() < 0.16:
		f.floor = _t(S.CARPET_PERSIAN, pick([Color(0.46, 0.16, 0.15), Color(0.24, 0.28, 0.40), Color(0.44, 0.34, 0.24)]))
	if role == "foyer" and rng.randf() < 0.5:
		f.floor = pick([_t(S.TILE_LARGE, pick(TILES)), _t(S.SLATE_FLOOR, pick(TILES)), _t(S.CEMENT_TILE, WHITE), _t(S.BRICK_FLOOR, pick(BRICKS))])
	if role in ["living", "dining"] and not modern and rng.randf() < 0.18:
		f.ceiling = _t(pick([S.TIN, S.CEILING_BOARDS, S.COFFERED]), WHITE)


func _shop(f: Dictionary, role: String) -> void:
	match role:
		"restaurant", "cafe", "bar":
			f.wall = pick([_t(S.BRICK_OLD, pick(BRICKS)), _t(S.BRICK, pick(BRICKS)), _t(S.SHIPLAP, pick(PALE)), _t(plaster, pick(paint)),
				_t(S.BRICK_PEELING, pick(PALE)), _t(S.WP_SCALLOP, pick(PAPERS)), _t(S.CEDAR_BOARDS, wood), _t(S.BOULDERS, pick(STONE)),
				_t(S.WP_DAMASK, pick(PAPERS)), _t(S.BARN_BOARD, Color(0.55, 0.46, 0.37)), _t(S.KNOTTY_PINE, Color(0.70, 0.50, 0.30))])
			if rng.randf() < 0.45:
				_low(f, pick([S.WOOD_PANEL, S.BEADBOARD, S.TILE_SUBWAY, S.RAISED_PANEL]), wood if role != "cafe" else WHITE, 1.1)
			f.floor = pick([_t(S.CHECKER, WHITE), _t(S.TILE_HEX, WHITE), _t(S.OLD_PLANKS, wood), _t(S.WIDE_PLANK, wood),
				_t(S.TERRACOTTA_FLOOR, Color(0.62, 0.38, 0.27)), _t(S.CONCRETE_FLOOR, GREY), _t(S.SLATE_FLOOR, pick(STONE)), _t(S.CEMENT_TILE, WHITE),
				_t(S.BRICK_FLOOR, pick(BRICKS))])
			f.ceiling = pick([_t(S.TIN, pick([WHITE, Color(0.50, 0.36, 0.24), Color(0.30, 0.31, 0.32)])), _t(S.CEILING_2X4, WHITE),
				_t(S.CEILING_BOARDS, wood), _t(S.METAL_DECK, Color(0.24, 0.24, 0.25))])
		"salon":
			f.wall = _t(S.PAINT, pick(PAINTS))
			f.floor = pick([_t(S.CHECKER, WHITE), _t(S.LAMINATE, wood), _t(S.TILE_LARGE, pick(TILES)), _t(S.VCT, pick(VCT))])
		_:
			f.wall = pick([_t(S.PAINT, pick(PALE)), _t(S.PAINT, pick(PAINTS)), _t(S.SLATWALL, pick(PALE)), _t(S.CMU, pick(PALE)),
				_t(S.BRICK_OLD, pick(BRICKS))])
			if role == "store":
				f.floor = pick([_t(S.VCT, pick(VCT)), _t(wood_floor, wood), _t(S.CARPET_TILES, pick(CARPETS)), _t(S.CONCRETE_FLOOR, GREY),
					_t(S.LAMINATE, wood)])
				if rng.randf() < 0.25:
					f.ceiling = _t(S.TIN, WHITE)
			else:
				f.floor = pick([_t(S.VCT, pick(VCT)), _t(S.CHECKER, WHITE), _t(S.TILE_LARGE, pick(TILES)), _t(S.CONCRETE_FLOOR, GREY)])
			f.skirt = SKIRT_DARK


## The rooms of a Vulvalean or a Family Steal Mechanic: a stripe in the chain's color runs through all of them.
func _mechanic(f: Dictionary, role: String) -> void:
	var vulva := int(shop.get("brand", 0)) == 0
	var look: int = int(shop.get("seed", 0)) / 11
	var stripe := Color(0.15, 0.24, 0.42) if vulva else Color(0.14, 0.42, 0.43)
	var light := Color(0.87, 0.88, 0.88) if vulva else Color(0.90, 0.85, 0.72)
	f.skirt = SKIRT_NONE
	match role:
		"vv_bay", "vv_store":
			f.wall = _t([S.CMU_PAINTED, S.CMU_PAINTED, S.CMU, S.BOX_RIB][look % 4], light)
			f.floor = [_t(S.CONCRETE_FLOOR, Color(0.56, 0.55, 0.53)), _t(S.EPOXY, Color(0.50, 0.52, 0.54)), _t(S.CONCRETE_CRACKED, Color(0.54, 0.52, 0.49))][look % 3 if vulva else (look % 3 + look % 2) % 3]
			f.ceiling = _t(S.METAL_DECK, Color(0.80, 0.80, 0.79))
			if role == "vv_bay":
				_low(f, [S.CMU_PAINTED, S.CMU_PAINTED, S.CMU, S.DIAMOND_PLATE][look % 4], stripe if look % 4 != 3 else Color(0.62, 0.63, 0.64), 1.25)
		"vv_paint":
			f.wall = _t(S.METAL_PANEL, Color(0.93, 0.94, 0.94))
			f.floor = _t(S.METAL_PANEL, Color(0.70, 0.71, 0.71)) if look % 2 == 0 else _t(S.CONCRETE_FLOOR, Color(0.66, 0.66, 0.64))
			f.ceiling = _t(S.METAL_PANEL, Color(0.94, 0.95, 0.95))
		"vv_lobby":
			f.skirt = SKIRT_DARK
			f.wall = _t(S.PAINT, light)
			if vulva:
				_low(f, S.PAINT, stripe, 1.0)
				f.floor = [_t(S.TILE_LARGE, Color(0.64, 0.65, 0.66)), _t(S.VCT, Color(0.76, 0.77, 0.78)), _t(S.CHECKER, WHITE)][look % 3]
			else:
				_low(f, [S.WOOD_PANEL, S.KNOTTY_PINE, S.PAINT][look % 3], [Color(0.44, 0.30, 0.20), Color(0.66, 0.46, 0.28), stripe][look % 3], 1.1)
				f.floor = [_t(S.CHECKER, WHITE), _t(S.LINOLEUM, Color(0.70, 0.60, 0.44)), _t(S.VCT, Color(0.72, 0.66, 0.54))][look % 3]
			f.ceiling = _t(S.CEILING_2X4, WHITE)
		"vv_restroom":
			f.wall = _t(S.PAINT, light)
			_low(f, S.TILE_SQUARE, Color(0.80, 0.82, 0.82) if vulva else Color(0.72, 0.74, 0.62), 1.5)
			f.floor = _t(S.TILE_MOSAIC, Color(0.56, 0.57, 0.58))
		_:
			f.wall = _t(S.PAINT if vulva else S.WOOD_PANEL, light if vulva else Color(0.46, 0.33, 0.22))
			f.floor = _t(S.VCT, Color(0.66, 0.64, 0.60))


## A hospital, each with a floor, a color and a way of its own to keep stretchers from ruining the walls.
func _hospital(f: Dictionary, role: String) -> void:
	var n := int(ward.i)
	var hue := HospitalFurnish.hue(ward)
	var soft := hue.lerp(Color(0.90, 0.90, 0.87), 0.72)
	var band := hue.lerp(Color(0.86, 0.88, 0.86), 0.5)
	var hall := [_t(S.VCT, Color(0.80, 0.79, 0.75)), _t(S.TERRAZZO, Color(0.80, 0.78, 0.73)), _t(S.VCT, Color(0.80, 0.77, 0.70)), _t(S.VCT, Color(0.74, 0.76, 0.76))][n % 4] as Color
	var plank := _t(S.LAMINATE, [Color(0.74, 0.66, 0.55), Color(0.66, 0.60, 0.53), Color(0.80, 0.74, 0.64)][n % 3])
	var warm := n % 3 == 0          # wood in the patients' rooms
	f.wall = _t(S.PAINT, [Color(0.91, 0.90, 0.86), Color(0.89, 0.90, 0.89), Color(0.92, 0.89, 0.82)][n / 2 % 3])
	f.ceiling = _t(S.CEILING_2X2 if n % 5 < 2 else S.CEILING_2X4, WHITE)
	f.floor = hall
	f.skirt = SKIRT_GREY
	match role.trim_prefix("hp_"):
		"or", "cath", "scrub", "endo", "trauma":
			var green := role != "hp_cath" and n % 2 == 0
			f.wall = _t(S.PAINT, Color(0.87, 0.91, 0.90))
			_low(f, S.TILE_SQUARE, Color(0.62, 0.78, 0.73) if green else Color(0.66, 0.76, 0.83), 2.05 if role in ["hp_or", "hp_scrub"] else 1.3)
			f.floor = _t(S.VCT, Color(0.68, 0.78, 0.74) if green else Color(0.70, 0.76, 0.81))
			f.ceiling = _t(S.PAINT, WHITE)
		"mri", "ct", "linac", "xray", "hyper":
			f.wall = _t(S.PAINT, soft)
			_low(f, S.PAINT, band, 1.1)
			f.floor = _t(S.VCT, Color(0.72, 0.74, 0.75)) if not warm else plank
		"icu", "ward", "delivery", "nursery", "nicu", "recovery", "bay", "eeg", "exam", "stress", "cast", "eye", "ultra", "draw", "infusion", "dialysis":
			if rng.randf() < 0.55:
				_low(f, S.PAINT, soft.darkened(0.04), 1.05)
			elif rng.randf() < 0.5:
				f.wall = _t(S.PAINT, soft)
			if warm and role in ["hp_ward", "hp_delivery", "hp_infusion", "hp_eeg"]:
				f.floor = plank
		"kid", "play":
			f.wall = _t(S.PAINT, pick([Color(0.70, 0.84, 0.90), Color(0.94, 0.86, 0.62), Color(0.76, 0.88, 0.72), Color(0.93, 0.78, 0.72)]))
			_low(f, S.PAINT, pick([Color(0.40, 0.64, 0.76), Color(0.88, 0.62, 0.30), Color(0.48, 0.70, 0.50)]), 0.95)
			f.floor = _t(S.VCT, Color(0.78, 0.76, 0.66)) if role == "hp_kid" else _t(S.CARPET_TILES, Color(0.44, 0.58, 0.66))
		"restroom", "tub", "pool":
			_low(f, [S.TILE_SQUARE, S.TILE_SUBWAY, S.TILE_BAND][n % 3], Color(0.86, 0.88, 0.87) if role != "hp_pool" else Color(0.56, 0.74, 0.80), 1.6)
			f.floor = _t(S.TILE_MOSAIC, [Color(0.62, 0.64, 0.65), Color(0.68, 0.64, 0.57)][n % 2])
		"morgue":
			f.wall = _t(S.TILE_SQUARE, Color(0.80, 0.84, 0.82))
			f.floor = _t(S.TILE_MOSAIC, Color(0.52, 0.56, 0.56))
			f.ceiling = _t(S.PAINT, Color(0.84, 0.85, 0.83))
		"laundry", "shop", "supply", "linen", "pantry":
			f.wall = _t(S.CMU_PAINTED, Color(0.86, 0.86, 0.82))
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.60, 0.59, 0.57)) if role in ["hp_laundry", "hp_shop"] else hall
			f.ceiling = _t(S.METAL_DECK, Color(0.76, 0.77, 0.77)) if role in ["hp_laundry", "hp_shop"] else f.ceiling
		"kitchen":
			f.wall = _t(S.TILE_SQUARE, Color(0.88, 0.89, 0.87))
			f.floor = _t(S.TERRACOTTA_FLOOR, Color(0.52, 0.34, 0.27))
		"lobby", "erwait", "wait", "cafe", "gift":
			f.floor = [_t(S.TERRAZZO, Color(0.80, 0.76, 0.69)), _t(S.TILE_LARGE, Color(0.74, 0.71, 0.65)), _t(S.MARBLE, Color(0.78, 0.75, 0.70)), plank][n % 4]
			if role == "hp_wait" and rng.randf() < 0.5:
				f.floor = _t(S.CARPET_TILES, hue.lerp(Color(0.46, 0.46, 0.46), 0.55))
			if role in ["hp_lobby", "hp_cafe"]:
				f.wall = [_t(S.PAINT, soft), _t(S.WP_GRASSCLOTH, Color(0.84, 0.80, 0.70)), _t(S.WOOD_SLATS, Color(0.66, 0.50, 0.35)), _t(S.TRAVERTINE, Color(0.84, 0.79, 0.70))][n / 4 % 4]
			else:
				f.wall = _t(S.PAINT, soft)
		"chapel":
			f.wall = _t(S.PAINT, Color(0.90, 0.85, 0.74))
			_low(f, S.RAISED_PANEL, Color(0.50, 0.34, 0.21), 1.0)
			f.floor = _t(S.CARPET, Color(0.42, 0.19, 0.21) if n % 2 == 0 else Color(0.25, 0.32, 0.44))
			f.ceiling = _t(S.CEILING_BOARDS, Color(0.62, 0.45, 0.29))
		"gym", "ball":
			f.wall = _t(S.PAINT, soft)
			_low(f, S.PAINT, band, 1.2)
			f.floor = _t(S.GYM_FLOOR, Color(0.76, 0.58, 0.38)) if role == "hp_ball" else _t(S.RUBBER, Color(0.42, 0.46, 0.50))
		"cell":
			f.wall = _t(S.CMU_PAINTED, pick([Color(0.84, 0.86, 0.82), Color(0.80, 0.85, 0.86)]))
			f.ceiling = _t(S.PAINT, WHITE)
		"day", "group", "lounge":
			f.wall = _t(S.PAINT, pick([soft, Color(0.90, 0.85, 0.72)]))
			f.floor = pick([plank, hall])
		"lab", "blood", "pharmacy":
			f.wall = _t(S.PAINT, Color(0.91, 0.92, 0.92))
			f.floor = _t(S.VCT, Color(0.80, 0.81, 0.81)) if n % 2 == 0 else hall
		"office", "records", "locker", "nurse", "security":
			f.wall = _t(S.PAINT, pick([soft, Color(0.90, 0.88, 0.82)]))
			if role == "office":
				f.floor = pick([_t(S.CARPET_TILES, hue.lerp(Color(0.42, 0.42, 0.42), 0.65)), _t(S.CARPET_LOOP, Color(0.50, 0.48, 0.45)), hall])
		_:
			# The corridors: a rail along the wall, a band of the hospital's color under it.
			_low(f, [S.PAINT, S.PAINT, S.BEADBOARD, S.TILE_SQUARE][n % 4], band if n % 2 == 0 else soft.darkened(0.08), 0.98)
	if String(ward.k) == Hospital.SHUT:
		f.wall = _t(S.PLASTER_CRACKED, Color(0.78, 0.76, 0.69))


## A school: painted blocks and tiles that take a kick, a band in its color down the corridors. Those from before the war
## have floors of maple and oak along the walls.
func _school(f: Dictionary, role: String) -> void:
	var n := absi(hash([ward.i, ward.x])) % 60
	var old := Schools.is_old(ward)
	var c: Array = Schools.colors(ward)
	var hue: Color = c[0]
	var soft := hue.lerp(Color(0.91, 0.90, 0.86), 0.80)
	var pale := [Color(0.91, 0.89, 0.83), Color(0.89, 0.90, 0.88), Color(0.90, 0.88, 0.78), Color(0.84, 0.88, 0.88)][n % 4] as Color
	var tiles := [_t(S.VCT, Color(0.80, 0.78, 0.72)), _t(S.TERRAZZO, Color(0.80, 0.77, 0.71)), _t(S.VCT, Color(0.76, 0.77, 0.76)), _t(S.VCT, Color(0.82, 0.77, 0.66))][n / 4 % 4] as Color
	var maple := _t(S.OAK, Color(0.80, 0.62, 0.42))
	var block := _t(S.BLOCK_SMOOTH if not old and n % 5 < 4 else S.PAINT, pale)
	f.wall = block
	f.ceiling = _t(S.CEILING_2X4 if n % 3 > 0 else S.CEILING_2X2, WHITE)
	if old and n % 2 == 0:
		f.ceiling = _t(S.PAINT, Color(0.93, 0.92, 0.87))
	f.floor = tiles
	f.skirt = SKIRT_WOOD if old else SKIRT_DARK
	match role.trim_prefix("sc_"):
		"hall":
			if old:
				_low(f, [S.TILE_SUBWAY, S.TILE_SQUARE, S.RAISED_PANEL][n % 3], [Color(0.72, 0.60, 0.42), Color(0.56, 0.66, 0.58), Color(0.50, 0.34, 0.21)][n % 3], 1.45)
				f.floor = _t(S.TERRAZZO, Color(0.78, 0.74, 0.66))
			elif n % 3 < 2:
				_low(f, S.BLOCK_SMOOTH, hue.lerp(Color(0.86, 0.85, 0.80), 0.25), 1.05)
			else:
				_low(f, S.TILE_SQUARE, hue.lerp(Color(0.84, 0.83, 0.78), 0.55), 1.55)
		"lobby":
			f.floor = [_t(S.TERRAZZO, Color(0.80, 0.76, 0.69)), _t(S.TILE_LARGE, Color(0.70, 0.67, 0.62)), _t(S.TERRAZZO, soft)][n % 3]
			f.wall = _t(S.PAINT, pale) if old else [_t(S.BRICK, Color(0.60, 0.38, 0.29)), _t(S.PAINT, soft), _t(S.WOOD_SLATS, Color(0.66, 0.50, 0.35)), block][n / 3 % 4]
			if old:
				_low(f, S.RAISED_PANEL, Color(0.48, 0.32, 0.20), 1.45)
		"kinder", "class1", "class2", "therapy", "group":
			f.wall = _t(S.BLOCK_SMOOTH if not old else S.PAINT, pick([Color(0.90, 0.84, 0.62), Color(0.74, 0.84, 0.88), Color(0.80, 0.88, 0.74), pale, Color(0.92, 0.80, 0.72)]))
			f.floor = maple if old else pick([tiles, _t(S.CARPET_TILES, Color(0.42, 0.50, 0.58)), _t(S.CARPET_LOOP, Color(0.46, 0.47, 0.44)), tiles])
		"class3", "class4", "music", "computer":
			f.wall = _t(S.BLOCK_SMOOTH if not old else S.PAINT, pick([pale, pale, soft, Color(0.84, 0.86, 0.80)]))
			f.floor = maple if old else pick([tiles, tiles, _t(S.CARPET_LOOP, Color(0.42, 0.44, 0.48))])
			if old and n % 3 == 0:
				_low(f, S.BEADBOARD, Color(0.50, 0.34, 0.21), 0.92)
		"band":
			f.wall = _t(S.WP_GRASSCLOTH if n % 2 else S.BLOCK_SMOOTH, Color(0.80, 0.77, 0.69))
			f.floor = _t(S.CARPET_LOOP, hue.lerp(Color(0.40, 0.40, 0.42), 0.6))
		"boys", "girls":
			var tile := [Color(0.62, 0.74, 0.80), Color(0.88, 0.88, 0.85), Color(0.84, 0.78, 0.60)][n % 3] as Color if role == "sc_boys" else [Color(0.88, 0.70, 0.70), Color(0.88, 0.88, 0.85), Color(0.84, 0.78, 0.60)][n % 3] as Color
			_low(f, S.TILE_SQUARE, tile, 1.7)
			f.floor = _t(S.TILE_MOSAIC, [Color(0.62, 0.64, 0.65), Color(0.68, 0.64, 0.57)][n % 2])
		"lockers", "pool":
			_low(f, S.TILE_SQUARE, hue.lerp(Color(0.86, 0.88, 0.88), 0.45) if role == "sc_lockers" else Color(0.56, 0.74, 0.80), 1.9)
			f.floor = _t(S.TILE_MOSAIC, Color(0.64, 0.66, 0.67)) if role == "sc_pool" else _t(S.EPOXY, Color(0.62, 0.62, 0.60))
			f.ceiling = _t(S.METAL_DECK, Color(0.82, 0.83, 0.82)) if role == "sc_pool" else f.ceiling
		"gym":
			f.wall = _t(S.BRICK_GLAZED if old else S.BLOCK_SMOOTH, Color(0.84, 0.78, 0.64) if old else Color(0.89, 0.88, 0.83))
			if n % 3 > 0 and not old:
				_low(f, S.BLOCK_SMOOTH, hue.lerp(Color(0.86, 0.85, 0.80), 0.2), 2.4)
			f.floor = _t(S.GYM_FLOOR, Color(0.80, 0.62, 0.41))
			f.ceiling = _t(S.METAL_DECK, Color(0.80, 0.81, 0.80))
			f.skirt = SKIRT_DARK
		"aud":
			f.wall = [_t(S.WOOD_SLATS, Color(0.58, 0.42, 0.28)), _t(S.PAINT, Color(0.82, 0.76, 0.64)), _t(S.BLOCK_SMOOTH, Color(0.66, 0.60, 0.52))][n % 3]
			_low(f, S.WOOD_PANEL if not old else S.RAISED_PANEL, Color(0.44, 0.30, 0.20), 1.2)
			f.floor = _t(S.CARPET, hue.lerp(Color(0.24, 0.20, 0.20), 0.55))
			f.ceiling = _t(S.PAINT, Color(0.44, 0.42, 0.40)) if not old else _t(S.COFFERED, Color(0.90, 0.85, 0.74))
		"stage":
			f.wall = _t(S.BLOCK_SMOOTH, Color(0.26, 0.26, 0.28))
			f.floor = _t(S.WIDE_PLANK, Color(0.34, 0.25, 0.18))
			f.ceiling = _t(S.METAL_DECK, Color(0.30, 0.30, 0.32))
			f.skirt = SKIRT_DARK
		"cafe":
			_low(f, S.TILE_SQUARE if n % 2 else S.BLOCK_SMOOTH, hue.lerp(Color(0.86, 0.84, 0.78), 0.35), 1.2)
			f.floor = _t(S.CHECKER, hue.lerp(WHITE, 0.72)) if n % 4 == 0 else tiles
		"kitchen":
			f.wall = _t(S.TILE_SQUARE, Color(0.88, 0.89, 0.86))
			f.floor = _t(S.TERRACOTTA_FLOOR, Color(0.52, 0.34, 0.27))
		"library":
			f.wall = _t(S.PAINT, [soft, pale, Color(0.80, 0.82, 0.74)][n % 3])
			f.floor = maple if old else _t(S.CARPET_TILES, [hue.lerp(Color(0.40, 0.40, 0.40), 0.6), Color(0.36, 0.44, 0.42), Color(0.44, 0.40, 0.36)][n / 3 % 3])
			if old:
				_low(f, S.RAISED_PANEL, Color(0.50, 0.34, 0.21), 1.1)
		"shop", "auto", "weld":
			f.wall = _t(S.BLOCK_SMOOTH, Color(0.82, 0.82, 0.76))
			_low(f, S.BLOCK_SMOOTH, [Color(0.36, 0.44, 0.48), Color(0.40, 0.48, 0.40), hue][n % 3], 1.2)
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.60, 0.59, 0.56))
			f.ceiling = _t(S.METAL_DECK, Color(0.74, 0.75, 0.75))
		"janitor", "store":
			f.wall = _t(S.BLOCK_SMOOTH, Color(0.84, 0.83, 0.77))
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.60, 0.59, 0.56)) if role == "sc_janitor" else tiles
		"weights":
			f.wall = _t(S.BLOCK_SMOOTH, Color(0.86, 0.85, 0.80))
			_low(f, S.BLOCK_SMOOTH, hue, 1.3)
			f.floor = _t(S.RUBBER, Color(0.30, 0.31, 0.33))
		"sensory":
			f.wall = _t(S.PAINT, pick([Color(0.62, 0.70, 0.84), Color(0.72, 0.66, 0.84)]))
			f.floor = _t(S.CARPET, Color(0.36, 0.40, 0.54))
		"office", "lounge", "nurse":
			f.wall = _t(S.PAINT, pick([soft, Color(0.90, 0.88, 0.82), pale]))
			if role != "sc_nurse":
				f.floor = maple if old else pick([_t(S.CARPET_TILES, hue.lerp(Color(0.42, 0.42, 0.42), 0.7)), _t(S.CARPET_LOOP, Color(0.50, 0.48, 0.45)), tiles])
		_:
			pass                    # science, art, cooking, nursing: tiles that can be mopped


## The dining room of a Clown Bitch.
func _circus(f: Dictionary) -> void:
	const PINK := Color(0.86, 0.30, 0.52)
	const TEAL := Color(0.22, 0.58, 0.58)
	const CANVAS := Color(0.95, 0.90, 0.82)
	match theme:
		ClownExterior.BIG_TOP:
			f.wall = _t(S.PAINT, CANVAS)
			_low(f, S.TILE_SQUARE, pick([PINK, TEAL]), 1.05)
			f.floor = _t(S.CHECKER, Color(0.98, 0.80, 0.86))
		ClownExterior.MODERN:
			f.wall = _t(S.PAINT, pick([Color(0.38, 0.24, 0.42), Color(0.88, 0.86, 0.84), TEAL]))
			_low(f, S.WOOD_SLATS, Color(0.62, 0.48, 0.36), 1.2)
			f.floor = _t(S.TILE_LARGE, Color(0.60, 0.56, 0.60))
		ClownExterior.HARLEQUIN:
			f.wall = _t(S.PAINT, pick([Color(0.96, 0.82, 0.86), Color(0.80, 0.91, 0.89)]))
			_low(f, S.TILE_SUBWAY, pick([Color(0.94, 0.93, 0.90), TEAL]), 1.35)
			f.floor = _t(S.CEMENT_TILE, Color(0.92, 0.86, 0.90))
		_:
			f.wall = _t(S.PAINT, pick([Color(0.95, 0.86, 0.62), CANVAS, Color(0.72, 0.84, 0.80)]))
			_low(f, S.BEADBOARD, pick([PINK, TEAL]), 1.1)
			f.floor = _t(S.TILE_LARGE, Color(0.72, 0.60, 0.54))


## The dining room of a Taco Shell: whatever was cheap that week.
func _cantina(f: Dictionary) -> void:
	const LIME := Color(0.50, 0.64, 0.22)
	const CHILI := Color(0.62, 0.24, 0.16)
	const CORN := Color(0.90, 0.70, 0.34)
	match theme:
		TacoExterior.MISSION:
			f.wall = _t(S.ORANGE_PEEL, pick([Color(0.90, 0.76, 0.54), Color(0.86, 0.60, 0.40)]))
			_low(f, S.TILE_SQUARE, pick([CHILI, Color(0.30, 0.46, 0.46), CORN]), 1.05)
			f.floor = _t(S.TERRACOTTA_FLOOR, Color(0.60, 0.36, 0.26))
		TacoExterior.SHACK:
			f.wall = _t(S.KNOTTY_PINE, pick([Color(0.62, 0.48, 0.34), Color(0.54, 0.52, 0.42)]))
			_low(f, S.METAL_PANEL, pick([Color(0.58, 0.59, 0.56), LIME]), 1.1)
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.62, 0.60, 0.55))
		TacoExterior.STAND:
			f.wall = _t(S.PAINT, pick([Color(0.94, 0.86, 0.62), CORN, Color(0.82, 0.88, 0.62)]))
			_low(f, S.TILE_SQUARE, pick([LIME, CHILI]), 1.2)
			f.floor = _t(S.CHECKER, Color(0.98, 0.88, 0.62))
		_:
			f.wall = _t(S.PAINT, pick([Color(0.42, 0.39, 0.36), LIME, Color(0.84, 0.80, 0.72)]))
			_low(f, S.WOOD_PANEL, Color(0.54, 0.40, 0.28), 1.1)
			f.floor = _t(S.VCT, Color(0.64, 0.58, 0.48))


## The dining room of a Burger Queen: silk on the walls, marble underfoot, gold wherever it holds.
func _ballroom(f: Dictionary) -> void:
	const ROYAL := Color(0.55, 0.30, 0.64)
	const GILT := Color(0.88, 0.70, 0.34)
	const WINE := Color(0.68, 0.24, 0.31)
	f.ceiling = _t(S.COFFERED, Color(0.94, 0.90, 0.84))
	match theme:
		QueenExterior.CASTLE:
			f.wall = _t(S.WP_DAMASK, pick([ROYAL, WINE]))
			_low(f, S.RAISED_PANEL, Color(0.50, 0.32, 0.23), 1.15)
			f.floor = _t(S.CARPET_HOTEL, pick([Color(0.44, 0.16, 0.26), Color(0.36, 0.20, 0.44)]))
		QueenExterior.PALACE:
			f.wall = _t(S.WP_DAMASK, pick([Color(0.94, 0.78, 0.80), Color(0.92, 0.84, 0.66), Color(0.80, 0.74, 0.88)]))
			_low(f, S.RAISED_PANEL, Color(0.95, 0.92, 0.86), 1.05)
			f.floor = _t(S.MARBLE, Color(0.90, 0.88, 0.85))
		QueenExterior.THEATER:
			f.wall = _t(S.WP_DECO, pick([WINE, GILT]))
			_low(f, S.WOOD_PANEL, Color(0.46, 0.25, 0.19), 1.2)
			f.floor = _t(S.CHECKER, Color(0.96, 0.92, 0.92))
		_:
			f.wall = _t(S.WP_SCALLOP, pick([Color(0.90, 0.56, 0.66), Color(0.52, 0.32, 0.58)]))
			_low(f, S.RAISED_PANEL, Color(0.40, 0.24, 0.45), 1.1)
			f.floor = _t(S.MARBLE, Color(0.86, 0.80, 0.82))


## The rooms of a McFatface.
func _burgers(f: Dictionary, role: String) -> void:
	const RED := Color(0.66, 0.12, 0.10)
	const CREAM := Color(0.92, 0.87, 0.74)
	f.skirt = SKIRT_NONE
	match role:
		"mf_dining":
			f.skirt = SKIRT_DARK
			if clowns:
				_circus(f)
				return
			if tacos:
				_cantina(f)
				return
			if royal:
				_ballroom(f)
				return
			match theme:
				McFatface.MANSARD:
					f.wall = _t(S.ORANGE_PEEL, CREAM)
					_low(f, S.TILE_SQUARE, pick([Color(0.62, 0.30, 0.20), RED, Color(0.86, 0.66, 0.28)]), 1.05)
					f.floor = _t(S.TERRACOTTA_FLOOR, Color(0.60, 0.34, 0.24))
				McFatface.MODERN:
					f.wall = _t(S.PAINT, pick([Color(0.40, 0.41, 0.42), Color(0.88, 0.87, 0.84), Color(0.90, 0.68, 0.20)]))
					_low(f, pick([S.WOOD_SLATS, S.WOOD_PANEL]), Color(0.60, 0.44, 0.30), 1.2)
					f.floor = _t(S.TILE_LARGE, Color(0.56, 0.55, 0.53))
				McFatface.RETRO:
					f.wall = _t(S.PAINT, Color(0.93, 0.92, 0.88))
					_low(f, S.TILE_SUBWAY, pick([Color(0.92, 0.92, 0.90), RED]), 1.35)
					f.floor = _t(S.CHECKER, WHITE)
				_:
					f.wall = _t(S.PAINT, pick([Color(0.86, 0.76, 0.56), Color(0.78, 0.42, 0.26), Color(0.62, 0.66, 0.50)]))
					_low(f, S.BRICK, Color(0.60, 0.36, 0.27), 1.1)
					f.floor = _t(S.TILE_LARGE, Color(0.66, 0.56, 0.46))
		"mf_kitchen":
			f.wall = _t(S.TILE_SQUARE, Color(0.91, 0.91, 0.89))
			f.floor = _t(S.TERRACOTTA_FLOOR, Color(0.50, 0.28, 0.22))
		"mf_cooler":
			f.wall = _t(S.METAL_PANEL, Color(0.80, 0.82, 0.83))
			f.floor = _t(S.DIAMOND_PLATE, Color(0.60, 0.61, 0.62))
			f.ceiling = _t(S.METAL_PANEL, Color(0.82, 0.84, 0.85))
		"mf_restroom":
			_low(f, S.TILE_SQUARE, pick([Color(0.90, 0.90, 0.88), Color(0.84, 0.74, 0.52), Color(0.66, 0.72, 0.74)]), 2.1)
			f.floor = _t(S.TILE_MOSAIC, pick(TILES))
		"mf_stock":
			f.wall = _t(S.PAINT, pick(PALE))
			f.floor = _t(S.TERRACOTTA_FLOOR, Color(0.50, 0.28, 0.22))
		_:
			f.wall = _t(S.PAINT, pick(PALE))
			f.floor = _t(S.VCT, pick(VCT))


## A car dealership: shining where the cars stand, tired wherever there is a door in between.
func _dealer(f: Dictionary, role: String, who: int) -> void:
	var c := DealerArt.first(who)
	var accent := Color(c.lerp(Color(0.5, 0.5, 0.5), 0.25), 1.0)
	var used := who >= Dealer.MAKES
	f.skirt = SKIRT_NONE
	match role:
		"dl_show", "dl_sales", "dl_lounge", "dl_finance":
			f.skirt = SKIRT_DARK
			f.wall = _t(S.PAINT, Color(0.92, 0.92, 0.90) if not used else Color(0.88, 0.84, 0.72))
			f.ceiling = _t(S.CEILING_2X4, WHITE)
			if role == "dl_show" and not used:
				f.floor = _t([S.TILE_LARGE, S.TILE_LARGE, S.EPOXY][who % 3], [Color(0.88, 0.88, 0.87), Color(0.72, 0.72, 0.73), Color(0.62, 0.63, 0.65)][who % 3])
			elif used:
				_low(f, [S.WOOD_PANEL, S.PAINT][who % 2], [Color(0.52, 0.36, 0.22), accent][who % 2], 1.0)
				f.floor = [_t(S.CHECKER, WHITE), _t(S.LINOLEUM, Color(0.72, 0.62, 0.46)), _t(S.VCT, Color(0.70, 0.70, 0.66))][who % 3]
			else:
				_low(f, S.PAINT, accent, 1.0)
				f.floor = _t(S.VCT, Color(0.74, 0.74, 0.74))
		"dl_service", "dl_parts", "dl_store":
			f.wall = _t(S.CMU_PAINTED, Color(0.88, 0.88, 0.86))
			if role == "dl_service":
				_low(f, S.CMU_PAINTED, accent, 1.25)
			f.floor = _t(S.EPOXY if role == "dl_service" and not used else S.CONCRETE_FLOOR, Color(0.56, 0.56, 0.55))
			f.ceiling = _t(S.METAL_DECK, Color(0.82, 0.82, 0.81))
		"dl_restroom":
			f.wall = _t(S.PAINT, Color(0.88, 0.88, 0.84))
			_low(f, S.TILE_SQUARE, Color(0.82, 0.83, 0.82), 1.5)
			f.floor = _t(S.TILE_MOSAIC, Color(0.58, 0.58, 0.59))
		_:
			f.wall = _t(S.WOOD_PANEL if used else S.PAINT, Color(0.48, 0.34, 0.22) if used else pick(PALE))
			f.floor = _t(S.VCT, pick(VCT))


## A gun store or a pawn shop: the sales floor of each chain is its own world, the back is a back.
func _gun_pawn(f: Dictionary, role: String, chain: int) -> void:
	f.skirt = SKIRT_NONE
	match role:
		"gp_sales", "gp_hall", "gp_loans", "gp_class":
			f.skirt = SKIRT_DARK
			match chain:
				GunPawn.BARE_ARMS:
					f.wall = _t(S.KNOTTY_PINE, Color(0.80, 0.58, 0.38))
					_low(f, S.FIELDSTONE if role != "gp_loans" else S.WOOD_PANEL, Color(0.60, 0.56, 0.52), 0.95)
					f.floor = _t(S.WIDE_PLANK, Color(0.56, 0.38, 0.24))
					f.ceiling = _t(S.CEILING_BOARDS, Color(0.66, 0.46, 0.30))
				GunPawn.GRANNY:
					f.wall = _t(S.WP_ROSES, Color(0.98, 0.84, 0.88))
					_low(f, S.BEADBOARD, Color(0.96, 0.94, 0.93), 1.0)
					f.floor = _t(S.CARPET_HOTEL, Color(0.86, 0.54, 0.64))
					f.ceiling = _t(S.PAINT, Color(0.97, 0.93, 0.94))
				GunPawn.MINT:
					f.wall = _t(S.WP_STRIPE, Color(0.72, 0.94, 0.84))
					_low(f, S.RAISED_PANEL, Color(0.95, 0.97, 0.95), 1.0)
					f.floor = _t(S.CHECKER, Color(0.80, 1.0, 0.90))
					f.ceiling = _t(S.TIN, Color(0.94, 0.97, 0.95))
				GunPawn.COMPENSATOR:
					f.wall = _t(S.PAINT, Color(0.24, 0.23, 0.23))
					_low(f, S.DIAMOND_PLATE, Color(0.60, 0.61, 0.63), 1.15)
					f.floor = _t(S.EPOXY, Color(0.30, 0.30, 0.31))
					f.ceiling = _t(S.METAL_DECK, Color(0.30, 0.30, 0.31))
				GunPawn.PRAWN:
					f.wall = _t(S.BEADBOARD, Color(0.62, 0.84, 0.86))
					_low(f, S.SHIPLAP, Color(0.92, 0.94, 0.93), 1.0)
					f.floor = _t(S.OLD_PLANKS, Color(0.66, 0.60, 0.52))
					f.ceiling = _t(S.CEILING_BOARDS, Color(0.86, 0.90, 0.90))
				GunPawn.DEAD:
					f.wall = _t(S.WP_DAMASK, Color(0.44, 0.34, 0.54))
					_low(f, S.RAISED_PANEL, Color(0.24, 0.18, 0.24), 1.1)
					f.floor = _t(S.FLAGSTONE if role != "gp_loans" else S.OLD_PLANKS, Color(0.48, 0.48, 0.52))
					f.ceiling = _t(S.PLASTER_CRACKED, Color(0.44, 0.44, 0.46))
				GunPawn.PAWNO:
					f.wall = _t(S.WP_DECO, Color(0.62, 0.16, 0.34))
					_low(f, S.PAINT, Color(0.16, 0.09, 0.13), 1.0)
					f.floor = _t(S.CARPET_ARCADE, Color(0.84, 0.50, 0.74))
					f.ceiling = _t(S.PAINT, Color(0.16, 0.12, 0.16))
				_:
					f.wall = _t(S.BARN_BOARD, Color(0.76, 0.58, 0.42))
					_low(f, S.WOOD_PANEL, Color(0.52, 0.34, 0.22), 1.0)
					f.floor = _t(S.OLD_PLANKS, Color(0.58, 0.43, 0.29))
					f.ceiling = _t(S.CEILING_BOARDS, Color(0.60, 0.44, 0.30))
		"gp_smith", "gp_bench":
			f.wall = _t(S.CMU_PAINTED, Color(0.80, 0.80, 0.76))
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.56, 0.55, 0.52))
			f.ceiling = _t(S.METAL_DECK, Color(0.72, 0.72, 0.70))
		"gp_armory", "gp_pledges":
			f.wall = _t(S.METAL_PANEL, Color(0.52, 0.54, 0.56))
			f.floor = _t(S.DIAMOND_PLATE, Color(0.52, 0.53, 0.55))
			f.ceiling = _t(S.METAL_DECK, Color(0.60, 0.61, 0.62))
		"gp_ammo", "gp_odd":
			f.wall = _t(S.CMU, Color(0.70, 0.69, 0.66))
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.52, 0.51, 0.48))
			f.ceiling = _t(S.METAL_DECK, Color(0.62, 0.62, 0.60))
		"gp_range":
			# Foam on everything, and what the bullets left.
			f.wall = _t(S.ACOUSTIC, Color(0.30, 0.31, 0.32))
			_low(f, S.CMU_PAINTED, Color(0.50, 0.50, 0.48), 1.0)
			f.floor = _t(S.RUBBER, Color(0.32, 0.32, 0.33))
			f.ceiling = _t(S.ACOUSTIC, Color(0.26, 0.26, 0.27))
		"gp_restroom":
			_low(f, S.TILE_SQUARE, [Color(0.60, 0.48, 0.36), Color(0.94, 0.66, 0.76), Color(0.60, 0.88, 0.76), Color(0.24, 0.24, 0.26), Color(0.36, 0.66, 0.70), Color(0.42, 0.52, 0.36), Color(0.74, 0.22, 0.46), Color(0.70, 0.56, 0.36)][posmod(chain, 8)], 2.1)
			f.floor = _t(S.TILE_MOSAIC, pick(TILES))
		_:
			f.floor = _t(S.CARPET_TILES if role == "gp_office" else S.VCT, Color(0.60, 0.58, 0.55))
			if role == "gp_office":
				_low(f, S.WOOD_PANEL, Color(0.50, 0.34, 0.22), 1.1)


## The rooms of a 420 Blaze It or a Pothead Express.
func _weed(f: Dictionary, role: String) -> void:
	f.skirt = SKIRT_NONE
	match role:
		"wd_sales", "wd_lounge":
			f.skirt = SKIRT_DARK
			var lounge := role == "wd_lounge"
			match theme:
				WeedShop.NIGHT:
					f.wall = _t(S.PAINT, pick([Color(0.32, 0.20, 0.42), Color(0.24, 0.20, 0.30)]) if not lounge else Color(0.44, 0.22, 0.50))
					_low(f, S.WOOD_SLATS, Color(0.36, 0.25, 0.20), 1.1)
					f.floor = _t(S.CONCRETE_FLOOR, Color(0.46, 0.45, 0.47)) if not lounge else _t(S.CARPET_GEO, Color(0.48, 0.28, 0.52))
					f.ceiling = _t(S.PAINT, Color(0.24, 0.22, 0.27))
				WeedShop.SUNSET:
					f.wall = _t(S.PAINT, pick([Color(0.94, 0.66, 0.30), Color(0.90, 0.50, 0.28), Color(0.92, 0.80, 0.56)]))
					_low(f, pick([S.TILE_SQUARE, S.WOOD_PANEL]), pick([Color(0.52, 0.20, 0.40), Color(0.66, 0.24, 0.20)]), 1.05)
					f.floor = _t(S.TILE_LARGE, Color(0.60, 0.46, 0.38)) if not lounge else _t(S.CARPET_LOOP, Color(0.60, 0.32, 0.26))
				WeedShop.DEPOT:
					f.wall = _t(S.PAINT, Color(0.88, 0.83, 0.66))
					_low(f, S.BEADBOARD, Color(0.24, 0.42, 0.30), 1.25)
					f.floor = _t(S.CHECKER, WHITE) if not lounge else _t(S.OLD_PLANKS, Color(0.50, 0.36, 0.24))
					f.ceiling = _t(S.CEILING_BOARDS, Color(0.80, 0.74, 0.60))
				_:
					f.wall = _t(S.PAINT, pick([Color(0.70, 0.82, 0.62), Color(0.90, 0.88, 0.80)]))
					_low(f, S.METAL_PANEL, Color(0.76, 0.78, 0.78), 1.05)
					f.floor = _t(S.TERRAZZO, Color(0.68, 0.70, 0.62)) if not lounge else _t(S.CARPET_HOTEL, Color(0.26, 0.44, 0.30))
		"wd_back", "wd_stock":
			f.wall = _t(S.BLOCK_SMOOTH, Color(0.86, 0.87, 0.82))
			f.floor = _t(S.EPOXY, Color(0.62, 0.64, 0.62))
		"wd_vault":
			f.wall = _t(S.METAL_PANEL, Color(0.52, 0.54, 0.56))
			f.floor = _t(S.DIAMOND_PLATE, Color(0.52, 0.53, 0.55))
			f.ceiling = _t(S.METAL_DECK, Color(0.60, 0.61, 0.62))
		"wd_grow":
			f.wall = _t(S.METAL_PANEL, Color(0.86, 0.78, 0.88))
			f.floor = _t(S.EPOXY, Color(0.70, 0.66, 0.72))
			f.ceiling = _t(S.METAL_DECK, Color(0.78, 0.68, 0.82))
		"wd_dry":
			f.wall = _t(S.METAL_PANEL, Color(0.62, 0.60, 0.56))
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.46, 0.45, 0.43))
			f.ceiling = _t(S.METAL_DECK, Color(0.44, 0.43, 0.42))
		"wd_restroom":
			_low(f, S.TILE_SQUARE, Color(0.56, 0.72, 0.56) if theme >= WeedShop.DEPOT else Color(0.62, 0.46, 0.70), 2.1)
			f.floor = _t(S.TILE_MOSAIC, pick(TILES))


## Police stations: plain paint over block with a band of the department's color; where people are locked up everything can be hosed down.
func _justice(f: Dictionary, role: String) -> void:
	var n := int(ward.i)
	var bars: bool = ward.k in Justice.JAILS or ward.k == Hospital.SHUT
	var pale := [Color(0.88, 0.86, 0.79), Color(0.86, 0.87, 0.85), Color(0.90, 0.88, 0.82), Color(0.83, 0.86, 0.86)][n % 4] as Color
	var band := [Color(0.42, 0.50, 0.62), Color(0.56, 0.56, 0.54), Color(0.48, 0.58, 0.54), Color(0.62, 0.54, 0.44), Color(0.36, 0.42, 0.52)][n % 5] as Color
	var tiles := [_t(S.VCT, Color(0.76, 0.74, 0.69)), _t(S.VCT, Color(0.70, 0.72, 0.73)), _t(S.TERRAZZO, Color(0.74, 0.71, 0.66)), _t(S.VCT, Color(0.68, 0.64, 0.57))][n / 2 % 4] as Color
	f.wall = _t(S.CMU_PAINTED if bars or n % 3 == 0 else S.PAINT, pale)
	f.ceiling = _t(S.CEILING_2X4, WHITE)
	f.floor = tiles
	f.skirt = SKIRT_GREY
	match role.trim_prefix("pd_"):
		"lobby", "counter":
			_low(f, S.PAINT if not bars else S.CMU_PAINTED, band, 1.05)
			f.floor = _t(S.TILE_LARGE, [Color(0.70, 0.67, 0.61), Color(0.60, 0.62, 0.63), Color(0.66, 0.60, 0.52)][n % 3])
		"hall":
			_low(f, S.CMU_PAINTED if bars else S.PAINT, band, 1.05)
		"cell", "holding", "day", "booking", "search", "sally", "property", "keys":
			f.wall = _t(S.CMU_PAINTED, pale)
			_low(f, S.CMU_PAINTED, band.lerp(pale, 0.25), 1.35)
			f.floor = _t(S.EPOXY if n % 2 == 0 else S.CONCRETE_FLOOR, Color(0.60, 0.61, 0.60))
			f.ceiling = _t(S.PAINT, Color(0.86, 0.86, 0.84))
			f.skirt = SKIRT_NONE
		"armory", "evidence", "storage", "store", "factory", "shop", "gear", "pantry", "ballistics", "laundry":
			f.wall = _t(S.CMU_PAINTED, Color(0.82, 0.81, 0.77))
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.64, 0.63, 0.61))
			f.ceiling = _t(S.METAL_DECK, Color(0.78, 0.79, 0.80)) if role in ["pd_store", "pd_factory", "pd_laundry", "pd_gear"] else f.ceiling
			f.skirt = SKIRT_NONE
		"gym":
			f.wall = _t(S.CMU_PAINTED, pale)
			_low(f, S.CMU_PAINTED, band, 1.8)
			f.floor = _t(S.LAMINATE, Color(0.80, 0.66, 0.46))
			f.ceiling = _t(S.METAL_DECK, Color(0.84, 0.84, 0.82))
		"dorm", "bunk", "weights", "mats":
			_low(f, S.CMU_PAINTED if bars else S.PAINT, band, 1.2)
			f.floor = _t(S.VCT, Color(0.62, 0.62, 0.60)) if role != "pd_mats" else _t(S.EPOXY, Color(0.50, 0.52, 0.54))
		"interview", "watch":
			f.wall = _t(S.CARPET_TILES, Color(0.56, 0.58, 0.62)) if n % 4 == 1 else _t(S.PAINT, Color(0.74, 0.76, 0.76))
			f.floor = _t(S.CARPET_TILES, Color(0.34, 0.36, 0.40))
		"dispatch", "control":
			f.wall = _t(S.PAINT, Color(0.44, 0.50, 0.58))
			f.floor = _t(S.CARPET_TILES, Color(0.28, 0.32, 0.38))
		"squad", "detective", "chief", "meeting", "briefing", "class", "case", "report", "records", "council", "library", "lawbooks", "computers", "group":
			f.floor = _t(S.CARPET_TILES, [Color(0.36, 0.40, 0.48), Color(0.44, 0.42, 0.40), Color(0.38, 0.42, 0.40)][n % 3]) if not bars or role in ["pd_chief", "pd_council", "pd_meeting"] else tiles
			if role in ["pd_squad", "pd_briefing", "pd_detective"]:
				_low(f, S.PAINT, band, 1.0)
		"restroom", "shower", "locker", "kitchen":
			_low(f, [S.TILE_SQUARE, S.TILE_SUBWAY, S.TILE_BAND][n % 3], [Color(0.84, 0.86, 0.85), Color(0.74, 0.80, 0.82), Color(0.84, 0.80, 0.70)][n % 3], 1.7)
			f.floor = _t(S.TILE_MOSAIC, [Color(0.60, 0.62, 0.63), Color(0.66, 0.62, 0.55)][n % 2])
		"clinic", "meds", "dentist", "infirmary", "lab":
			f.wall = _t(S.PAINT, Color(0.88, 0.90, 0.89))
			f.floor = _t(S.VCT, Color(0.74, 0.77, 0.77))


## Fire stations: everything can be hosed down where the engines are, and where the crew lives it looks like a clubhouse with one
## wall in the color of the engines.
func _fire(f: Dictionary, role: String) -> void:
	var n := absi(hash([ward.x, ward.y0, "rooms"])) % 5040
	var tin: bool = str(ward.get("l", "")).begins_with("metal")
	var pale := [Color(0.90, 0.88, 0.82), Color(0.86, 0.87, 0.84), Color(0.88, 0.84, 0.75), Color(0.84, 0.86, 0.87)][n % 4] as Color
	var band := [Color(0.60, 0.16, 0.13), Color(0.56, 0.18, 0.14), Color(0.42, 0.44, 0.46), Color(0.24, 0.30, 0.40)][n / 4 % 4] as Color
	f.wall = _t(S.CMU_PAINTED if n / 16 % 3 == 0 else S.PAINT, pale)
	f.floor = _t(S.VCT, [Color(0.74, 0.71, 0.66), Color(0.68, 0.70, 0.71), Color(0.70, 0.64, 0.55)][n / 5 % 3])
	f.skirt = SKIRT_GREY
	match role.trim_prefix("fs_"):
		"bay":
			f.wall = _t(S.CMU_PAINTED, Color(0.88, 0.87, 0.83)) if not tin else _t(S.BOX_RIB, Color(0.86, 0.86, 0.83))
			_low(f, S.CMU_PAINTED, band, 1.25)
			f.floor = _t([S.EPOXY, S.CONCRETE_FLOOR, S.EPOXY][n % 3], [Color(0.60, 0.61, 0.62), Color(0.66, 0.65, 0.62), Color(0.56, 0.50, 0.46)][n / 3 % 3])
			f.ceiling = _t(S.METAL_DECK, Color(0.86, 0.86, 0.84))
			f.skirt = SKIRT_NONE
		"gear", "air", "shop", "hose", "store", "laundry":
			f.wall = _t(S.CMU_PAINTED, pale)
			f.floor = _t(S.CONCRETE_FLOOR if n % 2 else S.EPOXY, Color(0.62, 0.62, 0.60))
			f.ceiling = _t(S.METAL_DECK, Color(0.84, 0.84, 0.82)) if role in ["fs_gear", "fs_hose", "fs_shop"] else f.ceiling
			f.skirt = SKIRT_NONE
		"lobby", "hall":
			_low(f, [S.CMU_PAINTED, S.RAISED_PANEL, S.PAINT][n / 7 % 3], [band, Color(0.44, 0.29, 0.18), band][n / 7 % 3], 1.05)
			f.floor = [_t(S.TERRAZZO, Color(0.76, 0.72, 0.66)), _t(S.TILE_LARGE, Color(0.64, 0.60, 0.54)), _t(S.CHECKER, Color(0.90, 0.88, 0.84))][n / 11 % 3]
		"rest", "shower":
			_low(f, S.TILE_SUBWAY if n % 2 else S.TILE_SQUARE, [Color(0.90, 0.89, 0.86), Color(0.66, 0.26, 0.22), Color(0.72, 0.78, 0.80)][n / 7 % 3], 1.7)
			f.floor = _t(S.TILE_MOSAIC, Color(0.60, 0.60, 0.58))
			f.ceiling = _t(S.PAINT, WHITE)
		"kitchen":
			f.floor = _t(S.CHECKER, Color(0.92, 0.90, 0.86)) if n % 3 == 0 else _t(S.VCT, Color(0.72, 0.62, 0.50))
			f.wall = _t(S.PAINT, [Color(0.88, 0.80, 0.62), Color(0.80, 0.84, 0.80), pale][n / 9 % 3])
			_low(f, S.BEADBOARD, WHITE if n % 2 else band, 0.95)
		"day":
			f.wall = _t(S.WOOD_PANEL, Color(0.54, 0.37, 0.23)) if n % 3 == 0 else _t(S.PAINT, pale)
			f.floor = _t(S.CARPET_LOOP, [Color(0.42, 0.36, 0.32), Color(0.36, 0.40, 0.46), Color(0.46, 0.26, 0.22)][n / 9 % 3])
		"bunk":
			f.wall = _t(S.PAINT, [Color(0.66, 0.72, 0.76), Color(0.74, 0.72, 0.64), pale][n / 9 % 3])
			f.floor = _t(S.CARPET_TILES, Color(0.40, 0.42, 0.46)) if n % 2 else _t(wood_floor, wood)
		"gym":
			_low(f, S.PAINT, band, 1.4)
			f.floor = _t(S.EPOXY, Color(0.26, 0.27, 0.29))
		"class", "meeting", "office":
			f.floor = _t(S.CARPET_TILES, [Color(0.40, 0.42, 0.46), Color(0.48, 0.40, 0.34), Color(0.38, 0.30, 0.30)][n / 9 % 3])
			if role == "fs_meeting" and n % 2:
				_low(f, S.WOOD_PANEL, Color(0.52, 0.36, 0.22), 1.1)
		"watch":
			f.wall = _t(S.PAINT, Color(0.60, 0.66, 0.70))
			f.floor = _t(S.CARPET_TILES, Color(0.30, 0.33, 0.38))


## The armed forces: two colors of paint on every wall, floors to be waxed on Friday, bare steel over the halls.
func _army(f: Dictionary, role: String) -> void:
	var n := absi(hash([ward.base, ward.a, "rooms"] if String(ward.base) != "" else [ward.x, ward.y0, "rooms"])) % 5040
	var tin: bool = str(ward.get("l", "")).begins_with("metal")
	var pale := [Color(0.87, 0.85, 0.76), Color(0.84, 0.86, 0.82), Color(0.88, 0.86, 0.80), Color(0.80, 0.84, 0.80)][n % 4] as Color
	var band := {"f": Color(0.36, 0.46, 0.58), "c": Color(0.30, 0.42, 0.56), "n": Color(0.36, 0.44, 0.52)}.get(String(ward.a), [Color(0.44, 0.50, 0.38), Color(0.58, 0.50, 0.36), Color(0.50, 0.55, 0.45)][n / 4 % 3]) as Color
	f.wall = _t(S.BLOCK_SMOOTH if n % 3 or ward.k in ["barracks", "motor", "armory"] else S.PAINT, pale)
	f.floor = _t(S.VCT, [Color(0.74, 0.71, 0.66), Color(0.62, 0.66, 0.60), Color(0.68, 0.70, 0.71)][n / 5 % 3])
	f.skirt = SKIRT_GREY
	match role.trim_prefix("mb_"):
		"motor", "hangar", "boats", "warehouse", "storage", "ammo":
			f.wall = _t(S.BOX_RIB, Color(0.84, 0.84, 0.80)) if tin else _t(S.BLOCK_SMOOTH, Color(0.86, 0.85, 0.79))
			if not tin:
				_low(f, S.BLOCK_SMOOTH, band, 1.25)
			f.floor = _t(S.EPOXY, Color(0.74, 0.75, 0.75)) if role in ["mb_hangar", "mb_boats"] else _t(S.CONCRETE_FLOOR, Color(0.64, 0.63, 0.60))
			f.ceiling = _t(S.METAL_DECK, Color(0.86, 0.86, 0.83))
			f.skirt = SKIRT_NONE
		"drill":
			_low(f, S.BLOCK_SMOOTH, band, 1.6)
			f.floor = _t(S.EPOXY, Color(0.66, 0.58, 0.46)) if n % 2 else _t(wood_floor, wood)
			f.ceiling = _t(S.METAL_DECK, Color(0.86, 0.86, 0.83))
			f.skirt = SKIRT_NONE
		"gym":
			_low(f, S.BLOCK_SMOOTH, band, 1.8)
			f.floor = _t(wood_floor, Color(0.80, 0.62, 0.40))
			f.ceiling = _t(S.METAL_DECK, Color(0.86, 0.86, 0.83))
		"messhall", "kitchen", "galley", "pantry":
			_low(f, S.TILE_SQUARE, [Color(0.86, 0.84, 0.76), band.lightened(0.3)][n / 7 % 2], 1.3)
			f.floor = _t(S.TILE_LARGE, Color(0.60, 0.46, 0.38)) if role != "mb_galley" else _t(S.CHECKER, Color(0.88, 0.86, 0.80))
		"openbay", "bunk", "locker", "laundry":
			_low(f, S.BLOCK_SMOOTH, band, 1.25)
			f.floor = _t(S.VCT, Color(0.60, 0.50, 0.40) if n % 2 else Color(0.66, 0.67, 0.64))
			f.ceiling = _t(S.PAINT, WHITE)
		"rest", "shower":
			_low(f, S.TILE_SQUARE, [Color(0.86, 0.86, 0.80), Color(0.70, 0.76, 0.70)][n / 7 % 2], 1.8)
			f.floor = _t(S.TILE_MOSAIC, Color(0.58, 0.59, 0.56))
			f.ceiling = _t(S.PAINT, WHITE)
		"arms", "supply", "gear", "shop", "lab", "store":
			f.wall = _t(S.BLOCK_SMOOTH, pale)
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.62, 0.62, 0.59))
			f.ceiling = _t(S.PAINT, WHITE) if n % 2 else f.ceiling
		"chapel", "clubhall", "chaplain":
			_low(f, S.WOOD_PANEL, Color(0.50, 0.34, 0.21), 1.1)
			f.floor = _t(S.CARPET_LOOP, Color(0.46, 0.22, 0.19) if role != "mb_clubhall" else Color(0.32, 0.34, 0.30))
		"lobby", "hall":
			_low(f, S.BLOCK_SMOOTH if n % 2 else S.WOOD_PANEL, band if n % 2 else Color(0.46, 0.31, 0.19), 1.1)
			f.floor = _t(S.TERRAZZO, Color(0.72, 0.69, 0.62)) if n / 3 % 2 else _t(S.VCT, Color(0.66, 0.62, 0.54))
		"ops", "radio":
			f.wall = _t(S.PAINT, Color(0.54, 0.60, 0.62))
			f.floor = _t(S.CARPET_TILES, Color(0.27, 0.30, 0.33))
		"day", "brief", "class", "office":
			f.floor = _t(S.CARPET_TILES, [Color(0.38, 0.41, 0.36), Color(0.44, 0.38, 0.32), Color(0.34, 0.38, 0.44)][n / 9 % 3])
		"weights":
			_low(f, S.PAINT, band, 1.4)
			f.floor = _t(S.EPOXY, Color(0.26, 0.27, 0.28))


## Airports: floors for a million suitcases in the halls, tin and concrete in the hangars, carpet where pilots wait.
func _airport(f: Dictionary, role: String) -> void:
	var n := absi(hash([ward.x, ward.y0, "rooms"])) % 5040
	var hue: Color = Airports.colors(ward)[0]
	var tin: bool = str(ward.l).begins_with("metal")
	var pale := [Color(0.90, 0.90, 0.87), Color(0.87, 0.88, 0.88), Color(0.90, 0.87, 0.80), Color(0.85, 0.87, 0.84)][n % 4] as Color
	var carpet_ := hue.lerp(Color(0.44, 0.44, 0.46), 0.55)
	f.wall = _t(S.PAINT, pale)
	f.floor = _t(S.CARPET_TILES, [Color(0.40, 0.42, 0.46), Color(0.46, 0.41, 0.36), Color(0.36, 0.38, 0.40)][n / 4 % 3])
	f.skirt = SKIRT_GREY
	match role.trim_prefix("ap_"):
		"ticket", "land", "whole", "claim", "security", "court":
			f.floor = [_t(S.TERRAZZO, Color(0.80, 0.78, 0.73)), _t(S.TILE_LARGE, Color(0.72, 0.71, 0.68)), _t(S.TERRAZZO, Color(0.70, 0.71, 0.72))][n / 7 % 3]
			f.ceiling = _t(S.CEILING_BOARDS, Color(0.74, 0.58, 0.40)) if n % 3 == 0 else _t(S.CEILING_2X4, WHITE)
			if n / 3 % 3 == 0:
				_low(f, S.METAL_PANEL, Color(0.70, 0.72, 0.74), 1.1)
		"gates", "waiting", "lounge":
			f.floor = _t([S.CARPET_GEO, S.CARPET_HOTEL, S.CARPET_LOOP][n / 7 % 3], carpet_)
			f.ceiling = _t(S.CEILING_2X4, WHITE)
			if role == "ap_lounge":
				f.wall = _t(S.WOOD_SLATS, Color(0.60, 0.44, 0.30)) if n % 2 else _t(S.WP_GRASSCLOTH, pale.darkened(0.1))
		"shop", "food", "bar":
			f.wall = pick([_t(S.PAINT, hue.lerp(pale, 0.35)), _t(S.TILE_SUBWAY, Color(0.90, 0.89, 0.86)), _t(S.WOOD_SLATS, Color(0.56, 0.41, 0.27)), _t(S.BRICK, pick(BRICKS))])
			f.floor = _t(S.TILE_LARGE, Color(0.56, 0.54, 0.51)) if role != "ap_shop" else _t(S.LAMINATE, wood)
		"rest":
			_low(f, S.TILE_SQUARE if n % 2 else S.TILE_SUBWAY, [Color(0.88, 0.88, 0.85), Color(0.68, 0.76, 0.80), Color(0.80, 0.76, 0.68)][n / 7 % 3], 2.0)
			f.floor = _t(S.TILE_MOSAIC, Color(0.58, 0.59, 0.60))
		"hangar", "tunit":
			var roll := rng.randf()
			f.wall = _t(S.CORRUGATED, Color(0.72, 0.73, 0.73)) if roll < 0.35 else _t(S.BOX_RIB, Color(0.88, 0.88, 0.85)) if roll < 0.75 or tin else _t(S.CMU_PAINTED, pale)
			f.floor = _t(S.EPOXY, Color(0.66, 0.67, 0.67)) if n % 5 == 0 else _t(S.CONCRETE_FLOOR, Color(0.66, 0.65, 0.62))
			f.ceiling = _t(S.METAL_DECK, Color(0.84, 0.84, 0.82))
			f.skirt = SKIRT_NONE
		"museum":
			f.wall = _t(S.BOX_RIB, Color(0.86, 0.86, 0.83)) if tin else _t(S.PAINT, pale)
			f.floor = _t(S.EPOXY, Color(0.60, 0.62, 0.64))
			f.ceiling = _t(S.METAL_DECK, Color(0.84, 0.84, 0.82))
			f.skirt = SKIRT_NONE
		"cargo", "bags":
			f.wall = _t(S.CMU_PAINTED, pale)
			_low(f, S.CMU_PAINTED, Color(0.86, 0.68, 0.16) if n % 2 else hue, 1.0)
			f.floor = _t(S.CONCRETE_FLOOR, Color(0.60, 0.59, 0.57))
			f.ceiling = _t(S.METAL_DECK, Color(0.80, 0.80, 0.79))
			f.skirt = SKIRT_NONE
		"store", "crew":
			f.wall = _t(S.CMU_PAINTED if n % 2 else S.PAINT, pale)
			f.floor = _t(S.VCT, Color(0.70, 0.69, 0.66)) if role == "ap_crew" else _t(S.CONCRETE_FLOOR, Color(0.62, 0.61, 0.59))
		"fbo", "pilots":
			f.wall = [_t(S.PAINT, pale), _t(S.WOOD_PANEL, Color(0.56, 0.38, 0.23)), _t(S.LEDGESTONE, Color(0.64, 0.59, 0.51)), _t(S.PAINT, hue.lerp(pale, 0.7))][n / 7 % 4]
			f.floor = _t(S.TILE_LARGE, Color(0.62, 0.56, 0.48)) if role == "ap_fbo" and n % 2 else _t(S.CARPET_LOOP, carpet_)
		"ops", "sim":
			f.wall = _t(S.PAINT, Color(0.56, 0.62, 0.66))


## A hotel: carpets that hide everything, paper on the walls, one look for all its guest rooms. Motels have paneling or paint
## that was a bargain, lodges pine.
func _hotel(f: Dictionary, role: String) -> void:
	var n := absi(hash([ward.x, ward.y0, "rooms"])) % 5040
	var c := Hotels.colors(ward)
	var second: Color = c[2]
	var lodge: bool = ward.l in ["log", "knotty", "alpine"]
	var motel: bool = ward.k == "m"
	var pale := [Color(0.90, 0.87, 0.79), Color(0.86, 0.84, 0.79), Color(0.84, 0.86, 0.83), Color(0.91, 0.86, 0.76)][n % 4] as Color
	var hue := (c[0] as Color).lerp(Color(0.50, 0.45, 0.42), 0.6)
	var pine := _t(S.KNOTTY_PINE, Color(0.74, 0.54, 0.33))
	var dark := Color(0.40, 0.26, 0.17)
	f.ceiling = _t(S.POPCORN if motel or n % 3 == 0 else S.PAINT, WHITE)
	f.wall = _t(S.PAINT if n % 2 else S.KNOCKDOWN, pale)
	f.floor = _t(S.CARPET_HOTEL if n % 3 else S.CARPET_LOOP, hue)
	f.skirt = SKIRT_WOOD if lodge or n % 2 else SKIRT_WHITE
	match role.trim_prefix("ho_"):
		"motel", "king", "queens", "suite", "innroom", "guest", "front":
			f.floor = _t([S.CARPET, S.CARPET_LOOP, S.CARPET_HOTEL][n / 4 % 3], [hue.lightened(0.3), Color(0.64, 0.56, 0.45), Color(0.50, 0.59, 0.61), Color(0.66, 0.41, 0.37)][n / 12 % 4])
			if lodge:
				f.wall = pine
				f.ceiling = _t(S.PAINT, WHITE)
			elif motel:
				f.wall = [_t(S.WOOD_PANEL, Color(0.56, 0.38, 0.23)), _t(S.PAINT, pale), _t(S.WP_STRIPE, pale), _t(S.CMU_PAINTED, pale), _t(S.KNOCKDOWN, pale), pine][n / 48 % 6]
			elif ward.k == "i":
				f.wall = pick([_t(S.WP_ROSES, pick(PAPERS)), _t(S.WP_STRIPE, pick(PAPERS)), _t(S.WP_DAMASK, pick(PAPERS)), _t(S.PAINT, pick(PAINTS))])
				f.floor = _t(wood_floor, wood)
			elif n / 48 % 3 == 0:
				f.wall = _t(S.WP_GRASSCLOTH, pale)
			if role == "ho_front":
				f.floor = _t(S.LINOLEUM if n % 2 else S.VCT, Color(0.70, 0.64, 0.53))
		"bath", "rest":
			f.floor = [_t(S.TILE_MOSAIC, Color(0.72, 0.72, 0.68)), _t(S.TILE_SQUARE, Color(0.80, 0.77, 0.70)), _t(S.CHECKER, Color(0.90, 0.90, 0.88)), _t(S.TILE_LARGE, Color(0.66, 0.62, 0.55))][n / 7 % 4]
			f.wall = _t(S.PAINT, pale)
			_low(f, S.TILE_SQUARE if n % 2 else S.TILE_SUBWAY, [Color(0.90, 0.89, 0.85), Color(0.86, 0.74, 0.68), Color(0.66, 0.78, 0.76), Color(0.88, 0.84, 0.72)][(n / 28 % 4) if motel else 0], 1.5)
			f.ceiling = _t(S.PAINT, WHITE)
		"hall":
			f.wall = pine if lodge else _t([S.WP_STRIPE, S.WP_GRASSCLOTH, S.PAINT, S.WP_DAMASK][n / 9 % 4], pale)
			f.floor = _t(S.CARPET_HOTEL if n % 4 else S.CARPET_GEO, hue)
			if n % 3 == 0 and not lodge:
				_low(f, S.RAISED_PANEL, dark if n % 2 else WHITE, 0.95)
		"lobby", "parlor", "bar":
			f.floor = [_t(S.TILE_LARGE, Color(0.72, 0.66, 0.57)), _t(S.MARBLE, Color(0.84, 0.80, 0.73)), _t(S.CARPET_HOTEL, hue), _t(S.LAMINATE, dark.lightened(0.2)), _t(S.TERRAZZO, Color(0.76, 0.72, 0.65))][n / 11 % 5]
			f.ceiling = _t(S.COFFERED, WHITE) if ward.k in ["h", "r"] and n % 2 else _t(S.PAINT, WHITE)
			f.wall = [_t(S.PAINT, pale), _t(S.WOOD_SLATS, Color(0.60, 0.44, 0.30)), _t(S.WP_GRASSCLOTH, pale.darkened(0.08)), _t(S.LEDGESTONE, Color(0.64, 0.59, 0.51))][n / 55 % 4]
			if ward.k == "i" or role == "ho_parlor":
				f.floor = _t(wood_floor, wood)
				f.wall = _t(S.WP_DAMASK, pick(PAPERS))
				_low(f, S.RAISED_PANEL, dark if n % 2 else WHITE, 0.95)
			elif role == "ho_bar":
				f.wall = _t(S.WOOD_PANEL, dark.lightened(0.05))
				f.floor = _t(wood_floor, dark.lightened(0.12))
			if lodge:
				f.wall = pine
				f.ceiling = _t(S.WIDE_PLANK, Color(0.60, 0.44, 0.29))
		"breakfast", "market":
			f.floor = _t(S.TILE_LARGE if n % 2 else S.VCT, Color(0.76, 0.71, 0.62))
			f.wall = _t(S.PAINT, second.lerp(pale, 0.72))
		"restaurant", "dining", "ballroom", "meeting":
			f.floor = _t(S.CARPET_HOTEL if n % 3 else S.CARPET_GEO, hue)
			f.wall = [_t(S.WP_DAMASK, pale), _t(S.PAINT, pale), _t(S.WP_GRASSCLOTH, pale.darkened(0.06))][n / 13 % 3]
			_low(f, S.RAISED_PANEL, dark if n % 2 else WHITE, 1.0)
			f.ceiling = _t(S.COFFERED if n % 2 else S.CEILING_2X2, WHITE)
		"casino":
			f.floor = _t(S.CARPET_ARCADE if n % 2 else S.CARPET_HOTEL, [Color(0.56, 0.20, 0.25), Color(0.30, 0.27, 0.56), Color(0.62, 0.34, 0.18)][n / 5 % 3])
			f.wall = _t(S.WP_DECO if n % 2 else S.WP_DAMASK, Color(0.62, 0.40, 0.35) if n % 3 else Color(0.42, 0.36, 0.56))
			f.ceiling = _t(S.CEILING_2X2, Color(0.56, 0.50, 0.50))
			f.skirt = SKIRT_DARK
		"arcade":
			f.floor = _t(S.CARPET_ARCADE, Color(0.16, 0.15, 0.30))
			f.wall = _t(S.PAINT, Color(0.24, 0.20, 0.40))
			f.ceiling = _t(S.CEILING_2X4, Color(0.26, 0.26, 0.30))
		"pool", "water":
			_low(f, S.TILE_SQUARE, Color(0.52, 0.74, 0.80), 1.5)
			f.wall = _t(S.PAINT, Color(0.86, 0.90, 0.90)) if not lodge else _t(S.WIDE_PLANK, Color(0.74, 0.66, 0.54))
			f.floor = _t(S.TILE_MOSAIC, Color(0.72, 0.70, 0.64))
			f.ceiling = _t(S.METAL_DECK if role == "ho_water" else S.PAINT, Color(0.88, 0.90, 0.90))
		"kitchen", "laundry", "linen", "ice", "nook", "luggage", "security":
			f.floor = _t(S.VCT if role != "ho_kitchen" else S.TERRACOTTA_FLOOR, Color(0.72, 0.70, 0.65) if role != "ho_kitchen" else Color(0.52, 0.34, 0.27))
			f.wall = _t(S.TILE_SQUARE if role == "ho_kitchen" else S.PAINT, Color(0.88, 0.88, 0.85))
			f.ceiling = _t(S.CEILING_2X4, WHITE)
			f.skirt = SKIRT_DARK
		"gym":
			f.floor = _t(S.RUBBER, Color(0.30, 0.31, 0.33))
			f.ceiling = _t(S.CEILING_2X2, WHITE)
		_:
			f.floor = _t(S.CARPET_TILES, Color(0.42, 0.42, 0.44))
			f.ceiling = _t(S.CEILING_2X4, WHITE)


# ------------------------------------------------------------------ apartments

const DINGY := [Color(0.80, 0.76, 0.64), Color(0.72, 0.74, 0.66), Color(0.76, 0.68, 0.60), Color(0.68, 0.72, 0.72), Color(0.82, 0.78, 0.70), Color(0.74, 0.70, 0.56)]
const BEIGES := [Color(0.90, 0.87, 0.80), Color(0.88, 0.86, 0.82), Color(0.86, 0.82, 0.73), Color(0.84, 0.85, 0.83), Color(0.90, 0.88, 0.86), Color(0.82, 0.84, 0.80)]
const CRISP := [Color(0.94, 0.94, 0.92), Color(0.86, 0.85, 0.82), Color(0.90, 0.89, 0.86), Color(0.80, 0.81, 0.80)]
const DEEP_PAINTS := [Color(0.22, 0.28, 0.32), Color(0.24, 0.32, 0.28), Color(0.34, 0.24, 0.24), Color(0.30, 0.30, 0.33), Color(0.46, 0.40, 0.34), Color(0.20, 0.24, 0.36)]
const DINGY_CARPETS := [Color(0.48, 0.42, 0.34), Color(0.40, 0.42, 0.36), Color(0.46, 0.36, 0.32), Color(0.38, 0.40, 0.44), Color(0.52, 0.46, 0.34)]
const OAKS := [Color(0.74, 0.62, 0.46), Color(0.66, 0.54, 0.40), Color(0.60, 0.55, 0.48), Color(0.80, 0.70, 0.56)]


## The building has apartments of a level (Apartments.note()): its paints and woodwork are chosen to go with that.
func live_in(apt: Dictionary) -> void:
	level = apt.level
	modern = level == Apartments.FANCY and apt.year > 1950
	worn = level == Apartments.SHABBY
	paint = []
	for n in 4:
		paint.append(pick([DINGY, BEIGES, CRISP][level]))
	var dark := level == Apartments.FANCY and rng.randf() < 0.4
	trim = Surfaces.tint(S.F_PAINTED, [Color(0.78, 0.74, 0.64), WHITE, WHITE][level]) if not dark else Surfaces.tint(S.F_PAINTED, Color(0.20, 0.20, 0.21))
	skirt = [SKIRT_DARK, SKIRT_WHITE, SKIRT_WHITE][level] if not dark else SKIRT_DARK
	if level < Apartments.FANCY and rng.randf() < 0.3:
		trim = Surfaces.tint(S.F_WOOD, wood)
		skirt = SKIRT_WOOD


## What a flat is done in: the same in all its rooms.
func _home_of(which: int) -> Array:
	if not _homes.has(which):
		match level:
			Apartments.SHABBY:
				_homes[which] = [rng.randi(), _t(S.CARPET_WORN, pick(DINGY_CARPETS)), pick([_t(S.LINO_TORN, pick(VCT)), _t(S.VCT_BROKEN, pick(VCT)), _t(S.OLD_PLANKS, wood)]), pick(paint), pick(DINGY)]
			Apartments.NORMAL:
				_homes[which] = [rng.randi(), _t(pick([S.CARPET_FLECK, S.CARPET_FLECK, S.CARPET]), pick(CARPETS)), pick([_t(S.PLANK_VINYL, pick(OAKS)), _t(S.LINO_MOSAIC, pick(VCT)), _t(S.PLANK_VINYL, wood), _t(S.LINOLEUM, pick(VCT))]), pick(paint), pick(PAINTS)]
			_:
				_homes[which] = [rng.randi(), _t(pick([S.CARPET_WAVES, S.CARPET_LOOP]), pick([Color(0.66, 0.63, 0.58), Color(0.46, 0.47, 0.49), Color(0.40, 0.44, 0.48), Color(0.72, 0.68, 0.60)])),
					pick([_t(S.OAK_PALE, pick(OAKS)), _t(S.OAK_PALE, Color(0.80, 0.72, 0.60)), _t(S.HERRINGBONE, pick(OAKS)), _t(S.CONCRETE_FLOOR, Color(0.66, 0.65, 0.63))]), pick(paint), pick(DEEP_PAINTS)]
	return _homes[which]


func _apartment(f: Dictionary, role: String, which: int) -> void:
	match level:
		Apartments.SHABBY: _shabby(f, role, _home_of(which))
		Apartments.NORMAL: _ordinary(f, role, _home_of(which))
		_: _fancy(f, role, _home_of(which))


func _shabby(f: Dictionary, role: String, look: Array) -> void:
	var roll := rng.randf()
	f.ceiling = _t([S.POPCORN, S.PLASTER_CRACKED, S.WALL_STAINED][int(look[0]) % 3], Color(0.86, 0.83, 0.74))
	f.wall = _t(S.WALL_STAINED if roll < 0.5 else S.PLASTER_CRACKED if roll < 0.7 else S.PAINT, look[3])
	f.floor = look[1]
	match role:
		"living", "apartment", "bedroom", "dining":
			if roll > 0.62:
				f.wall = pick([_t(S.WP_PEELING, pick(PAPERS)), _t(S.WP_PEELING, pick(DINGY)), _t(S.WOOD_PANEL, Color(0.50, 0.37, 0.25)), _t(S.WALL_STAINED, look[4])])
			if role != "bedroom" and int(look[0]) % 3 == 0:
				f.floor = look[2]
		"kitchen", "foyer", "closet", "stair":
			f.floor = look[2]
			if role == "stair":
				f.wall = _t(S.CMU_PAINTED, pick(DINGY))
				f.skirt = SKIRT_NONE
		"bathroom", "restroom":
			_low(f, pick([S.TILE_SQUARE, S.TILE_SQUARE, S.TILE_BAND]), pick([Color(0.82, 0.64, 0.62), Color(0.62, 0.72, 0.60), Color(0.80, 0.76, 0.62), Color(0.60, 0.72, 0.74)]), pick([1.2, 1.5]))
			f.floor = pick([_t(S.LINO_TORN, pick(VCT)), _t(S.VCT_BROKEN, pick(VCT)), _t(S.TILE_MOSAIC, Color(0.62, 0.60, 0.54))])
			f.skirt = SKIRT_NONE
		"corridor_apartment":
			f.wall = _t(pick([S.WALL_STAINED, S.WALL_STAINED, S.CMU_PAINTED, S.WP_PEELING]), pick(DINGY))
			if roll < 0.7:
				_low(f, pick([S.PAINT, S.WALL_STAINED, S.CMU_PAINTED]), pick([Color(0.40, 0.46, 0.40), Color(0.46, 0.34, 0.28), Color(0.36, 0.42, 0.48), Color(0.52, 0.48, 0.36)]), 1.15)
			f.floor = pick([_t(S.VCT_BROKEN, pick(VCT)), _t(S.CARPET_WORN, pick(DINGY_CARPETS)), _t(S.LINO_TORN, pick(VCT))])
			f.skirt = SKIRT_DARK
		"ax_mail", "ax_laundry", "ax_junk":
			f.wall = _t(pick([S.CMU_PAINTED, S.WALL_STAINED]), pick(DINGY))
			f.floor = _t(S.VCT_BROKEN, pick(VCT)) if role != "ax_junk" else _t(S.CONCRETE_CRACKED, GREY)
			f.skirt = SKIRT_DARK


func _ordinary(f: Dictionary, role: String, look: Array) -> void:
	var roll := rng.randf()
	f.ceiling = _t([S.POPCORN, S.PAINT, S.KNOCKDOWN][int(look[0]) % 3], WHITE)
	f.wall = _t([S.ORANGE_PEEL, S.PAINT, S.KNOCKDOWN][int(look[0]) / 3 % 3], look[3])
	f.floor = look[1]
	match role:
		"living", "apartment", "bedroom", "dining", "foyer":
			if roll < 0.2:
				f.wall = _t(S.PAINT, look[4])                 # somebody painted
			elif roll < 0.32:
				_low(f, S.WAINSCOT, WHITE, 0.95)
			elif roll < 0.42:
				f.wall = _t(pick(HOME_PAPERS), pick(PAPERS))
			if role in ["living", "apartment", "dining", "foyer"] and int(look[0]) % 2 == 0 and roundi((look[2] as Color).a * 255.0) == S.PLANK_VINYL:
				f.floor = look[2]
		"kitchen", "closet":
			f.floor = look[2]
			if role == "kitchen" and roll < 0.3:
				f.floor = _t(S.LINO_MOSAIC, pick(VCT))
		"stair":
			f.floor = _t(S.CARPET_HALL, pick(CARPETS))
		"bathroom", "restroom":
			_low(f, pick([S.TILE_SQUARE, S.TILE_SUBWAY]), pick([Color(0.90, 0.90, 0.87), Color(0.84, 0.80, 0.70), Color(0.74, 0.82, 0.82)]), pick([1.2, 1.5]))
			f.floor = pick([_t(S.LINO_MOSAIC, pick(VCT)), _t(S.TILE_LARGE, pick(TILES)), _t(S.PLANK_VINYL, pick(OAKS))])
			f.skirt = SKIRT_NONE
		"corridor_apartment":
			f.wall = _t(pick([S.ORANGE_PEEL, S.PAINT, S.WP_PINSTRIPE, S.WP_GRASSCLOTH]), pick(BEIGES))
			if roll < 0.65:
				_low(f, S.WAINSCOT, WHITE if roll < 0.45 else wood, 0.95)
			f.floor = _t(S.CARPET_HALL, pick([Color(0.42, 0.22, 0.22), Color(0.28, 0.34, 0.44), Color(0.32, 0.40, 0.32), Color(0.50, 0.42, 0.32), Color(0.40, 0.38, 0.42)]))
		"ax_lobby", "ax_office":
			f.wall = _t(S.PAINT, pick(BEIGES))
			_low(f, S.WAINSCOT, WHITE, 0.95)
			f.floor = pick([_t(S.TILE_LARGE, pick(TILES)), _t(S.CARPET_HALL, pick(CARPETS)), _t(S.PLANK_VINYL, pick(OAKS))])
			f.ceiling = _t(S.CEILING_2X4, WHITE)
		"ax_laundry", "ax_gym":
			f.wall = _t(S.PAINT, pick(PALE))
			f.floor = _t(S.VCT, pick(VCT)) if role == "ax_laundry" else _t(S.RUBBER, Color(0.32, 0.32, 0.34))
			f.ceiling = _t(S.CEILING_2X4, WHITE)


func _fancy(f: Dictionary, role: String, look: Array) -> void:
	var roll := rng.randf()
	f.ceiling = _t(S.PAINT, Color(0.95, 0.95, 0.94))
	f.wall = _t(S.PAINT, look[3])
	f.floor = look[2]
	match role:
		"living", "apartment", "bedroom", "dining", "foyer":
			if roll < 0.22:
				f.wall = _t(S.PAINT, look[4])
			elif roll < 0.38:
				f.wall = _t(S.WP_BOTANIC, pick([Color(0.40, 0.50, 0.46), Color(0.72, 0.74, 0.68), Color(0.34, 0.40, 0.48), Color(0.78, 0.70, 0.62)]))
			elif roll < 0.52:
				_low(f, S.SLAT_WALL, pick([Color(0.62, 0.45, 0.30), Color(0.44, 0.31, 0.22), Color(0.74, 0.60, 0.44)]), 1.15)
			elif roll < 0.64 and role != "bedroom":
				f.wall = _t(pick([S.BRICK_OLD, S.BRICK_PAINTED]), pick(BRICKS))
			if role == "bedroom" and int(look[0]) % 3 != 0:
				f.floor = look[1]
		"kitchen":
			if roll < 0.5:
				_low(f, pick([S.TILE_SUBWAY, S.MARBLE_SLAB]), Color(0.92, 0.92, 0.90), 1.5)
		"bathroom", "restroom":
			_low(f, pick([S.TILE_SUBWAY, S.MARBLE_SLAB, S.TILE_MARBLE, S.TILE_SQUARE]), pick([Color(0.93, 0.93, 0.92), Color(0.86, 0.86, 0.84), Color(0.34, 0.40, 0.42)]), 2.1)
			f.floor = pick([_t(S.TILE_MARBLE, Color(0.92, 0.91, 0.89)), _t(S.TILE_MARBLE, Color(0.40, 0.41, 0.42)), _t(S.TILE_HEX, Color(0.86, 0.86, 0.85))])
			f.skirt = SKIRT_NONE
		"corridor_apartment", "stair":
			f.wall = _t(S.PAINT, pick(CRISP)) if roll < 0.4 else _t(S.WP_BOTANIC, pick([Color(0.52, 0.58, 0.54), Color(0.76, 0.74, 0.68), Color(0.40, 0.46, 0.52)])) if roll < 0.7 else _t(S.PAINT, pick(DEEP_PAINTS))
			if roll < 0.4:
				_low(f, S.SLAT_WALL, pick([Color(0.60, 0.44, 0.30), Color(0.42, 0.30, 0.22)]), 1.2)
			f.floor = _t(S.CARPET_WAVES, pick([Color(0.34, 0.38, 0.42), Color(0.56, 0.52, 0.46), Color(0.28, 0.34, 0.34), Color(0.46, 0.34, 0.30)]))
		"ax_lobby", "ax_club", "ax_office":
			f.wall = [_t(S.SLAT_WALL, Color(0.60, 0.44, 0.30)), _t(S.WP_BOTANIC, Color(0.42, 0.52, 0.48)), _t(S.PAINT, Color(0.24, 0.30, 0.32)), _t(S.MARBLE_SLAB, Color(0.90, 0.89, 0.87))][rng.randi() % 4]
			f.floor = _t(S.TILE_MARBLE, pick([Color(0.92, 0.91, 0.89), Color(0.80, 0.78, 0.74)])) if role == "ax_lobby" else _t(S.OAK_PALE, pick(OAKS))
		"ax_gym":
			f.wall = _t(S.PAINT, Color(0.90, 0.90, 0.88)) if roll < 0.5 else _t(S.PAINT, pick(DEEP_PAINTS))
			f.floor = _t(S.RUBBER, Color(0.24, 0.24, 0.26))
