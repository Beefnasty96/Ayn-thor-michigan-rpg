class_name GasPumps
extends RefCounted
## What is left in the tanks of the gas stations. They still give some, by hand; many are dry. All pumps of a station
## share its tank, and what was taken is gone until the game closes.

const DRY := 0.35                    ## of the stations
const MOST := 420.0                  ## gallons

var world: WorldStreamer
var _tanks := {}                     ## station -> gallons


func _init(world_: WorldStreamer) -> void:
	world = world_


## The nearest pump within `far` meters of a place in the scene: {"at": scene, "station", "yaw"}, or {}.
func near(pos: Vector3, far: float) -> Dictionary:
	var w := world.to_world(pos)
	var best := {}
	var least := far
	var seen := {}
	for d: Vector2 in [Vector2.ZERO, Vector2(far, 0), Vector2(-far, 0), Vector2(0, far), Vector2(0, -far)]:
		var k := world.tile_of(w + d)
		if seen.has(k):
			continue
		seen[k] = true
		for p: Dictionary in world._loaded.get(k, {}).get("pumps", []):
			var o := Cars.world_of(k, p.at)
			if o.distance_to(w) < least:
				least = o.distance_to(w)
				best = {"w": o, "station": p.station, "yaw": p.yaw}
	return best


## Gallons.
func left(p: Dictionary) -> float:
	if not _tanks.has(p.station):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(p.station)
		_tanks[p.station] = 0.0 if rng.randf() < DRY else 12.0 + rng.randf() * rng.randf() * MOST
	return _tanks[p.station]


## Returns what comes out.
func draw_off(p: Dictionary, gallons: float) -> float:
	var g := clampf(gallons, 0.0, left(p))
	_tanks[p.station] -= g
	return g
