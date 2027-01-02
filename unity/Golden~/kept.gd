extends SceneTree
## A file of kept things as the old game writes it (things_kept.gd), for the Unity game to read and to write again: kept.bytes.
## Also says which fields of things are written as what, over everything there is and the things in many containers.

func _init() -> void:
	var to: String = OS.get_cmdline_user_args()[0]
	var kinds := {}
	var carry := []
	var ids := []
	for t: Dictionary in [Items.ALL, ItemKinds.ALL, Gear.ALL, Medicine.ALL, Foods.FOOD, Foods.MORE, Tackle.ALL, CarTools.ALL, Lighters.ALL]:
		ids.append_array(t.keys())
	for n in ids.size():
		var it := Items.make(ids[n], {"v": n % 8})
		Stars.grade(it, "kept/%d" % n)
		_look(it, kinds)
		if n % 9 == 0:
			carry.append(it)
	for field: String in kinds:
		print("FIELD %s: %s" % [field, kinds[field].keys()])
	var bag := Items.make("backpack")
	bag.holds = [Items.make("bandage"), Items.make("water_bottle") if Items.known("water_bottle") else Items.make("pen")]
	bag.on = "pack"
	carry.append(bag)
	var turn := Transform3D(Basis(Vector3.UP, 0.7), Vector3(412.25, 187.5, 90.125))
	var laid := {Vector2i(529, 467): [{"it": Items.make("crowbar") if Items.known("crowbar") else Items.make("pen"), "at": turn, "light": "room", "lit": 0.4, "home": "529_467_48"}],
		Vector2i(-3, 7): [{"it": Items.make("gas_can"), "at": Transform3D.IDENTITY, "light": "out", "lit": 1.0, "home": ""}]}
	var typed: Array[int] = [1, 2, 70000000000]
	var data := {"version": 1, "alive": true, "carry": carry, "slots": true, "guns": true, "pickaxe": true, "fishing": true, "laid": laid,
		"gone": {"529_467_48": {"pan@10,20,30": true}}, "less": {"529_467_48": {"a": ["pan", 2]}}, "full": {"529_467_48/x": {"books": 7}},
		"inside": {"529_467_48/shelf@1,2,3": [Items.make("pen"), bag.duplicate(true)], "529_467_48//box@4,5,6": []},
		"cars": [{"id": "c1", "kind": "sedan", "w": Vector2(1.5, 2.5), "basis": null, "col": Color(0.1, 0.2, 0.3), "box": AABB(Vector3.ONE, Vector3.ONE), "state": {"name": &"x", "list": typed, "packed": PackedFloat32Array([1, 2.5]), "words": PackedStringArray(["a", "bcdef"])}}],
		"pried": {"1_2_3:0": 4}, "clock": 1234.56789, "hearths": {}, "boats": [], "trailers": []}
	var f := FileAccess.open(to.path_join("kept.bytes"), FileAccess.WRITE)
	f.store_var(data)
	f.close()
	print("GOLDEN kept ok")
	quit()

func _look(it: Dictionary, kinds: Dictionary) -> void:
	for field: String in it:
		if not kinds.has(field):
			kinds[field] = {}
		kinds[field][type_string(typeof(it[field]))] = true
		if it[field] is Array:
			for x in it[field]:
				if x is Dictionary:
					_look(x, kinds)
				else:
					kinds[field]["of " + type_string(typeof(x))] = true
		if it[field] is Dictionary:
			_look(it[field], kinds)
