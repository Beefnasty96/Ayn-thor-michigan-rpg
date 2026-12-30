class_name Native
extends RefCounted
## The game's own C++ (native/src, built by native/build.sh into game/native/bin): what took the script too long, written again.
## Where the library for a machine is missing, the scripts do the same work themselves, slower. Every piece keeps its script
## twin for that, and `--zombies=twin` checks that both do the same. Start with `--native=0` to run without the library.

static var on := _there()


static func _there() -> bool:
	return ClassDB.class_exists(&"NativePaths") and not "--native=0" in OS.get_cmdline_user_args()


## The library was built from a source other than the one that lies beside the game: run native/build.sh. (A released game
## has no source beside it, and its library was built by the release itself.)
static func stale() -> bool:
	var now := source_now()
	return now != "" and ClassDB.class_exists(&"NativeBuild") and now != str(ClassDB.class_call_static(&"NativeBuild", &"source"))


## The sum of the source as native/SConstruct works it out, "" where there is none.
static func source_now() -> String:
	var dir := ProjectSettings.globalize_path("res://").path_join("../native/src")
	if OS.has_feature("template") or not DirAccess.dir_exists_absolute(dir):
		return ""
	var files := Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".cpp") or f.ends_with(".h"))
	files.sort()
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	for f: String in files:
		sum.update(FileAccess.get_file_as_bytes(dir.path_join(f)))
	return sum.finish().hex_encode().substr(0, 16)


## For the readout and the reports.
static func label() -> String:
	return "C++" if on else "script only"
