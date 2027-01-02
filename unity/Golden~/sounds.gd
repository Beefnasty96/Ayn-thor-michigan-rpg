extends SceneTree
## The sounds of the old game as they are made there (gun_sound.gd, foot_sound.gd, cook_sound.gd), for Resources/sounds.bytes:
## how many, then for each: length of its name, name, 1 if it goes round, how many samples, the samples (16 bits, 22,050 a second).
const ONCE := ["chop", "glass", "bits", "door", "latch", "rattle", "sash", "clang", "lamp", "flesh", "heart", "breath", "gauze", "groan0", "groan1", "groan2", "groan3", "thump", "shove", "pry", "shutter",
	"munch", "gulp", "can", "rustle", "paddle", "igniter", "hiss_out", "dirt", "cord", "swish", "knock", "stomp", "shot", "shot_9", "shot_22", "shot_556", "shot_308", "shot_12", "shot_quiet", "shot_quiet_22", "pump", "bolt_open", "bolt_close", "round", "shell",
	"mag_out", "mag_in", "slide", "dry", "wall", "siren"]
func _init() -> void:
	var to := String(OS.get_cmdline_user_args()[0])
	var all := []
	for n: String in ONCE:
		all.append([n, GunSound._make(n), 0])
	for kind: String in FootSound.KINDS:
		for k in FootSound.EACH:
			all.append(["foot_%s_%d" % [kind, k], FootSound.make(kind, k), 0])
	for n: String in ["engine", "hiss", "bubble", "sizzle", "crackle"]:
		all.append(["loop_" + n, CookSound.get_sound(n), 1])
	all.append(["pour", CarSound.get_sound("pour"), 1])
	var f := FileAccess.open(to.path_join("sounds.bytes"), FileAccess.WRITE)
	f.store_32(all.size())
	var secs := 0.0
	for e: Array in all:
		var w: AudioStreamWAV = e[1]
		if w == null:
			print("NONE ", e[0])
			quit(1)
			return
		if w.mix_rate != 22050 or w.stereo:
			print("OTHER ", e[0], " ", w.mix_rate, " ", w.stereo)
		var name_: PackedByteArray = e[0].to_utf8_buffer()
		f.store_32(name_.size())
		f.store_buffer(name_)
		f.store_32(e[2])
		f.store_32(w.data.size() / 2)
		f.store_buffer(w.data)
		secs += w.data.size() / 44100.0
	print("GOLDEN sounds ok ", all.size(), " ", secs, " s")
	quit()
