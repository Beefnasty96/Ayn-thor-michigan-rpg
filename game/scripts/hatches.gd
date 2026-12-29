class_name Hatches
extends Node
## Opening and closing what covers the ways underground (see Underground): X (E on a keyboard) while looking at it.
## A manhole cover weighs as much as a person: from the street it takes the pry bar. Grates in basements and hatches
## open by hand; the hatch in a house lies under a rug. From below, on the ladder, Ladders does it.

const REACH := 1.9
const PRY := 1.5                 ## seconds with the pry bar

var player: Player
var world: WorldStreamer
var searcher: Searcher
var entry: EntryMenu
var ladders: Ladders
var target := {}                 ## the cover looked at (Underground), or {}
var _work := {}                  ## the cover that is being pried open or shut
var _left := 0.0
var _timer := 0.0


func setup(player_: Player, world_: WorldStreamer, searcher_: Searcher, entry_: EntryMenu, ladders_: Ladders) -> void:
	player = player_
	world = world_
	searcher = searcher_
	entry = entry_
	ladders = ladders_


func _free() -> bool:
	return player.vehicle == null and not player.flying and not player.climbing() and not searcher.is_open() and not entry.is_open() and entry.busy.is_empty()


## What to write at the bottom of the screen, "" for nothing.
func prompt(pad: bool) -> String:
	if not _work.is_empty():
		return "Prying ..."
	if target.is_empty() or not _wins():
		return ""
	var x := "X" if pad else "E"
	var opened: bool = world.under.open.has(target.id)
	match String(target.kind):
		"manhole":
			if not player.pry_bar.out:
				return "Manhole cover: take out the pry bar (%s)" % ("D-pad right" if pad else "1")
			return "%s   %s" % [x, "Put the cover back" if opened else "Pry up the manhole cover"]
		"grate":
			return "%s   %s the drain grate" % [x, "Put back" if opened else "Lift"]
		"trap":
			if not world.under.open.has(target.id + " rug"):
				return "%s   Pull the rug aside" % x
	return "%s   %s the hatch" % [x, "Close" if opened else "Open"]


## The ladder in the hole goes before the cover that lies beside it, unless one looks right at that.
func _wins() -> bool:
	if not _free():
		return false
	return ladders.target.is_empty() or not world.under.open.has(target.id) or target.off < 0.30


func _process(delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	if not _work.is_empty():
		_pry(delta)
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.1
		target = look(player.eyes(), -player.camera.global_basis.z) if _free() else {}


## The cover somebody means whose eyes are at `eye`, looking along `dir`; or {}. "off": how far they look past it.
func look(eye: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var feet := player.global_position
	for o: Dictionary in world.under.covers_near(feet, REACH + 0.8):
		if world.under.is_moving(o.id) or world.under.is_moving(o.id + " rug"):
			continue
		var at := world.under.place(o)
		if absf(at.y - feet.y) > 0.75 or Vector2(at.x - feet.x, at.z - feet.z).length() > REACH:
			continue
		var far := (at - eye).dot(dir)
		if far < 0.3:
			continue
		# (Where the look meets the ground there.)
		var off := at.distance_to(eye + dir * far)
		if dir.y < -0.1:
			off = minf(off, at.distance_to(eye + dir * ((at.y - eye.y) / dir.y)))
		if off < 0.75 and (best.is_empty() or off < float(best.off)):
			best = o
			best["off"] = off
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or player == null or player.process_mode == Node.PROCESS_MODE_DISABLED:
		return
	if not _work.is_empty():
		get_viewport().set_input_as_handled()
		return
	if target.is_empty() or not _wins():
		return
	if use(target):
		get_viewport().set_input_as_handled()


## Open or close a cover, if the player can. False if that takes a tool.
func use(o: Dictionary) -> bool:
	var to_open: bool = not world.under.open.has(o.id)
	if o.kind == "manhole":
		if not player.pry_bar.out:
			return false
		_work = o
		_left = PRY / player.pry_bar.pace()
		player.pry_bar.pry()
		_noise("lever", o, -6.0)
		return true
	if o.kind == "trap" and not world.under.open.has(o.id + " rug"):
		world.under.pull_rug(o)
		_noise("wall", o, -22.0)
		return true
	world.under.turn(o, to_open)
	_noise("scrape" if o.kind == "grate" else "hatch", o, -8.0)
	target = {}
	return true


func _pry(delta: float) -> void:
	var o := _work
	if not is_instance_valid(o.node) or not player.pry_bar.out or not _free() or world.under.place(o).distance_to(player.global_position) > REACH + 0.7:
		_work = {}
		return
	_left -= delta
	if _left > 0.0:
		return
	_work = {}
	target = {}
	player.pry_bar._wear(0.5)
	world.under.turn(o, not world.under.open.has(o.id))
	_noise("scrape", o, -3.0)


func _noise(which: String, o: Dictionary, db: float) -> void:
	if player.gun != null:
		player.gun.bullets.noise(which, world.under.place(o), db)
