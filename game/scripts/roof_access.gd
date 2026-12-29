class_name RoofAccess
extends RefCounted
## A way up to the roof of every building nobody lives in.
##   Up to TALL meters: a steel ladder on an outside wall, at the back if possible, clear of doors and windows.
##   Taller ones: a ladder on the top floor, through a hatch. InteriorBuilder puts it in when it builds the inside
##   (choose_inside()); if there is no place for one, the outside ladder planned here is used after all.
##   Low buildings with no wall free on the outside get the hatch too, and if that fails as well a ladder
##   from the roof of the neighbor they stand against.
## Ladders knows how to use them, RoofKit draws them. Safe on worker threads.
##
## A ladder, in the tile's coordinates:
##   {"p": Vector2, the middle of its rungs, "in": Vector2, the way somebody on it faces, "off": meters from the wall,
##    "body": Vector2, where they hang, "low": height of the ground there, "top": height their feet must get to,
##    "rail": height of the roof's edge, "land": Vector3 where they step off, "hatch": inside, through a hatch,
##    "tint": Color, "bi": building}

const TALL := 14.5               ## meters from the ground to the roof
const HANG := 0.42               ## from the rungs to the middle of somebody on them
const WIDE := 0.46
const RESIDENTIAL := ["house", "apartment", "garage", "shed"]
## Not buildings, or nothing to stand on.
const NOTHING := ["bridge", "carport"]
const SMALLEST := 45.0           ## m², for roofs on posts: gas stations yes, porches no
const HATCH := 0.92              ## the hole
const CURB := 0.30               ## its rim over the roof
const FARTHEST := 1.75           ## how far from the wall a ladder can stand, round the edge of a roof
const PIECES := 16               ## a tile is drawn in this many squared pieces


static func is_public(b: Dictionary, plan: Dictionary, listings: Array) -> bool:
	var cls := String(b.c)
	if cls in NOTHING:
		return false
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3:
		return false
	var area := absf(InteriorBuilder._signed_area(ring))
	if cls == "roof":
		return area >= SMALLEST
	if cls in InteriorBuilder.NO_DOOR:
		return true
	if not (plan.get("units", []) as Array).is_empty():
		return true
	var kind: String = plan.get("kind", "")
	if kind == "":
		kind = BuildingKinds.classify(cls, listings, area, (float(b.e) if b.has("g") else float(b.t)) - float(b.b))
	return not kind in RESIDENTIAL


## Plans the way up for every building of a tile. Returns the outside ladders; what has to be done inside
## is noted in the building's plan as "roof": {"inside": true, "instead": ladder or {}}.
## tris: [vertices, indices] of what the chains have on their walls and roofs.
static func plan(t: Dictionary, plans: Array, looks: Array, listings: Dictionary, occ: Dictionary, grid: Dictionary, tris: Array) -> Array:
	var out := []
	if t.get("open_water", false):
		return out
	var site := Site.new(t, plans, looks, occ, grid, tris)
	var buildings: Array = t.vec.get("buildings", [])
	for bi in buildings.size():
		if (looks[bi] as Dictionary).is_empty() or buildings[bi].has("cap") or not is_public(buildings[bi], plans[bi], listings.get(bi, [])):
			continue
		var way := site.way_up(bi)
		if way.has("p"):
			out.append(way)
	return out


# ------------------------------------------------------------------ the roof

## Height of the roof at a point of the tile.
static func roof_at(b: Dictionary, p: Vector2) -> float:
	if not b.has("g"):
		return b.t
	var g := gable(b)
	return lerpf(b.t, b.e, clampf(absf((p - g.mid).dot(g.out)) / g.half, 0.0, 1.1))


## {"mid", "out": across the ridge, "half": from the ridge to the eaves, "long": half the length of the ridge}
static func gable(b: Dictionary) -> Dictionary:
	var c := []
	for k in 4:
		c.append(Vector2(b.g[k * 2], b.g[k * 2 + 1]))
	if c[0].distance_to(c[1]) < c[1].distance_to(c[2]):
		c = [c[1], c[2], c[3], c[0]]
	return {"mid": (c[0] + c[1] + c[2] + c[3]) * 0.25, "out": ((c[2] as Vector2) - c[1]).normalized(), "half": c[1].distance_to(c[2]) * 0.5,
		"long": c[0].distance_to(c[1]) * 0.5}


static func ring_has(ring: PackedVector2Array, holes: Array, p: Vector2, r: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r), Vector2(r, r) * 0.7, Vector2(-r, r) * 0.7, Vector2(r, -r) * 0.7, Vector2(-r, -r) * 0.7]:
		if not Geometry2D.is_point_in_polygon(p + o, ring):
			return false
		for h: PackedVector2Array in holes:
			if Geometry2D.is_point_in_polygon(p + o, h):
				return false
	return true


static func tint(rnd: int) -> Color:
	return [Color(0.62, 0.64, 0.65), Color(0.62, 0.64, 0.65), Color(0.55, 0.57, 0.58), Color(0.80, 0.62, 0.10), Color(0.16, 0.16, 0.17), Color(0.44, 0.27, 0.19)][rnd % 6]


# ------------------------------------------------------------------ outside

class Site:
	var t: Dictionary
	var plans: Array
	var looks: Array
	var occ: Dictionary
	var grid: Dictionary
	var tris: Array
	var fences: Dictionary
	var rings: Array                 ## the tile's buildings, then those just outside it
	var cells: Dictionary
	var own := 0
	var decks := {}                  ## bridges, by 16 m cells: [from, to, how close is too close]
	var _boxes := []                 ## of all triangles in tris, made when first needed

	func _init(tile: Dictionary, plans_: Array, looks_: Array, occ_: Dictionary, grid_: Dictionary, tris_: Array) -> void:
		t = tile
		plans = plans_
		looks = looks_
		occ = occ_
		grid = grid_
		tris = tris_
		fences = t.get("fence_cells", {})
		rings = occ.rings.duplicate()
		own = rings.size()
		for rd: Dictionary in t.vec.get("roads", []):
			if rd.has("br"):
				var p: Array = rd.p
				for q in p.size() / 3 - 1:
					var a := Vector2(p[q * 3], p[q * 3 + 1])
					var b := Vector2(p[q * 3 + 3], p[q * 3 + 4])
					var wide := float(rd.w) * 0.5 + (MapTileBuilder.SIDEWALK_W if rd.has("sw") else 0.45) + 0.6
					var box := Rect2(a, Vector2.ZERO).expand(b).grow(wide)
					for y in range(floori(box.position.y / 16.0), floori(box.end.y / 16.0) + 1):
						for x in range(floori(box.position.x / 16.0), floori(box.end.x / 16.0) + 1):
							decks[Vector2i(x, y)] = decks.get(Vector2i(x, y), []) + [[a, b, wide]]
		cells = occ.cells.duplicate()
		var near := Rect2(0, 0, 1000, 1000).grow(60.0)
		for b: Dictionary in t.get("around", {}).get("buildings", []):
			if b.ring.size() < 3 or not near.has_point(b.ring[0]):
				continue
			var box := StreetEdges._box(b.ring)
			for cx in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
				for cy in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
					var key := Vector2i(cx, cy)
					cells[key] = cells.get(key, []) + [rings.size()]
			rings.append(b.ring)

	## The building that covers p, or -1.
	func hit(p: Vector2, but := -1) -> int:
		for bi: int in cells.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
			if bi != but and Geometry2D.is_point_in_polygon(p, rings[bi]):
				return bi
		return -1

	func top_of(bi: int) -> float:
		return INF if bi >= own else float(t.vec.buildings[bi].t)

	func way_up(bi: int) -> Dictionary:
		var b: Dictionary = t.vec.buildings[bi]
		var plan: Dictionary = plans[bi]
		# A motel's floors are buildings of their own: only the highest has a roof, and no room has a hatch.
		if Hotels.is_motel(b):
			return {} if Hotels.has_over(b) else outside(bi, false)
		if b.has("hosp") and b.hosp.w.has("under"):
			return {}                        # the roof over it is another wing's
		var out := outside(bi, false)
		var high := (float(b.e) if b.has("g") else float(b.t)) - (float(out.low) if not out.is_empty() else float(b.b) + 0.3)
		# The chains' own stores are one storey high, and full.
		var room: bool = not plan.is_empty() and not b.has("amt") and not b.has("mall") and not b.has("stadium") and not (b.has("mcf") and not b.mcf.share)
		if not out.is_empty() and (high < TALL or b.has("g") or not room) and not (out.front and room):
			return out
		if room:
			if out.is_empty():
				out = outside(bi, true)
			plan["roof"] = {"inside": true, "instead": out}
			return {}
		return out if not out.is_empty() else outside(bi, true)

	## A ladder on an outside wall, or {}. from_roof: standing on the roof of a lower building against it.
	func outside(bi: int, from_roof: bool) -> Dictionary:
		var b: Dictionary = t.vec.buildings[bi]
		var ring: PackedVector2Array = occ.rings[bi]
		var holes: Array = (b.i as Array).map(func(h): return InteriorBuilder._ring({"o": h}))
		var area := InteriorBuilder._signed_area(ring)
		var look: Dictionary = looks[bi]
		var doors := InteriorBuilder.all_doors(plans[bi])
		var is_gable: bool = b.has("g")
		var g := RoofAccess.gable(b) if is_gable else {}
		var eave: float = b.e if is_gable else b.t
		var chain: bool = b.has("amt") or b.has("mcf") or b.has("vv") or b.has("hosp") or b.has("mall") or b.has("stadium")
		var found := []
		for q in ring.size():
			var p0 := ring[q]
			var p1 := ring[(q + 1) % ring.size()]
			var seg := p0.distance_to(p1)
			if seg < 0.75 or (b.has("mall") and (int(b.mall.who[q]) >= 0 or int(b.mall.ent[q]) >= 0)):
				continue
			if Hotels.is_motel(b) and b.hosp.w.m.any(func(row): return int(row[0]) == q):
				continue                      # the doors, and the gallery along them
			var e := (p1 - p0) / seg
			var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
			var off := 0.16
			if is_gable:
				# Along the ridge, in front of the overhang.
				if absf(e.dot(g.out)) > 0.2:
					continue
				off = g.half - absf(((p0 + p1) * 0.5 - g.mid).dot(g.out)) + 0.45 + 0.06
				if off > FARTHEST or off < 0.1:
					continue
			var front := 0
			var spans := []
			for d: Dictionary in doors:
				if int(d.q) == q:
					front = 2 if not d.has("back") else maxi(front, 1)
					spans.append([float(d.s) - 0.45, float(d.s) + InteriorBuilder.door_w(d) + 0.45])
			var street := InteriorBuilder._street_dist(grid, (p0 + p1) * 0.5, inward) if not from_roof else 0.0
			var w: Dictionary = look.walls[q]
			for s: float in _places(w, seg):
				if spans.any(func(x): return s + WIDE * 0.5 > x[0] and s - WIDE * 0.5 < x[1]):
					continue
				var score := _glass(w, s) * 4.0 + front * 4.0 - minf(street, 30.0) * 0.12 + absf(s - seg * 0.5) * 0.02
				if not Rect2(1, 1, 998, 998).has_point(p0 + e * s - inward):
					score += 6.0              # on the next tile, whose ground isn't known here
				found.append([score, p0 + e * s, inward, off, front, q])
		found.sort_custom(func(x, y): return x[0] < y[0])
		var tries := 0
		for f: Array in found:
			var l := _try(b, bi, ring, holes, f[1], f[2], f[3], eave, chain, from_roof, f[5])
			if l.is_empty():
				continue
			l["front"] = int(f[4]) == 2
			if from_roof:
				return l
			tries += 1
			if _reached(l.body, -l["in"], bi):
				return l
			if tries > 24:
				break
		return {}

	## Where along a wall a ladder can go, clear of the windows: at its ends and between the bays.
	func _places(w: Dictionary, seg: float) -> Array:
		if seg < 1.1:
			return [seg * 0.5]
		var out := [0.36, seg - 0.36]
		var n: int = w.n
		if n > 1 and n < 60:
			for k in range(1, n):
				out.append(Facade.MARGIN + k * float(w.bw))
		else:
			for k in range(1, mini(int(seg / 1.5), 40)):
				out.append(seg * k / mini(int(seg / 1.5), 40))
		return out

	## Share of the ladder's width that is in front of a window, in any storey.
	func _glass(w: Dictionary, s: float) -> float:
		if int(w.n) == 0:
			return 0.0
		var most := 0.0
		for style: int in [w.g, w.u]:
			if style == Facade.NONE:
				continue
			var x := (s - Facade.MARGIN) / float(w.bw)
			if x < -0.2 or x > float(w.n) + 0.2:
				continue
			var k := clampi(floori(x), 0, int(w.n) - 1)
			var half := Facade.window_width(style, w.bw) * 0.5
			for m: int in [k - 1, k, k + 1]:
				if m >= 0 and m < int(w.n):
					var c := Facade.MARGIN + (m + 0.5) * float(w.bw)
					most = maxf(most, minf(s + WIDE * 0.5, c + half) - maxf(s - WIDE * 0.5, c - half))
		return clampf(most / WIDE, 0.0, 1.0)

	func _try(b: Dictionary, bi: int, ring: PackedVector2Array, holes: Array, at: Vector2, inward: Vector2, off: float, eave: float, chain: bool, from_roof: bool, q: int) -> Dictionary:
		var side := Vector2(-inward.y, inward.x)
		var edge := eave
		var low := 0.0
		var base := {}
		if chain:
			base = _on_the_wall(at, inward, side, b, eave)
			if base.is_empty():
				return {}
			off = maxf(off, base.out + 0.10)
			edge = maxf(edge, base.top)
			if off > FARTHEST:
				return {}
		var body := at - inward * (off + HANG)
		# Nothing built where somebody climbs, nor right behind them.
		for d: Array in decks.get(Vector2i((body / 16.0).floor()), []):
			if Geometry2D.get_closest_point_to_segment(body, d[0], d[1]).distance_to(body) < d[2]:
				return {}
		# (Its own walls, where they go round a corner.)
		for s: float in [-0.40, 0.0, 0.40]:
			for d: float in [HANG * 0.5, HANG, HANG + 0.40]:
				if Geometry2D.is_point_in_polygon(at - inward * (off + d) + side * s, ring):
					return {}
		var under := -1
		for d: float in [0.25, off + HANG * 0.5, off + HANG + 0.38]:
			for s: float in [-0.38, 0.0, 0.38]:
				var o := hit(at - inward * d + side * s, bi)
				if o >= 0:
					if not from_roof or top_of(o) > eave - 1.2 or (under >= 0 and under != o):
						return {}
					under = o
				elif from_roof:
					return {}
		if from_roof:
			if t.vec.buildings[under].has("g"):
				return {}
			low = top_of(under)
		else:
			low = MapTileBuilder.height_at(t, body.x, body.y)
			for s: Vector2 in [side, -side, -inward]:
				var p := body + s * 0.4
				low = maxf(low, MapTileBuilder.height_at(t, p.x, p.y) - 0.15)
			if fences.has(FenceKit.cell(body)) or fences.has(FenceKit.cell(at - inward * off)):
				return {}
			if eave - low < 1.0 or (chain and not (_free(body, low, inward) and _free(body - inward * 0.4, low, inward))):
				return {}
		# Where to step off.
		var land := Vector3.INF
		for d: float in ([0.8, 1.1, 1.5] if not chain else [0.8, 1.1, 1.5, 1.9]):
			var p := at + inward * d
			if not RoofAccess.ring_has(ring, holes, p, 0.4) or _covered(p, bi, eave):
				continue
			var z := RoofAccess.roof_at(b, p)
			if chain and not _free(p, z, inward):
				continue
			land = Vector3(p.x, z, p.y)
			break
		if land == Vector3.INF:
			# Something narrow: its middle.
			var p := at + inward * 0.5
			if not chain and Geometry2D.is_point_in_polygon(p, ring) and not _covered(p, bi, eave) and Geometry2D.is_point_in_polygon(p + inward * 0.4, ring):
				land = Vector3(p.x, RoofAccess.roof_at(b, p), p.y)
			else:
				return {}
		return {"p": at - inward * off, "in": inward, "off": off, "body": body, "low": low, "top": edge + 0.06, "rail": edge, "land": land, "hatch": false,
			"tint": RoofAccess.tint(absi(hash(ring[0]))), "bi": bi, "wall": q}

	## Does a higher building stand over this place on the roof?
	func _covered(p: Vector2, bi: int, eave: float) -> bool:
		for o: Vector2 in [Vector2.ZERO, Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)]:
			var n := hit(p + o, bi)
			if n >= 0 and top_of(n) > eave + 0.3:
				return true
		return false

	# What the chains have on their walls: awnings, bands, roof edges, bins.

	func _all_boxes() -> void:
		if not _boxes.is_empty() or tris.is_empty():
			return
		for part: Array in tris:
			var v: PackedVector3Array = part[0]
			var idx: PackedInt32Array = part[1]
			var by := {}
			for k in range(0, idx.size(), 3):
				var a := v[idx[k]]
				var b := v[idx[k + 1]]
				var c := v[idx[k + 2]]
				var lo := a.min(b).min(c)
				var up := a.max(b).max(c)
				if up.x - lo.x > 400.0 or up.z - lo.z > 400.0:
					continue
				for y in range(floori(lo.z / 8.0), floori(up.z / 8.0) + 1):
					for x in range(floori(lo.x / 8.0), floori(up.x / 8.0) + 1):
						var key := Vector2i(x, y)
						if not by.has(key):
							by[key] = PackedInt32Array()
						by[key].append(k)
			_boxes.append([v, idx, by])

	## What stands in a strip from the wall at `at` outwards, as boxes seen from there: x along the wall,
	## y the height, z out from it.
	func _things(at: Vector2, side: Vector2, out: Vector2) -> Array:
		_all_boxes()
		var list := []
		for part: Array in _boxes:
			var seen := {}
			for key: Vector2i in [Vector2i((at / 8.0).floor()), Vector2i(((at + out * 2.4) / 8.0).floor()), Vector2i(((at - out * 2.4) / 8.0).floor())]:
				for k: int in part[2].get(key, PackedInt32Array()):
					if seen.has(k):
						continue
					seen[k] = true
					var box := AABB()
					for e in 3:
						var p: Vector3 = part[0][part[1][k + e]]
						var d := Vector2(p.x, p.z) - at
						var o := Vector3(d.dot(side), p.y, d.dot(out))
						box = AABB(o, Vector3.ZERO) if e == 0 else box.expand(o)
					list.append(box)
		return list

	## {"out": how far what is on the wall sticks out here, "top": how high its edge is}, or {} if there is no room.
	func _on_the_wall(at: Vector2, inward: Vector2, side: Vector2, b: Dictionary, eave: float) -> Dictionary:
		var ground := MapTileBuilder.height_at(t, at.x - inward.x * 0.6, at.y - inward.y * 0.6)
		var out := 0.0
		var top := eave
		var list := _things(at, side, -inward)
		for box: AABB in list:
			if box.end.x < -0.36 or box.position.x > 0.36 or box.end.y < ground + 0.12:
				continue
			if box.end.z > 0.01 and box.position.z < FARTHEST:
				if box.position.y < ground + 2.0 and box.end.z > 0.15:
					return {}
				out = maxf(out, box.end.z)
			if box.end.z > -0.6 and box.position.z < 0.6:
				top = maxf(top, box.end.y)
		if top > eave + 1.0:
			return {}                    # a tower or a sign
		return {"out": out, "top": top}

	## Room to stand at p, as far as the chains' things go? Seen along the wall: the box round a long band on the edge of a
	## roof that stands at an angle to the map would cover all of the roof.
	func _free(p: Vector2, z: float, inward: Vector2) -> bool:
		for box: AABB in _things(p, Vector2(-inward.y, inward.x), -inward):
			if box.grow(0.36).has_point(Vector3(0, clampf(z + 1.0, box.position.y, box.end.y), 0)) and box.end.y > z + 0.12 and box.position.y < z + 1.8:
				return false
		return true

	## Can somebody get to p from the street? `out`: away from the wall.
	func _reached(p: Vector2, out: Vector2, bi: int) -> bool:
		for k in 14:
			var x := p + out * (k + 1) * 2.0
			if hit(x) >= 0 or hit(x - out) >= 0:
				break
			if k == 13 or grid.has(Vector2i((x / 8.0).floor())):
				return true
		# Between buildings: look for a way out.
		var from := Vector2i(p.floor())
		var seen := {from: true}
		var todo := [from]
		var n := 0
		while n < todo.size() and n < 2200:
			var c: Vector2i = todo[n]
			n += 1
			var here := Vector2(c) + Vector2(0.5, 0.5)
			if here.distance_to(p) > 26.0 or grid.has(Vector2i((here / 8.0).floor())) and here.distance_to(p) > 9.0:
				return true
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not seen.has(c + d):
					seen[c + d] = true
					if hit(here + Vector2(d)) < 0 and hit(here + Vector2(d) * 0.5) < 0:
						todo.append(c + d)
		return false


# ------------------------------------------------------------------ inside

## Which rooms are best for it: the stairs, corridors, store rooms; not where people sleep or wash.
static func _liking(role: String) -> float:
	if role == "stair":
		return 0.0
	if role.begins_with("corridor") or role == "foyer":
		return 1.0
	if role in ["storage", "closet", "kitchen_pro", "locker"]:
		return 2.0
	if role in ["bathroom", "restroom", "exam", "patient", "hotel_room", "apartment", "bedroom", "cells", "vault"]:
		return 7.0
	if role in ["sc_hall", "sc_janitor", "sc_store"]:
		return 1.5
	if role.begins_with("hp_") or role.begins_with("sc_"):
		return 5.0                   # operating rooms, classrooms and the like
	return 4.0


## A place for a ladder and a hatch over it on the storey the planner has just solved, {} if there is none.
## The ladder is as described above; more, in the building's frame: "hole": Rect2 through ceiling and roof,
## "keep": Rect2 nothing may stand in, "stand": Vector2 in front of it, "room".
static func choose_inside(b: Dictionary, planner: FloorPlanner, solved: Dictionary, fr: InteriorBuilder.Frame, k: int, z: float, instead: Dictionary) -> Dictionary:
	var stair := planner.stair()
	var flight := Rect2() if stair.is_empty() else (stair.flight as Rect2).grow(0.12)
	var spots := []                  # [point on the wall's face, into the room, from, to, room]
	for w: Dictionary in solved.walls:
		var iv := [[float(w.t0) + 0.1, float(w.t1) - 0.1]]
		for gap: Dictionary in w.gaps:
			iv = InteriorBuilder._cut(iv, float(gap.t) - float(gap.w) * 0.5 - 0.25, float(gap.t) + float(gap.w) * 0.5 + 0.25)
			if gap.kind == "none":
				iv = []
		var across := Vector2(1, 0) if int(w.axis) == 0 else Vector2(0, 1)
		for x: Array in iv:
			for s: float in [-1.0, 1.0]:
				_along(spots, FloorPlanner.wall_point(w, x[0], s * 0.07), FloorPlanner.wall_point(w, x[1], s * 0.07), across * s, w.ra if s < 0.0 else w.rb, 0.0)
	var ring := planner.ring
	for q in ring.size():
		var a := ring[q]
		var c := ring[(q + 1) % ring.size()]
		var d := (c - a).normalized()
		if absf(d.x) < 0.985 and absf(d.y) < 0.985:
			continue
		var inward := Vector2(-d.y, d.x)
		if not Geometry2D.is_point_in_polygon((a + c) * 0.5 + inward * 0.05, ring):
			inward = -inward
		var wall: Dictionary = planner.look.walls[q]
		for s: Array in planner.behind(q):
			if int(s[2]) >= 0:
				var style: int = wall.g if k == 0 else wall.u
				_along(spots, a + d * (float(s[0]) + 0.1), a + d * (float(s[1]) - 0.1), inward, s[2], 0.0 if style == Facade.NONE or int(wall.n) == 0 else 1.6)
	var best := {}
	var best_score := INF
	for s: Array in spots:
		var m: Dictionary = solved.rooms.get(s[2], {})
		if m.is_empty() or int(m.depth) < 0 or m.role in AllMart.FLOORS or String(m.role).begins_with("vv_bay") or m.role in ["vv_paint", "dl_show", "dl_service"]:
			continue
		var score := _liking(m.role) + float(s[3])
		if score >= best_score:
			continue
		var p: Vector2 = s[0]
		var n: Vector2 = s[1]
		var side := Vector2(-n.y, n.x)
		var keep := Rect2(p + side * 0.5, Vector2.ZERO).expand(p - side * 0.5).expand(p + side * 0.5 + n * 1.35).expand(p - side * 0.5 + n * 1.35)
		if flight.size.x > 0.0 and flight.intersects(keep):
			continue
		if k == 0 and planner.doors.any(func(d): return (d.zone as Rect2).intersects(keep)):
			continue
		# The openings between the wings of a hospital.
		if planner.doors.any(func(d): return d.has("link") and keep.grow(0.1).intersects(Rect2(d.c, Vector2.ZERO).grow(1.3))):
			continue
		var ok := true
		for u: float in [-0.48, 0.0, 0.48]:
			for v: float in [0.05, 0.5, 0.95, 1.33]:
				ok = ok and planner.room_at(p + side * u + n * v) == int(s[2])
		if not ok:
			continue
		var hole := Rect2(p + side * HATCH * 0.5, Vector2.ZERO).expand(p - side * HATCH * 0.5).expand(p + n * HATCH)
		hole = hole.expand(p + side * HATCH * 0.5 + n * HATCH)
		hole.position += n * 0.05          # clear of the outside wall, also where that isn't quite straight
		var land := _beside_hatch(b, ring, fr, p, n, side)
		if land == Vector3.INF or Hospital.roof_busy(b, fr.to_uv(p + n * HATCH * 0.5), 1.1) or Hospital.roof_busy(b, Vector2(land.x, land.z), 0.6):
			continue
		best_score = score
		var rim := -INF
		var base := INF
		for c: Vector2 in [hole.position, hole.end, Vector2(hole.position.x, hole.end.y), Vector2(hole.end.x, hole.position.y)]:
			rim = maxf(rim, roof_at(b, fr.to_uv(c)))
			base = minf(base, roof_at(b, fr.to_uv(c)))
		var o := fr.to_uv(Vector2.ZERO)
		best = {"p": fr.to_uv(p + n * 0.12), "in": (fr.to_uv(-n) - o).normalized(), "off": 0.12, "body": fr.to_uv(p + n * (0.12 + HANG)), "low": z,
			"top": rim + CURB + 0.05, "rail": rim, "base": base, "land": land, "hatch": true, "ceiling": z + float(planner.look.storey), "tint": tint(absi(hash(b.o[0]))), "hole": hole, "keep": keep, "stand": p + n * 0.8,
			"room": s[2], "instead": instead}
	return best


static func _along(spots: Array, a: Vector2, b: Vector2, n: Vector2, room: int, more: float) -> void:
	var long := a.distance_to(b)
	if long < 1.0:
		return
	var count := clampi(int((long - 1.0) / 0.4) + 1, 1, 24)
	for k in count:
		spots.append([a.lerp(b, (0.5 + (long - 1.0) * (k / maxf(count - 1, 1.0) if count > 1 else 0.5)) / long), n, room, more + (0.0 if k in [0, count - 1] else 0.3)])


## Where to step off a hatch: over the wall the ladder leans on, beside it or behind.
static func _beside_hatch(b: Dictionary, ring: PackedVector2Array, fr: InteriorBuilder.Frame, p: Vector2, n: Vector2, side: Vector2) -> Vector3:
	var c := p + n * HATCH * 0.5
	if not ring_has(ring, [], c, 0.70):
		return Vector3.INF
	for d: Vector2 in [-n, side, -side, n]:
		if ring_has(ring, [], c + d * 1.15, 0.5):
			var u := fr.to_uv(c + d * 1.15)
			return Vector3(u.x, roof_at(b, u), u.y)
	return Vector3.INF


## The ceiling without a hole: `part` is a Rect2 or a polygon, as from FloorPlanner.pieces().
static func cut_out(part: Variant, hole: Rect2) -> Array:
	var poly: PackedVector2Array = PackedVector2Array([part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]) if part is Rect2 else part
	var far := 1e4
	var out := []
	for r: Rect2 in [Rect2(-far, -far, far + hole.position.x, 2 * far), Rect2(hole.end.x, -far, far, 2 * far),
			Rect2(hole.position.x, -far, hole.size.x, far + hole.position.y), Rect2(hole.position.x, hole.end.y, hole.size.x, far)]:
		out.append_array(Geometry2D.intersect_polygons(poly, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])))
	return out


## The way from the top floor's ceiling (z0) to the hatch: its sides, seen from within.
static func shaft(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, l: Dictionary, z0: float) -> void:
	var c := fr.rect_uv(l.hole)
	var mid := (c[0] + c[2]) * 0.5
	var z1 := float(l.rail) + CURB
	var paint := Color(0.66, 0.66, 0.64, Surfaces.F_METAL / 255.0)
	for q in 4:
		var a := c[q]
		var b := c[(q + 1) % 4]
		var to := mid - (a + b) * 0.5
		g.quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y), Vector3(to.x, 0, to.y).normalized(), paint, false,
			InteriorBuilder.Geo._uvs(0.0, HATCH, 0.0, z1 - z0))
	# The rim stops who walks on the roof.
	for q in 4:
		var a := c[q]
		var b := c[(q + 1) % 4]
		var up := Vector3.UP * (z1 - float(l.base) + 0.2)
		var p0 := Vector3(a.x, float(l.base) - 0.2, a.y)
		var p1 := Vector3(b.x, float(l.base) - 0.2, b.y)
		g.col.append_array([p0, p1, p1 + up, p0, p1 + up, p0 + up])
	g.col.append_array([Vector3(c[0].x, z1, c[0].y), Vector3(c[1].x, z1, c[1].y), Vector3(c[2].x, z1, c[2].y),
		Vector3(c[0].x, z1, c[0].y), Vector3(c[2].x, z1, c[2].y), Vector3(c[3].x, z1, c[3].y)])
	# From above it is dark in there; from below this can't be seen.
	var z := float(l.rail) + 0.02
	g.quad(Vector3(c[0].x, z, c[0].y), Vector3(c[1].x, z, c[1].y), Vector3(c[2].x, z, c[2].y), Vector3(c[3].x, z, c[3].y), Vector3.UP, Color(0.05, 0.05, 0.05, Surfaces.PAINT / 255.0), false,
		InteriorBuilder.Geo._uvs(0.0, HATCH, 0.0, HATCH))
