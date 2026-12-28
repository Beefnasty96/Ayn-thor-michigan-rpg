class_name SchoolTest
extends HospitalTest
## The tests of HospitalTest for the schools (see Schools): `--headless -- --radius=0 --far=0 --school=scan [--only=okemos] [--part=0/4]
## [--furnish=1 --pieces=1] [--draw=DIR]`, `--school=views --only=okemos --shot=out.png [--rooms=sc_gym,sc_library] [--each=1]`,
## `--school=outside --only=okemos --shot=out.png [--look=main,gym,sign,foot,track,ball,ten,bas,soc,play,whole,air]`, `--fixed-fps 60 -- --school=walk --only=okemos`.
## --every=50 takes only every fiftieth of them.


func _which() -> String:
	return Schools.KIND


func _word() -> String:
	return "school"


func _must() -> Dictionary:
	return SchoolFurnish.SCHOOL_MUST


func _ways() -> Array:
	return ["main", "gym"]


func _exterior() -> HospitalExterior:
	return SchoolExterior.new()


## Also its fields, one of each kind.
func _spots(h: Dictionary) -> Array:
	var spots := []
	for what: String in ["main", "gym", "sign"]:
		if h[what] is Array:
			spots.append([what, Vector2(h[what][0], h[what][1]), Vector2.from_angle(deg_to_rad(h[what][2] + 24.0)), 2.6 if what != "sign" else 1.5, {"main": 20.0, "gym": 24.0, "sign": 7.5}[what], {"main": 2.6, "gym": 3.0, "sign": 1.7}[what]])
	var c := (h.box as Rect2).get_center() - Vector2(h.x, h.y0)
	var way := Vector2.from_angle(deg_to_rad(h.main[2] + 20.0)) if h.main is Array else Vector2.RIGHT
	spots.append(["whole", c, way, 6.0, 45.0 + (h.box as Rect2).size.length() * 0.55, 45.0])
	spots.append(["air", c, way, 0.0, 160.0, 330.0])
	var seen := {}
	for f: Array in h.f:
		if seen.has(f[0]):
			continue
		seen[f[0]] = true
		var d := Vector2.from_angle(deg_to_rad(f[3]))
		match String(f[0]):
			"foot": spots.append(["foot", Vector2(f[1], f[2]), (d.orthogonal() + d * 0.5).normalized(), 0.0, 88.0, 34.0])
			"track": spots.append(["track", Vector2(f[1], f[2]) + d * float(f[4]) * 0.3, d, 0.0, 62.0, 9.0])
			"ball": spots.append(["ball", Vector2(f[1], f[2]) + d * 16.0, (-d).rotated(0.35), 0.5, 38.0, 11.0])
			"soc": spots.append(["soc", Vector2(f[1], f[2]) + d * float(f[4]) * 0.36, d.rotated(0.4), 0.0, 34.0, 7.0])
			"play": spots.append(["play", Vector2(f[1], f[2]), d.rotated(0.9), 0.6, 13.0 + float(f[5]) * 0.2, 5.0])
			_: spots.append([f[0], Vector2(f[1], f[2]), d.rotated(0.7), 0.4, 18.0 + float(f[4]) * 0.3, 6.5])
	return spots


func _tiles(h: Dictionary) -> Dictionary:
	var out := super(h)
	if h.sign is Array:
		out[Vector2i(floori((float(h.x) + float(h.sign[0])) / Hospital.TILE), floori((float(h.y0) + float(h.sign[1])) / Hospital.TILE))] = true
	for f: Array in h.f:
		out[Vector2i(floori((float(h.x) + float(f[1])) / Hospital.TILE), floori((float(h.y0) + float(f[2])) / Hospital.TILE))] = true
	return out
