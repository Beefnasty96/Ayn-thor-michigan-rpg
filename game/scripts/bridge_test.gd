class_name BridgeTest
extends Node
## Automated check of where bridges meet the ground.
##   godot --headless -- --radius=0 --far=0 --bridges=scan [--at=LON,LAT] [--around=2] [--worst=10]
##   godot --headless -- --radius=0 --far=0 --bridges=look --at=LON,LAT        heights along the way onto the nearest bridge
## Rolls over both ends of every bridge around a place, in the middle and near both edges, and looks for steps,
## kinks and ends that hang in the air, and whether tiles still fit together. "steps" are more than 5 cm (8 on paths), "kinks" bends of more than 12 %.

const EDGES := {"on": {}, "squares": [], "grid": {}, "seg": []}
const D := 0.25
const FAR := 26.0


func run(game: Node3D, args: Dictionary) -> void:
	var streamer: WorldStreamer = game.streamer
	var c := streamer.tile_of(streamer.to_world(game.player.global_position))
	var around := int(args.get("around", "2"))
	var found := []
	var spent := 0
	var tiles := 0
	var faults := []
	var walked := [0.0, 0, 0]
	var edges := {}                  # tile -> heights along its north, south, west and east edge
	for j in range(-around, around + 1):
		for i in range(-around, around + 1):
			var k := c + Vector2i(i, j)
			if streamer.catalog.status(k) != MapCatalog.TILE:
				continue
			var t := WorldStreamer._source(streamer.catalog, k)
			if t.is_empty():
				continue
			tiles += 1
			Skywalks.prepare(t)
			AllMart.level(t)
			Hospital.level(t)
			AllMart.pave(t)
			Mall.level(t)
			Mall.pave(t)
			var start := Time.get_ticks_usec()
			BridgeEnds.prepare(t)
			spent += Time.get_ticks_usec() - start
			var n := int(t.n) + 1
			edges[k] = [range(n).map(func(q): return t.h[q]), range(n).map(func(q): return t.h[(n - 1) * n + q]),
				range(n).map(func(q): return t.h[q * n]), range(n).map(func(q): return t.h[q * n + n - 1])]
			for e: Array in _walks(t, walked):
				var ll := streamer.catalog.world_to_lonlat(Vector2(k.x * 1000.0 + e[1].x, (k.y + 1) * 1000.0 - e[1].y))
				faults.append([e[0], "%s %.5f,%.5f %s" % [e[2], ll.x, ll.y, e[3]]])
			for e: Dictionary in _ends(t, args.bridges == "look"):
				var p: Vector2 = e.at
				var ll := streamer.catalog.world_to_lonlat(Vector2(k.x * 1000.0 + p.x, (k.y + 1) * 1000.0 - p.y))
				e["where"] = "%.5f,%.5f" % [ll.x, ll.y]
				found.append(e)
				e["far"] = (Vector2(k.x * 1000.0 + p.x, (k.y + 1) * 1000.0 - p.y)).distance_to(streamer.to_world(game.player.global_position))
	faults.sort_custom(func(a, b): return a[0] > b[0])
	print("AUTOTEST walks: %.1f km, %d stairs, %d overlooks, %d faults" % [walked[0] / 1000.0, walked[1], walked[2], faults.size()])
	for f: Array in faults.slice(0, int(args.get("worst", "10"))):
		print("   ", f[1])
	var apart := 0
	for k: Vector2i in edges:
		for e: Array in [[Vector2i(0, 1), 0, 1], [Vector2i(1, 0), 3, 2]]:
			if edges.has(k + e[0]):
				var off := range(edges[k][e[1]].size()).filter(func(q): return absf(edges[k][e[1]][q] - edges[k + e[0]][e[2]][q]) > 0.02)
				apart += off.size()
				if not off.is_empty():
					print("AUTOTEST bridges: tiles %s and %s differ at their edge, at %s m by %.2f m" % [k, k + e[0], off.map(func(q): return int(q * 1000.0 / (edges[k][0].size() - 1))),
						off.map(func(q): return absf(edges[k][e[1]][q] - edges[k + e[0]][e[2]][q])).max()])
	if args.bridges == "look":
		found.sort_custom(func(a, b): return a.far < b.far)
		for e: Dictionary in found.slice(0, int(args.get("worst", "2"))):
			print("AUTOTEST bridges %s %s %s" % [e.where, e.c, e.at])
			for h: Array in e.lines:
				print("   ", " ".join(range(0, h.size(), 4).map(func(q): return "%.2f" % h[q])))
	var bad := 0
	for foot in [false, true]:
		var some := found.filter(func(e): return e.foot == foot)
		var steps := some.filter(func(e): return e.step > (0.08 if foot else 0.05))
		var kinks := some.filter(func(e): return e.kink > 0.12)
		bad += steps.size()
		print("AUTOTEST bridges %s: %d ends, %d with a step, %d with a kink" % ["for people" if foot else "for wheels", some.size(), steps.size(), kinks.size()])
		some.sort_custom(func(a, b): return a.step + a.kink > b.step + b.kink)
		for e: Dictionary in some.slice(0, int(args.get("worst", "10"))):
			print("   %s %s step %.2f m, kink %.0f %%" % [e.where, e.c, e.step, e.kink * 100.0])
	print("AUTOTEST bridges: %d tiles, %.1f ms each, %s" % [tiles, spent / 1000.0 / maxi(tiles, 1), "OK" if bad == 0 and apart == 0 else "%d ends with a step, %d places at tile edges that don't fit" % [bad, apart]])
	get_tree().quit(1 if bad + apart > 0 else 0)


static func _ends(t: Dictionary, keep := false) -> Array:
	var ride := RideSurface.build(t, EDGES)
	var out := []
	var roads: Array = t.vec.get("roads", []).filter(func(r): return not String(r.c).begins_with("water_") and not String(r.get("n", "")).contains("Skywalk"))
	var at := {}
	for k in roads.size():
		var p: Array = roads[k].p
		for q in range(0, p.size() - 2, 3):
			var key := Vector2i((Vector2(p[q], p[q + 1]) * 5.0 + Vector2(0.025, 0.025)).floor())
			if not at.has(key):
				at[key] = []
			at[key].append([k, q / 3])
	for k in roads.size():
		var rd: Dictionary = roads[k]
		if not rd.has("br") or rd.c == "steps":
			continue
		var foot: bool = rd.c in BridgeBuilder.FOOT
		var cnt: int = rd.p.size() / 3
		for end in 2:
			var q := 0 if end == 0 else cnt - 1
			var here := _pt(rd, q)
			if not Rect2(1, 1, 998, 998).has_point(here):
				continue
			var deck := _run(rd, q, 1 if end == 0 else -1)
			var best := []
			var dot := 0.6
			for e: Array in at[Vector2i((here * 5.0 + Vector2(0.025, 0.025)).floor())]:
				var o: Dictionary = roads[e[0]]
				if o.has("br") or (o.c in BridgeBuilder.FOOT) != foot or (o.c == "rail") != (rd.c == "rail") or o.c == "steps":
					continue
				for step: int in [1, -1]:
					var line := _run(o, e[1], step)
					if line.size() > 1 and deck.size() > 1:
						var x: float = -(line[1] - line[0]).normalized().dot((deck[1] - deck[0]).normalized())
						if x > dot:
							dot = x
							best = line
			if best.is_empty():
				continue
			best.reverse()
			var found := {"at": here, "foot": foot, "c": rd.c, "step": 0.0, "kink": 0.0, "lines": []}
			var half: float = rd.w * 0.5
			for off: float in [0.0] if foot else [-half * 0.75, 0.0, half * 0.75]:
				_roll(t, ride, best + deck.slice(1), off, found, float(rd.p[q * 3 + 2]))
			if not keep:
				found.erase("lines")
			out.append(found)
	return out


static func _pt(rd: Dictionary, q: int) -> Vector2:
	return Vector2(rd.p[q * 3], rd.p[q * 3 + 1])


## Points every D meters along a road.
static func _run(rd: Dictionary, q: int, step: int) -> Array:
	var out := [_pt(rd, q)]
	var cnt: int = rd.p.size() / 3
	var left := D
	while q + step >= 0 and q + step < cnt and out.size() * D < FAR:
		var a := _pt(rd, q)
		var b := _pt(rd, q + step)
		var long := a.distance_to(b)
		while left <= long:
			out.append(a.lerp(b, left / long))
			left += D
		left -= long
		q += step
	return out


static func _roll(t: Dictionary, ride: Dictionary, line: Array, off: float, found: Dictionary, z: float) -> void:
	var h := []
	for q in line.size():
		var way: Vector2 = (line[mini(q + 1, line.size() - 1)] - line[maxi(q - 1, 0)]).normalized()
		var p: Vector2 = line[q] + Vector2(-way.y, way.x) * off
		if not Rect2(0, 0, 1000, 1000).has_point(p):
			h.clear()
			continue
		var from: float = h[-1] + 0.6 if not h.is_empty() else z + 2.0
		h.append(RideSurface.sample(t, ride, p.x, p.y, from)[0])
	found.lines.append(h)
	for q in range(1, h.size()):
		found.step = maxf(found.step, absf(h[q] - h[q - 1]) - 0.12 * D)
	for q in range(8, h.size() - 8, 2):
		found.kink = maxf(found.kink, absf((h[q + 8] - h[q]) - (h[q] - h[q - 8])) / (8 * D))


## What is wrong with the wooden walkways of a tile: [[how bad, place, what, detail], ...]. sums: meters, stairs, overlooks.
static func _walks(t: Dictionary, sums: Array) -> Array:
	var out := []
	if not t.has("walks"):
		return out
	var own: Array = t.walks.lines.filter(func(l): return l.own)
	var here := Rect2(0.1, 0.1, 999.8, 999.8)
	sums[2] += t.walks.bays.size()
	var water := Boardwalks.Waters.new(t)
	var ground := {}
	for rd: Dictionary in t.vec.roads:
		if not rd.has("br") and not String(rd.c).begins_with("water_"):
			for q in range(0, rd.p.size() - 2, 3):
				var key := BridgeEnds._key(Vector2(rd.p[q], rd.p[q + 1]))
				ground[key] = maxf(ground.get(key, -INF), rd.p[q + 2])
	var at := {}
	for l: Dictionary in own:
		sums[1] += 1 if l.stairs else 0
		for q in l.pts.size():
			var p: Vector2 = l.pts[q]
			if not here.has_point(p):
				continue
			var z: float = l.z[q]
			var h := MapTileBuilder.height_at(t, p.x, p.y)
			if h > z + 0.02:
				out.append([h - z, p, l.c, "%.2f m in the ground" % (h - z)])
			if water.level(p) > maxf(z - (0.25 if not l.stairs else 0.0), h):
				out.append([water.level(p) - z + 0.5, p, l.c, "%.2f m over the water" % (z - water.level(p))])
			for o: float in at.get(BridgeEnds._key(p), []):
				if absf(o - z) > 0.05 and absf(o - z) < 1.5:
					out.append([absf(o - z), p, l.c, "a step of %.2f m" % absf(o - z)])
			at[BridgeEnds._key(p)] = at.get(BridgeEnds._key(p), []) + [z]
			if ground.get(BridgeEnds._key(p), -INF) > z - 1.6 and z - h > 0.12 and water.level(p) < h and not own.any(func(o): return o != l and (o.pts[0].distance_to(p) < 0.2 or o.pts[-1].distance_to(p) < 0.2)):
				out.append([z - h, p, l.c, "%.2f m over the path that goes on" % (z - h)])
			if q > 0:
				var far := p.distance_to(l.pts[q - 1])
				sums[0] += far
				var slope := absf(z - float(l.z[q - 1])) / maxf(far, 0.05)
				if slope > (0.17 if not l.stairs else 1.0) and absf(z - float(l.z[q - 1])) > 0.05:
					out.append([slope, p, l.c, "slope of %.0f %%" % (slope * 100.0)])
	return out
