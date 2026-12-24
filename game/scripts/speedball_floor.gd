class_name SpeedballFloor
extends WeijerFloor
## Fills the shop of a Speedball: the counter along one end wall with the cigarettes behind it, coolers
## along the back, coffee and hot-ish food at the other end, low shelves in the middle, racks under the
## windows. p and q as in AllMartFloor; the counter is at q = 0.

const SHELF := 0.42               ## depth of the shelves
const PASS := 1.25                ## between them
const GOODS := [[K.G_CHIPS], [K.G_CANDY], [K.G_CHIPS, K.G_CANDY], [K.G_CANDY, K.G_BREAD], [K.G_JARS, K.G_CANS], [K.G_OIL, K.G_PAPER], [K.G_MEDS, K.G_CLEAN]]
const OUR_SIGNS := ["COFFEE", "COLD DRINKS", "SNACKS", "HOT-ISH FOOD", "BEER CAVE", "PAY HERE", "RESTROOM (1)", "EMPLOYEES ONLY"]


func _door_room(back: bool) -> float:
	return 1.15 if back else 1.6


func _gap_room() -> float:
	return 1.05


## Doors in the wall of the coolers take as little of it as can be.
func _round(at: Vector2, r: float) -> Rect2:
	if r != _gap_room():
		return super(at, r)
	return m.rect(at.x - 0.74, at.x + 0.74, at.y - r, at.y + r) if m.deep < Speedball.SHALLOW else m.rect(at.x - r, at.x + r, at.y - 0.74, at.y + 0.74)


func _sales() -> void:
	var line := -INF                      # the back of the shop
	var end := -INF                       # its far end
	for at: Vector2 in [_box.position, _box.end]:
		line = maxf(line, m.pq(at).x)
		end = maxf(end, m.pq(at).y)
	var f := m.front
	# A way in from every door, straight to the back in a deep shop.
	for d: Dictionary in _planner.doors:
		if not d.back:
			var q := m.pq(d.c).y
			_zone(m.rect(0.0, f + 2.4, q - 0.75, q + 0.75))
	var side := _counter(f, line)
	_cold(line, side, end)
	_hot(f, line, end)
	_middle(f, line, side, end)
	_windows(f, side, end)
	_about(f, line, side, end)


## The counter: returns where the shop begins beside it.
func _counter(f: float, line: float) -> float:
	_place = "counter"
	var deep := line - f
	var n := clampi(int((deep - 3.0) / 1.6), 2, 4)
	# Cabinets, the clerk's place and the counter, as close to the end wall and to the front as they fit.
	var at := Vector2.ZERO
	var best := INF
	var want := n
	for many in range(want, 1, -1):
		var off := 0.11
		while off < m.wide * 0.5:
			var p := f + 0.55
			while p + many * 1.6 < line - 1.4:
				var cost := off + (p - f) * 0.5 + (want - many) * 1.5
				if cost < best and _clear(p, p + many * 1.6, off, off + 0.42) and _clear(p, p + many * 1.6, off + 1.84, off + 2.52 + 0.4) and _clear(p, p + many * 1.6 + 1.35, off + 0.45, off + 1.8):
					best = cost
					at = Vector2(p, off)
					n = many
				p += 0.4
			off += 0.15
	if best == INF:
		return 0.4
	var q := at.y + 2.18
	var tops := ["s_scratch", "s_till", "s_till" if n > 3 else "s_impulse", "s_impulse"]
	for k in n:
		var p := at.x + 0.8 + k * 1.6
		put("s_smokes", p, at.y + 0.21, Vector2(0, 1), Vector3(1.6, 2.1, 0.42), {}, 1.0)
		put(tops[k], p, q, Vector2(0, 1), Vector3(1.6, 1.04, 0.68), {}, 1.1)
	var last := at.x + n * 1.6
	# So that nobody leans past the end by the windows.
	if at.x < f + 1.6:
		_zone(m.rect(f, at.x, q - 0.3, q + 0.3))
	_zone(m.rect(last, last + 1.4, at.y, q + 1.0))          # the way to the clerk's place
	_against(["s_safe", []], last + 1.75, 0.0, Vector2(0, 1), 1.0)
	signs.append(["PAY HERE", (at.x + last) * 0.5, q + 0.1, false, 1.9])
	return q + 0.34


## Room, and nothing in it?
func _clear(p0: float, p1: float, q0: float, q1: float) -> bool:
	var r := m.rect(p0, p1, q0, q1)
	return _inside(r) and _free(r)


## A piece against a wall, with its own size: q or p is moved along until there is room for it.
func _against(what: Array, p: float, q: float, way: Vector2, reach := 14.0) -> bool:
	var size := Cat.size(rng, design(what[0]))
	return _lean(what[0], size, p, q, way, reach, {"goods": what[1]} if not what[1].is_empty() else {})


func _lean(id: String, size: Vector3, p: float, q: float, way: Vector2, reach: float, look := {}, ahead := 1.0) -> bool:
	var h := Vector2(size.z, size.x) * 0.5 if way.x != 0.0 else Vector2(size.x, size.z) * 0.5
	var off := size.z * 0.5 + 0.11
	while off < reach:
		var c := Vector2(p, q) + way * off
		if _inside(m.rect(c.x - h.x, c.x + h.x, c.y - h.y, c.y + h.y)):
			return put(id, c.x, c.y, way, size, look, ahead)
		off += 0.1
	return false


func _cold(line: float, side: float, end: float) -> void:
	_place = "coolers"
	var q := 0.12
	var n := 0
	var first := INF
	var last := 0.0
	var beer := rng.randf_range(0.45, 0.7)
	while q + 0.75 < end - 0.1:
		var share := (q - side) / maxf(end - side, 1.0)
		var id := "s_beer" if share > beer else "s_cooler"
		var goods: Array = [K.G_BEER] if share > beer else _pick([[K.G_ENERGY, K.G_SODA], [K.G_SODA], [K.G_WATER, K.G_SODA], [K.G_ENERGY], [K.G_SODA, K.G_MILK]])
		var put_ := false
		for w: float in [2.4, 2.1, 1.5]:
			if q + w < end - 0.1 and _lean(id, Vector3(w, 2.1, 0.85), line, q + w * 0.5, Vector2(-1, 0), 2.5, {"goods": goods, "doors": 3 if w > 2.0 else 2}, 1.15):
				first = minf(first, q)
				q += w
				last = q
				put_ = true
				n += 1
				break
		if not put_ and _lean("s_cooler1", Vector3(0.75, 2.0, 0.72), line, q + 0.375, Vector2(-1, 0), 2.5, {"goods": [_pick([K.G_ENERGY, K.G_SODA, K.G_WATER])]}, 1.1):
			q += 0.77
			n += 1
			put_ = true
		if not put_:
			q += 0.15
	if n > 0 and last > first:
		signs.append(["COLD DRINKS", line - 1.25, lerpf(first, last, 0.3), true, 2.0])
		if last - first > 7.0:
			signs.append(["BEER CAVE", line - 1.25, lerpf(first, last, 0.8), true, 2.0])


func _hot(f: float, line: float, end: float) -> void:
	_place = "hot"
	var ids := ["s_coffeebar", "s_roller", "s_hotcase", "s_slush", "s_fountain", "s_nachos", "s_donuts", "s_microwave"]
	var p := f + 0.35
	var n := 0
	var tries := 0
	while n < ids.size() and p < line - 1.9 and tries < 200:
		tries += 1
		var size := Cat.size(rng, design(ids[n]))
		if p + size.x < line - 1.0 and _lean(ids[n], size, p + size.x * 0.5, end, Vector2(0, -1), 3.0, {}, 1.1):
			if n == 0:
				signs.append(["COFFEE", p + size.x * 0.5, end - 1.2, false, 1.8])
			elif n == 2:
				signs.append(["HOT-ISH FOOD", p, end - 1.2, false, 2.0])
			p += size.x + 0.02
			n += 1
		else:
			p += 0.2
	# What had no room there goes along the front.
	var q := end - 1.0
	while n < 4 and q > end * 0.5:
		var size := Cat.size(rng, design(ids[n]))
		if _lean(ids[n], size, f, q - size.x * 0.5, Vector2(1, 0), 2.0, {}, 1.1):
			q -= size.x
			n += 1
		else:
			q -= 0.25


## Two rows of low shelves back to back, as many as there is room for, along the front.
func _middle(f: float, line: float, side: float, end: float) -> void:
	_place = "snacks"
	var p0 := f + 2.42
	var p1 := line - 1.0 - 1.35
	var q0 := side + 1.45
	var q1 := end - 0.75 - 1.35
	if p1 - p0 < SHELF * 2.0:
		p0 = maxf(f + 1.5, p1 - SHELF * 2.0)
	if q1 - q0 < 1.2 or p1 - p0 < SHELF * 2.0 - 0.01:
		return
	var pitch := SHELF * 2.0 + PASS
	var rows := maxi(1, int((p1 - p0 + PASS) / pitch))
	pitch = minf((p1 - p0 + PASS) / rows, SHELF * 2.0 + 2.1)
	var start := (p0 + p1) * 0.5 - (rows * pitch - (pitch - SHELF * 2.0)) * 0.5
	# Runs of up to four pieces, with a way through between them.
	var along := q1 - q0
	var runs := maxi(1, ceili((along + 1.3) / 10.5))
	var long := (along + 1.3) / runs - 1.3
	for r in rows:
		var p := start + r * pitch + SHELF
		var h := rng.randf_range(1.36, 1.44)
		for k in runs:
			var from := q0 + k * (long + 1.3)
			var caps := long > 3.4
			var room := long - (0.86 if caps else 0.0)
			var many := maxi(1, int(room / 2.0)) if room >= 2.0 else 1
			var w := minf(room / many, 2.4)
			if w < 0.8:
				continue
			var q := from + (long - many * w) * 0.5
			for n in many:
				var whole := m.rect(p - SHELF, p + SHELF, q + n * w, q + (n + 1) * w)
				if not _inside(whole) or not _free(whole.grow(-0.01)):
					continue
				for way: int in [-1, 1]:
					var stuff: Array = GOODS[(r * 2 + k * 3 + (way + 1) / 2 + int(_theme)) % GOODS.size()]
					put("s_gondola" if w > 1.6 else "s_shelf1", p + way * SHELF * 0.5, q + (n + 0.5) * w, Vector2(way, 0), Vector3(w, h, SHELF),
						{"goods": [stuff[n % stuff.size()], stuff[(n + 1) % stuff.size()]], "ends": 3 if many == 1 else (1 if n == 0 else 0) | (2 if n == many - 1 else 0)})
			if caps:
				for s: float in [-1.0, 1.0]:
					put("s_cap", p, (q if s < 0.0 else q + many * w) + s * 0.215, Vector2(0, s), Vector3(SHELF * 2.0, h, SHELF), {"goods": _pick(GOODS)})
			if r == rows / 2:
				signs.append(["SNACKS", p, from + long * 0.5, true, 1.8])


## Under the windows and beside them.
func _windows(f: float, side: float, end: float) -> void:
	_place = "front"
	var glass := _bright()
	var low := ["s_papers", "s_lowshelf", "s_icecream", "s_lowshelf", "s_maps", "s_beerstack"]
	var high := ["s_atm", "s_lottery", "s_slots", "s_gadgets", "o_vending_snacks", "s_caps", "a_giftcards"]
	var q := side + 0.5
	var a := rng.randi() % low.size()
	var b := 0
	while q < end - 1.2:
		var bright: bool = glass.any(func(g): return q + 0.5 > g.x and q + 0.2 < g.y)
		var id: String = low[a % low.size()] if bright else high[b % high.size()]
		var size := Cat.size(rng, design(id))
		var look: Dictionary = Cat.look(rng, design(id), "budget")
		if id == "s_lowshelf":
			look["goods"] = _pick(GOODS)
		elif id == "s_beerstack":
			look["goods"] = [K.G_BEER]
		if _lean(id, size, f, q + size.x * 0.5, Vector2(1, 0), 1.6, look, 0.95):
			q += size.x + rng.randf_range(0.1, 0.5)
			if bright:
				a += 1
			else:
				b += 1
		else:
			q += 0.2


## From where to where along q the front is of glass.
func _bright() -> Array:
	var out := []
	for k in _ring.size():
		if k < _glass.size() and _glass[k]:
			var a := m.pq(_ring[k]).y
			var b := m.pq(_ring[(k + 1) % _ring.size()]).y
			out.append(Vector2(minf(a, b), maxf(a, b)))
	return out


## Small racks wherever there is still a place for them, a barrel, a stack of beer.
func _about(f: float, line: float, side: float, end: float) -> void:
	_place = "front"
	var want := ["s_shades", "s_jerky", "s_trees", "s_barrel", "s_gadgets", "s_beerstack", "s_jerky", "s_barrel"]
	var area := (line - f) * (end - side)
	var n := clampi(int(area / 18.0), 3, want.size())
	for k in n:
		var id: String = want[k]
		var size := Cat.size(rng, design(id))
		for _try in 40:
			var near := k < 3                    # by the counter
			var q := side + rng.randf_range(1.3, 2.4) if near else rng.randf_range(side + 1.3, end - 1.6)
			var p := rng.randf_range(f + 1.0, line - 1.7)
			var r := maxf(size.x, size.z) * 0.5
			if _free(m.rect(p - r - 0.75, p + r + 0.75, q - r - 0.75, q + r + 0.75)):
				if put(id, p, q, Vector2(0, -1) if near else _pick([Vector2(1, 0), Vector2(-1, 0)]), size, {"goods": [K.G_BEER if id == "s_beerstack" else K.G_GADGETS]} if id in ["s_beerstack", "s_gadgets"] else {}):
					break


func _sign_at(name: String) -> Array:
	var n := OUR_SIGNS.find(name)
	return [K.SB_DEPT_A + n / 4, n % 4]


## Flat lights in the ceiling, and signs close under it.
func _overhead(z: float, height: float) -> ArrayMesh:
	var kit := SpeedballMaker.new()
	kit.brand = _brand
	var lit := Color(1, 1, 1, K.AM_LAMP / 255.0)
	var rim := Color(0.86, 0.86, 0.84, K.ENAMEL / 255.0)
	for i in int(m.deep / 2.4):
		for j in int(m.wide / 3.0):
			var p := 1.2 + i * 2.4
			var q := 1.5 + j * 3.0
			var r := _room_at(m.point(p, q))
			if r < 0 or [Vector2(0.4, 0.75), Vector2(-0.4, 0.75), Vector2(0.4, -0.75), Vector2(-0.4, -0.75)].any(func(d): return _room_at(m.point(p + d.x, q + d.y)) != r):
				continue
			_hang_at(kit, p, q, z)
			kit.box(-0.62, 0.62, height - 0.05, height - 0.015, -0.32, 0.32, rim, FurnitureKit.SIDES | FurnitureKit.BOTTOM)
			kit.box(-0.56, 0.56, height - 0.055, height - 0.05, -0.26, 0.26, lit, FurnitureKit.BOTTOM)
	for s: Array in signs:
		if _room_at(m.point(s[1], s[2])) < 0:
			continue
		_hang_at(kit, s[1], s[2], z, not s[3])
		var w: float = s[4]
		var y1 := height - 0.12
		var y0 := y1 - w * 0.25
		var line := _sign_at(s[0])
		kit.box(-w * 0.5 - 0.02, w * 0.5 + 0.02, y0 - 0.02, y1 + 0.02, -0.025, 0.025, SpeedballMaker.TAR, FurnitureKit.ALL)
		for turn: float in [0.0, PI]:
			kit.inside(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), func(): kit.strip(-w * 0.5, w * 0.5, y0, y1, 0.027, line[0], line[1]))
		for x: float in [-w * 0.42, w * 0.42]:
			kit.box(x - 0.008, x + 0.008, y1, height, -0.008, 0.008, Color(0.5, 0.5, 0.5, K.STEEL / 255.0), FurnitureKit.SIDES)
	return kit.main.mesh()
