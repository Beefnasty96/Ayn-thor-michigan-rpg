class_name AddressPlates
extends RefCounted
## The house numbers on the buildings of a tile: a small plate beside the front door of a house, a bigger one over the
## door of a business. Which number a building has comes from AddressBook. Runs on worker threads.

const VIEW := 260.0                  ## plates are drawn this far (to the middle of a 250 m piece of a tile)
const THICK := 0.018
## Height of the numerals and of the plate, meters.
const HOUSE := [0.135, 0.21]         ## a bit bigger than most real ones, to be readable on a handheld
const SHOP := [0.15, 0.23]
const EYE := 1.62                    ## middle of the plate of a house above its floor
## Painted and cast plates; the numerals are white.
const PAINTS := [Color(0.05, 0.05, 0.055), Color(0.05, 0.05, 0.055), Color(0.16, 0.10, 0.06), Color(0.05, 0.10, 0.20), Color(0.05, 0.16, 0.10), Color(0.30, 0.06, 0.06)]
const WITH_PLATE_BESIDE := ["house", "apartment", "garage", "shed", "barn", "church"]


## Building -> its addresses, as AddressBook.read gives them.
static func by_building(t: Dictionary, occ: Dictionary) -> Dictionary:
	var out := {}
	for a: Dictionary in AddressBook.read(t.i, t.j):
		if a.flags & (AddressBook.NO_BUILDING | AddressBook.ALSO):
			continue
		var bi := building_at(occ, a.at)
		if bi < 0:
			continue
		if not out.has(bi):
			out[bi] = []
		out[bi].append(a)
	return out


## The building at a place of the tile or right beside it, -1: none. The smallest, where they overlap.
static func building_at(occ: Dictionary, p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for bi: int in occ.cells.get(Vector2i(floori(p.x / 8.0) + dx, floori(p.y / 8.0) + dy), []):
				var ring: PackedVector2Array = occ.rings[bi]
				var d := 3.0
				if Geometry2D.is_point_in_polygon(p, ring):
					d = -1.0 / (1.0 + absf(InteriorBuilder._signed_area(ring)))
				else:
					for q in ring.size():
						d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])))
				if d < 3.0 and d < best_d:
					best_d = d
					best = bi
	return best


## Meshes for the material of the road signs.
static func build(t: Dictionary, plans: Array, looks: Array, occ: Dictionary, grid: Dictionary) -> Array:
	var kits := {}
	var all := by_building(t, occ)
	for bi: int in all:
		var b: Dictionary = t.vec.buildings[bi]
		if Hospital.is_wing(b) and b.hosp.h.set == Airports.SET and b.hosp.h.k in ["h", "n"]:
			continue                   # hangars have numbers of their own over the doors
		for p: Dictionary in place(all[bi], bi, plans[bi], looks[bi], occ, grid):
			_draw(StreetSigns._piece(kits, p.at), p)
	var out := []
	for k: StreetSigns.Kit in kits.values():
		var m := k.mesh()
		if m != null:
			out.append(m)
	return out


## Where the plates of a building go: [{"text", "at" (tile-local), "z" (their middle), "in" (into the wall), "size" (HOUSE or SHOP), "paint"}].
static func place(own: Array, bi: int, plan: Dictionary, look: Dictionary, occ: Dictionary, grid: Dictionary) -> Array:
	if look.is_empty():
		return []
	var out := []
	var doors := InteriorBuilder.all_doors(plan)
	if plan.get("kind", "") == SelfStorage.KIND and doors[0].has("bay"):
		return []                        # (rows of units have numbers of their own)
	if doors.is_empty():
		var wall := _front_wall(occ.rings[bi], bi, occ, grid)
		if not wall.is_empty() and float(look.top) > 1.0:
			out.append(_plate(say(own), wall[0], float(look.floor) + minf(2.0, float(look.top) - 0.3), wall[1], SHOP, look))
		return out
	if (plan.get("units", []) as Array).is_empty() or own.size() == 1:
		var at := doors.filter(func(d): return d.get("use", "") != "bays")
		out.append(_at_door(say(own), at[0] if not at.is_empty() else doors[0], look, doors))
		return out
	# A row of shops: each door has the number that is closest to it.
	for d: Dictionary in doors:
		var near: Dictionary = own[0]
		for a: Dictionary in own:
			if (a.at as Vector2).distance_to(d.c) < (near.at as Vector2).distance_to(d.c):
				near = a
		out.append(_at_door(AddressBook.number_text(near), d, look, doors))
	return out


## What the plate of a building says: its number, two ("12 & 14"), or from the first to the last.
static func say(own: Array) -> String:
	var on := {}
	for a: Dictionary in own:
		on[a.street] = on.get(a.street, 0) + 1
	var street: int = own[0].street
	for s: int in on:
		if on[s] > on[street]:
			street = s
	var list := own.filter(func(a): return a.street == street)
	list.sort_custom(func(a, b): return a.n < b.n or a.n == b.n and a.suffix < b.suffix)
	var first := AddressBook.number_text(list[0])
	if list.size() == 1:
		return first
	var last := AddressBook.number_text(list[-1])
	if int(list[0].n) == int(list[-1].n):
		return str(list[0].n)            # 12A to 12F
	return "%s %s %s" % [first, "&" if list.size() == 2 else "-", last]


static func width(text: String, size: Array) -> float:
	return (StreetSigns.Kit.text_width(text) - 2.0 * SignArt.LETTERS[SignArt.END * 3 + 2]) * float(size[0]) / SignArt.CAPS + float(size[0]) * 0.9


static func _plate(text: String, at: Vector2, z: float, inward: Vector2, size: Array, look: Dictionary) -> Dictionary:
	return {"text": text, "at": at, "z": z, "in": inward, "size": size, "paint": PAINTS[int(look.rnd) % PAINTS.size()] if size == HOUSE else PAINTS[0]}


static func _at_door(text: String, d: Dictionary, look: Dictionary, doors: Array) -> Dictionary:
	var e: Vector2 = d.e
	var dw := InteriorBuilder.door_w(d)
	var start: Vector2 = d.a
	if look.kind in WITH_PLATE_BESIDE:
		# On the plain wall between the door and the next window.
		var w: Dictionary = look.walls[int(d.q)]
		var gs: float = d.s
		var a := 0.0
		var b: float = w.seg
		var plain := true
		if int(w.n) > 0:
			plain = not Facade.runs(w) and not Facade.BIG_DOOR.has(int(w.g))
			var bw: float = w.bw
			a = Facade.MARGIN + clampi(floori((gs - Facade.MARGIN) / bw + 0.001), 0, int(w.n) - 1) * bw
			b = Facade.MARGIN + clampi(ceili((gs + dw - Facade.MARGIN) / bw - 0.001), 1, int(w.n)) * bw
		for o: Dictionary in doors:
			if int(o.q) == int(d.q) and float(o.s) > gs:         # the garage doors beside it
				b = minf(b, maxf(float(o.s), gs + dw))
			elif int(o.q) == int(d.q) and float(o.s) < gs:
				a = maxf(a, minf(float(o.s) + InteriorBuilder.door_w(o), gs))
		var wide := width(text, HOUSE)
		var right := b - gs - dw
		var left := gs - a
		if plain and maxf(left, right) > wide + 0.22:
			var x := dw + 0.16 + wide * 0.5 if right >= left else -0.16 - wide * 0.5
			return _plate(text, start + e * x, float(d.floor) + EYE, d.in, HOUSE, look)
	# Beside the number that a big door of a fire station has over it.
	var mid := dw * 0.5 + (0.34 + width(text, SHOP) * 0.5 if d.get("use", "") == "bays" else 0.0)
	return _plate(text, start + e * mid, float(d.floor) + InteriorBuilder.door_h(d) + InteriorBuilder.CASING + 0.02 + SHOP[1] * 0.5, d.in, SHOP, look)


## For buildings without a door (parking decks, stadiums): the middle of the wall that is nearest to a street, [place, into the wall].
static func _front_wall(ring: PackedVector2Array, bi: int, occ: Dictionary, grid: Dictionary) -> Array:
	var best := []
	var best_score := INF
	var area := InteriorBuilder._signed_area(ring)
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		if seg < 1.5:
			continue
		var e := (p1 - p0) / seg
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		var mid := (p0 + p1) * 0.5
		if InteriorBuilder._inside_other(occ, mid - inward * 0.6, bi):
			continue
		var score := InteriorBuilder._street_dist(grid, mid, inward) - minf(seg, 30.0) * 0.1
		if score < best_score:
			best_score = score
			best = [mid, inward]
	return best


static func _draw(kit: StreetSigns.Kit, p: Dictionary) -> void:
	var way := Vector3(p.in.x, 0, p.in.y)
	var at := Vector3(p.at.x, p.z, p.at.y)
	var caps: float = p.size[0]
	var paint: Color = p.paint
	paint.a = 0.5                        # stays readable in the shade
	var wide := width(p.text, p.size)
	# Its back is a little off the wall: right in it, it would show in the room behind.
	var mid := at - way * (THICK * 0.5 + 0.002)
	kit.box(mid, way, Vector3(wide, p.size[1], THICK - 0.004), paint, paint)
	var scale := caps / SignArt.CAPS
	var r := way.cross(Vector3.UP)
	var face := at - way * (THICK + 0.003)
	var x := -(wide - caps * 0.9) * 0.5
	for q in String(p.text).length():
		var code := clampi(String(p.text).unicode_at(q) - 32, 0, 94)
		var w: float = SignArt.LETTERS[code * 3 + 2]
		if code > 0:
			var art := Rect2(SignArt.LETTERS[code * 3], SignArt.ROWS_TOP + SignArt.ROW * SignArt.LETTERS[code * 3 + 1] + SignArt.INNER.x,
				w, SignArt.INNER.y - SignArt.INNER.x)
			kit.picture(face + r * (x + w * scale * 0.5), way, Vector2(w * scale, art.size.y * scale), art, paint)
		x += w * scale
