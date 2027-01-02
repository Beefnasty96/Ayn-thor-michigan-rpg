extends SceneTree
## All tables of the old game about things to carry, as the Unity game reads them (Resources/items.json): {"ItemKinds": {"ALL": {...}, ...}, ...}.
## A colour is {"rgba": [...]}. See golden.ps1.
var FROM := {"Items": Items, "ItemKinds": ItemKinds, "Gear": Gear, "Medicine": Medicine, "CarTools": CarTools, "Tackle": Tackle, "Foods": Foods, "Guns": Guns, "Stars": Stars, "Lighters": Lighters, "Sewing": Sewing,
	"Cooking": Cooking, "Hearths": Hearths, "Carry": Carry, "Ransack": Ransack, "Litter": Litter, "Pockets": Pockets, "PaperMaps": PaperMaps, "Books": Books,
	"CarLoot": CarLoot, "FoodLoot": FoodLoot, "BookLoot": BookLoot, "GearLoot": GearLoot, "MedLoot": MedLoot, "SewLoot": SewLoot, "ToolLoot": ToolLoot, "GunLoot": GunLoot}
func _plain(x: Variant) -> Variant:
	if x is Color:
		return {"rgba": [x.r, x.g, x.b, x.a]}
	if x is Array or x is PackedStringArray or x is PackedFloat32Array or x is PackedInt32Array:
		return Array(x).map(_plain)
	if x is Dictionary:
		var o := {}
		for k: Variant in x:
			o[str(k)] = _plain(x[k])
		return o
	if x is Vector2 or x is Vector2i:
		return [x.x, x.y]
	if x is Vector3:
		return [x.x, x.y, x.z]
	if x is Object:
		return null
	return x
func _init() -> void:
	var all := {}
	var n := 0
	for name_: String in FROM:
		all[name_] = {}
		var m: Dictionary = (FROM[name_] as Script).get_script_constant_map()
		for k: String in m:
			if m[k] is Object:
				continue
			all[name_][k] = _plain(m[k])
			n += 1
	all["Foods"]["kinds"] = _plain(Foods.kinds)
	all["Books"]["LIST"] = JSON.parse_string(FileAccess.get_file_as_string("res://data/books.json"))
	all["Books"]["SKILLS"] = Skills.LIST.keys()
	all["PaperMaps"]["MAPS"] = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps.json"))
	all["HomeFurnish"] = {"ROLES": HomeFurnish.ROLES}
	# How long everything is, for each of its eight looks, or once if they are all alike: what goes into which bag.
	var long := {}
	for d: Dictionary in [Items.ALL, ItemKinds.ALL, Gear.ALL, Medicine.ALL, CarTools.ALL, Tackle.ALL, Foods.kinds, Guns.ALL, Guns.MAGS, Guns.PARTS, Guns.LOADS, {"pack_straps": 0}]:
		for id: String in d:
			if long.has(id) or Guns.FOUND.has(id):
				continue
			var row := []
			for v in 8:
				row.append((ItemLooks.of(Items.make(id, {"v": v})).box as AABB).get_longest_axis_size())
			long[id] = [row[0]] if row.all(func(x): return x == row[0]) else row
	all["Items"]["LONG"] = long
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("../../Michigan/Resources/items.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "", false, true))
	f.close()
	print(n, " tables")
	quit()
