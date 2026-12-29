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

static var _version := ""

var _report := PackedStringArray()
var _going := false


## How far the start got. Written down at once, because the next step may be the last.
static func step(what: String) -> void:
	if not OS.has_feature("android"):
		return
	write(what)


static func write(what: String) -> void:
	if _version == "":
		_version = str(ProjectSettings.get_setting("application/config/version", ""))
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"step": what, "version": _version}))
		f.close()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	# (v0.1.50 and older wrote nothing down: then Android alone knows.)
	var reached: String = str(was.get("step", "?")) if was is Dictionary else ""
	if reached != FINE:
		_ask_android()
		if reached != "":
			_report.insert(0, "Got as far as: %s (v%s)" % [reached, was.get("version", "?")])
	if _bad and reached != FINE:
		_show()
	else:
		_go()


func _go() -> void:
	if _going:
		return
	_going = true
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
	get_tree().change_scene_to_file("res://scenes/main.tscn")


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
	title.text = "The game crashed last time. A photo of this page helps to fix it."
	title.add_theme_font_size_override("font_size", 38)
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	box.add_child(row)
	var start := Button.new()
	start.text = "  Start the game (A)  "
	start.pressed.connect(_go)
	var copy := Button.new()
	copy.text = "  Copy this page  "
	copy.pressed.connect(func():
		DisplayServer.clipboard_set("\n".join(_report))
		copy.text = "  Copied  ")
	for b: Button in [start, copy]:
		b.add_theme_font_size_override("font_size", 34)
		row.add_child(b)
	start.grab_focus()
	var text := Label.new()
	text.text = "\n".join(_report)
	text.add_theme_font_size_override("font_size", 21)
	text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	text.clip_text = true
	text.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(text)


# ------------------------------------------------------------------ what Android knows

var _bad := false

## The newest end of the game that nobody wanted. Adds to _report line by line, so that an error halfway leaves what is there.
func _ask_android() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var context: Variant = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if context == null:
		return
	var manager: Variant = context.getSystemService("activity")
	if manager == null:
		return
	var ends: Variant = manager.getHistoricalProcessExitReasons(context.getPackageName(), 0, 1)
	if ends == null or int(ends.size()) == 0:
		return
	var end: Variant = ends.get(0)
	var why := int(end.getReason())
	_bad = not why in HARMLESS
	_report.append("Android %s, %s: %s, status %d" % [OS.get_version(), OS.get_model_name(), REASONS.get(why, "reason %d" % why), int(end.getStatus())])
	_report.append("Memory %d MB, at most %d MB" % [int(end.getPss()) / 1024, int(end.getRss()) / 1024])
	_report.append(str(end.getDescription()))
	var stream: Variant = end.getTraceInputStream()
	if stream == null:
		return
	var bytes: Variant = stream.readAllBytes()
	stream.close()
	if bytes is PackedByteArray:
		_report.append_array(read_tombstone(bytes) if why == 5 else bytes.get_string_from_utf8().left(3000).split("\n"))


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
