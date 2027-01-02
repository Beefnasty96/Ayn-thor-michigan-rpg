extends SceneTree
## What the dead have on them (pockets.gd), for the Unity game to have the same: pockets.json. Without keys: those depend on the houses and cars around.

class NoKeys extends Pockets:
	func _keys(_z: ZombieShow, _rng: RandomNumberGenerator, _much: float, _out: Array) -> void:
		pass


func _init() -> void:
	process_frame.connect(_work, CONNECT_ONE_SHOT)


func _work() -> void:
	var p := NoKeys.new()
	var themes := ["casual", "police", "medical", "patient", "construction", "hunter", "fisher", "army", "food", "student", "hippie", "biker", "homeless", "office", "mail", "undressed", "beach", "home", "ems", "chef"]
	var all := []
	for q in 400:
		var z := ZombieShow.new()
		z.who = Vector3i(529 + q % 3, 467 - q % 2, (q * 37 % 800) << 16 | q % 9)
		z.actor = Character.new()
		z.actor.kind = ["zombie_man", "zombie_woman", "zombie_big"][q % 3]
		z.actor.theme = themes[q % themes.size()]
		var got := []
		for it: Dictionary in p._what(z):
			got.append([it.id, it.get("v", -1), it.get("q", -1), it.get("cond", -1.0), it.get("flame", -1.0)])
		all.append({"who": [z.who.x, z.who.y, z.who.z], "kind": q % 3, "theme": z.actor.theme, "has": got})
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("pockets.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "", false, true))
	f.close()
	print("GOLDEN pockets ok, ", all.size())
	quit()
