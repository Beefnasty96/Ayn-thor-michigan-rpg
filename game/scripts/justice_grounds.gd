class_name JusticeGrounds
extends RefCounted
## The fences and walls round the prisons (Justice), where they really are: chain-link with coils of razor wire, a second fence
## behind the first where there is one, the high walls of the oldest prisons, and gates where the drives go through. They become
## runs and gates of FenceKit, together with YardFences' own. Nobody climbs over: one gets in by a gate or through a building.
## Safe on worker threads.

const HIGH := 3.7                  ## 12 feet
const WALL_HIGH := 6.6
const SECOND := 4.6                ## from a fence to the one behind it
const REACH := 900.0               ## a fence is at most this far from its prison's buildings
const TILE := MapTileBuilder.TILE
const WIRE := Color(0.63, 0.65, 0.66)
const OLD_WIRE := Color(0.50, 0.46, 0.41)


## The prisons with a fence, a tower or a yard that may be on tile k.
static func near(k: Vector2i) -> Array:
	return Hospital.near(k, REACH, Justice.KIND).filter(func(h): return h.has("fence"))


## Adds them to the fences planned for a tile, and takes out those the map has in the same place.
static func enclose(t: Dictionary, yards: Dictionary) -> void:
	var tile := Rect2(0, 0, TILE, TILE)
	var lines := []                  # all of them, in this tile
	for h: Dictionary in near(Vector2i(t.i, t.j)) + Military.grounds(Vector2i(t.i, t.j)):
		if not h.has("fence"):
			continue
		var gates := []              # [middle, way along the fence, width]
		var holes := []
		var behind := []             # the same for a second fence: it has no gates, the way through goes on
		for g: Array in h.gates:
			var at := Hospital._local(t, h, Vector2(g[0], g[1]))
			var e := Hospital._way(g[2])
			gates.append([at, e, float(g[3])])
			var n := e.orthogonal()
			var x := e * (float(g[3]) * 0.5)
			for list: Array in [[holes, 0.7], [behind, SECOND + 1.6]]:
				list[0].append(PackedVector2Array([at - x - n * list[1], at + x - n * list[1], at + x + n * list[1], at - x + n * list[1]]))
			if tile.has_point(at):
				_gate(yards, h, holes.size(), at, e, float(g[3]))
		for bi: int in t.get("hosp", {}).values():      # (none on open water)
			if t.vec.buildings[bi].hosp.h.key == h.key:
				behind.append(InteriorBuilder._ring(t.vec.buildings[bi]))
		var middle := Hospital._local(t, h, (h.box as Rect2).get_center() - Vector2(h.x, h.y0))
		var box := tile.grow(SECOND + 1.0)
		for line: Array in h.fence:
			var pts := PackedVector2Array()
			var around := Rect2(Hospital._local(t, h, Vector2(line[1], line[2])), Vector2.ZERO)
			for q in range(1, line.size() - 1, 2):
				pts.append(Hospital._local(t, h, Vector2(line[q], line[q + 1])))
				around = around.expand(pts[-1])
			if not box.intersects(around.grow(0.1)):
				continue
			_run(yards, h, pts, holes, line[0] == 1)
			lines.append(pts)
			if line[0] == 2:
				_run(yards, h, _behind(pts, middle), behind, false)
	if not lines.is_empty():
		_no_doubles(yards, lines)


## A line moved to the side where `to` is.
static func _behind(pts: PackedVector2Array, to: Vector2) -> PackedVector2Array:
	var round_ := pts[0].distance_to(pts[-1]) < 0.5
	var n := pts.size() - (1 if round_ else 0)
	var turn := 0.0
	for q in pts.size() - 1:
		turn += (pts[q + 1] - pts[q]).cross(to - pts[q])
	var side := 1.0 if turn > 0.0 else -1.0
	var out := PackedVector2Array()
	for q in n:
		var a := pts[(q - 1 + n) % n] if round_ or q > 0 else pts[q]
		var b := pts[(q + 1) % n] if round_ or q < n - 1 else pts[q]
		var d0 := (pts[q] - a).normalized() if a != pts[q] else (b - pts[q]).normalized()
		var d1 := (b - pts[q]).normalized() if b != pts[q] else d0
		var m := (d0.rotated(PI * 0.5 * side) + d1.rotated(PI * 0.5 * side)).normalized()
		out.append(pts[q] + m * SECOND / maxf(m.dot(d0.rotated(PI * 0.5 * side)), 0.4))
	if round_:
		out.append(out[0])
	return out


static func _run(yards: Dictionary, h: Dictionary, line: PackedVector2Array, holes: Array, wall: bool) -> void:
	var tile := PackedVector2Array([Vector2.ZERO, Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, TILE)])
	for part: PackedVector2Array in YardFences._open(line, holes):
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(part, tile):
			if piece.size() > 1:
				yards.runs.append({"kind": FenceKit.RAMPART if wall else FenceKit.RAZOR, "high": high(h, wall), "tint": wall_tint(h) if wall else wire(h), "pts": piece})


## (Nobody tries to get out of an air base.)
static func high(h: Dictionary, wall: bool) -> float:
	return 2.7 if h.set == Military.SET else WALL_HIGH if wall else HIGH


static func wire(h: Dictionary) -> Color:
	return OLD_WIRE if int(h.get("c", 0)) == 1 else WIRE


static func wall_tint(h: Dictionary) -> Color:
	if h.set == Military.SET:
		return Color(0.62, 0.60, 0.54, Surfaces.CONCRETE_PANEL / 255.0)
	var look: Array = Justice.LOOKS.get(h.l[0], Justice.LOOKS.tan)[0]
	var old := Justice.is_old(h)
	return Color((look[1] as Color).lightened(0.05) if old else Color(0.66, 0.64, 0.59), (int(look[0]) if old else Surfaces.CONCRETE_PANEL) / 255.0)


## Two wings for cars, one for people. They are shut, but nobody locks them any more.
static func _gate(yards: Dictionary, h: Dictionary, n: int, at: Vector2, e: Vector2, wide: float) -> void:
	var leaves := [[at - e * (wide * 0.5 - 0.04), at - e * 0.03, 1], [at + e * (wide * 0.5 - 0.04), at + e * 0.03, -1]] if wide > 2.0 else \
		[[at - e * (wide * 0.5 - 0.04), at + e * (wide * 0.5 - 0.04), 1]]
	for k in leaves.size():
		yards.gates.append({"kind": FenceKit.RAZOR, "high": high(h, false) - 0.25, "tint": wire(h), "a": leaves[k][0], "b": leaves[k][1], "side": leaves[k][2],
			"id": hash([h.key, n, k, "gate"])})


## The map knows some of these fences too: one is enough.
static func _no_doubles(yards: Dictionary, lines: Array) -> void:
	var box := Rect2(lines[0][0], Vector2.ZERO)
	for line: PackedVector2Array in lines:
		for p in line:
			box = box.expand(p)
	box = box.grow(4.0)
	var kept := []
	for run: Dictionary in yards.runs:
		var pts: PackedVector2Array = run.pts
		if run.kind in [FenceKit.RAZOR, FenceKit.RAMPART] or not Array(pts).any(func(p): return box.has_point(p)):
			kept.append(run)
			continue
		var piece := PackedVector2Array()
		for q in pts.size() - 1:
			var n := maxi(1, ceili(pts[q].distance_to(pts[q + 1]) / 6.0))
			var same := 0
			for k in n:
				same += int(_away(lines, pts[q].lerp(pts[q + 1], (k + 0.5) / n)) < 3.0)
			if same * 2 > n:
				if piece.size() > 1:
					kept.append(run.merged({"pts": piece}, true))
				piece = PackedVector2Array()
				continue
			if piece.is_empty():
				piece.append(pts[q])
			piece.append(pts[q + 1])
		if piece.size() > 1:
			kept.append(run.merged({"pts": piece}, true))
	yards.runs = kept


static func _away(lines: Array, p: Vector2) -> float:
	var out := INF
	for line: PackedVector2Array in lines:
		for q in line.size() - 1:
			out = minf(out, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[q], line[q + 1])))
	return sqrt(out)
