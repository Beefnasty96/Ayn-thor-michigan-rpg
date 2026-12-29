class_name StartCheck
extends Control
## The first scene on Android (application/run/main_scene.android). If the game ended by itself during the last start, it shows what Android
## wrote down about that (ApplicationExitInfo and the tombstone in it) and how far the start got. A picture of it is meant to be enough to
## find the cause. Otherwise it goes straight on to the game.
## Nothing here may load the game: whatever breaks there has to leave this page alone.

const FILE := "user://start.json"
const FINE := "fine"
const LONG_ENOUGH := 20.0            ## seconds in the world after which a start has worked
const REASONS := {1: "ended itself", 2: "killed by a signal", 3: "killed, too little memory", 4: "crash in Java", 5: "native crash", 6: "didn't answer (ANR)",
	7: "couldn't start", 8: "a permission changed", 9: "used too much", 10: "closed by the user", 11: "stopped by the user", 12: "something it needs died", 13: "other", 14: "frozen"}
const HARMLESS := [10, 11]
const FRAMES := 14                   ## lines of the stack

## What the game's scripts load with them. Here one after the other, with its name written down first: whatever ends the game is then known.
const FILES := [
	"textures/surfaces_color.webp", "fonts/stars.ttf", "shaders/cover.gdshader", "shaders/sewer.gdshader", "textures/ground.jpg", "textures/signs.png",
	"textures/furniture_color.webp", "textures/weed_color.jpg", "shaders/vehicle.gdshader", "shaders/paint.gdshader", "shaders/gun.gdshader",
	"weapons/m1911_color.jpg", "weapons/m1911_relief.png", "weapons/m1911.glb", "weapons/guns.glb", "shaders/guns.gdshader", "shaders/reticle.gdshader",
	"shaders/character.gdshader", "textures/clothes.jpg", "textures/clothes_wear.png", "shaders/body_figure.gdshader", "shaders/car.gdshader",
	"shaders/car_glass.gdshader", "weapons/fire_axe.glb", "weapons/shovel.glb", "weapons/pickaxe.glb", "weapons/pry_bar.glb",
	"fonts/PatrickHand-Regular.ttf", "shaders/axe.gdshader", "weapons/fire_axe_color.jpg", "weapons/fire_axe_relief.png", "shaders/wildlife.gdshader",
	"shaders/boat.gdshader", "shaders/ripple.gdshader", "shaders/wake.gdshader", "shaders/stump.gdshader", "weapons/shovel_color.jpg",
	"weapons/shovel_relief.png", "weapons/pry_bar_color.jpg", "weapons/pry_bar_relief.png", "weapons/pickaxe_color.jpg", "weapons/pickaxe_relief.png",
	"shaders/ground_cover.gdshader"]
const CLEARED := "caches cleared"
const LOG := "user://logs/godot.log"        ## Godot's own (debug/file_logging, written out at every line; --verbose: every file and script it loads)
const SYSTEM_LOG := "user://logs/android.log"   ## Android's log of this game, written by a logcat of its own while the game starts
const PATIENCE := 8                  ## seconds the graphics driver gets for itself after a start that failed
const NOISE := ["chatty", "Choreographer", "InputTransport", "ViewRootImpl", "InsetsController", "ImeTracker", "BufferQueueProducer"]

static var _version := ""
static var _kept := []               ## those files, until the game holds them itself
static var _writer := 0              ## the process that writes SYSTEM_LOG

var _report := PackedStringArray()   ## what the page shows
var _more := PackedStringArray()     ## what only its copy has: longer pieces of the logs
var _going := false
var _failed := false                 ## the start before this one


## How far the start got. Written down at once, because the next step may be the last.
static func step(what: String) -> void:
	if not OS.has_feature("android"):
		return
	write(what)
	if what == FINE and _writer > 0:
		OS.kill(_writer)
		_writer = 0


static func write(what: String) -> void:
	if _version == "":
		_version = str(ProjectSettings.get_setting("application/config/version", ""))
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"step": what, "version": _version}))
		f.close()
	print("Start: ", what)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	# (v0.1.50 and older wrote nothing down: then Android alone knows.)
	var reached: String = str(was.get("step", "?")) if was is Dictionary else ""
	_failed = was is Dictionary and reached != FINE
	if reached != FINE:
		_ask_android()
		if reached != "":
			_report.insert(0, "Got as far as: %s (v%s)" % [reached, was.get("version", "?")])
	if _bad and reached != FINE and reached != CLEARED:
		_read_logs()
		if _blames_graphics():
			_clear_caches()
		_show()
	else:
		_go()


func _go() -> void:
	if _going:
		return
	_going = true
	_listen()
	for c in get_children():
		c.queue_free()
	var l := Label.new()
	l.text = "Loading Michigan..."
	l.add_theme_font_size_override("font_size", 40)
	add_child(l)
	l.set_anchors_and_offsets_preset(PRESET_CENTER)
	write("loading the game's files")
	for _i in 3:
		await get_tree().process_frame
	for n in FILES.size():
		write("file %d of %d, %s" % [n + 1, FILES.size(), FILES[n]])
		_kept.append(load("res://" + FILES[n]))
		await get_tree().process_frame     # (the graphics driver works on it in the background)
		await get_tree().process_frame
	# (After a crash: time enough to see whether the driver, which works in the background, ends the game, or the scripts do.)
	for second in PATIENCE if _failed else 1:
		write("the files are there, waiting for the graphics driver, second %d" % (second + 1))
		await get_tree().create_timer(1.0 if _failed else 0.5).timeout
	write("the game's scripts")
	await _load_scripts(l)
	await get_tree().process_frame
	write("the game's scene")
	get_tree().change_scene_to_file("res://scenes/main.tscn")


## The scripts, in this order. NEVER main.gd first: nearly all of them need each other, and Godot keeps every script open, taken apart into hundreds
## of thousands of little pieces, until all that it needs are loaded. How deep that goes depends on where it begins. Android has 256 MB for pieces
## of one size, then it takes the next size up, and at the end of the sizes it ends the game: from main.gd that happened in v0.1.49 to v0.1.53.
## From world_streamer.gd it takes less than a third. tools/android_memory/check.sh measures it for every release.
const SCRIPTS := ["res://scripts/world_streamer.gd", "res://scripts/main.gd"]

## That takes many seconds. A thread does it, so that the screen doesn't stand still, and this writes down which scripts are there.
func _load_scripts(l: Label) -> void:
	var missing: Array = Array(ResourceLoader.list_directory("res://scripts")).filter(func(n): return n.ends_with(".gd"))
	var all := missing.size()
	var since := Time.get_ticks_msec()
	for path: String in SCRIPTS:
		if ResourceLoader.load_threaded_request(path) != OK:
			_kept.append(load(path))
			continue
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var new := missing.filter(func(n): return ResourceLoader.has_cached("res://scripts/" + n))
			if not new.is_empty():
				missing = missing.filter(func(n): return not new.has(n))
				print("Start: %.1f s, %s, %d scripts, now %s" % [(Time.get_ticks_msec() - since) / 1000.0, _memory(), all - missing.size(), ", ".join(new.slice(-4))])
				l.text = "Loading Michigan... %d %%" % (100 * (all - missing.size()) / maxi(all, 1))
			await get_tree().process_frame
		_kept.append(ResourceLoader.load_threaded_get(path))


static func _memory() -> String:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	for _i in 60 if f != null else 0:
		var line := f.get_line()
		if line.begins_with("VmRSS"):
			return "%d MB" % (int(line) / 1024)
	return "? MB"


func _show() -> void:
	var back := ColorRect.new()
	back.color = Color(0.09, 0.10, 0.12)
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 40)
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	var title := Label.new()
	title.text = "The game crashed last time. A photo of this page, or its text, helps to fix it."
	title.add_theme_font_size_override("font_size", 38)
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	box.add_child(row)
	var start := Button.new()
	start.text = "  Close the game (A), then open it again  "
	start.pressed.connect(func():
		write(CLEARED)
		get_tree().quit())
	var copy := Button.new()
	copy.text = "  Copy this page  "
	copy.pressed.connect(func():
		DisplayServer.clipboard_set("\n".join(_report + _more))
		copy.text = "  Copied  ")
	for b: Button in [start, copy]:
		b.add_theme_font_size_override("font_size", 34)
		row.add_child(b)
	start.grab_focus()
	var text := Label.new()
	text.text = "\n".join(_report)
	text.add_theme_font_size_override("font_size", 18)
	text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	text.clip_text = true
	text.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(text)


# ------------------------------------------------------------------ what Android knows

var _bad := false

## How the last starts ended. Adds to _report line by line, so that an error halfway leaves what is there.
func _ask_android() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var context: Variant = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if context == null:
		return
	var manager: Variant = context.getSystemService("activity")
	if manager == null:
		return
	var ends: Variant = manager.getHistoricalProcessExitReasons(context.getPackageName(), 0, 2)
	if ends == null or int(ends.size()) == 0:
		return
	var end: Variant = ends.get(0)
	var why := int(end.getReason())
	_bad = not why in HARMLESS
	_report.append("Android %s, %s: %s, status %d" % [OS.get_version(), OS.get_model_name(), REASONS.get(why, "reason %d" % why), int(end.getStatus())])
	# In Android's own words: the numbers came through as 0 one by one (v0.1.51, v0.1.52).
	for i in int(ends.size()):
		_report.append("%d. %s" % [i + 1, str(ends.get(i).toString()).trim_prefix("ApplicationExitInfo")])
	var stream: Variant = end.getTraceInputStream()
	if stream == null:
		return
	var bytes: Variant = stream.readAllBytes()
	stream.close()
	if bytes is PackedByteArray:
		_report.append_array(read_tombstone(bytes) if why == 5 else bytes.get_string_from_utf8().left(3000).split("\n"))


## Android's log of this process, from now on, into a file: what is said right before the end is in it too. (An app may read its own.)
func _listen() -> void:
	if not OS.has_feature("android"):
		return
	DirAccess.make_dir_recursive_absolute(SYSTEM_LOG.get_base_dir())
	DirAccess.remove_absolute(SYSTEM_LOG)
	_writer = OS.create_process("logcat", ["-v", "time", "--pid=%d" % OS.get_process_id(), "-f", ProjectSettings.globalize_path(SYSTEM_LOG), "-r", "2048", "-n", "1"])


## The last lines of the start that failed, from Godot's log and from Android's.
func _read_logs() -> void:
	if FileAccess.file_exists(SYSTEM_LOG):
		# (Godot's own lines are in there as well: of those only the steps, for their times.)
		_add_log("Android", "\n".join(Array(FileAccess.get_file_as_string(SYSTEM_LOG).split("\n")).filter(func(l): return not l.contains("/godot") or l.contains("Start: "))), 16)
	var newest := ""
	for f in DirAccess.get_files_at(LOG.get_base_dir()):
		if f.begins_with("godot") and f != LOG.get_file() and f > newest:   # (their names end with the time)
			newest = f
	if newest != "":
		_add_log("Godot", FileAccess.get_file_as_string(LOG.get_base_dir() + "/" + newest), 10)


func _add_log(whose: String, text: String, shown: int) -> void:
	var lines := PackedStringArray()
	for line in text.split("\n", false):
		if not line.begins_with("---") and not NOISE.any(func(tag): return line.contains(tag)):
			lines.append(line.strip_edges().left(230))
	_report.append("%s's last lines, the newest first (of %d):" % [whose, lines.size()])
	var last := lines.slice(maxi(lines.size() - shown, 0))
	last.reverse()                       # (what doesn't fit on the screen is the oldest)
	_report.append_array(last)
	_more.append("More of %s's:" % whose)
	_more.append_array(lines.slice(maxi(lines.size() - 80, 0)))


## Do the last lines name the graphics driver or a shader in an error? (v0.1.49 to v0.1.53 ended for want of memory, and clearing
## the caches each time only made the next start slower and the first minutes stutter.)
func _blames_graphics() -> bool:
	for line: String in _more:
		var l := line.to_lower()
		if (l.contains("error") or l.contains("fatal") or l.contains("abort")) and ["vulkan", "vk_", "adreno", "pipeline", "shader", "spir-v"].any(func(w): return l.contains(w)):
			return true
	return false


## The graphics driver's own store of finished shaders may be what breaks it. Godot makes it anew; the first start then takes longer.
func _clear_caches() -> void:
	var size := 0
	for dir: String in ["user://vulkan", "user://shader_cache"]:
		size += _empty(dir)
	_report.append("Shader caches cleared: %.1f MB" % (size / 1048576.0))


static func _empty(dir: String) -> int:
	if not DirAccess.dir_exists_absolute(dir):
		return 0
	var size := 0
	for f in DirAccess.get_files_at(dir):
		size += FileAccess.get_file_as_bytes(dir + "/" + f).size()
		DirAccess.remove_absolute(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		size += _empty(dir + "/" + d)
	return size


## What matters of a native crash: signal, message, the stack of the thread it was in, the last warnings of the log.
## (Android's tombstone.proto: 6 thread, 10 signal, 14 message, 16 threads, 18 logs.)
static func read_tombstone(b: PackedByteArray) -> PackedStringArray:
	var out := PackedStringArray()
	var all := _fields(b)
	var signal_: Dictionary = _fields(all.get(10, [PackedByteArray()])[0])
	out.append("Signal %s, %s" % [_text(signal_, 2), _text(signal_, 4)])
	if all.has(14):
		out.append(_text(all, 14).left(400))
	var tid := int(all.get(6, [0])[0])
	for entry: PackedByteArray in all.get(16, []):
		var pair := _fields(entry)
		if int(pair.get(1, [0])[0]) != tid or not pair.has(2):
			continue
		var thread := _fields(pair[2][0])
		out.append("Thread " + _text(thread, 2))
		for frame: PackedByteArray in thread.get(4, []).slice(0, FRAMES):
			var f := _fields(frame)
			out.append("  %x %s %s" % [int(f.get(1, [0])[0]), _text(f, 6).get_file(), _text(f, 4).left(110)])
	var logs := PackedStringArray()
	for entry: PackedByteArray in all.get(18, []):
		for line: PackedByteArray in _fields(entry).get(2, []):
			var l := _fields(line)
			if int(l.get(4, [0])[0]) >= 5:
				logs.append("%s: %s" % [_text(l, 5), _text(l, 6).strip_edges().left(200)])
	out.append_array(logs.slice(maxi(logs.size() - 10, 0)))
	return out


static func _text(fields: Dictionary, n: int) -> String:
	var v: Variant = fields.get(n, [""])[0]
	return v.get_string_from_utf8() if v is PackedByteArray else str(v)


## Protocol buffers: number of the field -> [each value], numbers as int, everything else as bytes.
static func _fields(b: PackedByteArray) -> Dictionary:
	var out := {}
	var at := 0
	while at < b.size():
		var key := _number(b, at)
		at = key[1]
		var value: Variant
		match key[0] & 7:
			0:
				var v := _number(b, at)
				value = v[0]
				at = v[1]
			1:
				value = b.slice(at, at + 8)
				at += 8
			2:
				var long := _number(b, at)
				if long[0] < 0 or long[1] + long[0] > b.size():
					return out
				value = b.slice(long[1], long[1] + long[0])
				at = long[1] + long[0]
			5:
				value = b.slice(at, at + 4)
				at += 4
			_:
				return out
		out.get_or_add(key[0] >> 3, []).append(value)
	return out


static func _number(b: PackedByteArray, at: int) -> PackedInt64Array:
	var v := 0
	var shift := 0
	while at < b.size() and shift < 64:
		var one := b[at]
		at += 1
		v |= (one & 127) << shift
		shift += 7
		if one < 128:
			break
	return PackedInt64Array([v, at])
