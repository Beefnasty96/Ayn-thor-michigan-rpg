class_name GunPawnFurnish
extends WeedFurnish
## Decides what stands where in the gun stores and the pawn shops, from the designs of FurnitureGunPawn: the
## long glass counter with guns or pledges behind it, shelves along the walls, tables in the middle, what no
## other chain has (a weight bench for the bear, a coffin that somebody pawned), the range with its booths
## and targets, the gunsmith's bench, the vault. The big hunting stores have departments. The crew's room,
## the office and the restrooms are like a McFatface's.

const RANGE_BACK := 3.4      ## from the wall by the way in to the back of the shooters' booths
const RANGE_GATE := 1.1      ## left open beside the booths, to fetch a target
## What the parts of a big store are for, piece by piece.
const GUN_PARTS := ["hunt", "ammo", "camp", "guns", "show", "camo"]
const PAWN_PARTS := ["tools", "music", "yard", "junk", "screens", "games"]

var _who := 0                ## which chain (see GunPawn)
var _guns := true            ## do they sell guns, or lend money?


func _taste(e: Dictionary) -> Dictionary:
	_store = e.mcf
	_who = clampi(int(_store.style) - GunPawn.FIRST, 0, GunPawn.NAMES.size() - 1)
	_guns = GunPawn.sells_guns(_store.style)
	var back := "gp_backguns" if _guns else "gp_backpawn"
	_line = {"till": "gp_till", "other": "gp_guncase" if _guns else "gp_pawncase", "menu": "gp_board", "kiosk": "", "behind": [back, back, back, back]}
	var h := company(e.home, "restaurant")
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(_store.seed), "taste"])
	for group: String in ["mf_stall", "mf_washstand"]:
		h.same[group] = Cat.choose(r, group).id
	return h


func _fixed(group: String) -> bool:
	return super(group) or group in ["gp_till", "gp_guncase", "gp_pawncase", "gp_booth", "gp_trap", "gp_target", "gp_diorama", "gp_window"]


## A few things come from the malls, where groups have no names of their own.
func _choose(group: String, most_w := INF) -> Dictionary:
	if group.begins_with("ml_"):
		return Cat.design(group)
	return super(group, most_w)


func _look(d: Dictionary, own := false) -> Dictionary:
	if not String(d.id).left(3) in ["gp_", "ml_", "wd_"]:
		return super(d, own)
	var l := Cat.look(rng, d, home.style)
	l["theme"] = int(_store.style)
	return l


func _fill(e: Dictionary) -> void:
	match String(e.use):
		"gp_sales": _shop_floor()
		"gp_hall": _department()
		"gp_smith": _gunsmith()
		"gp_bench": _repairs()
		"gp_range": _range()
		"gp_armory": _armory()
		"gp_ammo": _ammo_store()
		"gp_pledges": _pledges()
		"gp_odd": _odds_and_ends()
		"gp_class": _classroom()
		"gp_loans": _loan_office()
		"gp_crew": _break_time()
		"gp_restroom": _restroom()
		_: _boss()


# ------------------------------------------------------------------ for customers

func _shop_floor() -> void:
	var back := (int(_store.front) + 2) % 4
	var behind := _on_side(back)
	if not behind.is_empty():
		_counter(_inside(behind[0]))
	var others := s.walls.filter(func(w): return int(w.side) != back).map(_inside)
	var sides := others.filter(func(w): return int(w.side) != int(_store.front))
	if sides.is_empty():
		sides = others
	# What people tell their friends about.
	if s.area > 26.0:
		_special(sides)
	if s.area > 45.0 and _add("gp_mascot", 1.0, "corner", others.map(_bare)) < 0:
		_standing("gp_mascot", 0.9)
	var full := clampi(int(s.area / 7.0), 3, 20)
	if _guns:
		_add("gp_gunwall", 1.0, "any", sides)
		_add("gp_gunsafe", 0.9, "corner", sides)
		for n in full:
			_add("gp_gunwall" if n % 3 == 2 else "gp_gunshelf", 0.95, "any", sides if rng.randf() < 0.6 else others)
		_islands_of("gp_gunisland", 20.0, 11.0)
		_add_all([["gp_gunsafe", 0.9], ["gp_gunshelf", 0.8], ["mf_bin", 0.7], ["gp_crates", 0.5], ["gp_gunsafe", 0.6]])
	else:
		if s.area > 24.0:
			_add("gp_tvwall", 0.95, "any", sides)
		if s.area > 34.0 and s.height > 2.5:
			_add("ml_guitars", 0.9, "any", sides)
		for n in full:
			_add("gp_gunwall" if n % 5 == 4 else "gp_pawnshelf", 0.95, "any", sides if rng.randf() < 0.6 else others)
		_yard_things(0.6)
		_islands_of("gp_pawnisland", 20.0, 11.0)
		_add_all([["gp_pawnshelf", 0.8], ["mf_bin", 0.7], ["gp_pawnshelf", 0.5]])
		_chair_row("stackchair", 2 if s.area > 40.0 else 0)
	_spittoons()
	_signs_up(2 if s.area < 40.0 else 4)


## One of a kind for each chain: in a corner, along a wall, or in the middle of it all.
func _special(walls: Array) -> void:
	var group := "gp_special_%d" % _who
	if _add(group, 1.0, "corner", walls.map(_bare)) < 0 and _add(group, 1.0, "any", walls.map(_bare)) < 0:
		_standing(group, 0.95)


func _spittoons() -> void:
	if _who != GunPawn.LOOGIE:
		return
	for _n in clampi(int(s.area / 14.0), 1, 6):
		_add("gp_spittoon", 0.9)


## Tables in the middle, with room to walk all round them: one for every `each` m2 beyond `from`.
func _islands_of(group: String, from: float, each: float) -> void:
	for _n in clampi(int((s.area - from) / each), 0, 12):
		if _standing(group, 1.05) < 0:
			break


## Mowers, bicycles, drums: what people had in their garage.
func _yard_things(chance: float) -> void:
	if s.area > 45.0:
		_add("gp_bikes", chance)
	if s.area > 60.0:
		_standing("ml_drums", 0.9)
	# Pawnography is famous for these.
	for _n in (3 if _who == GunPawn.PAWNO else 1) if s.area > 30.0 else 0:
		_add("gp_mower", 1.0 if _who == GunPawn.PAWNO else chance)


## What hangs on the walls where customers come.
func _signs_up(posters: int) -> void:
	_hang("gp_name", 1 if rng.randf() < 0.7 else 0, false)
	_hang("gp_neon", 1, false)
	_hang("gp_mural", 1 if rng.randf() < 0.75 else 0, false)
	_hang("gp_face", 1, false)
	if _guns:
		_hang("gp_form", 1, false)
		if _who == GunPawn.BARE_ARMS:
			_hang("gp_trophy", clampi(int(s.area / 22.0), 1, 5), false)
		_hang("gp_oldtarget", rng.randi_range(0, 2))
	else:
		_hang("gp_rates", 1, false)
		_hang("gp_ticket", rng.randi_range(1, 2))
	_hang("gp_poster", rng.randi_range(maxi(posters - 1, 1), posters))
	_hang("gp_hours", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.7 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.4 else 0, false)


## A part of a big store: what stands in the middle depends on the part. The walls are full, where there are any: the parts
## have none between them.
func _department() -> void:
	var back := (int(_store.front) + 2) % 4
	var behind := _on_side(back)
	if not behind.is_empty() and s.area > 60.0:
		# The counter goes on, without its tills.
		var till: String = _line.till
		_line.till = _line.other
		_counter(_inside(behind[0]))
		_line.till = till
	var walls := s.walls.filter(func(w): return int(w.side) != back or s.area <= 60.0).map(_inside)
	var parts: Array = GUN_PARTS if _guns else PAWN_PARTS
	var part: String = parts[(int(s.id) + int(_store.seed)) % parts.size()]
	var many := clampi(int(s.area / 30.0), 1, 9)
	var each := 24.0 if not walls.is_empty() else 15.0
	match part:
		"ammo": _rows_of("gp_shelf_ammo", 2.4)
		"camo": _rows_of("gp_shelf_camo", 2.6)
		"hunt": _rows_of("gp_shelf_hunt", 2.4)
		"guns":
			_islands_of("gp_gunisland", 10.0, each)
			_special(walls)
		"camp":
			for _n in mini(many, 5):
				_standing("gp_tent", 1.1)
			_islands_of("gp_gunisland", 40.0, each * 1.4)
		"show":
			if s.height > 3.8:
				_standing("gp_diorama", 1.3)
			_standing("gp_mascot", 1.1)
			_islands_of("gp_gunisland", 30.0, each)
		"tools": _rows_of("gp_shelf_used", 2.4)
		"games": _rows_of("gp_shelf_games", 2.4)
		"junk":
			for _n in mini(many, 4):
				_standing("gp_heap", 1.1)
			_islands_of("gp_pawnisland", 10.0, each)
		"music":
			for _n in 2:
				_standing("ml_drums", 1.0)
			if s.height > 2.5 and not walls.is_empty():
				for _n in 2:
					_add("ml_guitars", 1.0, "any", walls)
			_islands_of("gp_pawnisland", 10.0, each)
		"screens":
			for _n in (2 if not walls.is_empty() else 0):
				_add("gp_tvwall", 1.0, "any", walls)
			_islands_of("gp_pawnisland", 10.0, each)
		"yard":
			for _n in mini(many, 4):
				_add("gp_bikes", 1.0)
			for _n in many:
				_standing("gp_mower", 0.8)
			_islands_of("gp_pawnisland", 30.0, each)
	if walls.is_empty():
		_spittoons()
	else:
		for n in clampi(int(s.area / 9.0), 2, 24):
			if _guns:
				_add(["gp_gunshelf", "gp_gunwall", "gp_gunsafe", "gp_gunshelf"][n % 4], 0.95, "any", walls)
			else:
				_add(["gp_pawnshelf", "gp_oddshelf", "gp_pawnshelf"][n % 3], 0.95, "any", walls)
		_add("mf_bin", 0.8)
		_spittoons()
		_signs_up(3)
		if _who == GunPawn.BARE_ARMS:
			_hang("gp_trophy", 4, false)


## Shelves back to back in rows across the room, with a way through in the middle of every row.
## what: the design.
func _rows_of(what: String, aisle: float) -> void:
	const WAY := 1.5
	var d := Cat.design(what)
	var size := Cat.size(rng, d)
	# Along the way in: one sees down the aisles from the door.
	var a := 1 if int(_store.front) in [0, 2] else 0
	if s.box.size[a] - 3.2 < size.x * 2.0 + WAY:
		a = 1 - a
	var cross := s.box.size[1 - a]
	var from := s.box.position[a] + 1.6
	var to := s.box.end[a] - 1.6
	var back := (int(_store.front) + 2) % 4
	if not _on_side(back).is_empty() and s.area > 60.0 and (back in [0, 2]) == (a == 1):
		# Nothing before the glass cases.
		if back in [0, 3]:
			from = s.box.position[a] + CREW_GAP + 2.4
		else:
			to = s.box.end[a] - CREW_GAP - 2.4
	var rows := int((cross - 2.6) / (2.0 * size.z + aisle))
	if rows < 1 or to - from < size.x * 2.0:
		_islands_of("gp_gunisland" if _guns else "gp_pawnisland", 10.0, 24.0)
		return
	var gap := (cross - rows * 2.0 * size.z) / (rows + 1)
	var mid := (from + to) * 0.5
	for q in rows:
		var c := s.box.position[1 - a] + gap * (q + 1) + size.z * (2 * q + 1)
		var look := _look(d)
		for side: int in ([0, 2] if a == 0 else [3, 1]):
			var w := {"side": side, "at": c + (0.005 if side in [0, 3] else -0.005)}
			for half: Array in [[from, mid - WAY * 0.5], [mid + WAY * 0.5, to]]:
				var n := int((float(half[1]) - float(half[0])) / (size.x + 0.006))
				var t := (float(half[0]) + float(half[1]) - n * (size.x + 0.006)) * 0.5
				for _k in n:
					var r := S.strip(w, t, t + size.x, 0.0, size.z)
					if _clear(r) and _way_past(r, true):
						_put(d, size, look, r, side)
						_zones.append(S.strip(w, t + 0.03, t + size.x - 0.03, size.z, size.z + ACCESS))
					t += size.x + 0.006


# ------------------------------------------------------------------ the range

## Booths in a row by the way in, targets down the lanes, a trap for the bullets all along the far wall.
func _range() -> void:
	var front := int(_store.front)
	var back := (front + 2) % 4
	var a := 0 if back in [0, 2] else 1                # along the row of booths
	var width := s.box.size[a]
	var long := s.box.size[1 - a]
	var far := {"side": back, "at": s.box.position[1 - a] if back in [0, 3] else s.box.end[1 - a]}
	# The trap.
	var walls := _on_side(back)
	if not walls.is_empty():
		far = _inside(walls[0])
		var d := _choose("gp_trap")
		var size := Cat.size(rng, d)
		var length := float(far.t1) - float(far.t0)
		var n := maxi(1, roundi(length / size.x))
		size.x = (length - 0.02) / n
		if size.x > 0.9 and size.x < 3.4:
			for q in n:
				var r := S.strip(far, float(far.t0) + 0.01 + q * size.x, float(far.t0) + 0.01 + (q + 1) * size.x, 0.0, size.z)
				if _clear(r) and _way_past(r):
					_put(d, size, _look(d), r, back)
	# The booths, all but the first meter.
	var booth := _choose("gp_booth")
	var bs := Cat.size(rng, booth)
	var lanes := int((width - RANGE_GATE - 0.1) / bs.x)
	if lanes >= 1 and long > RANGE_BACK + 5.0:
		var gate_first := rng.randf() < 0.5
		# (where one comes in, the gate is on the other side)
		var z := long - RANGE_BACK - bs.z
		bs.x = minf((width - RANGE_GATE - 0.1) / lanes, 1.6)
		var t := s.box.position[a] + (width - lanes * bs.x - 0.05 if gate_first else 0.05)
		var look := _look(booth)
		# Nothing before the gate, on either side of it.
		var gate := s.box.position[a] if gate_first else t + lanes * bs.x
		_zones.append(S.strip(far, gate, gate + width - lanes * bs.x, z - 1.2, z + bs.z + 1.3))
		for q in lanes:
			var r := S.strip(far, t, t + bs.x, z, z + bs.z)
			if _clear(r) and _way_past(r):
				_put(booth, bs, look, r, back)
				_zones.append(S.strip(far, t, t + bs.x, z + bs.z, z + bs.z + 0.9))
				if rng.randf() < 0.9:
					var g := _choose("gp_target")
					var gs := Cat.size(rng, g)
					var down := lerpf(1.6, z - 2.2, rng.randf() if z > 6.0 else 0.2)
					var gr := S.strip(far, t + (bs.x - gs.x) * 0.5, t + (bs.x + gs.x) * 0.5, down, down + gs.z)
					if _clear(gr):
						_put(g, gs, _look(g), gr, back)
				if rng.randf() < 0.5:
					var h := _choose("gp_brass")
					var hs := Cat.size(rng, h)
					var hr := S.strip(far, t + 0.2, t + 0.2 + hs.x, z - hs.z - 0.1, z - 0.1)
					if _clear(hr):
						_put(h, hs, _look(h), hr, back)
			t += bs.x
	# Behind the shooters.
	var near := []
	for w: Dictionary in s.walls:
		if int(w.side) == front:
			near.append(w)
		elif int(w.side) != back:
			var o := w.duplicate()
			var end := s.box.end[1 - a] if back in [0, 3] else s.box.position[1 - a]
			if back in [0, 3]:
				o.t0 = maxf(float(w.t0), end - RANGE_BACK + 0.2)
			else:
				o.t1 = minf(float(w.t1), end + RANGE_BACK - 0.2)
			if float(o.t1) - float(o.t0) > 0.6:
				near.append(o)
	if near.is_empty():
		return
	_add("gp_rentals", 1.0, "any", near)
	_add("gp_gunshelf", 0.8, "any", near)
	_add("mf_restbin", 0.9, "any", near)
	_add("gp_crates", 0.8, "any", near)
	for w: Dictionary in _shuffle(near.duplicate()):
		if _hang_at(w, "gp_rules") >= 0:
			break
	for w: Dictionary in _shuffle(near.duplicate()):
		if _hang_at(w, "gp_oldtarget") >= 0:
			break


# ------------------------------------------------------------------ behind the scenes

func _gunsmith() -> void:
	_add("gp_gunbench", 1.0)
	_add("gp_toolchest", 1.0)
	_add("gp_machine", 0.95)
	if s.area > 12.0:
		_add("gp_gunbench", 0.9)
		_add("gp_vaultrack", 0.9)
	if s.area > 26.0:
		_add("gp_machine", 0.9)
		_add("gp_gunbench", 0.8)
	_add_all([["gp_ammorack", 0.9], ["gp_toolchest", 0.6], ["mf_restbin", 0.9], ["gp_crates", 0.6], ["mf_handsink", 0.5], ["gp_vaultrack", 0.6]])
	_hang("gp_poster", 1 if rng.randf() < 0.7 else 0)
	_hang("gp_oldtarget", 1 if rng.randf() < 0.6 else 0, false)
	_hang("paperwall", 1 if rng.randf() < 0.5 else 0, false)
	_hang("firstaid", 1 if rng.randf() < 0.7 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.6 else 0, false)


func _repairs() -> void:
	_add("gp_fixbench", 1.0)
	_add("gp_toolchest", 0.9)
	_add("gp_pledgerack", 1.0)
	if s.area > 12.0:
		_add("gp_fixbench", 0.9)
		_add("gp_oddshelf", 0.9)
	if s.area > 26.0:
		_add("gp_fixbench", 0.8)
		_add("gp_heap", 0.8)
	_add_all([["gp_pledgerack", 0.9], ["mf_restbin", 0.9], ["gp_oddshelf", 0.7], ["wd_boxes", 0.6], ["mf_handtruck", 0.4], ["mf_handsink", 0.4]])
	_hang("gp_ticket", 1 if rng.randf() < 0.6 else 0)
	_hang("gp_poster", 1 if rng.randf() < 0.5 else 0)
	_hang("paperwall", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.6 else 0, false)


## The guns that aren't on show, and the money.
func _armory() -> void:
	_need("wd_safe", s.walls)
	for _n in clampi(int(s.area / 5.0), 1, 7):
		_add("gp_vaultrack", 1.0)
	_add("gp_gunsafe", 1.0, "corner")
	if s.area > 9.0:
		_add("wd_count", 0.9)
	if s.area > 22.0:
		_double_rows("gp_vaultrack", 1.2)
	_add_all([["gp_ammorack", 0.8], ["gp_gunsafe", 0.7], ["gp_crates", 0.7], ["wd_cash", 0.5]])
	_hang("gp_keepout", 1, false)
	_hang("gp_cams", 1 if rng.randf() < 0.5 else 0, false)


func _ammo_store() -> void:
	if s.area > 13.0:
		_add("gp_pallet", 0.9, "corner")
	for _n in clampi(int(s.area / 5.0), 1, 8):
		_add("gp_ammorack", 1.0)
	if s.area > 30.0:
		_double_rows("gp_ammorack", 1.3)
	_add_all([["gp_crates", 1.0], ["gp_pallet", 0.8], ["mf_handtruck", 0.7], ["gp_crates", 0.8], ["wd_boxes", 0.7], ["mf_mop", 0.4], ["gp_crates", 0.5]])
	_hang("gp_keepout", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.7 else 0, false)


## What waits for its owners, each with a ticket.
func _pledges() -> void:
	_add("wd_safe", 0.9, "corner")
	for _n in clampi(int(s.area / 4.5), 2, 8):
		_add("gp_pledgerack", 1.0)
	if s.area > 26.0:
		_double_rows("gp_pledgerack", 1.2)
	elif s.area > 16.0 and s.height > 2.3:
		_add("ml_cage", 0.6)
	_add_all([["gp_vaultrack", 0.6], ["wd_boxes", 0.8], ["mf_handtruck", 0.5], ["gp_pledgerack", 0.6]])
	_hang("gp_keepout", 1 if rng.randf() < 0.7 else 0, false)
	_hang("gp_ticket", 1 if rng.randf() < 0.6 else 0, false)


## What nobody came back for.
func _odds_and_ends() -> void:
	_add("gp_heap", 1.0, "corner")
	for _n in clampi(int(s.area / 7.0), 1, 6):
		_add("gp_oddshelf", 1.0)
	if s.area > 24.0:
		for _n in clampi(int(s.area / 28.0), 1, 5):
			_standing("gp_heap", 0.95)
		_add("gp_bikes", 0.8)
	_add_all([["gp_mower", 0.7], ["gp_heap", 0.7], ["gp_tvwall", 0.4], ["ml_drums", 0.4], ["gp_bikes", 0.4], ["wd_boxes", 0.7], ["mf_handtruck", 0.5]])
	_hang("gp_poster", 1 if rng.randf() < 0.4 else 0)
	_hang("extinguisher", 1 if rng.randf() < 0.5 else 0, false)


## Everybody needs a permit.
func _classroom() -> void:
	if s.area > 18.0:
		_training()
	else:
		_table(["breaktable"], "stackchair", 0.38, "tableset", _anywhere())
		_chair_row("stackchair", 5)
		_hang("whiteboard", 1, false)
	_add("gp_gunshelf", 0.5)
	_hang("gp_oldtarget", rng.randi_range(1, 2), false)
	_hang("gp_poster", rng.randi_range(1, 2), false)
	_hang("gp_rules", 1, false)


## Where people hear what grandfather's watch is worth.
func _loan_office() -> void:
	_add("gp_window", 1.0, "middle")
	_chair_row("stackchair", clampi(int(s.area / 5.0), 2, 6))
	_add("wd_safe", 0.7, "corner")
	_add_all([["files", 0.9], ["gp_pledgerack", 0.7], ["otrash", 0.8], ["gp_gunsafe", 0.4], ["oplant", 0.4], ["files", 0.5]])
	_hang("gp_rates", 1, false)
	_hang("gp_ticket", rng.randi_range(1, 2), false)
	_hang("gp_poster", 1, false)
	_hang("wallclock", 1 if rng.randf() < 0.6 else 0, false)


func _break_time() -> void:
	_crew_room()
	# Their own posters, not a burger's.
	var gone := {}
	for n in pieces.size():
		if String(pieces[n].d.g[0]) == "mf_poster":
			gone[n] = true
	if not gone.is_empty():
		_take_away(gone)
	_hang("gp_poster", 1 if rng.randf() < 0.8 else 0)


func _boss() -> void:
	_manager()
	_hang("gp_cams", 1, false)
	if _guns:
		_add("gp_gunsafe", 0.7, "corner")
	else:
		_add("wd_safe", 0.5, "corner")
	_hang("gp_poster", 1 if rng.randf() < 0.5 else 0)
