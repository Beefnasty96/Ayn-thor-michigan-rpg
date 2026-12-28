class_name CampModels
extends RefCounted
## The models of what stands on campgrounds (CampKit, CampTrailers, CampHuts), each built the first time somebody asks for it
## and then kept: there are only some fifty of them for all of Michigan. Any thread may ask.

## Hidden farther away than this (meters, to the middle of a piece of a tile, see Campgrounds.PIECE).
const VIEW := {"travel_red": 700.0, "travel_teal": 700.0, "fifth": 700.0, "retro": 600.0, "popup": 600.0, "horse_trailer": 600.0, "teardrop": 400.0,
	"vault": 700.0, "bath_small": 900.0, "bath_large": 900.0, "cabin_mini": 800.0, "cabin_camper": 900.0, "cabin_log": 900.0, "yurt": 800.0, "office": 800.0, "store": 900.0, "pavilion": 900.0,
	"tent_cabin": 450.0, "tent_big": 450.0, "tent_wall": 450.0, "dome_big": 350.0, "dome_small": 300.0, "tunnel": 300.0, "tent_flat": 220.0, "canopy": 400.0,
	"sign": 350.0, "board": 260.0, "bin": 350.0, "play": 450.0, "manure": 300.0, "picket": 260.0, "hitch": 220.0, "dump": 260.0, "campfire": 220.0,
	"table": 230.0, "table_steel": 230.0, "ring": 170.0, "ring_fresh": 170.0, "pump": 190.0, "tap": 150.0, "post": 150.0, "pedestal": 150.0, "woodpile": 150.0}
const NEAR := 150.0                      ## for all others
const FINE := 55.0                       ## small parts
const ROOM := 32.0                       ## what is inside
## Small things cast no shadow: nobody misses it, and it costs as much as drawing them again.
const NO_SHADOW := ["post", "pedestal", "tap", "meal", "groceries", "woodpile", "ring", "ring_fresh"]

static var _made := {}
static var _lock := Mutex.new()


static func of(name: String) -> CampKit.Model:
	_lock.lock()
	if not _made.has(name):
		_made[name] = CampHuts.new().model(name)
	var m: CampKit.Model = _made[name]
	_lock.unlock()
	return m


static func view(name: String) -> float:
	return VIEW.get(name, NEAR)
