class_name MallFurnish
extends HomeFurnish
## Sets out what stands in a mall, store by store, when somebody comes near (see MallBuilder, which makes the entries):
## racks along the walls, tables in the middle, the checkout, for every kind of store in its own way. Also the
## concourses' fountains and benches, department stores (square by square, see lay_out()) and the rooms in the basement.
##
## A store's frame: x along its front, y from the front inwards; the opening lies round x = 0.

const FRONT := 2                  ## facing the front of the store, see RoomSurvey.inward()
const BACK := 0
const FROM_LEFT := 3              ## along the wall with small x
const FROM_RIGHT := 1
const AISLE := 1.25
const CELL := 9.6                 ## departments of a big store, with LANE between them
const LANE := 2.6

## Stores that are racks along the walls and rows in the middle.
##   walls, back: what stands along the sides and at the back    floor: what stands in the middle
##   row, col: from one piece in the middle to the next, inwards and sideways    goods: what is on the shelves
##   counter: the checkout at the "back" or at the "side"    more: a few of these where there is room left
const STORES := {
	"women": {"walls": ["ml_wallrack"], "back": ["ml_wallrack", "a_fitting"], "floor": ["a_roundrack", "a_fourway", "a_foldtable", "a_rail"], "row": 2.7, "col": 2.7, "counter": "side", "front": ["a_mannequin"], "goods": [K.G_MAKEUP]},
	"men": {"walls": ["ml_wallrack"], "back": ["ml_wallrack", "a_fitting"], "floor": ["a_foldtable", "a_fourway", "a_foldtable"], "row": 2.8, "col": 2.8, "counter": "back", "front": ["a_mannequin"], "goods": [K.G_SHOES]},
	"teen": {"walls": ["ml_wallrack"], "back": ["a_fitting", "ml_wallrack"], "floor": ["a_foldtable", "a_rail", "a_fourway"], "row": 2.6, "col": 2.7, "counter": "back", "front": ["a_mannequin"], "goods": [K.G_GADGETS, K.G_CANDY]},
	"kids": {"walls": ["ml_wallrack"], "back": ["ml_wallrack"], "floor": ["a_roundrack", "a_foldtable", "a_rail"], "row": 2.6, "col": 2.6, "counter": "side", "front": ["a_mannequin"], "goods": [K.G_BABY, K.G_TOYS]},
	"active": {"walls": ["ml_wallrack"], "back": ["ml_shoewall", "a_fitting"], "floor": ["a_foldtable", "a_fourway"], "row": 2.8, "col": 2.8, "counter": "back", "front": ["a_mannequin"], "goods": [K.G_SPORTS]},
	"lingerie": {"walls": ["ml_wallrack"], "back": ["a_fitting", "ml_wallrack"], "floor": ["ml_tiers", "a_foldtable"], "row": 2.7, "col": 2.8, "counter": "back", "front": ["a_mannequin"], "goods": [K.G_MAKEUP]},
	"suits": {"walls": ["ml_wallrack"], "back": ["a_fitting", "ml_wallrack"], "floor": ["a_foldtable", "a_rail", "a_mannequin"], "row": 2.9, "col": 2.8, "counter": "back", "front": ["a_mannequin"], "goods": [K.G_SHOES]},
	"shoes": {"walls": ["ml_shoewall"], "back": ["ml_shoewall"], "floor": ["a_shoebench", "ml_gondola"], "row": 2.6, "col": 3.4, "counter": "back", "goods": [K.G_SHOES]},
	"hats": {"walls": ["ml_hatwall"], "back": ["ml_hatwall"], "floor": ["s_caps", "ml_tiers"], "row": 2.4, "col": 2.6, "counter": "back", "goods": [K.G_SPORTS]},
	"bags": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_plinth", "ml_tiers", "ml_plinth"], "row": 2.3, "col": 2.3, "counter": "back", "goods": [K.HP_LINEN], "on": ["bag"]},
	"accessories": {"walls": ["a_shelf_peg"], "back": ["a_shelf_peg"], "floor": ["ml_tiers", "s_shades", "a_giftcards"], "row": 2.3, "col": 2.4, "counter": "side", "goods": [K.G_MAKEUP, K.G_GADGETS]},
	"beauty": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_perfume", "ml_gondola", "ml_perfume"], "row": 2.5, "col": 3.0, "counter": "side", "goods": [K.G_MAKEUP, K.G_SHAMPOO]},
	"soap": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_tiers"], "row": 2.5, "col": 2.6, "counter": "back", "goods": [K.G_SHAMPOO]},
	"candles": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_tiers"], "row": 2.5, "col": 2.6, "counter": "back", "goods": [K.G_JARS]},
	"vitamins": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_gondola"], "row": 2.4, "col": 3.4, "counter": "side", "goods": [K.G_MEDS, K.HP_BOTTLES, K.HP_PILLS]},
	"vape": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_case"], "row": 2.6, "col": 3.0, "counter": "back", "goods": [K.G_GADGETS, K.G_ENERGY, K.SB_SMOKES]},
	"candy": {"walls": ["w_bulk", "ml_shelfwall"], "back": ["w_bulk"], "floor": ["ml_tiers", "s_barrel"], "row": 2.4, "col": 2.5, "counter": "side", "goods": [K.G_CANDY]},
	"toys": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_gondola", "a_dumpbin", "hp_playtable"], "row": 2.5, "col": 3.4, "counter": "side", "goods": [K.G_TOYS, K.HP_TOYS, K.G_GAMES], "front": ["ml_bears"]},
	"bears": {"walls": ["ml_bears"], "back": ["ml_shelfwall"], "floor": ["ml_bears", "ml_plinth"], "row": 2.4, "col": 2.8, "counter": "back", "goods": [K.HP_TOYS, K.G_BABY], "on": ["bear"]},
	"games": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_gondola", "a_moviebin"], "row": 2.4, "col": 3.4, "counter": "back", "goods": [K.G_GAMES], "front": ["m_arcade"]},
	"gifts": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_tiers", "ml_gondola", "ml_plinth", "a_giftcards"], "row": 2.5, "col": 3.0, "counter": "side", "goods": [K.G_KITCHEN, K.G_CANDY, K.G_TOYS, K.G_SCHOOL], "on": ["vase", "box", "bear"]},
	"books": {"walls": ["bookcase_tall"], "back": ["bookcase_tall"], "floor": ["ml_gondola", "w_magazines", "a_moviebin"], "row": 2.4, "col": 3.4, "counter": "side", "goods": [K.BOOKS, K.PAPERBACKS, K.MAGAZINES], "front": ["w_cards"]},
	"kitchen": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_tiers", "ml_gondola", "ml_plinth"], "row": 2.6, "col": 3.2, "counter": "side", "goods": [K.G_KITCHEN, K.G_JARS], "on": ["vase", "box"]},
	"homegoods": {"walls": ["ml_shelfwall", "a_lampshelf", "a_bedding"], "back": ["ml_shelfwall"], "floor": ["ml_gondola", "ml_tiers", "a_rugs"], "row": 2.6, "col": 3.4, "counter": "side", "goods": [K.G_KITCHEN, K.HP_LINEN]},
	"sports": {"walls": ["ml_shelfwall", "ml_wallrack", "ml_hatwall"], "back": ["ml_shoewall"], "floor": ["a_roundrack", "ml_gondola", "a_ballcage", "a_fourway"], "row": 2.7, "col": 3.2, "counter": "back", "goods": [K.G_SPORTS]},
	"outdoors": {"walls": ["ml_wallrack", "ml_shelfwall"], "back": ["ml_shoewall"], "floor": ["a_roundrack", "ml_gondola", "w_tent"], "row": 2.9, "col": 3.2, "counter": "side", "goods": [K.G_SPORTS, K.G_GARDEN], "front": ["a_kayaks"]},
	"crafts": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_gondola"], "row": 2.3, "col": 3.4, "counter": "side", "goods": [K.G_SCHOOL, K.G_PAINT]},
	"tools": {"walls": ["ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["ml_gondola", "a_dumpbin"], "row": 2.3, "col": 3.4, "counter": "side", "goods": [K.G_TOOLS]},
	"electronics": {"walls": ["a_tvwall", "ml_shelfwall"], "back": ["a_tvwall"], "floor": ["ml_demo", "ml_gondola"], "row": 2.7, "col": 3.6, "counter": "side", "goods": [K.G_GADGETS, K.G_GAMES], "on": ["phones", "laptops"]},
	"bigbox": {"walls": ["ml_shelfwall", "ml_wallrack"], "back": ["ml_shelfwall"], "floor": ["ml_gondola", "a_roundrack", "a_dumpbin"], "row": 2.4, "col": 3.3, "counter": "side", "goods": [K.G_KITCHEN, K.G_CLEAN, K.G_TOYS]},
	"department": {"walls": ["ml_wallrack"], "back": ["ml_wallrack"], "floor": ["a_roundrack", "a_foldtable", "a_fourway"], "row": 2.7, "col": 2.7, "counter": "side", "front": ["a_mannequin"], "goods": [K.G_MAKEUP]},
	"halloween": {"walls": ["ml_shelfwall", "ml_wallrack"], "back": ["ml_wallrack"], "floor": ["ml_gondola", "hp_skeleton", "c_costumes", "w_pumpkins"], "row": 2.5, "col": 3.0, "counter": "side", "goods": [K.CB_WIGS, K.CB_COSTUMES, K.G_CANDY], "front": ["hp_skeleton"]},
	"music": {"walls": ["ml_guitars"], "back": ["ml_guitars"], "floor": ["ml_drums", "piano", "record_cabinet"], "row": 2.9, "col": 3.0, "counter": "side", "goods": [K.CASES]},
	"computers": {"walls": ["ml_shelfwall"], "back": ["a_tvwall"], "floor": ["ml_demo"], "row": 3.0, "col": 3.8, "counter": "", "goods": [K.G_GADGETS], "on": ["laptops", "phones"]},
	"phones": {"walls": ["a_shelf_peg"], "back": ["a_tvwall", "ml_shelfwall"], "floor": ["ml_demo", "ml_plinth"], "row": 2.8, "col": 3.4, "counter": "back", "goods": [K.G_GADGETS], "on": ["phones", "box"]},
	"optical": {"walls": ["ml_optical"], "back": ["ml_optical"], "floor": ["ml_demo", "o_guest_tub"], "row": 2.9, "col": 3.4, "counter": "back", "goods": [K.G_MEDS], "on": ["box"], "more": ["hp_eyechair", "hp_eyechart"]},
	"gymgear": {"walls": ["a_weights", "ml_shelfwall"], "back": ["ml_shelfwall"], "floor": ["cl_treadmill", "cl_weights"], "row": 2.9, "col": 2.8, "counter": "side", "goods": [K.G_SPORTS]},
	"antiques": {"walls": ["curio", "sideboard", "china_hutch", "bookcase_glass"], "back": ["armoire", "tall_clock"], "floor": ["dining_round", "steamer_trunk", "armchair", "record_cabinet"], "row": 2.7, "col": 2.9, "counter": "side", "goods": [K.G_JARS]},
	"furniture": {"walls": ["sideboard", "bookcase_wide", "curio"], "back": ["bookcase_wide", "wardrobe_3"], "floor": ["sofa_3", "armchair", "dining_6", "coffee_plain", "recliner"], "row": 3.1, "col": 3.4, "counter": "side", "goods": [K.G_KITCHEN], "far": 0.7},
	"beds": {"walls": ["dresser_mirror", "nightstand_2"], "back": ["dresser_3x3", "wardrobe_mirror"], "floor": ["bed_queen", "bed_king", "bed_twin"], "row": 3.4, "col": 3.0, "counter": "side", "goods": [K.HP_LINEN]},
}
## Departments of the big stores: which of STORES, or a list of its own, in the squares of the floor.
const SQUARES := {
	"department0": ["beauty", "jewelry", "bags", "shoes", "women", "men", "beauty", "women"],
	"department1": ["women", "women", "kids", "suits", "lingerie", "men", "active"],
	"department2": ["homegoods", "beds", "furniture", "kitchen", "furniture", "homegoods"],
	"bigbox": ["women", "kids", "homegoods", "bigbox", "shoes", "toys", "beauty", "bigbox"],
	"sports": ["sports", "active", "shoes", "outdoors", "gymgear", "sports"],
	"outdoors": ["outdoors", "active", "shoes", "outdoors", "sports"],
	"electronics": ["electronics", "computers", "games", "phones", "electronics"],
	"homegoods": ["homegoods", "kitchen", "homegoods", "beds", "candles"],
	"furniture": ["furniture", "beds", "furniture", "homegoods"],
	"books": ["books", "books", "gifts", "books", "toys"],
	"gym": ["gym"], "aquarium": ["aquarium"], "arcade": ["arcade"], "toys": ["toys", "games", "toys", "kids"],
}
## Things in the concourses: [design, does it stand with its back to a wall].
const THINGS := {"carousel": "ml_carousel", "fountain": "ml_fountain", "fountain_s": "ml_fountain_s", "santa": "ml_santa", "planter_big": "ml_planter_big", "planter": "ml_planter", "bench": "ml_bench", "kiosk": "ml_kiosk",
	"directory": "ml_directory", "trash": "ml_trash", "atm": "s_atm", "gumball": "v_gumballs", "planter_pot": "plant_big", "phone": "ml_payphone", "tray_bin": "ml_trash"}
const AT_WALL := ["trash", "vending", "atm", "gumball", "planter_pot", "phone", "poster"]

var _e: Dictionary
var _poly: PackedVector2Array
var _taken: Array = []            ## Rect2: what stands there, and what has to stay free
var _view: Dictionary = {}
var _format: Dictionary = {}


## An entry of MallBuilder's: the list of its pieces.
func furnish(e: Dictionary) -> Array:
	s = e.room
	_e = e
	_poly = e.poly
	rng.seed = e.seed
	pieces = []
	_taken = (e.get("keep", []) as Array).duplicate()
	_view = {"theme": absi(int(e.get("home", 0))) % 3, "brand": 0, "tier": e.get("tier", "m")}
	if e.has("brand"):
		var b: Array = Mall.brands[int(e.brand)]
		_view["ink"] = Color(b[2])
		_view["back"] = Color(b[3])
		if (_view.back as Color).get_luminance() > 0.8:      # a white counter says nothing
			_view.back = _view.ink
			_view.ink = Color(b[3])
		_view["theme"] = absi(hash(b[0])) % 3
	match String(e.use):
		"ml_hall": _concourse()
		"ml_store": _mall_store(e.kind)
		"ml_square": _mall_store(e.kind)
		"ml_edge": _edge()
		"ml_seats": _auditorium()
		"ml_lobby": _cinema_lobby()
		"ml_vacant": _vacant()
		"ml_service": _service()
		"ml_restroom": _restroom_()
		"ml_under": _under()
	if pieces.is_empty() and _e.use == "ml_store":
		_corner()
	return pieces


## A store in a narrow corner, where nothing else fits.
func _corner() -> void:
	var box := _box_of()
	for id: String in ["ml_cashwrap", "ml_tiers", "ml_plinth", "ml_plinth"]:
		var y := box.position.y + 1.2
		var done := false
		while y < box.end.y and not done:
			var x := box.position.x + 0.4
			while x < box.end.x and not done:
				done = _stand(id, Vector2(x, y), FRONT)
				x += 0.4
			y += 0.4


# ------------------------------------------------------------------ putting things down

func _box_of() -> Rect2:
	return s.box


## Is a rect on the floor of the room?
func _inside_(r: Rect2) -> bool:
	for p: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.get_center(), Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y),
			Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y)]:
		if not Geometry2D.is_point_in_polygon(p, _poly):
			return false
	return true


func _design(id: String) -> Dictionary:
	return Cat.design(id)


func _look_of(d: Dictionary) -> Dictionary:
	var l := _view.duplicate() if d.get("plain", false) and String(d.id).begins_with("ml_") else Cat.look(rng, d, St.pick(rng, St.HOUSEHOLDS))
	if String(d.k) == "partition":
		l["panel"] = Color(0.62, 0.58, 0.52, K.PANEL_CLOTH / 255.0)
	for key: String in ["ink", "back"]:
		if _view.has(key):
			l[key] = _view[key]
	if _format.has("goods"):
		l["goods"] = _format.goods
	if _format.has("on"):
		l["on"] = _format.on[rng.randi() % _format.on.size()]
	return l


## A piece with its middle at c, facing `side`. clear: kept free before it. Returns whether there was room.
func _stand(id: String, c: Vector2, side: int, clear := 0.0, size := Vector3.ZERO, more := {}) -> bool:
	var d := _design(id)
	if size == Vector3.ZERO:
		size = Cat.size(rng, d)
	var into := S.inward(side)
	var half := Vector2(size.z, size.x) * 0.5 if into.x != 0.0 else Vector2(size.x, size.z) * 0.5
	var r := Rect2(c - half, half * 2.0)
	if not _inside_(r):
		return false
	for o: Rect2 in _taken:
		if o.grow(-minf(0.01, minf(o.size.x, o.size.y) * 0.4)).intersects(r):      # (a notice board is very thin)
			return false
	var l := _look_of(d)
	l.merge(more, true)
	pieces.append({"d": d, "s": size, "l": l, "at": r, "side": side, "y": float(d.get("hang", 0.0)), "seed": rng.randi(), "turn": 0.0, "on": -1, "place": _e.get("place", "Mall")})
	_taken.append(r)
	if clear > 0.0:
		var front := Rect2(r.position + into * half * 2.0, r.size)
		if into.x != 0.0:
			front.size.x = clear
			front.position.x = r.end.x if into.x > 0.0 else r.position.x - clear
		else:
			front.size.y = clear
			front.position.y = r.end.y if into.y > 0.0 else r.position.y - clear
		_taken.append(front)
	return true


## From p in a direction: how far to the wall.
func _reach(p: Vector2, dir: Vector2) -> float:
	var best := 200.0
	for q in _poly.size():
		var a := _poly[q]
		var b := _poly[(q + 1) % _poly.size()]
		var hit: Variant = Geometry2D.segment_intersects_segment(p, p + dir * 200.0, a, b)
		if hit != null:
			best = minf(best, p.distance_to(hit))
	return best


## Stand things along a wall. side: which way they look. from, to: along the wall.
func _along(ids: Array, side: int, from: float, to: float, clear := 0.95, gaps := 0.04) -> void:
	var into := S.inward(side)
	var t := from
	var mid := _middle()
	var a := 0 if into.x == 0.0 else 1
	var n := rng.randi()
	while t < to - 0.4:
		var id: String = ids[n % ids.size()]
		n += 1 if rng.randf() < 0.6 else 0
		var size := Cat.size(rng, _design(id))
		if t + size.x > to + 0.05:
			break
		if rng.randf() < gaps:
			t += 0.6
			continue
		var far := INF
		for k: float in [0.02, 0.5, 0.98]:
			var p := Vector2()
			p[a] = t + size.x * k
			p[1 - a] = mid[1 - a]
			if not Geometry2D.is_point_in_polygon(p, _poly):
				far = -1.0
				break
			far = minf(far, _reach(p, -into))
		if far > size.z + 0.5:
			var c := Vector2()
			c[a] = t + size.x * 0.5
			c[1 - a] = mid[1 - a] - into[1 - a] * (far - 0.03 - size.z * 0.5)
			if _stand(id, c, side, clear, size):
				t += size.x + 0.03
				continue
		t += 0.4


## A point well inside the room to look for the walls from.
func _middle() -> Vector2:
	var y := _box_of().get_center().y
	var p := Vector2(0.0, y)
	if Geometry2D.is_point_in_polygon(p, _poly):
		var l := _reach(p, Vector2.LEFT)
		var r := _reach(p, Vector2.RIGHT)
		return Vector2((r - l) * 0.5, y)
	return _box_of().get_center()


func _pick_(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


# ------------------------------------------------------------------ stores

func _mall_store(kind: String) -> void:
	match kind:
		"food": return _food()
		"restaurant", "coffee": return _restaurant(kind == "coffee")
		"jewelry": return _jewelry()
		"salon", "nails", "massage": return _chair_rows(kind)
		"arcade": return _arcade()
		"gym": return _gym_floor()
		"cinema": return _cinema_lobby()
		"aquarium": return _aquarium()
		"cars": return _cars()
	_format = STORES.get(kind, STORES.gifts)
	var box := _box_of()
	var square: bool = _e.use == "ml_square"
	var deep := box.end.y
	var mid := _middle()
	if not square:
		_taken.append(Rect2(-1.0, -0.5, 2.0, 2.6))         # the way in
		for x: float in [-1.0, 1.0]:
			if float(_e.wide) > 7.0 and _format.has("front"):
				_stand(_pick_(_format.front), Vector2(x * (float(_e.wide) * 0.5 - 1.1), 0.85), FRONT)
		match String(_format.counter):
			"back":
				if deep > 7.0:
					_checkout(Vector2(mid.x, deep - 2.4), FRONT)
			"side":
				_checkout(Vector2(mid.x - _reach(mid, Vector2.LEFT) + 1.9, clampf(deep * 0.42, 2.8, 9.0)), FROM_LEFT)
		_along(_format.walls, FROM_LEFT, 0.9, deep - 0.1)
		_along(_format.walls, FROM_RIGHT, 0.9, deep - 0.1)
		_along(_format.back, FRONT, box.position.x + 0.6, box.end.x - 0.6)
	elif rng.randf() < 0.3:
		_checkout(Vector2(mid.x, box.position.y + 1.6), FRONT)
	_rows(_format.floor, box, 2.6 if not square else box.position.y, _format.row, _format.col, _format.get("far", 0.88))
	for id: String in _format.get("more", []):
		_stand(id, Vector2(mid.x + rng.randf_range(-1.5, 1.5), deep - 2.8), FRONT, 0.6)


## The checkout, with room behind it for somebody who doesn't come to work any more.
func _checkout(c: Vector2, side: int) -> void:
	if _stand("ml_cashwrap", c, side, 1.1):
		var into := S.inward(side)
		var r: Rect2 = pieces[-1].at
		_taken.append(Rect2(r.position - into * 1.0, r.size))


## Rows of things in the middle.
func _rows(ids: Array, box: Rect2, from: float, row: float, col: float, full := 0.88) -> void:
	var inner := box.grow(-0.3)
	var square: bool = _e.use == "ml_square"
	var nx := maxi(1, floori((inner.size.x - (1.6 if not square else 0.0)) / col))
	var ny := maxi(1, floori((inner.end.y - from - (1.2 if not square else 0.0)) / row))
	var x0 := inner.get_center().x - (nx - 1) * col * 0.5
	var y0 := from + (inner.end.y - from - (1.2 if not square else 0.0) - (ny - 1) * row) * 0.5
	for j in ny:
		# Rows of the same thing look like somebody once cared.
		var id: String = ids[(j + absi(int(_e.seed))) % ids.size()]
		for i in nx:
			if rng.randf() > full:
				continue
			_stand(id if rng.randf() < 0.8 else String(_pick_(ids)), Vector2(x0 + i * col, y0 + j * row), FRONT)


func _jewelry() -> void:
	_format = {"goods": [K.G_MAKEUP], "on": ["box"]}
	var box := _box_of()
	var mid := _middle()
	if _e.use == "ml_square":
		for q in 4:
			var side: int = [FRONT, FROM_LEFT, BACK, FROM_RIGHT][q]
			for x: float in [-0.95, 0.95]:
				var into := S.inward(side)
				_stand("ml_case", mid + into * 2.4 + Vector2(-into.y, into.x) * x, side)
		return
	_taken.append(Rect2(-1.0, -0.5, 2.0, 2.2))
	var left := mid.x - _reach(mid, Vector2.LEFT)
	var right := mid.x + _reach(mid, Vector2.RIGHT)
	var y := 1.6
	while y < box.end.y - 2.4:
		_stand("ml_case", Vector2(left + 1.45, y), FROM_LEFT)
		_stand("ml_case", Vector2(right - 1.45, y), FROM_RIGHT)
		y += 1.82
	var x := left + 2.4
	while x < right - 1.8:
		_stand("ml_case", Vector2(x, box.end.y - 1.9), FRONT)
		x += 1.82
	_along(["ml_shelfwall"], FRONT, left + 0.4, right - 0.4, 0.0)
	y = 2.8
	while y < box.end.y - 4.0:
		_stand("ml_case", Vector2(mid.x - 0.92, y), FRONT)
		_stand("ml_case", Vector2(mid.x + 0.92, y), FRONT)
		_stand("ml_case", Vector2(mid.x, y + 1.75), BACK)
		y += 4.6


## A counter in the food court: nobody gets past it but through the gap at one end.
func _food() -> void:
	_format = {"goods": [K.SNACKS]}
	var box := _box_of()
	var wide: float = float(_e.wide) - 0.7
	var flip := -1.0 if rng.randf() < 0.5 else 1.0
	var gap := 1.0
	var n := maxi(1, floori((wide - gap) / 2.42))
	var x := flip * (-wide * 0.5 + 1.21)
	for q in n:
		_stand("ml_foodcounter", Vector2(x, 0.62), FRONT, 0.0, Vector3.ZERO, {"till": q == n - 1})
		x += flip * 2.42
	# The menus hang from the ceiling behind it.
	for q in n:
		var c := Vector2(flip * (-wide * 0.5 + 1.21 + q * 2.42), 2.3)
		var d := _design("ml_menu")
		pieces.append({"d": d, "s": Vector3(2.4, 0.8, 0.1), "l": _look_of(d), "at": Rect2(c - Vector2(1.2, 0.05), Vector2(2.4, 0.1)), "side": FRONT, "y": 2.15, "seed": rng.randi(), "turn": 0.0, "on": -1, "place": _e.place})
	_taken.append(Rect2(-wide * 0.5, 0.2, wide, 2.0))
	_along([_pick_(["m_fryer_wide", "m_grill_flat"]), "m_prep", "m_fridge_double", "m_shelf_wire", "m_sink3"], FRONT, box.position.x + 0.3, box.end.x - 0.3, 1.0, 0.0)
	if box.end.y > 6.0:
		_along(["m_frystation", "m_prep_steel", "m_ice", "m_freezer"], FROM_LEFT, 2.6, box.end.y - 1.0, 1.0)
		_along(["m_shelf_cups", "m_fridge", "m_bunrack", "m_syrup"], FROM_RIGHT, 2.6, box.end.y - 1.0, 1.0)
	if box.end.y > 9.0:
		_rows(["m_prep_steel", "m_prep"], box, 4.0, 3.0, 3.4, 0.8)


func _restaurant(coffee: bool) -> void:
	_format = {"goods": [K.G_COFFEE] if coffee else [K.G_WINE, K.G_BEER], "on": ["box"]}
	var box := _box_of()
	var mid := _middle()
	var deep := box.end.y
	_taken.append(Rect2(-1.0, -0.5, 2.0, 2.4))
	var left := mid.x - _reach(mid, Vector2.LEFT)
	var right := mid.x + _reach(mid, Vector2.RIGHT)
	# A bar along one side, or the coffee counter, with what is needed behind it.
	var bar := deep * (0.45 if not coffee else 0.55)
	_along(["ml_shelfwall"], FROM_LEFT, 2.6, bar + 1.0, 1.05, 0.0)
	var y := 3.6
	while y < bar:
		_stand("w_coffeebar" if coffee else "ml_foodcounter", Vector2(left + 1.9, y), FROM_LEFT, 0.0, Vector3.ZERO, {"till": y < 4.0})
		for k in (3 if not coffee else 0):
			_stand("o_stool_high", Vector2(left + 2.75, y - 0.8 + k * 0.8), FROM_LEFT)
		y += 2.45 if not coffee else 3.3
	if deep > 14.0:                  # the kitchen at the back
		_along(["m_grill_flat", "m_fryer_wide", "m_fridge_double", "m_sink3", "m_prep"], FRONT, left + 0.3, right - 0.3, 1.1, 0.0)
	_along(["m_booth_padded"] if not coffee else ["armchair", "sofa_2"], FROM_RIGHT, 2.4, deep - 4.0, 0.7)
	y = 3.4
	while y < deep - (4.4 if deep > 14.0 else 1.4):
		var x := left + 4.4
		while x < right - 2.2:
			_cinema_seats(Vector2(x, y), 4 if rng.randf() < 0.6 else 2, rng.randf_range(-0.1, 0.1))
			x += 2.5
		y += 2.5


## A table with chairs round it.
func _cinema_seats(c: Vector2, chairs: int, turn: float, table := "ml_table", chair := "ml_chair") -> void:
	var d := _design(table)
	var size := Cat.size(rng, d)
	var all := Rect2(c, Vector2.ZERO).grow(size.x * 0.5 + 0.55)
	if not _inside_(all) or _taken.any(func(o): return o.intersects(all)):
		return
	_angled(table, c, turn, size)
	for q in chairs:
		var a := turn + TAU * q / chairs
		var away := size.x * 0.5 + rng.randf_range(0.10, 0.32)
		# A chair looks at the table; some were pushed over there in a hurry.
		var at := c + Vector2(sin(a), cos(a)) * away
		_angled(chair, at, a + PI + rng.randf_range(-0.25, 0.25))
	_taken.append(all)


## Something at any angle: turn 0 looks along y.
func _angled(id: String, c: Vector2, turn: float, size := Vector3.ZERO, more := {}) -> void:
	var d := _design(id)
	if size == Vector3.ZERO:
		size = Cat.size(rng, d)
	var l := _look_of(d)
	l.merge(more, true)
	pieces.append({"d": d, "s": size, "l": l, "at": Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z)), "side": BACK, "y": 0.0, "seed": rng.randi(), "turn": turn, "on": -1,
		"place": _e.get("place", "Mall")})


func _chair_rows(kind: String) -> void:
	_format = {"goods": [K.G_SHAMPOO, K.G_MAKEUP]}
	var box := _box_of()
	var mid := _middle()
	_taken.append(Rect2(-1.0, -0.5, 2.0, 2.2))
	_checkout(Vector2(mid.x + minf(1.8, float(_e.wide) * 0.2), 3.0), FRONT)
	match kind:
		"salon":
			_along(["ml_salonchair"], FROM_LEFT, 1.6, box.end.y - 2.4, 0.8, 0.0)
			_along(["ml_salonchair"], FROM_RIGHT, 1.6, box.end.y - 2.4, 0.8, 0.0)
			_along(["hp_sink", "ml_shelfwall", "hp_drawchair"], FRONT, box.position.x + 0.4, box.end.x - 0.4)
		"nails":
			_along(["hp_recliner"], FROM_LEFT, 1.6, box.end.y - 2.0, 0.8, 0.0)
			_along(["ml_shelfwall"], FRONT, box.position.x + 0.4, box.end.x - 0.4)
			_rows(["ml_nailtable"], Rect2(mid.x, 0.0, box.end.x - mid.x, box.end.y), 4.2, 2.2, 1.9, 1.0)
		_:
			_along(["hp_mattable"], FROM_LEFT, 4.0, box.end.y - 1.0, 0.7, 0.0)
			_along(["ml_massage"], FROM_RIGHT, 1.4, box.end.y - 1.0, 0.7, 0.0)
			_rows(["o_screen_free", "plant_big"], box, 4.5, 3.0, 3.0, 0.7)
	_along(["o_guest_sled"], FROM_RIGHT, 1.0, 4.0, 0.6)


func _arcade() -> void:
	_format = {"goods": [K.G_CANDY, K.G_TOYS]}
	var box := _box_of()
	if _e.use != "ml_square":
		_taken.append(Rect2(-1.2, -0.5, 2.4, 2.8))
		_checkout(Vector2(_middle().x, 3.6), FRONT)
		_along(["m_arcade", "ml_crane", "m_arcade"], FROM_LEFT, 1.0, box.end.y - 0.3, 0.9, 0.0)
		_along(["m_arcade", "m_arcade", "s_slots"], FROM_RIGHT, 1.0, box.end.y - 0.3, 0.9, 0.0)
		_along(["m_arcade", "ml_crane"], FRONT, box.position.x + 1.2, box.end.x - 1.2, 0.9, 0.0)
	var y := box.position.y + (4.6 if _e.use != "ml_square" else 0.8)
	while y < box.end.y - 1.6:
		var x := box.position.x + 2.0
		while x < box.end.x - 1.6:
			var what: String = _pick_(["m_arcade", "m_arcade", "m_arcade", "ml_crane", "cl_foosball", "cl_pool"])
			if what.begins_with("cl_"):
				_stand(what, Vector2(x + 0.5, y + 0.4), FRONT, 0.6)
				x += 1.6
			else:
				_stand(what, Vector2(x, y), FRONT)
				_stand(what, Vector2(x, y + 0.95), BACK)
			x += 1.05
		y += 3.3


func _gym_floor() -> void:
	_format = {"goods": [K.G_SPORTS]}
	var box := _box_of()
	if _e.use != "ml_square":
		_taken.append(Rect2(-1.2, -0.5, 2.4, 2.8))
		_checkout(Vector2(_middle().x, 3.4), FRONT)
		_along(["a_weights", "hp_ballrack", "o_locker_staff"], FROM_LEFT, 1.0, box.end.y - 0.3)
		_along(["a_weights", "cl_bag"], FROM_RIGHT, 1.0, box.end.y - 0.3)
	_rows([_pick_(["cl_treadmill", "cl_weights"]), "cl_treadmill", "cl_weights"], box, box.position.y + (4.8 if _e.use != "ml_square" else 0.2), 2.7, 1.9 if _e.use == "ml_square" else 2.4, 0.95)


func _aquarium() -> void:
	_format = {"goods": [K.G_TOYS, K.HP_TOYS]}
	var box := _box_of()
	if _e.use != "ml_square":
		_taken.append(Rect2(-1.2, -0.5, 2.4, 2.8))
		_checkout(Vector2(_middle().x, 3.4), FRONT)
		_along(["w_fishtanks", "hp_aquarium"], FROM_LEFT, 1.0, box.end.y - 0.3, 1.0, 0.0)
		_along(["w_fishtanks", "w_lobsters"], FROM_RIGHT, 1.0, box.end.y - 0.3, 1.0, 0.0)
	_rows(["w_fishtanks", "hp_aquarium", "w_lobsters"], box, box.position.y + (5.0 if _e.use != "ml_square" else 0.3), 2.9, 3.0, 0.9)


func _cars() -> void:
	_format = {"goods": [K.G_GADGETS], "on": ["laptops"]}
	var box := _box_of()
	_taken.append(Rect2(-1.0, -0.5, 2.0, 1.8))
	var y := 4.2
	while y < box.end.y - 3.0:
		_stand("v_car", Vector2(_middle().x, y), FRONT, 0.6)
		y += 6.5
	_along(["ml_shelfwall", "a_tvwall"], FROM_LEFT, 1.0, box.end.y - 0.4)
	_along(["o_guest_tub", "ml_plinth"], FROM_RIGHT, 1.0, box.end.y - 0.4)


## What the last tenant didn't come back for.
func _vacant() -> void:
	_format = {"goods": [K.G_KITCHEN]}
	var box := _box_of()
	_taken.append(Rect2(-1.0, -0.5, 2.0, 2.4))
	_along(["box_stack_2", "o_fold_table", "m_boxes", "o_file_box_2", "a_mannequin"], FROM_LEFT, 1.0, box.end.y - 0.4, 0.8, 0.75)
	_along(["box_large", "ml_shelfwall", "o_cleaning_cart", "a_rail"], FROM_RIGHT, 1.0, box.end.y - 0.4, 0.8, 0.75)
	_along(["ml_shelfwall", "box_stack_3", "m_boxes"], FRONT, box.position.x + 0.5, box.end.x - 0.5, 0.8, 0.6)
	_rows(["box_medium", "ml_cashwrap", "o_fold_chair", "a_fourway", "ml_dummies"], box, 2.6, 3.4, 3.4, 0.22)


func _service() -> void:
	var box := _box_of()
	_taken.append(Rect2(-0.9, -0.2, 1.8, 2.8))
	_along(["o_time_clock", "o_locker_staff", "m_mop", "o_shelf_steel", "o_cleaning_cart"], FROM_LEFT, 1.0, box.end.y - 0.4, 0.8, 0.1)
	_along(["o_shelf_supply", "m_boxes", "m_handtruck", "o_board_pin", "a_rolltainer"], FROM_RIGHT, 1.0, box.end.y - 0.4, 0.8, 0.1)
	_along(["o_store_steel", "a_uboat", "m_pallet"], FRONT, box.position.x + 0.5, box.end.x - 0.5, 0.8, 0.2)


func _restroom_() -> void:
	var box := _box_of()
	_taken.append(Rect2(-0.9, -0.2, 1.8, 2.0))
	_along(["m_stall"], FROM_LEFT, 1.6, minf(box.end.y - 0.3, 11.0), 1.0, 0.0)
	_along(["m_washstand", "m_washstand", "m_washstand", "m_restroom_bin"], FROM_RIGHT, 0.6, minf(box.end.y - 0.3, 6.5), 1.0, 0.0)
	_along(["m_urinal"], FROM_RIGHT, 7.0, minf(box.end.y - 0.3, 11.0), 1.0, 0.0)
	_along(["m_changing", "m_restroom_bin", "m_mop"], FRONT, box.position.x + 1.8, box.end.x - 0.5, 0.8, 0.0)


# ------------------------------------------------------------------ the concourses

func _concourse() -> void:
	for t: Array in _e.things:
		var what: String = t[0]
		var c: Vector2 = t[1]
		var turn: float = float(t[2]) + (PI if what in AT_WALL else 0.0)
		var more: Variant = t[3]
		match what:
			"table":
				_seats_at(c, int(more), turn)
			"kiosk":
				var b: Array = Mall.brands[int(more)]
				var back := Color(b[3])
				_format = {"goods": STORES.get(b[1], STORES.gifts).goods if b[1] != "food" else [K.G_BREAD, K.SNACKS]}
				_e["place"] = b[0]
				_angled("ml_kiosk", c, turn, Vector3.ZERO, {"back": back if back.get_luminance() < 0.85 else Color(b[2]), "ink": Color(b[2]) if back.get_luminance() < 0.85 else back})
				_format = {}
			"rides":
				var side := Vector2(cos(turn), -sin(turn)) * 0.95
				_angled("w_pony" if rng.randf() < 0.5 else "ml_ride", c - side, turn)
				_angled("ml_ride", c + side, turn)
			"massage":
				var side := Vector2(cos(turn), -sin(turn)) * 0.62
				_angled("ml_massage", c - side, turn)
				_angled("ml_massage", c + side, turn)
			"vending":
				var side := Vector2(cos(turn), -sin(turn)) * 0.48
				_angled("o_vending_drinks", c - side, turn)
				_angled("o_vending_snacks", c + side, turn)
			"poster":
				pass                 # MallBuilder draws them
			_:
				if THINGS.has(what):
					_angled(THINGS[what], c, turn)


func _seats_at(c: Vector2, chairs: int, turn: float) -> void:
	_angled("ml_table", c, turn)
	for q in chairs:
		var a := turn + TAU * q / chairs
		_angled("ml_chair", c + Vector2(sin(a), cos(a)) * rng.randf_range(0.52, 0.72), a + PI + rng.randf_range(-0.3, 0.3))


# ------------------------------------------------------------------ department stores

## Split a department store into squares and stretches of wall, each an entry of its own. keep: Rect2s in the frame
## that stay free.
static func lay_out(m: MallBuilder, r: Dictionary, fr: InteriorBuilder.Frame, poly: PackedVector2Array, keep: Array) -> void:
	var kind: String = r.kind
	var level: int = r.r.l
	var brand: int = r.r.b
	var more := {"brand": brand, "place": Mall.brands[brand][0], "keep": keep, "high": float(r.top) - float(r.z), "whole": poly}
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var from := 2.8
	if kind == "cinema":
		from = _screens(m, fr, poly, box, level, r.z, more)
		if from < 0.0:
			return
	var names: Array = SQUARES.get(kind + str(mini(level, 2)), SQUARES.get(kind, SQUARES.get("bigbox") if not STORES.has(kind) else [kind]))
	if kind == "department" and level == 0 and int(m.m.anchors[int(r.r.a)].n) == 1:
		names = SQUARES.department0 + SQUARES.department1 + SQUARES.department2
	var nx := maxi(1, floori((box.size.x + LANE - 3.6) / (CELL + LANE)))
	var ny := maxi(1, floori((box.size.y + LANE - from - 1.8) / (CELL + LANE)))
	var step := Vector2((box.size.x - 3.6 + LANE) / nx, (box.size.y - from - 1.8 + LANE) / ny)
	var size := step - Vector2(LANE, LANE)
	for j in ny:
		for i in nx:
			var cell := Rect2(Vector2(box.position.x + 1.8 + i * step.x, box.position.y + from + j * step.y), size)
			var pts := PackedVector2Array([cell.position, Vector2(cell.end.x, cell.position.y), cell.end, Vector2(cell.position.x, cell.end.y)])
			var cut := Geometry2D.intersect_polygons(pts, poly)
			if cut.is_empty() or absf(InteriorBuilder._signed_area(cut[0])) < 14.0:
				continue
			var what: String = names[(i + j * 3) % names.size()] if kind != "department" or j > 0 else names[(i * 2) % mini(4, names.size())]
			if kind == "arcade" and j == ny - 1 and ny > 1:
				what = "lanes"
			var e := m._home(fr, cut[0], level, r.z, "ml_square", {"kind": what, "wide": size.x})
			e.merge(more, true)
			e.keep = keep.filter(func(k: Rect2): return k.intersects(cell))
	# Along the walls.
	for ed: Array in MallBuilder.edges_of(poly, true):
		var long := (ed[0] as Vector2).distance_to(ed[1])
		var n := maxi(1, roundi(long / 12.0))
		if long < 3.0:
			continue
		var e_: Vector2 = ((ed[1] as Vector2) - ed[0]) / long
		for q in n:
			var a: Vector2 = ed[0] + e_ * (long * q / n)
			var b: Vector2 = ed[0] + e_ * (long * (q + 1) / n)
			var mid := (a + b) * 0.5
			var way: Vector2 = ed[2]
			var own := MallBuilder.frame_at(fr.to_uv(mid), fr.ex * way.x + fr.ey * way.y)
			var half := long / n * 0.5
			var part := PackedVector2Array([Vector2(-half, 0.02), Vector2(half, 0.02), Vector2(half, 1.6), Vector2(-half, 1.6)])
			var near := []
			for k: Rect2 in keep:
				var o := PackedVector2Array()
				for c: Vector2 in [k.position, Vector2(k.end.x, k.position.y), k.end, Vector2(k.position.x, k.end.y)]:
					o.append(fr.to_uv(c))
				var there := MallBuilder._box_in(own, o)
				if there.intersects(Rect2(-half, 0, half * 2.0, 1.6)):
					near.append(there)
			var e := m._home(own, part, level, r.z, "ml_edge", {"kind": names[(q * 2 + int(mid.x)) % names.size()] if kind != "cinema" else "cinema", "wide": half * 2.0})
			e.merge(more, true)
			e.keep = near
			e["within"] = [fr, poly]


## Racks along a wall of a big store: y = 0 is the wall.
func _edge() -> void:
	_format = STORES.get(_e.kind, STORES.gifts if _e.kind != "jewelry" else STORES.bags)
	var ids: Array = {"gym": ["o_locker_staff", "a_weights"], "aquarium": ["w_fishtanks"], "arcade": ["m_arcade", "ml_crane"], "cinema": ["m_arcade", "o_sofa_bench"], "beds": ["ml_shelfwall"], "furniture": ["bookcase_wide", "sideboard"]}.get(_e.kind, _format.walls)
	var half := float(_e.wide) * 0.5
	var fr: InteriorBuilder.Frame = _e.within[0]
	var t := -half + 0.5
	while t < half - 0.8:
		var id: String = _pick_(ids)
		var size := Cat.size(rng, _design(id))
		if t + size.x > half - 0.3:
			break
		# (The room may be narrow here.)
		if Geometry2D.is_point_in_polygon(fr.to_f(s.frame.to_uv(Vector2(t + size.x * 0.5, 2.4))), _e.within[1]) and _stand(id, Vector2(t + size.x * 0.5, 0.04 + size.z * 0.5), BACK, 0.0, size):
			t += size.x + 0.04
		else:
			t += 0.5


## A cinema: the lobby in front, the screens in a row behind it. Returns how deep the lobby is, or -1 if all is done.
static func _screens(m: MallBuilder, fr: InteriorBuilder.Frame, poly: PackedVector2Array, box: Rect2, level: int, z: float, more: Dictionary) -> float:
	var lobby := clampf(box.size.y * 0.32, 8.0, 15.0)
	var e := m._home(fr, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), Vector2(box.end.x, box.position.y + lobby), Vector2(box.position.x, box.position.y + lobby)]), level, z, "ml_lobby", {"kind": "cinema", "wide": box.size.x})
	e.merge(more, true)
	e.poly = _clip(e.poly, poly)
	var deep := box.end.y - box.position.y - lobby
	var rows := maxi(1, floori(deep / 19.0))
	var n := maxi(1, floori(box.size.x / 11.5))
	for j in rows:
		var empty := false
		for i in n:
			var cell := Rect2(box.position.x + box.size.x * i / n, box.position.y + lobby + deep * j / rows, box.size.x / n, deep / rows)
			# No screen where a way out leads into it: that stays a hall.
			var left := empty
			empty = (more.keep as Array).any(func(k_: Rect2): return k_.intersects(cell.grow(-0.4)))
			if empty:
				continue
			var part := _clip(PackedVector2Array([cell.position, Vector2(cell.end.x, cell.position.y), cell.end, Vector2(cell.position.x, cell.end.y)]), poly)
			if part.is_empty() or absf(InteriorBuilder._signed_area(part)) < 60.0:
				continue
			var seats := m._home(fr, part, level, z, "ml_seats", {"kind": "cinema", "wide": cell.size.x, "last": i == n - 1, "through": j < rows - 1, "beside": left})
			seats.merge(more, true)
			seats.place = "%s, screen %d" % [more.place, j * n + i + 1]
	return -1.0


static func _clip(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	for p: PackedVector2Array in Geometry2D.intersect_polygons(a, b):
		if best.is_empty() or absf(InteriorBuilder._signed_area(p)) > absf(InteriorBuilder._signed_area(best)):
			best = p
	return best


func _cinema_lobby() -> void:
	_format = {"goods": [K.G_CANDY]}
	var box := _box_of()
	var mid := _middle()
	var y := box.end.y - 2.6 if box.size.y < 11.0 else box.position.y + box.size.y * 0.62
	var n := clampi(floori(box.size.x * 0.4 / 3.2), 1, 4)
	for q in n:
		_stand("ml_concession", Vector2(mid.x + (q - (n - 1) * 0.5) * 3.22, y), FRONT, 1.2)
	if _e.use == "ml_store":                  # a small one in a store of the row: the screen is at the back
		var x := -2.6
		while x < 2.7:
			var at := 8.5
			while at < box.end.y - 4.0:
				_stand("ml_seats", Vector2(mid.x + x, at), BACK)
				at += 1.15
			x += 5.2
		_stand("ml_screen", Vector2(mid.x, box.end.y - 0.4), FRONT, 0.0, Vector3(minf(box.size.x - 1.6, 8.0), 3.2, 0.3))
		return
	_along(["m_arcade", "ml_crane", "o_sofa_bench"], FROM_LEFT, box.position.y + 1.0, box.end.y - 2.0, 0.9, 0.2)
	_along(["m_arcade", "o_sofa_bench"], FROM_RIGHT, box.position.y + 1.0, box.end.y - 2.0, 0.9, 0.2)
	for x: float in [-0.28, 0.28]:
		_stand("c_rope", Vector2(mid.x + x * box.size.x, y - 3.0), FRONT)


func _auditorium() -> void:
	var box := _box_of()
	var high := minf(float(_e.high) - 0.02, 5.0)
	# Its walls, with a doorway at the left in front.
	# Only as far as the building goes: its corner may be missing.
	var wall := func(c: Vector2, side: int, long: float) -> void:
		var to := (Vector2.RIGHT if side in [0, 2] else Vector2.DOWN) * long * 0.5
		if long <= 0.5:
			return
		for line: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([c - to, c + to]), _poly):
			var part := line[0].distance_to(line[-1])
			if part < 0.5:
				continue
			var d := _design("ml_wall")
			var half := Vector2(part, 0.14) * 0.5 if side in [0, 2] else Vector2(0.14, part) * 0.5
			pieces.append({"d": d, "s": Vector3(part, high, 0.14), "l": _look_of(d), "at": Rect2((line[0] + line[-1]) * 0.5 - half, half * 2.0), "side": side, "y": 0.0, "seed": rng.randi(), "turn": 0.0, "on": -1, "place": _e.place})
	wall.call(Vector2((box.position.x + 2.2 + box.end.x) * 0.5, box.position.y + 0.07), FRONT, box.end.x - box.position.x - 2.2)
	wall.call(Vector2(box.position.x + 0.2, box.position.y + 0.07), FRONT, 0.6 if box.position.x + 0.3 > _poly[0].x else 0.0)
	if not _e.last:
		wall.call(Vector2(box.end.x - 0.07, box.get_center().y), FROM_RIGHT, box.size.y)
	if _e.beside:
		wall.call(Vector2(box.position.x + 0.07, box.get_center().y), FROM_LEFT, box.size.y)
	var room := 2.4 if _e.through else 0.0         # the way to the screens behind this one
	var x0 := box.position.x + 1.9 + room
	if _e.through:
		wall.call(Vector2(x0 - 0.3, box.get_center().y + 1.2), FROM_LEFT, box.size.y - 2.4)
	var wide := box.end.x - 0.5 - x0
	if wide < 3.0:
		return
	_stand("ml_screen", Vector2(x0 + wide * 0.5, box.end.y - 0.45), FRONT, 0.0, Vector3(minf(wide - 0.4, 12.0), minf(high - 0.2, 4.2), 0.3))
	var n := floori((wide - 1.2) / 2.36)
	var y := box.position.y + 2.2
	while y < box.end.y - 4.5:
		for q in n:
			_stand("ml_seats", Vector2(x0 + 1.18 + q * 2.36 + (1.2 if q >= ceili(n * 0.5) else 0.0), y), BACK)
		y += 1.18


# ------------------------------------------------------------------ the basement

func _under() -> void:
	_format = {"goods": [K.G_KITCHEN]}
	var box := _box_of()
	var side: float = _e.side
	# The door is on the side of the tunnel; the wall opposite is the back.
	var back := FRONT if side > 0.0 else BACK
	var near := BACK if side > 0.0 else FRONT
	var sets: Dictionary = {
		"loading": [["a_dockdoor", "ml_compactor"], ["m_pallet", "a_rolltainer", "m_boxes"], ["m_pallet", "a_pallet", "a_palletjack", "a_uboat"]],
		"storage": [["o_shelf_steel", "ml_shelfwall"], ["m_boxes", "o_shelf_archive", "box_stack_3"], ["a_pallet", "m_pallet", "a_rolltainer"]],
		"boiler": [["cl_boiler", "cl_furnace", "v_compressor"], ["cl_sump", "o_mop_bucket", "hp_oxygen", "v_drums"], []],
		"security": [["ml_monitors"], ["o_file_4", "o_locker_staff", "o_safe_tall", "o_key_cabinet"], ["o_desk_tanker", "o_chair_task"]],
		"holiday": [["ml_decor", "ml_tree"], ["cl_christmas_tote", "cl_christmas", "ml_decor", "box_large"], ["ml_tree", "cl_christmas_tote", "ml_decor"]],
		"electric": [["ml_switchgear"], ["o_ups", "ml_switchgear", "o_rack_network"], []],
		"mannequins": [["ml_dummies"], ["ml_dummies", "a_rail", "c_wigs"], ["ml_dummies", "ml_dummies", "a_mannequin"]],
		"crew": [["o_locker_staff", "m_fridge", "o_vending_combo"], ["o_sofa_office", "o_time_clock", "o_board_pin", "o_locker_staff"], ["set"]],
		"trash": [["ml_compactor", "a_baler"], ["garbage_plastic", "wheelie_trash", "wheelie_recycle"], ["wheelie_trash", "a_rolltainer"]],
		"cage": [["ml_cage"], ["ml_cage"], ["m_boxes", "a_uboat"]],
		"maintenance": [["v_bench", "steel_shelves", "tool_bench"], ["v_box_old", "parts_drawers", "v_shelf_paint", "o_mop_bucket"], ["v_cones", "a_pallet"]],
		"arcade": [["m_arcade", "ml_crane"], ["m_arcade", "s_slots", "ml_crane"], ["m_arcade", "ml_ride", "w_pony"]],
		"archive": [["o_shelf_archive", "o_lateral_4"], ["o_file_4", "o_file_box_wall", "o_shelf_archive"], ["o_file_box_3", "o_file_box_row"]],
	}
	var list: Array = sets.get(_e.kind, sets.storage)
	_along(list[0], back, box.position.x + 0.15, box.end.x - 0.15, 0.9, 0.05)
	_along(list[1], FROM_LEFT, box.position.y + 0.3, box.end.y - 0.3, 0.8, 0.12)
	_along(list[1], FROM_RIGHT, box.position.y + 0.3, box.end.y - 0.3, 0.8, 0.12)
	_along(list[1], near, box.position.x + 0.3, box.end.x - 0.3, 0.7, 0.25)
	if (list[2] as Array).is_empty():
		return
	if list[2][0] == "set":
		_cinema_seats(box.get_center() + Vector2(-1.4, 0), 4, 0.1, "o_break_round", "o_stack_chair")
		_cinema_seats(box.get_center() + Vector2(1.6, 0), 4, -0.2, "o_break_square", "o_stack_chair")
		return
	_rows(list[2], box.grow(-0.8), box.position.y + 1.6, 2.7, 2.6, 0.7)
