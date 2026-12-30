class_name PerformanceReadout
extends CanvasLayer
## What a frame is spent on, on the screen: START, Performance, "Readout" (off, small, full). A picture of it, or the report
## that the page puts on the clipboard, is meant to be enough to find out why it is slow somewhere.
##
## Nobody has to report to it. It puts a Probe behind every child of the main scene. Godot goes through them in the order of
## the tree, so the time from one probe to the next is what the child between them took, with everything below it. That
## holds for whatever is added to the game later, too. The probes only exist while the readout is on.

const OFF := 0
const SMALL := 1
const FULL := 2

const FRAMES := 600                  ## so many frames are remembered, for the slowest in a hundred
const GRAPH := 240                   ## and so many drawn
const HISTORY := 60                  ## seconds in the report
const STUTTERS := 12                 ## the last ones in the report, some of them on screen
const SLOW := 30.0                   ## milliseconds: a frame this long, and much longer than the others, is a stutter
const LISTED := 7                    ## the most expensive parts on screen
const MAIN := "Screen text and buttons"
const LATER := "Zombies and what else came later"
const LATE := "Put off to the end of the frame"
const PHYSICS := "Physics engine"
const DRAWING := "Handing over to the graphics chip"
## What the children of the main scene are to somebody who doesn't know the code. Others go by their own name.
const NAMES := {"World": "Map, buildings, furniture", "Crowd": "What zombies want", "Horde": "Placing zombies", "Bodies": LATER, "Player": "Player, body and weapons",
	"GroundCover": "Grass", "MapCatalog": "Map packs", "Wildlife": "Animals", "Cars": "Cars", "Boats": "Boats", "Bullets": "Bullets",
	"Survivor": "Health and START screen", "Searcher": "Searching", "EntryMenu": "Doors and windows",
	"Residents": "Who lives here", "Trailers": "Boat trailers", "Hearths": "Stoves, fires and generators"}
const HEAT := ["cool", "warm", "getting hot", "hot: Android slows it down", "very hot: Android slows it down", "too hot", "shutting down"]

## Why the graphics chip's programs (pipelines) were built: for the menus, at loading, when something came into the world, in the middle of
## drawing (that one always holds a frame up), and to make one faster in the background (that never does).
const COMPILED := ["menus", "loading", "new in the world", "while drawing", "in the background"]

static var costs := {}              ## what single lines took since the game began, see cost(): name -> microseconds
static var most := {}               ## and the longest a line ever took at once (what matters for a single long frame)

## For tools/time_lines.py, which puts this after every statement of the functions somebody wants to know about. It gives back the
## time for the next one.
static func cost(what: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	costs[what] = int(costs.get(what, 0)) + now - since
	if now - since > int(most.get(what, 0)):
		most[what] = now - since
	return now


static var _steps := {}              ## what single steps took in this frame: name -> microseconds, see step()

var mode := OFF
var main: Node3D
var world: WorldStreamer
var stutters: Array[String] = []     ## the newest last
var history: Array[Dictionary] = []  ## one for each second, the newest last
var last_steps := {}                 ## of the last whole frame, see step()
var last_parts := {}                 ## and its parts, in microseconds
var limit := ""                      ## what holds the frame rate back right now
var _probes: Array[Node] = []
var _built := PackedInt32Array()     ## how many programs the chip had built a frame ago, see compiles(), ...
var _built_now := PackedInt32Array() ## ... and at the end of the last one
var _mark := 0                       ## microseconds: up to here the frame is accounted for
var _began := 0
var _last := ""                      ## what goes on between now and the next mark, "" = nobody knows
var _parts := {}                     ## of this frame: part -> microseconds
var _sum := {}                       ## of this second
var _most := {}
var _second := {}
var _frames := PackedFloat32Array()  ## milliseconds, the newest last
var _busy := {"tiles": 0, "rooms": 0}
var _events := PackedStringArray()
var _heat := -1
var _heat_in := 0.0
var _box: PanelContainer
var _text: Label
var _graph: Control
var _more: Label


class Probe extends Node:
	var to: PerformanceReadout
	var part := ""                   ## what comes before it

	func _process(_delta: float) -> void:
		to.mark(part)

	func _physics_process(_delta: float) -> void:
		to.mark(part)


func setup(main_: Node3D) -> void:
	main = main_
	world = main.streamer
	layer = 6                        # under the START screen
	_build()
	_box.hide()
	world.origin_shifted.connect(func(_by): _events.append("the world was moved back to its middle"))


func show_as(mode_: int) -> void:
	if mode_ == mode:
		return
	var was := mode
	mode = mode_
	main.hud.visible = mode == OFF
	_box.visible = mode != OFF
	_more.visible = mode == FULL
	if was == OFF:
		_start()
	elif mode == OFF:
		_stop()


func _start() -> void:
	_frames.clear()
	history.clear()
	stutters.clear()
	_events.clear()
	_began = 0
	_clear()
	_busy = {"tiles": world.pending_count(), "rooms": world._int_tasks.size()}
	var part := MAIN
	for child in main.get_children():
		if not child is Probe and child != self:
			var next: String = LATER if child is ZombieShow else NAMES.get(str(child.name), _plain(child))
			if next != part:
				_probe(part, child)
			part = next
	_probe(part, null)
	var end := _probe(LATER, null)
	end.process_priority = 1000
	end.process_physics_priority = 1000
	get_tree().physics_frame.connect(_physics_begins)
	get_tree().process_frame.connect(_frame_begins)
	RenderingServer.frame_pre_draw.connect(_draw_begins)
	RenderingServer.frame_post_draw.connect(_draw_ends)


func _stop() -> void:
	for p in _probes:
		p.queue_free()
	_probes.clear()
	get_tree().physics_frame.disconnect(_physics_begins)
	get_tree().process_frame.disconnect(_frame_begins)
	RenderingServer.frame_pre_draw.disconnect(_draw_begins)
	RenderingServer.frame_post_draw.disconnect(_draw_ends)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)


## A probe before `child`, or at the end.
func _probe(part: String, child: Node) -> Probe:
	var p := Probe.new()
	p.to = self
	p.part = part
	main.add_child(p)
	if child != null:
		main.move_child(p, child.get_index())
	_probes.append(p)
	return p


static func _plain(n: Node) -> String:
	if not str(n.name).begins_with("@"):
		return str(n.name).capitalize()
	var script: Script = n.get_script()
	return script.get_global_name() if script != null and script.get_global_name() != &"" else n.get_class()


# ------------------------------------------------------------------ measuring

## From the last mark to now it was `part`.
func mark(part: String) -> void:
	var now := Time.get_ticks_usec()
	if part != "":
		_parts[part] = int(_parts.get(part, 0)) + now - _mark
	_mark = now


## How many of them were built so far, as in COMPILED.
static func compiles() -> PackedInt32Array:
	var out := PackedInt32Array()
	for what: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		out.append(RenderingServer.get_rendering_info(what))
	return out


## For steps that may take long at once: `var t := Time.get_ticks_usec()`, the work, `PerformanceReadout.step("its name", t)`. If the frame
## is a stutter, the readout then names it.
static func step(what: String, since: int) -> void:
	var t := Time.get_ticks_usec() - since
	if t > 1000:
		_steps[what] = int(_steps.get(what, 0)) + t


func _physics_begins() -> void:
	mark(_last)                      # after the first step of a frame that is the engine's own work
	_last = PHYSICS


func _frame_begins() -> void:
	mark(_last)
	_last = ""
	var now := _mark
	if _began > 0:
		_note((now - _began) * 0.001)
	_began = now
	last_parts = _parts
	_parts = {}


func _draw_begins() -> void:
	mark(LATE)


func _draw_ends() -> void:
	mark("")                         # partly work, partly waiting for the chip and the screen: see _note()


func _note(ms: float) -> void:
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)     # (ZombieHorde turns it off when they are taken away)
	_parts[DRAWING] = int((RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()) * 1000.0)
	_watch()
	_frames.append(ms)
	_built = _built_now
	_built_now = compiles()
	if _frames.size() > FRAMES:
		_frames = _frames.slice(_frames.size() - FRAMES)
	var work := 0.0
	for part: String in _parts:
		work += _parts[part] * 0.001
		_sum[part] = float(_sum.get(part, 0.0)) + _parts[part] * 0.001
		_most[part] = maxf(_most.get(part, 0.0), _parts[part] * 0.001)
	_second.frames += 1
	_second.ms += ms
	_second.worst = maxf(_second.worst, ms)
	_second.chip += RenderingServer.viewport_get_measured_render_time_gpu(view)
	_second.work += work
	if ms > SLOW and _frames.size() > 30 and ms > _usual() * 2.0:
		_stutter(ms, work)
	_events.clear()
	last_steps = _steps
	_steps = {}
	if _second.ms >= 1000.0:
		_close_second()
	_box.visible = not main.survivor.screen.is_open()        # (it would show through)
	if Engine.get_process_frames() % 15 == 0:                # (240 bars, that shows in what it measures)
		_graph.queue_redraw()


## What was finished in this frame.
func _watch() -> void:
	var tiles := world.pending_count()
	var rooms := world._int_tasks.size()
	if tiles < _busy.tiles:
		_events.append("a piece of the map came in")
	if rooms < _busy.rooms:
		_events.append("the inside of a building came in")
	_busy = {"tiles": tiles, "rooms": rooms}


func _usual() -> float:
	return float(history.back().ms) if not history.is_empty() else 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)


func _stutter(ms: float, work: float) -> void:
	var parts := _parts.keys()
	parts.sort_custom(func(a, b): return _parts[a] > _parts[b])
	var why := PackedStringArray()
	for part: String in parts.slice(0, 3):
		if _parts[part] > 2000:
			why.append("%s %.0f" % [part, _parts[part] * 0.001])
	for what: String in _steps:
		if _steps[what] > 5000:
			why.append("in that: %s %.0f" % [what, _steps[what] * 0.001])
	if ms - work > ms * 0.4:
		why.append("waiting %.0f" % (ms - work))
	# (The first time a kind of thing is in the picture: see WarmUp.)
	var built := compiles()
	for i in built.size():
		if i < _built.size() and built[i] > _built[i] and i != 4:
			why.append("the chip built %d programs (%s)" % [built[i] - _built[i], COMPILED[i]])
	var text := "%s  %.0f ms: %s" % [Time.get_time_string_from_system(), ms, ", ".join(why)]
	if not _events.is_empty():
		text += "  (%s)" % ", ".join(_events)
	stutters.append(text)
	if stutters.size() > STUTTERS:
		stutters.pop_front()


func _clear() -> void:
	_sum = {}
	_most = {}
	_second = {"frames": 0, "ms": 0.0, "worst": 0.0, "chip": 0.0, "work": 0.0}


func _close_second() -> void:
	var n: int = _second.frames
	var s := {"fps": n * 1000.0 / _second.ms, "ms": _second.ms / n, "worst": _second.worst, "chip": _second.chip / n, "work": _second.work / n,
		"parts": {}, "most": _most.duplicate()}
	for part: String in _sum:
		s.parts[part] = _sum[part] / n
	s.merge(_counts())
	history.append(s)
	if history.size() > HISTORY:
		history.pop_front()
	limit = limit_of(s.ms, s.chip, s.work, _goal(), _dearest(s.parts))
	if Engine.max_fps > 0 and limit.begins_with("nothing"):
		limit = "nothing, it holds an even %d%s" % [Engine.max_fps, " (with less for zombies far away)" if FramePace.strain > 0.5 else ""]
	_clear()
	_heat_in -= 1.0
	if _heat_in <= 0.0:
		_heat_in = 5.0
		_heat = _feel_heat()
	_paint()


## Milliseconds the screen, or FramePace, gives each frame.
static func _goal() -> float:
	var rate := DisplayServer.screen_get_refresh_rate()
	rate = rate if rate > 1.0 else 60.0
	return 1000.0 / (minf(rate, Engine.max_fps) if Engine.max_fps > 0 else rate)


static func _dearest(parts: Dictionary) -> String:
	var best := ""
	for part: String in parts:
		if best == "" or parts[part] > parts[best]:
			best = part
	return best


## A frame waits for the slower of the two, and then for the screen's next turn: so neither has to fill it.
static func limit_of(ms: float, chip: float, work: float, goal: float, dearest: String) -> String:
	if ms <= goal * 1.1:
		return "nothing, it is as fast as the screen"
	if maxf(chip, work) < goal * 0.85:
		return "waiting (neither chip nor processor is busy)" if chip > 0.0 else "probably the graphics chip (it doesn't tell its time)"
	return "the graphics chip" if chip >= work else "the processor, most of all: " + dearest


func _counts() -> Dictionary:
	var info := RenderingServer.get_rendering_info
	return {"calls": info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "triangles": info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": info.call(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), "video": info.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		"textures": info.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), "memory": OS.get_static_memory_usage(), "free": int(OS.get_memory_info().get("available", -1)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "bodies": int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		"tiles": world.loaded_count(), "loading": world.pending_count(), "far": world.distant.count(), "rooms": world._interiors.size(),
		"zombies": get_tree().get_node_count_in_group("zombies"), "animals": main.wildlife.animals.size()}


## Android's own word for how hot it is, 0 to 6, or -1.
static func _feel_heat() -> int:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return -1
	var context: Object = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var power: Object = context.getSystemService("power") if context != null else null
	if power == null or not power.has_method("getCurrentThermalStatus"):
		return -1
	var heat: Variant = power.getCurrentThermalStatus()
	return clampi(heat, 0, HEAT.size() - 1) if heat is int else -1


# ------------------------------------------------------------------ showing

func _build() -> void:
	_box = PanelContainer.new()
	_box.position = Vector2(12, 12)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := CharacterScreen.box(Color(0.03, 0.035, 0.04, 0.72))
	back.set_content_margin_all(12)
	_box.add_theme_stylebox_override("panel", back)
	add_child(_box)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(column)
	_text = CharacterScreen.label(column, "Measuring...", 24)
	_graph = Control.new()
	_graph.custom_minimum_size = Vector2(GRAPH * 3, 84)
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graph.draw.connect(_draw_graph)
	column.add_child(_graph)
	_more = CharacterScreen.label(column, "", 20)


## The last frames as bars, 50 ms high, with lines at 60 and at 30 frames per second.
func _draw_graph() -> void:
	var high := _graph.size.y
	var from := maxi(_frames.size() - GRAPH, 0)
	for k in range(from, _frames.size()):
		var ms := _frames[k]
		var h := minf(ms / 50.0, 1.0) * high
		_graph.draw_rect(Rect2((k - from) * 3, high - h, 2, h), Color(0.45, 0.85, 0.45) if ms < 17.5 else CharacterScreen.GOLD if ms < 34.5 else CharacterScreen.BAD)
	for fps: float in [60.0, 30.0]:
		var y := high - 1000.0 / fps / 50.0 * high
		_graph.draw_line(Vector2(0, y), Vector2(_graph.size.x, y), Color(1, 1, 1, 0.45), 1.0)
		_graph.draw_string(ThemeDB.fallback_font, Vector2(_graph.size.x - 24, y - 3), "%d" % roundi(fps), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.8))


## The frame rate below which only one frame in a hundred falls.
func _low() -> float:
	if _frames.is_empty():
		return 0.0
	var sorted := _frames.duplicate()
	sorted.sort()
	return 1000.0 / maxf(sorted[int((sorted.size() - 1) * 0.99)], 0.01)


func _paint() -> void:
	var s: Dictionary = history.back()
	_text.text = "%d frames per second   slowest 1 in 100: %d   longest: %.0f ms\nGraphics chip %s   Processor %.1f ms   of %.1f ms each frame\nHeld back by: %s" % [
		roundi(s.fps), roundi(_low()), s.worst, "%.1f ms" % s.chip if s.chip > 0.0 else "?", s.work, s.ms, limit]
	if mode == FULL:
		_more.text = "\n".join(_part_lines(s, LISTED) + _count_lines(s) + PackedStringArray(["Stutters:" if not stutters.is_empty() else "No stutters so far"])
			+ PackedStringArray(stutters.slice(-4).map(func(t: String): return "  " + t.left(105))))


static func _part_lines(s: Dictionary, most: int) -> PackedStringArray:
	var out := PackedStringArray()
	var parts: Array = s.parts.keys()
	parts.sort_custom(func(a, b): return s.parts[a] > s.parts[b])
	for part: String in parts.slice(0, most).filter(func(p): return s.parts[p] >= 0.05 or s.most[p] >= 2.0):
		out.append("  %.1f ms  (up to %.0f)   %s" % [s.parts[part], s.most[part], part])
	return out


func _count_lines(s: Dictionary) -> PackedStringArray:
	var w := world.to_world(main.player.global_position)
	var ll: Vector2 = main._world_to_lonlat(w)
	var t := world.tile_of(w)
	var out := PackedStringArray([
		"%d draw calls   %.2f million triangles   %d objects" % [s.calls, s.triangles / 1e6, s.objects],
		"Video memory %d MB (textures %d)   memory %d MB%s" % [s.video / 1048576, s.textures / 1048576, s.memory / 1048576, "   free %d MB" % (s.free / 1048576) if s.free > 0 else ""],
		"%d map tiles (+%d loading, %d distant)   %d insides   %d zombies   %d animals" % [s.tiles, s.loading, s.far, s.rooms, s.zombies, s.animals],
		"%d nodes   %d moving bodies   own C++ %s%s" % [s.nodes, s.bodies, "in use" if Native.on else "missing: scripts instead", "   Thor: " + HEAT[_heat] if _heat >= 0 else ""],
		"%.5f, %.5f   tile %d_%d%s" % [ll.y, ll.x, t.x, t.y, "   flying" if main.player.flying else "   " + str(main.player.vehicle.name) if main.player.vehicle != null else ""]])
	var dl: Dictionary = main.catalog.download_progress()
	if not dl.is_empty():
		out.append("Downloading map: %.0f of %.0f MB" % [dl.done / 1e6, dl.total / 1e6])
	return out


## Everything in words, to paste to Claude.
func report() -> String:
	if history.is_empty():
		return ""
	var out := PackedStringArray(["PERFORMANCE REPORT  version %s  %s  %s  %s" % [ProjectSettings.get_setting("application/config/version", ""),
		OS.get_model_name(), RenderingServer.get_video_adapter_name(), Time.get_datetime_string_from_system(false, true)]])
	var size := get_window().size
	out.append("Screen %d x %d, %.0f times a second. Settings: %s" % [size.x, size.y, 1000.0 / _goal(), JSON.stringify(main.performance.values)])
	var last: Dictionary = history.back()
	var mean := {"parts": {}, "most": {}}
	var sums := {"fps": 0.0, "ms": 0.0, "chip": 0.0, "work": 0.0}
	var frames := 0.0
	for s: Dictionary in history:
		frames += s.fps
	for s: Dictionary in history:
		var share: float = s.fps / frames        # every frame counts the same
		for key: String in sums:
			sums[key] += s[key] * share
		for part: String in s.parts:
			mean.parts[part] = float(mean.parts.get(part, 0.0)) + s.parts[part] * share
			mean.most[part] = maxf(mean.most.get(part, 0.0), s.most[part])
	sums.fps = 1000.0 / sums.ms
	out.append("Last %d seconds: %.0f fps, slowest 1 in 100 %.0f, frame %.1f ms, graphics chip %.1f ms, processor %.1f ms" % [history.size(), sums.fps, _low(), sums.ms, sums.chip, sums.work])
	out.append("Held back by: " + limit_of(sums.ms, sums.chip, sums.work, _goal(), _dearest(mean.parts)))
	out.append_array(_part_lines(mean, 14))
	out.append_array(_count_lines(last))
	out.append("Second by second, oldest first (fps / longest frame / chip / processor / draw calls):")
	var row := PackedStringArray()
	for s: Dictionary in history:
		row.append("%d/%d/%.0f/%.0f/%d" % [roundi(s.fps), roundi(s.worst), s.chip, s.work, s.calls])
	out.append("  ".join(row))
	out.append("Stutters:" if not stutters.is_empty() else "No stutters")
	out.append_array(PackedStringArray(stutters))
	return "\n".join(out)
