class_name BreakIns
extends RefCounted
## What people did to the doors and windows of a building before the player came: kicked in, smashed or never touched,
## to go with what is left inside (Ransack). And the steel shutters of the gun stores that were locked up in time.

const CLEARED := 0.35                ## of the smashed windows somebody got in by, how many have no glass left in the frame
const NOT_THESE := ["hospital", "capitol", "police"]         ## their doors have rules of their own
const STEEL := Color(0.45, 0.47, 0.49)

static var on := true                ## off in tests that want every door as it was built


static func _roll(what: Array) -> float:
	return Ransack._roll(what)


## A building's inside was just built: its doors and windows the way others left them. was: what Openings knows of it.
static func leave(openings: Openings, key: String, it: Dictionary, plan: Dictionary, was: Dictionary) -> void:
	if not on or was.has("fate"):
		return
	var fate: int = it.get("fate", -1)
	if fate < 0:
		fate = Ransack.of_building(it.get("homes", []), key)
	was["fate"] = fate
	if fate == Ransack.SEALED or plan.has("hosp"):
		return
	var units: Array = plan.get("units", [])
	var list: Array = it.get("windows", [])
	var doors := InteriorBuilder.all_doors(plan)
	for n in doors.size():
		var mine := fate
		var here := list
		for u in units.size():
			if int(units[u].door) == n:
				mine = Ransack._fate(hash([key, u]), "shop")
				here = list.filter(func(e): return int(e.unit) == u)
		if n > 0 and units.is_empty() and _roll([key, n, "another door"]) < 0.6:
			continue                     # one way in was enough
		_enter(openings, key, n, doors[n], mine, here, was, plan.get("kind", "") in NOT_THESE)
	if fate != Ransack.SPARED and not list.is_empty() and not String(plan.get("kind", "")) in HomeFurnish.KINDS:
		for q in 1 + int(_roll([key, "panes"]) * 3.0):
			_smash(openings, key, list[int(_roll([key, q, "pane"]) * list.size())], was, false)


static func _enter(openings: Openings, key: String, n: int, d: Dictionary, fate: int, list: Array, was: Dictionary, keep: bool) -> void:
	var x := _roll([key, n, "break in"])
	var kicked := x > 0.75 if fate == Ransack.PICKED else x < 0.6
	if fate == Ransack.SPARED or d.has("bay") or d.get("up", false) or was.doors.has(n):
		return
	if kicked and not keep:
		was.doors[n] = {"open": true, "tried": true, "locked": false, "burst": true}
		return
	if fate == Ransack.PICKED and x > 0.5:
		if not keep:
			was.doors[n] = {"open": false, "tried": false, "locked": false}
		return
	if not list.is_empty():
		_smash(openings, key, list[int(_roll([key, n, "way in"]) * list.size())], was, _roll([key, n, "cleared"]) < CLEARED)
	elif not keep:
		was.doors[n] = {"open": false, "tried": false, "locked": false}


static func _smash(openings: Openings, key: String, e: Dictionary, was: Dictionary, cleared: bool) -> void:
	var w := Openings.window_at(openings._walls(key)[e.q], e.x, e.y)
	if not w.is_empty() and not was.windows.has(w.id):
		was.windows[w.id] = Openings.CLEARED if cleared else Openings.BROKEN


# ------------------------------------------------------------------ steel shutters

## The shutter before a door, rolled up as far as it was pried open. Its node's "roll" goes from 0 to 1.
static func shutter(d: Dictionary, up: bool) -> Node3D:
	var wide := InteriorBuilder.door_w(d) * 0.5 + 0.14
	var high := InteriorBuilder.door_h(d) + 0.10
	var out: Vector2 = -(d["in"] as Vector2)
	var node := Node3D.new()
	node.name = "Shutter"
	node.transform = Transform3D(Basis(Vector3(out.y, 0, -out.x), Vector3.UP, Vector3(out.x, 0, out.y)), Vector3(d.c.x + out.x * 0.09, float(d.floor), d.c.y + out.y * 0.09))
	var gray := RoofKit.steel(STEEL)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-1.0, 1.0]:
		RoofKit._box(s, Vector3(minf(x * wide, x * (wide + 0.07)), 0.0, -0.05), Vector3(maxf(x * wide, x * (wide + 0.07)), high, 0.05), "xXYZ")
	RoofKit._box(s, Vector3(-wide - 0.07, high, -0.07), Vector3(wide + 0.07, high + 0.26, 0.18), "xXyYZ")
	_part(node, s, gray, "Frame")
	# The slats hang from the top, so that scaling them rolls them up.
	s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 13
	for q in n:
		var y := -high * (q + 1) / n
		RoofKit._box(s, Vector3(-wide, y, -0.02), Vector3(wide, y + high / n - 0.03, 0.03), "yYZz")
	RoofKit._box(s, Vector3(-wide, -high, 0.03), Vector3(wide, -high + 0.09, 0.055), "xXyYZ")
	var slats := _part(node, s, gray, "Slats")
	slats.position.y = high
	var dark := RoofKit.steel(Color(0.20, 0.20, 0.21))
	s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	RoofKit._box(s, Vector3(-wide, -high, -0.02), Vector3(wide, 0.0, 0.005), "Zz")           # the gaps between them
	_part(slats, s, dark, "Gaps")
	# Two bars across it with padlocks, which go with it.
	s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: float in [0.62, 1.45]:
		RoofKit._box(s, Vector3(-wide - 0.05, y, 0.05), Vector3(wide + 0.05, y + 0.09, 0.075), "xXyYZ")
		RoofKit._box(s, Vector3(wide - 0.22, y - 0.10, 0.075), Vector3(wide - 0.12, y + 0.02, 0.11), "xXyYZ")
	_part(node, s, dark, "Bars").visible = not up
	roll(node, 1.0 if up else 0.0)
	return node


static func _part(node: Node3D, s: SurfaceTool, m: Material, title: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = RoofKit._done(s)
	mi.material_override = m
	node.add_child(mi)
	return mi


static func roll(node: Node3D, up: float) -> void:
	node.set_meta("roll", up)
	(node.get_node("Slats") as Node3D).scale.y = lerpf(1.0, 0.06, smoothstep(0.0, 1.0, up))
	if up > 0.0:
		(node.get_node("Bars") as Node3D).visible = false
