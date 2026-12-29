class_name CampModels
extends RefCounted
## The models of what stands on campgrounds (CampKit, CampTrailers, CampHuts) and in the wild (CampWilds) and in caves (CampCaves), each built the first time somebody asks for it
## and then kept: there are only some fifty of them for all of Michigan. Any thread may ask.

const NEAR := 95.0                       ## from here on (meters, to the middle of a piece of a tile) one sees the simple version
const FAR := 750.0                       ## and to here
const ROOM := 32.0                       ## what is inside
## Small things have no simple version and cast no shadow: nobody misses it, and it costs as much as drawing them again.
const SMALL := ["post", "pedestal", "tap", "meal", "groceries", "woodpile", "ring", "ring_fresh", "bikes", "wild_block"]

static var _made := {}
static var _lock := Mutex.new()


static func of(name: String) -> CampKit.Model:
	_lock.lock()
	if not _made.has(name):
		_made[name] = (AirportKit.new() if name.begins_with("air_") else CampCaves.new() if name.begins_with("cave_") else CampWilds.new()).model(name)
	var m: CampKit.Model = _made[name]
	_lock.unlock()
	return m
