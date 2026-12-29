class_name LibraryFurnish
extends SchoolFurnish
## Public libraries: stacks full of books to take, tables to read them at, a corner for children. The furniture is that of school
## libraries (FurnitureSchool), without a school's colors and mascot.

const HUES_LB := [Color(0.24, 0.42, 0.56), Color(0.30, 0.46, 0.34), Color(0.56, 0.30, 0.24), Color(0.46, 0.38, 0.56), Color(0.62, 0.48, 0.24)]


func _taste(e: Dictionary) -> Dictionary:
	_hosp = posmod(int(e.home), 100000)
	_color = HUES_LB[_hosp % HUES_LB.size()]
	_colors = [_color, Color(0.88, 0.85, 0.78)]
	_store = {"style": _hosp % 4, "seed": _hosp, "front": 0, "lane": Vector2.ZERO, "restrooms": []}
	var out := company(hash([_hosp, "library"]), "library")
	var r := RandomNumberGenerator.new()
	r.seed = _hosp
	for group: String in SCHOOL_SAME:
		out.same[group] = Cat.choose(r, group).id
	out.cloth = Color(_color.darkened(0.1), K.TWEED / 255.0)
	return out


func _look(d: Dictionary, own := false) -> Dictionary:
	var out := super(d, own)
	out.erase("site")
	return out


func _fill(_e: Dictionary) -> void:
	_desk_before(["frontdesk"], 1.1)
	for _q in clampi(int(s.area / 11.0), 2, 26):
		if _add("sc_bookwall") < 0:
			break
	# Stacks on one half, tables and the children's corner on the other.
	var across := s.box.size.x > s.box.size.y
	var long := maxf(s.box.size.x, s.box.size.y)
	var w := _side_wall(3 if across else 0)
	if rng.randf() < 0.5:
		w = _side_wall((int(w.side) + 2) % 4)
	_rows(w, "sc_stack", 1.35, 1.05, 0.95, 1 if long < 14.0 else 2, long * 0.55, 14, 1.0)
	for _q in 2:
		_add("sc_bookbin", 1.0)
	_loose("sc_rug")
	for _q in 2:
		_loose("sc_beanbag")
	for _q in clampi(int(s.area / 26.0), 1, 24):
		if _tables("sc_libtable", "stackchair", 1, 0.55) == 0:
			break
	for _q in clampi(int(s.area / 90.0), 1, 4):
		_two_chairs(_add("sc_pctable", 0.9, "any", [], {}, 0.8))
	_add_all([["sc_spinner", 1.0], ["sc_spinner", 1.0], ["sc_globe", 0.6], ["osofasmall", 0.7], ["loungechair", 0.9], ["loungechair", 0.7], ["copier", 0.7], ["ocart", 0.8], ["ocart", 0.5], ["otrash", 0.9]])
	# Large ones have more corners to sit in.
	for _q in clampi(int(s.area / 220.0), 0, 6):
		_add_all([["loungechair", 1.0], ["osofasmall", 0.8], ["sc_spinner", 0.7], ["bookcase", 0.8]])
	_add("oplant", 0.8, "corner")
	_hang("picture", rng.randi_range(1, 3))
