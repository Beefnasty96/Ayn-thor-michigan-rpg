class_name PerformanceSettings
extends RefCounted
## What the player chose on the Performance page (PerformancePage): how far the world is drawn, how much of it in full, and how
## sharp. Kept in user://performance.json. Main hands every change on to the streamer, the fog, the camera and the screen.

signal changed(id: String)

const FILE := "user://performance.json"
const MILE := 1609.344

## In miles, but for the resolution, which is a part of the screen's, the number of zombies and the readout (PerformanceReadout.OFF, SMALL, FULL). "step": from one notch to the next.
const LIST := {
	"render": {"name": "Render distance", "low": 0.25, "high": 10.0, "step": 0.25, "default": 2.0,
		"does": "How far you see at all. Beyond 2 miles: hills, fields, lakes and big buildings. The farther, the more of the map has to be downloaded."},
	"detail": {"name": "Full detail", "low": 0.25, "high": 2.0, "step": 0.05, "default": 0.6,
		"does": "Trees, streets, fences and signs exist up to here. Costs the most memory and loading time of all."},
	"trees": {"name": "Trees", "low": 0.1, "high": 2.0, "step": 0.05, "default": 0.55,
		"does": "How far trees are drawn. They only stand where there is full detail."},
	"small": {"name": "Small things", "low": 0.1, "high": 1.5, "step": 0.05, "default": 0.35,
		"does": "How far you see street signs. Fences, curbs, doors and yards change with it."},
	"fog": {"name": "Fog begins", "low": 0.1, "high": 10.0, "step": 0.05, "default": 0.55,
		"does": "Clear air up to here. The fog is thickest at the render distance and hides where the world ends. Costs nothing."},
	"resolution": {"name": "Resolution", "low": 0.3, "high": 1.0, "step": 0.05, "default": 1.0,
		"does": "How sharp the world is drawn. Menus and text stay sharp. Lower helps most when the graphics chip is too slow."},
	"zombies": {"name": "Zombies at once", "low": 0.0, "high": 600.0, "step": 25.0, "default": 200.0,
		"does": "The nearest so many walk about, the others wait until there is room. Everybody who lived here is there in any case. Costs processor time."},
	"frames": {"name": "Frames per second", "low": 0.0, "high": 60.0, "step": 30.0, "default": 0.0,
		"does": "By itself: 60 where it can hold that, else a steady 30. 30 also saves battery."},
	"readout": {"name": "Readout", "low": 0.0, "high": 2.0, "step": 1.0, "default": 0.0,
		"does": "Shows on screen what each frame is spent on and what holds the frame rate back, in place of the text at the top left."},
}
## What the game did before there were settings, in meters: the defaults mean exactly this.
const METERS := {"render": 3200.0, "detail": 1000.0, "trees": 900.0, "small": 600.0, "fog": 900.0}
const FULLEST_FOG := 0.7             ## the fog begins at most this far into the render distance

var values := {}
var _keep := false


## `keep`: from the disk and back to it. Automated checks see the defaults.
func begin(keep: bool) -> void:
	_keep = keep
	for id: String in LIST:
		values[id] = LIST[id].default
	if not keep or not FileAccess.file_exists(FILE):
		return
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if was is Dictionary:
		for id: String in LIST:
			if was.get(id) is float:
				values[id] = _notch(id, was[id])


func put(id: String, value: float) -> void:
	value = _notch(id, value)
	if is_equal_approx(value, values[id]):
		return
	values[id] = value
	changed.emit(id)


func save() -> void:
	if not _keep:
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(values))


func is_default(id: String) -> bool:
	return is_equal_approx(values[id], LIST[id].default)


func meters(id: String) -> float:
	return METERS[id] if is_default(id) else float(values[id]) * MILE


func fog_begin() -> float:
	return minf(meters("fog"), meters("render") * FULLEST_FOG)


static func _notch(id: String, value: float) -> float:
	var s: Dictionary = LIST[id]
	return clampf(snappedf(value, s.step), s.low, s.high)
