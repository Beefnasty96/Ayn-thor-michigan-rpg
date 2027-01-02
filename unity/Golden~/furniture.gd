extends SceneTree
## Designs, styles and finishes of the furniture, as the Unity game reads them (Resources/furniture.json); a colour is {"rgba": [...]}. See golden.ps1.
func _plain(x: Variant) -> Variant:
	if x is Color:
		return {"rgba": [x.r, x.g, x.b, x.a]}
	if x is Array:
		return x.map(_plain)
	if x is Dictionary:
		var o := {}
		for k: Variant in x:
			o[str(k)] = _plain(x[k])
		return o
	if x is Vector2:
		return [x.x, x.y]
	if x is Vector3:
		return [x.x, x.y, x.z]
	return x
func _init() -> void:
	var S := FurnitureStyles
	var o := {"finishes": _plain(S.FINISHES), "styles": _plain(S.STYLES), "designs": _plain(FurnitureCatalog.all())}
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("../../Michigan/Resources/furniture.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(o, "", false, true))
	f.close()
	print(o.designs.size(), " designs")
	quit()
