class_name GunsPage
extends HBoxContainer
## The page of the character screen where guns are put together: on the left the gun and every place a part can go, on the right how it looks,
## what it does, and which parts there are for the place that is picked.
##   up, down   another place      left, right   the next part one carries      A   take the gun into the hands, empty its magazine
## Only parts the player has on them can go on; what comes off goes back to them.

const ROW := 43.0
const GOOD := Color(0.62, 0.84, 0.50)
const HEARD := 75.0                  ## meters: how far away zombies hear a pistol, see ZombieCrowd

var carry: Carry
var gun := {}                        ## the one on the page
var picked := 0
var rows := []                       ## [what it is, its name, its value, can it change?], ...
var _survivor: Survivor
var _lines: Array[PanelContainer] = []
var _list: VBoxContainer
var _view: SubViewport
var _model: GunModel
var _turn: Node3D
var _camera: Camera3D
var _about: Label
var _bars: Control
var _parts: VBoxContainer
var _note: Label
var _hint: Label
var _time := 0.0
var _shown := ""


func setup(survivor: Survivor) -> void:
	_survivor = survivor
	carry = survivor.main.carry
	add_theme_constant_override("separation", 34)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 690
	left.add_theme_constant_override("separation", 10)
	add_child(left)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_list)
	_note = CharacterScreen.label(left, "", 22, CharacterScreen.GOLD)
	_note.custom_minimum_size = Vector2(690, 58)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = CharacterScreen.label(left, "", 21, CharacterScreen.DIM)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 728
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	add_child(right)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.custom_minimum_size = Vector2(728, 296)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(frame)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	frame.add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.17, 0.18, 0.19)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.80, 0.84, 0.92)
	env.environment.ambient_light_energy = 0.75
	_view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0.0)
	sun.light_energy = 1.3
	_view.add_child(sun)
	_turn = Node3D.new()
	_view.add_child(_turn)
	_camera = Camera3D.new()
	_camera.fov = 22.0
	_view.add_child(_camera)
	_about = CharacterScreen.label(right, "", 21, CharacterScreen.DIM)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size.x = 728
	_bars = Control.new()
	_bars.custom_minimum_size = Vector2(728, 172)
	_bars.draw.connect(_draw_bars)
	right.add_child(_bars)
	_parts = VBoxContainer.new()
	_parts.add_theme_constant_override("separation", 1)
	right.add_child(_parts)


func start() -> void:
	var pad := not Input.get_connected_joypads().is_empty()
	_hint.text = ("D-pad up, down: pick     left, right: change     B: close" if pad else "Arrows up, down: pick     left, right: change     Esc: close")
	_note.text = ""
	var all := carry.guns()
	if not all.any(func(g): return is_same(g, gun)):
		var held: Dictionary = carry.player.gun.item if carry.player.gun != null else {}
		gun = held if not held.is_empty() else (all[0] if not all.is_empty() else {})
	picked = 0
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	paint()


func stop() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


# ------------------------------------------------------------------ what there is

## Parts for a place that the player has on them, one of each: [item, ...]
func on_hand(slot: String) -> Array:
	var seen := {}
	var all := carry.every()
	all.sort_custom(func(a, b): return Stars.of(a) > Stars.of(b))         # the best of each
	return all.filter(func(it):
		if not Guns.is_part(it.id) or Guns.PARTS[it.id].slot != slot or not Guns.fits(it.id, gun) or seen.has(it.id):
			return false
		seen[it.id] = true
		return true)


func _magazines() -> Array:
	return carry.every().filter(func(it): return Guns.is_mag(it.id) and Guns.fits(it.id, gun))


func _rounds() -> Array:
	return Guns.LOADS.keys().filter(func(l): return Guns.LOADS[l].cal == Guns.ALL[gun.id].cal)


func _loose(load_: String) -> int:
	var n := 0
	for it: Dictionary in carry.every():
		if it.id == load_:
			n += int(it.get("rounds", Guns.LOADS[load_].box)) * int(it.get("n", 1))
	return n


func _want() -> String:
	var w := String(gun.get("want", ""))
	return w if w != "" else Guns.plain_load(Guns.ALL[gun.id].cal)


func _read() -> void:
	rows = []
	var guns := carry.guns()
	if gun.is_empty():
		rows.append(["none", "You have no gun on you", "", false])
	else:
		var at := guns.find_custom(func(g): return is_same(g, gun))
		rows.append(["gun", "Gun  %d of %d" % [at + 1, guns.size()], "%s  %s%s" % [Stars.sign(gun), Guns.ALL[gun.id].n, "" if Stars.cond(gun) > 99.5 else "   %d %%" % ceili(Stars.cond(gun))], guns.size() > 1])
		for slot: String in Guns.ALL[gun.id].slots:
			var id := Guns.part(gun, slot)
			rows.append([slot, Guns.SLOTS[slot], Guns.part_name(id) if id == "" else "%s  %s" % [Stars.SIGNS[Guns.part_q(gun, slot)], Guns.part_name(id)], not on_hand(slot).is_empty() or Guns.can_take_off(gun, slot)])
		var m: Dictionary = gun.get("mag", {})
		var holds := Guns.holds(gun, m)
		if Guns.tube(gun):
			rows.append(["load", "Loaded", "%d of %d" % [Guns.left(m), holds], false])
		else:
			rows.append(["load", "Magazine", "none" if m.is_empty() else "%s  %s   %d / %d" % [Stars.sign(m), String(Guns.MAGS[m.id].n).get_slice(",", 0) if holds < 100 else "", Guns.left(m), holds], not _magazines().is_empty()])
		rows.append(["want", "Rounds to load", "%s   %d" % [Guns.LOADS[_want()].say, _loose(_want())], _rounds().size() > 1])
		if gun.id != "pistol":
			rows.append(["paint", "Color", Guns.PAINTS[int(gun.get("paint", 0))][0], true])
	rows.append(["crate", "For testing", "Put down a crate of everything", false])
	picked = clampi(picked, 0, rows.size() - 1)


# ------------------------------------------------------------------ changing it

func step(by: int) -> void:
	picked = posmod(picked + by, rows.size())
	_note.text = ""
	paint()


func change(by: int) -> void:
	var what: String = rows[picked][0]
	_note.text = ""
	match what:
		"none", "crate":
			return
		"gun":
			var guns := carry.guns()
			gun = guns[posmod(guns.find_custom(func(g): return is_same(g, gun)) + by, guns.size())]
		"load":
			_other_magazine(by)
		"want":
			var all := _rounds()
			gun["want"] = all[posmod(all.find(_want()) + by, all.size())]
		"paint":
			gun["paint"] = posmod(int(gun.get("paint", 0)) + by, Guns.PAINTS.size())
			carry.tell()
		_:
			_other_part(what, by)
	paint()


func _other_part(slot: String, by: int) -> void:
	# In the order of the list, so that going on comes back to where one was.
	var now := Guns.part(gun, slot)
	var have := on_hand(slot).map(func(it): return it.id)
	var all: Array = Guns.PARTS.keys().filter(func(id): return Guns.PARTS[id].slot == slot and (id == now or id in have))
	if Guns.can_take_off(gun, slot) or now == "":
		all.push_front("")
	if all.size() < 2:
		_note.text = "You have no other part for this on you."
		return
	fit(slot, all[posmod(all.find(now) + by, all.size())])


## Puts a part on that the player carries, or takes off what is there ("").
func fit(slot: String, id: String) -> bool:
	if id != "":
		var why := Guns.why_not(gun, id)
		if why != "":
			_note.text = "%s: %s" % [Guns.part_name(id), why]
			return false
	var was_tube := Guns.tube(gun)
	var off := []
	if id == "":
		off = Guns.take_part(gun, slot)
	else:
		var it: Dictionary = on_hand(slot).filter(func(o): return o.id == id)[0]
		carry.take_out(it)
		off = Guns.put_part(gun, id, Stars.of(it))
	for other: String in off:
		carry.list.append(Items.make(other, {"q": int(Guns.came_off.get(other, Stars.MID))}))
	if off.size() > 1:
		_note.text = "That came off, too: %s." % ", ".join(off.slice(1).map(func(o): return Guns.part_name(o)))
	# A magazine that stays in the gun became one that comes out, or the other way round; or a shorter tube.
	if was_tube != Guns.tube(gun):
		if was_tube:
			_give_back(gun.mag, 0)
			gun.mag = {}
		else:
			if not (gun.mag as Dictionary).is_empty():
				carry.list.append(gun.mag)
			gun.mag = {"id": "tube", "in": []}
	elif was_tube:
		_give_back(gun.mag, Guns.holds(gun, gun.mag))
	carry.tell()
	return true


## Rounds out of a magazine until no more than so many are left: back into their boxes.
func _give_back(mag: Dictionary, most: int) -> void:
	var out := {}
	while Guns.left(mag) > most:
		var l := Guns.pop(mag)
		var key := [l, Guns.popped]
		out[key] = int(out.get(key, 0)) + 1
	for key: Array in out:
		while out[key] > 0:
			var n := mini(out[key], Guns.LOADS[key[0]].box)
			out[key] -= n
			Items.add(carry.list, {"id": key[0], "rounds": n, "q": key[1]})


func _other_magazine(by: int) -> void:
	var all := _magazines()
	if Guns.tube(gun) or all.is_empty():
		_note.text = "" if Guns.tube(gun) else "You have no other magazine for it on you."
		return
	var next: Dictionary = all[0 if by > 0 else -1]
	var old: Dictionary = gun.get("mag", {})
	carry.take_out(next)
	gun["mag"] = next
	if not old.is_empty():
		if by > 0:
			carry.list.append(old)
		else:
			carry.list.push_front(old)
	carry.tell()


## A: what else can be done with the picked line.
func choose() -> void:
	match String(rows[picked][0]):
		"gun":
			var p := carry.player
			p.gun.wield(gun)
			p.take(p.gun)
			_note.text = "In your hands."
		"load":
			if Guns.left(gun.get("mag", {})) > 0:
				_give_back(gun.mag, 0)
				carry.tell()
				_note.text = "Emptied."
		"crate":
			put_crate()
			_note.text = "A crate with every gun, part, magazine and kind of round stands beside you."
		_:
			change(1)
	paint()


## Everything there is for guns, in a box at the player's feet.
func put_crate() -> Dictionary:
	var box := Items.make("storage_box")
	box["holds"] = []
	for id: String in Guns.ALL:
		var g := Guns.fresh(id)
		if Guns.ALL[id].mag != "tube":
			g.mag = Guns.full_mag(Guns.ALL[id].mag, Guns.plain_load(Guns.ALL[id].cal))
		else:
			Guns.push(g.mag, Guns.plain_load(Guns.ALL[id].cal), Guns.holds(g, g.mag))
		box.holds.append(g)
	for id: String in Guns.LOADS:
		box.holds.append(Items.make(id))
	for id: String in Guns.MAGS:
		box.holds.append(Guns.full_mag(id, Guns.plain_load(Guns.MAGS[id].cal)))
	for id: String in Guns.PARTS:
		if not Guns.ALL.values().any(func(g): return id in (g.comes as Dictionary).values()):
			box.holds.append(Items.make(id))
	_survivor.main.searcher.stash.put_down(box, carry.player.global_position)
	return box


# ------------------------------------------------------------------ buttons and fingers

func tap(at: Vector2) -> void:
	for k in _lines.size():
		if k < rows.size() and _lines[k].visible and _lines[k].get_global_rect().has_point(at):
			var r := _lines[k].get_global_rect()
			if picked != k:
				step(k - picked)
			elif at.x > r.position.x + r.size.x * 0.80 and rows[k][3]:
				change(1)
			elif at.x > r.position.x + r.size.x * 0.38 and at.x < r.position.x + r.size.x * 0.52 and rows[k][3]:
				change(-1)
			else:
				choose()
			return


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_turn.rotation = Vector3(0.10, PI * 0.5 + sin(_time * 0.55) * 0.55, 0.0)


# ------------------------------------------------------------------ how it looks

func paint() -> void:
	_read()
	while _lines.size() < rows.size():
		_lines.append(_line())
	for k in _lines.size():
		var p := _lines[k]
		p.visible = k < rows.size()
		if not p.visible:
			continue
		var r: Array = rows[k]
		var on := k == picked
		(p.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = CharacterScreen.GOLD if on else Color(1, 1, 1, 0.03)
		var row := p.get_child(0)
		var color := CharacterScreen.PICKED if on else CharacterScreen.PLAIN
		for q in 4:
			(row.get_child(q) as Label).add_theme_color_override("font_color", color if q == 2 or on else CharacterScreen.DIM)
		(row.get_child(0) as Label).text = r[1]
		(row.get_child(1) as Label).text = "<" if r[3] else ""
		(row.get_child(2) as Label).text = r[2]
		(row.get_child(3) as Label).text = ">" if r[3] else ""
	_show_gun()
	_show_parts()
	_bars.queue_redraw()


func _line() -> PanelContainer:
	var p := PanelContainer.new()
	var style := CharacterScreen.box(Color(1, 1, 1, 0.03), 5)
	style.content_margin_left = 14
	style.content_margin_right = 12
	p.add_theme_stylebox_override("panel", style)
	p.custom_minimum_size = Vector2(690, ROW)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	for width: float in [252.0, 26.0, 352.0, 20.0]:
		var l := CharacterScreen.label(row, "", 23)
		l.custom_minimum_size.x = width
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
	_list.add_child(p)
	return p


func _show_gun() -> void:
	var look := str([gun.get("id"), gun.get("parts"), (gun.get("mag", {}) as Dictionary).get("id", ""), gun.get("paint", 0)])
	if look == _shown:
		return
	_shown = look
	if _model != null:
		_model.queue_free()
		_model = null
	if gun.is_empty():
		return
	_model = GunModel.create(gun, false)
	_model.pose({})
	_turn.add_child(_model)
	var box := ItemLooks.of(gun).box as AABB
	var long := maxf(box.size.x, box.size.z)
	var mesh: Mesh = GunModel.whole(gun) if gun.id != "pistol" else ItemLooks.of(gun).mesh
	_model.position = -mesh.get_aabb().get_center()
	var far := maxf(long * 0.5 / (tan(deg_to_rad(_camera.fov) * 0.5) * 728.0 / 296.0), 0.0) * 0.86 + 0.10
	_camera.position = Vector3(0, 0, maxf(far, 0.46))


## What there is for the picked place, and what each would change.
func _show_parts() -> void:
	for c in _parts.get_children():
		_parts.remove_child(c)
		c.queue_free()
	_about.text = Guns.ALL[gun.id].about if not gun.is_empty() else "Guns are in police stations, gun stores, pawn shops and some homes. Take one, and it shows up here."
	var what: String = rows[picked][0]
	if gun.is_empty() or not Guns.SLOTS.has(what):
		if what == "want":
			for l: String in _rounds():
				_part_line(Guns.LOADS[l].say, "%s%s" % [Guns.LOADS[l].about, "" if _loose(l) == 0 else ", %d on you" % _loose(l)], l == _want(), _loose(l) > 0, [])
		return
	var now := Guns.part(gun, what)
	var have := on_hand(what).map(func(it): return it.id)
	var stars := {}
	for it: Dictionary in on_hand(what):
		stars[it.id] = Stars.sign(it) + "  "
	if now != "":
		stars[now] = Stars.SIGNS[Guns.part_q(gun, what)] + "  "
	var all := Guns.PARTS.keys().filter(func(id): return Guns.PARTS[id].slot == what and Guns.fits(id, gun))
	all.sort_custom(func(a, b): return int(a == now) * 2 + int(a in have) > int(b == now) * 2 + int(b in have))
	for id: String in all.slice(0, 8):
		var why := Guns.why_not(gun, id)
		_part_line(String(stars.get(id, "")) + Guns.part_name(id), "on the gun" if id == now else why if why != "" and id in have else "on you" if id in have else "not found yet", id == now, id in have, [] if id == now or why != "" else Guns.difference(gun, id))


func _part_line(name_: String, state: String, now: bool, have: bool, changes: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_parts.add_child(row)
	var l := CharacterScreen.label(row, name_, 20, CharacterScreen.GOLD if now else CharacterScreen.PLAIN if have else Color(CharacterScreen.DIM, 0.65))
	l.custom_minimum_size.x = 300
	l.clip_text = true
	if changes.is_empty() or have and state != "on you":
		CharacterScreen.label(row, state, 18, CharacterScreen.DIM)
	else:
		for c: Array in changes.slice(0, 3):
			CharacterScreen.label(row, c[0], 18, Color(GOOD if c[1] else CharacterScreen.BAD, 1.0 if have else 0.55))


## Bars, with a mark where the gun stands as it comes from the factory.
func _draw_bars() -> void:
	if gun.is_empty():
		return
	var now := Guns.numbers(gun)
	var plain := Guns.fresh(gun.id)
	plain["chamber"] = now.load
	var was := Guns.numbers(plain)
	var font := get_theme_default_font()
	var shot: bool = Guns.LOADS[now.load].has("pellets")
	var list := [["Kick", now.kick, was.kick, 7.5, "%.1f" % now.kick], ["Aiming speed", now.handling, was.handling, 1.25, "%d %%" % roundi(now.handling * 100.0)],
		["Pattern" if shot else "Scatter", now.pattern if shot else now.moa, was.pattern if shot else was.moa, 1.5 if shot else 5.0, "%d %%" % roundi(now.pattern * 100.0) if shot else "%.1f in at 100 yd" % (now.moa * 1.047)],
		["Noise", now.loud, was.loud, 1.8, "heard %d m" % roundi(HEARD * now.loud)],
		["Energy", now.joules, was.joules, 4000.0, "%d ft lb, %d ft/s" % [roundi(now.joules * 0.7376), roundi(now.fps)]], ["Weight", now.lb, was.lb, 14.0, "%.1f lb" % now.lb]]
	for k in list.size():
		var r: Array = list[k]
		var y := k * 28.0 + 4.0
		_bars.draw_string(font, Vector2(0, y + 17), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CharacterScreen.DIM)
		_bars.draw_rect(Rect2(150, y + 4, 330, 13), Color(1, 1, 1, 0.08))
		_bars.draw_rect(Rect2(150, y + 4, 330 * clampf(float(r[1]) / float(r[3]), 0.0, 1.0), 13), CharacterScreen.GOLD)
		_bars.draw_rect(Rect2(150 + 330 * clampf(float(r[2]) / float(r[3]), 0.0, 1.0) - 1.5, y, 3, 21), CharacterScreen.PLAIN)
		_bars.draw_string(font, Vector2(496, y + 17), r[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CharacterScreen.PLAIN)
