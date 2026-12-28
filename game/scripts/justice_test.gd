class_name JusticeTest
extends HospitalTest
## The same as HospitalTest for police stations, jails and prisons (Justice): `--headless -- --radius=0 --far=0 --justice=scan
## [--only=ionia] [--kind=x] [--part=0/4] [--furnish=1 --pieces=1]`, `--justice=views --only=.. --shot=out.png [--rooms=pd_cells]`,
## `--justice=outside --only=.. --shot=out.png [--look=er,main,sign,whole,gate,tower,yard]`, `--fixed-fps 60 -- --justice=walk --only=..`.
## `--fixed-fps 60 -- --justice=cells --only=.. [--count=6]` walks into cells on every tier, by way of the stairs.

var _kind := ""


func run(main: Node, args: Dictionary) -> void:
	_kind = args.get("kind", "")
	await super(main, args)


func _what(args: Dictionary) -> String:
	return args.justice


func _sites() -> Array:
	var dir: String = Hospital.SETS[Justice.KIND].dir
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			Hospital._read(Justice.KIND, dir.path_join(f), "%s_%s" % [Justice.KIND, f.get_basename()])
	return Hospital.all(Justice.KIND).filter(func(h): return _kind == "" or String(h.k) in _kind)


func _must() -> Dictionary:
	return JusticeFurnish.HAS


## A prison's gates, gun towers and yards too.
func _spots(h: Dictionary) -> Array:
	var out := super(h)
	if not h.has("fence"):
		return out
	var c := (h.box as Rect2).get_center() - Vector2(h.x, h.y0)
	for g: Array in h.gates:
		if float(g[3]) > 2.0:
			var n := Vector2.from_angle(deg_to_rad(float(g[2]) + 90.0))
			var p := Vector2(g[0], g[1])
			out.append(["gate", p, (n if n.dot(c - p) < 0.0 else -n).rotated(0.4), 2.4, 15.0, 1.7])
			break
	if not h.guns.is_empty():
		out.append(["tower", Vector2(h.guns[0][0], h.guns[0][1]), Vector2.from_angle(deg_to_rad(float(h.guns[0][2]) + 40.0)), 6.0, 22.0, 2.2])
	if not h.yards.is_empty():
		out.append(["yard", Vector2(h.yards[0][0], h.yards[0][1]), Vector2.from_angle(deg_to_rad(float(h.yards[0][2]) + 60.0)), 1.0, 26.0, 5.0])
	return out
