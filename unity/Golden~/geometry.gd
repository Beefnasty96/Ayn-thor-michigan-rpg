extends SceneTree
## What Godot's Geometry2D gives for many small shapes, for the tests of Geo.cs. See golden.ps1.

var r := RandomNumberGenerator.new()


func _flat(pts: PackedVector2Array) -> Array:
	var out := []
	for p in pts:
		out.append_array([p.x, p.y])
	return out


func _all(list: Array) -> Array:
	return list.map(func(p): return _flat(p))


func _at(mid: Vector2, far: float) -> Vector2:
	return mid + Vector2(r.randf_range(-far, far), r.randf_range(-far, far))


## A star shape round a place: never crosses itself.
func _star(mid: Vector2, far: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := r.randi_range(3, 11)
	for k in n:
		out.append(mid + Vector2.from_angle(TAU * (k + r.randf_range(0.0, 0.7)) / n) * r.randf_range(far * 0.3, far))
	if r.randf() < 0.3:
		out.reverse()
	return out


func _init() -> void:
	r.seed = 2024
	var cases := []
	for k in 60:
		var mid := Vector2(r.randf_range(0.0, 1000.0), r.randf_range(0.0, 1000.0))
		var a := _star(mid, 30.0)
		var b := _star(_at(mid, 20.0), 25.0)
		var line := PackedVector2Array()
		for e in r.randi_range(2, 7):
			line.append(_at(mid, 40.0))
		var half := r.randf_range(1.0, 9.0)
		var grow := r.randf_range(-4.0, 4.0)
		var o := {"a": _flat(a), "b": _flat(b), "line": _flat(line), "half": half, "grow": grow,
			"clockwise": Geometry2D.is_polygon_clockwise(a),
			"clip": _all(Geometry2D.clip_polygons(a, b)), "both": _all(Geometry2D.intersect_polygons(a, b)), "merge": _all(Geometry2D.merge_polygons(a, b)),
			"line_out": _all(Geometry2D.clip_polyline_with_polygon(line, a)), "line_in": _all(Geometry2D.intersect_polyline_with_polygon(line, a)),
			"wide": _all(Geometry2D.offset_polyline(line, half, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)),
			"grown": _all(Geometry2D.offset_polygon(a, grow, Geometry2D.JOIN_MITER)),
			"hull": _flat(Geometry2D.convex_hull(line)), "triangles": Array(Geometry2D.triangulate_polygon(a)), "in": [], "pairs": []}
		for e in 12:
			# (Corners and places on an edge too.)
			var p := a[0] if e == 0 else a[0].lerp(a[1], 0.5) if e == 1 else _at(mid, 32.0)
			o["in"].append([p.x, p.y, Geometry2D.is_point_in_polygon(p, a), Geometry2D.point_is_inside_triangle(p, b[0], b[1], b[2])])
		for e in 6:
			var s := [_at(mid, 20.0), _at(mid, 20.0), _at(mid, 20.0), _at(mid, 20.0)]
			if e == 0:
				s[3] = s[2] + (s[1] - s[0]) * 0.5             # side by side
			elif e == 1:
				s[2] = s[1]
			var hit: Variant = Geometry2D.segment_intersects_segment(s[0], s[1], s[2], s[3])
			var near := Geometry2D.get_closest_points_between_segments(s[0], s[1], s[2], s[3])
			var c := Geometry2D.get_closest_point_to_segment(s[2], s[0], s[1])
			o.pairs.append([_flat(PackedVector2Array(s)), [] if hit == null else [hit.x, hit.y], _flat(near), [c.x, c.y], (s[1] - s[0]).angle_to(s[3] - s[2])])
		cases.append(o)
	var file := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("geometry.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(cases, "", false, true))
	file.close()
	print("GOLDEN geometry ok")
	quit()
