class_name ThingsKept
extends Node
## Keeps all things on the disk: what the player carries, what they put down and where, what they took from its place, what is in the
## furniture somebody changed, the cars somebody did something to, and how old food is by now (Foods.clock).

const FILE := "user://things.dat"
const VERSION := 1
const EVERY := 30.0                  ## seconds
const CAR := ["parts", "quality", "fuel", "charge", "locked", "key_at", "key_in", "wired", "rust", "dust", "blood", "dents", "trunk", "glove", "learned", "open"]

var file := FILE
var main: Node
var stash: Stash
var on := false                      ## not in tests of other things
var _since := 0.0


func setup(main_: Node, on_: bool) -> void:
	main = main_
	stash = main.searcher.stash
	on = on_
	if on:
		restore()


func _process(delta: float) -> void:
	_since += delta
	if on and _since > EVERY:
		save()


func _notification(what: int) -> void:
	if on and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		save()


func save() -> void:
	_since = 0.0
	var carry: Carry = main.carry
	carry.sync()
	var laid := {}
	for k: Vector2i in stash.laid.list:
		laid[k] = stash.laid.list[k].map(func(r): return {"it": r.it, "at": r.at, "light": r.light, "lit": r.lit, "home": r.get("home", "")})
	# A piece of furniture in the hands lies at their feet, if the game ends now.
	var held: Dictionary = main.placer.held()
	if not held.is_empty():
		var w: WorldStreamer = main.streamer
		var k := w.tile_of(w.to_world(main.player.global_position))
		laid[k] = laid.get(k, []) + [{"it": held, "at": Transform3D(Basis(Vector3.UP, main.player.rotation.y), w.to_tile(k, main.player.global_position)), "light": "out", "lit": 1.0, "home": ""}]
	var inside := {}
	for key: String in stash.touched:
		inside[key] = stash.contents[key]
	var data := {"version": VERSION, "alive": not main.player.health.dead, "carry": carry.list, "slots": true, "guns": true, "pickaxe": true, "fishing": true, "laid": laid, "gone": stash.gone, "less": stash.less,
		"full": stash.full, "inside": inside, "cars": _cars(), "pried": main.streamer.openings.pried, "clock": Foods.clock, "hearths": stash.hearths.states,
		"boats": main.boats.kept(), "trailers": main.trailers.kept()}
	# First beside the old one: whoever loses power meanwhile still has that.
	var f := FileAccess.open(file + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_var(data)
	f.close()
	if f.get_error() == OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(file + ".new"), ProjectSettings.globalize_path(file))


## What an earlier version of the game wrote down another way.
static func _mend(was: Dictionary) -> void:
	var lists: Array = [was.carry] + was.inside.values() + was.laid.values().map(func(here): return here.map(func(r): return r.it))
	for car: Dictionary in was.cars:
		lists.append(car.state.get("trunk", []))
		lists.append(car.state.get("glove", []))
		lists.append(car.state.get("load", []).map(func(r): return r.it))
	for b: Dictionary in was.get("boats", []) + was.get("trailers", []).map(func(t): return t.boat):
		lists.append(b.get("state", {}).get("trunk", []))
		lists.append((b.get("load", []) + b.get("state", {}).get("load", [])).map(func(r): return r.it))
	for list: Array in lists:
		for it: Dictionary in list:
			Items.mend(it)


func _cars() -> Array:
	var out := []
	var cars: Cars = main.cars
	for id: String in cars.records:
		var r: Dictionary = cars.records[id]
		if r.state == null or not r.state.touched or (r.basis == null and not cars.live.has(id)):
			continue
		var it := {"id": id, "kind": r.kind, "look": r.look, "how": r.how, "home": r.home, "w": r.w, "y": r.y, "yaw": r.yaw, "basis": r.basis, "state": {}}
		if cars.live.has(id):
			var c: Car = cars.live[id]
			it.merge({"w": cars.world.to_world(c.global_position), "y": c.global_position.y, "yaw": c.heading(), "basis": c.global_basis.orthonormalized()}, true)
		for name_: String in CAR:
			it.state[name_] = r.state.get(name_)
		it.state["load"] = r.state.load.map(func(e): return {"it": e.it, "at": e.at, "light": e.light, "lit": e.lit, "car": id})
		out.append(it)
	return out


func restore() -> void:
	if not FileAccess.file_exists(file):
		return
	var f := FileAccess.open(file, FileAccess.READ)
	var was: Variant = f.get_var() if f != null else null
	if not was is Dictionary or int(was.get("version", 0)) != VERSION:
		return
	_mend(was)
	Foods.clock = float(was.get("clock", 0.0))
	for k: Vector2i in was.laid:
		var here: Array = was.laid[k].filter(func(r): return Items.known(r.it.id))
		if not here.is_empty():
			stash.laid.list[k] = here
	stash.hearths.states.merge(was.get("hearths", {}), true)
	stash.gone.merge(was.gone, true)
	stash.less.merge(was.less, true)
	stash.full.merge(was.full, true)
	for key: String in was.inside:
		stash.contents[key] = was.inside[key].filter(func(it): return Items.known(it.id))
		stash.touched[key] = true
	main.streamer.openings.pried.merge(was.get("pried", {}), true)
	if was.alive:
		main.carry.wear(was.carry.filter(func(it): return Items.known(it.id)))
		if not was.get("guns", false) and main.carry.has("pistol"):
			main.carry.first_rounds()                # (written down when nobody needed any)
			main.carry.tell()
		if not was.get("slots", false):
			main.carry.hang_first()                  # (written down before there were places on the back and the belt)
		if not was.get("pickaxe", false) and not main.carry.has("pickaxe"):
			main.carry.list.append(Items.make("pickaxe"))      # (written down before anybody started with one)
			main.carry.tell()
		if not was.get("fishing", false):
			main.carry.first_tackle()                # (written down before there was fishing)
			main.carry.tell()
	main.boats.restore(was.get("boats", []))
	main.trailers.restore(was.get("trailers", []))
	var cars: Cars = main.cars
	for it: Dictionary in was.cars:
		if not CarCatalog.ALL.has(it.kind):
			continue
		var s := CarState.found(it.id, it.kind, it.look, it.how)
		for name_: String in CAR:
			if it.state.has(name_):
				s.set(name_, it.state[name_])
		s.load = (it.state.get("load", []) as Array).filter(func(r): return Items.known(r.it.id))
		s.fuel = minf(s.fuel, s.tank())          # kept before tanks came in three qualities
		s.touched = true
		cars.bring_back(it, s)
