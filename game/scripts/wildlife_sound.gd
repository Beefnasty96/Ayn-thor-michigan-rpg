class_name WildlifeSound
## Voices of the animals, from data/wildlife_sounds.bin (tools/wildlife/sounds.py).

static var _all := {}


## One of the sounds of that name, any of them. null: there is none.
static func get_sound(which: String) -> AudioStreamWAV:
	if _all.is_empty():
		_load()
	var list: Array = _all.get(which, [])
	return null if list.is_empty() else list[randi() % list.size()]


static func names() -> Array:
	if _all.is_empty():
		_load()
	return _all.keys()


static func _load() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wildlife_sounds.json"))
	var raw := FileAccess.get_file_as_bytes("res://data/wildlife_sounds.bin").decompress(int(index.size), FileAccess.COMPRESSION_DEFLATE)
	for which: String in index.sounds:
		var list := []
		for s: Array in index.sounds[which]:
			var wav := AudioStreamWAV.new()
			wav.format = AudioStreamWAV.FORMAT_16_BITS
			wav.mix_rate = int(index.rate)
			wav.data = raw.slice(int(s[0]) * 2, (int(s[0]) + int(s[1])) * 2)
			list.append(wav)
		_all[which] = list
